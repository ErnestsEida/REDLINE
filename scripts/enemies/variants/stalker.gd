extends "res://scripts/enemies/leaper.gd"
## Stalker (0.7.0): a cloaked leaper. Nearly invisible while it hunts; it shimmers into view when it
## crouches to pounce (that's your cue) and while it's hurt.
func _init() -> void:
	super._init()
	enemy_id = "stalker"
	sound_id = "leaper"
	max_hp *= 1.2
	DAMAGE = 26.0
	POUNCE_SPEED = 20.0
	body_color = Color(0.2, 0.22, 0.3)
	head_color = Color(0.5, 0.6, 0.75)

var _cloak := 0.85
var _hurt_t := 0.0

func take_damage(info: Dictionary) -> void:
	super.take_damage(info)
	_hurt_t = 0.6

func _process(delta: float) -> void:
	super._process(delta)
	_hurt_t -= delta
	var want := 0.85
	if state in ["crouch_windup", "swipe_windup", "pounce", "stagger", "recover"] or _hurt_t > 0.0 or dead:
		want = 0.0
	_cloak = move_toward(_cloak, want, delta * 3.0)
	_set_cloak(visual, _cloak)

func _set_cloak(n: Node, a: float) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			c.transparency = a
		_set_cloak(c, a)
