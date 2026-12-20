extends BossBase
## THE ARCHON (0.7.0): a hovering, haloed judge of light with burning wings.
##   Spear volley: conjures spears around its halo, then throws them at you one by one (parry them!).
##   Judgement: golden rings appear under every player (and around them); a second later lightning
##     pillars strike them. Keep moving.
##   Blink: vanishes and reappears elsewhere in the arena.
##   Phase 2 (60%): summons two wraiths, more rings. Phase 3 (25%): faster everything, bigger volleys.

const WRAITH := preload("res://scripts/enemies/variants/wraith.gd")
const SPEAR_DAMAGE := 14.0
const BOLT_DAMAGE := 30.0
const BOLT_RADIUS := 2.6
const KEEP_MIN := 12.0
const KEEP_MAX := 24.0

var _spear_cd := 2.0
var _judge_cd := 5.0
var _blink_cd := 9.0
var _spears_left := 0
var _spear_t := 0.0
var _strikes: Array = []           # [pos, time_left]
var _halo: MeshInstance3D
var _halo_mat: StandardMaterial3D
var _wings: Array[Node3D] = []
var _float: Node3D

func _init() -> void:
	super._init()
	enemy_id = "archon"
	boss_name = "THE ARCHON"
	max_hp = 64.0
	body_height = 3.8
	head_radius = 0.42
	body_radius = 1.0
	hit_radius = 1.1
	move_speed = 5.0
	body_color = Color(0.85, 0.8, 0.7)
	head_color = Color(0.95, 0.9, 0.8)
	phase_thresholds = [0.6, 0.25]

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"halo": _halo_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	var gold := Mk.mat(Color(1.0, 0.78, 0.3), 0.8)
	_halo_mat = Mk.mat(Color(1.0, 0.85, 0.4), 3.0)
	var wing_mat := Mk.mat(Color(1.0, 0.55, 0.2), 1.6)
	_float = Node3D.new()
	_float.name = "float"   # 1.9.0: named pivots for the Blender model
	visual.add_child(_float)
	var robe := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.38
	cm.bottom_radius = 1.0
	cm.height = 2.4
	robe.mesh = cm
	robe.material_override = bm
	robe.position = Vector3(0, 1.4, 0)
	_float.add_child(robe)
	_float.add_child(Mk.box(Vector3(0.9, 0.9, 0.5), gold, Vector3(0, 2.8, 0)))         # breastplate
	_float.add_child(Mk.sphere(0.36, hm, Vector3(0, 3.45, 0)))
	_float.add_child(Mk.box(Vector3(0.5, 0.08, 0.05), Mk.mat(Color(1.0, 0.95, 0.7), 5.0), Vector3(0, 3.5, -0.33)))   # visor slit
	_halo = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.68
	_halo.mesh = tm
	_halo.material_override = _halo_mat
	_halo.position = Vector3(0, 4.05, 0.15)
	_halo.rotation.x = 1.25
	_float.add_child(_halo)
	for s in [-1.0, 1.0]:
		var piv := Node3D.new()
		piv.name = "wing_l" if s < 0 else "wing_r"
		piv.position = Vector3(s * 0.4, 3.0, 0.3)
		_float.add_child(piv)
		for k in 3:
			var f := Mk.box(Vector3(2.2 - k * 0.4, 0.06, 0.45), wing_mat, Vector3(s * (1.1 - k * 0.1), 0.35 - k * 0.45, 0.1 * k))
			f.rotation.z = s * (0.5 - k * 0.25)
			piv.add_child(f)
		_wings.append(piv)
		# arms: sleeves + a burning sword in the right hand
		var arm := Mk.box(Vector3(0.22, 1.1, 0.22), bm, Vector3(s * 0.62, 2.45, -0.1))
		arm.rotation.z = s * 0.25
		_float.add_child(arm)
	# halo spikes, robe trims, gauntlets, floating shards (detail)
	for k in 8:
		var a := TAU * k / 8.0
		var sp := Mk.box(Vector3(0.06, 0.32, 0.06), _halo_mat, Vector3(cos(a) * 0.62, sin(a) * 0.62, 0))
		sp.rotation.z = a - PI * 0.5
		sp.set_meta("keep", true)   # the halo stays the game's own (it spins)
		_halo.add_child(sp)
	for k in 4:
		_float.add_child(Mk.cylinder(0.98 - k * 0.15, 0.05, gold, Vector3(0, 0.25 + k * 0.6, 0)))
	for s2 in [-1.0, 1.0]:
		_float.add_child(Mk.box(Vector3(0.3, 0.35, 0.3), gold, Vector3(s2 * 0.75, 1.9, -0.15)))
	for k in 4:
		var sh := Mk.box(Vector3(0.18, 0.5, 0.18), _halo_mat, Vector3(cos(k * 1.57) * 1.6, 2.6 + (k % 2) * 0.6, sin(k * 1.57) * 1.6))
		sh.rotation = Vector3(0.6, k * 0.8, 0.4)
		_float.add_child(sh)
	var sword := Mk.box(Vector3(0.1, 2.0, 0.04), Mk.mat(Color(1.0, 0.6, 0.2), 4.0), Vector3(0.85, 2.4, -0.5))
	sword.rotation.x = -0.4
	_float.add_child(sword)

func _animate(delta: float) -> void:
	if _float == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	_float.position.y = 0.6 + sin(t * 1.6) * 0.25
	_halo.rotation.y += delta * (1.0 + phase)
	var flap := sin(t * 3.0) * 0.12
	var spread := 0.0
	if state in ["spear_windup", "judge_windup", "spears"]:
		spread = 0.35
	for i in _wings.size():
		var s := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = s * (flap + spread)
	_halo_mat.emission_energy_multiplier = 3.0 + _windup_glow * 6.0

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.2 if n == 2 else 1.3
	if n == 2:
		var scene := get_tree().current_scene
		for s in [-1.0, 1.0]:
			var pos: Vector3 = global_position + global_basis.x * s * 4.0 + Vector3.UP * 0.5
			if scene.has_method("spawn_enemy"):
				scene.spawn_enemy(WRAITH, pos, [])
			EnemyNet.event(self, "_light_fx", [pos])
			_light_fx(pos)

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_spear_cd -= delta
	_judge_cd -= delta
	_blink_cd -= delta
	_tick_strikes(delta)
	var flat := Vector3(to_p.x, 0, to_p.z)
	match state:
		"chase":
			if _blink_cd <= 0.0 and (dist < 6.0 or randf() < 0.01):
				_blink()
				return Vector3.ZERO
			if _judge_cd <= 0.0:
				_set_state("judge_windup")
				bsnd("boss_roar", 0.0, "summon")
				return Vector3.ZERO
			if _spear_cd <= 0.0 and has_los_to_player(global_position + Vector3.UP * 3.5):
				_set_state("spear_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			if dist < KEEP_MIN:
				return -flat.normalized() * move_speed
			if dist > KEEP_MAX:
				return _nav_dir_to(player.global_position, delta) * move_speed
			return flat.normalized().cross(Vector3.UP) * move_speed * 0.6   # drift sideways
		"spear_windup":
			_windup_glow = clampf(state_time / atk(0.9), 0.0, 1.0)
			if state_time >= atk(0.9):
				_spears_left = 6 + 2 * (phase - 1)
				_spear_t = 0.0
				_set_state("spears")
			return Vector3.ZERO
		"spears":
			_spear_t -= delta
			if _spear_t <= 0.0 and _spears_left > 0:
				_spear_t = atk(0.14)
				_spears_left -= 1
				_throw_spear()
			if _spears_left <= 0:
				_spear_cd = atk(3.0)
				_set_state("recover")
			return Vector3.ZERO
		"judge_windup":
			_windup_glow = clampf(state_time / atk(0.6), 0.0, 1.0)
			if state_time >= atk(0.6):
				_judgement()
				_judge_cd = atk(7.5)
				_set_state("recover")
			return Vector3.ZERO
		"recover":
			if state_time >= atk(0.6):
				_set_state("chase")
			return Vector3.ZERO
	return Vector3.ZERO

func _throw_spear() -> void:
	var a := float(_spears_left) * 1.05
	var from := global_position + Vector3.UP * 4.1 + global_basis.x * cos(a) * 1.4 + Vector3.UP * sin(a) * 0.8
	var target := player.global_position + Vector3.UP + player.velocity * 0.25
	shoot(from, (target - from).normalized() * 34.0, SPEAR_DAMAGE, 0.3, Color(1.0, 0.85, 0.35))
	snd("attack", -2.0, "enemy_shoot")

## Rings under every player (+ around them); lightning strikes each after a delay.
func _judgement() -> void:
	var spots: Array = []
	for pl in EnemyNet.players_alive():
		spots.append(pl.global_position)
		for k in phase:   # extra rings around each player
			var a := randf() * TAU
			spots.append(pl.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 6.0))
	for p in spots:
		var g := Vector3(p.x, ground_y(p), p.z)
		ground_marker(g, BOLT_RADIUS, atk(1.1), Color(1.0, 0.8, 0.25))
		_strikes.append([g, atk(1.1)])

func _tick_strikes(delta: float) -> void:
	for i in range(_strikes.size() - 1, -1, -1):
		_strikes[i][1] -= delta
		if _strikes[i][1] <= 0.0:
			var g: Vector3 = _strikes[i][0]
			_strikes.remove_at(i)
			EnemyNet.event(self, "_bolt_fx", [g])
			_bolt_fx(g)
			for pl in EnemyNet.players_alive():
				var d: Vector3 = pl.global_position - g
				if Vector2(d.x, d.z).length() < BOLT_RADIUS and d.y < 6.0:
					EnemyNet.hurt(self, pl, BOLT_DAMAGE, "archon")

func _bolt_fx(g: Vector3) -> void:
	var scene := get_tree().current_scene
	var prev := g + Vector3.UP * 30.0
	for k in 6:
		var p := g.lerp(g + Vector3.UP * 30.0, 1.0 - float(k + 1) / 6.0)
		if k < 5:
			p += Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		Mk.tracer(scene, prev, p, Color(1.0, 0.9, 0.5), 0.12, 0.2)
		prev = p
	Mk.burst(scene, g + Vector3.UP * 0.3, Color(1.0, 0.85, 0.4), 20, 8.0, 0.1, 0.4, Vector3.UP, 90.0)
	Mk.flash_light(scene, g + Vector3.UP, Color(1.0, 0.85, 0.5), 8.0, 12.0, 0.15)
	if Sfx.has_sound("rail_fire"):
		Sfx.play_at("rail_fire", g, -4.0)

func _blink() -> void:
	_blink_cd = atk(10.0)
	var pts: Array = Game.map.get_spawn_points() if Game.map != null and Game.map.has_method("get_spawn_points") else []
	var best := global_position
	var best_score := -1.0
	for p in pts:
		var d: float = p.distance_to(player.global_position)
		if d < 12.0 or d > 30.0:
			continue
		var sc := randf() + (1.0 if d > 16.0 else 0.0)
		if sc > best_score:
			best_score = sc
			best = p
	EnemyNet.event(self, "_light_fx", [global_position + Vector3.UP * 2.0])
	_light_fx(global_position + Vector3.UP * 2.0)
	global_position = best + Vector3.UP * 0.3
	velocity = Vector3.ZERO
	EnemyNet.event(self, "_light_fx", [global_position + Vector3.UP * 2.0])
	_light_fx(global_position + Vector3.UP * 2.0)
	bsnd("teleport", 0.0, "spawn", true)

func _light_fx(pos: Vector3) -> void:
	Mk.burst(get_tree().current_scene, pos, Color(1.0, 0.85, 0.4), 30, 9.0, 0.1, 0.5, Vector3.UP, 180.0)
	Mk.flash_light(get_tree().current_scene, pos, Color(1.0, 0.85, 0.5), 6.0, 14.0, 0.25)
