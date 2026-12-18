extends MapBase
## Map 5 "FROSTBITE STATION" (1.0, replaces Sky Temple) - an arctic research base, 152 x 152 m, all
## solid ground. A stepped radar mound in the middle (three terraces + ramps, radar mast on top), research
## modules on every side with ramps to their roofs, four tall corner labs joined to the modules by
## sky-bridges, fuel tank farms, container stacks and overhead pipelines to slide under.
## Layouts: CLEAR (default), ICE WALLS (ice blocks rise between the buildings), PERMAFROST (random ice
## mounds), ICICLES (tall ice columns around the mound to wall-jump).

const EDGE := 76.0
const T1 := 16.0
const T2 := 10.0
const T3 := 5.0
const Y1 := 2.0
const Y2 := 4.5
const Y3 := 7.0
const MOD_H := 6.0
const LAB_H := 9.0
const COL_H := 12.0

var m_snow: StandardMaterial3D
var m_panel: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_ice: StandardMaterial3D
var m_hazard: StandardMaterial3D
var m_orange: StandardMaterial3D
var _cols: Array[Dictionary] = []

func _init() -> void:
	map_name = "FROSTBITE STATION"
	music_track = "combat_1"
	sun_color = Color(0.85, 0.92, 1.0)
	sun_energy = 1.1
	sun_rotation = Vector3(-30, 200, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.35, 0.5, 0.72), Color(0.8, 0.88, 0.95), Color(0.78, 0.85, 0.92), 0.006, 0.85, 0.55)

func _make_materials() -> void:
	super._make_materials()
	m_snow = tex_mat("stone", Color(0.88, 0.9, 0.94), Color(0.78, 0.82, 0.88), 0.15, 0.0, 0.9)
	m_panel = tex_mat("plate", Color(0.75, 0.77, 0.8), Color(0.6, 0.63, 0.67), 0.3, 0.3, 0.6)
	m_dark = tex_mat("plate", Color(0.25, 0.28, 0.32), Color(0.18, 0.2, 0.23), 0.35, 0.5, 0.5)
	m_ice = Mk.mat(Color(0.6, 0.85, 1.0), 0.3)
	m_hazard = tex_mat("hazard", Color(0.95, 0.45, 0.1), Color(0.1, 0.1, 0.1), 0.5)
	m_orange = tex_mat("plate", Color(0.9, 0.42, 0.12), Color(0.7, 0.3, 0.08), 0.4, 0.2, 0.6)
	mat_floor = m_snow
	mat_wall = m_panel
	mat_prop = m_dark
	mat_accent = Mk.mat(Color(0.4, 0.85, 1.0), 1.0)

func build() -> void:
	platform(Vector3.ZERO, Vector2(EDGE * 2 + 4, EDGE * 2 + 4), 1.0, m_snow)
	for s: float in [-1.0, 1.0]:
		wall_z(s * (EDGE + 1.0), -EDGE - 2, EDGE + 2, 10.0, 2.0, [], m_dark)
		wall_x(s * (EDGE + 1.0), -EDGE, EDGE, 10.0, 2.0, [], m_dark)
		invisible_box(Vector3(s * (EDGE + 1.5), 30, 0), Vector3(1, 60, EDGE * 2 + 6))
		invisible_box(Vector3(0, 30, s * (EDGE + 1.5)), Vector3(EDGE * 2 + 6, 60, 1))
	invisible_box(Vector3(0, 55.5, 0), Vector3(EDGE * 2 + 6, 1, EDGE * 2 + 6))
	_build_mound()
	_build_modules()
	_build_labs()
	_build_props()
	_build_lights()
	_build_movers()

## Stepped radar mound: three terraces with ramps, radar mast on top.
func _build_mound() -> void:
	platform(Vector3(0, Y1, 0), Vector2(T1 * 2, T1 * 2), Y1, m_dark)
	platform(Vector3(0, Y2, 0), Vector2(T2 * 2, T2 * 2), Y2 - Y1, m_panel)
	platform(Vector3(0, Y3, 0), Vector2(T3 * 2, T3 * 2), Y3 - Y2, m_dark)
	for s: float in [-1.0, 1.0]:
		ramp(Vector3(0, 0, s * (T1 + 8.0)), Vector3(0, 0, -s), 8.0, Y1, 6.0, m_hazard)          # ground -> T1 (N/S)
		ramp(Vector3(s * (T1 - 0.3), Y1, 0), Vector3(-s, 0, 0), T1 - T2 - 0.3, Y2 - Y1, 4.0, m_hazard)   # T1 -> T2 (E/W)
	ramp(Vector3(0, Y2, T2 - 0.3), Vector3(0, 0, -1), T2 - T3 - 0.3, Y3 - Y2, 3.5, m_hazard)   # T2 -> T3 (S)
	for e: Vector3 in [Vector3(T1, Y1, 0), Vector3(-T1, Y1, 0), Vector3(0, Y1, T1), Vector3(0, Y1, -T1)]:
		trim(e + Vector3(0, -0.15, 0), Vector3(0.1 if e.x != 0 else T1 * 2, 0.3, T1 * 2 if e.x != 0 else 0.1), Color(0.4, 0.85, 1.0), 1.0)
	# radar mast + dish
	pillar(Vector3(0, Y3, -1.5), 0.6, 6.0, m_dark)
	var dish := deco_cyl(Vector3(0, Y3 + 6.5, -1.5), 3.2, 0.4, m_panel, Vector3(60, 0, 0))
	dish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	trim(Vector3(0, Y3 + 6.5, -1.4), Vector3(0.4, 0.4, 0.4), Color(1.0, 0.3, 0.2), 4.0)
	# cover on the terraces
	for p: Vector3 in [Vector3(-12, Y1, -12), Vector3(12, Y1, 12), Vector3(12, Y1, -12), Vector3(-12, Y1, 12)]:
		box(p + Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 2.4), m_orange)

## Research modules on the four sides (ramp to the roof), the south one leaves room for the start area.
func _build_modules() -> void:
	for m: Dictionary in [{"c": Vector3(0, 0, -50), "x": true}, {"c": Vector3(50, 0, 0), "x": false},
			{"c": Vector3(-50, 0, 0), "x": false}, {"c": Vector3(26, 0, 50), "x": true}]:
		var c: Vector3 = m["c"]
		var size := Vector3(22, MOD_H, 12) if m["x"] else Vector3(12, MOD_H, 22)
		box(c + Vector3(0, MOD_H * 0.5, 0), size, m_panel)
		deco_box(c + Vector3(0, MOD_H + 0.1, 0), size * Vector3(1, 0, 1) + Vector3(0.4, 0.2, 0.4), m_dark)
		# orange stripe + windows
		deco_box(c + Vector3(0, 1.2, 0), size * Vector3(1, 0, 1) + Vector3(0.12, 0.4, 0.12), m_orange)
		for k in [-6.0, 0.0, 6.0]:
			if m["x"]:
				window_glow(c + Vector3(k, 3.5, size.z * 0.5 + 0.05), Vector3(3.0, 1.2, 0.1), Color(0.7, 0.9, 1.0), Vector3.ZERO, 0.0, 1.0, 0.6)
				window_glow(c + Vector3(k, 3.5, -size.z * 0.5 - 0.05), Vector3(3.0, 1.2, 0.1), Color(0.7, 0.9, 1.0), Vector3.ZERO, 0.0, 1.0, 0.6)
			else:
				window_glow(c + Vector3(size.x * 0.5 + 0.05, 3.5, k), Vector3(0.1, 1.2, 3.0), Color(0.7, 0.9, 1.0), Vector3.ZERO, 0.0, 1.0, 0.6)
				window_glow(c + Vector3(-size.x * 0.5 - 0.05, 3.5, k), Vector3(0.1, 1.2, 3.0), Color(0.7, 0.9, 1.0), Vector3.ZERO, 0.0, 1.0, 0.6)
		# ramp up the side facing the mound
		if m["x"]:
			var zf: float = c.z - signf(c.z) * (size.z * 0.5 + 1.8)
			ramp(Vector3(c.x - 11.0, 0, zf), Vector3.RIGHT, 13.0, MOD_H, 3.4, m_hazard)
			platform(Vector3(c.x + 3.5, MOD_H, zf), Vector2(4.0, 3.4), 0.4, m_dark)
		else:
			var xf: float = c.x - signf(c.x) * (size.x * 0.5 + 1.8)
			ramp(Vector3(xf, 0, c.z - 11.0), Vector3.BACK, 13.0, MOD_H, 3.4, m_hazard)
			platform(Vector3(xf, MOD_H, c.z + 3.5), Vector2(3.4, 4.0), 0.4, m_dark)
		# roof clutter (cover)
		box(c + Vector3(-4.0, MOD_H + 0.7, 0), Vector3(2.0, 1.4, 2.0), m_dark)
		pillar(c + Vector3(5.0, MOD_H, 0), 0.8, 1.8, m_orange)

## Four tall corner labs, joined by sky-bridges to the neighbouring module roofs.
func _build_labs() -> void:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := Vector3(c.x * 52.0, 0, c.y * 52.0)
		box(p + Vector3(0, LAB_H * 0.5, 0), Vector3(12, LAB_H, 12), m_dark)
		deco_box(p + Vector3(0, LAB_H + 0.1, 0), Vector3(12.4, 0.2, 12.4), m_panel)
		trim(p + Vector3(0, LAB_H - 1.0, c.y * -6.05), Vector3(10.0, 0.3, 0.1), Color(0.4, 0.85, 1.0), 1.5)
		# ramp from the lab roof down onto the east/west module roof (sky-bridge)
		var mod_x := 50.0 * c.x
		var x_edge := mod_x - c.x * 6.0   # module inner face (x) is 44 / -44... bridge runs along z
		ramp(Vector3(mod_x, MOD_H, c.y * 11.0), Vector3(0, 0, c.y), 35.0, LAB_H - MOD_H, 3.0, m_panel)
		railing(Vector3(mod_x - 1.5, MOD_H, c.y * 11.0), Vector3(mod_x - 1.5, LAB_H, c.y * 46.0), 1.0, m_dark)
		railing(Vector3(mod_x + 1.5, MOD_H, c.y * 11.0), Vector3(mod_x + 1.5, LAB_H, c.y * 46.0), 1.0, m_dark)
		for k in range(16, 46, 10):
			deco_box(Vector3(mod_x, (MOD_H + (k - 11.0) / 35.0 * (LAB_H - MOD_H)) * 0.5, c.y * k), Vector3(0.5, MOD_H + (k - 11.0) / 35.0 * (LAB_H - MOD_H), 0.5), m_dark)
		# jump pad at the lab foot (toward the mound side) up onto the roof
		jump_pad(p + Vector3(-c.x * 9.0, 0, -c.y * 2.0), 30.0, Vector3(c.x, 0, 0) * 4.0, Color(0.4, 0.85, 1.0))
		if x_edge == 0.0:
			pass

func _build_props() -> void:
	# fuel tank farms
	for p: Vector3 in [Vector3(-26, 0, -62), Vector3(26, 0, -62), Vector3(-62, 0, 26), Vector3(62, 0, -26)]:
		pillar(p, 2.6, 6.0, m_panel)
		pillar(p + Vector3(5.6, 0, 0) if absf(p.z) > absf(p.x) else p + Vector3(0, 0, 5.6), 2.0, 4.5, m_orange)
	# overhead pipelines (slide under / jump over), between the mound and the modules
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 31.0, 1.9, -14.0 * s), Vector3(10, 0.6, 0.6), m_orange)
		box(Vector3(14.0 * s, 1.9, s * -31.0), Vector3(0.6, 0.6, 10), m_orange)
	# container stacks (cover)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9113
	var cols := [m_orange, m_dark, m_panel]
	var i := 0
	for p: Vector3 in [Vector3(-30, 0, 30), Vector3(30, 0, -30), Vector3(-34, 0, -24), Vector3(36, 0, 22),
			Vector3(-14, 0, 64), Vector3(-40, 0, 64), Vector3(64, 0, 40), Vector3(-64, 0, -40),
			Vector3(10, 0, -64), Vector3(-66, 0, 8), Vector3(66, 0, -6), Vector3(46, 0, 32)]:
		var along_x: bool = rng.randf() < 0.5
		var size := Vector3(6.0, 2.6, 2.6) if along_x else Vector3(2.6, 2.6, 6.0)
		if area_free(Vector2(p.x, p.z), Vector2(size.x, size.z) * 0.5, 0.05, 5.5, 0.8):
			crate(p, size, cols[i % 3])
			if i % 3 == 0:
				crate(p + Vector3.UP * 2.6, size * Vector3(0.6, 1.0, 0.6), cols[(i + 1) % 3])
		i += 1
	# snow drifts (low, walkable)
	for p: Vector3 in [Vector3(-20, 0, 44), Vector3(20, 0, -44), Vector3(44, 0, 20), Vector3(-44, 0, -20)]:
		if area_free(Vector2(p.x, p.z), Vector2(3, 2), 0.05, 2.0, 0.5):
			box(p + Vector3(0, 0.35, 0), Vector3(6, 0.7, 4), m_snow)

func _build_lights() -> void:
	for p: Vector3 in [Vector3(0, 14, 0), Vector3(-36, 9, -36), Vector3(36, 9, 36), Vector3(-36, 9, 36), Vector3(36, 9, -36),
			Vector3(0, 9, -60), Vector3(0, 9, 62), Vector3(-62, 9, 0), Vector3(62, 9, 0)]:
		var l := omni(p, Color(0.75, 0.88, 1.0), 1.3, 32.0)
		l.shadow_enabled = false
	omni(Vector3(0, Y3 + 7.0, -1.5), Color(1.0, 0.3, 0.2), 2.0, 12.0).shadow_enabled = false

# ------------------------------------------------------------------ reshaping
func _build_movers() -> void:
	layout_names = ["CLEAR", "ICE WALLS", "PERMAFROST", "ICICLES"]
	for p: Vector2 in [Vector2(-28, 0), Vector2(28, 0), Vector2(0, -30), Vector2(-24, -40), Vector2(24, -40),
			Vector2(-40, 24), Vector2(40, -24), Vector2(-40, -24), Vector2(40, 24), Vector2(-24, 40), Vector2(8, 34),
			Vector2(-60, -60), Vector2(60, 60), Vector2(-60, 60), Vector2(60, -60), Vector2(0, 66)]:
		if area_free(p, Vector2(1.6, 1.6), 0.05, 6.0, 0.8):
			_add_col(p, "field")
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var q := Vector2(c.x * (T1 + 3.0), c.y * (T1 + 3.0))
		if area_free(q, Vector2(1.6, 1.6), 0.05, 6.0, 0.6):
			_add_col(q, "mound")

func _add_col(p: Vector2, zone: String) -> void:
	var idx := mover_box(Vector3(p.x, -COL_H * 0.5 - 0.05, p.y), Vector3(3.0, COL_H, 3.0), m_ice, Color(0.4, 0.85, 1.0))
	_cols.append({"idx": idx, "pos": p, "zone": zone})

func _col(c: Dictionary, top: float) -> Vector3:
	return Vector3(c["pos"].x, top - COL_H * 0.5, c["pos"].y)

func layout_targets(i: int) -> Dictionary:
	var out := {}
	match i:
		1:   # ICE WALLS
			for c in _cols:
				out[c["idx"]] = _col(c, 2.2)
		2:   # PERMAFROST
			for c in _cols:
				if layout_rng.randf() < 0.6:
					out[c["idx"]] = _col(c, layout_rng.randf_range(0.8, 4.0))
		3:   # ICICLES
			for c in _cols:
				out[c["idx"]] = _col(c, 9.0 if c["zone"] == "mound" else 4.0)
	return out

# ------------------------------------------------------------------ contract
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(-8, 0.1, 56))

func get_spawn_points() -> Array[Vector3]:
	return filter_spawns([
		Vector3(-22, 0.5, -22), Vector3(22, 0.5, 22), Vector3(22, 0.5, -20), Vector3(-22, 0.5, 20),
		Vector3(-60, 0.5, -14), Vector3(60, 0.5, 14), Vector3(-14, 0.5, -66), Vector3(40, 0.5, -48),
		Vector3(-40, 0.5, 48), Vector3(66, 0.5, 64), Vector3(-66, 0.5, -66), Vector3(66, 0.5, -66),
		Vector3(-66, 0.5, 66), Vector3(44, 0.5, 64), Vector3(-30, 0.5, -36), Vector3(32, 0.5, 36),
		Vector3(-6, Y1 + 0.5, 12), Vector3(6, Y1 + 0.5, -12), Vector3(-4, Y2 + 0.5, -6),
		Vector3(6, MOD_H + 0.5, -46), Vector3(50, MOD_H + 0.5, -6), Vector3(-50, MOD_H + 0.5, 6),
		Vector3(52, LAB_H + 0.5, 52), Vector3(-52, LAB_H + 0.5, -52),
	])

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([
		Vector3(-28, 14, -28), Vector3(28, 14, 28), Vector3(28, 14, -28), Vector3(-28, 14, 28),
		Vector3(0, 18, -40), Vector3(0, 16, 36), Vector3(-60, 16, 0), Vector3(60, 16, 0),
	])

func get_portal_position() -> Vector3:
	return Vector3(-20, 1.5, 58)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE * 2, 40, EDGE * 2))
