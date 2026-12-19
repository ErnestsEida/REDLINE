extends BossBase
## MEGABOSS (1.6.0): ABADDON, THE HOLLOW TITAN. Round 25 in its own arena (THE MAW). Never a regular boss,
## never a rotation boss. A ~55 m titan standing in the abyss in the middle of the ring arena. Its model is
## built in Blender (tools/blender/build_megaboss.py -> assets/models/bosses/abaddon.glb) and posed here
## (two-bone IK puts its hands exactly on the slam targets).
##
## The titan has NO hitboxes. Damage goes through PART entities (scripts/enemies/megaboss/*), which pass
## it on to the titan's health:
##   PHASE 1  THE HANDS   - hand slams (the resting hand shows an EYE CORE: shoot it), palm sweeps, meteors.
##                          Each hand holds 1/6 of the titan's health; break both -> phase 2.
##   PHASE 2  THE HEART   - 4 PYLONS chain the titan (immune while any stands). Eye beam (hide behind the
##                          monoliths), meteors, minions, slams. All pylons down -> THE TITAN FALLS: its face
##                          crashes onto the ring, the jaw opens and the HEART glows inside for ~9 s.
##   PHASE 3  THE ABYSS   - (25%) faster, 3 pylons, APOCALYPSE: a crown nova that hits everyone it can see -
##                          hide behind a monolith.

const CORE := preload("res://scripts/enemies/megaboss/core.gd")
const HEART := preload("res://scripts/enemies/megaboss/heart.gd")
const PYLON := preload("res://scripts/enemies/megaboss/pylon.gd")
const GHOUL := preload("res://scripts/enemies/variants/ghoul.gd")
const HORNET := preload("res://scripts/enemies/variants/hornet.gd")
const MODEL := "res://assets/models/bosses/abaddon.glb"

# geometry (must match tools/blender/build_megaboss.py)
const SHOULDER := 16.0
const UPPER := 22.0
const FORE := 20.0
const RING_IN := 24.5
const RING_OUT := 44.5

# damage (base; x enemy_damage_mult like every enemy)
const SLAM_DAMAGE := 50.0
const SLAM_RADIUS := 7.5
const SHOCK_DAMAGE := 22.0
const SWEEP_DAMAGE := 40.0
const METEOR_DAMAGE := 28.0
const BEAM_DAMAGE := 5.0          # per 0.25 s
const FALL_DAMAGE := 80.0
const APOC_DAMAGE := 60.0

# timings
const SLAM_RAISE := 1.5
const SLAM_HIT := 0.22
const SLAM_REST := 3.6
const SLAM_REST_NOCORE := 1.2
const SLAM_LIFT := 0.9
const SWEEP_WIND := 1.2
const SWEEP_T := 1.9
const BEAM_T := 5.5
const FALL_WIND := 1.6
const FALL_T := 0.7
const FALLEN_T := 9.0
const RISE_T := 2.6
const FALL_LEAN := 40.0
const FALL_DROP := -18.0
const APOC_WIND := 4.0

var hand_hp := [0.0, 0.0]
var hand_broken := [false, false]
var parts: Array = []
var _cores := [null, null]
var _heart: Node = null

var _p := {}                    # current attack params (mirrored to puppets via _net_params)
var _next_hand := 0
var _slam_cd := 1.0
var _sweep_cd := 7.0
var _meteor_cd := 12.0
var _beam_cd := 3.0
var _summon_cd := 10.0
var _apoc_cd := 8.0
var _pylons_due := -1.0
var _fall_due := false
var _attacks := 0
var _hit_t := {}                # player -> last tick time (sweep / beam)
var _beam_pt := Vector3.ZERO
var _yaw_goal := 0.0

# rig
var _model: Node3D
var _n := {}                    # node name -> Node3D
var _torso: Node3D
var _head: Node3D
var _jaw: Node3D
var _ribs := []
var _upper := []
var _fore := []
var _hand := []
var _fingers := [[], []]
var _wrist := [Vector3.ZERO, Vector3.ZERO]
var _wrist_init := false
var _lean := 0.0
var _rise := -48.0
var _mats := {}
var _beam_mesh: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _apoc_orb: MeshInstance3D
var _apoc_mat: StandardMaterial3D

func _init() -> void:
	super._init()
	enemy_id = "abaddon"
	boss_name = "ABADDON, THE HOLLOW TITAN"
	max_hp = 600.0
	flying = true
	body_height = 6.0
	head_radius = 0.5
	body_radius = 1.0
	hit_radius = 1.0
	move_speed = 0.0
	body_color = Color(0.08, 0.07, 0.08)
	head_color = Color(0.7, 0.65, 0.55)
	phase_thresholds = []    # phases are driven by the fight (hands broken / 25%)
	intro_time = 6.5
	phase_time = 3.2

func _ready() -> void:
	super._ready()
	add_to_group("megaboss")
	collision_layer = 0
	for c in get_children():
		if c is Area3D and c.has_meta("enemy"):
			c.collision_layer = 0          # the titan itself can't be shot: only its parts
	damage_taken_mult = 0.0
	_base_dtm = 0.0
	hand_hp = [max_hp / 6.0, max_hp / 6.0]
	global_position = Vector3.ZERO
	var look: Vector3 = Game.map.get_player_spawn().origin if Game.map and Game.map.has_method("get_player_spawn") else Vector3(0, 0, 40)
	rotation.y = atan2(-look.x, -look.z)   # rise facing the players
	_yaw_goal = rotation.y
	if not Game.autotest:
		Events.hud_message.emit("ABADDON, THE HOLLOW TITAN\nRISES FROM THE MAW", 4.0)
	if player:
		player.add_trauma(0.6)

func knock_scale() -> float:
	return 0.0

func _should_face_player() -> bool:
	return false

# ------------------------------------------------------------------ model
func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	var scene: PackedScene = load(MODEL)
	_model = scene.instantiate()
	_model.name = "Titan"
	visual.add_child(_model)
	for nd in _model.find_children("*", "Node3D", true, false):
		_n[str(nd.name)] = nd
	# animated emissive materials (shared per name)
	for key in ["magma", "eye", "heart", "core"]:
		var col: Color = {"magma": Color(1.0, 0.32, 0.06), "eye": Color(1.0, 0.75, 0.25),
			"heart": Color(1.0, 0.12, 0.08), "core": Color(1.0, 0.45, 0.1)}[key]
		var m := Mk.mat(col, 4.0)
		_mats[key] = m
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var key := str(sm.resource_name) if sm else ""
			if _mats.has(key):
				mi.set_surface_override_material(i, _mats[key])
	_torso = _n.get("Torso")
	_head = _n.get("Head")
	_jaw = _n.get("Jaw")
	_ribs = [_n.get("RibsL"), _n.get("RibsR")]
	for side in ["L", "R"]:
		_upper.append(_n.get("Arm%s_Upper" % side))
		_fore.append(_n.get("Arm%s_Fore" % side))
		_hand.append(_n.get("Arm%s_Hand" % side))
	for i in 2:
		var side: String = ["L", "R"][i]
		for k in 4:
			_fingers[i].append(_n.get("Arm%s_F%d" % [side, k + 1]))
		_fingers[i].append(_n.get("Arm%s_Thumb" % side))
	# beam + apocalypse orb (hidden until used)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.albedo_color = Color(1.0, 0.55, 0.2, 0.85)
	_beam_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 1.2, 1.0)
	_beam_mesh.mesh = bm
	_beam_mesh.material_override = _beam_mat
	_beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mesh.top_level = true
	_beam_mesh.visible = false
	visual.add_child(_beam_mesh)
	_apoc_mat = Mk.mat(Color(1.0, 0.85, 0.5), 6.0, true)
	_apoc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_apoc_mat.albedo_color = Color(1.0, 0.8, 0.5, 0.7)
	_apoc_orb = Mk.sphere(1.0, _apoc_mat)
	_apoc_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apoc_orb.top_level = true
	_apoc_orb.visible = false
	visual.add_child(_apoc_orb)

## World points the rest of the game needs.
func chest_point() -> Vector3:
	return _torso.global_transform * Vector3(0, 18.0, -10.0) if _torso else global_position + Vector3.UP * 18.0

func eye_point() -> Vector3:
	return _head.global_transform * Vector3(0, 5.6, -8.6) if _head else global_position + Vector3.UP * 36.0

func crown_point() -> Vector3:
	return _head.global_transform * Vector3(0, 16.5, -2.0) if _head else global_position + Vector3.UP * 48.0

func mouth_point() -> Vector3:
	return _jaw.global_transform * Vector3(0, -0.5, -4.5) if _jaw else global_position + Vector3(0, 3, -26)

func core_point(i: int) -> Vector3:
	return _hand[i].global_transform * Vector3(0, -2.2, 2.6) if _hand[i] else global_position

func head_position() -> Vector3:   # coins / aim helpers
	return eye_point()

# ------------------------------------------------------------------ helpers
func _local(v: Vector3) -> Vector3:
	return global_transform * v

func _floor_at(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)

## Clamp a point onto the walkable ring.
func _on_ring(p: Vector3, inner := RING_IN, outer := RING_OUT) -> Vector3:
	var f := Vector2(p.x, p.z)
	var r := clampf(f.length(), inner, outer)
	var d := f.normalized() if f.length() > 0.1 else Vector2(0, 1)
	return Vector3(d.x * r, 0.0, d.y * r)

func _ring_at(r: float, ang: float) -> Vector3:
	return Vector3(sin(ang) * r, 0.0, cos(ang) * r)

func _pick_target() -> Node:
	var list := EnemyNet.players_alive()
	if list.is_empty():
		return player
	return list[randi() % list.size()]

func _set_params(d: Dictionary) -> void:
	_p = d
	EnemyNet.event(self, "_net_params", [d])

func _net_params(d: Dictionary) -> void:
	_p = d

func _hurt_tick(pl: Node, every: float) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_hit_t.get(pl, -9.0)) < every:
		return false
	_hit_t[pl] = now
	return true

# ------------------------------------------------------------------ parts (every peer)
func on_part_added(p: Node) -> void:
	parts.append(p)
	if p.enemy_id == "abaddon_heart":
		_heart = p

func on_part_destroyed(p: Node, _info: Dictionary) -> void:
	parts.erase(p)
	if net_puppet:
		return
	match str(p.enemy_id):
		"abaddon_core":
			var i: int = p.hand
			_cores[i] = null
			hand_hp[i] = 0.0
			hand_broken[i] = true
			EnemyNet.event(self, "_net_hand_broken", [i])
			_net_hand_broken(i)
			if hand_broken[0] and hand_broken[1] and phase == 1:
				_go_phase.call_deferred(2)
		"abaddon_pylon":
			if _pylons_alive() == 0 and phase >= 2:
				_fall_due = true
				Events.hud_message.emit("THE CHAINS BREAK", 2.0)

func _pylons_alive() -> int:
	return parts.filter(func(x): return is_instance_valid(x) and not x.dead and x.enemy_id == "abaddon_pylon").size()

## Damage from a core / heart (host).
func apply_part_damage(_p_node: Node, amount: float, info: Dictionary) -> void:
	if dead or net_puppet:
		return
	hp -= amount
	_flash = 1.0
	if phase == 2 and hp <= max_hp * 0.25:
		_go_phase.call_deferred(3)
	if hp <= 0.0:
		hp = 0.0
		die(info)

func _spawn_part(script: Script, pos: Vector3, hp_units: float) -> Node:
	var scene := get_tree().current_scene
	if not scene.has_method("spawn_enemy"):
		return null
	var e: Node = script.new()
	e.max_hp = hp_units / maxf(Tuning.enemy_hp_mult, 0.001)
	e.titan = self
	e.position = pos
	scene.add_child(e)
	return e

func _retire_part(p: Node) -> void:
	if p != null and is_instance_valid(p) and not p.dead:
		parts.erase(p)
		p.retire()

func _net_hand_broken(i: int) -> void:
	hand_broken[i] = true
	if _hand.size() > i and _hand[i]:
		var pos: Vector3 = core_point(i)
		var scene := get_tree().current_scene
		Mk.burst(scene, pos, Color(1.0, 0.45, 0.1), 60, 16.0, 0.25, 1.0, Vector3.UP, 180.0, -12.0)
		Mk.burst(scene, pos, Color(0.12, 0.1, 0.1), 40, 12.0, 0.4, 1.4, Vector3.UP, 120.0, -14.0)
		Mk.flash_light(scene, pos, Color(1.0, 0.5, 0.2), 10.0, 30.0, 0.5)
		bsnd("boss_death", 2.0, "brute_slam")
		Events.hud_message.emit("A HAND IS BROKEN", 2.0)
		if Game.player:
			Game.player.add_trauma(0.5)

# ------------------------------------------------------------------ phases
func _go_phase(n: int) -> void:
	if dead or phase >= n:
		return
	phase = n
	for i in 2:
		_retire_part(_cores[i])
		_cores[i] = null
	_retire_part(_heart)
	_heart = null
	_enter_phase(n)

func _phase_fx(n: int) -> void:
	super._phase_fx(n)
	var msg := "THE HANDS ARE BROKEN\nDESTROY THE PYLONS - STRIKE THE HEART" if n == 2 else "THE ABYSS AWAKENS\nHIDE FROM ITS GAZE"
	Events.hud_message.emit(msg, 4.0)

func _on_phase(n: int) -> void:
	attack_speed_mult = 1.0 if n == 2 else 1.25
	_pylons_due = phase_time + 0.6
	_fall_due = false
	if n == 3:
		_apoc_cd = 3.0
	for pl in parts.duplicate():
		if is_instance_valid(pl) and pl.enemy_id == "abaddon_pylon":
			_retire_part(pl)

func _raise_pylons() -> void:
	var count := 4 if phase == 2 else 3
	var off := randf() * TAU
	for k in count:
		var a := off + TAU * k / count
		var pos := _ring_at(40.0, a)
		_spawn_part(PYLON, pos, 22.0 * Tuning.enemy_hp_mult * (1.0 if phase == 2 else 1.3))
		EnemyNet.event(self, "_pylon_fx", [pos])
		_pylon_fx(pos)
	Events.hud_message.emit("PYLONS RISE - BREAK THE CHAINS", 2.0)

func _pylon_fx(pos: Vector3) -> void:
	Mk.burst(get_tree().current_scene, pos + Vector3.UP, Color(1.0, 0.3, 0.1), 30, 10.0, 0.15, 0.7, Vector3.UP, 60.0)

# ------------------------------------------------------------------ AI (host)
func _boss_ai(delta: float, _to_p: Vector3, _dist: float) -> Vector3:
	_slam_cd -= delta
	_sweep_cd -= delta
	_meteor_cd -= delta
	_beam_cd -= delta
	_summon_cd -= delta
	_apoc_cd -= delta
	tick_strikes(delta)
	if _pylons_due > 0.0:
		_pylons_due -= delta
		if _pylons_due <= 0.0 and phase >= 2 and state not in ["fall_wind", "fall", "fallen"]:
			_pylons_due = -1.0
			_raise_pylons()
	var tgt: Node = player
	if tgt != null and state in ["chase", "beam", "beam_wind", "apoc_wind"]:
		var d: Vector3 = tgt.global_position - global_position
		_yaw_goal = atan2(-d.x, -d.z)
	var turn := 0.5 if state == "beam" else (2.6 if state in ["slam_raise", "sweep_wind"] else 0.9)
	rotation.y = rotate_toward(rotation.y, _yaw_goal, delta * turn)
	EnemyNet.host_sync(self, delta, {"bp": _beam_pt.snapped(Vector3.ONE * 0.05)})
	match state:
		"chase":
			_choose(delta)
		"slam_raise":
			if state_time >= atk(SLAM_RAISE):
				_set_state("slam_hit")
		"slam_hit":
			if state_time >= SLAM_HIT:
				_slam_impact()
				var core: bool = phase == 1 and not hand_broken[int(_p["hand"])]
				_set_state("slam_rest" if core else "slam_rest_nc")
				if core:
					_spawn_core(int(_p["hand"]))
		"slam_rest":
			if state_time >= atk(SLAM_REST):
				_lift_core(int(_p["hand"]))
				_set_state("slam_lift")
		"slam_rest_nc":
			if state_time >= atk(SLAM_REST_NOCORE):
				_set_state("slam_lift")
		"slam_lift":
			if state_time >= atk(SLAM_LIFT):
				_set_state("chase")
		"sweep_wind":
			if state_time >= atk(SWEEP_WIND):
				_set_state("sweep")
		"sweep":
			_sweep_tick()
			if state_time >= SWEEP_T:
				_set_state("slam_lift")
		"meteor":
			if state_time >= atk(1.4):
				_meteors()
				_set_state("recover")
		"beam_wind":
			_beam_follow(delta, 4.0)
			if state_time >= atk(1.0):
				_set_state("beam")
				bsnd("rail_fire", 4.0, "", true)
		"beam":
			_beam_follow(delta, 8.5 if phase == 2 else 11.0)
			_beam_tick()
			if state_time >= BEAM_T:
				_set_state("recover")
		"summon":
			if state_time >= atk(1.0):
				_summon()
				_set_state("recover")
		"fall_wind":
			if state_time >= FALL_WIND:
				_set_state("fall")
		"fall":
			if state_time >= FALL_T:
				_fall_impact()
				_set_state("fallen")
		"fallen":
			if state_time >= (FALLEN_T if phase == 2 else FALLEN_T - 2.0):
				_retire_part(_heart)
				_heart = null
				_set_state("rise")
				bsnd("boss_roar", 4.0, "", true)
		"rise":
			if state_time >= RISE_T:
				_set_state("recover")
				_pylons_due = 1.0
		"apoc_wind":
			if state_time >= APOC_WIND:
				_apocalypse()
				_set_state("recover")
		"recover":
			if state_time >= atk(0.9):
				_set_state("chase")
	return Vector3.ZERO

func _choose(_delta: float) -> void:
	if _fall_due:
		_fall_due = false
		_start_fall()
		return
	if phase == 3 and _apoc_cd <= 0.0:
		_apoc_cd = atk(24.0)
		_set_state("apoc_wind")
		bsnd("boss_roar", 6.0, "", true)
		Events.hud_message.emit("APOCALYPSE\nHIDE BEHIND A MONOLITH!", APOC_WIND)
		EnemyNet.event(self, "_net_msg", ["APOCALYPSE\nHIDE BEHIND A MONOLITH!", APOC_WIND])
		return
	var pylons_up := phase >= 2 and _pylons_alive() > 0
	if _meteor_cd <= 0.0:
		_meteor_cd = atk(13.0 if phase == 1 else 11.0)
		_set_state("meteor")
		bsnd("boss_roar", 2.0, "", true)
		return
	if pylons_up and _beam_cd <= 0.0:
		_beam_cd = atk(9.0)
		var t: Node = _pick_target()
		player = t
		_beam_pt = _floor_at(global_position.lerp(t.global_position, 0.6))
		_set_state("beam_wind")
		snd("windup", 6.0, "windup")
		return
	if phase >= 2 and _summon_cd <= 0.0:
		_summon_cd = atk(16.0)
		_set_state("summon")
		return
	if _sweep_cd <= 0.0 and _attacks % 3 == 2:
		_sweep_cd = atk(9.0)
		_start_sweep()
		return
	if _slam_cd <= 0.0:
		_slam_cd = atk(1.2 if phase == 1 else 4.0)
		_start_slam()

## Hand slam on the target (alternating hands; a broken hand still slams, without a core).
func _start_slam() -> void:
	_attacks += 1
	var t: Node = _pick_target()
	player = t
	var i := _next_hand
	if phase == 1 and hand_broken[i] and not hand_broken[1 - i]:
		i = 1 - i
	_next_hand = 1 - i
	var aim: Vector3 = t.global_position + t.velocity * 0.35
	var tp := _on_ring(aim, RING_IN, RING_OUT - 2.5)
	var d := tp - global_position
	_yaw_goal = atan2(-d.x, -d.z) + (0.25 if i == 1 else -0.25)   # turn so the slamming arm is in front
	var dir := Vector3(d.x, 0, d.z).normalized()
	_set_params({"hand": i, "target": tp, "dir": dir})
	ground_marker(tp + dir * 2.0, SLAM_RADIUS, atk(SLAM_RAISE) + SLAM_HIT, Color(1.0, 0.25, 0.05))
	_set_state("slam_raise")
	bsnd("boss_roar", 0.0, "windup", true)

func _slam_impact() -> void:
	var tp: Vector3 = _p["target"]
	var dir: Vector3 = _p["dir"]
	var c := tp + dir * 2.0
	hurt_in_radius(c, SLAM_RADIUS, SLAM_DAMAGE, 6.0, Vector3.UP * 12.0)
	EnemyNet.shockwave({"damage": dmg(SHOCK_DAMAGE), "max_radius": 32.0, "position": c + Vector3.UP * 0.05})
	EnemyNet.event(self, "_impact_fx", [c, 1.0])
	_impact_fx(c, 1.0)

func _impact_fx(c: Vector3, size: float) -> void:
	var scene := get_tree().current_scene
	Mk.burst(scene, c + Vector3.UP * 0.5, Color(0.25, 0.2, 0.2), int(60 * size), 16.0 * size, 0.35, 1.2, Vector3.UP, 70.0, -14.0)
	Mk.burst(scene, c + Vector3.UP * 0.5, Color(1.0, 0.4, 0.1), int(30 * size), 12.0 * size, 0.15, 0.6, Vector3.UP, 90.0, -8.0)
	Mk.flash_light(scene, c + Vector3.UP * 2.0, Color(1.0, 0.5, 0.2), 8.0, 26.0 * size, 0.3)
	if Sfx.has_sound("boss_slam"):
		Sfx.play_at("boss_slam", c, 6.0)
	elif Sfx.has_sound("brute_slam"):
		Sfx.play_at("brute_slam", c, 6.0)
	var lp: Node = Game.player
	if lp and is_instance_valid(lp):
		lp.add_trauma(clampf(1.0 - lp.global_position.distance_to(c) / 60.0, 0.15, 0.8) * size)

func _spawn_core(i: int) -> void:
	_retire_part(_cores[i])
	var pos := core_point(i) - Vector3.UP * 1.3
	var core: Node = _spawn_part(CORE, pos, hand_hp[i])
	if core:
		core.hand = i
		_cores[i] = core
	Events.hud_message.emit("ITS EYE IS OPEN - SHOOT THE HAND!", 1.6)
	EnemyNet.event(self, "_net_msg", ["ITS EYE IS OPEN - SHOOT THE HAND!", 1.6])

func _lift_core(i: int) -> void:
	var c: Node = _cores[i]
	if c != null and is_instance_valid(c) and not c.dead:
		hand_hp[i] = c.hp
	_retire_part(c)
	_cores[i] = null

func _net_msg(text: String, time: float) -> void:
	Events.hud_message.emit(text, time)

## Palm sweep along an arc of the ring through the target.
func _start_sweep() -> void:
	_attacks += 1
	var t: Node = _pick_target()
	player = t
	var tp := _on_ring(t.global_position, RING_IN + 2.0, RING_OUT - 4.0)
	var r := Vector2(tp.x, tp.z).length()
	var ang := atan2(tp.x, tp.z)
	var i := _next_hand
	_next_hand = 1 - i
	var span := 1.3
	var a0 := ang - span * (1.0 if i == 1 else -1.0)
	var a1 := ang + span * (1.0 if i == 1 else -1.0)
	_yaw_goal = atan2(-tp.x, -tp.z)
	_set_params({"hand": i, "r": r, "a0": a0, "a1": a1})
	for k in 9:   # telegraph along the arc
		var a := lerpf(a0, a1, k / 8.0)
		ground_marker(_ring_at(r, a), 4.5, atk(SWEEP_WIND) + k * SWEEP_T / 8.0, Color(1.0, 0.4, 0.05))
	_set_state("sweep_wind")
	bsnd("boss_roar", 0.0, "windup", true)

func _sweep_pos() -> Vector3:
	var k := clampf(state_time / SWEEP_T, 0.0, 1.0)
	return _ring_at(float(_p.get("r", 30.0)), lerpf(float(_p.get("a0", 0.0)), float(_p.get("a1", 0.0)), k))

func _sweep_tick() -> void:
	var c := _sweep_pos()
	var tang := (_ring_at(float(_p["r"]), float(_p["a1"])) - _ring_at(float(_p["r"]), float(_p["a0"]))).normalized()
	for pl in EnemyNet.players_alive():
		var d: Vector3 = pl.global_position - c
		if Vector2(d.x, d.z).length() < 6.5 and d.y < 2.4 and _hurt_tick(pl, 1.0):
			EnemyNet.hurt(self, pl, SWEEP_DAMAGE, "abaddon")
			pl.add_impulse(tang * 22.0 + Vector3.UP * 8.0)
	if int(state_time * 20.0) % 3 == 0:
		EnemyNet.event(self, "_dust_fx", [c])
		_dust_fx(c)

func _dust_fx(c: Vector3) -> void:
	Mk.burst(get_tree().current_scene, c + Vector3.UP * 0.4, Color(0.3, 0.25, 0.25), 10, 7.0, 0.3, 0.7, Vector3.UP, 60.0, -8.0)

## Rocks from the sky on rings around every player.
func _meteors() -> void:
	var per := 5 if phase == 1 else 7
	for pl in EnemyNet.players_alive():
		queue_strike(_on_ring(pl.global_position + pl.velocity * 0.8), 1.8, 3.6, METEOR_DAMAGE, "meteor", Color(1.0, 0.35, 0.05))
		for k in per:
			var a := randf() * TAU
			var p: Vector3 = pl.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 12.0)
			queue_strike(_on_ring(p), 1.8 + randf() * 1.4, 3.6, METEOR_DAMAGE, "meteor", Color(1.0, 0.35, 0.05))

func _strike(s: Array) -> void:
	hurt_in_radius(s[0], s[2], s[3], 4.0, Vector3.UP * 8.0)
	EnemyNet.event(self, "_meteor_fx", [s[0]])
	_meteor_fx(s[0])

func _meteor_fx(g: Vector3) -> void:
	var scene := get_tree().current_scene
	var rock := Mk.sphere(1.4, Mk.mat(Color(0.25, 0.12, 0.08), 1.5), g + Vector3(6, 40, 4))
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(rock)
	var tw := rock.create_tween()
	tw.tween_property(rock, "global_position", g + Vector3.UP, 0.25)
	tw.tween_callback(rock.queue_free)
	Mk.tracer(scene, g + Vector3(6, 40, 4), g, Color(1.0, 0.45, 0.1), 0.5, 0.35)
	_impact_fx.call_deferred(g, 0.45)

## Eye beam: the end point on the ground chases the target.
func _beam_follow(delta: float, speed: float) -> void:
	if player == null:
		return
	var want := _floor_at(player.global_position)
	_beam_pt = _beam_pt.move_toward(want, speed * delta)

func _beam_end() -> Vector3:
	var from := eye_point()
	var to := _beam_pt + (_beam_pt - from).normalized() * 4.0
	var q := PhysicsRayQueryParameters3D.create(from, to, Mk.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3) if not hit.is_empty() else to

func _beam_tick() -> void:
	var from := eye_point()
	var end := _beam_end()
	for pl in EnemyNet.players_alive():
		var c: Vector3 = pl.global_position + Vector3.UP * 0.9
		var seg := end - from
		var t := clampf((c - from).dot(seg) / seg.length_squared(), 0.0, 1.0)
		if (from + seg * t).distance_to(c) < 1.6 and _hurt_tick(pl, 0.25):
			EnemyNet.hurt(self, pl, BEAM_DAMAGE, "abaddon")

## Minions (cap 10 alive besides the titan's parts).
func _summon() -> void:
	var alive := get_tree().get_nodes_in_group("enemy").filter(func(e): return not e.is_boss and not str(e.enemy_id).begins_with("abaddon")).size()
	if alive >= 10:
		return
	var pts: Array = Game.map.get_spawn_points() if Game.map else []
	pts.shuffle()
	var scene := get_tree().current_scene
	var n := mini(3 if phase == 2 else 5, pts.size())
	for k in n:
		var script: Script = GHOUL if (k % 2 == 0 or phase == 2) else HORNET
		var pos: Vector3 = pts[k] + (Vector3.UP * 6.0 if script == HORNET else Vector3.ZERO)
		if scene.has_method("spawn_enemy"):
			scene.spawn_enemy(script, pos, [])
		EnemyNet.event(self, "_pylon_fx", [pts[k]])
		_pylon_fx(pts[k])

## THE TITAN FALLS: rears back, then crashes its face onto the ring in front of it.
func _start_fall() -> void:
	var t: Node = _pick_target()
	var d: Vector3 = t.global_position - global_position
	_yaw_goal = atan2(-d.x, -d.z)
	rotation.y = _yaw_goal   # the fall commits to a direction
	var fwd := -global_basis.z
	var fp := Vector3(fwd.x, 0, fwd.z).normalized() * 31.0
	_set_params({"fall": fp})
	ground_marker(fp, 11.0, FALL_WIND + FALL_T, Color(1.0, 0.1, 0.05))
	_set_state("fall_wind")
	bsnd("boss_roar", 8.0, "", true)
	Events.hud_message.emit("THE TITAN FALLS", 2.0)
	EnemyNet.event(self, "_net_msg", ["THE TITAN FALLS", 2.0])

func _fall_impact() -> void:
	var fp: Vector3 = _p["fall"]
	hurt_in_radius(fp, 11.0, FALL_DAMAGE, 8.0, Vector3.UP * 14.0)
	EnemyNet.shockwave({"damage": dmg(SHOCK_DAMAGE), "max_radius": 40.0, "position": fp + Vector3.UP * 0.05})
	EnemyNet.event(self, "_impact_fx", [fp, 1.8])
	_impact_fx(fp, 1.8)
	_spawn_heart.call_deferred()

func _spawn_heart() -> void:
	if dead or state != "fallen":
		return
	_retire_part(_heart)
	var pos := mouth_point() - Vector3.UP * 2.5
	_heart = _spawn_part(HEART, pos, hp)
	Events.hud_message.emit("THE HEART IS EXPOSED - STRIKE NOW!", 2.5)
	EnemyNet.event(self, "_net_msg", ["THE HEART IS EXPOSED - STRIKE NOW!", 2.5])

## Crown nova: everyone the crown can see takes a huge hit (hide behind a monolith).
func _apocalypse() -> void:
	var from := crown_point()
	var space := get_world_3d().direct_space_state
	for pl in EnemyNet.players_alive():
		var to: Vector3 = pl.global_position + Vector3.UP * 1.2
		var q := PhysicsRayQueryParameters3D.create(from, to, Mk.LAYER_WORLD)
		if space.intersect_ray(q).is_empty():
			EnemyNet.hurt(self, pl, APOC_DAMAGE, "abaddon")
	EnemyNet.event(self, "_apoc_fx", [from])
	_apoc_fx(from)

func _apoc_fx(from: Vector3) -> void:
	var scene := get_tree().current_scene
	Mk.burst(scene, from, Color(1.0, 0.85, 0.5), 120, 40.0, 0.3, 1.5, Vector3.UP, 180.0)
	Mk.flash_light(scene, from, Color(1.0, 0.85, 0.5), 30.0, 140.0, 0.8)
	bsnd("boss_death", 6.0, "explosion")
	if Game.player:
		Game.player.add_trauma(0.9)

# ------------------------------------------------------------------ puppets
func net_extra(d: Dictionary) -> void:
	EnemyNet.apply_target(self, d)
	if d.has("bp"):
		_beam_pt = d["bp"]

# ------------------------------------------------------------------ posing (every peer)
func _animate(delta: float) -> void:
	if _torso == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var k := 1.0 - exp(-4.0 * delta)
	# rise out of the abyss during the intro, sink when dying
	var rise_goal := 0.0
	if state == "intro":
		rise_goal = lerpf(-48.0, 0.0, clampf(state_time / (intro_time - 0.8), 0.0, 1.0))
		_rise = rise_goal
	else:
		_rise = lerpf(_rise, rise_goal, k)
	_model.position.y = _rise + sin(t * 0.8) * 0.3
	# torso lean / head / jaw / ribs
	var lean := -6.0 + sin(t * 0.7) * 1.5
	var head := 0.0
	var jaw := 4.0 + absf(sin(t * 1.3)) * 3.0
	var ribs := 0.0 if phase == 1 else 14.0
	var drop := 0.0
	match state:
		"intro", "phase":
			lean = 8.0
			head = -15.0
			jaw = 38.0
		"slam_raise", "slam_hit", "slam_rest", "slam_rest_nc":
			lean = -_reach_lean()
			head = 12.0
		"slam_lift":
			lean = -12.0
		"sweep_wind", "sweep":
			lean = -26.0
			head = 14.0
		"meteor", "summon":
			lean = 10.0
			head = -20.0
			jaw = 30.0
		"beam_wind", "beam":
			lean = -12.0
			head = 18.0
			jaw = 20.0
		"fall_wind":
			lean = 14.0
			head = -25.0
			jaw = 40.0
		"fall", "fallen":
			lean = -FALL_LEAN
			head = 30.0
			jaw = 42.0
			ribs = 55.0
			drop = FALL_DROP
		"rise":
			lean = lerpf(-FALL_LEAN, -6.0, clampf(state_time / RISE_T, 0.0, 1.0))
			drop = lerpf(FALL_DROP, 0.0, clampf(state_time / RISE_T, 0.0, 1.0))
			head = 20.0
		"apoc_wind":
			lean = 12.0
			head = -30.0
			jaw = 45.0
	var lk := k
	if state == "fall":
		lk = 1.0 - exp(-10.0 * delta)
	_lean = lerpf(_lean, lean, lk)
	_torso.rotation.x = deg_to_rad(_lean)
	_torso.position.y = lerpf(_torso.position.y, drop, lk)
	_head.rotation.x = lerp_angle(_head.rotation.x, deg_to_rad(head), k)
	_jaw.rotation.x = lerp_angle(_jaw.rotation.x, deg_to_rad(jaw), k)
	for s in 2:
		if _ribs[s]:
			_ribs[s].rotation.y = lerp_angle(_ribs[s].rotation.y, deg_to_rad(ribs) * (-1.0 if s == 0 else 1.0), k)
	# arms
	for i in 2:
		var g := _hand_goal(i, t)
		var goal: Vector3 = g[0]
		if not _wrist_init:
			_wrist[i] = goal
		var fast := state == "slam_hit" and int(_p.get("hand", -1)) == i
		if fast:
			_wrist[i] = _wrist[i].move_toward(goal, 160.0 * delta)
		elif state == "sweep" and int(_p.get("hand", -1)) == i:
			_wrist[i] = _wrist[i].lerp(goal, 1.0 - exp(-14.0 * delta))
		else:
			_wrist[i] = _wrist[i].lerp(goal, 1.0 - exp(-3.2 * delta))
		_solve_arm(i, _wrist[i], g[1], g[2], g[3])
	_wrist_init = true
	# glow
	var pulse := 0.5 + 0.5 * sin(t * 2.0)
	_mats["magma"].emission_energy_multiplier = 3.0 + pulse * 2.0 + _windup_glow * 4.0 + (3.0 if phase == 3 else 0.0)
	_mats["eye"].emission_energy_multiplier = 5.0 + (8.0 if state in ["beam_wind", "beam"] else 0.0) + _flash * 4.0
	_mats["heart"].emission_energy_multiplier = 4.0 + absf(sin(t * 3.0)) * 4.0
	_mats["core"].emission_energy_multiplier = 0.4 if (hand_broken[0] and hand_broken[1]) else 4.0 + pulse * 3.0
	_update_beam()
	_update_apoc()

## Lean (degrees) the torso needs so the slamming arm reaches the target.
func _reach_lean() -> float:
	var tp: Vector3 = _p.get("target", global_position + Vector3(0, 0, -30))
	var r := Vector2(tp.x - global_position.x, tp.z - global_position.z).length()
	return lerpf(10.0, 44.0, clampf((r - RING_IN) / (RING_OUT - RING_IN), 0.0, 1.0))

## [wrist goal (world), finger direction, back-of-hand direction, finger curl] for hand i.
func _hand_goal(i: int, t: float) -> Array:
	var s := -1.0 if i == 0 else 1.0
	var fwd := -global_basis.z
	var right := global_basis.x
	var base := global_position + Vector3.UP * _rise
	var down_fwd := (fwd * 0.5 + Vector3.DOWN).normalized()
	var idle := [base + right * s * 14.0 + Vector3.UP * (13.0 + sin(t * 0.9 + i) * 1.0) + fwd * 12.0,
		(fwd * 0.6 + Vector3.DOWN * 0.8 + right * s * 0.2).normalized(), (fwd * -0.2 + Vector3.UP).normalized(), 0.75]
	if hand_broken[i]:
		idle = [base + right * s * 16.0 + Vector3.UP * 6.0 + fwd * 9.0, down_fwd, fwd.lerp(Vector3.UP, 0.3).normalized(), 0.25]
	var mine := int(_p.get("hand", -1)) == i
	match state:
		"intro":
			return [base + right * s * 15.0 + Vector3.UP * 2.6 + fwd * 23.0, fwd, Vector3.UP, 0.55]
		"phase":
			return [base + right * s * 27.0 + Vector3.UP * 27.0 + fwd * 4.0, (right * s + Vector3.UP * 0.5).normalized(), fwd * -1.0, 0.1]
		"slam_raise", "slam_hit", "slam_rest", "slam_rest_nc":
			if mine:
				var tp: Vector3 = _p["target"]
				var dir: Vector3 = _p["dir"]
				var wrist := tp - dir * 2.6 + Vector3.UP * 2.3
				match state:
					"slam_raise":
						var up := clampf(state_time / (SLAM_RAISE * 0.6), 0.0, 1.0)
						return [wrist + Vector3.UP * 20.0 * up - dir * 4.0 * up, dir, Vector3.UP, 0.1]
					"slam_hit":
						return [wrist, dir, Vector3.UP, 0.05]
					_:
						return [wrist + Vector3.UP * sin(state_time * 9.0) * 0.08, dir, Vector3.UP, 0.4]
		"sweep_wind", "sweep":
			if mine:
				var c := _sweep_pos() if state == "sweep" else _ring_at(float(_p["r"]), float(_p["a0"]))
				var radial := Vector3(c.x, 0, c.z).normalized()
				var h := 2.0 if state == "sweep" else 9.0
				return [c - radial * 2.6 + Vector3.UP * h, radial, Vector3.UP, 0.15]
		"meteor", "summon", "apoc_wind":
			var hi := 44.0 if state == "apoc_wind" else 40.0
			return [base + right * s * 22.0 + Vector3.UP * hi + fwd * 2.0, (Vector3.UP + right * s * 0.4).normalized(), -fwd, 0.3 if state != "apoc_wind" else 0.0]
		"fall_wind":
			return [base + right * s * 20.0 + Vector3.UP * 34.0 - fwd * 2.0, (Vector3.UP + right * s * 0.5).normalized(), -fwd, 0.2]
		"fall", "fallen":
			return [base + right * s * 15.0 + Vector3.UP * 2.4 + fwd * 23.0, (fwd + right * s * 0.5).normalized(), Vector3.UP, 0.6]
		"rise":
			return [base + right * s * 15.0 + Vector3.UP * 8.0 + fwd * 18.0, fwd, Vector3.UP, 0.6]
	return idle

## Two-bone IK: aim the upper arm + forearm so the wrist lands on `w`, then orient the hand.
func _solve_arm(i: int, w: Vector3, finger_dir: Vector3, back_dir: Vector3, curl: float) -> void:
	var up_n: Node3D = _upper[i]
	var fo_n: Node3D = _fore[i]
	var ha_n: Node3D = _hand[i]
	if up_n == null or fo_n == null or ha_n == null:
		return
	var s := -1.0 if i == 0 else 1.0
	var sh := up_n.global_position
	var to := w - sh
	var d := clampf(to.length(), absf(UPPER - FORE) + 0.5, UPPER + FORE - 0.3)
	var axis := to.normalized()
	var a := (UPPER * UPPER - FORE * FORE + d * d) / (2.0 * d)
	var h := sqrt(maxf(UPPER * UPPER - a * a, 0.0))
	# the elbow bulges outward, up and back (a gorilla slam)
	var pole := (global_basis.x * s * 1.0 + Vector3.UP * 0.6 + global_basis.z * 0.5).normalized()
	var pn := (pole - axis * pole.dot(axis))
	pn = pn.normalized() if pn.length() > 0.01 else Vector3.UP
	var elbow := sh + axis * a + pn * h
	var wrist := sh + axis * d
	up_n.global_basis = _bone_basis(elbow - sh, pn)
	fo_n.global_basis = _bone_basis(wrist - elbow, pn)
	# hand: fingers along -Y local, back of the hand (+Z) toward back_dir
	var y := -finger_dir.normalized()
	var z := back_dir - y * back_dir.dot(y)
	z = z.normalized() if z.length() > 0.01 else pn
	ha_n.global_basis = Basis(y.cross(z), y, z)
	var fl: Array = _fingers[i]
	for kk in fl.size():
		var f: Node3D = fl[kk]
		if f == null:
			continue
		if kk < 4:
			f.rotation = Vector3(curl * 1.3, 0, 0)
		else:
			f.rotation = Vector3(curl * 0.6, 0, -s * curl * 0.7)

## Basis whose -Y points along `bone` (the arm's rest direction), with +Z toward `hint`.
func _bone_basis(bone: Vector3, hint: Vector3) -> Basis:
	var y := -bone.normalized()
	var z := hint - y * hint.dot(y)
	z = z.normalized() if z.length() > 0.01 else Vector3.FORWARD
	return Basis(y.cross(z), y, z)

func _update_beam() -> void:
	if _beam_mesh == null:
		return
	var on := state in ["beam_wind", "beam"]
	_beam_mesh.visible = on
	if not on:
		return
	var from := eye_point()
	var end := _beam_end()
	_beam_mesh.global_position = (from + end) * 0.5
	_beam_mesh.look_at(end, Vector3.UP)
	var w := 0.25 if state == "beam_wind" else 1.0 + sin(Time.get_ticks_msec() * 0.03) * 0.15
	_beam_mesh.scale = Vector3(w, w, from.distance_to(end))
	_beam_mat.albedo_color.a = 0.35 if state == "beam_wind" else 0.9
	if state == "beam" and Engine.get_process_frames() % 4 == 0:
		Mk.burst(get_tree().current_scene, end, Color(1.0, 0.55, 0.2), 6, 8.0, 0.12, 0.4, Vector3.UP, 80.0)

func _update_apoc() -> void:
	if _apoc_orb == null:
		return
	var on := state == "apoc_wind"
	_apoc_orb.visible = on
	if on:
		var k := clampf(state_time / APOC_WIND, 0.0, 1.0)
		_apoc_orb.global_position = crown_point()
		_apoc_orb.scale = Vector3.ONE * (1.0 + k * k * 9.0)
		_apoc_mat.albedo_color.a = 0.4 + k * 0.5

# ------------------------------------------------------------------ death
func die(info: Dictionary) -> void:
	if dead:
		return
	for p in parts.duplicate():
		_retire_part(p)
	parts.clear()
	# the body stays behind and sinks into the abyss (the node itself is freed by EnemyBase.die)
	if _model != null and is_instance_valid(_model):
		var scene := get_tree().current_scene
		var xf := _model.global_transform
		visual.remove_child(_model)
		scene.add_child(_model)
		_model.global_transform = xf
		if _beam_mesh:
			_beam_mesh.visible = false
		_death_sequence(_model)
	# reward: everyone is healed and paid
	if Game.player and is_instance_valid(Game.player) and not Game.player.dead:
		Game.player.heal(9999.0)
	Run.style_points += 1500.0
	Events.hud_message.emit("ABADDON HAS FALLEN\n+1500 STYLE  ·  FULLY HEALED", 5.0)
	super.die(info)

func _death_sequence(m: Node3D) -> void:
	var scene := get_tree().current_scene
	var tw := m.create_tween()
	for k in 6:
		tw.tween_callback(func():
			if not is_instance_valid(m):
				return
			var p := m.global_position + Vector3(randf_range(-14, 14), randf_range(10, 40), randf_range(-8, 8))
			Mk.burst(scene, p, Color(1.0, 0.45, 0.1), 50, 18.0, 0.3, 1.2, Vector3.UP, 180.0, -10.0)
			Mk.flash_light(scene, p, Color(1.0, 0.5, 0.2), 12.0, 50.0, 0.4)
			if Sfx.has_sound("explosion"):
				Sfx.play_at("explosion", p, 6.0)
			if Game.player:
				Game.player.add_trauma(0.4))
		tw.tween_interval(0.45)
	tw.tween_property(m, "position:y", m.position.y - 80.0, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)
