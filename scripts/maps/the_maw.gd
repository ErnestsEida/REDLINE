extends MapBase
## MEGABOSS ARENA "THE MAW" (1.6.0) - round 25 (later 50/75/100). A ring of black stone (inner radius 22 m,
## outer 46 m) around a bottomless abyss where ABADDON, THE HOLLOW TITAN stands. Never in the normal map
## rotation (Run.MEGABOSS_MAP).
##   - The inner edge has a parapet + an invisible wall up to the lid: nobody can fall into the abyss.
##   - 8 monoliths around the ring: cover from the eye beam and the only shelter from APOCALYPSE.
##   - Giant chains run from the rim to the titan; ruins float in the red void.

const RI := 22.0          # inner (abyss) radius
const RO := 46.0          # outer radius
const SEGS := 28
const MONO_R := 34.0
const MONO_COUNT := 8
const LID := 75.0

var m_stone: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_rune: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_gold: StandardMaterial3D
var monoliths: Array[Vector3] = []

func _init() -> void:
	map_name = "THE MAW"
	music_track = "boss"
	sun_color = Color(1.0, 0.86, 0.78)
	sun_energy = 1.25
	sun_rotation = Vector3(-38, 30, 0)

func make_environment() -> Environment:
	var env := themed_environment(Color(0.03, 0.02, 0.035), Color(0.32, 0.08, 0.05), Color(0.16, 0.05, 0.04), 0.0022, 0.32, 0.85)
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.15
	return env

func _make_materials() -> void:
	super._make_materials()
	m_stone = tex_mat("stone", Color(0.2, 0.18, 0.19), Color(0.14, 0.12, 0.13), 0.12, 0.0, 0.9)
	m_dark = tex_mat("stone", Color(0.1, 0.09, 0.1), Color(0.07, 0.06, 0.07), 0.2, 0.0, 0.9)
	m_rune = Mk.mat(Color(1.0, 0.3, 0.08), 2.5)
	m_iron = tex_mat("plate", Color(0.22, 0.2, 0.2), Color(0.16, 0.15, 0.15), 0.3, 0.7, 0.5)
	m_gold = Mk.mat(Color(0.55, 0.4, 0.15))
	m_gold.metallic = 0.8
	mat_floor = m_stone
	mat_wall = m_dark
	mat_prop = m_dark
	mat_accent = m_rune

## Box rotated about Y (keeps the spawn-point solid list right).
func rbox(pos: Vector3, size: Vector3, yaw: float, material: Material, parent: Node = null) -> StaticBody3D:
	var sb := box(pos, size, material, parent)
	sb.rotation.y = yaw
	_solids[-1] = sb.transform * AABB(-size * 0.5, size)
	return sb

func ring_pos(r: float, ang: float, y := 0.0) -> Vector3:
	return Vector3(sin(ang) * r, y, cos(ang) * r)

func build() -> void:
	var mid := (RI + RO) * 0.5
	var width := RO - RI
	var chord := 2.0 * RO * sin(PI / SEGS) + 0.6
	for i in SEGS:
		var a := TAU * i / SEGS
		rbox(ring_pos(mid, a, -0.5), Vector3(chord, 1.0, width), a, m_stone)
		# rune inlay ring + radial seams (deco)
		var seam := deco_box(ring_pos(mid, a + PI / SEGS, 0.02), Vector3(0.25, 0.04, width - 2.0), m_dark, false)
		seam.rotation.y = a + PI / SEGS
		var rune := trim(ring_pos(RI + 3.0, a, 0.03), Vector3(chord * 0.55, 0.05, 0.35), m_rune, 2.0)
		rune.rotation.y = a
		# parapet on the abyss edge (low wall + invisible wall to the lid)
		rbox(ring_pos(RI + 0.6, a, 0.7), Vector3(2.0 * RI * sin(PI / SEGS) + 0.5, 1.4, 1.2), a, m_dark)
		# outer wall: tall broken stone
		var h := 12.0 + 6.0 * absf(sin(a * 3.0)) + (4.0 if i % 4 == 0 else 0.0)
		rbox(ring_pos(RO + 1.5, a, h * 0.5), Vector3(chord + 0.4, h, 3.0), a, m_dark)
		if i % 2 == 0:
			var sp := deco_box(ring_pos(RO + 0.4, a, h + 1.5), Vector3(1.0, 3.0, 1.0), m_iron, false)
			sp.rotation = Vector3(0.3, a, 0.0)
	# invisible containment: cylinder-ish walls of boxes on both edges + the lid
	for i in SEGS:
		var a := TAU * i / SEGS
		var c_in := 2.0 * RI * sin(PI / SEGS) + 0.8
		var w_in := invisible_box(ring_pos(RI - 0.2, a, LID * 0.5), Vector3(c_in, LID, 1.0))
		w_in.rotation.y = a
		var w_out := invisible_box(ring_pos(RO + 0.6, a, LID * 0.5), Vector3(chord + 0.6, LID, 1.0))
		w_out.rotation.y = a
	invisible_box(Vector3(0, LID + 0.5, 0), Vector3(RO * 2 + 10, 1, RO * 2 + 10))
	_build_monoliths()
	_build_decor()

func _build_monoliths() -> void:
	for k in MONO_COUNT:
		var a := TAU * (k + 0.5) / MONO_COUNT
		var p := ring_pos(MONO_R, a)
		monoliths.append(p)
		rbox(p + Vector3.UP * 7.0, Vector3(5.5, 14.0, 3.0), a, m_dark)
		rbox(p + Vector3.UP * 0.6, Vector3(7.0, 1.2, 4.6), a, m_stone)       # plinth
		var glyph := trim(p + Vector3.UP * 8.0 - Vector3(sin(a), 0, cos(a)) * 1.55, Vector3(0.5, 8.0, 0.1), m_rune, 2.5)
		glyph.rotation.y = a
		var cap := deco_box(p + Vector3.UP * 14.6, Vector3(6.2, 1.2, 3.6), m_iron)
		cap.rotation.y = a
		omni(p + Vector3.UP * 3.0 + Vector3(sin(a), 0, cos(a)) * 3.0, Color(1.0, 0.35, 0.12), 1.6, 14.0)

func _build_decor() -> void:
	# the abyss: a far-away glowing floor and mist rings (nothing to land on)
	var abyss := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = RI + 2.0
	cm.bottom_radius = RI + 2.0
	cm.height = 0.5
	abyss.mesh = cm
	abyss.material_override = Mk.mat(Color(0.6, 0.08, 0.02), 1.5)
	abyss.position = Vector3(0, -70.0, 0)
	add_child(abyss)
	var shaft_m := StandardMaterial3D.new()
	shaft_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaft_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shaft_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	shaft_m.albedo_color = Color(0.5, 0.06, 0.02, 0.35)
	for k in 3:   # glowing haze layers inside the pit
		var hz := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = RI
		hm.bottom_radius = RI
		hm.height = 0.2
		hz.mesh = hm
		hz.material_override = shaft_m
		hz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hz.position = Vector3(0, -12.0 - k * 16.0, 0)
		add_child(hz)
	omni(Vector3(0, -20, 0), Color(1.0, 0.3, 0.08), 6.0, 60.0)
	var fill := DirectionalLight3D.new()   # cold rim light from behind the titan: sculpts the obsidian
	fill.light_color = Color(0.45, 0.6, 1.0)
	fill.light_energy = 0.55
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-20, 180, 0)
	add_child(fill)
	# pit wall below the ring (so the abyss has sides)
	for i in SEGS:
		var a := TAU * i / SEGS
		var wall := deco_box(ring_pos(RI - 0.5, a, -36.0), Vector3(2.0 * RI * sin(PI / SEGS) + 0.6, 70.0, 1.5), m_dark, false)
		wall.rotation.y = a
	# giant chains from the rim to the titan
	for k in 4:   # (kept off the spawn side so they don't hide the titan)
		var a := PI * 0.5 + PI * k / 3.0 + PI * 0.25
		var from := ring_pos(RO + 2.0, a, 22.0)
		var to := ring_pos(10.0, a, 4.0)
		_chain_deco(from, to, 1.8)
	# floating ruins outside
	var r := RandomNumberGenerator.new()
	r.seed = 2501
	for k in 22:
		var a := r.randf() * TAU
		var p := ring_pos(r.randf_range(60.0, 110.0), a, r.randf_range(-10.0, 45.0))
		var sz := Vector3(r.randf_range(3, 10), r.randf_range(2, 8), r.randf_range(3, 10))
		var rock := deco_box(p, sz, m_stone if k % 3 else m_dark, false)
		rock.rotation = Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5))
		if k % 4 == 0:
			var crack := trim(p + Vector3.UP * (sz.y * 0.5 + 0.02), Vector3(sz.x * 0.6, 0.05, 0.3), m_rune, 2.0)
			crack.rotation.y = rock.rotation.y
	# braziers on the ring (between the monoliths)
	for k in MONO_COUNT:
		var a := TAU * k / MONO_COUNT
		var p := ring_pos(RO - 3.0, a)
		pillar(p, 0.7, 2.4, m_iron)
		var fire := Mk.sphere(0.6, Mk.mat(Color(1.0, 0.45, 0.1), 4.0), p + Vector3.UP * 2.9)
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fire)
		omni(p + Vector3.UP * 3.5, Color(1.0, 0.45, 0.15), 2.0, 16.0)

func _chain_deco(a: Vector3, b: Vector3, link: float) -> void:
	var n := int(a.distance_to(b) / (link * 1.5))
	var d := (b - a).normalized()
	for k in n:
		var t := (k + 0.5) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sin(t * PI) * 6.0   # sag
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = link * 0.35
		tm.outer_radius = link * 0.55
		tm.rings = 12
		tm.ring_segments = 6
		mi.mesh = tm
		mi.material_override = m_iron
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = p
		mi.look_at(p + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
		mi.rotate_object_local(Vector3.FORWARD, PI * 0.5 * (k % 2))
		mi.scale = Vector3(1.0, 1.0, 1.6)

# ------------------------------------------------------------------ API
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 40.0))   # facing -Z: straight at the titan

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 16:
		var a := TAU * k / 16.0
		for r in [28.0, 41.0]:
			var p := ring_pos(r, a, 0.5)
			if spawn_point_ok(p):
				out.append(p)
	return out

func get_air_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 12:
		out.append(ring_pos(36.0, TAU * k / 12.0, 9.0))
	return out

func get_portal_position() -> Vector3:
	return Vector3(0, 0, 30.0)

func get_bounds() -> AABB:
	return AABB(Vector3(-RO, -1, -RO), Vector3(RO * 2, LID, RO * 2))

## True if `p` is on the walkable ring.
static func on_ring(p: Vector3) -> bool:
	var r := Vector2(p.x, p.z).length()
	return r > RI + 1.5 and r < RO - 1.0
