extends "res://scripts/tests/test_net_common.gd"
## 1.5.0 co-op: each new boss (AI running on the host) shows up as a puppet on the clients, hurts a client
## player, and its death replicates.

const IDS := ["executioner", "pestilent", "colossus", "devourer", "tempest"]

func scenario(_st: int) -> int:
	hold_director()
	Game.god_mode = false
	await wait_until(func(): return Game.players.size() == nclients + 1, 10.0)
	await secs(0.5)
	for id in IDS:
		if is_host():
			var c: Node = remote_players()[0] if not remote_players().is_empty() else Game.player
			var pts: Array = Game.map.get_spawn_points()
			pts.sort_custom(func(a, b): return absf(a.distance_to(c.global_position) - 12.0) < absf(b.distance_to(c.global_position) - 12.0))
			# host player out of the way so the boss targets the client
			Game.player.global_position = c.global_position + Vector3(0, 0, 60.0)
			var e: Node = director().spawn_enemy(load(EnemyRegistry.boss_by_id(id)["path"]), pts[0], [])
			send({"spawned": id})
			await wait_msgs("hurt_" + id, nclients, 30.0)
			e.take_damage({"amount": 99999.0, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})
			if e.has_method("force_surface") and is_instance_valid(e) and not e.dead:
				e.force_surface()
				e.take_damage({"amount": 99999.0, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})
			await wait_msgs("gone_" + id, nclients, 10.0)
			check(id + ": clients saw it, got hurt, saw it die", msgs("gone_" + id).size() >= nclients)
			for x in live_enemies():
				x.die({"source": "test"})
			await secs(0.5)
		else:
			await wait_until(func(): return msgs("spawned").any(func(m): return m["spawned"] == id), 20.0)
			var found := []   # (lambdas capture locals by value)
			await wait_until(func():
				for x in live_enemies():
					if x.enemy_id == id and found.is_empty():
						found.append(x)
				return not found.is_empty(), 5.0)
			var boss: Node = found[0] if not found.is_empty() else null
			check(id + " puppet exists on the client", boss != null and boss.net_puppet)
			var start: float = Game.player.hp
			var hurt := false
			var t := 0.0
			while t < 25.0 and not hurt:
				await secs(0.1)
				t += 0.1
				hurt = Game.player.hp < start
				if Game.player.dead:
					hurt = true
			check(id + " hurts the client player", hurt, "%.1fs" % t)
			Game.player.dead = false
			Game.player.hp = Tuning.max_hp
			send({"hurt_" + id: 1})
			await wait_until(func(): return boss == null or not is_instance_valid(boss) or boss.dead, 10.0)
			check(id + " death replicates", boss == null or not is_instance_valid(boss) or boss.dead)
			send({"gone_" + id: 1})
			await secs(0.6)
	return failures
