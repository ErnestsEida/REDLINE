extends "res://scripts/enemies/megaboss/part.gd"
## THE MAW's open eye. Damage goes to the Maw. A parried torpedo into it hits hard.

func _init() -> void:
	super._init()
	enemy_id = "maw_eye"
	max_hp = 800.0
	body_height = 7.0
	head_radius = 3.0
	body_radius = 3.2
	hit_radius = 3.6
	body_color = Color(1.0, 0.3, 0.1)
	head_color = Color(1.0, 0.3, 0.1)

func take_damage(info: Dictionary) -> void:
	if not dead and not net_puppet and str(info.get("source", "")) == "parry" and titan != null and is_instance_valid(titan):
		titan.on_eye_parried()
	super.take_damage(info)
