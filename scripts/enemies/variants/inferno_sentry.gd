extends "res://scripts/enemies/sentry.gd"
## Inferno Sentry (0.7.0): an overclocked sentry. Its beam sweeps faster and burns harder, but it
## overheats sooner (shorter beams, longer cool-down window to punish it).
func _init() -> void:
	super._init()
	enemy_id = "inferno_sentry"
	sound_id = "sentry"
	max_hp *= 1.2
	TURN_RATE = 62.0
	BEAM_DAMAGE = 16.0
	FIRE = 1.3
	COOLDOWN_MIN = 2.8
	COOLDOWN_MAX = 3.8
	body_color = Color(0.45, 0.18, 0.08)
	head_color = Color(1.0, 0.45, 0.1)
