extends MapBase
## Map 6 "NEON DISTRICT" (1.3) - a night-time city grid, 152 x 152 m, all solid ground.
## Eight city blocks around a central plaza; 14 m streets make long speed lanes, the narrow 4 m alleys
## inside every block are made for chained wall-jumps. Low buildings have ramps to their roofs and
## rooftop bridges span the streets; tall towers are reached with jump pads. Neon signs everywhere.
## Layouts: STREETS (default), WALLS (barricades), SCATTER (random), TOWERS (columns to wall-jump up).

const EDGE := 76.0
const BLOCK := 28.0
const CENTERS := [-44.0, 0.0, 44.0]
const ROOF_LOW := 6.0
const NEON := [Color(1.0, 0.2, 0.7), Color(0.2, 0.9, 1.0), Color(0.75, 0.3, 1.0), Color(1.0, 0.75, 0.2)]

var m_asphalt: StandardMaterial3D
var m_walk: StandardMaterial3D
var m_bld: Array[StandardMaterial3D] = []
var m_roof: StandardMaterial3D
var m_metal: StandardMaterial3D

func _init() -> void:
	map_name = "NEON DISTRICT"
	music_track = "combat_2"
	sun_color = Color(0.55, 0.6, 1.0)
	sun_energy = 0.55
	sun_rotation = Vector3(-60, 30, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.08, 0.05, 0.18), Color(0.45, 0.25, 0.55), Color(0.16, 0.08, 0.26), 0.005, 1.3, 0.5)

func _make_materials() -> void:
	super._make_materials()
	m_asphalt = tex_mat("stone", Color(0.13, 0.13, 0.15), Color(0.09, 0.09, 0.11), 0.2, 0.0, 0.8)
	m_walk = tex_mat("tile", Color(0.3, 0.3, 0.33), Color(0.22, 0.22, 0.25), 0.4)
	m_bld = [tex_mat("brick", Color(0.32, 0.22, 0.25), Color(0.22, 0.15, 0.17), 0.3),
		tex_mat("plate", Color(0.22, 0.25, 0.3), Color(0.15, 0.17, 0.21), 0.4, 0.4, 0.5),
		tex_mat("grid", Color(0.2, 0.2, 0.24), Color(0.12, 0.12, 0.15), 0.35, 0.3, 0.6)]
	m_roof = tex_mat("plate", Color(0.18, 0.18, 0.2), Color(0.12, 0.12, 0.14), 0.4, 0.3, 0.6)
	m_metal = tex_mat("plate", Color(0.35, 0.36, 0.4), Color(0.25, 0.26, 0.3), 0.4, 0.6, 0.4)
	mat_floor = m_asphalt
	mat_wall = m_bld[0]
	mat_prop = m_metal
	mat_accent = Mk.mat(NEON[0], 1.5)

func build() -> void:
	shell(EDGE, EDGE, 16.0, m_asphalt, m_bld[2])
	var bi := 0
	for bx in CENTERS:
		for bz in CENTERS:
			if bx == 0.0 and bz == 0.0:
				_plaza()
			else:
				_block(Vector3(bx, 0, bz), bi)
				bi += 1
	_bridges()
	_street_props()
	_build_lights()
	_build_movers()

## A block: two buildings split by a 4 m alley (wall-jump lane), one low with a roof ramp, one tall.
func _block(c: Vector3, i: int) -> void:
	var along_x := i % 2 == 0
	var tall_h := 12.0 + float(i % 3) * 3.0
	var w := (BLOCK - 4.0) * 0.5   # building depth on each side of the alley
	platform(c + Vector3(0, 0.25, 0), Vector2(BLOCK + 2.0, BLOCK + 2.0), 0.25, m_walk)   # sidewalk
	var a := c + (Vector3(0, 0, -(w + 4.0) * 0.5) if along_x else Vector3(-(w + 4.0) * 0.5, 0, 0))
	var b := c + (Vector3(0, 0, (w + 4.0) * 0.5) if along_x else Vector3((w + 4.0) * 0.5, 0, 0))
	var size := Vector3(BLOCK, 0, w) if along_x else Vector3(w, 0, BLOCK)
	# low building (A) + ramp up the outside
	box(a + Vector3(0, ROOF_LOW * 0.5 + 0.25, 0), Vector3(size.x, ROOF_LOW, size.z), m_bld[i % 3])
	deco_box(a + Vector3(0, ROOF_LOW + 0.35, 0), Vector3(size.x + 0.3, 0.2, size.z + 0.3), m_roof)
	var out_dir := (a - c).normalized()
	if along_x:
		ramp(a + out_dir * (w * 0.5 + 1.8) + Vector3(-BLOCK * 0.5 + 1.0, 0.25, 0), Vector3.RIGHT, 12.0, ROOF_LOW, 3.4, m_metal)
	else:
		ramp(a + out_dir * (w * 0.5 + 1.8) + Vector3(0, 0.25, -BLOCK * 0.5 + 1.0), Vector3.BACK, 12.0, ROOF_LOW, 3.4, m_metal)
	box(a + Vector3(0, ROOF_LOW + 1.1, 0), Vector3(3.0, 1.6, 3.0), m_metal)   # roof unit (cover)
	# tall building (B) + jump pad in the alley
	box(b + Vector3(0, tall_h * 0.5 + 0.25, 0), Vector3(size.x, tall_h, size.z), m_bld[(i + 1) % 3])
	deco_box(b + Vector3(0, tall_h + 0.35, 0), Vector3(size.x + 0.3, 0.2, size.z + 0.3), m_roof)
	var pad := c + (Vector3(BLOCK * 0.3, 0.25, 0) if along_x else Vector3(0, 0.25, BLOCK * 0.3))
	jump_pad(pad, sqrt(2.0 * Tuning.gravity * (tall_h + 2.5)), (b - c).normalized() * 3.5, NEON[i % 4])
	# neon signs + lit windows
	var col: Color = NEON[i % 4]
	var face := -out_dir
	for k in [-8.0, 0.0, 8.0]:
		var side := Vector3(k, 0, 0) if along_x else Vector3(0, 0, k)
		window_glow(b + side + Vector3(0, tall_h * 0.6, 0) + (b - c).normalized() * (w * 0.5 + 0.06),
			Vector3(4.0, 1.4, 0.1) if along_x else Vector3(0.1, 1.4, 4.0), col.lerp(Color.WHITE, 0.5), Vector3.ZERO, 0.0, 1.0, 0.5)
	trim(a + Vector3(0, ROOF_LOW - 1.2, 0) + out_dir * (w * 0.5 + 0.08), Vector3(BLOCK * 0.7, 0.4, 0.1) if along_x else Vector3(0.1, 0.4, BLOCK * 0.7), col, 3.0)
	trim(b + Vector3(0, tall_h - 1.5, 0) - face * 0.0 + (b - c).normalized() * (w * 0.5 + 0.08), Vector3(6.0, 1.6, 0.1) if along_x else Vector3(0.1, 1.6, 6.0), NEON[(i + 2) % 4], 3.0)

## Central plaza: fountain stage with a ring of benches and four light pylons.
func _plaza() -> void:
	platform(Vector3(0, 0.25, 0), Vector2(BLOCK + 2.0, BLOCK + 2.0), 0.25, m_walk)
	pillar(Vector3(0, 0.25, 0), 5.0, 1.2, m_metal)
	pillar(Vector3(0, 1.45, 0), 2.0, 2.5, m_bld[1])
	trim(Vector3(0, 4.1, 0), Vector3(1.6, 0.3, 1.6), NEON[1], 4.0)
	for k in 4:
		var a := k * TAU / 4.0 + PI / 4.0
		var p := Vector3(cos(a), 0, sin(a)) * 10.0
		pillar(p + Vector3(0, 0.25, 0), 0.5, 8.0, m_metal, false)
		trim(p + Vector3(0, 7.0, 0), Vector3(1.2, 1.2, 1.2), NEON[k % 4], 4.0)
		box(p * 0.6 + Vector3(0, 0.75, 0), Vector3(3.5, 1.0, 1.0) if k % 2 == 0 else Vector3(1.0, 1.0, 3.5), m_metal)

## Rooftop bridges over the streets between the low buildings.
func _bridges() -> void:
	# each bridge links the LOW building of two neighbouring blocks across a street
	for p: Vector3 in [Vector3(-22, 0, -52), Vector3(22, 0, 36), Vector3(-52, 0, 22), Vector3(36, 0, -22)]:
		var along_x := absf(p.z) > absf(p.x)
		var size := Vector2(16.0, 3.0) if along_x else Vector2(3.0, 16.0)
		var top := ROOF_LOW + 0.25
		if area_free(Vector2(p.x, p.z), size * 0.5, top - 0.5, 1.0, 0.1):
			platform(p + Vector3(0, top, 0), size, 0.4, m_metal)
			railing(p + (Vector3(-8, top, -1.4) if along_x else Vector3(-1.4, top, -8)), p + (Vector3(8, top, -1.4) if along_x else Vector3(-1.4, top, 8)), 1.0, m_metal)

func _street_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6606
	# parked cars / dumpsters as cover in the streets
	for p: Vector3 in [Vector3(-22, 0, -10), Vector3(22, 0, 12), Vector3(-10, 0, 22), Vector3(12, 0, -22),
			Vector3(-66, 0, 8), Vector3(66, 0, -8), Vector3(8, 0, 66), Vector3(-8, 0, -66),
			Vector3(-22, 0, 60), Vector3(22, 0, -60), Vector3(60, 0, 22), Vector3(-60, 0, -22)]:
		var along_x := absf(p.x) > absf(p.z) == false
		var sz := Vector3(4.2, 1.5, 2.0) if along_x else Vector3(2.0, 1.5, 4.2)
		if area_free(Vector2(p.x, p.z), Vector2(sz.x, sz.z) * 0.5, 0.05, 2.0, 0.6):
			box(p + Vector3(0, 0.75, 0), sz, m_bld[rng.randi() % 3] if rng.randf() < 0.5 else m_metal)
			deco_box(p + Vector3(0, 1.75, 0), sz * Vector3(0.6, 0, 0.7) + Vector3(0, 0.5, 0), m_roof)
	# street lamps
	for x in [-22.0, 22.0]:
		for z in range(-66, 67, 22):
			if absf(z) < 4.0 or absf(z) > 60.0:
				continue
			pillar(Vector3(x, 0, z), 0.18, 6.0, m_metal, false)
			trim(Vector3(x, 6.1, z), Vector3(0.6, 0.2, 0.6), Color(1.0, 0.85, 0.6), 3.0)

func _build_lights() -> void:
	var i := 0
	for x in [-44.0, 0.0, 44.0]:
		for z in [-44.0, 0.0, 44.0]:
			var l := omni(Vector3(x, 10, z), NEON[i % 4], 2.2, 34.0)
			l.shadow_enabled = false
			i += 1
	for p: Vector3 in [Vector3(-22, 7, -22), Vector3(22, 7, 22), Vector3(-22, 7, 22), Vector3(22, 7, -22)]:
		omni(p, Color(1.0, 0.85, 0.6), 1.5, 26.0).shadow_enabled = false

func _build_movers() -> void:
	layout_names = ["STREETS", "WALLS", "SCATTER", "TOWERS"]
	for x in [-22.0, 22.0]:
		for z in [-56.0, -30.0, 30.0, 56.0]:
			std_col(Vector2(x, z), "tall" if absf(z) < 40.0 else "street", m_metal, NEON[1])
			std_col(Vector2(z, x), "tall" if absf(z) < 40.0 else "street", m_metal, NEON[0])
	for p: Vector2 in [Vector2(-8, -12), Vector2(8, 12), Vector2(12, -8), Vector2(-12, 8)]:
		std_col(p, "plaza", m_metal, NEON[2], 0.25)

func layout_targets(i: int) -> Dictionary:
	return std_col_targets(i)

func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.6, 12))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x in [-66.0, -22.0, 22.0, 66.0]:
		for z in [-66.0, -22.0, 22.0, 66.0]:
			if absf(x) == 22.0 and absf(z) == 22.0:
				continue
			out.append(Vector3(x, 0.5, z))
	for p: Vector3 in [Vector3(-22, 0.5, 0), Vector3(22, 0.5, 0), Vector3(0, 0.5, -22), Vector3(0, 0.5, 22),
			Vector3(-38, ROOF_LOW + 0.75, -52), Vector3(-8, ROOF_LOW + 0.75, -38), Vector3(6, ROOF_LOW + 0.75, 36), Vector3(36, ROOF_LOW + 0.75, -38)]:
		out.append(p)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([Vector3(-22, 14, -22), Vector3(22, 14, 22), Vector3(-22, 14, 22), Vector3(22, 14, -22),
		Vector3(0, 18, -44), Vector3(0, 18, 44), Vector3(-44, 22, 0), Vector3(44, 22, 0)])

func get_portal_position() -> Vector3:
	return Vector3(-8, 2.0, 18)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE * 2, 40, EDGE * 2))
