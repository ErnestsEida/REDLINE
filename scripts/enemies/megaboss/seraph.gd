extends MegabossBase
## MEGABOSS 2 (1.7.0): SERAPH-9, THE IRON ANGEL. Round 50 in THE HALO. A ~38 m mechanical angel that
## flies a wide orbit around the platform (model: tools/blender/build_seraph.py -> seraph.glb).
##   PHASE 1  ARMOR       - bullets spark off it. Its TORPEDOES home on you: PARRY one and it flies back
##                          into the nearest armour plate and breaks it. 4 plates -> phase 2. Also: blade fans
##                          (knee-high laser lines sweeping the deck - jump) and lance rain (lines of strikes).
##   PHASE 2  CORE        - the chest core is exposed but SHIELDED: a parried torpedo cracks the shield for
##                          10 s (shoot it then). Drones, orbital strikes, faster torpedoes.
##   PHASE 3  FALLEN ANGEL - (30%) it drops to the rim and fights from there: core always open, lance stabs
##                          across the deck, shockwave stomps, overloading deck sectors.

const PLATE := preload("res://scripts/enemies/megaboss/seraph_plate.gd")
const CORE := preload("res://scripts/enemies/megaboss/seraph_core.gd")
const TORPEDO := "res://scripts/enemies/megaboss/seraph_torpedo.gd"
const DRONE := preload("res://scripts/enemies/drone.gd")
const HORNET := preload("res://scripts/enemies/variants/hornet.gd")
const MODEL := "res://assets/models/bosses/seraph.glb"

const SIZE := 1.8           # the Blender model is ~38 m; scaled up to ~70 m in game
const ORBIT_R := 68.0
const ORBIT_Y := 32.0
const LAND_R := 58.0
const LAND_Y := 18.0
const TORP_DAMAGE := 30.0
const FAN_DAMAGE := 26.0
const LANCE_DAMAGE := 34.0
const ORBITAL_DAMAGE := 40.0
const STAB_DAMAGE := 55.0
const SHOCK_DAMAGE := 24.0
const SECTOR_DAMAGE := 30.0
const FAN_T := 2.4
const SHIELD_OPEN := 10.0

var _ang := 0.0              # orbit angle
var _ang_speed := 0.12
var _torp_cd := 2.0
var _fan_cd := 8.0
var _lance_cd := 5.0
var _orbital_cd := 6.0
var _summon_cd := 10.0
var _stab_cd := 2.0
var _stomp_cd := 5.0
var _sector_cd := 7.0
var _torps_left := 0
var _torp_t := 0.0
var shield_t := 0.0          # >0: core shield open (phase 2)
var _landed := false

# rig
var _body: Node3D
var _head: Node3D
var _halo: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _fore_l: Node3D
var _fore_r: Node3D
var _wings: Array = []
var _fan_mesh: Array = []
var _fan_mat: StandardMaterial3D
var _shield: MeshInstance3D
var _shield_mat: StandardMaterial3D

func _init() -> void:
	super._init()
	enemy_id = "seraph"
	boss_name = "SERAPH-9, THE IRON ANGEL"
	max_hp = 650.0
	body_color = Color(0.7, 0.72, 0.78)
	head_color = Color(0.8, 0.8, 0.85)
	intro_time = 5.5
	phase_time = 3.0

func _ready() -> void:
	super._ready()
	collision_mask = 0          # flies freely (positioned directly)
	var look: Vector3 = Game.map.get_player_spawn().origin if Game.map and Game.map.has_method("get_player_spawn") else Vector3(0, 0, 36)
	_ang = atan2(-look.x, -look.z)   # start on the far side, facing the players
	global_position = _orbit_pos(_ang) + Vector3.UP * 40.0
	_face_center()
	if not net_puppet:
		_raise_plates.call_deferred()
	if not Game.autotest:
		Events.hud_message.emit("SERAPH-9, THE IRON ANGEL\nDESCENDS", 4.0)

# ------------------------------------------------------------------ model
func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	load_model(MODEL, {"glow": Color(0.4, 0.85, 1.0), "core": Color(0.5, 0.9, 1.0), "visor": Color(1.0, 0.25, 0.2)})
	_model.scale = Vector3.ONE * SIZE
	_body = _n.get("Body")
	_head = _n.get("Head")
	_halo = _n.get("Halo")
	_arm_l = _n.get("ArmL_Upper")
	_arm_r = _n.get("ArmR_Upper")
	_fore_l = _n.get("ArmL_Fore")
	_fore_r = _n.get("ArmR_Fore")
	for side in ["L", "R"]:
		for k in 3:
			_wings.append(_n.get("Wing%s%d" % [side, k + 1]))
	_fan_mat = StandardMaterial3D.new()
	_fan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fan_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fan_mat.albedo_color = Color(0.5, 0.9, 1.0, 0.85)
	for k in 3:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, 0.35, 1.0)
		m.mesh = bm
		m.material_override = _fan_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.top_level = true
		m.visible = false
		visual.add_child(m)
		_fan_mesh.append(m)
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.albedo_color = Color(0.4, 0.8, 1.0, 0.35)
	_shield = Mk.sphere(3.2, _shield_mat)
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield.visible = false
	var core_n: Node3D = _n.get("Core")
	if core_n:
		core_n.add_child(_shield)
		_shield.position = Vector3(0, 0, -1.0)

func chest_point() -> Vector3:
	var c: Node3D = _n.get("Core")
	return c.global_position if c else global_position + Vector3.UP * 6.0

func cannon_point() -> Vector3:
	return _fore_l.global_transform * Vector3(0, -15.0, 0) if _fore_l else global_position

func head_position() -> Vector3:
	return chest_point()

## Puppet parts: nearest plate node / the core node.
func anchor_for(part: Node) -> Array:
	var names: Array = ["Core"] if part.enemy_id == "seraph_core" else ["Plate1", "Plate2", "Plate3", "Plate4"]
	var best: Node3D = null
	var bd := INF
	for nm in names:
		var nd: Node3D = _n.get(nm)
		if nd == null or not nd.visible:
			continue
		var d := nd.global_position.distance_to(part.global_position + Vector3.UP * part.body_height * 0.5)   # (world units)
		if d < bd:
			bd = d
			best = nd
	return [best, Vector3.DOWN * part.body_height * 0.5 / SIZE] if best else []

# ------------------------------------------------------------------ helpers
func _orbit_pos(a: float) -> Vector3:
	return Vector3(sin(a) * ORBIT_R, ORBIT_Y, cos(a) * ORBIT_R)

func _face_center() -> void:
	var d := -global_position
	rotation.y = atan2(-d.x, -d.z)

func _ring(r: float, a: float) -> Vector3:
	return Vector3(sin(a) * r, 0.0, cos(a) * r)

func _on_deck(p: Vector3, outer := 41.0) -> Vector3:
	var f := Vector2(p.x, p.z)
	if f.length() > outer:
		f = f.normalized() * outer
	return Vector3(f.x, 0.0, f.y)

# ------------------------------------------------------------------ parts
func _raise_plates() -> void:
	for k in 4:
		var nd: Node3D = _n.get("Plate%d" % (k + 1))
		if nd == null:
			continue
		spawn_part(PLATE, nd.global_position + Vector3.DOWN * 3.2, 1.0, {"anchor": nd, "anchor_off": Vector3.DOWN * 3.2 / SIZE})

func _part_destroyed(p: Node, info: Dictionary) -> void:
	match str(p.enemy_id):
		"seraph_plate":
			var nd: Node3D = p.anchor
			var nm := str(nd.name) if nd else ""
			EnemyNet.event(self, "_net_plate_off", [nm])
			_net_plate_off(nm)
			apply_part_damage(p, max_hp * 0.06, info)
			if parts_of("seraph_plate").is_empty() and phase == 1:
				go_phase.call_deferred(2)

func _net_plate_off(nm: String) -> void:
	var nd: Node3D = _n.get(nm)
	if nd == null:
		return
	nd.visible = false
	var scene := get_tree().current_scene
	Mk.burst(scene, nd.global_position, Color(0.8, 0.85, 0.9), 50, 16.0, 0.3, 1.2, Vector3.UP, 180.0, -12.0)
	Mk.burst(scene, nd.global_position, Color(0.4, 0.85, 1.0), 30, 12.0, 0.15, 0.6, Vector3.UP, 180.0)
	Mk.flash_light(scene, nd.global_position, Color(0.5, 0.9, 1.0), 10.0, 30.0, 0.4)
	bsnd("boss_death", 2.0, "explosion")
	Events.hud_message.emit("ARMOUR BREACHED", 1.6)
	if Game.player:
		Game.player.add_trauma(0.4)

func core_shielded() -> bool:
	return phase == 2 and shield_t <= 0.0

func break_shield() -> void:
	shield_t = SHIELD_OPEN
	apply_part_damage(null, max_hp * 0.03, {"source": "parry"})
	EnemyNet.event(self, "_net_shield_fx", [])
	_net_shield_fx()
	msg("SHIELD DOWN - SHOOT THE CORE!", 2.0)

func _net_shield_fx() -> void:
	var c := chest_point()
	Mk.burst(get_tree().current_scene, c, Color(0.5, 0.9, 1.0), 60, 18.0, 0.15, 0.8, Vector3.UP, 180.0)
	Mk.flash_light(get_tree().current_scene, c, Color(0.5, 0.9, 1.0), 14.0, 40.0, 0.5)
	bsnd("boss_roar", 4.0, "")

func _after_part_damage() -> void:
	if phase == 2 and hp <= max_hp * 0.30:
		go_phase.call_deferred(3)

func _on_phase(n: int) -> void:
	attack_speed_mult = 1.15 if n == 2 else 1.3
	if n == 2:
		spawn_part(CORE, chest_point() + Vector3.DOWN * 3.0, hp, {"anchor": _n.get("Core"), "anchor_off": Vector3.DOWN * 3.0 / SIZE})
		shield_t = 0.0
	if n == 3:
		shield_t = 0.0
		_landed = false

func _phase_fx(n: int) -> void:
	super._phase_fx(n)
	var t := "ARMOUR GONE - BREAK ITS SHIELD WITH ITS OWN TORPEDOES" if n == 2 else "THE ANGEL FALLS - ITS CORE IS OPEN"
	Events.hud_message.emit(t, 4.0)

# ------------------------------------------------------------------ AI (host)
func _boss_ai(delta: float, _to_p: Vector3, _dist: float) -> Vector3:
	for k in ["_torp_cd", "_fan_cd", "_lance_cd", "_orbital_cd", "_summon_cd", "_stab_cd", "_stomp_cd", "_sector_cd"]:
		set(k, float(get(k)) - delta)
	if shield_t > 0.0:
		shield_t -= delta
		if shield_t <= 0.0 and phase == 2:
			msg("THE SHIELD IS BACK", 1.5)
	tick_strikes(delta)
	_fly(delta)
	if state == "fan":
		_fan_tick()
	match state:
		"chase":
			_choose()
		"torp_wind":
			if state_time >= atk(0.7):
				_torps_left = (3 if phase == 1 else 4) + (1 if phase == 3 else 0)
				_torp_t = 0.0
				_set_state("torps")
		"torps":
			_torp_t -= delta
			if _torp_t <= 0.0 and _torps_left > 0:
				_torp_t = atk(0.55)
				_torps_left -= 1
				_fire_torpedo()
			if _torps_left <= 0 and _torp_t <= 0.0:
				_torp_cd = atk(5.0 if phase == 1 else 6.0)
				_set_state("recover")
		"fan_wind":
			if state_time >= atk(1.3):
				_set_state("fan")
				bsnd("rail_fire", 4.0, "", true)
		"fan":
			if state_time >= FAN_T:
				_set_state("recover")
		"lance_wind", "orbital_wind", "summon", "stomp_wind", "sector_wind":
			if state_time >= atk(0.9):
				match state:
					"lance_wind":
						_lance_rain()
					"orbital_wind":
						_orbital()
					"summon":
						summon([DRONE, HORNET], 4 if phase == 2 else 6)
					"stomp_wind":
						_stomp()
					"sector_wind":
						_sectors()
				_set_state("recover")
		"stab_wind":
			if state_time >= atk(1.2):
				_stab()
				_set_state("recover")
		"land":
			if state_time >= 2.2:
				_landed = true
				impact_fx(_floor_at(global_position) + Vector3(0, 0, 0), 1.6, Color(0.5, 0.9, 1.0))
				EnemyNet.shockwave({"damage": dmg(SHOCK_DAMAGE), "max_radius": 50.0, "position": _on_deck(global_position, 43.0) + Vector3.UP * 0.05})
				_set_state("recover")
		"recover":
			if state_time >= atk(0.8):
				_set_state("chase")
	EnemyNet.host_sync(self, delta, {"sh": shield_t > 0.0})
	return Vector3.ZERO

## Flying continues through the intro / phase roars (BossBase skips _boss_ai then).
func _ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	if state in ["intro", "phase"]:
		_fly(delta)
	return super._ai(delta, to_p, dist)

func _net_extra(d: Dictionary) -> void:
	if d.has("sh"):
		shield_t = 1.0 if d["sh"] else 0.0

func _fly(delta: float) -> void:
	var want: Vector3
	if phase == 3:
		if not _landed and state not in ["phase", "land"]:
			_set_state("land")
		var t: Node = player
		if t != null and state in ["chase", "recover", "stab_wind", "land"]:
			var a: float = atan2(t.global_position.x, t.global_position.z)
			_ang = rotate_toward(_ang, a, delta * 0.35)
		want = _ring(LAND_R, _ang) + Vector3.UP * LAND_Y
	else:
		var spd := _ang_speed * (0.25 if state in ["fan", "fan_wind", "torps"] else 1.0)
		_ang += spd * delta
		want = _orbit_pos(_ang) + Vector3.UP * sin(state_time * 0.7) * 2.0
	var k := 1.0 - exp(-(1.2 if state != "intro" else 1.6) * delta)
	global_position = global_position.lerp(want, k)
	var d := -global_position
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-3.0 * delta))

func _choose() -> void:
	if phase == 3:
		if _sector_cd <= 0.0:
			_sector_cd = atk(9.0)
			_set_state("sector_wind")
			bsnd("boss_roar", 2.0, "", true)
		elif _stab_cd <= 0.0:
			_stab_cd = atk(4.0)
			_start_stab()
		elif _stomp_cd <= 0.0:
			_stomp_cd = atk(6.0)
			_set_state("stomp_wind")
		elif _torp_cd <= 0.0:
			_set_state("torp_wind")
			snd("windup", 4.0, "windup")
		return
	if _torp_cd <= 0.0:
		_set_state("torp_wind")
		snd("windup", 4.0, "windup")
	elif _fan_cd <= 0.0:
		_fan_cd = atk(9.0)
		_start_fan()
	elif phase == 2 and _orbital_cd <= 0.0:
		_orbital_cd = atk(8.0)
		_set_state("orbital_wind")
	elif phase == 2 and _summon_cd <= 0.0:
		_summon_cd = atk(15.0)
		_set_state("summon")
	elif _lance_cd <= 0.0:
		_lance_cd = atk(7.0)
		_set_state("lance_wind")
		snd("windup", 2.0, "windup")

func _fire_torpedo() -> void:
	var t: Node = _pick_target()
	var from := cannon_point()
	var dir: Vector3 = (t.global_position + Vector3.UP * 6.0 - from).normalized()
	EnemyNet.projectile({"velocity": dir * (16.0 if phase == 1 else 19.0), "damage": dmg(TORP_DAMAGE), "radius": 0.9,
		"color": Color(1.0, 0.75, 0.25), "position": from, "target_peer": EnemyNet.peer_of(t)}, TORPEDO)
	EnemyNet.event(self, "_muzzle_fx", [from])
	_muzzle_fx(from)
	if _torps_left == (3 if phase == 1 else 4) - 1 and phase == 1:
		msg("PARRY THE TORPEDOES INTO ITS ARMOUR!", 2.0)

func _muzzle_fx(p: Vector3) -> void:
	Mk.burst(get_tree().current_scene, p, Color(1.0, 0.75, 0.3), 16, 10.0, 0.12, 0.4, Vector3.DOWN, 40.0)
	Mk.flash_light(get_tree().current_scene, p, Color(1.0, 0.8, 0.4), 6.0, 16.0, 0.15)
	if Sfx.has_sound("rocket_fire"):
		Sfx.play_at("rocket_fire", p, 4.0)

## Blade fan: knee-high laser lines sweeping across the deck from under the angel (jump them).
func _start_fan() -> void:
	var o := _on_deck(global_position, 43.0)
	var to_c := (-o).normalized()
	var base := atan2(to_c.x, to_c.z)
	var span := 0.9
	set_params({"origin": o, "a0": base - span, "a1": base + span, "n": 2 if phase == 1 else 3})
	for k in 7:
		var a := lerpf(base - span, base + span, k / 6.0)
		line_marker(o, o + Vector3(sin(a), 0, cos(a)) * 80.0, 0.8, atk(1.3), Color(0.4, 0.85, 1.0))
	_set_state("fan_wind")

func _fan_angles() -> Array:
	var n := int(_p.get("n", 2))
	var k := clampf(state_time / FAN_T, 0.0, 1.0) if state == "fan" else 0.0
	var a0: float = _p.get("a0", 0.0)
	var a1: float = _p.get("a1", 0.0)
	var out := []
	for i in n:
		var off := (i - (n - 1) * 0.5) * 0.35
		out.append(lerpf(a0, a1, k) + off if i % 2 == 0 else lerpf(a1, a0, k) + off)
	return out

func _fan_tick() -> void:
	var o: Vector3 = _p.get("origin", Vector3.ZERO)
	for a in _fan_angles():
		var d := Vector3(sin(a), 0, cos(a))
		for pl in EnemyNet.players_alive():
			var rel: Vector3 = pl.global_position - o
			var along := rel.dot(d)
			if along < 0.0 or along > 90.0:
				continue
			var perp := (Vector3(rel.x, 0, rel.z) - d * along).length()
			if perp < 1.0 and pl.global_position.y < 0.7 and hurt_tick(pl, 0.6):
				EnemyNet.hurt(self, pl, FAN_DAMAGE, "seraph")

## Lance rain: lines of strikes racing toward each player.
func _lance_rain() -> void:
	for pl in EnemyNet.players_alive():
		var tgt: Vector3 = _on_deck(pl.global_position + pl.velocity * 0.5)
		var from := _on_deck(tgt + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 18.0)
		var dir := (tgt - from).normalized()
		for k in 9:
			queue_strike(_on_deck(from + dir * (k * 3.6)), atk(0.8) + k * 0.1, 2.0, LANCE_DAMAGE, "lance", Color(0.4, 0.85, 1.0))

func _orbital() -> void:
	for pl in EnemyNet.players_alive():
		queue_strike(_on_deck(pl.global_position + pl.velocity * 0.6), 1.8, 6.0, ORBITAL_DAMAGE, "orbital", Color(0.5, 0.9, 1.0))
		for k in 2:
			var a := randf() * TAU
			queue_strike(_on_deck(pl.global_position + Vector3(cos(a), 0, sin(a)) * 10.0), 2.2, 6.0, ORBITAL_DAMAGE, "orbital", Color(0.5, 0.9, 1.0))
	msg("ORBITAL STRIKE", 1.2)

func _strike(s: Array) -> void:
	hurt_in_radius(s[0], s[2], s[3], 5.0, Vector3.UP * 8.0)
	EnemyNet.event(self, "_strike_fx", [s[0], s[4], s[2]])
	_strike_fx(s[0], s[4], s[2])

func _strike_fx(g: Vector3, kind: String, r: float) -> void:
	var scene := get_tree().current_scene
	var top := g + Vector3.UP * (60.0 if kind == "orbital" else 30.0)
	Mk.tracer(scene, top, g, Color(0.5, 0.9, 1.0), r * (0.5 if kind == "orbital" else 0.15), 0.3)
	Mk.burst(scene, g + Vector3.UP * 0.3, Color(0.5, 0.9, 1.0), int(10 + r * 5), 8.0 + r, 0.12, 0.5, Vector3.UP, 80.0)
	Mk.flash_light(scene, g + Vector3.UP, Color(0.5, 0.9, 1.0), 6.0, 10.0 + r * 3.0, 0.2)
	if kind == "sector":
		Mk.burst(scene, g + Vector3.UP * 0.3, Color(1.0, 0.3, 0.2), 14, 6.0, 0.12, 0.5, Vector3.UP, 60.0)
	if Sfx.has_sound("rail_fire"):
		Sfx.play_at("rail_fire", g, -8.0 if kind == "lance" else -2.0)

# ------------------------------------------------------------------ phase 3 (landed)
func _start_stab() -> void:
	var t: Node = _pick_target()
	player = t
	var o := _on_deck(global_position, 43.0)
	var dir: Vector3 = (_floor_at(t.global_position) - o).normalized()
	set_params({"stab_o": o, "stab_d": dir})
	line_marker(o, o + dir * 70.0, 4.0, atk(1.2), Color(1.0, 0.25, 0.1))
	_set_state("stab_wind")
	bsnd("boss_roar", 2.0, "windup", true)

func _stab() -> void:
	var o: Vector3 = _p["stab_o"]
	var dir: Vector3 = _p["stab_d"]
	for pl in EnemyNet.players_alive():
		var rel: Vector3 = pl.global_position - o
		var along := rel.dot(dir)
		var perp := (Vector3(rel.x, 0, rel.z) - dir * along).length()
		if along > 0.0 and along < 72.0 and perp < 2.2 and rel.y < 5.0:
			EnemyNet.hurt(self, pl, STAB_DAMAGE, "seraph")
			pl.add_impulse(dir * 18.0 + Vector3.UP * 8.0)
	for k in 8:
		EnemyNet.event(self, "_strike_fx", [o + dir * (k * 9.0), "lance", 2.0])
		_strike_fx(o + dir * (k * 9.0), "lance", 2.0)

func _stomp() -> void:
	var c := _on_deck(global_position, 43.0)
	EnemyNet.shockwave({"damage": dmg(SHOCK_DAMAGE), "max_radius": 60.0, "position": c + Vector3.UP * 0.05})
	impact_fx(c, 1.2, Color(0.5, 0.9, 1.0))

## Two deck sectors overload: rows of strikes covering two pie slices.
func _sectors() -> void:
	var off := randf() * TAU
	for s in 2:
		var a := off + s * PI + randf_range(-0.3, 0.3)
		for rr in [8.0, 17.0, 26.0, 35.0]:
			for j in [-1, 0, 1]:
				var aa: float = a + j * (3.2 / rr) * 2.0
				queue_strike(_ring(rr, aa), 1.6, 3.6, SECTOR_DAMAGE, "sector", Color(1.0, 0.25, 0.1))
	msg("THE DECK IS OVERLOADING", 1.4)

# ------------------------------------------------------------------ posing (every peer)
func _animate(_delta: float) -> void:
	if _body == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var spread := 0.15 + sin(t * 1.6) * 0.08
	var arm_l := Vector3(0.2, 0, -0.15)
	var arm_r := Vector3(0.2, 0, 0.15)
	var fore_r := Vector3(-0.2, 0, 0)
	var lean := 0.0
	match state:
		"intro":
			spread = 0.6
		"phase":
			spread = 0.8 + sin(t * 8.0) * 0.1
			arm_l = Vector3(-0.4, 0, -1.2)
			arm_r = Vector3(-0.4, 0, 1.2)
		"torp_wind", "torps":
			arm_l = Vector3(-1.3, 0, -0.3)   # cannon up at the deck
		"fan_wind", "fan":
			spread = 0.9
			lean = 0.25
		"lance_wind", "orbital_wind", "summon", "sector_wind":
			arm_r = Vector3(-2.6, 0, 0.3)   # lance raised to the sky
			spread = 0.5
		"stab_wind":
			arm_r = Vector3(-1.9, 0, 0.2)
			fore_r = Vector3(-0.3, 0, 0)
			lean = 0.2
		"stomp_wind":
			lean = -0.2
		"land":
			spread = 0.9
	if phase == 3:
		lean += 0.35
		spread *= 0.6
	_body.rotation.x = lerp_angle(_body.rotation.x, -lean, 0.08)
	_arm_l.rotation = _arm_l.rotation.lerp(arm_l, 0.12)
	_arm_r.rotation = _arm_r.rotation.lerp(arm_r, 0.12)
	_fore_r.rotation = _fore_r.rotation.lerp(fore_r, 0.12)
	for i in _wings.size():
		var w: Node3D = _wings[i]
		if w == null:
			continue
		var s := -1.0 if i < 3 else 1.0
		var k := i % 3
		w.rotation.z = lerp_angle(w.rotation.z, s * (spread * (1.0 - k * 0.25) + sin(t * 2.2 + k) * 0.06), 0.1)
		w.rotation.y = lerp_angle(w.rotation.y, s * -0.15 * k, 0.1)
	if _halo:
		_halo.rotation.z += 0.004 * (1.0 + phase)
	_mats["glow"].emission_energy_multiplier = 4.0 + _windup_glow * 5.0 + sin(t * 3.0) * 1.0
	_mats["core"].emission_energy_multiplier = 3.0 if phase == 1 else 7.0 + sin(t * 6.0) * 2.0
	_mats["visor"].emission_energy_multiplier = 6.0 + (6.0 if state in ["torp_wind", "stab_wind"] else 0.0)
	_shield.visible = phase == 2 and shield_t <= 0.0
	_update_fan()

func _update_fan() -> void:
	var on := state == "fan"
	var angs := _fan_angles() if on else []
	var o: Vector3 = _p.get("origin", Vector3.ZERO)
	for i in _fan_mesh.size():
		var m: MeshInstance3D = _fan_mesh[i]
		m.visible = on and i < angs.size()
		if m.visible:
			var d := Vector3(sin(angs[i]), 0, cos(angs[i]))
			var a := o + Vector3.UP * 0.5
			var b := a + d * 90.0
			m.global_position = (a + b) * 0.5
			m.look_at(b, Vector3.UP)
			m.scale = Vector3(1, 1, 90.0)

func _death_motion(m: Node3D, tw: Tween) -> void:
	var out := Vector3(m.global_position.x, 0, m.global_position.z).normalized()
	tw.tween_property(m, "global_position", m.global_position + out * 40.0 + Vector3.DOWN * 120.0, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "rotation:x", m.rotation.x - 1.2, 5.0)
