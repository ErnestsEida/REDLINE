extends "res://scripts/combat/projectile.gd"
## SERAPH-9's torpedo (1.7.0): big, slow and homing on one player. PARRY it and it locks onto the
## nearest armour plate / core of the angel (or the Maw's eye) and flies back into it.

const HOMES_ON := ["seraph_plate", "seraph_core", "maw_eye"]
var target_peer := -1
var turn := 1.1
var _home: Node3D = null

func _ready() -> void:
	super._ready()
	life = 10.0
	var fin_m := StandardMaterial3D.new()
	fin_m.albedo_color = Color(0.75, 0.75, 0.8)
	fin_m.metallic = 0.8
	for k in 4:
		var f := Mk.box(Vector3(0.08, radius * 1.6, radius * 1.2), fin_m, Vector3(0, 0, radius * 0.6))
		f.rotation.z = k * PI * 0.5
		add_child(f)

func _physics_process(delta: float) -> void:
	if velocity.length() > 0.1:
		var want := Vector3.ZERO
		var rate := turn
		if player_owned:
			if _home == null or not is_instance_valid(_home) or _home.dead:
				_home = _find_home()
			if _home != null:
				want = (_home.global_position + Vector3.UP * _home.body_height * 0.5 - global_position).normalized()
				rate = 9.0
		else:
			var t: Node = EnemyNet.player_of_peer(target_peer) if target_peer >= 0 else Game.player
			if t != null and is_instance_valid(t) and not t.dead:
				want = (t.global_position + Vector3.UP * 1.0 - global_position).normalized()
		if want != Vector3.ZERO:
			var v := velocity.normalized()
			var ang := v.angle_to(want)
			if ang > 0.001:
				var axis := v.cross(want)
				if axis.length() > 0.0001:
					velocity = v.rotated(axis.normalized(), minf(ang, rate * delta)) * velocity.length()
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.95 else Vector3.RIGHT)
	super._physics_process(delta)

func _find_home() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not (str(e.enemy_id) in HOMES_ON):
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = e
	return best
