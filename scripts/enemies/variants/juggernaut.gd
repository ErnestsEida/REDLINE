extends "res://scripts/enemies/brute.gd"
## Juggernaut (0.7.0): an iron-plated brute. Takes 40% less damage, can't be staggered except by
## parries, and swings/slams much harder.
func _init() -> void:
	super._init()
	enemy_id = "juggernaut"
	sound_id = "brute"
	max_hp *= 1.8
	size_mult = 1.25
	damage_taken_mult = 0.6
	stagger_immune = true
	SWING_DAMAGE = 48.0
	SHOCK_DAMAGE = 38.0
	body_color = Color(0.22, 0.22, 0.26)
	head_color = Color(0.6, 0.6, 0.65)

func _build_visual(bm: StandardMaterial3D, hm: StandardMaterial3D) -> void:
	super._build_visual(bm, hm)
	if rig == null:
		return
	var iron := Mk.mat(Color(0.35, 0.36, 0.4))
	var glow := Mk.mat(Color(1.0, 0.3, 0.05), 3.0)
	rig.attach("chest", Mk.box(Vector3(1.0, 0.6, 0.14), iron, Vector3(0, 0.35, -0.42)))
	rig.attach("chest", Mk.box(Vector3(0.25, 0.12, 0.05), glow, Vector3(0, 0.45, -0.5)))
	rig.attach("head", Mk.box(Vector3(0.42, 0.3, 0.42), iron, Vector3(0, 0.12, 0)))
