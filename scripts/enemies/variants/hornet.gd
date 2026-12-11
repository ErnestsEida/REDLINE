extends "res://scripts/enemies/swarmer.gd"
## Hornet (0.7.0): a tiny, quick yellow swarmer. Weak alone, nasty in a swarm (spawns with two mates, like swarmers).
func _init() -> void:
	super._init()
	enemy_id = "hornet"
	sound_id = "swarmer"
	max_hp *= 0.6
	size_mult = 0.7
	speed_mult = 1.3
	DIVE_SPEED = 24.0
	BITE_DAMAGE = 6.0
	WINDUP = 0.25
	body_color = Color(0.85, 0.65, 0.05)
	head_color = Color(0.15, 0.12, 0.08)
