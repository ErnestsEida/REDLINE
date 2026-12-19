extends "res://scripts/tests/test_net_common.gd"
## 1.7.0 co-op: SERAPH-9 (round 50) - everybody moves to THE HALO, the flying angel and its anchored armour
## plates replicate, a CLIENT parries a torpedo that breaks a plate, the client hurts the core, death replicates.

func _boss() -> Node:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "seraph":
			return e
	return null

func _parts(kind: String) -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(e): return e.enemy_id == kind and not e.dead)

func _hit(e: Node, amount: float, source := "revolver") -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": source, "premultiplied": true})

func scenario(st: int) -> int:
	Game.god_mode = true
	if st == 1:
		hold_director()
		await wait_until(func(): return Game.players.size() == nclients + 1, 10.0)
		Run.round = 49
		set_stage(2)
		if is_host():
			await secs(1.0)
			Net.host_next_map()
		await secs(30.0)
		check("moved to THE HALO", false)
		return failures
	check("everyone is in THE HALO", Run.boss_stage and Game.map.map_name == "THE HALO", Game.map.map_name)
	var ok := await wait_until(func(): return _boss() != null and _parts("seraph_plate").size() == 4, 25.0)
	check("SERAPH-9 + 4 plates on every peer", ok, "%d plates" % _parts("seraph_plate").size())
	var t := _boss()
	if t == null:
		return failures
	ok = await wait_until(func(): return t.state != "intro", 10.0)
	await secs(1.0)
	# plates follow the flying model on every peer
	var worst := 0.0
	for pl in _parts("seraph_plate"):
		if pl.anchor != null:
			worst = maxf(worst, (pl.anchor.global_transform * pl.anchor_off).distance_to(pl.global_position))
		else:
			worst = 99.0
	check("plates ride on the angel's armour", worst < 1.0, "%.2f" % worst)
	if not is_host() and index == 0:
		# a client parries a torpedo into the armour
		var from: Vector3 = Game.player.global_position + Vector3(0, 2.0, -6.0)
		send({"want_torp": from})
		var m: Array = await wait_msgs("torp_up", 1, 10.0)
		var tp: Node = null
		await wait_until(func():
			for n in get_tree().get_nodes_in_group("enemy_projectile"):
				if str(n.get_script().resource_path).ends_with("seraph_torpedo.gd") and n.velocity.length() < 0.1:
					return true
			return false, 5.0)
		for n in get_tree().get_nodes_in_group("enemy_projectile"):
			if str(n.get_script().resource_path).ends_with("seraph_torpedo.gd") and n.velocity.length() < 0.1:
				tp = n
		check("the torpedo exists on the client", tp != null)
		if tp:
			tp.reflect((t.chest_point() - tp.global_position).normalized())
		ok = await wait_until(func(): return _parts("seraph_plate").size() == 3, 6.0)
		check("a client's parried torpedo breaks a plate", ok, "%d" % _parts("seraph_plate").size())
		send({"plate_done": 1})
		await wait_msgs("core_open", 1, 30.0)
		await secs(1.0)
		var c: Array = _parts("seraph_core")
		check("the core replicates", not c.is_empty())
		if not c.is_empty():
			_hit(c[0], 40.0)
		send({"core_hit": 1})
	elif is_host():
		var m: Array = await wait_msgs("want_torp", 1, 15.0)
		if not m.is_empty():
			EnemyNet.projectile({"velocity": Vector3(0, 0, 0.01), "damage": 1.0, "radius": 0.9, "color": Color(1, 0.75, 0.25),
				"position": m[0]["want_torp"], "target_peer": remote_players()[0].owner_peer}, t.TORPEDO)
			send({"torp_up": 1})
		await wait_msgs("plate_done", 1, 15.0)
		check("host: the plate broke", _parts("seraph_plate").size() == 3)
		for pl in _parts("seraph_plate"):
			_hit(pl, 1.0, "parry")
		await wait_until(func(): return t.phase == 2 and not _parts("seraph_core").is_empty(), 6.0)
		t.break_shield()
		var hp0: float = t.hp
		send({"core_open": 1})
		await wait_msgs("core_hit", nclients, 15.0)
		await secs(0.6)
		check("a client hurts the core (through the host)", t.hp < hp0 - 20.0, "%.0f -> %.0f" % [hp0, t.hp])
		_hit(_parts("seraph_core")[0], 99999999.0)
	ok = await wait_until(func(): return not is_instance_valid(t) or t.dead, 15.0)
	check("SERAPH-9's death replicates", ok)
	return failures
