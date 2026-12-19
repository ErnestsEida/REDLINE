extends "res://scripts/enemies/megaboss/part.gd"
## SERAPH-9's armour plate (phase 1). Bullets only spark off it: a PARRIED torpedo breaks it.

func _init() -> void:
	super._init()
	forwards = false
	enemy_id = "seraph_plate"
	max_hp = 1.0
	body_height = 6.4
	head_radius = 0.0
	body_radius = 3.4
	hit_radius = 4.0
	body_color = Color(0.8, 0.8, 0.85)

func take_damage(info: Dictionary) -> void:
	if dead:
		return
	if net_puppet:
		super.take_damage(info)   # forwarded to the host's plate
		return
	if str(info.get("source", "")) == "parry":
		die(info)
		return
	Mk.burst(get_tree().current_scene, info.get("point", global_position + Vector3.UP), Color(0.7, 0.9, 1.0), 6, 6.0, 0.05, 0.2, Vector3.UP, 90.0)
	Events.enemy_hit.emit(self, {"amount": 0.0, "source": info.get("source", "")})
