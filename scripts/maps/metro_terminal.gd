extends MapBase
## Map 8 "METRO TERMINAL" (1.3) - an underground station hall, 152 x 120 m, roofed, all solid ground.
## Two sunken track beds run the full length (long speed lanes, ramps up at the ends and in the middle)
## with parked trains whose roofs you can run along; three platforms between them, rows of pillars (wall-jump
## between them), a mezzanine balcony along both long walls with stairs, and a ticket hall at each end.
## Layouts: PLATFORMS (default), WALLS, SCATTER, TOWERS.

const HX := 76.0
const HZ := 60.0
const ROOF := 20.0
const TRACK_Y := -1.6
const TRACKS := [-18.0, 18.0]   # track centre lines (z)
const TRACK_W := 10.0
const MEZZ_Y := 7.0

var m_tile: StandardMaterial3D
var m_concrete: StandardMaterial3D
var m_rail: StandardMaterial3D
var m_train: StandardMaterial3D
var m_train2: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_hazard: StandardMaterial3D

func _init() -> void:
	map_name = "METRO TERMINAL"
	music_track = "combat_1"
	sun_energy = 0.0

func make_environment() -> Environment:
	return themed_environment(Color(0.08, 0.08, 0.1), Color(0.45, 0.45, 0.5), Color(0.1, 0.1, 0.12), 0.004, 1.5, 0.55)

func _make_materials() -> void:
	super._make_materials()
	m_tile = tex_mat("tile", Color(0.68, 0.68, 0.66), Color(0.55, 0.55, 0.53), 0.5, 0.0, 0.4)
	m_concrete = tex_mat("stone", Color(0.45, 0.45, 0.47), Color(0.36, 0.36, 0.38), 0.3)
	m_rail = tex_mat("plate", Color(0.4, 0.38, 0.36), Color(0.3, 0.28, 0.26), 0.5, 0.7, 0.4)
	m_train = tex_mat("plate", Color(0.75, 0.76, 0.78), Color(0.6, 0.62, 0.65), 0.4, 0.5, 0.4)
	m_train2 = tex_mat("plate", Color(0.8, 0.3, 0.12), Color(0.65, 0.22, 0.08), 0.4, 0.4, 0.5)
	m_dark = tex_mat("plate", Color(0.2, 0.21, 0.23), Color(0.14, 0.15, 0.17), 0.4, 0.4, 0.5)
	m_hazard = tex_mat("hazard", Color(0.95, 0.75, 0.1), Color(0.1, 0.1, 0.1), 0.5)
	mat_floor = m_tile
	mat_wall = m_concrete
	mat_prop = m_dark
	mat_accent = Mk.mat(Color(1.0, 0.8, 0.3), 1.5)

func build() -> void:
	shell(HX, HZ, ROOF, m_tile, m_concrete, ROOF + 0.5, false)
	box(Vector3(0, ROOF + 0.5, 0), Vector3(HX * 2 + 4, 1.0, HZ * 2 + 4), m_concrete)   # real roof
	_floors()
	_trains()
	_pillars()
	_mezzanine()
	_ticket_halls()
	_build_lights()
	_build_movers()

## Platforms (floor at 0) with the two track beds cut out (floor at TRACK_Y) + ramps out of the beds.
func _floors() -> void:
	var edges := [-HZ - 2.0, TRACKS[0] - TRACK_W * 0.5, TRACKS[0] + TRACK_W * 0.5, TRACKS[1] - TRACK_W * 0.5, TRACKS[1] + TRACK_W * 0.5, HZ + 2.0]
	for k in [0, 2, 4]:
		var z0: float = edges[k]
		var z1: float = edges[k + 1]
		platform(Vector3(0, 0, (z0 + z1) * 0.5), Vector2(HX * 2 + 4, z1 - z0), 2.0, m_tile)
		for zz: float in [z0, z1]:
			if absf(zz) < HZ:
				trim(Vector3(0, 0.02, zz + (0.35 if zz == z0 else -0.35)), Vector3(HX * 2, 0.04, 0.5), Color(1.0, 0.8, 0.1), 1.2)
	for z: float in TRACKS:
		platform(Vector3(0, TRACK_Y, z), Vector2(HX * 2 + 4, TRACK_W), 1.0, m_concrete)
		for r: float in [-1.6, 1.6]:
			deco_box(Vector3(0, TRACK_Y + 0.1, z + r), Vector3(HX * 2, 0.2, 0.25), m_rail)   # no collision: slides keep going
		# ramps across the bed up to the platform on each side (kept clear of the parked trains)
		var xs: Array = [-70.0, 2.0, 46.0] if z < 0.0 else [-70.0, -30.0, 50.0]
		for x: float in xs:
			ramp(Vector3(x, TRACK_Y, z - 1.0), Vector3.BACK, 6.0, -TRACK_Y, 4.0, m_hazard)
			ramp(Vector3(x + 6.0, TRACK_Y, z + 1.0), Vector3.FORWARD, 6.0, -TRACK_Y, 4.0, m_hazard)

## Parked trains (walkable roofs, gaps between the cars to drop through).
func _trains() -> void:
	for t in [[TRACKS[0], -36.0, 3], [TRACKS[1], 28.0, 2]]:
		var z: float = t[0]
		for k in int(t[2]):
			var x: float = t[1] + k * 17.0 - 17.0
			var c := Vector3(x, TRACK_Y + 2.2, z - 1.2)
			box(c, Vector3(15.0, 4.0, 3.4), m_train if k % 2 == 0 else m_train2)
			deco_box(c + Vector3(0, 0.5, 1.72), Vector3(13.0, 1.0, 0.05), m_dark)
			for wx in [-5.0, -1.5, 2.0, 5.5]:
				window_glow(c + Vector3(wx, 0.6, 1.73), Vector3(1.6, 0.9, 0.06), Color(1.0, 0.95, 0.8), Vector3.ZERO, 0.0, 1.0, 0.6)

## Rows of square pillars on the platforms.
func _pillars() -> void:
	for z: float in [-40.0, 0.0, 40.0]:
		for x in range(-60, 61, 15):
			if absf(z) < 1.0 and absf(x) < 8:
				continue
			box(Vector3(x, ROOF * 0.5, z), Vector3(1.6, ROOF, 1.6), m_concrete)
			trim(Vector3(x, 3.0, z + 0.82), Vector3(1.0, 0.3, 0.05), Color(1.0, 0.85, 0.4), 2.0)

## Mezzanine balconies along the long walls with stairs + bridges across at the ends.
func _mezzanine() -> void:
	for s: float in [-1.0, 1.0]:
		var z := s * (HZ - 3.0)
		platform(Vector3(0, MEZZ_Y, z), Vector2(HX * 2 - 24.0, 6.0), 0.6, m_dark)
		railing(Vector3(-HX + 12.0, MEZZ_Y, z - s * 3.0), Vector3(HX - 12.0, MEZZ_Y, z - s * 3.0), 1.0, m_rail)
		# stairs straight up to the balcony edge (toward the wall)
		ramp(Vector3(-40.0, 0, s * (HZ - 6.0 - 14.0)), Vector3(0, 0, s), 14.0, MEZZ_Y, 3.4, m_dark)
		ramp(Vector3(40.0, 0, s * (HZ - 6.0 - 14.0)), Vector3(0, 0, s), 14.0, MEZZ_Y, 3.4, m_dark)
		jump_pad(Vector3(s * 20.0, 0, z - s * 9.0), sqrt(2.0 * Tuning.gravity * (MEZZ_Y + 2.0)), Vector3(0, 0, s * 5.0), Color(1.0, 0.8, 0.3))
	for x: float in [-HX + 9.0, HX - 9.0]:
		platform(Vector3(x, MEZZ_Y, 0), Vector2(6.0, HZ * 2 - 12.0), 0.6, m_dark)

## Ticket halls at both ends: gates (cover) + kiosks.
func _ticket_halls() -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * (HX - 20.0)
		for z in range(-6, 7, 3):
			box(Vector3(x, 0.6, z), Vector3(0.6, 1.2, 1.6), m_dark)
		box(Vector3(x - s * 8.0, 1.5, -10.0), Vector3(4.0, 3.0, 3.0), m_train2)
		box(Vector3(x - s * 8.0, 1.5, 10.0), Vector3(4.0, 3.0, 3.0), m_train2)
		trim(Vector3(x, 5.0, -HZ + 0.6), Vector3(10.0, 1.4, 0.1), Color(0.3, 0.7, 1.0), 2.5)

func _build_lights() -> void:
	for x in range(-60, 61, 30):
		for z: float in [-36.0, 0.0, 36.0]:
			omni(Vector3(x, ROOF - 3.0, z), Color(0.95, 0.95, 1.0), 2.2, 30.0).shadow_enabled = false
	for z: float in TRACKS:
		omni(Vector3(-50, 1.0, z), Color(1.0, 0.4, 0.2), 1.2, 18.0).shadow_enabled = false
		omni(Vector3(50, 1.0, z), Color(1.0, 0.4, 0.2), 1.2, 18.0).shadow_enabled = false

func _build_movers() -> void:
	layout_names = ["PLATFORMS", "WALLS", "SCATTER", "TOWERS"]
	for x in range(-52, 53, 26):
		std_col(Vector2(x, -36), "tall" if x % 52 == 0 else "plat", m_dark, Color(1.0, 0.8, 0.2))
		std_col(Vector2(x, 36), "tall" if x % 52 == 0 else "plat", m_dark, Color(1.0, 0.8, 0.2))
	for x: float in [-30.0, 30.0]:
		std_col(Vector2(x, 6), "plat", m_dark, Color(1.0, 0.8, 0.2))
		std_col(Vector2(-x, -6), "plat", m_dark, Color(1.0, 0.8, 0.2))

func layout_targets(i: int) -> Dictionary:
	return std_col_targets(i)

func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(-6, 0.1, 4))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x in range(-66, 67, 22):
		out.append(Vector3(x + 4, 0.5, -46))
		out.append(Vector3(x + 4, 0.5, 46))
		out.append(Vector3(x - 4, 0.5, -4))
	for p: Vector3 in [Vector3(-10, TRACK_Y + 0.5, 18.0 + 2.5), Vector3(40, TRACK_Y + 0.5, -18.0 + 2.5),
			Vector3(-20, MEZZ_Y + 0.5, -57), Vector3(20, MEZZ_Y + 0.5, 57)]:
		out.append(p)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([Vector3(-40, 13, -30), Vector3(40, 13, 30), Vector3(-40, 13, 30), Vector3(40, 13, -30),
		Vector3(8, 14, -36), Vector3(-8, 14, 36), Vector3(-52, 12, 6), Vector3(52, 12, -6)])

func get_portal_position() -> Vector3:
	return Vector3(6, 1.5, 4)

func get_bounds() -> AABB:
	return AABB(Vector3(-HX, TRACK_Y, -HZ), Vector3(HX * 2, ROOF - TRACK_Y, HZ * 2))
