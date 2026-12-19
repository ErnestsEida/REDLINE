extends "res://scripts/tests/test_net_common.gd"
## 1.6.0 co-op megaboss: after round 24 everybody moves to THE MAW, round 25 is ABADDON alone on every peer,
## a client can hurt it through its parts, phases + the heart + its death replicate, then the portal takes
## everybody on to the next map (round 26).

func _titan() -> Node:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "abaddon":
			return e
	return null

func _part(kind: String) -> Node:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "abaddon_" + kind and not e.dead:
			return e
	return null

func _hit(e: Node, amount: float) -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver", "premultiplied": true})

func scenario(st: int) -> int:
	Game.god_mode = true
	match st:
		1:
			return await _stage_map()
		2:
			return await _stage_arena()
	return await _stage_after()

func _stage_map() -> int:
	hold_director()
	await wait_until(func(): return Game.players.size() == nclients + 1, 10.0)
	Run.round = 24
	set_stage(2)
	if is_host():
		send({"go": 1})
		await secs(1.0)
		Net.host_next_map()
	await secs(30.0)
	check("moved to the megaboss arena", false)
	return failures

func _stage_arena() -> int:
	check("everyone is in THE MAW (boss stage, same map index)", Run.boss_stage and Game.map.map_name == "THE MAW" and Run.map_index == 0,
		"%s %s %d" % [Run.boss_stage, Game.map.map_name, Run.map_index])
	var ok := await wait_until(func(): return Game.players.size() == nclients + 1, 15.0)
	check("every player rebuilt in the arena", ok)
	ok = await wait_until(func(): return _titan() != null and Run.round == 25, 25.0)
	check("round 25: ABADDON appears on every peer", ok, "round %d" % Run.round)
	var t := _titan()
	if t == null:
		return failures
	check("only the titan (no wave)", live_enemies().size() == 1, str(live_enemies().size()))
	if not is_host():
		check("client has a puppet titan", t.net_puppet)
	# ---- a slam opens a core; the client shoots it
	ok = await wait_until(func(): return _part("core") != null, 30.0)
	check("a hand core opens on every peer", ok)
	if is_host():
		var hp0: float = t.hp
		send({"core_up": hp0})
		var m: Array = await wait_msgs("core_hit", nclients, 10.0)
		await secs(0.5)
		check("client damage on the core hurts the titan", t.hp < hp0 - 5.0, "%.1f -> %.1f" % [hp0, t.hp])
		# break both hands -> phase 2
		while t.phase == 1:
			var c := _part("core")
			if c != null:
				_hit(c, 99999.0)
			await secs(0.3)
			t._slam_cd = 0.0
		send({"phase2": 1})
	else:
		await wait_msgs("core_up", 1, 10.0)
		var c := _part("core")
		if c != null:
			_hit(c, 15.0)
		send({"core_hit": 1})
		await wait_msgs("phase2", 1, 90.0)
	ok = await wait_until(func(): return t.phase >= 2, 10.0)
	check("phase 2 replicates", ok, "phase %d" % t.phase)
	ok = await wait_until(func(): return _part("pylon") != null, 15.0)
	check("pylons replicate", ok)
	if is_host():
		await secs(1.0)
		for e in live_enemies():
			if e.enemy_id == "abaddon_pylon":
				_hit(e, 99999.0)
	ok = await wait_until(func(): return _part("heart") != null, 40.0)
	check("THE TITAN FALLS: the heart shows on every peer", ok, "state %s" % t.state)
	if not is_host() and index == 0:
		var h := _part("heart")
		if h != null:
			_hit(h, 9999999.0)
	ok = await wait_until(func(): return not is_instance_valid(t) or t.dead, 15.0)
	check("a client kills ABADDON; its death replicates", ok)
	# ---- round clear -> upgrade -> normal portal
	ok = await wait_until(func(): return director().state == "upgrade" or director().upgrade_screen != null, 15.0)
	check("megaboss round clears into the upgrade", ok, director().state)
	await secs(1.0)
	if director().upgrade_screen:
		director().upgrade_screen.pick(0)
	ok = await wait_until(func(): return director().state == "portal", 20.0)
	check("then a portal opens (not a rift)", ok and director().portal != null and not director().portal.rift)
	set_stage(3)
	if is_host():
		await secs(0.8)
		Net.host_next_map()
	await secs(30.0)
	check("left the arena", false)
	return failures

func _stage_after() -> int:
	check("next map after the megaboss", not Run.boss_stage and Run.map_index == 1, "%s %d" % [Run.boss_stage, Run.map_index])
	var ok := await wait_until(func(): return Run.round == 26 and director().state == "fighting", 25.0)
	check("round 26 starts", ok, "round %d %s" % [Run.round, director().state])
	kill_all_enemies()
	return failures
