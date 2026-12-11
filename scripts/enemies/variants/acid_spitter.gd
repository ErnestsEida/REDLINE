extends "res://scripts/enemies/spitter.gd"
## Acid Spitter (0.7.0): a swollen yellow spitter that hurls a 3-glob spread. Slower wind-up.
func _init() -> void:
	super._init()
	enemy_id = "acid_spitter"
	sound_id = "spitter"
	max_hp *= 1.4
	size_mult = 1.12
	WINDUP = 0.85
	DAMAGE = 18.0
	body_color = Color(0.55, 0.5, 0.1)
	head_color = Color(0.75, 0.8, 0.3)

func _shoot() -> void:
	var from := _mouth()
	var target := player.global_position + Vector3.UP * 1.0
	var dir := (target - from).normalized()
	for a in [-0.22, 0.0, 0.22]:
		var v := dir.rotated(Vector3.UP, a) * Tuning.projectile_speed * 0.9
		EnemyNet.projectile({"velocity": v, "damage": dmg(DAMAGE), "position": from, "color": Color(0.8, 1.0, 0.2), "radius": 0.3})
	_spit_t = 0.0
	EnemyNet.event(self, "_net_spit")
	snd("attack", 0.0, "enemy_shoot")
