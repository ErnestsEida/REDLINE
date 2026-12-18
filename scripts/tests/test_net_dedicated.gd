extends "res://scripts/tests/test_net_common.gd"
## 0.9.0: the host process is a DEDICATED SERVER (no player). A client plays round 1, picks its card,
## the run goes on without the server picking anything; then the client "crashes" (drops the
## connection) and rejoins: it lands on the same map / round with its upgrades restored.

func wants_dedicated() -> bool:
	return true

func scenario(st: int) -> int:
	if is_host():
		return await _server()
	if st == 1:
		return await _client_first()
	return await _client_rejoined()

func _server() -> int:
	check("server is dedicated", Net.dedicated)
	check("the server is not a player", not Net.players.has(1) and Net.players.size() == nclients, str(Net.players.keys()))
	check("ghost stand-in is not in the player list", Game.player.ghost and not Game.players.has(Game.player))
	# round 1: clear it (host-side kills) until the director asks for upgrades
	var ok := await wait_until(func():
		if director().state == "fighting":
			kill_all_enemies()
		return director().state == "upgrade", 90.0)
	check("round 1 cleared -> upgrade phase", ok)
	ok = await wait_until(func(): return Run.round >= 2, 30.0)
	check("run continues after the client's pick (server picks nothing)", ok, "round %d" % Run.round)
	# the client drops and rejoins
	var m: Array = await wait_msgs("crashing", 1, 30.0)
	ok = await wait_until(func(): return Net.players.is_empty(), 10.0)
	check("client dropped", ok)
	check("server keeps the run going while empty (grace period)", Net.in_game and Run.active)
	ok = await wait_until(func(): return Net.players.size() == 1, 20.0)
	check("client was allowed back in (known IP)", ok)
	return failures

func _client_first() -> int:
	var ok := await wait_until(func(): return director().upgrade_screen != null, 90.0)
	check("upgrade screen after round 1", ok)
	if director().upgrade_screen:
		director().upgrade_screen.pick(0)
	ok = await wait_until(func(): return Run.round >= 2, 30.0)
	check("round 2 started", ok)
	check("my pick was logged for rejoin", Run.offer_log.size() >= 1)
	var c := ConfigFile.new()
	check("rejoin file saved", c.load(Run.REJOIN_FILE) == OK and int(c.get_value("rejoin", "seed", -1)) == Run.seed_value)
	Game.set_meta("rejoin_expect", {"round": Run.round, "map": Run.map_index, "offers": Run.offer_log.size(),
		"seed": Run.seed_value})
	send({"crashing": index})
	await secs(0.5)
	set_stage(2)
	Net.leave()             # simulated crash
	await secs(1.5)
	var err := Net.join("127.0.0.1", "Client%d" % index)
	check("join() again", err == OK)
	await secs(20.0)        # the rejoin reloads the scene long before this
	check("rejoin reloaded the game", false)
	return -1

func _client_rejoined() -> int:
	var exp: Dictionary = Game.get_meta("rejoin_expect", {})
	check("back in the game", Net.in_game and Run.active)
	check("same run seed", Run.seed_value == int(exp.get("seed", -1)))
	check("same map", Run.map_index == int(exp.get("map", -1)))
	check("round restored", Run.round >= int(exp.get("round", 99)), "round %d" % Run.round)
	check("upgrades restored", Run.offer_log.size() >= int(exp.get("offers", 99)), "%d" % Run.offer_log.size())
	var ok := await wait_until(func(): return director().state in ["fighting", "breather", "upgrade"], 10.0)
	check("director state caught up", ok, director().state)
	return failures
