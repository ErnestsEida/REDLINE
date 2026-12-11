extends "res://scripts/enemies/husk.gd"
## Ghoul (0.7.0): a starved, sickly-green husk. Small, fragile, very fast; comes in packs of 3.
func _init() -> void:
	super._init()
	enemy_id = "ghoul"
	sound_id = "husk"
	max_hp = 1.2
	size_mult = 0.82
	speed_mult = 1.45
	attack_speed_mult = 1.3
	DAMAGE = 14.0
	body_color = Color(0.25, 0.35, 0.18)
	head_color = Color(0.6, 0.7, 0.45)

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	super._build_visual(bm, hm)
	for x in [-0.08, 0.08]:
		rig.attach("head", Mk.sphere(0.045, Mk.mat(Color(0.5, 1.0, 0.2), 4.0), Vector3(x, 0.24, -0.18)))
