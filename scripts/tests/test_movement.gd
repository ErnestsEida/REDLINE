extends Node
## MOVEMENT suite (1.3 momentum system): speed is kept and can be stacked.
##   --suite=movement --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0
var p: Player

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[movement] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _hs() -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()

func _reset(pos: Vector3) -> void:
	Input.action_release("move_forward")
	Input.action_release("slide")
	p.stop_grapple_pull()
	p.state = Player.State.NORMAL
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.chain = 0
	await _frames(20)

func run() -> int:
	p = main.player
	Game.god_mode = true
	var start := Vector3(-20, 0.1, 25)
	await _reset(start)
	# running fast on the ground in the same direction keeps most of the speed
	p.velocity = Vector3(0, 0, -40)
	p.set_view_yaw(0.0)
	Input.action_press("move_forward")
	await _frames(30)   # 0.25 s
	_check("running forward keeps momentum on the ground", _hs() > 30.0, "%.1f" % _hs())
	Input.action_release("move_forward")
	await _frames(30)
	_check("letting go stops you as before", _hs() < 5.0, "%.1f" % _hs())

	# dash keeps (redirects) speed
	await _reset(start)
	p.velocity = Vector3(0, 0, -40)
	p.stamina = Tuning.stamina_max
	p._start_dash(Vector3.RIGHT)
	await _frames(int(Tuning.dash_time * 120) + 3)
	_check("dash redirects speed instead of killing it", _hs() >= 34.0 and p.velocity.x > 30.0, "%.1f" % _hs())

	# slam storage
	await _reset(start + Vector3(0, 8, 0))
	p.velocity = Vector3(0, 0, -30)
	p._start_slam()
	for i in 120:
		await _frames(1)
		if p.is_on_floor() and p.state == Player.State.NORMAL:
			break
	_check("slam lands", p.is_on_floor())
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _frames(2)
	_check("slam bounce gives the stored speed back", _hs() >= 25.0 and p.velocity.y > 5.0, "h %.1f vy %.1f" % [_hs(), p.velocity.y])

	# wall jump keeps the speed along the wall
	await _reset(start + Vector3(0, 3, 0))
	p.velocity = Vector3(20, -2, 0)
	p.set_view_yaw(PI)   # looking +Z (away from a wall whose normal is +Z)
	p._wall_jump(Vector3(0, 0, 1))
	_check("wall jump keeps speed along the wall + pushes off", _hs() >= 20.0 and p.velocity.y > 10.0, "h %.1f" % _hs())

	# tech chain stacks speed
	await _reset(start)
	p.velocity = Vector3(0, 6, -30)
	p._tech("TEST")
	var s1 := _hs()
	p._tech("TEST")
	_check("TECH CHAIN: a second trick within the window adds speed", _hs() > s1 + 2.0 and p.chain == 2, "%.1f -> %.1f" % [s1, _hs()])
	p._tech("TEST")
	_check("TECH CHAIN: the third adds more", p.chain == 3)

	# soft cap bleeds, hard cap holds
	await _reset(start + Vector3(0, 20, 0))
	p.velocity = Vector3(0, 20, -105)
	await _frames(60)
	_check("above the soft cap speed bleeds off slowly", _hs() < 105.0 and _hs() > Tuning.max_momentum, "%.1f" % _hs())
	p.velocity = Vector3(0, 0, -300)
	p._cap_momentum(0.001)
	_check("hard cap", _hs() <= Tuning.hard_momentum + 0.01, "%.1f" % _hs())
	Game.god_mode = false
	return failures
