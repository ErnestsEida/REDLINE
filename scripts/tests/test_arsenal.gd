extends Node
## ARSENAL suite (0.9.0): visual upgrade cards.
##   --suite=arsenal --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[arsenal] " + label + ("  (" + detail + ")" if detail != "" else ""))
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

func _fire_n(n: int) -> void:
	for i in n:
		Events.player_fired.emit("revolver", 0)
		await _frames(2)

func run() -> int:
	var p: Player = main.player
	Game.god_mode = true
	p.global_position = Vector3(-20, 0.1, 25)
	p.look_at_point(Vector3(-20, 1.2, 15))
	await _frames(20)
	for id in ["daggers", "frost", "fireworks", "missiles", "drones", "cluster", "prism", "singularity"]:
		_check(id + " card defined", Upgrades.DEFS.has(id))
	# daggers
	var e: Node = await _spawn(Vector3(-20, 0.1, 15))
	var h0: float = e.hp
	Run.upgrade_stacks["daggers"] = 2
	await _fire_n(3)
	var shots := get_tree().current_scene.get_children().filter(func(n): return n.get("kind") == "dagger").size()
	_check("Spectral Daggers launch on every 3rd shot", shots == 2, "%d" % shots)
	await _secs(0.5)
	_check("daggers hit the enemy", e.hp < h0, "%.2f -> %.2f" % [h0, e.hp])
	Run.upgrade_stacks.erase("daggers")
	# prism
	h0 = e.hp
	Run.upgrade_stacks["prism"] = 1
	await _fire_n(3)
	_check("Prism Beam pierces the enemy in the crosshair", e.hp < h0 - 1.5, "%.2f -> %.2f" % [h0, e.hp])
	Run.upgrade_stacks.erase("prism")
	# missiles
	h0 = e.hp
	Run.upgrade_stacks["missiles"] = 1
	await _fire_n(4)
	await _secs(1.5)
	_check("Micro-Missiles home in and explode", e.hp < h0, "%.2f -> %.2f" % [h0, e.hp])
	Run.upgrade_stacks.erase("missiles")
	# frost
	Run.upgrade_stacks["frost"] = 1
	_shoot(e, 0.1)
	_check("Frost Rounds chill (slow) the enemy", e.chill_t > 0.5 and e.current_speed_mult() < e.speed_mult * Tuning.enemy_speed_mult * 0.6)
	Run.upgrade_stacks.erase("frost")
	# drones
	h0 = e.hp
	Run.upgrade_stacks["drones"] = 2
	await _secs(2.0)
	_check("Seeker Drones hover and laser enemies", main.arsenal._drones.size() == 2 and e.hp < h0, "%.2f -> %.2f" % [h0, e.hp])
	Run.upgrade_stacks.erase("drones")
	await _frames(3)
	_check("drones removed without the card", main.arsenal._drones.is_empty())
	# cluster bombs
	Run.upgrade_stacks["cluster"] = 1
	Explosion.explode(Vector3(-20, 0.6, 12), 2.0, 0.1, 0.0, 2.0, "rocket")
	await _frames(2)
	var bombs := get_tree().current_scene.get_children().filter(func(n): return n.get("kind") == "bomblet").size()
	_check("Cluster Bombs scatter bomblets from your explosions", bombs == 3, "%d" % bombs)
	await _secs(1.2)
	bombs = get_tree().current_scene.get_children().filter(func(n): return n.get("kind") == "bomblet" and is_instance_valid(n) and not n.is_queued_for_deletion()).size()
	_check("bomblets go off", bombs == 0)
	Run.upgrade_stacks.erase("cluster")
	# fireworks + singularity on a kill
	Run.upgrade_stacks["fireworks"] = 1
	Run.upgrade_stacks["singularity"] = 30   # 100% for the test
	var victim: Node = await _spawn(Vector3(-17, 0.1, 15), 0.5)
	_shoot(victim, 5.0)
	await _frames(3)
	var sparks := get_tree().current_scene.get_children().filter(func(n): return n.get("kind") == "spark").size()
	_check("Fireworks launch sparks from kills", sparks == 3, "%d" % sparks)
	_check("Singularity opens a black hole", main.arsenal._holes.size() == 1)
	var pos0: Vector3 = e.global_position
	e.set_physics_process(true)
	await _secs(1.0)
	_check("black hole drags enemies toward it", e.global_position.distance_to(victim.global_position if is_instance_valid(victim) else Vector3(-17, 0.6, 15)) < pos0.distance_to(Vector3(-17, 0.6, 15)) or e.hp < h0)
	e.set_physics_process(false)
	Run.upgrade_stacks.clear()
	await _cleanup()
	print("==== ARSENAL: %d checks, %d failed ====" % [checks, failures])
	return failures
