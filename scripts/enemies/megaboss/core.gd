extends "res://scripts/enemies/megaboss/part.gd"
## The eye core on the back of ABADDON's hand (phase 1). Exposed while the hand rests after a slam.

var hand := 0   # 0 = left, 1 = right (host side)

func _init() -> void:
	super._init()
	enemy_id = "abaddon_core"
	max_hp = 50.0
	body_height = 2.6
	head_radius = 1.3
	body_radius = 1.2
	hit_radius = 1.5
	body_color = Color(0.15, 0.1, 0.1)
	head_color = Color(1.0, 0.45, 0.1)

func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	_glow_mat = Mk.mat(Color(1.0, 0.5, 0.12), 4.0)
	visual.add_child(Mk.sphere(1.25, _glow_mat, Vector3(0, 1.3, 0)))
	var ring := Mk.mat(Color(0.55, 0.38, 0.14))
	ring.metallic = 0.8
	for k in 6:
		var a := TAU * k / 6.0
		var sp := Mk.box(Vector3(0.25, 0.9, 0.25), ring, Vector3(cos(a) * 1.6, 1.3, sin(a) * 1.6))
		sp.rotation = Vector3(0, -a, 0.6)
		visual.add_child(sp)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.15)
	l.light_energy = 3.0
	l.omni_range = 10.0
	l.position.y = 1.3
	visual.add_child(l)
