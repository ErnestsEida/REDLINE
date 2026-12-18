extends Node
## POWERUPS suite (0.8.0): power-up pickups, buffs, crates, barrels, minigun on props.
##   --suite=powerups --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[powerups] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _spawn(pos: Vector3, hp := 9999.0) -> Node:
	var e: Node = main.spawn_enemy(main.HUSK, pos, [])
	await _frames(3)
	e.set_physics_process(false)
	e.max_hp = hp
	e.hp = hp
	return e

func _cleanup() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die({"source": "test"})
	await _frames(3)

func _shoot(e: Node, amount: float) -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})

func _grab(kind: String) -> void:
	var p: Player = main.player
	var pu: Node = PowerUp.drop(p.global_position + Vector3(0, 0, -6), kind)
	await _frames(3)
	p.global_position = pu.global_position + Vector3(0, 0.1, 0)
	await _frames(6)

func run() -> int:
	var p: Player = main.player
	var b: Buffs = main.buffs
	Game.god_mode = false
	p.global_position = Vector3(-20, 0.1, 25)
	await _frames(20)
	_check("main has a Buffs node", b != null)

	# health
	p.hp = 40.0
	await _grab("health")
	_check("HEALTH power-up heals", p.hp >= 74.0, "%.0f" % p.hp)
	_check("picked power-up disappears", get_tree().get_nodes_in_group("powerup").filter(func(x): return not x.taken).is_empty())

	# quad
	var d0 := Tuning.player_damage_mult
	await _grab("quad")
	await _frames(3)
	_check("QUAD doubles damage", absf(Tuning.player_damage_mult - d0 * 2.0) < 0.01, "%.2f -> %.2f" % [d0, Tuning.player_damage_mult])
	b.timers["quad"] = 0.01
	await _frames(4)
	_check("QUAD wears off", absf(Tuning.player_damage_mult - d0) < 0.01)

	# haste
	var w0 := Tuning.walk_speed
	await _grab("haste")
	_check("HASTE speeds you up", Tuning.walk_speed > w0 * 1.3)
	b.timers["haste"] = 0.01
	await _frames(4)
	_check("HASTE restores speed", absf(Tuning.walk_speed - w0) < 0.01)

	# aegis
	await _grab("aegis")
	p.hp = 100.0
	p._invuln = 0.0
	p.take_damage(20.0, p.global_position + Vector3.FORWARD)
	_check("AEGIS absorbs a hit", p.hp == 100.0 and b.aegis == 2, "hp %.0f aegis %d" % [p.hp, b.aegis])
	b.timers.erase("aegis")
	b.aegis = 0

	# ricochet + explosive (revolver on husk A, B near it)
	var a: Node = await _spawn(Vector3(-20, 0.1, 15))
	var bb: Node = await _spawn(Vector3(-18.6, 0.1, 15))
	await _grab("ricochet")
	p.global_position = Vector3(-20, 0.1, 25)
	await _frames(5)
	var bhp: float = bb.hp
	_shoot(a, 1.0)
	await _frames(2)
	_check("RICOCHET ROUNDS arc to a nearby enemy", bb.hp < bhp)
	b.timers.clear()
	b._apply()
	await _grab("explosive")
	p.global_position = Vector3(-20, 0.1, 25)
	await _frames(5)
	bhp = bb.hp
	b._exp_cd = 0.0
	_shoot(a, 1.0)
	await _frames(2)
	_check("EXPLOSIVE ROUNDS splash nearby enemies", bb.hp < bhp)
	b.timers.clear()
	b._apply()
	await _grab("bloodlust")
	p.hp = 50.0
	b._heal_budget = 15.0
	_shoot(a, 0.5)
	_shoot(a, 0.5)
	await _frames(2)
	_check("BLOODLUST hits heal", p.hp > 50.0, "%.1f" % p.hp)
	b.timers.clear()
	b._apply()
	await _cleanup()
	_check("buff chips cleared", b.timers.is_empty())

	# ---------------- crates
	p.global_position = Vector3(-20, 0.1, 25)
	var crate: Node = WorldProp.spawn_prop("crate", Vector3(-20, 0.0, 18))
	await _frames(3)
	var pu_before := get_tree().get_nodes_in_group("powerup").size()
	WorldProp.hit(crate, 5.0)
	await _frames(4)
	_check("broken crate drops a power-up", not is_instance_valid(crate) and get_tree().get_nodes_in_group("powerup").size() > pu_before)
	for x in get_tree().get_nodes_in_group("powerup"):
		x.queue_free()

	# ---------------- barrels (minigun shot -> blast -> chain)
	var e3: Node = await _spawn(Vector3(-20, 0.1, 14))
	var b1: Node = WorldProp.spawn_prop("barrel", Vector3(-20, 0.0, 16))
	var b2: Node = WorldProp.spawn_prop("barrel", Vector3(-17, 0.0, 16))
	await _frames(3)
	p.weapons.unlock("minigun")
	p.weapons._switch_to(2)
	await _secs(0.6)
	p.look_at_point(b1.global_position + Vector3.UP * 0.6)
	var ehp: float = e3.hp
	var hp_p := p.hp
	Input.action_press("fire")
	for i in 120:
		await get_tree().physics_frame
		if not is_instance_valid(b1):
			break
	Input.action_release("fire")
	await _secs(0.5)
	_check("minigun bullets set off a barrel", not is_instance_valid(b1))
	_check("barrel blast hurts enemies", is_instance_valid(e3) and e3.hp < ehp)
	_check("barrels chain-react", not is_instance_valid(b2))
	_check("a far-away player is not hurt by the barrel", p.hp >= hp_p - 0.01)
	await _cleanup()

	# ---------------- round start spawns props
	for x in get_tree().get_nodes_in_group("hittable_prop"):
		x.queue_free()
	await _frames(2)
	Events.round_started.emit(12)
	await _frames(3)
	var props := get_tree().get_nodes_in_group("hittable_prop")
	var cr := props.filter(func(x): return x.kind == "crate").size()
	var br := props.filter(func(x): return x.kind == "barrel").size()
	_check("round start spawns crates + barrels", cr >= 1 and br >= 2, "%d crates %d barrels" % [cr, br])
	for x in props:
		x.queue_free()
	Game.god_mode = true
	print("==== POWERUPS: %d checks, %d failed ====" % [checks, failures])
	return failures
