extends MapBase
## Map 9 "RED CANYON" (1.3) - a desert canyon mining site, 156 x 156 m, all solid ground.
## Sheer rock mesas rise from the canyon floor (some with ramps onto their plateaus), a rail bridge spans
## two of them high above the floor, narrow slot canyons between rock walls are perfect for chained
## wall-jumps, and mine scaffolds, ore carts and crates give cover. Long open floor for speed runs.
## Layouts: CANYON (default), WALLS, SCATTER, TOWERS.

const EDGE := 78.0
const BRIDGE_Y := 11.0

var m_sand: StandardMaterial3D
var m_rock: StandardMaterial3D
var m_rock2: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_iron: StandardMaterial3D

func _init() -> void:
	map_name = "RED CANYON"
	music_track = "combat_2"
	sun_color = Color(1.0, 0.78, 0.55)
	sun_energy = 1.3
	sun_rotation = Vector3(-40, 140, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.3, 0.45, 0.7), Color(0.9, 0.62, 0.45), Color(0.62, 0.4, 0.3), 0.0018, 0.75, 0.45)

func _make_materials() -> void:
	super._make_materials()
	m_sand = tex_mat("stone", Color(0.72, 0.45, 0.3), Color(0.62, 0.37, 0.24), 0.15, 0.0, 0.98)
	m_rock = tex_mat("stone", Color(0.62, 0.3, 0.2), Color(0.48, 0.22, 0.14), 0.25, 0.0, 0.95)
	m_rock2 = tex_mat("brick", Color(0.55, 0.27, 0.18), Color(0.44, 0.2, 0.13), 0.12, 0.0, 0.95)
	m_wood = tex_mat("plate", Color(0.45, 0.3, 0.17), Color(0.34, 0.22, 0.12), 0.5)
	m_iron = tex_mat("plate", Color(0.3, 0.29, 0.28), Color(0.22, 0.21, 0.2), 0.4, 0.6, 0.5)
	mat_floor = m_sand
	mat_wall = m_rock
	mat_prop = m_wood
	mat_accent = Mk.mat(Color(1.0, 0.6, 0.2), 1.5)

func build() -> void:
	shell(EDGE, EDGE, 22.0, m_sand, m_rock)
	_mesas()
	_slots()
	_bridge()
	_mine()
	_build_lights()
	_build_movers()

## Mesas: [centre, half size xz, height, ramp side or ZERO]
const MESAS := [
	[Vector3(-40, 0, -40), Vector2(10, 8), 11.0, Vector3.RIGHT],
	[Vector3(40, 0, -40), Vector2(8, 10), 11.0, Vector3.LEFT],
	[Vector3(-44, 0, 34), Vector2(9, 9), 16.0, Vector3.ZERO],
	[Vector3(44, 0, 36), Vector2(10, 7), 8.0, Vector3.LEFT],
	[Vector3(0, 0, 6), Vector2(7, 7), 6.0, Vector3.BACK],
	[Vector3(-8, 0, -62), Vector2(6, 5), 14.0, Vector3.ZERO],
	[Vector3(66, 0, 2), Vector2(5, 12), 12.0, Vector3.ZERO],
]

func _mesas() -> void:
	for m in MESAS:
		var c: Vector3 = m[0]
		var hs: Vector2 = m[1]
		var h: float = m[2]
		box(c + Vector3(0, h * 0.5, 0), Vector3(hs.x * 2, h, hs.y * 2), m_rock if int(h) % 2 == 0 else m_rock2)
		deco_box(c + Vector3(0, h + 0.15, 0), Vector3(hs.x * 2 - 1.0, 0.3, hs.y * 2 - 1.0), m_sand)
		# ledges stepping up the sides (wall-jump + climb help)
		box(c + Vector3(hs.x + 0.7, h * 0.4, 0), Vector3(1.4, 0.6, hs.y), m_rock2)
		var d: Vector3 = m[3]
		if d != Vector3.ZERO:
			# ramp along the side, climbing in direction d, ending at the plateau edge
			var side := Vector3(-d.z, 0, d.x)
			var off: float = (hs.y if absf(d.x) > 0.5 else hs.x) + 1.8
			var length: float = minf(h * 1.6, 2.0 * (hs.x if absf(d.x) > 0.5 else hs.y) + 4.0)
			var low := c + side * off - d * (length - (hs.x if absf(d.x) > 0.5 else hs.y))
			ramp(low, d, length, h, 3.4, m_rock2)
		else:
			# tall mesa: jump pad at its foot
			jump_pad(c + Vector3(0, 0, hs.y + 3.5), sqrt(2.0 * Tuning.gravity * (h + 3.0)), Vector3(0, 0, -4.0), Color(1.0, 0.6, 0.2))

## Slot canyons: pairs of tall parallel rock walls 4 m apart (wall-jump chains).
func _slots() -> void:
	for s in [[Vector3(-22, 0, 58), true], [Vector3(24, 0, -60), true], [Vector3(-64, 0, -6), false]]:
		var c: Vector3 = s[0]
		var along_x: bool = s[1]
		for k: float in [-1.0, 1.0]:
			var off := Vector3(0, 0, k * 3.0) if along_x else Vector3(k * 3.0, 0, 0)
			box(c + off + Vector3(0, 7.0, 0), Vector3(22.0, 14.0, 2.0) if along_x else Vector3(2.0, 14.0, 22.0), m_rock)

## Rail bridge between the two front mesas (high route) + support trestles.
func _bridge() -> void:
	var y := BRIDGE_Y
	platform(Vector3(1, y, -40), Vector2(62.0, 4.0), 0.6, m_wood)
	for x in range(-24, 25, 8):
		deco_box(Vector3(x, y * 0.5 - 0.3, -40), Vector3(0.6, y - 0.6, 0.6), m_wood)
	deco_box(Vector3(0, y + 0.08, -40.8), Vector3(64.0, 0.12, 0.2), m_iron)
	deco_box(Vector3(0, y + 0.08, -39.2), Vector3(64.0, 0.12, 0.2), m_iron)
	railing(Vector3(-30, y, -42), Vector3(32, y, -42), 1.0, m_wood)
	railing(Vector3(-30, y, -38), Vector3(32, y, -38), 1.0, m_wood)
	box(Vector3(6, y + 1.0, -40), Vector3(3.0, 1.6, 1.8), m_iron)   # ore cart on the bridge

## Mine scaffolds, carts and crates.
func _mine() -> void:
	for p: Vector3 in [Vector3(-20, 0, -12), Vector3(22, 0, 14)]:
		platform(p + Vector3(0, 5.0, 0), Vector2(8.0, 8.0), 0.4, m_wood)
		for c: Vector2 in [Vector2(-3.6, -3.6), Vector2(3.6, -3.6), Vector2(-3.6, 3.6), Vector2(3.6, 3.6)]:
			box(p + Vector3(c.x, 2.4, c.y), Vector3(0.4, 4.8, 0.4), m_wood)
		ramp(p + Vector3(-4.0 - 8.0, 0, 2.2), Vector3.RIGHT, 8.0, 5.0, 3.0, m_wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9909
	for p: Vector3 in [Vector3(-60, 0, 60), Vector3(60, 0, -62), Vector3(10, 0, 40), Vector3(-12, 0, 30),
			Vector3(30, 0, -14), Vector3(-30, 0, 14), Vector3(56, 0, 60), Vector3(-62, 0, -60), Vector3(14, 0, -24)]:
		var sz := Vector3(2.2, 1.6, 2.2) if rng.randf() < 0.5 else Vector3(3.0, 1.4, 1.6)
		if area_free(Vector2(p.x, p.z), Vector2(sz.x, sz.z) * 0.5, 0.05, 2.0, 0.6):
			box(p + Vector3(0, sz.y * 0.5, 0), sz, m_wood if rng.randf() < 0.6 else m_iron)

func _build_lights() -> void:
	for p: Vector3 in [Vector3(-20, 8, -12), Vector3(22, 8, 14), Vector3(0, 14, -40), Vector3(-40, 14, 40),
			Vector3(40, 12, 40), Vector3(-60, 8, 0), Vector3(60, 8, -20)]:
		omni(p, Color(1.0, 0.75, 0.45), 1.4, 30.0).shadow_enabled = false

func _build_movers() -> void:
	layout_names = ["CANYON", "WALLS", "SCATTER", "TOWERS"]
	for p: Vector2 in [Vector2(-20, -28), Vector2(20, -24), Vector2(-24, 20), Vector2(24, 26), Vector2(-56, 14),
			Vector2(54, 16), Vector2(-26, -50), Vector2(28, 52), Vector2(0, -20), Vector2(0, 30), Vector2(-56, -24), Vector2(56, -16)]:
		std_col(p, "tall" if int(absf(p.x)) % 3 == 0 else "floor", m_rock2, Color(1.0, 0.6, 0.2))

func layout_targets(i: int) -> Dictionary:
	return std_col_targets(i)

func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 62))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in [Vector3(-66, 0.5, 66), Vector3(66, 0.5, 66), Vector3(-66, 0.5, -66), Vector3(66, 0.5, -66),
			Vector3(-30, 0.5, -24), Vector3(30, 0.5, -28), Vector3(-30, 0.5, 26), Vector3(30, 0.5, 26),
			Vector3(0, 0.5, -36), Vector3(-58, 0.5, 46), Vector3(58, 0.5, -48), Vector3(12, 0.5, 20),
			Vector3(-14, 0.5, 46), Vector3(40, 0.5, 60), Vector3(-50, 0.5, -60), Vector3(70, 0.5, 30),
			Vector3(-40, 11.5, -40), Vector3(40, 11.5, -42), Vector3(0, 6.5, 4), Vector3(44, 8.5, 34), Vector3(-10, BRIDGE_Y + 0.5, -40)]:
		out.append(p)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([Vector3(-20, 18, 0), Vector3(20, 18, 0), Vector3(0, 20, -20), Vector3(0, 20, 30),
		Vector3(-50, 22, -10), Vector3(50, 22, 10), Vector3(-30, 24, -60), Vector3(30, 24, 50)])

func get_portal_position() -> Vector3:
	return Vector3(10, 1.5, 62)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE * 2, 40, EDGE * 2))
