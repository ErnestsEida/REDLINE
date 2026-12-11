extends MapBase
## Map 5 "SKY TEMPLE" (0.5.0) - a ruined temple floating above the clouds (176 x 176 m).
## A huge octagonal terrace with a raised altar is joined by four causeways to four outer
## sanctums (at different heights). Four shrines float on the diagonals: jump pads on the
## terrace launch you up to them. Below is a bottomless cloud sea: fall in and the wind
## throws you back up (and hurts). Enemies that fall are gone.
## Layouts: SANCTUM (default), STAIRWAY (stone steps rise along the diagonals up to the shrines),
## ISLES (floating slabs fill the gaps between the causeways), SPIRES (tall monoliths to wall-jump).

const EDGE := 88.0
const T_HALF := 24.0        # terrace apothem
const S_DIST := 56.0        # outer sanctum distance
const S_HALF := 10.0
const S_HEIGHTS := [0.0, 4.0, 8.0, 4.0]   # N, E, S, W
const SHRINE_Y := 6.0
const SHRINE_DIST := 38.0   # along each axis -> ~54 m on the diagonal
const VOID_Y := -18.0
const STONE_H := 14.0

var m_marble: StandardMaterial3D
var m_gold: StandardMaterial3D
var m_slate: StandardMaterial3D
var m_glow: StandardMaterial3D

var _sanctums: Array[Vector3] = []
var _dirs: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
var _shrines: Array[Vector3] = []
var _stones: Array[Dictionary] = []   # {idx, pos: Vector2, kind: "diag"|"ring", step: int}

func _init() -> void:
	map_name = "SKY TEMPLE"
	music_track = "combat_1"
	sun_color = Color(1.0, 0.93, 0.8)
	sun_energy = 1.05
	sun_rotation = Vector3(-50, 60, 0)
	for i in 4:
		_sanctums.append(_dirs[i] * S_DIST + Vector3.UP * float(S_HEIGHTS[i]))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_shrines.append(Vector3(sx * SHRINE_DIST, SHRINE_Y, sz * SHRINE_DIST))

func make_environment() -> Environment:
	return themed_environment(Color(0.12, 0.25, 0.55), Color(0.85, 0.62, 0.42), Color(0.62, 0.55, 0.52), 0.0022, 0.6, 0.5)

func _make_materials() -> void:
	super._make_materials()
	m_marble = tex_mat("tile", Color(0.66, 0.63, 0.58), Color(0.5, 0.48, 0.45), 0.25, 0.0, 0.6)
	m_gold = Mk.mat(Color(1.0, 0.78, 0.3), 0.6)
	m_slate = tex_mat("stone", Color(0.36, 0.38, 0.45), Color(0.25, 0.27, 0.33), 0.2)
	m_glow = Mk.mat(Color(0.5, 0.85, 1.0), 1.6)
	mat_floor = m_marble
	mat_wall = m_slate
	mat_prop = m_marble
	mat_accent = m_gold

func build() -> void:
	moving_hazard("void", Vector3(0, VOID_Y, 0), Vector2(EDGE * 2 + 60, EDGE * 2 + 60), 20.0, 44.0, Color(0.85, 0.9, 1.0))
	for s: float in [-1.0, 1.0]:
		invisible_box(Vector3(s * (EDGE + 0.5), 20, 0), Vector3(1, 80, EDGE * 2 + 2))
		invisible_box(Vector3(0, 20, s * (EDGE + 0.5)), Vector3(EDGE * 2 + 2, 80, 1))
	invisible_box(Vector3(0, 50.5, 0), Vector3(EDGE * 2 + 2, 1, EDGE * 2 + 2))
	_build_terrace()
	for i in 4:
		_build_sanctum(i)
	for i in 4:
		_build_shrine(i)
	_build_clouds()
	_build_lights()
	_build_movers()

## Regular n-gon slab (union of rotated rectangles), with a tapering rock underneath.
func _ngon(top: Vector3, half: float, sides: int, mat: Material, thick := 2.0) -> void:
	var depth := 2.0 * half * tan(PI / float(sides))
	for k in sides / 2:
		var sb := platform(top, Vector2(half * 2, depth + 0.02), thick, mat)
		sb.rotation.y = TAU * float(k) / float(sides)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = half * 1.04
	cm.bottom_radius = half * 0.2
	cm.height = 10.0
	cm.radial_segments = sides
	cone.mesh = cm
	cone.material_override = m_slate
	cone.position = top + Vector3.DOWN * (thick + 5.0)
	cone.rotation.y = PI / float(sides)
	add_child(cone)
	trim(top + Vector3.DOWN * (thick * 0.5), Vector3(half * 2.0 + 0.1, 0.15, depth * 0.4), m_gold, 1.0)

func _build_terrace() -> void:
	_ngon(Vector3.ZERO, T_HALF, 8, m_marble, 2.5)
	# altar with four stairs
	platform(Vector3(0, 2.0, 0), Vector2(10, 10), 2.0, m_slate)
	for d in _dirs:
		ramp(d * 10.0, -d, 5.0, 2.0, 4.0, m_marble)
	trim(Vector3(0, 2.02, 0), Vector3(4, 0.04, 4), m_glow, 1.5)
	# ring of columns (cover, wall-jumps) and broken arches
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0
		var p := Vector3(cos(a), 0, sin(a)) * 16.0
		if k % 2 == 0:
			pillar(p, 1.0, 9.0, m_marble)
		else:
			pillar(p, 1.0, 4.0, m_marble)   # broken
			box(p + Vector3(1.6, 0.5, 0.4), Vector3(2.2, 1.0, 1.0), m_marble)
	for d in _dirs:
		var t := Vector3(-d.z, 0, d.x)
		arch(d * 21.0, 6.0, 6.0, 1.2, 1.0, m_slate, absf(d.z) > 0.5)
		box(d * 12.0 + t * 7.0 + Vector3.UP * 0.6, Vector3(1.4, 1.2, 1.4) + t.abs() * 2.0, m_slate)
	# jump pads toward the four shrines
	for s in _shrines:
		var n := Vector3(s.x, 0, s.z).normalized()
		jump_pad(n * 19.0, 30.0, n * 26.0, Color(0.5, 0.85, 1.0))

func _build_sanctum(i: int) -> void:
	var top := _sanctums[i]
	var d := _dirs[i]
	var t := Vector3(-d.z, 0, d.x)
	_ngon(top, S_HALF, 8, m_marble, 2.0)
	# causeway from the terrace edge
	var start := d * T_HALF
	var length := S_DIST - S_HALF - T_HALF
	ramp(start, d, length, top.y, 6.0, m_slate)
	railing(start + t * 3.0, start + d * length + t * 3.0 + Vector3.UP * top.y, 1.0, m_gold)
	railing(start - t * 3.0, start + d * length - t * 3.0 + Vector3.UP * top.y, 1.0, m_gold)
	# gazebo: four columns + roof slab (decor roof, real columns)
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			pillar(top + d * (2.0 + 3.5 * a) + t * 3.5 * b, 0.5, 5.0, m_marble)
	deco_box(top + d * 2.0 + Vector3.UP * 5.3, Vector3(9.0, 0.5, 9.0), m_slate)
	box(top + d * 2.0 + Vector3.UP * 0.4, Vector3(2.0, 0.8, 2.0), m_gold)   # offering block
	# cover walls
	box(top - d * 4.0 + t * 5.5 + Vector3.UP * 1.0, Vector3(1.0, 2.0, 1.0) + d.abs() * 3.0, m_slate)
	box(top - d * 4.0 - t * 5.5 + Vector3.UP * 1.0, Vector3(1.0, 2.0, 1.0) + d.abs() * 3.0, m_slate)
	# pad back to the terrace centre + pads toward the neighbouring shrines
	jump_pad(top + d * 6.5, 24.0 + top.y * 0.5, -d * 24.0, Color(1.0, 0.8, 0.35))

func _build_shrine(i: int) -> void:
	var s := _shrines[i]
	_ngon(s, 6.5, 8, m_marble, 1.5)
	pillar(s, 0.8, 3.0, m_gold)
	trim(s + Vector3.UP * 3.05, Vector3(2.0, 0.1, 2.0), m_glow, 2.0)
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		box(s + Vector3(cos(a), 0, sin(a)) * 4.5 + Vector3.UP * 0.6, Vector3(1.0, 1.2, 1.0), m_slate)
	var back := Vector3(-s.x, 0, -s.z).normalized()
	jump_pad(s + back * 3.2, 20.0, back * 24.0, Color(0.5, 0.85, 1.0))

func _build_clouds() -> void:
	var cm := Mk.mat(Color(0.95, 0.96, 1.0), 0.0)
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.albedo_color.a = 0.55
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 26:
		var a := TAU * float(i) / 26.0 + 0.2 * (i % 3)
		var r := 20.0 + float((i * 37) % 60)
		var c := deco_box(Vector3(cos(a) * r, VOID_Y + 3.0 + float(i % 4) * 2.5, sin(a) * r),
			Vector3(14 + i % 5 * 3, 2.5, 10 + i % 4 * 3), cm, false)
		c.rotation.y = a
	# floating debris (decor)
	for i in 12:
		var a := TAU * float(i) / 12.0 + 0.4
		var chunk := deco_box(Vector3(cos(a) * 70.0, 14.0 + float(i % 4) * 5.0, sin(a) * 70.0),
			Vector3(3 + i % 3, 2, 3), m_slate)
		chunk.rotation = Vector3(0.4 * i, 0.9 * i, 0.3 * i)

func _build_lights() -> void:
	for s in _shrines:
		var l := omni(s + Vector3.UP * 4.0, Color(0.6, 0.85, 1.0), 1.8, 18.0)
		l.shadow_enabled = false
	for s in _sanctums:
		var l := omni(s + Vector3.UP * 4.0, Color(1.0, 0.85, 0.55), 1.6, 20.0)
		l.shadow_enabled = false
	var c := omni(Vector3(0, 8, 0), Color(1.0, 0.9, 0.7), 2.0, 30.0)
	c.shadow_enabled = false

# ------------------------------------------------------------------ reshaping
func _build_movers() -> void:
	layout_names = ["SANCTUM", "STAIRWAY", "ISLES", "SPIRES"]
	# diagonal steps from the terrace edge out to each shrine
	for s in _shrines:
		var n := Vector3(s.x, 0, s.z).normalized()
		for k in 5:
			var p := n * (27.0 + 4.0 * k)
			_add_stone(Vector2(p.x, p.z), 4.0, "diag", k)
	# ring slabs in the gaps between causeways and diagonals
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0 + (PI * 0.125 if k % 2 == 0 else -PI * 0.125)
		var p := Vector3(cos(a), 0, sin(a)) * 36.0
		_add_stone(Vector2(p.x, p.z), 6.0, "ring", k)

func _add_stone(p: Vector2, size: float, kind: String, step: int) -> void:
	var idx := mover_box(Vector3(p.x, VOID_Y - 4.0 - STONE_H * 0.5, p.y), Vector3(size, STONE_H, size), m_slate, Color(0.5, 0.85, 1.0))
	_stones.append({"idx": idx, "pos": p, "kind": kind, "step": step})

func _stone(s: Dictionary, top: float) -> Vector3:
	return Vector3(s["pos"].x, top - STONE_H * 0.5, s["pos"].y)

func layout_targets(i: int) -> Dictionary:
	var out := {}
	match i:
		1:   # STAIRWAY: hop up the diagonal steps to the shrines
			for s in _stones:
				if s["kind"] == "diag":
					out[s["idx"]] = _stone(s, 1.2 * float(s["step"] + 1))
		2:   # ISLES: slabs float level with the terrace between the causeways
			for s in _stones:
				if s["kind"] == "ring":
					out[s["idx"]] = _stone(s, 0.0 if s["step"] % 2 == 0 else 2.0)
				elif s["step"] == 0:
					out[s["idx"]] = _stone(s, 0.0)
		3:   # SPIRES: tall monoliths around the terrace (wall-jump to the shrines)
			for s in _stones:
				if s["kind"] == "ring":
					out[s["idx"]] = _stone(s, 10.0)
				elif s["step"] % 2 == 1:
					out[s["idx"]] = _stone(s, layout_rng.randf_range(3.0, 7.0))
	return out

func _hazard_covers(_id: String, _p: Vector3) -> bool:
	return true

# ------------------------------------------------------------------ contract
func get_player_spawn() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.1, 13.0))

func get_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in 8:
		var a := TAU * float(k) / 8.0 + PI * 0.125
		out.append(Vector3(cos(a), 0, sin(a)) * 20.5 + Vector3.UP * 0.5)
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		out.append(Vector3(cos(a), 0, sin(a)) * 9.5 + Vector3.UP * 0.5)
	for i in 4:
		var top := _sanctums[i]
		var t := Vector3(-_dirs[i].z, 0, _dirs[i].x)
		out.append(top + t * 6.0 + Vector3.UP * 0.5)
		out.append(top - t * 6.0 + Vector3.UP * 0.5)
		out.append(top - _dirs[i] * 7.0 + Vector3.UP * 0.5)
	return filter_spawns(out)

func get_air_spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s in _shrines:
		out.append(s + Vector3.UP * 8.0)
	for s in _sanctums:
		out.append(s + Vector3.UP * 10.0)
	return out

func get_portal_position() -> Vector3:
	return Vector3(0, 3.5, 0)

func get_bounds() -> AABB:
	return AABB(Vector3(-EDGE, VOID_Y, -EDGE), Vector3(EDGE * 2, 50.0 - VOID_Y, EDGE * 2))
