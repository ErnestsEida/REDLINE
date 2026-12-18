extends "res://scripts/tests/test_net_common.gd"
## Manual smoke test against a REAL dedicated server process (not part of net_test.sh's host/client pairs):
##   REDLINE_Server --headless -- --server --port=P   then   godot ... -- --autotest --suite=live_server --net-role=client --net-port=P
## The server must auto-start the run when we are READY.

func scenario(_st: int) -> int:
	check("in a run started by the dedicated server", Net.in_game and Run.active)
	check("lobby says dedicated", Net.lobby_options.get("dedicated", false))
	check("server is not a player", not Net.players.has(1))
	var ok := await wait_until(func(): return director().state in ["fighting", "breather"], 20.0)
	check("rounds are running", ok, director().state)
	await wait_until(func(): return director().state == "fighting", 20.0)
	ok = await wait_until(func(): return not live_enemies().is_empty(), 20.0)
	check("enemies replicated from the server", ok)
	return failures

func finish() -> void:
	Net.leave()
