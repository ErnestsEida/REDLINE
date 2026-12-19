extends EnemyBase
## 1.6.0 megaboss part: a stationary hittable piece of ABADDON (hand eye core, heart, pylon). The titan
## itself has no hitboxes; damage to core / heart parts is passed on to the titan's health.
## Standalone scripts per kind so co-op replicates them like any enemy (they find the titan on ready).

var titan: Node = null
var forwards := true          # core / heart: damage also hurts the titan
var anchor: Node3D = null     # 1.7.0: follows a node of the megaboss model (flying bosses)
var anchor_off := Vector3.ZERO
var _glow_mat: StandardMaterial3D
var _t := 0.0

func _init() -> void:
	flying = true
	stagger_immune = true
	move_speed = 0.0

func _ready() -> void:
	super._ready()
	collision_layer = 0   # nobody bumps into a weak point; only its hitboxes matter
	if titan == null:
		for b in get_tree().get_nodes_in_group("megaboss"):
			titan = b
			break
	if titan != null and titan.has_method("on_part_added"):
		titan.on_part_added(self)
	if anchor == null and titan != null and titan.has_method("anchor_for"):
		var a: Array = titan.anchor_for(self)   # co-op puppets: the titan names the nearest anchor
		if a.size() == 2:
			anchor = a[0]
			anchor_off = a[1]

func knock_scale() -> float:
	return 0.0

func _should_face_player() -> bool:
	return false

func _ai(_delta: float, _to_p: Vector3, _dist: float) -> Vector3:
	return Vector3.ZERO

func take_damage(info: Dictionary) -> void:
	if dead:
		return
	var before := hp
	super.take_damage(info)
	if net_puppet or not forwards or titan == null or not is_instance_valid(titan):
		return
	var lost := before - maxf(hp, 0.0)
	if lost > 0.0:
		titan.apply_part_damage(self, lost, info)

func _process(delta: float) -> void:
	super._process(delta)
	if anchor != null and is_instance_valid(anchor):
		global_position = anchor.global_transform * anchor_off

func _animate(delta: float) -> void:
	_t += delta
	if _glow_mat:
		_glow_mat.emission_energy_multiplier = 3.0 + sin(_t * 6.0) * 1.5 + _flash * 6.0

func die(info: Dictionary) -> void:
	if dead:
		return
	if titan != null and is_instance_valid(titan) and titan.has_method("on_part_destroyed"):
		titan.on_part_destroyed(self, info)
	super.die(info)

## Quietly removed by the titan (window over): no kill, no gibs.
func retire() -> void:
	if dead:
		return
	dead = true
	remove_from_group("enemy")
	if Net.is_online() and not net_puppet:
		EnemyNet.event(self, "_net_retire", [])
	queue_free()

func _net_retire() -> void:
	retire()
