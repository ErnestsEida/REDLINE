extends "res://scripts/enemies/husk.gd"
## Ravager (0.7.0): a bloated, armoured husk. Big, tanky, long brutal lunge. Shrugs off 25% damage.
func _init() -> void:
	super._init()
	enemy_id = "ravager"
	sound_id = "husk"
	max_hp = 6.0
	size_mult = 1.4
	damage_taken_mult = 0.75
	ATTACK_RANGE = 4.2
	LUNGE_SPEED = 21.0
	LUNGE_TIME = 0.28
	WINDUP = 0.6
	DAMAGE = 38.0
	body_color = Color(0.32, 0.2, 0.22)
	head_color = Color(0.6, 0.55, 0.5)

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	super._build_visual(bm, hm)
	var iron := Mk.mat(Color(0.22, 0.22, 0.25))
	rig.attach("chest", Mk.box(Vector3(0.6, 0.3, 0.12), iron, Vector3(0, 0.25, -0.2)))
	for s in ["_l", "_r"]:
		rig.attach("shoulder" + s, Mk.box(Vector3(0.24, 0.12, 0.24), iron, Vector3(0, 0.08, 0)))
		for i in 2:
			rig.attach("shoulder" + s, Mk.box(Vector3(0.04, 0.16, 0.04), Mk.mat(Color(0.85, 0.8, 0.7)), Vector3(-0.06 + i * 0.12, 0.2, 0)))
