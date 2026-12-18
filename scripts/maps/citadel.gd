extends MapBase
## Map 3 "SAND CITADEL" (1.0, replaces Hell Pit) - a desert fortress, 160 x 160 m, all solid ground.
## A central keep (climbable roof + watchtower) stands in a courtyard ringed by a thick curtain wall
## (walkable wall-walk, four wide gates, ramps up on both sides). Outside the wall: a bazaar of stalls
## with canopies you can stand on, obelisks, ruined houses and four corner bastions with ramps.
## Layouts: BAZAAR (default), BARRICADES (sandstone blocks rise in the gates and lanes), DUNES (random
## sand mounds everywhere), OBELISKS (tall columns to wall-jump onto the wall-walk).

const EDGE := 80.0
const CW := 40.0          # curtain wall centre line (half size)
const CW_T := 4.0         # wall thickness (walkable top)
const CW_H := 6.0
const GATE := 12.0
const KEEP := 14.0        # keep half size
const KEEP_H := 8.0
const COL_H := 12.0

var m_sand: StandardMaterial3D
var m_stone: StandardMaterial3D
var m_brick: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_cloth_a: StandardMaterial3D
var m_cloth_b: StandardMaterial3D
var _cols: Array[Dictionary] = []   # {idx, pos: Vector2, zone}

func _init() -> void:
	map_name = "SAND CITADEL"
	music_track = "combat_3"
	sun_color = Color(1.0, 0.86, 0.66)
	sun_energy = 1.25
	sun_rotation = Vector3(-52, 120, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.25, 0.42, 0.7), Color(0.95, 0.75, 0.5), Color(0.85, 0.68, 0.48), 0.0035, 0.75, 0.5)

func _make_materials() -> void:
	super._make_materials()
	m_sand = tex_mat("stone", Color(0.78, 0.64, 0.42), Color(0.68, 0.54, 0.34), 0.15, 0.0, 0.98)
	m_stone = tex_mat("brick", Color(0.74, 0.6, 0.42), Color(0.6, 0.47, 0.32), 0.3)
	m_brick = tex_mat("stone", Color(0.62, 0.48, 0.33), Color(0.5, 0.38, 0.26), 0.35)
	m_wood = tex_mat("plate", Color(0.42, 0.28, 0.16), Color(0.32, 0.2, 0.11), 0.5)
	m_cloth_a = Mk.mat(Color(0.7, 0.15, 0.12))
	m_cloth_b = Mk.mat(Color(0.15, 0.35, 0.65))
	mat_floor = m_sand
	mat_wall = m_stone
	mat_prop = m_brick
	mat_accent = Mk.mat(Color(1.0, 0.75, 0.3), 1.0)

func build() -> void:
	platform(Vector3.ZERO, Vector2(EDGE * 2 + 4, EDGE * 2 + 4), 1.0, m_sand)
	for s: float in [-1.0, 1.0]:
		wall_z(s * (EDGE + 1.0), -EDGE - 2, EDGE + 2, 12.0, 2.0, [], m_stone)
		wall_x(s * (EDGE + 1.0), -EDGE, EDGE, 12.0, 2.0, [], m_stone)
		invisible_box(Vector3(s * (EDGE + 1.5), 30, 0), Vector3(1, 60, EDGE * 2 + 6))
		invisible_box(Vector3(0, 30, s * (EDGE + 1.5)), Vector3(EDGE * 2 + 6, 60, 1))
	invisible_box(Vector3(0, 55.5, 0), Vector3(EDGE * 2 + 6, 1, EDGE * 2 + 6))
	_build_curtain()
	_build_keep()
	_build_bastions()
	_build_bazaar()
	_build_lights()
	_build_movers()

## Thick square curtain wall with a gate in the middle of each side and ramps to the wall-walk.
func _build_curtain() -> void:
	for s: float in [-1.0, 1.0]:
		for half: float in [-1.0, 1.0]:
			# two wall segments per side (gate gap in the middle)
			var a := GATE * 0.5
			var b := CW + CW_T * 0.5
			var mid := half * (a + b) * 0.5
			var len := b - a
			box(Vector3(mid, CW_H * 0.5, s * CW), Vector3(len, CW_H, CW_T), m_stone)
			box(Vector3(s * CW, CW_H * 0.5, mid), Vector3(CW_T, CW_H, len), m_stone)
			# crenellations (deco) on the outer edge
			for k in range(int(a) + 2, int(b), 4):
				deco_box(Vector3(half * k, CW_H + 0.5, s * (CW + CW_T * 0.5 - 0.3)), Vector3(1.4, 1.0, 0.6), m_brick)
				deco_box(Vector3(s * (CW + CW_T * 0.5 - 0.3), CW_H + 0.5, half * k), Vector3(0.6, 1.0, 1.4), m_brick)
		# gate arch over the gap (walkable bridge on top keeps the wall-walk continuous)
		platform(Vector3(0, CW_H, s * CW), Vector2(GATE + 0.2, CW_T), 0.8, m_brick)
		platform(Vector3(s * CW, CW_H, 0), Vector2(CW_T, GATE + 0.2), 0.8, m_brick)
		trim(Vector3(0, CW_H - 0.9, s * (CW - CW_T * 0.5 - 0.05)), Vector3(GATE, 0.2, 0.1), Color(1.0, 0.7, 0.3), 1.2)
		trim(Vector3(s * (CW - CW_T * 0.5 - 0.05), CW_H - 0.9, 0), Vector3(0.1, 0.2, GATE), Color(1.0, 0.7, 0.3), 1.2)
		# ramps up to the wall-walk: inside (courtyard) and outside (bazaar), along the wall
		ramp(Vector3(s * 24.0, 0, s * (CW - CW_T * 0.5 - 1.6)), Vector3(s, 0, 0), 11.0, CW_H, 3.2, m_brick)
		ramp(Vector3(s * (CW + CW_T * 0.5 + 1.6), 0, -s * 24.0), Vector3(0, 0, -s), 11.0, CW_H, 3.2, m_brick)
		ramp(Vector3(-s * 20.0, 0, s * (CW + CW_T * 0.5 + 1.6)), Vector3(-s, 0, 0), 11.0, CW_H, 3.2, m_brick)
		ramp(Vector3(s * (CW - CW_T * 0.5 - 1.6), 0, s * 20.0), Vector3(0, 0, s), 11.0, CW_H, 3.2, m_brick)
	# corner towers on the wall (jump pads in the courtyard launch you up)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		box(Vector3(c.x * CW, (CW_H + 4.0) * 0.5, c.y * CW), Vector3(7, CW_H + 4.0, 7), m_brick)
		deco_box(Vector3(c.x * CW, CW_H + 4.2, c.y * CW), Vector3(7.6, 0.4, 7.6), m_stone)
		jump_pad(Vector3(c.x * (CW - 8.0), 0, c.y * (CW - 8.0)), 27.0, Vector3(c.x, 0, c.y).normalized() * 4.5, Color(1.0, 0.75, 0.3))

func _build_keep() -> void:
	box(Vector3(0, KEEP_H * 0.5, 0), Vector3(KEEP * 2, KEEP_H, KEEP * 2), m_stone)
	deco_box(Vector3(0, KEEP_H + 0.15, 0), Vector3(KEEP * 2 + 0.6, 0.3, KEEP * 2 + 0.6), m_brick)
	# two long ramps up the east and west faces to the roof
	ramp(Vector3(KEEP + 1.8, 0, KEEP), Vector3(0, 0, -1), 16.0, KEEP_H, 3.6, m_brick)
	platform(Vector3(KEEP + 1.8, KEEP_H, KEEP - 18.0), Vector2(3.6, 4.0), 0.5, m_brick)
	ramp(Vector3(-KEEP - 1.8, 0, -KEEP), Vector3(0, 0, 1), 16.0, KEEP_H, 3.6, m_brick)
	platform(Vector3(-KEEP - 1.8, KEEP_H, -KEEP + 18.0), Vector2(3.6, 4.0), 0.5, m_brick)
	# roof: watchtower in the middle + low parapets for cover
	box(Vector3(0, KEEP_H + 4.0, 0), Vector3(5, 8, 5), m_brick)
	box(Vector3(0, KEEP_H + 8.4, 0), Vector3(7, 0.8, 7), m_stone)   # tower cap (jump onto it from the parapets)
	for p: Vector3 in [Vector3(-8, 0, -9), Vector3(8, 0, 9), Vector3(9, 0, -6), Vector3(-9, 0, 6)]:
		box(p + Vector3(0, KEEP_H + 0.6, 0), Vector3(4, 1.2, 0.8) if absf(p.z) > 7 else Vector3(0.8, 1.2, 4), m_brick)
	jump_pad(Vector3(5.0, KEEP_H, 5.0), 28.0, Vector3(-1, 0, -1).normalized() * 2.0, Color(1.0, 0.75, 0.3))
	# keep doors (deco) + banners
	for d: Vector3 in [Vector3(0, 0, KEEP + 0.06), Vector3(0, 0, -KEEP - 0.06)]:
		deco_box(d + Vector3(0, 2.5, 0), Vector3(4, 5, 0.12), m_wood)
	for x: float in [-9.0, 9.0]:
		deco_box(Vector3(x, 5.0, KEEP + 0.1), Vector3(2.4, 5.0, 0.08), m_cloth_a)
		deco_box(Vector3(x, 5.0, -KEEP - 0.1), Vector3(2.4, 5.0, 0.08), m_cloth_b)
	# courtyard: wells + palms
	for p: Vector3 in [Vector3(-26, 0, -26), Vector3(26, 0, 26)]:
		box(p + Vector3(0, 0.6, 0), Vector3(4, 1.2, 4), m_stone)
		pillar(p + Vector3(2.5, 0, -2.5), 0.25, 3.0, m_wood, false)
	for p: Vector3 in [Vector3(-24, 0, 20), Vector3(24, 0, -20), Vector3(-18, 0, -30), Vector3(18, 0, 30)]:
		_palm(p)

func _palm(p: Vector3) -> void:
	pillar(p, 0.45, 7.0, m_wood, false)
	for k in 5:
		var a := k * TAU / 5.0
		var leaf := deco_box(p + Vector3(cos(a) * 1.6, 7.0, sin(a) * 1.6), Vector3(3.2, 0.12, 0.8), Mk.mat(Color(0.25, 0.45, 0.15)))
		leaf.rotation = Vector3(0, -a, 0.35)

## Bazaar outside the wall: stalls with canopies (walkable), ruined houses, obelisks.
func _build_bazaar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var stalls := 0
	for s: float in [-1.0, 1.0]:
		for t in range(-56, 57, 16):
			for ring: float in [52.0, 66.0]:
				# along the four sides of the outer ring
				for side in 2:
					var p := Vector3(t, 0, s * ring) if side == 0 else Vector3(s * ring, 0, t)
					if absf(t) < 10.0 or rng.randf() < 0.3:
						continue
					if area_free(Vector2(p.x, p.z), Vector2(3.2, 3.2), 0.05, 4.0, 1.0):
						_stall(p, side == 0, stalls)
						stalls += 1
	# ruined houses (cover + climbs)
	for p: Vector3 in [Vector3(-60, 0, -8), Vector3(60, 0, 8), Vector3(-8, 0, 60), Vector3(8, 0, -60)]:
		if not area_free(Vector2(p.x, p.z), Vector2(5, 5), 0.05, 4.0, 0.5):
			continue
		box(p + Vector3(-4.5, 2.0, 0), Vector3(1.0, 4.0, 10.0), m_brick)
		box(p + Vector3(0, 1.5, -4.5), Vector3(9.0, 3.0, 1.0), m_brick)
		box(p + Vector3(2.0, 0.6, 2.0), Vector3(3.0, 1.2, 3.0), m_stone)
	# obelisks
	for p: Vector3 in [Vector3(-48, 0, -48), Vector3(48, 0, 48), Vector3(-48, 0, 48), Vector3(48, 0, -48)]:
		box(p + Vector3(0, 0.5, 0), Vector3(3.6, 1.0, 3.6), m_stone)
		box(p + Vector3(0, 6.0, 0), Vector3(1.8, 10.0, 1.8), m_brick)
		trim(p + Vector3(0, 9.0, 0.91), Vector3(0.6, 2.0, 0.05), Color(1.0, 0.7, 0.3), 2.0)

func _stall(p: Vector3, along_x: bool, i: int) -> void:
	var cloth: StandardMaterial3D = m_cloth_a if i % 2 == 0 else m_cloth_b
	# counter (cover) + four posts + canopy you can land on
	box(p + Vector3(0, 0.55, 0), Vector3(4.0, 1.1, 1.4) if along_x else Vector3(1.4, 1.1, 4.0), m_wood)
	for c: Vector2 in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(-1.8, 1.8), Vector2(1.8, 1.8)]:
		deco_box(p + Vector3(c.x, 1.6, c.y), Vector3(0.2, 3.2, 0.2), m_wood)
	platform(p + Vector3(0, 3.3, 0), Vector2(4.4, 4.4), 0.2, cloth)

## Corner bastions of the outer wall: raised platforms with a ramp (sniper nests).
func _build_bastions() -> void:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ctr := Vector3(c.x * 72.0, 0, c.y * 72.0)
		platform(ctr + Vector3(0, 4.0, 0), Vector2(14, 14), 4.0, m_stone)
		ramp(ctr + Vector3(-c.x * 4.0, 0, -c.y * 18.0), Vector3(0, 0, c.y), 11.0, 4.0, 3.4, m_brick)
		box(ctr + Vector3(-c.x * 6.6, 4.6, c.y * 1.5), Vector3(0.6, 1.2, 9.0), m_brick)   # parapet (inner side)

func _build_lights() -> void:
	for p: Vector3 in [Vector3(0, 14, 0), Vector3(-30, 9, 0), Vector3(30, 9, 0), Vector3(0, 9, -30), Vector3(0, 9, 30),
			Vector3(-60, 8, -60), Vector3(60, 8, 60), Vector3(-60, 8, 60), Vector3(60, 8, -60)]:
		var l := omni(p, Color(1.0, 0.78, 0.5), 1.4, 34.0)
		l.shadow_enabled = false

# ------------------------------------------------------------------ reshaping
func _build_movers() -> void:
	layout_names = ["BAZAAR", "BARRICADES", "DUNES", "OBELISKS"]
	# gates (a block on each side of the gate path, inside + outside)
	for s: float in [-1.0, 1.0]:
		for off: float in [-3.5, 3.5]:
			_add_col(Vector2(off, s * 33.0), "gate")
			_add_col(Vector2(s * 33.0, off), "gate")
			_add_col(Vector2(off, s * 47.0), "gate")
			_add_col(Vector2(s * 47.0, off), "gate")
	# courtyard + outer lanes
	for p: Vector2 in [Vector2(-22, -8), Vector2(22, 8), Vector2(-8, 22), Vector2(8, -22), Vector2(-20, 30), Vector2(20, -30),
			Vector2(-58, 24), Vector2(58, -24), Vector2(24, 58), Vector2(-24, -58), Vector2(-58, -40), Vector2(58, 40),
			Vector2(40, -58), Vector2(-40, 58)]:
		if area_free(p, Vector2(1.6, 1.6), 0.05, 6.0, 0.8):
			_add_col(p, "lane")
	# obelisk columns next to the curtain wall (outside)
	for s: float in [-1.0, 1.0]:
		for t: float in [-24.0, 24.0]:
			for q: Vector2 in [Vector2(t, s * (CW + CW_T * 0.5 + 2.5)), Vector2(s * (CW + CW_T * 0.5 + 2.5), t)]:
				if area_free(q, Vector2(1.6, 1.6), 0.05, 6.0, 0.6):
					_add_col(q, "wall")

func _add_col(p: Vector2, zone: String) -> void:
	var idx := mover_box(Vector3(p.x, -COL_H * 0.5 - 0.05, p.y), Vector3(3.0, COL_H, 3.0), m_stone, Color(1.0, 0.7, 0.3))
	_cols.append({"idx": idx, "pos": p, "zone": zone})

func _col(c: Dictionary, top: float) -> Vector3:
	return Vector3(c["pos"].x, top - COL_H * 0.5, c["pos"].y)

func layout_targets(i: int) -> Dictionary:
	var out := {}
	match i:
		1:   # BARRICADES: chest-high blocks at the gates and in the lanes
			for c in _cols:
				if c["zone"] != "wall":
					out[c["idx"]] = _col(c, 1.4 if c["zone"] == "gate" else 2.2)
		2:   # DUNES: random mounds
			for c in _cols:
				if layout_rng.randf() < 0.65:
					out[c["idx"]] = _col(c, layout_rng.randf_range(0.8, 3.5))
		3:   # OBELISKS: tall columns by the wall (wall-jump up), lanes get cover
			for c in _cols:
				if c["zone"] == "wall":
					out[c["idx"]] = _col(c, 10.0)
				elif c["zone"] == "lane":
					out[c["idx"]] = _col(c, 3.0)
	return out

# ------------------------------------------------------------------ contract
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 60))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	# courtyard
	for p: Vector3 in [Vector3(-24, 0.5, -10), Vector3(24, 0.5, 10), Vector3(-10, 0.5, 24), Vector3(10, 0.5, -24),
			Vector3(-30, 0.5, 30), Vector3(30, 0.5, -30)]:
		out.append(p)
	# bazaar ring
	for p: Vector3 in [Vector3(-60, 0.5, -24), Vector3(60, 0.5, 24), Vector3(-24, 0.5, 72), Vector3(24, 0.5, -72),
			Vector3(-72, 0.5, 30), Vector3(72, 0.5, -30), Vector3(36, 0.5, 60), Vector3(-36, 0.5, -60),
			Vector3(-50, 0.5, 0), Vector3(50, 0.5, 0), Vector3(0, 0.5, -52), Vector3(0, 0.5, 74)]:
		out.append(p)
	# wall-walk + keep roof + bastions
	for p: Vector3 in [Vector3(-20, CW_H + 0.5, -CW), Vector3(20, CW_H + 0.5, CW), Vector3(CW, CW_H + 0.5, -20), Vector3(-CW, CW_H + 0.5, 20),
			Vector3(-8, KEEP_H + 0.5, 0), Vector3(8, KEEP_H + 0.5, -2), Vector3(72, 4.5, 72), Vector3(-72, 4.5, -72)]:
		out.append(p)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([
		Vector3(-26, 15, 0), Vector3(26, 15, 0), Vector3(0, 15, -26), Vector3(0, 15, 26),
		Vector3(-58, 14, -58), Vector3(58, 14, 58), Vector3(-58, 14, 58), Vector3(58, 14, -58),
	])

func get_portal_position() -> Vector3:
	return Vector3(-10, 1.5, 58)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE * 2, 40, EDGE * 2))
