extends Node
## 1.5.0 bosses: every attack of each new boss gets used in a 30 s fight.
## godot --headless res://scenes/main.tscn -- --autotest --suite=bosses_new --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node
var failures := 0

const EXPECT := {
	"executioner": ["dash", "chop_windup", "guil_windup"],
	"pestilent": ["nade_windup", "stepping", "swing"],
	"colossus": ["stomping", "mortar_windup", "laser"],
	"devourer": ["burrow", "erupt_windup", "spit_windup"],
	"tempest": ["orbs", "field_windup", "dive"],
}

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[bosses_new] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func run() -> int:
	var p: Player = Game.player
	main.director.paused_by_test = true
	await get_tree().create_timer(0.5).timeout
	for id in EXPECT.keys().filter(func(k): return OS.get_environment("BOSS_ONLY") == "" or k == OS.get_environment("BOSS_ONLY")):
		var sp: Transform3D = Game.map.get_player_spawn()
		p.global_position = sp.origin
		p.velocity = Vector3.ZERO
		var pts: Array = Game.map.get_spawn_points()
		pts.sort_custom(func(a, b): return absf(a.distance_to(p.global_position) - 14.0) < absf(b.distance_to(p.global_position) - 14.0))
		var e: Node = main.spawn_enemy(load(EnemyRegistry.boss_by_id(id)["path"]), pts[0], [])
		var seen := {}
		var hurt := 0.0
		var t := 0.0
		var moving := 0.0
		while t < 34.0 and is_instance_valid(e):
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			if not seen.has("_last") or seen["_last"] != e.state:
				seen["_last"] = e.state
				if OS.get_environment("BOSS_TRACE") != "":
					print("  st %.2f %s dist %.1f" % [t, e.state, e.global_position.distance_to(p.global_position)])
			seen[e.state] = true
			if p.hp < Tuning.max_hp:
				hurt += Tuning.max_hp - p.hp
			p.hp = Tuning.max_hp
			p.hard_damage = 0.0
			p.dead = false
			# strafe a little so the player isn't a statue (keeps every attack honest)
			moving += 1.0 / Engine.physics_ticks_per_second
			p.global_position = sp.origin + Vector3(sin(moving * 0.7) * 4.0, 0, 0)
			if EXPECT[id].all(func(s): return seen.has(s)) and t > 16.0:
				break
		var missing: Array = EXPECT[id].filter(func(s): return not seen.has(s))
		_check(id + " uses all its attacks", missing.is_empty(), "missing %s, %.0fs, states %s" % [str(missing), t, str(seen.keys())])
		_check(id + " deals damage", hurt > 0.0, "%.0f dmg in %.0fs" % [hurt, t])
		if is_instance_valid(e):
			if id == "tempest":
				_check("tempest flies above the ground", e.global_position.y > sp.origin.y + 3.0, "y %.1f" % e.global_position.y)
			e.die({"source": "test"})
		for n in get_tree().get_nodes_in_group("enemy"):
			n.die({"source": "test"})
		await get_tree().create_timer(0.3).timeout
	return failures
