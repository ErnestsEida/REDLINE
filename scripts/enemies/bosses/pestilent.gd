extends BossBase
## THE PESTILENT (1.5.0): a towering plague doctor swinging a smoking censer.
##   Gas grenades: lobs vials at you; each leaves a poison cloud that hurts while you stand in it.
##   Miasma step: dissolves into smoke and reforms elsewhere.
##   Censer swing: wide melee sweep if you get close (leaves a cloud at its feet in phase 3).
##   Phase 2 (60%): raises a pack of ghouls. Phase 3 (25%): 5-vial fans, faster.

const GHOUL := preload("res://scripts/enemies/variants/ghoul.gd")
const SPLASH_DAMAGE := 12.0
const CLOUD_DPS := 9.0   # per player, overlapping clouds don't stack
const CLOUD_RADIUS := 3.4
const CLOUD_TIME := 6.0
const SWING_DAMAGE := 26.0
const KEEP_MIN := 7.0
const KEEP_MAX := 18.0

var _nade_cd := 2.0
var _step_cd := 8.0
var _swing_cd := 1.0
var _clouds: Array = []      # host: [pos, time_left]
var _cloud_tick := 0.0
var _censer: Node3D
var _censer_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _coat: Node3D

func _init() -> void:
	super._init()
	enemy_id = "pestilent"
	boss_name = "THE PESTILENT"
	max_hp = 58.0
	body_height = 4.0
	head_radius = 0.45
	body_radius = 0.9
	hit_radius = 1.0
	move_speed = 5.5
	body_color = Color(0.12, 0.13, 0.11)
	head_color = Color(0.8, 0.75, 0.6)
	phase_thresholds = [0.6, 0.25]

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"plague_eye": _eye_mat, "censer_glow": _censer_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	var leather := Mk.mat(Color(0.22, 0.16, 0.1))
	var brass := Mk.mat(Color(0.7, 0.55, 0.25))
	brass.metallic = 0.7
	_eye_mat = Mk.mat(Color(0.5, 1.0, 0.2), 3.0)
	_censer_mat = Mk.mat(Color(0.45, 1.0, 0.25), 2.5)
	_coat = Node3D.new()
	_coat.name = "coat"   # 1.9.0: named pivots for the Blender model
	visual.add_child(_coat)
	# long coat (layered panels)
	var coat := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.95
	cm.height = 2.6
	coat.mesh = cm
	coat.material_override = bm
	coat.position = Vector3(0, 1.4, 0)
	_coat.add_child(coat)
	for k in 6:
		var a := TAU * k / 6.0
		var flap := Mk.box(Vector3(0.5, 1.3, 0.06), bm, Vector3(cos(a) * 0.9, 0.65, sin(a) * 0.9))
		flap.rotation.y = -a + PI * 0.5
		flap.rotation.x = 0.12
		_coat.add_child(flap)
	_coat.add_child(Mk.box(Vector3(1.3, 0.16, 0.9), leather, Vector3(0, 1.9, 0)))        # belt
	for k in 4:
		_coat.add_child(Mk.cylinder(0.08, 0.28, Mk.mat(Color(0.4, 1.0, 0.3), 1.5), Vector3(-0.5 + k * 0.33, 1.75, -0.5)))   # vials on the belt
	_coat.add_child(Mk.box(Vector3(1.3, 1.0, 0.8), bm, Vector3(0, 2.95, 0)))            # chest
	_coat.add_child(Mk.box(Vector3(1.6, 0.35, 0.95), leather, Vector3(0, 3.4, 0)))       # cape shoulders
	for k in 5:
		_coat.add_child(Mk.sphere(0.06, brass, Vector3(0, 2.6 + k * 0.17, -0.42)))     # buttons
	# arms
	for s in [-1.0, 1.0]:
		var arm := Mk.box(Vector3(0.3, 1.3, 0.3), bm, Vector3(s * 0.85, 2.7, 0))
		arm.rotation.z = s * 0.18
		_coat.add_child(arm)
		_coat.add_child(Mk.box(Vector3(0.34, 0.3, 0.34), leather, Vector3(s * 0.98, 2.0, 0)))   # gloves
	# head: wide-brim hat + beaked mask with glowing lenses
	_coat.add_child(Mk.sphere(0.42, hm, Vector3(0, 3.75, 0)))
	var beak := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.02
	bc.bottom_radius = 0.2
	bc.height = 0.9
	beak.mesh = bc
	beak.material_override = hm
	beak.position = Vector3(0, 3.6, -0.7)
	beak.rotation.x = -1.35
	_coat.add_child(beak)
	for s in [-1.0, 1.0]:
		_coat.add_child(Mk.sphere(0.11, _eye_mat, Vector3(s * 0.18, 3.85, -0.36)))
		_coat.add_child(Mk.cylinder(0.13, 0.05, brass, Vector3(s * 0.18, 3.85, -0.32)))
	_coat.add_child(Mk.cylinder(0.85, 0.06, leather, Vector3(0, 4.12, 0)))   # brim
	_coat.add_child(Mk.cylinder(0.42, 0.5, leather, Vector3(0, 4.4, 0)))     # crown
	_coat.add_child(Mk.cylinder(0.44, 0.08, brass, Vector3(0, 4.2, 0)))      # band
	# censer on a chain in the right hand
	_censer = Node3D.new()
	_censer.name = "censer"
	_censer.position = Vector3(1.05, 1.9, -0.1)
	_coat.add_child(_censer)
	for k in 4:
		_censer.add_child(Mk.box(Vector3(0.05, 0.18, 0.05), brass, Vector3(0, -0.12 - k * 0.2, 0)))
	_censer.add_child(Mk.sphere(0.32, brass, Vector3(0, -1.1, 0)))
	_censer.add_child(Mk.sphere(0.22, _censer_mat, Vector3(0, -1.1, 0)))
	_censer.add_child(Mk.cylinder(0.12, 0.2, brass, Vector3(0, -0.8, 0)))

func _animate(_delta: float) -> void:
	if _censer == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var sw := sin(t * 2.4) * 0.35
	if state == "swing_windup":
		sw = lerpf(0.0, -2.2, _windup_glow)
	elif state == "swing":
		sw = 2.0
	_censer.rotation.x = lerpf(_censer.rotation.x, sw, 0.25)
	_coat.position.y = sin(t * 1.3) * 0.05
	visual.visible = state != "stepping"
	_censer_mat.emission_energy_multiplier = 2.5 + _windup_glow * 5.0
	_eye_mat.emission_energy_multiplier = 3.0 + _windup_glow * 5.0

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.15 if n == 2 else 1.3
	if n == 2:
		var scene := get_tree().current_scene
		for k in 2:
			var pos: Vector3 = global_position + global_basis.x * (k * 2 - 1) * 3.5 + Vector3.UP * 0.4
			if scene.has_method("spawn_enemy"):
				scene.spawn_enemy(GHOUL, pos, [])
			EnemyNet.event(self, "_smoke_fx", [pos])
			_smoke_fx(pos)

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_nade_cd -= delta
	_step_cd -= delta
	_swing_cd -= delta
	_tick_clouds(delta)
	tick_strikes(delta)
	var flat := Vector3(to_p.x, 0, to_p.z)
	match state:
		"chase":
			if dist < 5.0 and _swing_cd <= 0.0:
				_set_state("swing_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			if _step_cd <= 0.0 and (dist < 5.0 or dist > 26.0):
				_set_state("stepping")
				EnemyNet.event(self, "_smoke_fx", [global_position + Vector3.UP])
				_smoke_fx(global_position + Vector3.UP)
				return Vector3.ZERO
			if _nade_cd <= 0.0:
				_set_state("nade_windup")
				snd("windup", 0.0, "windup")
				return Vector3.ZERO
			if dist < KEEP_MIN:
				return -flat.normalized() * move_speed * 0.7
			if dist > KEEP_MAX:
				return _nav_dir_to(player.global_position, delta) * move_speed
			return flat.normalized().cross(Vector3.UP) * move_speed * 0.5
		"nade_windup":
			_windup_glow = clampf(state_time / atk(0.6), 0.0, 1.0)
			if state_time >= atk(0.6):
				_throw_vials()
				_nade_cd = atk(4.5)
				_set_state("recover")
			return Vector3.ZERO
		"swing_windup":
			_windup_glow = clampf(state_time / atk(0.5), 0.0, 1.0)
			if state_time >= atk(0.5):
				_swing(flat)
				_swing_cd = atk(2.5)
				_set_state("swing")
			return Vector3.ZERO
		"swing":
			if state_time >= atk(0.4):
				_set_state("recover")
			return Vector3.ZERO
		"stepping":
			if state_time >= 0.6:
				global_position = spot_near_player(10.0, 20.0) + Vector3.UP * 0.3
				velocity = Vector3.ZERO
				EnemyNet.event(self, "_smoke_fx", [global_position + Vector3.UP])
				_smoke_fx(global_position + Vector3.UP)
				bsnd("teleport", 0.0, "spawn", true)
				_step_cd = atk(9.0)
				_nade_cd = minf(_nade_cd, 0.6)
				_set_state("recover")
			return Vector3.ZERO
		"recover":
			if state_time >= atk(0.5):
				_set_state("chase")
			return Vector3.ZERO
	return Vector3.ZERO

func _throw_vials() -> void:
	var count := 3 if phase < 3 else 5
	var from := global_position + Vector3.UP * 3.0
	var targets: Array = []
	var aim := player.global_position + player.velocity * 0.5
	targets.append(aim)
	var side := (aim - global_position).normalized().cross(Vector3.UP)
	for k in count - 1:
		var off := (k / 2 + 1) * 4.5 * (1.0 if k % 2 == 0 else -1.0)
		targets.append(aim + side * off + (aim - global_position).normalized() * randf_range(-2.0, 2.0))
	var flight := 0.9
	for tp in targets:
		queue_strike(tp, flight, CLOUD_RADIUS * 0.75, SPLASH_DAMAGE, "vial", Color(0.4, 1.0, 0.15))
		EnemyNet.event(self, "_vial_fx", [from, tp, flight])
		_vial_fx(from, tp, flight)
	snd("attack", 0.0, "enemy_shoot")

func _strike(s: Array) -> void:
	hurt_in_radius(s[0], s[2], s[3], 3.0)
	_add_cloud(s[0])

func _swing(flat: Vector3) -> void:
	var fwd := flat.normalized() if flat.length() > 0.1 else -global_basis.z
	for pl in EnemyNet.players_alive():
		var d: Vector3 = pl.global_position - global_position
		var f := Vector2(d.x, d.z)
		if f.length() < 5.0 and absf(d.y) < 3.0 and f.normalized().dot(Vector2(fwd.x, fwd.z)) > -0.2:
			EnemyNet.hurt(self, pl, SWING_DAMAGE, "pestilent")
			pl.add_impulse(fwd * 14.0 + Vector3.UP * 5.0)
	bsnd("boss_slam", -2.0, "brute_slam", true)
	if phase >= 3:
		_add_cloud(global_position + fwd * 2.0)

func _add_cloud(pos: Vector3) -> void:
	var g := Vector3(pos.x, ground_y(pos), pos.z)
	_clouds.append([g, CLOUD_TIME])
	EnemyNet.event(self, "_cloud_fx", [g])
	_cloud_fx(g)

func _tick_clouds(delta: float) -> void:
	_cloud_tick -= delta
	var tick := _cloud_tick <= 0.0
	if tick:
		_cloud_tick = 0.5
	for i in range(_clouds.size() - 1, -1, -1):
		_clouds[i][1] -= delta
		if _clouds[i][1] <= 0.0:
			_clouds.remove_at(i)
	if not tick:
		return
	for pl in EnemyNet.players_alive():
		for c in _clouds:
			var d: Vector3 = pl.global_position - c[0]
			if Vector2(d.x, d.z).length() < CLOUD_RADIUS and d.y < 3.0 and d.y > -2.0:
				EnemyNet.hurt(self, pl, CLOUD_DPS * 0.5, "pestilent")
				break

func die(info: Dictionary) -> void:
	_clouds.clear()
	super.die(info)

# ------------------------------------------------------------------ fx (every peer)
func _vial_fx(from: Vector3, to: Vector3, flight: float) -> void:
	var scene := get_tree().current_scene
	var v := Mk.sphere(0.18, Mk.mat(Color(0.4, 1.0, 0.2), 3.0), from)
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(v)
	var tw := v.create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(v):
			v.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 5.0, 0.0, 1.0, flight)
	tw.tween_callback(v.queue_free)

func _cloud_fx(g: Vector3) -> void:
	var scene := get_tree().current_scene
	var root := Node3D.new()
	scene.add_child(root)
	root.global_position = g
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.35, 0.8, 0.15, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	for k in 5:
		var a := TAU * k / 5.0
		var puff := Mk.sphere(CLOUD_RADIUS * randf_range(0.45, 0.6), m,
			Vector3(cos(a), 0, sin(a)) * CLOUD_RADIUS * 0.45 + Vector3.UP * randf_range(0.6, 1.4))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.scale = Vector3(1, 0.6, 1)
		root.add_child(puff)
	var tw := root.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.32, 0.4)
	tw.tween_interval(CLOUD_TIME - 1.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
	tw.tween_callback(root.queue_free)
	Mk.burst(scene, g + Vector3.UP * 0.4, Color(0.5, 1.0, 0.2), 18, 5.0, 0.12, 0.6, Vector3.UP, 100.0, -2.0)
	if Sfx.has_sound("explosion"):
		Sfx.play_at("explosion", g, -14.0)

func _smoke_fx(pos: Vector3) -> void:
	var scene := get_tree().current_scene
	Mk.burst(scene, pos, Color(0.25, 0.35, 0.15), 40, 6.0, 0.2, 0.9, Vector3.UP, 180.0, -1.0)
	Mk.burst(scene, pos, Color(0.5, 1.0, 0.2), 16, 4.0, 0.1, 0.5, Vector3.UP, 180.0)
