extends BossBase
## THE TEMPEST (1.5.0): a flying storm elemental that circles above the arena.
##   Storm orbs: volleys of slow, crackling orbs (parry them back!).
##   Lightning field: a grid of rings around you; bolts strike them a moment later.
##   Dive: a telegraphed charge straight through you, then it climbs back up.
##   Phase 2 (60%): bigger orb volleys. Phase 3 (25%): a ring of bolts closes in around every player.

const ORB_DAMAGE := 14.0
const BOLT_DAMAGE := 26.0
const BOLT_RADIUS := 2.4
const DIVE_DAMAGE := 28.0
const DIVE_SPEED := 32.0
const HOVER := 8.0
const ORBIT := 15.0

var _orb_cd := 3.0
var _field_cd := 1.5
var _dive_cd := 8.0
var _orbs_left := 0
var _orb_t := 0.0
var _orbit_dir := 1.0
var _dive_dir := Vector3.ZERO
var _dive_hit: Array = []
var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _ring_a: Node3D
var _ring_b: Node3D
var _shards: Node3D
var _no_los := 0.0
var _los_t := 0.0

func _init() -> void:
	super._init()
	enemy_id = "tempest"
	boss_name = "THE TEMPEST"
	max_hp = 60.0
	flying = true
	body_height = 3.6
	head_radius = 0.6
	body_radius = 1.0
	hit_radius = 1.3
	move_speed = 9.0
	body_color = Color(0.25, 0.3, 0.45)
	head_color = Color(0.6, 0.8, 1.0)
	phase_thresholds = [0.6, 0.25]

# ------------------------------------------------------------------ model
func _skin_slots() -> Dictionary:
	return {"storm_core": _core_mat}

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	_core_mat = Mk.mat(Color(0.55, 0.8, 1.0), 4.0)
	var cloud := Mk.mat(Color(0.2, 0.24, 0.32))
	var bolt := Mk.mat(Color(0.7, 0.9, 1.0), 3.0)
	# storm-cloud body: a cluster of dark puffs around a glowing eye
	for k in 10:
		var a := TAU * k / 10.0
		var r := 0.9 + (k % 3) * 0.2
		_puff(Mk.sphere(r, cloud if k % 2 == 0 else bm, Vector3(cos(a) * 1.1, 1.8 + sin(a * 2.0) * 0.4, sin(a) * 1.1)))
	for k in 4:
		_puff(Mk.sphere(0.7, bm, Vector3(cos(k * 1.57) * 0.6, 0.9 - k * 0.15, sin(k * 1.57) * 0.6)))   # trailing tail
	_core = Mk.sphere(0.6, hm, Vector3(0, 2.9, -0.4))
	visual.add_child(_core)
	visual.add_child(Mk.sphere(0.35, _core_mat, Vector3(0, 2.9, -0.85)))   # eye
	# two spinning lightning rings
	_ring_a = Node3D.new()
	_ring_a.name = "ring_a"   # 1.9.0: named pivots for the Blender model
	_ring_a.position = Vector3(0, 2.0, 0)
	visual.add_child(_ring_a)
	_ring_b = Node3D.new()
	_ring_b.name = "ring_b"
	_ring_b.position = Vector3(0, 2.0, 0)
	_ring_b.rotation.x = 1.2
	visual.add_child(_ring_b)
	for ring in [_ring_a, _ring_b]:
		for k in 8:
			var a := TAU * k / 8.0
			var seg := Mk.box(Vector3(0.08, 0.08, 0.9), bolt, Vector3(cos(a) * 2.3, 0, sin(a) * 2.3))
			seg.rotation.y = -a
			ring.add_child(seg)
	# orbiting ice shards
	_shards = Node3D.new()
	_shards.name = "shards"
	_shards.position = Vector3(0, 2.0, 0)
	visual.add_child(_shards)
	for k in 5:
		var a := TAU * k / 5.0
		var sh := Mk.box(Vector3(0.18, 0.7, 0.18), _core_mat, Vector3(cos(a) * 3.0, sin(a * 3.0) * 0.4, sin(a) * 3.0))
		sh.rotation = Vector3(0.5, a, 0.3)
		_shards.add_child(sh)

func _puff(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(m)

func _animate(delta: float) -> void:
	if _ring_a == null:
		return
	var spin := 1.0 + phase * 0.6 + _windup_glow * 3.0
	_ring_a.rotation.y += delta * spin * 1.5
	_ring_b.rotation.y -= delta * spin
	_shards.rotation.y += delta * spin * 0.7
	_core_mat.emission_energy_multiplier = 4.0 + _windup_glow * 8.0 + (2.0 if state == "dive" else 0.0)

func _should_face_player() -> bool:
	return state not in ["intro", "dive"]

# ------------------------------------------------------------------ AI
func _on_phase(n: int) -> void:
	attack_speed_mult *= 1.15 if n == 2 else 1.25

func _boss_ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_orb_cd -= delta
	_field_cd -= delta
	_dive_cd -= delta
	tick_strikes(delta)
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = 0.25
		_no_los = 0.0 if has_los_to_player(global_position + Vector3.UP * 2.0) else _no_los + 0.25
	var flat := Vector3(to_p.x, 0, to_p.z)
	match state:
		"chase":
			if _field_cd <= 0.0:
				_set_state("field_windup")
				bsnd("boss_roar", 0.0, "summon")
				return _hover_move(flat, delta) * 0.3
			if _dive_cd <= 0.0 and dist < 30.0 and has_los_to_player(global_position + Vector3.UP * 2.0):
				_set_state("dive_windup")
				snd("windup", 4.0, "windup")
				var tgt := player.global_position + Vector3.UP * 0.8
				_dive_dir = (tgt - global_position - Vector3.UP * 2.0).normalized()
				var g := Vector3(player.global_position.x, ground_y(player.global_position) + 0.02, player.global_position.z)
				var start := Vector3(global_position.x, g.y, global_position.z)
				line_marker(start, g + Vector3(_dive_dir.x, 0, _dive_dir.z).normalized() * 8.0, 2.4, atk(0.8), Color(0.5, 0.8, 1.0))
				return Vector3.ZERO
			if _orb_cd <= 0.0 and has_los_to_player(global_position + Vector3.UP * 2.0):
				_orbs_left = 5 + 3 * (phase - 1)
				_orb_t = 0.0
				_set_state("orbs")
				return Vector3.ZERO
			return _hover_move(flat, delta)
		"orbs":
			_orb_t -= delta
			if _orb_t <= 0.0 and _orbs_left > 0:
				_orb_t = atk(0.22)
				_orbs_left -= 1
				var from := global_position + Vector3.UP * 2.6
				var aim := (player.global_position + Vector3.UP - from).normalized()
				aim = aim.rotated(Vector3.UP, randf_range(-0.25, 0.25))
				shoot(from, aim * 15.0, ORB_DAMAGE, 0.5, Color(0.55, 0.8, 1.0))
				snd("attack", -2.0, "enemy_shoot")
			if _orbs_left <= 0:
				_orb_cd = atk(3.5)
				_set_state("recover")
			return _hover_move(flat, delta) * 0.4
		"field_windup":
			_windup_glow = clampf(state_time / atk(0.5), 0.0, 1.0)
			if state_time >= atk(0.5):
				_field()
				_field_cd = atk(7.0)
				_set_state("recover")
			return Vector3.ZERO
		"dive_windup":
			_windup_glow = clampf(state_time / atk(0.8), 0.0, 1.0)
			if state_time >= atk(0.8):
				_dive_hit.clear()
				_set_state("dive")
				bsnd("boss_roar", 2.0, "", true)
			return Vector3.ZERO
		"dive":
			for pl in EnemyNet.players_alive():
				if pl in _dive_hit:
					continue
				var d: Vector3 = pl.global_position + Vector3.UP - (global_position + Vector3.UP * 2.0)
				if d.length() < 2.8:
					_dive_hit.append(pl)
					EnemyNet.hurt(self, pl, DIVE_DAMAGE, "tempest")
					pl.add_impulse(_dive_dir * 14.0 + Vector3.UP * 6.0)
			var near_ground := global_position.y < ground_y(global_position) + 0.6 and _dive_dir.y < 0.0
			if state_time >= atk(1.0) or near_ground or (state_time > 0.15 and get_slide_collision_count() > 0):
				_dive_cd = atk(8.0)
				_orbit_dir = -_orbit_dir
				flash(global_position + Vector3.UP, Color(0.6, 0.85, 1.0), 5.0, 14.0, 0.2)
				_set_state("recover")
				return Vector3.ZERO
			return _dive_dir * DIVE_SPEED
		"recover":
			if state_time >= atk(0.5):
				_set_state("chase")
			return Vector3.UP * 4.0
	return Vector3.ZERO

## Circle the player at ORBIT m, HOVER m above the ground.
func _hover_move(flat: Vector3, _delta: float) -> Vector3:
	var to := flat
	var l := to.length()
	var radial := Vector3.ZERO
	var orbit := ORBIT if _no_los < 1.0 else 3.0   # lost sight (pillar, wall, roof): come in close
	if l > 0.1:
		radial = to.normalized() * clampf((l - orbit) * 0.6, -1.0, 1.0)
	var tangent := to.normalized().cross(Vector3.UP) * _orbit_dir if l > 0.1 else Vector3.ZERO
	var want_y := maxf(ground_y(global_position), player.global_position.y) + (HOVER if _no_los < 2.0 else 3.0)
	var up := clampf((want_y - global_position.y) * 0.8, -1.0, 1.0)
	if randf() < 0.004:
		_orbit_dir = -_orbit_dir
	return (radial + tangent * 0.8) * move_speed + Vector3.UP * up * move_speed * 0.8

func _field() -> void:
	for pl in EnemyNet.players_alive():
		var c: Vector3 = pl.global_position
		queue_strike(c, atk(1.1), BOLT_RADIUS, BOLT_DAMAGE, "bolt", Color(0.5, 0.8, 1.0))
		var off := randf() * TAU
		for k in 6:
			var a := off + TAU * k / 6.0
			queue_strike(c + Vector3(cos(a), 0, sin(a)) * 5.0, atk(1.1) + 0.15, BOLT_RADIUS, BOLT_DAMAGE, "bolt", Color(0.5, 0.8, 1.0))
		if phase >= 3:   # a closing ring
			for k in 10:
				var a := TAU * k / 10.0
				queue_strike(c + Vector3(cos(a), 0, sin(a)) * 9.0, atk(1.5), BOLT_RADIUS, BOLT_DAMAGE, "bolt", Color(0.5, 0.8, 1.0))

func _strike(s: Array) -> void:
	hurt_in_radius(s[0], s[2], s[3], 6.0)
	EnemyNet.event(self, "_bolt_fx", [s[0]])
	_bolt_fx(s[0])

func _bolt_fx(g: Vector3) -> void:
	var scene := get_tree().current_scene
	var prev := g + Vector3.UP * 25.0
	for k in 6:
		var p := g.lerp(g + Vector3.UP * 25.0, 1.0 - float(k + 1) / 6.0)
		if k < 5:
			p += Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
		Mk.tracer(scene, prev, p, Color(0.65, 0.85, 1.0), 0.12, 0.2)
		prev = p
	Mk.burst(scene, g + Vector3.UP * 0.3, Color(0.6, 0.85, 1.0), 16, 8.0, 0.1, 0.4, Vector3.UP, 90.0)
	Mk.flash_light(scene, g + Vector3.UP, Color(0.6, 0.8, 1.0), 6.0, 12.0, 0.15)
	if Sfx.has_sound("rail_fire"):
		Sfx.play_at("rail_fire", g, -8.0)
