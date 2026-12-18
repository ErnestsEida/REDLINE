extends "res://scripts/tests/test_net_common.gd"
## 1.0 co-op character powers: a client fires GIGANTISM -> every peer sees its power + giant avatar and
## the host's enemies switch to the giant; a client fires CHRONOSPHERE -> host enemies near it slow down.

func scenario(_st: int) -> int:
	hold_director()
	await wait_until(func(): return Game.players.size() == nclients + 1, 10.0)
	await secs(0.5)
	var pw: Powers = get_tree().current_scene.powers
	if is_host():
		var c0: Node = remote_players()[0]
		Game.player.global_position = c0.global_position + Vector3(4, 0, 0)
		await secs(0.3)
		var e: Node = get_tree().current_scene.spawn_enemy(load("res://scripts/enemies/husk.gd"), Game.player.global_position + Vector3(3, 0.2, 0), [])
		await secs(0.5)
		send({"go_giant": 1})
		var seen := await wait_until(func(): return c0.power == "gigantism", 6.0)
		check("host sees the client's GIGANTISM", seen)
		await secs(1.5)
		check("host enemy targets the giant", is_instance_valid(e) and e.player == c0)
		var av: Node3D = c0.avatar
		check("client avatar is giant on the host", av != null and av.scale.x > 3.0, str(av.scale.x if av else 0.0))
		e.set_physics_process(false)
		e.global_position = c0.global_position + Vector3(0, 0, -5)
		e.set_physics_process(true)
		send({"go_chrono": 1})
		var slow := await wait_until(func(): return c0.power == "chronosphere", 6.0)
		check("host sees the client's CHRONOSPHERE", slow)
		await secs(0.3)
		check("host enemy inside the client's dome is slowed", is_instance_valid(e) and e._time_f < 0.5, str(e._time_f if is_instance_valid(e) else -1.0))
		send({"done": 1})
	elif index == 0:
		await wait_msgs("go_giant", 1, 10.0)
		Run.power = "gigantism"
		pw.charge = pw.cost()
		check("client fires GIGANTISM", pw.activate())
		await wait_msgs("go_chrono", 1, 15.0)
		pw._end()
		Run.power = "chronosphere"
		pw.charge = pw.cost()
		check("client fires CHRONOSPHERE", pw.activate())
		await wait_msgs("done", 1, 15.0)
		pw._end()
	else:
		await wait_msgs("done", 1, 20.0)
	return failures
