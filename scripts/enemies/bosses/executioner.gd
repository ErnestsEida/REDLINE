extends BossBase
## THE EXECUTIONER (1.5.0): a hooded giant headsman with a huge axe. A melee duelist.
##   Dash cleave: 2-4 telegraphed charges in a row (line markers), each one cleaves what it passes.
##   Axe throw: hurls a big, slow, parryable spinning axe.
##   Guillotine: a line of blade strikes erupts from the ground toward you, one after another.
##   Phase 2 (60%): guillotine fans out (3 lines). Phase 3 (25%): more dashes, faster everything.

const DASH_SPEED := 30.0
const DASH_DAMAGE := 26.0
const AXE_DAMAGE := 22.0
const BLADE_DAMAGE := 24.0
const WALK_SPEED := 7.0

var _dash_cd := 2.0
var _axe_cd := 4.0
var _guil_cd := 7.0
var _chop_cd := 1.0
var _dashes_left := 0
var _dash_dir := Vector3.FORWARD
var _dash_time := 0.6
var _dash_hit: Array = []
var _axe: Node3D
var _hood_mat: StandardMaterial3D
var _arm_r: Node3D
var _legs: Array[Node3D] = []

func _init() -> void:
	super._init()
	enemy_id = "executioner"
	boss_name = "THE EXECUTIONER"
	max_hp = 60.0
	body_height = 4.0
	head_radius = 0.45
	body_radius = 0.9
	hit_radius = 1.1
	move_speed = WALK_SPEED
	body_color = Color(0.16, 0.14, 0.15)
	head_color = Color(0.12, 0.1, 0.1)
	phase_thresholds = [0.6, 0.25]

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"hoodglow": _hood_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	var leather := Mk.mat(Color(0.28, 0.18, 0.12))
	var steel := Mk.mat(Color(0.55, 0.55, 0.6))
	steel.metallic = 0.8
	steel.roughness = 0.35
	var rust := Mk.mat(Color(0.45, 0.2, 0.12))
	_hood_mat = Mk.mat(Color(1.0, 0.15, 0.05), 3.0)
	# legs
	for s in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.name = "leg_l" if s < 0 else "leg_r"   # 1.9.0: named pivots for the Blender model
		hip.position = Vector3(s * 0.4, 1.5, 0)
		visual.add_child(hip)
		hip.add_child(Mk.box(Vector3(0.42, 0.85, 0.45), leather, Vector3(0, -0.4, 0)))
		hip.add_child(Mk.box(Vector3(0.36, 0.7, 0.4), bm, Vector3(0, -1.05, 0)))
		hip.add_child(Mk.box(Vector3(0.44, 0.2, 0.62), rust, Vector3(0, -1.42, -0.08)))
		hip.add_child(Mk.box(Vector3(0.46, 0.22, 0.12), steel, Vector3(0, -0.85, -0.24)))   # knee guard
		_legs.append(hip)
	# torso: bare chest + leather apron + belt
	visual.add_child(Mk.box(Vector3(1.4, 1.3, 0.8), bm, Vector3(0, 2.25, 0)))
	visual.add_child(Mk.box(Vector3(1.2, 0.9, 0.1), leather, Vector3(0, 1.55, -0.42)))
	visual.add_child(Mk.box(Vector3(1.5, 0.18, 0.86), leather, Vector3(0, 1.62, 0)))
	visual.add_child(Mk.box(Vector3(0.3, 0.24, 0.1), steel, Vector3(0, 1.62, -0.45)))   # buckle
	for k in 3:
		visual.add_child(Mk.box(Vector3(1.45, 0.06, 0.82), rust, Vector3(0, 1.9 + k * 0.32, 0)))   # scars / straps
	# shoulders, chains
	for s in [-1.0, 1.0]:
		visual.add_child(Mk.sphere(0.4, leather, Vector3(s * 0.85, 2.85, 0)))
		for k in 4:
			visual.add_child(Mk.box(Vector3(0.1, 0.16, 0.06), steel, Vector3(s * (0.55 - k * 0.15), 2.7 - k * 0.22, -0.43)))
	# left arm
	var arm_l := Mk.box(Vector3(0.36, 1.3, 0.36), bm, Vector3(-0.98, 2.1, 0))
	arm_l.rotation.z = -0.15
	visual.add_child(arm_l)
	visual.add_child(Mk.box(Vector3(0.42, 0.4, 0.42), leather, Vector3(-1.05, 1.45, 0)))
	# right arm (holds the axe)
	_arm_r = Node3D.new()
	_arm_r.name = "arm_r"
	_arm_r.position = Vector3(0.95, 2.85, 0)
	visual.add_child(_arm_r)
	_arm_r.add_child(Mk.box(Vector3(0.36, 1.3, 0.36), bm, Vector3(0, -0.65, 0)))
	_arm_r.add_child(Mk.box(Vector3(0.42, 0.4, 0.42), leather, Vector3(0, -1.25, 0)))
	_axe = Node3D.new()
	_axe.name = "axe"
	_axe.position = Vector3(0, -1.35, -0.1)
	_arm_r.add_child(_axe)
	_axe.add_child(Mk.box(Vector3(0.12, 0.12, 3.2), leather, Vector3(0, 0, -0.9)))        # haft
	_axe.add_child(Mk.box(Vector3(0.14, 1.3, 1.1), steel, Vector3(0, 0.45, -2.2)))        # head
	_axe.add_child(Mk.box(Vector3(0.06, 1.45, 0.12), _hood_mat, Vector3(0, 0.45, -2.78))) # glowing edge
	_axe.add_child(Mk.box(Vector3(0.2, 0.4, 0.4), rust, Vector3(0, 0.0, -1.8)))           # socket
	for k in 3:
		_axe.add_child(Mk.box(Vector3(0.16, 0.05, 0.16), steel, Vector3(0, 0, -0.1 + k * 0.25)))   # grip wraps
	# head: executioner's hood with glowing eye holes
	visual.add_child(Mk.box(Vector3(0.75, 0.85, 0.75), hm, Vector3(0, 3.4, 0)))
	var tip := Mk.box(Vector3(0.45, 0.5, 0.45), hm, Vector3(0, 3.95, 0.12))
	tip.rotation.x = -0.4
	visual.add_child(tip)
	for s in [-1.0, 1.0]:
		visual.add_child(Mk.box(Vector3(0.16, 0.08, 0.05), _hood_mat, Vector3(s * 0.17, 3.48, -0.38)))
	visual.add_child(Mk.box(Vector3(0.9, 0.25, 0.8), hm, Vector3(0, 2.95, 0.02)))   # hood collar

func _animate(_delta: float) -> void:
	if _arm_r == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var walk := sin(t * 7.0) * 0.4 if state == "chase" else 0.0
	for i in _legs.size():
		_legs[i].rotation.x = walk * (1.0 if i == 0 else -1.0)
	var swing := 0.3
	match state:
		"dash_windup", "axe_windup", "guil_windup", "chop_windup":
			swing = lerpf(0.3, -2.4, clampf(_windup_glow, 0.0, 1.0))   # axe raised overhead
		"dash":
			swing = 1.4
		"guillotine":
			swing = 1.9
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, swing, 0.3)
	_axe.visible = state not in ["axe_flight"]
	_hood_mat.emission_energy_multiplier = 3.0 + _windup_glow * 6.0

func _should_face_player() -> bool:
	return state not in ["intro", "dash"]

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.15 if n == 2 else 1.3
	move_speed = WALK_SPEED * (1.15 if n == 2 else 1.35)

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_dash_cd -= delta
	_axe_cd -= delta
	_guil_cd -= delta
	_chop_cd -= delta
	tick_strikes(delta)
	var flat := Vector3(to_p.x, 0, to_p.z)
	match state:
		"chase":
			if dist < 4.5 and _chop_cd <= 0.0:
				_set_state("chop_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			if _dash_cd <= 0.0 and dist < 26.0:
				_dashes_left = 2 + (phase - 1)
				_begin_dash()
				return Vector3.ZERO
			if _guil_cd <= 0.0 and dist > 6.0:
				_set_state("guil_windup")
				bsnd("boss_roar", 0.0, "windup")
				return Vector3.ZERO
			if _axe_cd <= 0.0 and dist > 9.0 and has_los_to_player(global_position + Vector3.UP * 3.0):
				_set_state("axe_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			return _nav_dir_to(player.global_position, delta) * move_speed
		"dash_windup":
			_windup_glow = clampf(state_time / atk(0.55), 0.0, 1.0)
			if state_time >= atk(0.55):
				_dash_hit.clear()
				_set_state("dash")
				bsnd("boss_slam", 0.0, "brute_slam", true)
			return Vector3.ZERO
		"dash":
			for pl in EnemyNet.players_alive():
				if pl in _dash_hit:
					continue
				var d: Vector3 = pl.global_position - global_position
				if Vector2(d.x, d.z).length() < 2.4 and absf(d.y) < 3.0:
					_dash_hit.append(pl)
					EnemyNet.hurt(self, pl, DASH_DAMAGE, "executioner")
					pl.add_impulse(_dash_dir * 16.0 + Vector3.UP * 6.0)
			if state_time >= _dash_time or (state_time > 0.15 and Vector2(velocity.x, velocity.z).length() < DASH_SPEED * 0.3):
				if _dashes_left > 0:
					_begin_dash()
				else:
					_dash_cd = atk(6.0)
					_set_state("recover")
				return Vector3.ZERO
			return _dash_dir * DASH_SPEED
		"axe_windup":
			_windup_glow = clampf(state_time / atk(0.7), 0.0, 1.0)
			if state_time >= atk(0.7):
				var from := global_position + Vector3.UP * 3.2
				var target := player.global_position + Vector3.UP + player.velocity * 0.3
				var p := shoot(from, (target - from).normalized() * 22.0, AXE_DAMAGE, 0.75, Color(0.8, 0.8, 0.9))
				if p != null and "life" in p:
					p.life = 3.0
				if phase >= 3:   # two more, angled
					for s in [-1.0, 1.0]:
						var dir := (target - from).normalized().rotated(Vector3.UP, s * 0.3)
						shoot(from, dir * 20.0, AXE_DAMAGE, 0.6, Color(0.8, 0.8, 0.9))
				snd("attack", 2.0, "enemy_shoot")
				_axe_cd = atk(5.0)
				_set_state("recover")
			return Vector3.ZERO
		"chop_windup":
			_windup_glow = clampf(state_time / atk(0.45), 0.0, 1.0)
			if state_time >= atk(0.45):
				var fwd := flat.normalized() if flat.length() > 0.1 else -global_basis.z
				for pl in EnemyNet.players_alive():
					var d: Vector3 = pl.global_position - global_position
					var f := Vector2(d.x, d.z)
					if f.length() < 5.0 and absf(d.y) < 3.0 and f.normalized().dot(Vector2(fwd.x, fwd.z)) > 0.0:
						EnemyNet.hurt(self, pl, DASH_DAMAGE * 0.9, "executioner")
						pl.add_impulse(fwd * 12.0 + Vector3.UP * 5.0)
				bsnd("boss_slam", -2.0, "brute_slam", true)
				_chop_cd = atk(2.2)
				_set_state("guillotine")
			return Vector3.ZERO
		"guil_windup":
			_windup_glow = clampf(state_time / atk(0.6), 0.0, 1.0)
			if state_time >= atk(0.6):
				_guillotine(flat)
				_guil_cd = atk(8.0)
				_set_state("guillotine")
			return Vector3.ZERO
		"guillotine":
			if state_time >= atk(0.5):
				_set_state("recover")
			return Vector3.ZERO
		"recover":
			if state_time >= atk(0.55):
				_set_state("chase")
			return Vector3.ZERO
	return Vector3.ZERO

func _begin_dash() -> void:
	_dashes_left -= 1
	var target := player.global_position
	var d := target - global_position
	d.y = 0.0
	_dash_dir = d.normalized() if d.length() > 0.1 else -global_basis.z
	var len := clampf(d.length() + 5.0, 8.0, 24.0)
	_dash_time = len / DASH_SPEED
	look_at(global_position + _dash_dir, Vector3.UP)
	var g := ground_y(global_position) + 0.02
	line_marker(Vector3(global_position.x, g, global_position.z), Vector3(global_position.x, g, global_position.z) + _dash_dir * len,
		2.6, atk(0.55), Color(1.0, 0.1, 0.05))
	_set_state("dash_windup")
	snd("windup", 3.0, "windup")

## A line of blade strikes toward the player (3 fanned lines in phase 2+).
func _guillotine(flat: Vector3) -> void:
	var base := flat.normalized() if flat.length() > 0.1 else -global_basis.z
	var dirs := [base]
	if phase >= 2:
		dirs.append(base.rotated(Vector3.UP, 0.35))
		dirs.append(base.rotated(Vector3.UP, -0.35))
	for dir in dirs:
		for k in 8:
			var pos: Vector3 = global_position + dir * (3.0 + k * 3.0)
			queue_strike(pos, atk(0.55) + k * 0.12, 1.8, BLADE_DAMAGE, "blade", Color(1.0, 0.1, 0.1))

func _strike(s: Array) -> void:
	hurt_in_radius(s[0], s[2], s[3], 3.0, Vector3.UP * 9.0)
	EnemyNet.event(self, "_blade_fx", [s[0]])
	_blade_fx(s[0])

func _blade_fx(g: Vector3) -> void:
	var scene := get_tree().current_scene
	var blade := Mk.box(Vector3(0.15, 2.6, 1.6), Mk.mat(Color(0.85, 0.85, 0.95), 1.5), g + Vector3.UP * -1.2)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade.rotation.y = randf() * TAU
	scene.add_child(blade)
	var tw := blade.create_tween()
	tw.tween_property(blade, "position:y", g.y + 1.1, 0.08)
	tw.tween_interval(0.25)
	tw.tween_property(blade, "position:y", g.y - 1.5, 0.2)
	tw.tween_callback(blade.queue_free)
	Mk.burst(scene, g + Vector3.UP * 0.2, Color(0.6, 0.05, 0.05), 14, 6.0, 0.09, 0.4, Vector3.UP, 60.0)
	if Sfx.has_sound("brute_slam"):
		Sfx.play_at("brute_slam", g, -10.0)
