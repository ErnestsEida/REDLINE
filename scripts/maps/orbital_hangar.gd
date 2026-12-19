extends MapBase
## Map 10 "ORBITAL HANGAR" (1.3) - a space station hangar, 152 x 136 m, roofed, all solid ground.
## Two docked dropships in their bays (walk along their hulls and wings, ramps up the loading ramps),
## a catwalk ring along the walls, a central control tower with a ramp spiral, cargo container stacks and
## a huge open bay window looking out at the planet. Smooth deck plating = fast slides.
## Layouts: DECK (default), WALLS, SCATTER, TOWERS.

const HX := 76.0
const HZ := 68.0
const ROOF := 28.0
const CAT_Y := 9.0

var m_deck: StandardMaterial3D
var m_wall: StandardMaterial3D
var m_hull: StandardMaterial3D
var m_hull2: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_hazard: StandardMaterial3D
var m_glass: StandardMaterial3D

func _init() -> void:
	map_name = "ORBITAL HANGAR"
	music_track = "combat_1"
	sun_color = Color(0.9, 0.95, 1.0)
	sun_energy = 0.6
	sun_rotation = Vector3(-35, 180, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.05, 0.06, 0.12), Color(0.5, 0.55, 0.65), Color(0.12, 0.14, 0.2), 0.003, 1.5, 0.5)

func _make_materials() -> void:
	super._make_materials()
	m_deck = tex_mat("grid", Color(0.36, 0.38, 0.42), Color(0.26, 0.28, 0.31), 0.35, 0.4, 0.35)
	m_wall = tex_mat("plate", Color(0.42, 0.44, 0.48), Color(0.32, 0.34, 0.38), 0.4, 0.5, 0.45)
	m_hull = tex_mat("plate", Color(0.82, 0.83, 0.85), Color(0.68, 0.7, 0.72), 0.5, 0.3, 0.4)
	m_hull2 = tex_mat("plate", Color(0.25, 0.32, 0.45), Color(0.18, 0.23, 0.33), 0.5, 0.4, 0.4)
	m_dark = tex_mat("plate", Color(0.17, 0.18, 0.2), Color(0.12, 0.13, 0.15), 0.4, 0.5, 0.5)
	m_hazard = tex_mat("hazard", Color(0.95, 0.75, 0.1), Color(0.1, 0.1, 0.1), 0.5)
	m_glass = Mk.mat(Color(0.3, 0.5, 0.9), 0.4)
	mat_floor = m_deck
	mat_wall = m_wall
	mat_prop = m_dark
	mat_accent = Mk.mat(Color(0.3, 0.8, 1.0), 1.5)

func build() -> void:
	shell(HX, HZ, ROOF, m_deck, m_wall, ROOF + 0.5)
	box(Vector3(0, ROOF + 0.5, 0), Vector3(HX * 2 + 4, 1.0, HZ * 2 + 4), m_wall)
	_bay_window()
	_ship(Vector3(-36, 0, -18), m_hull)
	_ship(Vector3(36, 0, 22), m_hull2)
	_catwalks()
	_tower()
	_cargo()
	_build_lights()
	_build_movers()

## The north wall becomes a giant window: a glowing planet behind dark glass.
func _bay_window() -> void:
	var g := Mk.mat(Color(0.05, 0.08, 0.18), 0.3)
	deco_box(Vector3(0, 13, -HZ + 0.05), Vector3(110, 18, 0.1), g, false)
	var planet := Mk.mat(Color(0.25, 0.55, 1.0), 1.6)
	var pl := deco_cyl(Vector3(30, 8, -HZ + 0.12), 14.0, 0.05, planet, Vector3(90, 0, 0))
	pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in range(-50, 51, 20):
		deco_box(Vector3(x, 13, -HZ + 0.2), Vector3(0.8, 18, 0.3), m_dark)
	deco_box(Vector3(0, 13, -HZ + 0.2), Vector3(110, 0.8, 0.3), m_dark)

## A dropship: fuselage you can run along, wings, cockpit, loading ramp at the back.
func _ship(c: Vector3, hull: StandardMaterial3D) -> void:
	var fus_top := 6.0
	box(c + Vector3(0, (fus_top + 0.5) * 0.5, 0), Vector3(8.0, fus_top - 0.5, 24.0), hull)       # fuselage on landing struts
	for x: float in [-3.0, 3.0]:
		for z: float in [-8.0, 8.0]:
			box(c + Vector3(x, 0.5, z), Vector3(1.0, 1.0, 1.0), m_dark)
	box(c + Vector3(0, fus_top + 0.6, -6.0), Vector3(5.0, 1.2, 8.0), hull)                      # dorsal hump (cover)
	box(c + Vector3(0, 4.0, -13.5), Vector3(6.0, 3.0, 3.0), hull)                               # nose
	box(c + Vector3(0, 4.6, -15.2), Vector3(4.6, 1.6, 0.3), m_glass)                            # cockpit glass
	for s: float in [-1.0, 1.0]:
		box(c + Vector3(s * 9.0, 3.6, 3.0), Vector3(10.0, 0.6, 9.0), hull)                       # wings (stand on them)
		box(c + Vector3(s * 13.0, 4.6, 6.0), Vector3(2.0, 2.0, 3.0), m_dark)                    # engine pods
		trim(c + Vector3(s * 13.0, 4.6, 7.55), Vector3(1.4, 1.4, 0.1), Color(0.3, 0.8, 1.0), 4.0)
	ramp(c + Vector3(0, 0, 12.0 + 9.0), Vector3.FORWARD, 9.0, fus_top, 5.0, m_hazard)             # loading ramp to the roof
	jump_pad(c + Vector3(s_side(c) * 7.0, 0, -4.0), sqrt(2.0 * Tuning.gravity * 5.5), Vector3(0, 0, 3.0), Color(0.3, 0.8, 1.0))   # up onto the wing

func s_side(c: Vector3) -> float:
	return 1.0 if c.x < 0.0 else -1.0

## Catwalk ring along the walls with stairs in two corners and bridges to the tower.
func _catwalks() -> void:
	for s: float in [-1.0, 1.0]:
		platform(Vector3(0, CAT_Y, s * (HZ - 2.5)), Vector2(HX * 2, 5.0), 0.5, m_dark)
		platform(Vector3(s * (HX - 2.5), CAT_Y, 0), Vector2(5.0, HZ * 2 - 10.0), 0.5, m_dark)
		railing(Vector3(-HX + 5.0, CAT_Y, s * (HZ - 5.0)), Vector3(HX - 5.0, CAT_Y, s * (HZ - 5.0)), 1.0, m_wall)
	ramp(Vector3(-HX + 6.5, 0, 30.0), Vector3.FORWARD, 16.0, CAT_Y, 3.5, m_dark)
	ramp(Vector3(HX - 6.5, 0, -30.0), Vector3.BACK, 16.0, CAT_Y, 3.5, m_dark)
	# bridges from the catwalk to the control tower
	platform(Vector3(0, CAT_Y, -36.0), Vector2(4.0, 54.0), 0.4, m_dark)
	platform(Vector3(0, CAT_Y, 36.0), Vector2(4.0, 54.0), 0.4, m_dark)

## Control tower in the middle: two decks + ramps.
func _tower() -> void:
	box(Vector3(0, CAT_Y * 0.5, 0), Vector3(14.0, CAT_Y, 14.0), m_wall)
	platform(Vector3(0, CAT_Y, 0), Vector2(18.0, 18.0), 0.5, m_dark)
	box(Vector3(0, CAT_Y + 3.0, 0), Vector3(8.0, 6.0, 8.0), m_hull2)
	platform(Vector3(0, CAT_Y + 6.0, 0), Vector2(10.0, 10.0), 0.5, m_dark)
	box(Vector3(0, CAT_Y + 4.5, 4.06), Vector3(6.0, 1.6, 0.1), m_glass)
	ramp(Vector3(-9.0 - 16.0, 0, 7.0), Vector3.RIGHT, 16.0, CAT_Y, 3.6, m_dark)
	ramp(Vector3(9.0 + 16.0, 0, -7.0), Vector3.LEFT, 16.0, CAT_Y, 3.6, m_dark)
	jump_pad(Vector3(6.5, CAT_Y, -6.5), sqrt(2.0 * Tuning.gravity * 8.0), Vector3(-2.0, 0, 2.0), Color(0.3, 0.8, 1.0))

func _cargo() -> void:
	var cols := [m_hull2, m_dark, m_hazard, m_hull]
	var i := 0
	for p: Vector3 in [Vector3(-60, 0, 30), Vector3(-54, 0, 50), Vector3(60, 0, -30), Vector3(54, 0, -50),
			Vector3(-14, 0, 48), Vector3(18, 0, -46), Vector3(-30, 0, 20), Vector3(28, 0, -12),
			Vector3(-62, 0, -40), Vector3(62, 0, 46), Vector3(8, 0, 30), Vector3(-10, 0, -30)]:
		var along_x := i % 2 == 0
		var sz := Vector3(6.0, 2.6, 2.6) if along_x else Vector3(2.6, 2.6, 6.0)
		if area_free(Vector2(p.x, p.z), Vector2(sz.x, sz.z) * 0.5, 0.05, 5.5, 0.8):
			crate(p, sz, cols[i % 4])
			if i % 3 == 0:
				crate(p + Vector3.UP * 2.6, sz * Vector3(0.6, 1.0, 0.6), cols[(i + 1) % 4])
		i += 1

func _build_lights() -> void:
	for x in [-50.0, 0.0, 50.0]:
		for z in [-40.0, 0.0, 40.0]:
			omni(Vector3(x, ROOF - 4.0, z), Color(0.85, 0.9, 1.0), 2.2, 34.0).shadow_enabled = false
	omni(Vector3(30, 8, -HZ + 6), Color(0.3, 0.6, 1.0), 3.0, 30.0).shadow_enabled = false

func _build_movers() -> void:
	layout_names = ["DECK", "WALLS", "SCATTER", "TOWERS"]
	for p: Vector2 in [Vector2(-50, 0), Vector2(50, 0), Vector2(-20, 40), Vector2(20, -40), Vector2(-50, -50),
			Vector2(50, 54), Vector2(-20, -10), Vector2(20, 10), Vector2(0, 24), Vector2(0, -24), Vector2(-60, 12), Vector2(60, -12)]:
		std_col(p, "tall" if absf(p.x) >= 50.0 else "deck", m_dark, Color(0.3, 0.8, 1.0))

func layout_targets(i: int) -> Dictionary:
	return std_col_targets(i)

func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 56))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in [Vector3(-66, 0.5, 60), Vector3(66, 0.5, 60), Vector3(-66, 0.5, -60), Vector3(66, 0.5, -60),
			Vector3(-50, 0.5, 20), Vector3(50, 0.5, -20), Vector3(-20, 0.5, 0), Vector3(20, 0.5, 0),
			Vector3(0, 0.5, -54), Vector3(-36, 0.5, 30), Vector3(36, 0.5, -30), Vector3(-60, 0.5, -10),
			Vector3(60, 0.5, 10), Vector3(-30, 0.5, -50), Vector3(30, 0.5, 50), Vector3(44, 0.5, -52),
			Vector3(-36, 6.5, -14), Vector3(36, 6.5, 26), Vector3(-40, CAT_Y + 0.5, 65.5), Vector3(40, CAT_Y + 0.5, -65.5),
			Vector3(-5, CAT_Y + 0.5, 6), Vector3(73.5, CAT_Y + 0.5, 20)]:
		out.append(p)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([Vector3(-40, 16, -40), Vector3(40, 16, 40), Vector3(-40, 16, 40), Vector3(40, 16, -40),
		Vector3(0, 22, -40), Vector3(0, 22, 40), Vector3(-60, 18, 0), Vector3(60, 18, 0)])

func get_portal_position() -> Vector3:
	return Vector3(-10, 1.5, 56)

func get_bounds() -> AABB:
	return AABB(Vector3(-HX, 0, -HZ), Vector3(HX * 2, ROOF, HZ * 2))
