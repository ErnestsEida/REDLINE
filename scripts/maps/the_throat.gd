extends MapBase
## MEGABOSS ARENA "THE THROAT" (1.7.0) - round 100, THE MAW. The bottom of the abyss: a round floor of
## flesh and bone (radius 44 m) inside a cavern of ribs, with 8 bone pillars for cover. The Maw floats above
## the middle. Never in the normal map rotation.

const R := 44.0
const SEGS := 28
const LID := 70.0

var m_flesh: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_bone: StandardMaterial3D
var m_glow: StandardMaterial3D
var pillars: Array[Vector3] = []

func _init() -> void:
	map_name = "THE THROAT"
	music_track = "boss"
	sun_color = Color(1.0, 0.6, 0.65)
	sun_energy = 0.9
	sun_rotation = Vector3(-60, 20, 0)

func make_environment() -> Environment:
	var env := themed_environment(Color(0.06, 0.0, 0.04), Color(0.35, 0.04, 0.1), Color(0.25, 0.03, 0.08), 0.004, 0.45, 0.9)
	env.adjustment_saturation = 1.15
	return env

func _make_materials() -> void:
	super._make_materials()
	m_flesh = tex_mat("stone", Color(0.45, 0.12, 0.14), Color(0.36, 0.08, 0.1), 0.12, 0.0, 0.6)
	m_dark = tex_mat("stone", Color(0.22, 0.05, 0.08), Color(0.16, 0.03, 0.06), 0.2, 0.0, 0.7)
	m_bone = tex_mat("stone", Color(0.82, 0.76, 0.64), Color(0.72, 0.66, 0.54), 0.25, 0.0, 0.7)
	m_glow = Mk.mat(Color(1.0, 0.25, 0.3), 2.2)
	mat_floor = m_flesh
	mat_wall = m_dark
	mat_prop = m_bone
	mat_accent = m_glow

func rbox(pos: Vector3, size: Vector3, yaw: float, material: Material, parent: Node = null) -> StaticBody3D:
	var sb := box(pos, size, material, parent)
	sb.rotation.y = yaw
	_solids[-1] = sb.transform * AABB(-size * 0.5, size)
	return sb

func ring_pos(r: float, ang: float, y := 0.0) -> Vector3:
	return Vector3(sin(ang) * r, y, cos(ang) * r)

func build() -> void:
	box(Vector3(0, -0.5, 0), Vector3(R * 2 + 6, 1.0, R * 2 + 6), m_flesh)
	var chord := 2.0 * (R + 2.0) * sin(PI / SEGS) + 0.6
	for i in SEGS:
		var a := TAU * i / SEGS
		rbox(ring_pos(R + 2.5, a, 6.0), Vector3(chord, 12.0, 3.0), a, m_dark)
		var lump := Mk.sphere(4.0 + (i % 3), m_flesh if i % 2 else m_dark, ring_pos(R + 3.0, a, 13.0 + (i % 4)))
		add_child(lump)
		var w := barrier_box(ring_pos(R + 0.6, a, LID * 0.5), Vector3(chord, LID, 1.0))
		w.rotation.y = a
		if i % 2 == 0:   # ribs arching over the cavern
			for j in 6:
				var t := j / 5.0
				var p := ring_pos((R + 4.0) * (1.0 - t * 0.35), a, 12.0 + sin(t * PI * 0.5) * 34.0)
				var rib := deco_box(p, Vector3(2.0, 2.0, 7.0), m_bone, false)
				rib.rotation = Vector3(-t * 1.2, a, 0)
	barrier_box(Vector3(0, LID + 0.5, 0), Vector3(R * 2 + 10, 1, R * 2 + 10))
	# glowing veins on the floor + the center (event horizon) mark
	for i in 16:
		var a := TAU * i / 16.0
		var v := trim(ring_pos(26.0, a, 0.03), Vector3(0.35, 0.05, 30.0), m_glow, 1.5)
		v.rotation.y = a
	for i in 24:
		var a := TAU * i / 24.0
		var t := trim(ring_pos(8.0, a, 0.04), Vector3(2.2, 0.05, 0.4), m_glow, 2.5)
		t.rotation.y = a
	# bone pillars (cover)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var p := ring_pos(28.0, a)
		pillars.append(p)
		pillar(p, 2.0, 12.0, m_bone)
		for j in 3:
			var sp := deco_box(p + Vector3(0, 4.0 + j * 3.0, 0) + Vector3(sin(a + j), 0, cos(a + j)) * 2.0, Vector3(0.5, 3.0, 0.5), m_bone, false)
			sp.rotation = Vector3(0.6, a + j, 0.3)
	omni(Vector3(0, 6, 0), Color(1.0, 0.25, 0.3), 3.0, 40.0)

# ------------------------------------------------------------------ API
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 38.0))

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
	return Vector3(0, 0, 22.0)

func get_bounds() -> AABB:
	return AABB(Vector3(-R, -1, -R), Vector3(R * 2, LID, R * 2))
