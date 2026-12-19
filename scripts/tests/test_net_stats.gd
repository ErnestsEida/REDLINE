extends "res://scripts/tests/test_net_common.gd"
## 1.4: co-op stats are individual - every peer sees every enemy die, but only the killer's kill count,
## style and multikills go up.

func scenario(_st: int) -> int:
	hold_director()
	await wait_until(func(): return Game.players.size() == nclients + 1, 10.0)
	await secs(0.5)
	var husk := load("res://scripts/enemies/husk.gd")
	if is_host():
		Run.kills = 0
		send({"reset": 1})
		await secs(0.5)
		# host kills 2
		for i in 2:
			var e: Node = get_tree().current_scene.spawn_enemy(husk, Game.player.global_position + Vector3(6 + i * 2, 0.2, 0), [])
			await secs(0.4)
			e.take_damage({"amount": 999.0, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})
			await secs(0.3)
		# one enemy for the client to kill
		var t: Node = get_tree().current_scene.spawn_enemy(husk, Game.player.global_position + Vector3(-6, 0.2, 0), [])
		await secs(0.5)
		send({"kill": Net.net_id_of(t)})
		await wait_msgs("killed", nclients, 10.0)
		await secs(0.5)
		check("host counts only its own 2 kills", Run.kills == 2, str(Run.kills))
		send({"done": 1})
	else:
		await wait_msgs("reset", 1, 10.0)
		Run.kills = 0
		var m: Array = await wait_msgs("kill", 1, 15.0)
		var id: int = int(m[0]["kill"]) if not m.is_empty() else -1
		await secs(0.3)
		var e: Node = Net.get_entity(id)
		if index == 0 and e != null:
			e.take_damage({"amount": 999.0, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})
			await wait_until(func(): return not is_instance_valid(e) or e.dead, 5.0)
		await secs(0.5)
		check("client counts only its own kill (saw the host's 2 die)", Run.kills == (1 if index == 0 else 0), str(Run.kills))
		send({"killed": 1})
		await wait_msgs("done", 1, 15.0)
	return failures
