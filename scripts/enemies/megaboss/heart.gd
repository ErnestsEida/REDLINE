extends "res://scripts/enemies/megaboss/part.gd"
## ABADDON's heart core, glowing in its open jaw while the titan lies fallen (phase 2 / 3).

func _init() -> void:
	super._init()
	enemy_id = "abaddon_heart"
	max_hp = 600.0
	body_height = 5.0
	head_radius = 2.0
	body_radius = 2.4
	hit_radius = 2.6
	body_color = Color(0.4, 0.05, 0.05)
	head_color = Color(1.0, 0.15, 0.1)

func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	_glow_mat = Mk.mat(Color(1.0, 0.15, 0.08), 5.0)
	visual.add_child(Mk.sphere(2.2, _glow_mat, Vector3(0, 2.5, 0)))
	var vein := Mk.mat(Color(0.35, 0.05, 0.04))
	for k in 8:
		var a := TAU * k / 8.0
		var v := Mk.box(Vector3(0.3, 3.2, 0.3), vein, Vector3(cos(a) * 2.0, 2.5, sin(a) * 2.0))
		v.rotation = Vector3(sin(a) * 0.5, 0, cos(a) * 0.5)
		visual.add_child(v)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.2, 0.1)
	l.light_energy = 5.0
	l.omni_range = 16.0
	l.position.y = 2.5
	visual.add_child(l)

func _animate(delta: float) -> void:
	super._animate(delta)
	if visual.get_child_count() > 0:
		var beat := 1.0 + absf(sin(_t * 4.0)) * 0.12
		visual.get_child(0).scale = Vector3.ONE * beat
