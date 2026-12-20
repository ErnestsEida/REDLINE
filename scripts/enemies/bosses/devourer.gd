extends BossBase
## THE DEVOURER (1.5.0): a giant segmented sand worm.
##   Burrow: dives into the ground (can't be hurt), a dust trail hunts the target player.
##   Erupt: a ring opens under the player; a moment later the worm bursts out of it and throws them up.
##   Acid fan: once surfaced, it spits fans of acid (parryable) before burrowing again.
##   Phase 2 (60%): erupts twice per dive. Phase 3 (25%): shorter dives, wider fans.

const ERUPT_DAMAGE := 30.0
const ERUPT_RADIUS := 3.6
const ACID_DAMAGE := 12.0
const BURROW_SPEED := 12.0

var _burrow_cd := 4.0
var _spit_cd := 1.0
var _erupts_left := 0
var _erupt_at := Vector3.ZERO
var _trail_t := 0.0
var _segments: Array[Node3D] = []
var _maw_mat: StandardMaterial3D
var _head: Node3D
var _sink := 0.0
var _hidden := false

func _init() -> void:
	super._init()
	enemy_id = "devourer"
	boss_name = "THE DEVOURER"
	max_hp = 66.0
	body_height = 5.0
	head_radius = 0.7
	body_radius = 1.2
	hit_radius = 1.5
	move_speed = 2.5
	body_color = Color(0.55, 0.42, 0.3)
	head_color = Color(0.4, 0.28, 0.22)
	phase_thresholds = [0.6, 0.25]

## Test helper: bring it up out of the ground now.
func force_surface() -> void:
	if state in ["burrow", "erupt_windup"]:
		_surface()
		_set_state("surfaced")

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"maw": _maw_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	var plate := Mk.mat(Color(0.38, 0.28, 0.2))
	var tooth := Mk.mat(Color(0.95, 0.9, 0.8))
	_maw_mat = Mk.mat(Color(1.0, 0.45, 0.25), 2.5)
	# body segments rising out of the ground in a curve
	var prev: Node3D = visual
	for k in 8:
		var seg := Node3D.new()
		seg.name = "seg%d" % k   # 1.9.0: named pivots for the Blender model
		seg.position = Vector3(0, 0.55 if k > 0 else 0.0, 0)
		prev.add_child(seg)
		var r := 1.25 - k * 0.04
		seg.add_child(Mk.sphere(r, bm, Vector3.ZERO))
		seg.add_child(Mk.cylinder(r * 1.04, 0.22, plate, Vector3(0, 0.1, 0)))   # armour ring
		if k % 2 == 0:
			for s in [-1.0, 1.0]:
				seg.add_child(Mk.box(Vector3(0.12, 0.5, 0.12), plate, Vector3(s * r * 0.95, 0.0, 0.3)))   # spikes
		_segments.append(seg)
		prev = seg
	# head with a four-jawed maw
	_head = Node3D.new()
	_head.name = "head"
	_head.position = Vector3(0, 0.7, 0)
	prev.add_child(_head)
	_head.add_child(Mk.sphere(1.1, hm, Vector3.ZERO))
	_head.add_child(Mk.sphere(0.6, _maw_mat, Vector3(0, 0, -0.75)))
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var jaw := Mk.box(Vector3(0.5, 0.18, 1.1), plate, Vector3(cos(a) * 0.65, sin(a) * 0.65, -0.95))
		jaw.rotation = Vector3(sin(a) * 0.35, -cos(a) * 0.35, a)
		_head.add_child(jaw)
		for j in 2:
			_head.add_child(Mk.box(Vector3(0.08, 0.22, 0.08), tooth, Vector3(cos(a) * 0.5, sin(a) * 0.5, -1.1 - j * 0.3)))
	for s in [-1.0, 1.0]:
		_head.add_child(Mk.sphere(0.12, _maw_mat, Vector3(s * 0.6, 0.55, -0.6)))   # eyes

func _animate(delta: float) -> void:
	if _head == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var want_hidden := state in ["burrow", "erupt_windup"]
	if want_hidden != _hidden:
		_hidden = want_hidden
		_set_hidden(_hidden)
	_sink = move_toward(_sink, 1.0 if _hidden else 0.0, delta * 3.0)
	visual.position.y = -_sink * (body_height + 1.5)
	visual.visible = _sink < 0.99
	# sway + lean toward the player (head pitches down when spitting)
	for i in _segments.size():
		_segments[i].rotation.x = sin(t * 1.5 + i * 0.6) * 0.06 - 0.05
		_segments[i].rotation.z = sin(t * 1.1 + i * 0.5) * 0.05
	_head.rotation.x = lerpf(_head.rotation.x, 0.5 if state == "spit_windup" else 0.15, 0.2)
	_maw_mat.emission_energy_multiplier = 2.5 + _windup_glow * 6.0

## Underground: no body collision, no hitboxes (every peer).
func _set_hidden(h: bool) -> void:
	collision_layer = 0 if h else Mk.LAYER_ENEMY
	for c in get_children():
		if c is Area3D and c.has_meta("enemy"):
			c.collision_layer = 0 if h else Mk.LAYER_HITBOX

func _should_face_player() -> bool:
	return state not in ["intro"]

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.15 if n == 2 else 1.25
	_surface()

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_burrow_cd -= delta
	_spit_cd -= delta
	var flat := Vector3(to_p.x, 0, to_p.z)
	match state:
		"chase", "surfaced":
			if _burrow_cd <= 0.0:
				_erupts_left = 1 if phase < 2 else 2
				_dive()
				return Vector3.ZERO
			if _spit_cd <= 0.0:
				_set_state("spit_windup")
				snd("windup", 2.0, "windup")
				return Vector3.ZERO
			return flat.normalized() * move_speed if dist > 8.0 else Vector3.ZERO
		"spit_windup":
			_windup_glow = clampf(state_time / atk(0.55), 0.0, 1.0)
			if state_time >= atk(0.55):
				_spit_fan()
				_spit_cd = atk(1.8)
				_set_state("recover")
			return Vector3.ZERO
		"burrow":
			_trail_t -= delta
			if _trail_t <= 0.0:
				_trail_t = 0.15
				var g := Vector3(global_position.x, ground_y(global_position) + 0.1, global_position.z)
				EnemyNet.event(self, "_dust_fx", [g])
				_dust_fx(g)
			var hunt := atk(1.0) * (2.4 if phase < 3 else 1.5)
			if state_time >= hunt or (state_time > 0.8 and dist < 3.0):
				_erupt_at = player.global_position + player.velocity * 0.3
				_erupt_at.y = ground_y(_erupt_at)
				ground_marker(_erupt_at, ERUPT_RADIUS, atk(0.85), Color(1.0, 0.55, 0.15))
				_set_state("erupt_windup")
				return Vector3.ZERO
			return _nav_dir_to(player.global_position, delta) * BURROW_SPEED
		"erupt_windup":
			if state_time >= atk(0.85):
				_erupt()
			return Vector3.ZERO
		"recover":
			if state_time >= atk(0.5):
				_set_state("surfaced")
			return Vector3.ZERO
	return Vector3.ZERO

func _dive() -> void:
	_set_state("burrow")
	damage_taken_mult = 0.0
	bsnd("boss_roar", 0.0, "brute_slam", true)
	var g := Vector3(global_position.x, ground_y(global_position) + 0.1, global_position.z)
	EnemyNet.event(self, "_erupt_fx", [g])
	_erupt_fx(g)

func _surface() -> void:
	damage_taken_mult = _base_dtm if state != "phase" else _base_dtm * 0.25

func _erupt() -> void:
	global_position = _erupt_at + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	_surface()
	hurt_in_radius(_erupt_at, ERUPT_RADIUS, ERUPT_DAMAGE, 4.0, Vector3.UP * 15.0)
	EnemyNet.event(self, "_erupt_fx", [_erupt_at])
	_erupt_fx(_erupt_at)
	bsnd("boss_slam", 4.0, "brute_slam", true)
	if player:
		player.add_trauma(0.5)
	_erupts_left -= 1
	if _erupts_left > 0:
		_burrow_cd = 0.9   # quick second dive
		_spit_cd = 0.4
	else:
		_burrow_cd = atk(5.5)
		_spit_cd = 0.6
	_set_state("recover")

func _spit_fan() -> void:
	var count := 5 if phase < 3 else 9
	var spread := 0.9 if phase < 3 else 1.4
	var from := global_position + Vector3.UP * (body_height + 0.3)
	var aim := (player.global_position + Vector3.UP - from).normalized()
	for k in count:
		var a := -spread * 0.5 + spread * k / float(count - 1)
		shoot(from, aim.rotated(Vector3.UP, a) * 20.0, ACID_DAMAGE, 0.35, Color(0.7, 1.0, 0.2))
	snd("attack", 0.0, "enemy_shoot")

# ------------------------------------------------------------------ fx (every peer)
func _dust_fx(g: Vector3) -> void:
	Mk.burst(get_tree().current_scene, g, Color(0.6, 0.48, 0.32), 8, 4.0, 0.16, 0.5, Vector3.UP, 50.0, -6.0)

func _erupt_fx(g: Vector3) -> void:
	var scene := get_tree().current_scene
	Mk.burst(scene, g + Vector3.UP * 0.3, Color(0.6, 0.48, 0.32), 50, 12.0, 0.2, 0.9, Vector3.UP, 60.0, -10.0)
	Mk.burst(scene, g + Vector3.UP * 0.3, Color(0.35, 0.25, 0.18), 20, 8.0, 0.25, 0.8, Vector3.UP, 90.0, -10.0)
	Mk.flash_light(scene, g + Vector3.UP, Color(1.0, 0.6, 0.3), 4.0, 12.0, 0.2)
