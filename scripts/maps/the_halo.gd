extends MapBase
## MEGABOSS ARENA "THE HALO" (1.7.0) - round 50, SERAPH-9. A round orbital platform (radius 44 m) hanging
## over a planet. SERAPH-9 circles outside the rim. Invisible walls on the rim (nobody falls into space).
## 6 cover blocks (torpedo cover) and a reactor dais in the middle. Never in the normal map rotation.

const R := 44.0
const SEGS := 28
const LID := 75.0

var m_deck: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_glow: StandardMaterial3D
var m_hazard: StandardMaterial3D
var covers: Array[Vector3] = []

func _init() -> void:
	map_name = "THE HALO"
	music_track = "boss"
	sun_color = Color(0.92, 0.95, 1.0)
	sun_energy = 1.35
	sun_rotation = Vector3(-55, 20, 0)

func make_environment() -> Environment:
	var env := themed_environment(Color(0.02, 0.03, 0.08), Color(0.12, 0.2, 0.38), Color(0.05, 0.08, 0.15), 0.0008, 1.0, 0.9)
	env.adjustment_contrast = 1.12
	return env

func _make_materials() -> void:
	super._make_materials()
	m_deck = tex_mat("plate", Color(0.42, 0.45, 0.5), Color(0.33, 0.35, 0.4), 0.18, 0.4, 0.5)
	m_dark = tex_mat("plate", Color(0.16, 0.18, 0.22), Color(0.12, 0.13, 0.16), 0.3, 0.6, 0.45)
	m_glow = Mk.mat(Color(0.4, 0.85, 1.0), 2.5)
	m_hazard = tex_mat("hazard", Color(0.95, 0.75, 0.15), Color(0.1, 0.1, 0.1), 0.5)
	mat_floor = m_deck
	mat_wall = m_dark
	mat_prop = m_dark
	mat_accent = m_glow

func rbox(pos: Vector3, size: Vector3, yaw: float, material: Material, parent: Node = null) -> StaticBody3D:
	var sb := box(pos, size, material, parent)
	sb.rotation.y = yaw
	_solids[-1] = sb.transform * AABB(-size * 0.5, size)
	return sb

func ring_pos(r: float, ang: float, y := 0.0) -> Vector3:
	return Vector3(sin(ang) * r, y, cos(ang) * r)

func build() -> void:
	box(Vector3(0, -0.5, 0), Vector3(62, 1.0, 62), m_deck)
	var chord := 2.0 * R * sin(PI / SEGS) + 0.6
	for i in SEGS:
		var a := TAU * i / SEGS
		rbox(ring_pos((R + 26.0) * 0.5, a, -0.5), Vector3(chord, 1.0, R - 26.0 + 2.0), a, m_deck)
		var rim := rbox(ring_pos(R + 0.4, a, 0.5), Vector3(chord, 1.0, 0.8), a, m_dark)   # low rim
		var stripe := trim(ring_pos(R - 1.2, a, 0.03), Vector3(chord * 0.7, 0.05, 0.5), m_glow, 2.0)
		stripe.rotation.y = a
		var wall := barrier_box(ring_pos(R + 0.8, a, LID * 0.5), Vector3(chord + 0.4, LID, 1.0))
		wall.rotation.y = a
		if i % 2 == 0:   # hull under the deck
			var hull := deco_box(ring_pos(R - 6.0, a, -4.0), Vector3(chord, 6.0, 10.0), m_dark, false)
			hull.rotation.y = a
	barrier_box(Vector3(0, LID + 0.5, 0), Vector3(R * 2 + 10, 1, R * 2 + 10))
	# seams / glow rings on the deck
	for r in [12.0, 26.0]:
		for i in 24:
			var a := TAU * i / 24.0
			var t := trim(ring_pos(r, a, 0.03), Vector3(2.0 * r * sin(PI / 24.0), 0.05, 0.25), m_glow if r == 12.0 else m_dark, 1.5)
			t.rotation.y = a
	# reactor dais
	pillar(Vector3(0, 0, 0), 5.0, 0.8, m_dark, false)
	var reactor := Mk.sphere(2.2, Mk.mat(Color(0.4, 0.85, 1.0), 4.0), Vector3(0, 2.6, 0))
	reactor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(reactor)
	omni(Vector3(0, 3.0, 0), Color(0.4, 0.8, 1.0), 3.0, 22.0)
	# cover blocks
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var p := ring_pos(24.0, a)
		covers.append(p)
		rbox(p + Vector3.UP * 2.5, Vector3(6.0, 5.0, 2.6), a, m_dark)
		var strip := trim(p + Vector3.UP * 4.0 - Vector3(sin(a), 0, cos(a)) * 1.35, Vector3(5.0, 0.3, 0.1), m_hazard, 0.5)
		strip.rotation.y = a
	_build_space()

func _build_space() -> void:
	# planet + atmosphere, station trusses, stars
	var planet := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 420.0
	sm.height = 840.0
	sm.radial_segments = 64
	sm.rings = 32
	planet.mesh = sm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.2, 0.32, 0.55)
	pm.emission_enabled = true
	pm.emission = Color(0.08, 0.16, 0.32)
	planet.material_override = pm
	planet.position = Vector3(-260, -480, -620)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(planet)
	var atmo := MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = 440.0
	am.height = 880.0
	am.radial_segments = 64
	am.rings = 32
	atmo.mesh = am
	var atm := StandardMaterial3D.new()
	atm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	atm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	atm.albedo_color = Color(0.4, 0.7, 1.0, 0.12)
	atm.cull_mode = BaseMaterial3D.CULL_FRONT
	atmo.material_override = atm
	atmo.position = planet.position
	atmo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(atmo)
	for k in 4:   # truss arms holding the platform
		var a := TAU * k / 4.0 + PI / 4.0
		for j in 6:
			var p := ring_pos(R + 6.0 + j * 9.0, a, -6.0 - j * 1.5)
			var b := deco_box(p, Vector3(2.0, 2.0, 9.0), m_dark, false)
			b.rotation.y = a
			if j % 2 == 0:
				var l := trim(p + Vector3.UP * 1.05, Vector3(0.4, 0.05, 6.0), m_glow, 2.0)
				l.rotation.y = a
	var r := RandomNumberGenerator.new()
	r.seed = 5050
	var star_m := Mk.mat(Color(1, 1, 1), 3.0, true)
	for k in 140:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 1), r.randf_range(-1, 1)).normalized()
		var s := Mk.sphere(r.randf_range(0.6, 1.8), star_m, d * 900.0)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)

# ------------------------------------------------------------------ API
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 36.0))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 12:
		var a := TAU * k / 12.0
		for rr in [14.0, 34.0]:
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
	return Vector3(0, 0, 16.0)

func get_bounds() -> AABB:
	return AABB(Vector3(-R, -1, -R), Vector3(R * 2, LID, R * 2))
