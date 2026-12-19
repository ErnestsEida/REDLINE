extends Node
## NAV ESCAPE suite (1.4): ground enemies that end up in a sunken area (metro track beds, Drowned City
## channels...) find their way out to a player standing above them.
##   --suite=nav_escape --map=res://scripts/maps/metro_terminal.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[nav_escape] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func run() -> int:
	var p: Player = main.player
	Game.god_mode = true
	main.director.paused_by_test = true
	await get_tree().create_timer(1.0).timeout
	var cases := [
		["husk in track bed, player on the middle platform", Vector3(-30, -1.2, -18), Vector3(-30, 0.1, 0)],
		["husk in track bed, player on the far platform", Vector3(20, -1.2, 18), Vector3(20, 0.1, 40)],
		["husk in track bed under the player", Vector3(-45, -1.2, -16), Vector3(-45, 0.1, -10)],
	]
	for c in cases:
		p.global_position = c[2]
		p.velocity = Vector3.ZERO
		var e: Node = main.spawn_enemy(EnemyRegistry.script_of("husk"), c[1], [])
		e.max_hp = 99999.0
		e.hp = 99999.0
		var ok := false
		var t := 0.0
		while t < 14.0:
			await get_tree().create_timer(0.25).timeout
			t += 0.25
			if not is_instance_valid(e):
				break
			p.global_position = c[2]
			if e.global_position.y > -0.3 and e.global_position.distance_to(p.global_position) < 6.0:
				ok = true
				break
		_check(c[0], ok, "%.1fs  at %s" % [t, str(e.global_position) if is_instance_valid(e) else "?"])
		if is_instance_valid(e):
			e.die({"source": "test"})
		await get_tree().create_timer(0.3).timeout
	Game.god_mode = false
	return failures
