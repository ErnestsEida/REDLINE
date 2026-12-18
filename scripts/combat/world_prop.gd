extends StaticBody3D
class_name WorldProp
## 0.8.0 interactive props, spawned by the host each round (Net.spawn -> every peer has the body).
##   crate  : SUPPLY CRATE - shoot / punch / blast it open -> drops a power-up
##   barrel : EXPLOSIVE BARREL - shoot it -> big blast that hurts enemies AND players, chains to other barrels
## Any weapon, melee or explosion calls WorldProp.hit(...) -> Net.request_call(prop, "prop_damage") so the
## host owns the hp; breaking is replicated with entity_call("broken").

const SELF := "res://scripts/combat/world_prop.gd"
const BARREL_RADIUS := 5.5

var kind := "crate"
var hp := 2.0
var broken_once := false
var _mesh_root: Node3D
var _glow: StandardMaterial3D
var _t := 0.0
var _flash := 0.0

static func spawn_prop(k: String, pos: Vector3) -> Node:
	return Net.spawn(SELF, {"kind": k, "position": pos})

## Damage a prop from any peer (weapons, melee, explosions).
static func hit(prop: Object, amount: float) -> void:
	if prop is WorldProp and is_instance_valid(prop) and not prop.broken_once and amount > 0.0:
		prop._flash = 0.15
		Net.request_call(prop, "prop_damage", [amount])

static func hit_in_radius(center: Vector3, radius: float, amount: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for p in tree.get_nodes_in_group("hittable_prop"):
		if is_instance_valid(p) and p.global_position.distance_to(center) < radius + 0.8:
			hit(p, amount)

func _ready() -> void:
	add_to_group("hittable_prop")
	collision_layer = Mk.LAYER_WORLD
	collision_mask = 0
	hp = 2.0 if kind == "crate" else 0.6
	var shape := CollisionShape3D.new()
	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	if kind == "crate":
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.1, 1.1, 1.1)
		shape.shape = bs
		shape.position = Vector3(0, 0.55, 0)
		var wood := Mk.mat(Color(0.45, 0.3, 0.16))
		var metal := Mk.mat(Color(0.3, 0.3, 0.33))
		_glow = Mk.mat(Color(0.3, 1.0, 0.6), 2.5)
		_mesh_root.add_child(Mk.box(Vector3(1.1, 1.1, 1.1), wood, Vector3(0, 0.55, 0)))
		for y in [0.05, 1.05]:
			_mesh_root.add_child(Mk.box(Vector3(1.16, 0.1, 1.16), metal, Vector3(0, y, 0)))
		for s in [-1.0, 1.0]:
			_mesh_root.add_child(Mk.box(Vector3(0.12, 1.12, 1.16), metal, Vector3(s * 0.52, 0.55, 0)))
			_mesh_root.add_child(Mk.box(Vector3(0.5, 0.12, 0.02), _glow, Vector3(0, 0.55, s * 0.565)))   # glowing stripe
		_mesh_root.add_child(Mk.box(Vector3(0.18, 0.5, 0.02), _glow, Vector3(0, 0.55, 0.566)))
		_mesh_root.rotation.y = randf() * TAU
	else:
		var cs := CylinderShape3D.new()
		cs.radius = 0.42
		cs.height = 1.2
		shape.shape = cs
		shape.position = Vector3(0, 0.6, 0)
		var red := Mk.mat(Color(0.7, 0.1, 0.06))
		var dark := Mk.mat(Color(0.15, 0.15, 0.15))
		_glow = Mk.mat(Color(1.0, 0.6, 0.1), 2.0)
		_mesh_root.add_child(Mk.cylinder(0.42, 1.2, red, Vector3(0, 0.6, 0)))
		for y in [0.15, 0.6, 1.05]:
			_mesh_root.add_child(Mk.cylinder(0.44, 0.06, dark, Vector3(0, y, 0)))
		_mesh_root.add_child(Mk.cylinder(0.43, 0.14, _glow, Vector3(0, 0.38, 0)))     # hazard band
		_mesh_root.add_child(Mk.cylinder(0.12, 0.08, dark, Vector3(0.18, 1.23, 0)))   # cap
	add_child(shape)

func _process(delta: float) -> void:
	_t += delta
	_flash -= delta
	if _glow:
		_glow.emission_energy_multiplier = (2.0 + sin(_t * (6.0 if kind == "barrel" else 3.0)) * 1.0) + (8.0 if _flash > 0.0 else 0.0)
	if _flash > 0.0:
		_mesh_root.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.03
	else:
		_mesh_root.position = Vector3.ZERO

## Host only (via request_call).
func prop_damage(amount: float) -> void:
	if broken_once or Net.is_puppet(self):
		return
	hp -= amount
	_flash = 0.15
	if hp > 0.0:
		return
	broken_once = true
	var pos := global_position
	Net.entity_call(self, "broken", [])
	broken()
	if kind == "crate":
		var k := PowerUp.roll_kind(Run.rng)
		PowerUp.drop(pos + Vector3.UP * 0.1, k)
	else:
		# deferred: chain reactions shouldn't recurse inside one frame
		get_tree().create_timer(0.08, false).timeout.connect(func():
			Explosion.explode(pos + Vector3.UP * 0.6, BARREL_RADIUS, 7.0, 30.0, 20.0, "barrel", Color(1.0, 0.5, 0.1), true))
	Net.despawn(self)

## Every peer: debris + sound.
func broken() -> void:
	broken_once = true
	var scene := get_tree().current_scene
	var pos := global_position + Vector3.UP * 0.6
	if kind == "crate":
		Mk.burst(scene, pos, Color(0.45, 0.3, 0.16), 22, 7.0, 0.12, 0.8, Vector3.UP, 120.0)
		Mk.burst(scene, pos, Color(0.3, 1.0, 0.6), 14, 5.0, 0.06, 0.5, Vector3.UP, 180.0, 0.0)
		Sfx.play_at("crate_break" if Sfx.has_sound("crate_break") else "hit", pos, 2.0)
	else:
		Mk.burst(scene, pos, Color(0.6, 0.12, 0.06), 16, 10.0, 0.1, 0.7, Vector3.UP, 180.0)
	visible = false
	collision_layer = 0
