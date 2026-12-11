extends "res://scripts/enemies/shieldbearer.gd"
## Warden (0.7.0): a shieldbearer with a healing standard. Every 1.5 s it mends enemies within 10 m
## (6% of their max health, pulses green). Kill it first.
const HEAL_RADIUS := 10.0
var _heal_t := 1.5

func _init() -> void:
	super._init()
	enemy_id = "warden"
	sound_id = "shieldbearer"
	body_color = Color(0.2, 0.35, 0.25)
	head_color = Color(0.75, 0.9, 0.7)

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	super._build_visual(bm, hm)
	var pole := Mk.box(Vector3(0.06, 2.4, 0.06), Mk.mat(Color(0.4, 0.3, 0.2)), Vector3(-0.35, 1.6, 0.3))
	visual.add_child(pole)
	visual.add_child(Mk.box(Vector3(0.5, 0.6, 0.03), Mk.mat(Color(0.3, 1.0, 0.45), 2.0), Vector3(-0.1, 2.5, 0.3)))

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead or net_puppet:
		return
	_heal_t -= delta
	if _heal_t <= 0.0:
		_heal_t = 1.5
		var healed := false
		for e in get_tree().get_nodes_in_group("enemy"):
			if e == self or e.dead or e.hp >= e.max_hp:
				continue
			if e.global_position.distance_to(global_position) < HEAL_RADIUS:
				e.heal_self(e.max_hp * 0.06)
				healed = true
		if healed:
			EnemyNet.event(self, "_pulse")
			_pulse()

func _pulse() -> void:
	Mk.burst(get_tree().current_scene, global_position + Vector3.UP * 1.2, Color(0.3, 1.0, 0.45), 18, 9.0, 0.08, 0.5, Vector3.UP, 180.0)
