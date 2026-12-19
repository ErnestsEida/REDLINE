extends "res://scripts/enemies/megaboss/part.gd"
## A tendril of THE MAW, rising out of the floor (phase 1). Destroy them all to bring the eye down.

const MODEL := "res://assets/models/bosses/maw.glb"
const LINKS := 7
var _links: Array = []
var _whip_dir := Vector3.ZERO
var _whip_t := 0.0
var _seed := 0.0

func _init() -> void:
	super._init()
	forwards = false
	enemy_id = "maw_tendril"
	max_hp = 26.0
	body_height = 15.0
	head_radius = 1.2
	body_radius = 1.4
	hit_radius = 1.6
	body_color = Color(0.42, 0.08, 0.1)
	head_color = Color(1.0, 0.25, 0.3)

func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	_seed = randf() * 10.0
	var src: Node3D = null
	var scene: PackedScene = load(MODEL)
	var inst: Node3D = scene.instantiate()
	for n in inst.find_children("Tendril", "Node3D", true, false):
		src = n
	var prev: Node3D = visual
	for k in LINKS:
		var l: Node3D = src.duplicate() if src else Mk.cylinder(1.0, 2.5, _bm)
		l.position = Vector3.ZERO if k == 0 else Vector3(0, 2.3, 0)
		l.scale = Vector3.ONE * (1.4 - k * 0.12) if k == 0 else Vector3.ONE * 0.93
		prev.add_child(l)
		_links.append(l)
		prev = l
	inst.free()
	_glow_mat = Mk.mat(Color(1.0, 0.25, 0.3), 3.0)
	var tip := Mk.sphere(0.9, _glow_mat, Vector3(0, 2.6, 0))
	prev.add_child(tip)

func whip(dir: Vector3) -> void:
	_whip_dir = dir
	_whip_t = 0.9
	EnemyNet.event(self, "_net_whip", [dir])

func _net_whip(dir: Vector3) -> void:
	_whip_dir = dir
	_whip_t = 0.9

func _animate(delta: float) -> void:
	super._animate(delta)
	var t := Time.get_ticks_msec() * 0.001 + _seed
	_whip_t = maxf(0.0, _whip_t - delta)
	var bend := Vector2(sin(t * 1.3) * 0.12, cos(t * 1.1) * 0.12)
	if _whip_t > 0.0 and _whip_dir != Vector3.ZERO:
		# rear back, then crack forward
		var k := 1.0 - _whip_t / 0.9
		var amt := -0.25 if k < 0.6 else 0.45
		var local := global_basis.inverse() * _whip_dir
		bend = Vector2(local.z, -local.x) * amt
	for i in _links.size():
		var l: Node3D = _links[i]
		l.rotation = Vector3(bend.x + sin(t * 2.0 + i * 0.7) * 0.05, 0, bend.y + cos(t * 1.7 + i * 0.6) * 0.05)
