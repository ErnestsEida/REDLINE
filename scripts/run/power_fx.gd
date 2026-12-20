extends Node3D
class_name PowerFX
## 1.0: looks of a player's active character power, built on every peer from Player.power
## (giant avatar, time dome, flames, ghosting, auras). Child of the Player; driven by Powers._update_fx.

var player: Node
var _cur := ""
var _parts: Array[Node] = []
var _light: OmniLight3D
var _scale := 1.0
var _ghost := 0.0

func update(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var want: String = player.power if not player.dead else ""
	if want != _cur:
		_rebuild(want)
	# giant avatar (remote players: the local player sees through its own raised camera)
	var target_scale := Powers.GIANT_SCALE if _cur == "gigantism" else 1.0
	_scale = lerpf(_scale, target_scale, 1.0 - exp(-5.0 * delta))
	var av: Node3D = player.get("avatar")
	if player.is_remote and av != null and is_instance_valid(av):
		av.scale = Vector3.ONE * _scale
		var tag = av.get("_tag")
		if tag is Node3D:
			tag.scale = Vector3.ONE / _scale   # keep the name tag readable
		var g := 0.8 if _cur == "spectre" else 0.0
		if absf(g - _ghost) > 0.01:
			_ghost = lerpf(_ghost, g, 1.0 - exp(-8.0 * delta))
			_set_transparency(av, _ghost)
	if _light:
		_light.light_energy = 3.0 + sin(Time.get_ticks_msec() * 0.012) * 1.0
	if _cur == "doppelganger":
		var pts: Array = Powers.twin_points(player)
		var k := 0
		var yaw_n: Node3D = player.get("yaw_pivot")
		for n in _parts:
			if n is Node3D and n.has_meta("twin") and k < pts.size():
				n.global_position = pts[k]
				if yaw_n:
					n.global_rotation = Vector3(0, yaw_n.global_rotation.y, 0)
				k += 1

func _rebuild(id: String) -> void:
	for n in _parts:
		if is_instance_valid(n):
			n.queue_free()
	_parts.clear()
	_light = null
	_cur = id
	if id == "":
		return
	var col: Color = Powers.def(id).get("color", Color.WHITE)
	if player.is_remote or id in ["chronosphere", "hellfire"]:
		_light = OmniLight3D.new()
		_light.light_color = col
		_light.omni_range = 9.0 if id != "gigantism" else 22.0
		_light.position = Vector3.UP * (1.2 if id != "gigantism" else 8.0)
		_light.shadow_enabled = false
		_add(_light)
	match id:
		"chronosphere":
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = Powers.CHRONO_RADIUS
			sm.height = Powers.CHRONO_RADIUS * 2.0
			sm.radial_segments = 32
			sm.rings = 16
			dome.mesh = sm
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(col.r, col.g, col.b, 0.12)
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 0.6
			dome.material_override = m
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add(dome)
		"hellfire":
			if player.is_remote:
				_add(_flames(Color(1.0, 0.45, 0.05), 1.2, 50))
				_add(_flames(Color(1.0, 0.85, 0.2), 0.7, 24))
			else:
				# own view: low flames around the feet only (never in front of the camera)
				var f := _flames(Color(1.0, 0.45, 0.05), 2.5, 40)
				f.position = Vector3.UP * 0.1
				f.lifetime = 0.35
				f.initial_velocity_max = 1.5
				f.scale_amount_max = 0.16
				f.gravity = Vector3.ZERO
				_add(f)
			_add(_ring(Color(1.0, 0.35, 0.05), 7.0))
		"berserker", "stormcaller", "rapidshot":
			if player.is_remote:
				_add(_flames(col, 0.7, 24))
		"spectre":
			if player.is_remote:
				_add(_flames(Color(0.6, 0.5, 1.0, 0.5), 0.6, 16))
		"doppelganger":
			for k in 2:
				var tw := _twin(col)
				tw.top_level = true
				_add(tw)

## 1.8.0 DOPPELGANGER: a glowing translucent copy of a fighter (head, body, limbs, a gun).
func _twin(col: Color) -> Node3D:
	var root := Node3D.new()
	root.set_meta("twin", true)
	var m := Mk.mat(col, 2.5, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(col.r, col.g, col.b, 0.45)
	var parts := [[Vector3(0.5, 0.7, 0.3), Vector3(0, 1.25, 0)], [Vector3(0.36, 0.36, 0.36), Vector3(0, 1.8, 0)],
		[Vector3(0.18, 0.75, 0.18), Vector3(-0.13, 0.5, 0)], [Vector3(0.18, 0.75, 0.18), Vector3(0.13, 0.5, 0)],
		[Vector3(0.15, 0.6, 0.15), Vector3(-0.35, 1.25, -0.15)], [Vector3(0.15, 0.15, 0.6), Vector3(0.3, 1.35, -0.35)],
		[Vector3(0.12, 0.16, 0.55), Vector3(0.3, 1.45, -0.75)]]
	for pdef in parts:
		var b := Mk.box(pdef[0], m, pdef[1])
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(b)
	var eye := Mk.box(Vector3(0.24, 0.05, 0.05), Mk.mat(Color.WHITE, 4.0, true), Vector3(0, 1.84, -0.19))
	root.add_child(eye)
	return root

## Flat glowing ring on the ground showing a power's reach.
func _ring(col: Color, radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.12
	tm.outer_radius = radius
	tm.rings = 48
	ring.mesh = tm
	var m := Mk.mat(col, 3.0, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.6
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3.UP * 0.08
	ring.scale = Vector3(1, 0.2, 1)
	return ring

func _add(n: Node) -> void:
	add_child(n)
	_parts.append(n)

func _flames(col: Color, radius: float, amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 4.0, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.3
	p.position = Vector3.UP * 0.9
	var mesh := Mk.box_mesh(Vector3.ONE * 0.5)
	p.mesh = mesh
	var m := Mk.mat(col, 4.0, true)
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

func _set_transparency(n: Node, t: float) -> void:
	if n is GeometryInstance3D:
		n.transparency = t
	for c in n.get_children():
		_set_transparency(c, t)

func _exit_tree() -> void:
	var av: Node3D = player.get("avatar") if player != null and is_instance_valid(player) else null
	if av != null and is_instance_valid(av):
		av.scale = Vector3.ONE
