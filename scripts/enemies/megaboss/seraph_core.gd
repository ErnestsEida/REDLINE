extends "res://scripts/enemies/megaboss/part.gd"
## SERAPH-9's core (phase 2+). Shielded in phase 2 until a parried torpedo cracks the shield (~10 s window).

func _init() -> void:
	super._init()
	enemy_id = "seraph_core"
	max_hp = 650.0
	body_height = 6.0
	head_radius = 2.4
	body_radius = 3.0
	hit_radius = 3.4
	body_color = Color(0.4, 0.8, 1.0)
	head_color = Color(0.6, 0.9, 1.0)

func take_damage(info: Dictionary) -> void:
	if dead:
		return
	if not net_puppet and titan != null and is_instance_valid(titan) and titan.core_shielded():
		if str(info.get("source", "")) == "parry":
			titan.break_shield()
		else:
			Mk.burst(get_tree().current_scene, info.get("point", global_position + Vector3.UP), Color(0.4, 0.8, 1.0), 6, 6.0, 0.05, 0.2, Vector3.UP, 90.0)
		return
	super.take_damage(info)
