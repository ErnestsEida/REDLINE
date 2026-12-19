extends "res://scripts/enemies/megaboss/part.gd"
## XAL'THUUN's crown gem: exposed while the serpent is bound / stunned. Damage goes to the god.

func _init() -> void:
	super._init()
	enemy_id = "xal_gem"
	max_hp = 700.0
	body_height = 4.4
	head_radius = 1.8
	body_radius = 2.0
	hit_radius = 2.4
	body_color = Color(0.3, 1.0, 0.6)
	head_color = Color(0.4, 1.0, 0.7)
