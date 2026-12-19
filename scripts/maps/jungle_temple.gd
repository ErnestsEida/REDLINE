extends MapBase
## Map 7 "JUNGLE TEMPLE" (1.3) - an overgrown temple complex, 152 x 152 m, all solid ground.
## A four-tier stepped pyramid with stairs on every side and a shrine on top, a ring of broken colonnades
## and crumbling walls (wall-jump material), four corner altars with ramps, giant trees with canopy
## platforms reached by jump pads, and stone causeways for long speed runs.
## Layouts: COURTYARD (default), WALLS, SCATTER, TOWERS.

const EDGE := 76.0
const TIERS := [[20.0, 3.0], [15.0, 6.0], [10.0, 9.0], [5.5, 12.0]]   # [half size, top]

var m_moss: StandardMaterial3D
var m_stone: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_bark: StandardMaterial3D
var m_leaf: StandardMaterial3D
var m_gold: StandardMaterial3D

func _init() -> void:
	map_name = "JUNGLE TEMPLE"
	music_track = "combat_3"
	sun_color = Color(1.0, 0.92, 0.75)
	sun_energy = 1.15
	sun_rotation = Vector3(-55, 70, 0)

func make_environment() -> Environment:
	return themed_environment(Color(0.22, 0.45, 0.65), Color(0.6, 0.72, 0.6), Color(0.32, 0.42, 0.3), 0.0022, 0.75, 0.45)

func _make_materials() -> void:
	super._make_materials()
	m_moss = tex_mat("stone", Color(0.27, 0.36, 0.2), Color(0.19, 0.27, 0.14), 0.2, 0.0, 0.95)
	m_stone = tex_mat("brick", Color(0.55, 0.53, 0.45), Color(0.42, 0.42, 0.35), 0.35)
	m_dark = tex_mat("stone", Color(0.35, 0.36, 0.3), Color(0.25, 0.27, 0.22), 0.3)
	m_bark = tex_mat("plate", Color(0.32, 0.22, 0.14), Color(0.24, 0.16, 0.1), 0.5)
	m_leaf = Mk.mat(Color(0.2, 0.42, 0.15))
	m_gold = Mk.mat(Color(1.0, 0.75, 0.25), 1.2)
	mat_floor = m_moss
	mat_wall = m_stone
	mat_prop = m_dark
	mat_accent = m_gold

func build() -> void:
	shell(EDGE, EDGE, 14.0, m_moss, m_dark)
	_pyramid()
	_colonnades()
	_altars()
	_trees()
	_ruins()
	_build_lights()
	_build_movers()

func _pyramid() -> void:
	var prev_top := 0.0
	for t in TIERS:
		var hs: float = t[0]
		var top: float = t[1]
		platform(Vector3(0, top, 0), Vector2(hs * 2, hs * 2), top - prev_top, m_stone if top < 12.0 else m_dark)
		trim(Vector3(0, top - 0.15, hs + 0.05), Vector3(hs * 2, 0.25, 0.1), m_gold, 0.8)
		prev_top = top
	# stairs: ground -> tier 1 on all four sides, then alternating sides up
	for d: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		ramp(-d * (20.0 + 6.0), d, 6.0, 3.0, 6.0, m_dark)
	ramp(Vector3(0, 3.0, 20.0), Vector3.FORWARD, 5.0, 3.0, 5.0, m_dark)
	ramp(Vector3(0, 3.0, -20.0), Vector3.BACK, 5.0, 3.0, 5.0, m_dark)
	ramp(Vector3(15.0, 6.0, 0), Vector3.LEFT, 5.0, 3.0, 4.5, m_dark)
	ramp(Vector3(-15.0, 6.0, 0), Vector3.RIGHT, 5.0, 3.0, 4.5, m_dark)
	ramp(Vector3(0, 9.0, 10.0), Vector3.FORWARD, 4.5, 3.0, 4.0, m_dark)
	# shrine on top: four pillars + roof slab (cover), golden idol
	for c: Vector2 in [Vector2(-3.5, -3.5), Vector2(3.5, -3.5), Vector2(-3.5, 3.5), Vector2(3.5, 3.5)]:
		pillar(Vector3(c.x, 12.0, c.y), 0.6, 4.5, m_stone)
	platform(Vector3(0, 17.0, 0), Vector2(9.0, 9.0), 0.5, m_dark)
	pillar(Vector3(0, 12.0, 0), 0.8, 1.2, m_gold)
	omni(Vector3(0, 14.5, 0), Color(1.0, 0.8, 0.4), 2.5, 16.0).shadow_enabled = false

## Ring of broken colonnades (radius ~34): pillars + low lintels to wall-jump between.
func _colonnades() -> void:
	for k in 16:
		var a := k * TAU / 16.0
		if k % 4 == 0:
			continue   # gaps on the axes (causeways)
		var p := Vector3(cos(a), 0, sin(a)) * 34.0
		var h := 7.0 if k % 3 != 0 else 4.0   # some pillars broken
		pillar(p, 1.1, h, m_stone)
		if k % 2 == 1 and h > 5.0:
			var b := Vector3(cos(a + TAU / 16.0), 0, sin(a + TAU / 16.0)) * 34.0
			var mid := (p + b) * 0.5
			var l := box(mid + Vector3(0, h + 0.5, 0), Vector3(p.distance_to(b) + 2.0, 1.0, 1.6), m_dark)
			l.rotation.y = -atan2(b.z - p.z, b.x - p.x)

func _altars() -> void:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := Vector3(c.x * 56.0, 0, c.y * 56.0)
		platform(p + Vector3(0, 4.0, 0), Vector2(12, 12), 4.0, m_stone)
		ramp(p + Vector3(-c.x * 6.0 - c.x * 9.0, 0, 0), Vector3(c.x, 0, 0), 9.0, 4.0, 4.0, m_dark)
		box(p + Vector3(0, 5.0, 0), Vector3(3.0, 2.0, 1.4), m_dark)   # altar stone (cover)
		pillar(p + Vector3(c.x * 4.5, 4.0, c.y * 4.5), 0.5, 3.0, m_gold, false)
		jump_pad(p + Vector3(0, 4.0, -c.y * 4.0), 24.0, Vector3(-c.x, 0, -c.y).normalized() * 6.0, Color(1.0, 0.8, 0.3))

## Giant trees: trunk + canopy platform you can stand on (jump pad at the foot).
func _trees() -> void:
	for p: Vector3 in [Vector3(-56, 0, 0), Vector3(56, 0, 0), Vector3(0, 0, -58), Vector3(-30, 0, 58), Vector3(30, 0, 58)]:
		pillar(p, 1.6, 10.0, m_bark, false)
		platform(p + Vector3(0, 10.0, 0), Vector2(9.0, 9.0), 0.6, m_leaf)
		deco_box(p + Vector3(0, 13.2, 0), Vector3(11.0, 1.4, 11.0), m_leaf)
		var out := Vector3(-p.x, 0, -p.z).normalized()
		jump_pad(p + out * 6.5, sqrt(2.0 * Tuning.gravity * 13.0), -out * 3.5, Color(0.5, 1.0, 0.4))

## Crumbling walls + rubble (cover and wall-jump surfaces) along the causeways.
func _ruins() -> void:
	for w in [[Vector3(-20, 0, 46), Vector3(14, 5, 1.4)], [Vector3(20, 0, -46), Vector3(14, 6, 1.4)],
			[Vector3(46, 0, 20), Vector3(1.4, 5, 14)], [Vector3(-46, 0, -20), Vector3(1.4, 6, 14)],
			[Vector3(-46, 0, 30), Vector3(1.4, 4, 10)], [Vector3(46, 0, -30), Vector3(1.4, 4, 10)],
			[Vector3(-62, 0, -30), Vector3(1.4, 8, 18)], [Vector3(62, 0, 30), Vector3(1.4, 8, 18)]]:
		var pos: Vector3 = w[0]
		var sz: Vector3 = w[1]
		if area_free(Vector2(pos.x, pos.z), Vector2(sz.x, sz.z) * 0.5, 0.05, 3.0, 0.5):
			box(pos + Vector3(0, sz.y * 0.5, 0), sz, m_stone)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7707
	for i in 18:
		var p := Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70))
		if p.length() < 26.0:
			continue
		var sz := Vector3(rng.randf_range(1.5, 3.0), rng.randf_range(0.8, 1.8), rng.randf_range(1.5, 3.0))
		if area_free(p, Vector2(sz.x, sz.z) * 0.5, 0.05, 3.0, 1.0):
			box(Vector3(p.x, sz.y * 0.5, p.y), sz, m_dark)

func _build_lights() -> void:
	for p: Vector3 in [Vector3(-34, 8, 0), Vector3(34, 8, 0), Vector3(0, 8, -34), Vector3(0, 8, 34),
			Vector3(-56, 9, -56), Vector3(56, 9, 56), Vector3(-56, 9, 56), Vector3(56, 9, -56)]:
		omni(p, Color(1.0, 0.85, 0.55), 1.4, 30.0).shadow_enabled = false

func _build_movers() -> void:
	layout_names = ["COURTYARD", "WALLS", "SCATTER", "TOWERS"]
	for k in 8:
		var a := k * TAU / 8.0 + TAU / 16.0
		std_col(Vector2(cos(a), sin(a)) * 26.0, "tall" if k % 2 == 0 else "ring", m_stone, Color(1.0, 0.8, 0.3))
		std_col(Vector2(cos(a), sin(a)) * 46.0, "outer", m_stone, Color(1.0, 0.8, 0.3))

func layout_targets(i: int) -> Dictionary:
	return std_col_targets(i)

func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 50))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 12:
		var a := k * TAU / 12.0 + 0.2
		for r: float in [42.0, 66.0]:
			var q := Vector2(cos(a), sin(a)) * r
			if area_free(q, Vector2(0.7, 0.7), 0.05, 1.8, 0.0):
				out.append(Vector3(q.x, 0.5, q.y))
	for p: Vector3 in [Vector3(-17, 3.5, 17), Vector3(17, 3.5, -17), Vector3(-12, 6.5, -12), Vector3(53, 4.5, 53),
			Vector3(-53, 4.5, -53)]:
		out.append(p)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	return filter_spawns([Vector3(-30, 15, -30), Vector3(30, 15, 30), Vector3(-30, 15, 30), Vector3(30, 15, -30),
		Vector3(0, 22, -40), Vector3(0, 22, 40), Vector3(-50, 18, 0), Vector3(50, 18, 0)])

func get_portal_position() -> Vector3:
	return Vector3(-10, 1.5, 52)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE * 2, 40, EDGE * 2))
