extends "res://scripts/enemies/gunner.gd"
## Sniper (0.7.0): keeps far away, paints you with a long laser, then one very fast, very painful bolt.
## Break line of sight or dash when the laser locks.
func _init() -> void:
	super._init()
	enemy_id = "sniper"
	sound_id = "gunner"
	max_hp *= 0.8
	BURST = 1
	AIM = 1.7
	BOLT_SPEED = 95.0
	BOLT_DAMAGE = 38.0
	PREF_MIN = 22.0
	PREF_MAX = 40.0
	body_color = Color(0.15, 0.2, 0.3)
	head_color = Color(0.3, 0.5, 0.7)
