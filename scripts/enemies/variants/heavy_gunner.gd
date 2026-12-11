extends "res://scripts/enemies/gunner.gd"
## Heavy Gunner (0.7.0): a hulking gunner with a minigun. Long bursts of weak bolts; slow and tough.
func _init() -> void:
	super._init()
	enemy_id = "heavy_gunner"
	sound_id = "gunner"
	max_hp *= 2.4
	size_mult = 1.25
	speed_mult = 0.7
	BURST = 12
	BURST_GAP = 0.08
	BOLT_DAMAGE = 5.0
	AIM = 1.0
	body_color = Color(0.3, 0.32, 0.25)
	head_color = Color(0.5, 0.45, 0.35)
