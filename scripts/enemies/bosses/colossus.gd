extends BossBase
## THE IRON COLOSSUS (1.5.0): a huge, slow war-mech.
##   Triple stomp: three shockwave rings in a row (jump them).
##   Mortar barrage: shoulder mortars shell the ground around every player (rings, then blasts).
##   Sweep laser: a waist-high beam that spins a full turn around the mech (jump over it).
##   Phase 2 (60%): bigger, faster barrages. Phase 3 (25%): the laser becomes a cross (two beams).

const SHOCK_DAMAGE := 24.0
const SHELL_DAMAGE := 26.0
const SHELL_RADIUS := 3.0
const LASER_DAMAGE := 20.0
const LASER_LEN := 34.0
const LASER_TIME := 3.4
const LASER_H := 1.0
const WALK_SPEED := 3.6

var _stomp_cd := 2.0
var _mortar_cd := 4.5
var _laser_cd := 9.0
var _stomps_left := 0
var _stomp_t := 0.0
var _laser_hit := {}
var _beams: Node3D
var _beam_mats: Array = []
var _core_mat: StandardMaterial3D
var _legs: Array[Node3D] = []
var _torso: Node3D

func _init() -> void:
	super._init()
	enemy_id = "colossus"
	boss_name = "THE IRON COLOSSUS"
	max_hp = 80.0
	body_height = 5.6
	head_radius = 0.6
	body_radius = 1.3
	hit_radius = 1.6
	move_speed = WALK_SPEED
	body_color = Color(0.32, 0.33, 0.36)
	head_color = Color(0.25, 0.25, 0.28)
	phase_thresholds = [0.6, 0.25]

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"reactor": _core_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	var dark := Mk.mat(Color(0.15, 0.15, 0.17))
	dark.metallic = 0.7
	var hazard := Mk.mat(Color(0.95, 0.7, 0.1))
	_core_mat = Mk.mat(Color(1.0, 0.35, 0.1), 3.0)
	bm.metallic = 0.6
	bm.roughness = 0.45
	for s in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.name = "leg_l" if s < 0 else "leg_r"   # 1.9.0: named pivots for the Blender model
		hip.position = Vector3(s * 0.85, 2.4, 0)
		visual.add_child(hip)
		hip.add_child(Mk.box(Vector3(0.75, 1.3, 0.85), bm, Vector3(0, -0.6, 0)))       # thigh
		hip.add_child(Mk.cylinder(0.32, 0.9, dark, Vector3(0, -1.2, 0)))               # knee piston
		hip.add_child(Mk.box(Vector3(0.65, 1.1, 0.75), bm, Vector3(0, -1.75, 0.05)))   # shin
		hip.add_child(Mk.box(Vector3(1.0, 0.3, 1.4), dark, Vector3(0, -2.25, -0.15)))  # foot
		hip.add_child(Mk.box(Vector3(0.7, 0.12, 0.1), hazard, Vector3(0, -1.55, -0.42))) # hazard stripe
		_legs.append(hip)
	_torso = Node3D.new()
	_torso.name = "torso"
	_torso.position = Vector3(0, 2.6, 0)
	visual.add_child(_torso)
	_torso.add_child(Mk.box(Vector3(2.2, 0.6, 1.3), dark, Vector3(0, 0.1, 0)))           # pelvis
	_torso.add_child(Mk.box(Vector3(2.6, 1.7, 1.7), bm, Vector3(0, 1.2, 0)))             # hull
	_torso.add_child(Mk.box(Vector3(2.0, 0.5, 0.2), hazard, Vector3(0, 0.55, -0.86)))
	_torso.add_child(Mk.sphere(0.4, _core_mat, Vector3(0, 1.3, -0.82)))                 # reactor core
	_torso.add_child(Mk.cylinder(0.5, 0.1, dark, Vector3(0, 1.3, -0.86)))
	for k in 4:
		_torso.add_child(Mk.box(Vector3(0.12, 0.9, 0.12), dark, Vector3(-0.9 + k * 0.6, 1.25, 0.88)))   # back vents
	# shoulder mortar pods
	for s in [-1.0, 1.0]:
		_torso.add_child(Mk.box(Vector3(0.9, 0.7, 1.1), dark, Vector3(s * 1.55, 2.1, 0.1)))
		for k in 3:
			_torso.add_child(Mk.cylinder(0.12, 0.3, _core_mat, Vector3(s * 1.55 + (k - 1) * 0.25, 2.5, 0.1)))
		# arms: a cannon on each
		var arm := Mk.box(Vector3(0.6, 1.6, 0.6), bm, Vector3(s * 1.6, 0.95, 0))
		_torso.add_child(arm)
		_torso.add_child(Mk.cylinder(0.3, 1.3, dark, Vector3(s * 1.6, 0.0, -0.3)))
		_torso.add_child(Mk.box(Vector3(0.7, 0.2, 0.7), hazard, Vector3(s * 1.6, 1.7, 0)))
	# head: armoured cockpit with a visor strip
	_torso.add_child(Mk.box(Vector3(1.0, 0.7, 0.9), hm, Vector3(0, 2.4, -0.1)))
	_torso.add_child(Mk.box(Vector3(0.8, 0.12, 0.05), _core_mat, Vector3(0, 2.45, -0.57)))
	_torso.add_child(Mk.box(Vector3(0.08, 0.6, 0.08), dark, Vector3(0.4, 2.95, 0.2)))    # antenna
	# laser beams (hidden until the sweep)
	_beams = Node3D.new()
	_beams.position = Vector3(0, LASER_H, 0)
	visual.add_child(_beams)
	for k in 2:
		var bmat := Mk.mat(Color(1.0, 0.2, 0.1), 5.0, true)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.albedo_color = Color(1.0, 0.25, 0.1, 0.85)
		var beam := Mk.box(Vector3(LASER_LEN * 2.0, 0.22, 0.22), bmat)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.set_meta("keep", true)
		beam.rotation.y = k * PI * 0.5
		_beams.add_child(beam)
		_beam_mats.append(bmat)
	_beams.visible = false

func _laser_angle() -> float:
	return state_time / LASER_TIME * TAU if state == "laser" else 0.0

func _animate(_delta: float) -> void:
	if _torso == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var walk := sin(t * 3.5) * 0.3 if state == "chase" else 0.0
	for i in _legs.size():
		_legs[i].rotation.x = walk * (1.0 if i == 0 else -1.0)
	_torso.position.y = 2.6 + absf(walk) * 0.15
	if state == "stomp_windup":
		_torso.position.y = 2.6 + _windup_glow * 0.5
	_beams.visible = state in ["laser_windup", "laser"]
	if _beams.visible:
		_beams.rotation.y = _laser_angle()
		_beams.get_child(1).visible = phase >= 3
		for m in _beam_mats:
			var thin: bool = state == "laser_windup"
			m.albedo_color.a = 0.25 if thin else 0.9
		var sc := 0.3 if state == "laser_windup" else 1.0
		for b in _beams.get_children():
			b.scale = Vector3(1, sc, sc)
	_core_mat.emission_energy_multiplier = 3.0 + _windup_glow * 6.0

func _should_face_player() -> bool:
	return state not in ["intro", "laser_windup", "laser"]

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.15 if n == 2 else 1.25

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_stomp_cd -= delta
	_mortar_cd -= delta
	_laser_cd -= delta
	tick_strikes(delta)
	match state:
		"chase":
			if _laser_cd <= 0.0 and dist < LASER_LEN * 0.8:
				_set_state("laser_windup")
				bsnd("boss_roar", 2.0, "windup")
				return Vector3.ZERO
			if _stomp_cd <= 0.0 and dist < 22.0:
				_set_state("stomp_windup")
				snd("windup", 4.0, "windup")
				return Vector3.ZERO
			if _mortar_cd <= 0.0:
				_set_state("mortar_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			if dist > 10.0:
				return _nav_dir_to(player.global_position, delta) * move_speed
			return Vector3.ZERO
		"stomp_windup":
			_windup_glow = clampf(state_time / atk(0.7), 0.0, 1.0)
			if state_time >= atk(0.7):
				_stomps_left = 3
				_stomp_t = 0.0
				_set_state("stomping")
			return Vector3.ZERO
		"stomping":
			_stomp_t -= delta
			if _stomp_t <= 0.0 and _stomps_left > 0:
				_stomps_left -= 1
				_stomp_t = atk(0.5)
				_stomp()
			if _stomps_left <= 0 and _stomp_t <= 0.0:
				_stomp_cd = atk(6.0)
				_set_state("recover")
			return Vector3.ZERO
		"mortar_windup":
			_windup_glow = clampf(state_time / atk(0.6), 0.0, 1.0)
			if state_time >= atk(0.6):
				_barrage()
				_mortar_cd = atk(6.5)
				_set_state("recover")
			return Vector3.ZERO
		"laser_windup":
			_windup_glow = clampf(state_time / atk(1.0), 0.0, 1.0)
			if state_time >= atk(1.0):
				_laser_hit.clear()
				_set_state("laser")
				bsnd("rail_fire", 2.0, "", true)
			return Vector3.ZERO
		"laser":
			_laser_tick()
			if state_time >= LASER_TIME:
				_laser_cd = atk(11.0)
				_set_state("recover")
			return Vector3.ZERO
		"recover":
			if state_time >= atk(0.7):
				_set_state("chase")
			return Vector3.ZERO
	return Vector3.ZERO

func _stomp() -> void:
	EnemyNet.shockwave({"damage": dmg(SHOCK_DAMAGE), "max_radius": 26.0,
		"position": Vector3(global_position.x, ground_y(global_position) + 0.05, global_position.z)})
	flash(global_position + Vector3.UP, Color(1.0, 0.5, 0.2), 5.0, 16.0, 0.25)
	bsnd("boss_slam", 3.0, "brute_slam", true)
	if player:
		player.add_trauma(0.35)

func _barrage() -> void:
	var per := 3 + 2 * (phase - 1)
	for pl in EnemyNet.players_alive():
		queue_strike(pl.global_position + pl.velocity * 0.6, atk(1.3), SHELL_RADIUS, SHELL_DAMAGE, "shell", Color(1.0, 0.4, 0.05))
		for k in per - 1:
			var a := randf() * TAU
			var p: Vector3 = pl.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 8.0)
			queue_strike(p, atk(1.3) + randf() * 0.5, SHELL_RADIUS, SHELL_DAMAGE, "shell", Color(1.0, 0.4, 0.05))
	EnemyNet.event(self, "_launch_fx", [])
	_launch_fx()

func _strike(s: Array) -> void:
	EnemyNet.explode(s[0] + Vector3.UP * 0.3, s[2], 0.0, 0.0, 10.0, "colossus", Color(1.0, 0.5, 0.15))
	hurt_in_radius(s[0], s[2], s[3], 4.0)

func _laser_tick() -> void:
	if _beams == null:
		return
	var origin := global_position + Vector3.UP * LASER_H
	var now := Time.get_ticks_msec() * 0.001
	var dirs: Array = [_beams.global_basis.x.normalized()]
	if phase >= 3:
		dirs.append(_beams.global_basis.z.normalized())
	for pl in EnemyNet.players_alive():
		if now - float(_laser_hit.get(pl, -9.0)) < 0.5:
			continue
		var rel: Vector3 = pl.global_position - origin
		var feet := rel.y
		if feet > 0.35 or feet < -2.6:   # jumped over it (or far below)
			continue
		var flat := Vector3(rel.x, 0, rel.z)
		if flat.length() > LASER_LEN:
			continue
		for dir in dirs:
			var along: float = flat.dot(dir)
			var perp: float = (flat - dir * along).length()
			if perp < 0.9:
				_laser_hit[pl] = now
				EnemyNet.hurt(self, pl, LASER_DAMAGE, "colossus")
				break

func _launch_fx() -> void:
	var scene := get_tree().current_scene
	for s in [-1.0, 1.0]:
		var p: Vector3 = global_position + global_basis.x * s * 1.55 + Vector3.UP * 5.3
		Mk.burst(scene, p, Color(1.0, 0.6, 0.2), 16, 10.0, 0.12, 0.5, Vector3.UP, 30.0)
		Mk.flash_light(scene, p, Color(1.0, 0.5, 0.2), 5.0, 10.0, 0.15)
	if Sfx.has_sound("rocket_fire"):
		Sfx.play_at("rocket_fire", global_position + Vector3.UP * 5.0, 0.0)
