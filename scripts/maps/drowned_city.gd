extends MapBase
## Map 4 "DROWNED CITY" (0.5.0) - a ruined, half-sunk city district (144 x 144 m).
## A 5x5 grid of city blocks around a raised central plaza with a fountain. Most blocks are
## buildings you can climb (outside ramps up to the roof, rooftop bridges between neighbours),
## some are ruins / rubble yards. Two dry storm channels cut across the district (1.0: no more acid),
## crossed by bridges at every street; ramps at the ends and in the middle lead back up.
## Layouts: STREETS (default), BARRICADES (cover blocks rise in the streets), TOWERS (tall
## columns to wall-jump onto roofs), RUBBLE (random blocks of every height).

const EDGE := 72.0
const BLOCK := 26.0          # block pitch
const FOOT := 16.0           # building footprint
const CANAL_Z := 39.0        # canals at z = +-39
const CANAL_W := 8.0
const CANAL_FLOOR := -4.0
const PLAZA_Y := 1.5
const COL_H := 12.0
const HEIGHTS := [5.0, 7.0, 4.0, 6.0, 9.0, 4.0, 6.0, 7.0, 5.0, 8.0, 6.0, 4.0, 0.0, 5.0, 7.0, 6.0, 9.0, 5.0, 4.0, 7.0, 6.0, 8.0, 5.0, 6.0, 4.0]
const RUINS := [6, 18]       # block indices that are rubble yards instead of buildings

var m_concrete: StandardMaterial3D
var m_brick: StandardMaterial3D
var m_road: StandardMaterial3D
var m_rust: StandardMaterial3D
var m_moss: StandardMaterial3D

var _roofs := {}             # block index -> roof top (Vector3), only buildings with a ramp
var _cols: Array[Dictionary] = []   # {idx, pos: Vector2, xs: bool (in a north-south street)}

func _init() -> void:
	map_name = "DROWNED CITY"
	music_track = "combat_2"
	sun_color = Color(0.75, 0.85, 1.0)
	sun_energy = 0.9
	sun_rotation = Vector3(-40, -30, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.12, 0.16, 0.2), Color(0.45, 0.55, 0.5), Color(0.3, 0.38, 0.36), 0.0065, 0.75, 0.6)

func _make_materials() -> void:
	super._make_materials()
	m_concrete = tex_mat("plate", Color(0.42, 0.43, 0.42), Color(0.33, 0.34, 0.34), 0.35)
	m_brick = tex_mat("brick", Color(0.45, 0.3, 0.25), Color(0.33, 0.22, 0.19), 0.45)
	m_road = tex_mat("stone", Color(0.2, 0.21, 0.22), Color(0.13, 0.14, 0.15), 0.2, 0.0, 0.95)
	m_rust = tex_mat("plate", Color(0.45, 0.25, 0.15), Color(0.3, 0.16, 0.1), 0.5, 0.4, 0.6)
	m_moss = tex_mat("stone", Color(0.22, 0.32, 0.2), Color(0.14, 0.2, 0.13), 0.3)
	mat_floor = m_road
	mat_wall = m_brick
	mat_prop = m_concrete
	mat_accent = Mk.mat(Color(0.4, 1.0, 0.35), 1.0)

static func block_center(i: int) -> Vector3:
	return Vector3((i % 5 - 2) * BLOCK, 0, (i / 5 - 2) * BLOCK)

func build() -> void:
	# ground: three strips around the two canals
	var zs := [[-EDGE, -CANAL_Z - CANAL_W * 0.5], [-CANAL_Z + CANAL_W * 0.5, CANAL_Z - CANAL_W * 0.5], [CANAL_Z + CANAL_W * 0.5, EDGE]]
	for r in zs:
		var z0: float = r[0]
		var z1: float = r[1]
		platform(Vector3(0, 0, (z0 + z1) * 0.5), Vector2(EDGE * 2, z1 - z0), 1.0, m_road)
	_build_canals()
	# outer city wall + invisible containment
	for s: float in [-1.0, 1.0]:
		wall_x(s * (EDGE + 1.0), -EDGE - 2, EDGE + 2, 14.0, 2.0, [], m_brick)
		wall_z(s * (EDGE + 1.0), -EDGE, EDGE, 14.0, 2.0, [], m_brick)
		invisible_box(Vector3(s * (EDGE + 1.5), 25, 0), Vector3(1, 50, EDGE * 2 + 6))
		invisible_box(Vector3(0, 25, s * (EDGE + 1.5)), Vector3(EDGE * 2 + 6, 50, 1))
	invisible_box(Vector3(0, 45.5, 0), Vector3(EDGE * 2 + 6, 1, EDGE * 2 + 6))
	for i in 25:
		if i == 12:
			_build_plaza()
		elif i in RUINS:
			_build_ruin(i)
		else:
			_build_building(i)
	_build_bridges()
	_build_lights()
	_build_movers()

func _build_canals() -> void:
	for s: float in [-1.0, 1.0]:
		var z := s * CANAL_Z
		box(Vector3(0, CANAL_FLOOR - 0.5, z), Vector3(EDGE * 2, 1.0, CANAL_W), m_moss)
		# 1.0: dry channel - ramps back up to the street (both ends + between the middle bridges)
		ramp(Vector3(-EDGE + 14.0, CANAL_FLOOR, z), Vector3.LEFT, 12.0, -CANAL_FLOOR, CANAL_W - 0.4, m_concrete)
		ramp(Vector3(EDGE - 14.0, CANAL_FLOOR, z), Vector3.RIGHT, 12.0, -CANAL_FLOOR, CANAL_W - 0.4, m_concrete)
		ramp(Vector3(8.0, CANAL_FLOOR, z), Vector3.LEFT, 12.0, -CANAL_FLOOR, CANAL_W - 0.4, m_concrete)
		# canal walls (visible faces under the street edge)
		for e: float in [-1.0, 1.0]:
			deco_box(Vector3(0, -2.0, z + e * (CANAL_W * 0.5 - 0.05)), Vector3(EDGE * 2, 4.0, 0.1), m_moss, false)
		# bridges at every north-south street
		for x: float in [-65.0, -39.0, -13.0, 13.0, 39.0, 65.0]:
			platform(Vector3(x, 0, z), Vector2(6.0, CANAL_W + 1.0), 0.6, m_rust)
			railing(Vector3(x - 3.0, 0, z - CANAL_W * 0.5), Vector3(x - 3.0, 0, z + CANAL_W * 0.5), 1.0, m_rust)
			railing(Vector3(x + 3.0, 0, z - CANAL_W * 0.5), Vector3(x + 3.0, 0, z + CANAL_W * 0.5), 1.0, m_rust)

func _build_building(i: int) -> void:
	var c := block_center(i)
	var h: float = HEIGHTS[i]
	var mat := m_brick if i % 3 != 1 else m_concrete
	box(c + Vector3(0, h * 0.5, 0), Vector3(FOOT, h, FOOT), mat)
	# roof slab edge + parapet trim (no collision)
	deco_box(c + Vector3(0, h + 0.1, 0), Vector3(FOOT + 0.4, 0.2, FOOT + 0.4), m_concrete)
	for e: float in [-1.0, 1.0]:
		deco_box(c + Vector3(e * (FOOT * 0.5 - 0.1), h + 0.45, 0), Vector3(0.2, 0.5, FOOT), m_concrete)
	# windows on the street faces
	for k in int(h / 3.0):
		var y := 1.8 + k * 3.0
		for e: float in [-1.0, 1.0]:
			window_glow(c + Vector3(e * (FOOT * 0.5 + 0.06), y, -4.0), Vector3(0.1, 1.2, 2.4), Color(0.9, 1.0, 0.75), Vector3.ZERO, 0.0, 1.0, 0.6)
			window_glow(c + Vector3(e * (FOOT * 0.5 + 0.06), y, 4.0), Vector3(0.1, 1.2, 2.4), Color(0.9, 1.0, 0.75), Vector3.ZERO, 0.0, 1.0, 0.6)
	# outside ramp up the +x face (low end at +z), landing at the top joins the roof
	if h <= 7.0:
		ramp(c + Vector3(FOOT * 0.5 + 1.5, 0, FOOT * 0.5), Vector3(0, 0, -1), 13.0, h, 3.0, m_rust)
		platform(c + Vector3(FOOT * 0.5 + 1.5, h, -FOOT * 0.5 + 1.5), Vector2(3.0, 3.0), 0.5, m_rust)
		_roofs[i] = c + Vector3(0, h, 0)
	# rooftop clutter: water tank + vents (cover)
	if h >= 5.0:
		box(c + Vector3(-4.0, h + 0.75, -4.0), Vector3(2.0, 1.5, 2.0), m_rust)
		pillar(c + Vector3(3.5, h, 3.5), 1.2, 2.2, m_rust)

func _build_ruin(i: int) -> void:
	var c := block_center(i)
	# broken walls + rubble yard (cover, low climbs)
	box(c + Vector3(-6.0, 1.5, 0), Vector3(1.0, 3.0, 12.0), m_brick)
	box(c + Vector3(2.0, 1.0, -6.5), Vector3(9.0, 2.0, 1.0), m_brick)
	box(c + Vector3(4.0, 0.6, 3.0), Vector3(3.0, 1.2, 3.0), m_concrete)
	crate(c + Vector3(-2.0, 0, 4.0), Vector3(2, 2, 2), m_rust)
	var slab := box(c + Vector3(0.5, 1.2, 0.5), Vector3(5.0, 0.4, 7.0), m_concrete)
	slab.rotation.x = 0.33
	_solids[-1] = slab.transform * AABB(Vector3(-2.5, -0.2, -3.5), Vector3(5.0, 0.4, 7.0))
	trim(c + Vector3(0, 0.03, 0), Vector3(FOOT, 0.04, 0.3), Color(0.4, 1.0, 0.35), 1.2)

func _build_plaza() -> void:
	platform(Vector3(0, PLAZA_Y, 0), Vector2(20, 20), PLAZA_Y + 0.5, m_concrete)
	for d: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		ramp(-d * 14.0, d, 4.0, PLAZA_Y, 5.0, m_concrete)
	# fountain: basin + statue column
	box(Vector3(0, PLAZA_Y + 0.4, 0), Vector3(6.0, 0.8, 6.0), m_moss)
	pillar(Vector3(0, PLAZA_Y + 0.8, 0), 0.9, 5.0, m_concrete)
	trim(Vector3(0, PLAZA_Y + 0.82, 0), Vector3(5.6, 0.04, 5.6), Color(0.4, 1.0, 0.35), 1.6)
	for p: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8), Vector3(8, 0, 8)]:
		pillar(p + Vector3.UP * PLAZA_Y, 0.6, 4.5, m_concrete)
	jump_pad(Vector3(-6.0, PLAZA_Y, 6.0), 26.0, Vector3(-1, 0, 1).normalized() * 6.0, Color(0.4, 1.0, 0.35))
	jump_pad(Vector3(6.0, PLAZA_Y, -6.0), 26.0, Vector3(1, 0, -1).normalized() * 6.0, Color(0.4, 1.0, 0.35))

## Roof-to-roof bridges across the north-south streets (flat if equal height, else a ramp).
func _build_bridges() -> void:
	for i in 25:
		if i % 5 == 4 or i == 12 or (i + 1) == 12 or i in RUINS or (i + 1) in RUINS:
			continue
		var a: float = HEIGHTS[i]
		var b: float = HEIGHTS[i + 1]
		if absf(a - b) > 3.0:
			continue
		var c := block_center(i)
		var z := c.z + 5.0
		var x0 := c.x + FOOT * 0.5
		var span := BLOCK - FOOT
		if is_equal_approx(a, b):
			platform(Vector3(x0 + span * 0.5, a, z), Vector2(span + 0.6, 2.6), 0.4, m_rust)
		elif a < b:
			ramp(Vector3(x0 - 0.3, a, z), Vector3.RIGHT, span + 0.6, b - a, 2.6, m_rust)
		else:
			ramp(Vector3(x0 + span + 0.3, b, z), Vector3.LEFT, span + 0.6, a - b, 2.6, m_rust)

func _build_lights() -> void:
	for x in [-52.0, 0.0, 52.0]:
		for z in [-52.0, 0.0, 52.0]:
			var l := omni(Vector3(x + 13.0, 7.0, z + 13.0), Color(0.75, 1.0, 0.7), 1.6, 30.0)
			l.shadow_enabled = false
	for s: float in [-1.0, 1.0]:
		for x in [-40.0, 0.0, 40.0]:
			var l := omni(Vector3(x, -1.0, s * CANAL_Z), Color(0.7, 0.9, 0.75), 1.4, 16.0)
			l.shadow_enabled = false
	var c := omni(Vector3(0, 8, 0), Color(0.8, 1.0, 0.8), 2.0, 26.0)
	c.shadow_enabled = false

# ------------------------------------------------------------------ reshaping
func _build_movers() -> void:
	layout_names = ["STREETS", "BARRICADES", "TOWERS", "RUBBLE"]
	# north-south streets (x = +-13, +-39), at block-centre z (not on the canals)
	for x: float in [-39.0, -13.0, 13.0, 39.0]:
		for z: float in [-52.0, -26.0, 0.0, 26.0, 52.0]:
			if absf(x) < 14.0 and absf(z) < 1.0:
				continue   # plaza ramps
			_add_col(Vector2(x, z), true)
	# east-west streets (z = +-13) at block-centre x
	for z: float in [-13.0, 13.0]:
		for x: float in [-52.0, -26.0, 26.0, 52.0]:
			_add_col(Vector2(x, z), false)

func _add_col(p: Vector2, xs: bool) -> void:
	var idx := mover_box(Vector3(p.x, -COL_H * 0.5 - 0.05, p.y), Vector3(3.0, COL_H, 3.0), m_concrete, Color(0.4, 1.0, 0.35))
	_cols.append({"idx": idx, "pos": p, "xs": xs})

func _col(c: Dictionary, top: float) -> Vector3:
	return Vector3(c["pos"].x, top - COL_H * 0.5, c["pos"].y)

func layout_targets(i: int) -> Dictionary:
	var out := {}
	match i:
		1:   # BARRICADES: chest-high cover in every street
			for c in _cols:
				out[c["idx"]] = _col(c, 1.4 if c["xs"] else 2.2)
		2:   # TOWERS: tall columns next to the buildings (wall-jump up to the roofs)
			for k in _cols.size():
				var c: Dictionary = _cols[k]
				out[c["idx"]] = _col(c, 9.0 if k % 2 == 0 else 4.5)
		3:   # RUBBLE: random blocks
			for c in _cols:
				if layout_rng.randf() < 0.6:
					out[c["idx"]] = _col(c, layout_rng.randf_range(1.0, 6.0))
	return out

# ------------------------------------------------------------------ contract
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3(0, PLAZA_Y + 0.1, 6.5))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x: float in [-65.0, -39.0, -13.0, 13.0, 39.0, 65.0]:
		for z: float in [-65.0, -13.0, 13.0, 65.0]:
			out.append(Vector3(x, 0.5, z))
	for i in _roofs:
		if HEIGHTS[i] >= 5.0:
			out.append(_roofs[i] + Vector3(-3.0, 0.5, 2.0))
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x: float in [-39.0, 0.0, 39.0]:
		for z: float in [-26.0, 26.0]:
			out.append(Vector3(x + 13.0, 14.0, z + 13.0))
	out.append(Vector3(0, 14, -20))
	out.append(Vector3(0, 14, 20))
	return out

func get_portal_position() -> Vector3:
	return Vector3(0, PLAZA_Y + 1.6, -6.0)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, CANAL_FLOOR, -EDGE), Vector3(EDGE * 2, 44.0 - CANAL_FLOOR, EDGE * 2))
