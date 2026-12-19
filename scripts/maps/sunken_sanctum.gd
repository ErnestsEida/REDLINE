extends MapBase
## MEGABOSS ARENA "THE SUNKEN SANCTUM" (1.7.0) - round 75, XAL'THUUN. A round temple courtyard (radius
## 46 m) sunk into the jungle, walled by terraces. A stepped ziggurat in the middle (climbable), 3 ALTARS on
## the ring (capture them to bind the serpent), broken pillars for cover. set_eclipse(k) darkens the sky.

const R := 46.0
const SEGS := 28
const LID := 70.0

var m_stone: StandardMaterial3D
var m_moss: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_jade: StandardMaterial3D
var m_gold: StandardMaterial3D
var altars: Array[Vector3] = []
var _env: Environment
var _sun: DirectionalLight3D
var _env_base := {}

func _init() -> void:
	map_name = "THE SUNKEN SANCTUM"
	music_track = "boss"
	sun_color = Color(1.0, 0.78, 0.55)
	sun_energy = 1.3
	sun_rotation = Vector3(-30, 60, 0)

func make_environment() -> Environment:
	_env = themed_environment(Color(0.32, 0.22, 0.32), Color(0.95, 0.55, 0.3), Color(0.55, 0.45, 0.35), 0.004, 0.65, 0.7)
	return _env

func _make_materials() -> void:
	super._make_materials()
	m_stone = tex_mat("stone", Color(0.55, 0.52, 0.42), Color(0.45, 0.42, 0.34), 0.15, 0.0, 0.9)
	m_moss = tex_mat("stone", Color(0.3, 0.4, 0.22), Color(0.24, 0.32, 0.18), 0.2, 0.0, 0.95)
	m_dark = tex_mat("brick", Color(0.36, 0.34, 0.28), Color(0.28, 0.26, 0.22), 0.25, 0.0, 0.9)
	m_jade = Mk.mat(Color(0.3, 1.0, 0.6), 2.0)
	m_gold = Mk.mat(Color(0.85, 0.65, 0.25))
	m_gold.metallic = 0.8
	mat_floor = m_stone
	mat_wall = m_dark
	mat_prop = m_stone
	mat_accent = m_jade

func rbox(pos: Vector3, size: Vector3, yaw: float, material: Material, parent: Node = null) -> StaticBody3D:
	var sb := box(pos, size, material, parent)
	sb.rotation.y = yaw
	_solids[-1] = sb.transform * AABB(-size * 0.5, size)
	return sb

func ring_pos(r: float, ang: float, y := 0.0) -> Vector3:
	return Vector3(sin(ang) * r, y, cos(ang) * r)

func build() -> void:
	box(Vector3(0, -0.5, 0), Vector3(R * 2 + 6, 1.0, R * 2 + 6), m_stone)
	var chord := 2.0 * (R + 2.0) * sin(PI / SEGS) + 0.6
	for i in SEGS:
		var a := TAU * i / SEGS
		# terraced walls (two steps) + jungle on top
		rbox(ring_pos(R + 2.0, a, 4.0), Vector3(chord, 8.0, 3.0), a, m_dark)
		rbox(ring_pos(R + 5.0, a, 8.0), Vector3(chord + 1.0, 16.0, 3.0), a, m_moss)
		if i % 2 == 0:
			var tree := deco_cyl(ring_pos(R + 7.0, a, 22.0), 0.8, 12.0, m_moss)
			var crown := Mk.sphere(5.0, Mk.mat(Color(0.16, 0.32, 0.14)), ring_pos(R + 7.0, a, 29.0))
			add_child(crown)
		var w := barrier_box(ring_pos(R + 0.5, a, LID * 0.5), Vector3(chord, LID, 1.0))
		w.rotation.y = a
	barrier_box(Vector3(0, LID + 0.5, 0), Vector3(R * 2 + 10, 1, R * 2 + 10))
	# floor rings
	for rr in [14.0, 30.0]:
		for i in 24:
			var a := TAU * i / 24.0
			var t := deco_box(ring_pos(rr, a, 0.02), Vector3(2.0 * rr * sin(PI / 24.0), 0.04, 0.5), m_dark, false)
			t.rotation.y = a
	_build_ziggurat()
	# altars
	for k in 3:
		var a := TAU * k / 3.0 + PI
		var p := ring_pos(32.0, a)
		altars.append(p)
		pillar(p, 2.4, 1.0, m_stone, false)
		var top := Mk.cylinder(1.6, 0.5, m_gold, p + Vector3.UP * 1.25)
		add_child(top)
		var gem := Mk.sphere(0.7, m_jade, p + Vector3.UP * 2.1)
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gem)
		for j in 4:
			var b := ring_pos(4.5, TAU * j / 4.0 + PI / 4.0) + p
			pillar(b, 0.4, 3.0, m_dark, false)
	# broken pillars (cover)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7575
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var rr := 22.0 if k % 2 == 0 else 40.0
		var p := ring_pos(rr, a)
		pillar(p, 1.3, rng.randf_range(3.5, 9.0), m_stone)
	omni(Vector3(0, 20, 0), Color(1.0, 0.7, 0.4), 2.0, 60.0)

func _build_ziggurat() -> void:
	var tiers := [[16.0, 4.0], [11.0, 4.0], [6.5, 4.0]]
	var y := 0.0
	for t in tiers:
		box(Vector3(0, y + t[1] * 0.5, 0), Vector3(t[0], t[1], t[0]), m_stone)
		trim(Vector3(0, y + t[1] - 0.3, -t[0] * 0.5 - 0.05), Vector3(t[0] * 0.8, 0.3, 0.1), m_jade, 1.5)
		y += t[1]
	box(Vector3(0, y + 2.0, 0), Vector3(4.0, 4.0, 4.0), m_dark)   # shrine on top
	var fire := Mk.sphere(1.0, Mk.mat(Color(0.4, 1.0, 0.6), 4.0), Vector3(0, y + 5.0, 0))
	add_child(fire)
	omni(Vector3(0, y + 5.0, 0), Color(0.4, 1.0, 0.6), 3.0, 30.0)
	# stairs up the four faces
	for k in 4:
		var d := Vector3(sin(k * PI * 0.5), 0, cos(k * PI * 0.5))
		ramp(d * 15.0, -d, 7.0, 4.0, 4.0, m_stone)
		ramp(d * 10.5 + Vector3.UP * 4.0, -d, 5.0, 4.0, 3.5, m_stone)

## 0 = dusk, 1 = full eclipse (phase 3 of the serpent).
func set_eclipse(k: float) -> void:
	if _env == null:
		return
	if _env_base.is_empty():
		_env_base = {"amb": _env.ambient_light_energy}
		for c in get_children():
			if c is DirectionalLight3D:
				_sun = c
		if _sun:
			_env_base["sun"] = _sun.light_energy
	_env.ambient_light_energy = lerpf(_env_base["amb"], 0.12, k)
	if _sun:
		_sun.light_energy = lerpf(_env_base.get("sun", 1.3), 0.15, k)
	var sm: ProceduralSkyMaterial = _env.sky.sky_material
	sm.sky_top_color = Color(0.32, 0.22, 0.32).lerp(Color(0.02, 0.0, 0.03), k)
	sm.sky_horizon_color = Color(0.95, 0.55, 0.3).lerp(Color(0.25, 0.05, 0.15), k)

# ------------------------------------------------------------------ API
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 40.0))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 12:
		var a := TAU * k / 12.0
		for rr in [18.0, 36.0]:
			var p := ring_pos(rr, a, 0.5)
			if spawn_point_ok(p):
				out.append(p)
	return out

func get_air_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 10:
		out.append(ring_pos(30.0, TAU * k / 10.0, 9.0))
	return out

func get_portal_position() -> Vector3:
	return Vector3(0, 0, 24.0)

func get_bounds() -> AABB:
	return AABB(Vector3(-R, -1, -R), Vector3(R * 2, LID, R * 2))
