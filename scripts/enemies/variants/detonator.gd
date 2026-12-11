extends "res://scripts/enemies/bloater.gd"
## Detonator (0.7.0): a sprinting suicide bomber. Short fuse, huge blast. Pop it early.
func _init() -> void:
	super._init()
	enemy_id = "detonator"
	sound_id = "bloater"
	max_hp *= 0.7
	speed_mult = 1.7
	size_mult = 0.9
	TRIGGER_RANGE = 4.5
	FUSE = 0.7
	BLAST_RADIUS = 7.0
	BLAST_PLAYER_DAMAGE = 42.0
	BLAST_ENEMY_DAMAGE = 6.0
	body_color = Color(0.7, 0.25, 0.05)
	head_color = Color(0.95, 0.75, 0.2)
