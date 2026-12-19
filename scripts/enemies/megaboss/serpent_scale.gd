extends "res://scripts/enemies/megaboss/part.gd"
## A glowing scale core on XAL'THUUN's body (phase 2). Break all six to stun the serpent.

func _init() -> void:
	super._init()
	forwards = false
	enemy_id = "xal_scale"
	max_hp = 14.0
	body_height = 3.0
	head_radius = 0.0
	body_radius = 1.6
	hit_radius = 1.9
	body_color = Color(0.3, 1.0, 0.6)

func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	_glow_mat = Mk.mat(Color(0.4, 1.0, 0.6), 4.0)
	var s := Mk.sphere(1.3, _glow_mat, Vector3(0, 1.5, 0))
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(s)
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 1.0, 0.6)
	l.light_energy = 2.0
	l.omni_range = 8.0
	l.position.y = 1.5
	visual.add_child(l)
