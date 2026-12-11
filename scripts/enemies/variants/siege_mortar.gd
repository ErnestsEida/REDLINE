extends "res://scripts/enemies/mortar.gd"
## Siege Mortar (0.7.0): a heavy mortar crew. Bigger, slower-firing shells with a much wider blast.
func _init() -> void:
	super._init()
	enemy_id = "siege_mortar"
	sound_id = "mortar"
	max_hp *= 2.0
	size_mult = 1.3
	speed_mult = 0.75
	WINDUP = 1.3
	SHELL_DAMAGE = 40.0
	BLAST_RADIUS = 5.2
	KEEP_MIN = 20.0
	KEEP_MAX = 40.0
	body_color = Color(0.25, 0.28, 0.2)
	head_color = Color(0.55, 0.5, 0.4)
