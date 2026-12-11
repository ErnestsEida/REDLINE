extends "res://scripts/enemies/phantom.gd"
## Wraith (0.7.0): a faster phantom. Quick casts, quick orbs.
func _init() -> void:
	super._init()
	enemy_id = "wraith"
	sound_id = "phantom"
	WINDUP = 0.45
	ORB_SPEED = 10.5
	ORB_DAMAGE = 14.0
	body_color = Color(0.1, 0.25, 0.3)
	head_color = Color(0.5, 0.95, 1.0)
