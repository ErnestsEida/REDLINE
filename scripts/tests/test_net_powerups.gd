extends "res://scripts/tests/test_net_common.gd"
## 0.8.0 co-op power-ups + props: the host drops a power-up next to a client -> the client picks it up
## (buff applied only there), it vanishes on every peer; a client shoots a barrel -> the host blows it
## up, it disappears everywhere; a client breaks a crate -> a power-up appears for everyone.

func scenario(_st: int) -> int:
	hold_director()
	await wait_until(func(): return Game.players.size() == nclients + 1, 10.0)
	await secs(0.5)
	var buffs: Buffs = get_tree().current_scene.buffs
	if is_host():
		var c0: Node = remote_players()[0]
		Game.player.global_position = c0.global_position + Vector3(8, 0, 0)
		await secs(0.3)
		var pu: Node = PowerUp.drop(c0.global_position + Vector3(0, -0.9, 0), "quad")
		send({"pu": Net.net_id_of(pu)})
		var gone := await wait_until(func(): return not is_instance_valid(pu), 8.0)
		check("power-up claimed by the client (host copy gone)", gone)
		check("host did not get the client's buff", not buffs.active("quad"))
		# barrel + crate in front of the client
		var m: Array = await wait_msgs("ready_props", nclients, 10.0)
		var barrel: Node = WorldProp.spawn_prop("barrel", c0.global_position + Vector3(0, -0.9, -5))
		var crate: Node = WorldProp.spawn_prop("crate", c0.global_position + Vector3(2.5, -0.9, -5))
		send({"barrel": Net.net_id_of(barrel), "crate": Net.net_id_of(crate)})
		var b_ok := await wait_until(func(): return not is_instance_valid(barrel), 8.0)
		check("client's shots blew up the barrel on the host", b_ok)
		var pus0 := get_tree().get_nodes_in_group("powerup").size()
		var c_ok := await wait_until(func(): return not is_instance_valid(crate), 8.0)
		check("client broke the crate on the host", c_ok)
		await secs(0.3)
		check("crate dropped a power-up", get_tree().get_nodes_in_group("powerup").size() > pus0)
	elif index == 0:
		var m: Array = await wait_msgs("pu", 1, 10.0)
		var ok := await wait_until(func(): return buffs.active("quad"), 6.0)
		check("walking into the power-up gives ME the buff", ok)
		check("quad doubles my damage", Run.pickup_damage_mult == 2.0)
		send({"ready_props": 1})
		var pm: Array = await wait_msgs("barrel", 1, 10.0)
		if pm.size() > 0:
			var barrel := Net.get_entity(int(pm[0]["barrel"]))
			var crate := Net.get_entity(int(pm[0]["crate"]))
			var seen := await wait_until(func(): return Net.get_entity(int(pm[0]["barrel"])) != null, 5.0)
			check("barrel replicated to the client", seen)
			barrel = Net.get_entity(int(pm[0]["barrel"]))
			crate = Net.get_entity(int(pm[0]["crate"]))
			if barrel:
				WorldProp.hit(barrel, 5.0)
			var gone := await wait_until(func(): return Net.get_entity(int(pm[0]["barrel"])) == null, 6.0)
			check("barrel vanished on the client too", gone)
			if crate:
				WorldProp.hit(crate, 5.0)
			var pu_seen := await wait_until(func(): return not get_tree().get_nodes_in_group("powerup").is_empty(), 6.0)
			check("crate's power-up appears for the client", pu_seen)
	else:
		send({"ready_props": 1})
		await secs(6.0)
	return failures
