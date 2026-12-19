extends "res://scripts/enemies/megaboss/part.gd"
## Abyssal pylon (phase 2 / 3): chained to ABADDON. While any pylon stands the titan can't be hurt;
## destroy them all and it falls.

var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _rise := 0.0

func _init() -> void:
	super._init()
	forwards = false
	enemy_id = "abaddon_pylon"
	max_hp = 22.0
	body_height = 7.0
	head_radius = 1.0
	body_radius = 1.2
	hit_radius = 1.4
	body_color = Color(0.12, 0.1, 0.12)
	head_color = Color(1.0, 0.3, 0.1)

func _ready() -> void:
	super._ready()
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.albedo_color = Color(1.0, 0.3, 0.1, 0.6)
	_beam = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.35, 0.35, 1.0)
	_beam.mesh = bm
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(_beam)

func _build_visual(bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	var stone := Mk.mat(Color(0.1, 0.09, 0.1))
	_glow_mat = Mk.mat(Color(1.0, 0.3, 0.1), 3.0)
	visual.add_child(Mk.box(Vector3(3.0, 0.8, 3.0), stone, Vector3(0, 0.4, 0)))
	var spire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 1.2
	cm.height = 6.0
	cm.radial_segments = 6
	spire.mesh = cm
	spire.material_override = bm
	spire.position.y = 3.6
	visual.add_child(spire)
	visual.add_child(Mk.sphere(0.9, _glow_mat, Vector3(0, 6.4, 0)))
	for k in 3:
		var a := TAU * k / 3.0
		var fin := Mk.box(Vector3(0.2, 3.5, 1.2), stone, Vector3(cos(a) * 1.0, 2.2, sin(a) * 1.0))
		fin.rotation.y = -a
		visual.add_child(fin)
		visual.add_child(Mk.box(Vector3(0.1, 2.5, 0.1), _glow_mat, Vector3(cos(a) * 1.2, 2.5, sin(a) * 1.2)))

func _process(delta: float) -> void:
	super._process(delta)
	_rise = minf(1.0, _rise + delta * 1.5)
	visual.scale = Vector3(1.0, _rise, 1.0)
	if _beam == null or not is_instance_valid(_beam):
		return
	if titan == null or not is_instance_valid(titan) or dead:
		_beam.visible = false
		return
	var a := global_position + Vector3.UP * 6.4
	var b: Vector3 = titan.chest_point()
	_beam.visible = _rise >= 1.0
	_beam.global_position = (a + b) * 0.5
	_beam.look_at(b, Vector3.UP)
	_beam.scale = Vector3(1, 1, a.distance_to(b))

func _exit_tree() -> void:
	if _beam != null and is_instance_valid(_beam):
		_beam.queue_free()
