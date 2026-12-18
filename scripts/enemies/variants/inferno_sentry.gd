extends "res://scripts/enemies/sentry.gd"
## Inferno Sentry (0.7.0, 1.0 rework): an overclocked sentry. Longer, faster, hotter bursts, but it
## walks a little longer between them (a window to punish it).
func _init() -> void:
	super._init()
	enemy_id = "inferno_sentry"
	sound_id = "sentry"
	max_hp *= 1.2
	BURST = 16
	BURST_GAP = 0.045
	BOLT_SPEED = 85.0
	BOLT_DAMAGE = 3.0
	BOLT_COLOR = Color(1.0, 0.55, 0.1)
	WALK_MIN = 2.8
	WALK_MAX = 4.2
	body_color = Color(0.45, 0.18, 0.08)
	head_color = Color(1.0, 0.45, 0.1)
