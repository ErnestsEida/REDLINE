extends BossBase
## THE BROODMOTHER (0.7.0): a giant armoured spider-queen with a glowing egg sac.
##   Acid fan (mid range): rears up, then sprays a fan of acid globs (parry them back!).
##   Brood: squats and lays eggs that hatch ghouls (and a hornet swarm from phase 2).
##   Pounce: marks your spot with a red ring, leaps onto it, lands with a shockwave (jump it).
##   Phase 2 (55%): bigger brood, wider fans. Phase 3 (20%): enraged, double pounces, 7-glob fans.

const GHOUL := preload("res://scripts/enemies/variants/ghoul.gd")
const HORNET := preload("res://scripts/enemies/variants/hornet.gd")
const WALK_SPEED := 6.5
const SPIT_DAMAGE := 16.0
const SHOCK_DAMAGE := 26.0
const LAND_DAMAGE := 32.0
const MAX_BROOD := 8

var _spit_cd := 2.0
var _lay_cd := 6.0
var _leap_cd := 5.0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _leap_time := 0.9
var _pounces_left := 0
var _legs: Array[Node3D] = []      # upper leg pivots
var _knees: Array[Node3D] = []
var _sac_mat: StandardMaterial3D
var _body_node: Node3D

func _init() -> void:
	super._init()
	enemy_id = "broodmother"
	boss_name = "THE BROODMOTHER"
	max_hp = 72.0
	body_height = 3.0
	head_radius = 0.6
	body_radius = 1.9
	hit_radius = 2.0
	move_speed = WALK_SPEED
	body_color = Color(0.16, 0.12, 0.14)
	head_color = Color(0.35, 0.1, 0.12)
	phase_thresholds = [0.55, 0.2]

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"sac": _sac_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	_sac_mat = Mk.mat(Color(0.55, 1.0, 0.2), 1.5)
	var chitin := Mk.mat(Color(0.1, 0.08, 0.1))
	var eye := Mk.mat(Color(1.0, 0.15, 0.1), 4.0)
	_body_node = Node3D.new()
	_body_node.name = "body"   # 1.9.0: named pivots for the Blender model
	visual.add_child(_body_node)
	# thorax + head + abdomen (egg sac) with glowing veins
	var thorax := Mk.sphere(1.0, bm, Vector3(0, 1.7, -0.6))
	thorax.scale = Vector3(1.4, 0.8, 1.3)
	_body_node.add_child(thorax)
	var head := Mk.sphere(0.6, hm, Vector3(0, 1.9, -1.9))
	head.scale = Vector3(1.1, 0.8, 1.0)
	_body_node.add_child(head)
	for i in 6:
		_body_node.add_child(Mk.sphere(0.09 + (0.04 if i < 2 else 0.0), eye, Vector3((i % 3 - 1) * 0.22, 2.05 + (i / 3) * 0.14, -2.4)))
	for s in [-1.0, 1.0]:   # fangs
		var f := Mk.box(Vector3(0.12, 0.6, 0.12), Mk.mat(Color(0.85, 0.8, 0.65)), Vector3(s * 0.25, 1.55, -2.35))
		f.rotation_degrees.x = -20.0
		_body_node.add_child(f)
	var abd := Mk.sphere(1.0, chitin, Vector3(0, 2.0, 1.4))
	abd.scale = Vector3(1.8, 1.5, 2.2)
	_body_node.add_child(abd)
	for i in 5:
		var v := Mk.box(Vector3(0.12, 0.08, 3.4), _sac_mat, Vector3((i - 2) * 0.55, 2.0 + 1.45 - absf(i - 2) * 0.25, 1.4))
		_body_node.add_child(v)
	_body_node.add_child(Mk.sphere(0.5, _sac_mat, Vector3(0, 1.3, 3.3)))   # spinneret glow
	# eight legs: hip pivot -> upper segment up/out -> knee pivot -> lower segment down to the ground
	for k in 8:
		var side := -1.0 if k < 4 else 1.0
		var idx := k % 4
		var hip := Node3D.new()
		hip.name = "hip%d" % k
		hip.position = Vector3(side * 0.9, 1.8, -1.2 + idx * 0.55)
		hip.rotation.y = side * (-0.9 + idx * 0.5) + (PI if side < 0 else 0.0)
		_body_node.add_child(hip)
		var up := Mk.box(Vector3(0.2, 0.2, 2.0), chitin, Vector3(0, 0.45, -0.9))
		up.rotation.x = -0.45
		hip.add_child(up)
		var knee := Node3D.new()
		knee.name = "knee%d" % k
		knee.position = Vector3(0, 0.9, -1.8)
		hip.add_child(knee)
		var low := Mk.box(Vector3(0.14, 2.9, 0.14), bm, Vector3(0, -1.35, -0.35))
		low.rotation.x = 0.25
		knee.add_child(low)
		knee.add_child(Mk.box(Vector3(0.1, 0.35, 0.1), Mk.mat(Color(0.85, 0.8, 0.65)), Vector3(0, -2.85, -0.7)))
		_legs.append(hip)
		_knees.append(knee)

func _animate(delta: float) -> void:
	if _body_node == null:
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	var t := Time.get_ticks_msec() * 0.001
	var gait := clampf(spd / WALK_SPEED, 0.0, 1.5)
	for i in _legs.size():
		var ph := t * 9.0 + (PI if i % 2 == 0 else 0.0) + i * 0.3
		_legs[i].rotation.x = sin(ph) * 0.35 * gait
		_knees[i].rotation.x = maxf(0.0, cos(ph)) * 0.3 * gait
	var rear := 0.0
	var squat := 0.0
	match state:
		"spit_windup":
			rear = clampf(state_time / atk(0.6), 0.0, 1.0)
		"lay_windup":
			squat = clampf(state_time / atk(1.0), 0.0, 1.0)
		"leap_windup":
			squat = clampf(state_time / atk(0.7), 0.0, 1.0) * 0.8
		"leap":
			rear = 0.4
	_body_node.rotation.x = lerpf(_body_node.rotation.x, rear * 0.35 - squat * 0.1, delta * 10.0)
	_body_node.position.y = lerpf(_body_node.position.y, -squat * 0.6 + sin(t * 2.0) * 0.05, delta * 10.0)
	_sac_mat.emission_energy_multiplier = 1.2 + squat * 4.0 + sin(t * 3.0) * 0.4

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.2
	speed_mult *= 1.15
	_lay_brood(4 if n == 2 else 3, n >= 2)

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_spit_cd -= delta
	_lay_cd -= delta
	_leap_cd -= delta
	var flat := Vector3(to_p.x, 0, to_p.z)
	match state:
		"chase":
			if _leap_cd <= 0.0 and dist > 7.0 and dist < 32.0:
				_pounces_left = 2 if phase >= 3 else 1
				_start_leap()
				return Vector3.ZERO
			if _lay_cd <= 0.0 and _brood_count() < MAX_BROOD:
				_set_state("lay_windup")
				bsnd("boss_roar", 0.0, "summon")
				return Vector3.ZERO
			if _spit_cd <= 0.0 and dist < 26.0 and has_los_to_player(global_position + Vector3.UP * 2.0):
				_set_state("spit_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			if dist > 6.0:
				return _nav_dir_to(player.global_position, delta) * WALK_SPEED
			return -flat.normalized() * WALK_SPEED * 0.5   # back off a little to set up the next attack
		"spit_windup":
			_windup_glow = clampf(state_time / atk(0.6), 0.0, 1.0)
			if state_time >= atk(0.6):
				_spit_fan(7 if phase >= 3 else (6 if phase == 2 else 5))
				_spit_cd = atk(2.6)
				_set_state("recover")
			return Vector3.ZERO
		"lay_windup":
			_windup_glow = clampf(state_time / atk(1.0), 0.0, 1.0)
			if state_time >= atk(1.0):
				_lay_brood(2 + phase, phase >= 2)
				_lay_cd = atk(11.0)
				_set_state("recover")
			return Vector3.ZERO
		"leap_windup":
			_windup_glow = clampf(state_time / atk(0.7), 0.0, 1.0)
			if state_time >= atk(0.7):
				_leap_from = global_position
				_set_state("leap")
				_knock.y = Tuning.gravity * _leap_time * 0.5
			return Vector3.ZERO
		"leap":
			var h := _leap_to - _leap_from
			h.y = 0.0
			if (state_time > 0.15 and is_on_floor()) or state_time > 2.0:
				_land()
				return Vector3.ZERO
			return h / _leap_time
		"recover":
			if state_time >= atk(0.7):
				if _pounces_left > 0 and player != null:
					_start_leap()
				else:
					_set_state("chase")
			return Vector3.ZERO
	return Vector3.ZERO

func _spit_fan(count: int) -> void:
	var from := global_position + Vector3.UP * 1.9 - global_basis.z * 2.4 * size_mult
	var target := player.global_position + Vector3.UP
	var dir := (target - from).normalized()
	var spread := 0.6 + 0.1 * phase
	for i in count:
		var a := lerpf(-spread, spread, float(i) / float(count - 1))
		shoot(from, dir.rotated(Vector3.UP, a) * 24.0, SPIT_DAMAGE, 0.35, Color(0.6, 1.0, 0.2))
	snd("attack", 2.0, "enemy_shoot")

func _brood_count() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e.has_meta("brood"):
			n += 1
	return n

func _lay_brood(count: int, hornets: bool) -> void:
	var scene := get_tree().current_scene
	count = mini(count, MAX_BROOD - _brood_count())
	for i in count:
		var a := TAU * i / maxf(count, 1) + randf() * 0.4
		var pos := global_position + Vector3(cos(a) * 3.5, 0.3, sin(a) * 3.5) + global_basis.z * 1.5
		var script: Script = HORNET if hornets and i == 0 else GHOUL
		if hornets and i == 0:
			pos.y += 2.5
		var e: Node = scene.spawn_enemy(script, pos, []) if scene.has_method("spawn_enemy") else null
		if e:
			e.set_meta("brood", true)
		EnemyNet.event(self, "_egg_fx", [pos])
		_egg_fx(pos)

func _egg_fx(pos: Vector3) -> void:
	Mk.burst(get_tree().current_scene, pos + Vector3.UP * 0.5, Color(0.6, 1.0, 0.25), 22, 6.0, 0.1, 0.5, Vector3.UP, 120.0, -6.0)

func _start_leap() -> void:
	_pounces_left -= 1
	_set_state("leap_windup")
	snd("windup", 4.0, "windup")
	var b := bounds()
	_leap_to = player.global_position
	_leap_to.x = clampf(_leap_to.x, b.position.x + 3.0, b.end.x - 3.0)
	_leap_to.z = clampf(_leap_to.z, b.position.z + 3.0, b.end.z - 3.0)
	_leap_to.y = ground_y(_leap_to)
	var d := Vector2(_leap_to.x - global_position.x, _leap_to.z - global_position.z).length()
	_leap_time = clampf(d / 24.0, 0.6, 1.1)
	ground_marker(_leap_to, 3.5, atk(0.7) + _leap_time, Color(0.6, 1.0, 0.1))
	_leap_cd = atk(7.0)

func _land() -> void:
	EnemyNet.shockwave({"damage": dmg(SHOCK_DAMAGE), "max_radius": 24.0,
		"position": Vector3(global_position.x, ground_y(global_position) + 0.05, global_position.z)})
	for pl in EnemyNet.players_alive():
		var tp: Vector3 = pl.global_position - global_position
		if Vector2(tp.x, tp.z).length() < 3.6 and absf(tp.y) < 2.5:
			EnemyNet.hurt(self, pl, LAND_DAMAGE, "broodmother")
	flash(global_position + Vector3.UP, Color(0.6, 1.0, 0.2), 6.0, 18.0, 0.3)
	bsnd("boss_slam", 3.0, "brute_slam", true)
	if player:
		player.add_trauma(0.45)
	_set_state("recover")

func _should_face_player() -> bool:
	return state not in ["intro", "leap"]
