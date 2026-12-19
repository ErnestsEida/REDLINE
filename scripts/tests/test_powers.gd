extends Node
## POWERS suite (1.0 stage 1): character powers, pick screen, growth cards, turret cap, co-op hp.
##   --suite=powers --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[powers] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _spawn(pos: Vector3, hp := 9999.0, frozen := true) -> Node:
	var e: Node = main.spawn_enemy(main.HUSK, pos, [])
	await _frames(3)
	if frozen:
		e.set_physics_process(false)
	e.max_hp = hp
	e.hp = hp
	return e

func _cleanup() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die({"source": "test"})
	await _frames(3)

func _fire(id: String) -> bool:
	var pw: Powers = main.powers
	Run.power = id
	pw.charge = pw.cost()
	return pw.activate()

func _stop() -> void:
	var pw: Powers = main.powers
	if pw.active_t > 0.0:
		pw._end()
	await _frames(2)

func run() -> int:
	var p: Player = main.player
	var pw: Powers = main.powers
	Game.god_mode = false
	p.global_position = Vector3(-20, 0.1, 25)
	await _frames(20)
	_check("main has a Powers node", pw != null)
	_check("7 powers defined", Powers.ORDER.size() >= 7 and Powers.DEFS.size() == Powers.ORDER.size())
	_check("'power' input action exists (V)", InputMap.has_action("power"))

	# pick screen
	var pick: Node = load("res://scripts/run/power_pick.gd").new()
	pick.powers = pw
	main.add_child(pick)
	await _frames(2)
	pick.pick(2)
	await _frames(2)
	_check("pick screen sets Run.power", Run.power == "chronosphere", Run.power)
	_check("pick screen closes + unpauses", not is_instance_valid(pick) and not get_tree().paused)
	_check("solo: nobody left to choose", pw.waiting_count() == 0)

	# charging
	var dir = main.director
	var old_state: String = dir.state
	dir.paused_by_test = true
	dir.state = "fighting"
	Run.power = "rapidshot"
	pw.charge = 0.0
	var e: Node = await _spawn(Vector3(-20, 0.1, 18))
	for i in 10:
		e.take_damage({"amount": 1.0, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})
	await _frames(2)
	_check("dealing damage charges the power", pw.charge > 5.0, "%.1f" % pw.charge)
	var c1 := pw.charge
	p.take_damage(10.0, Vector3.ZERO, "test")
	_check("taking damage charges the power", pw.charge > c1, "%.1f -> %.1f" % [c1, pw.charge])
	p.hp = Tuning.max_hp
	_check("not ready before full", not pw.activate())
	await _cleanup()

	# gigantism
	var mh := Tuning.max_hp
	_check("GIGANTISM activates", _fire("gigantism"))
	_check("giant: x3 max health", is_equal_approx(Tuning.max_hp, mh * 3.0), "%.0f" % Tuning.max_hp)
	_check("giant: takes 60% less damage", is_equal_approx(Run.power_incoming, 0.4))
	_check("player.power synced field set", p.power == "gigantism")
	var hp0 := p.hp
	p._invuln = 0.0
	p.take_damage(10.0, Vector3.ZERO, "test")
	_check("giant: hit reduced", hp0 - p.hp < 10.0 * Tuning.enemy_damage_mult * 0.5, "%.1f" % (hp0 - p.hp))
	await get_tree().create_timer(0.8).timeout
	_check("giant: camera raised", p.eye_bonus > 1.0, "%.2f" % p.eye_bonus)
	await _stop()
	_check("giant: max health restored", is_equal_approx(Tuning.max_hp, mh), "%.0f" % Tuning.max_hp)
	_check("giant: hp clamped to max", p.hp <= Tuning.max_hp)
	_check("power cleared after end", p.power == "" and Run.power_incoming == 1.0)

	# rapidshot
	var fr := Tuning.fire_rate_mult
	_fire("rapidshot")
	_check("RAPIDSHOT: x2.5 fire rate", is_equal_approx(Tuning.fire_rate_mult, fr * 2.5))
	await _frames(2)
	_check("RAPIDSHOT: damage bonus in player_damage_mult", Run.power_damage_mult > 1.0)
	await _stop()
	_check("RAPIDSHOT: fire rate restored", is_equal_approx(Tuning.fire_rate_mult, fr))

	# chronosphere
	_fire("chronosphere")
	await _frames(2)
	_check("CHRONO: time slowed inside the dome", Powers.time_factor(p.global_position + Vector3(5, 0, 0)) < 0.5)
	_check("CHRONO: normal time outside", Powers.time_factor(p.global_position + Vector3(40, 0, 0)) == 1.0)
	var e2: Node = await _spawn(p.global_position + Vector3(0, 0, -8), 9999.0, false)
	await _frames(30)
	_check("CHRONO: enemy runs on slowed time", is_equal_approx(e2._time_f, Powers.CHRONO_FACTOR), "%.2f" % e2._time_f)
	await _stop()
	await _cleanup()

	# hellfire
	var e3: Node = await _spawn(p.global_position + Vector3(0, 0, -4))
	_fire("hellfire")
	await get_tree().create_timer(0.8).timeout
	_check("HELLFIRE: burns enemies nearby", e3.hp < 9999.0, "%.1f" % e3.hp)
	await _stop()
	await _cleanup()

	# berserker
	_fire("berserker")
	_check("BERSERKER: x4 melee", Run.power_melee == 4.0)
	_check("BERSERKER: 50% less damage", is_equal_approx(Run.power_incoming, 0.5))
	await _stop()
	_check("BERSERKER: melee restored", Run.power_melee == 1.0)

	# spectre
	var e4: Node = await _spawn(p.global_position + Vector3(0, 0, -12), 9999.0, false)
	await _frames(10)
	_fire("spectre")
	var start: Vector3 = e4.global_position
	await get_tree().create_timer(1.0).timeout
	_check("SPECTRE: enemies lose track of you", e4.global_position.distance_to(start) < 1.0, "%.2f m" % e4.global_position.distance_to(start))
	_check("SPECTRE: x1.75 damage", is_equal_approx(Run.power_damage_mult, 1.75))
	await _stop()
	await _cleanup()

	# stormcaller
	var g := Tuning.gravity
	var e5: Node = await _spawn(p.global_position + Vector3(6, 0, -6))
	_fire("stormcaller")
	_check("STORM: low gravity", Tuning.gravity < g)
	await get_tree().create_timer(1.0).timeout
	_check("STORM: lightning hits enemies within 25 m", e5.hp < 9999.0, "%.1f" % e5.hp)
	await _stop()
	_check("STORM: gravity restored", is_equal_approx(Tuning.gravity, g))
	await _cleanup()

	# powers end on their own
	_fire("rapidshot")
	pw.active_t = 0.05
	await _frames(20)
	_check("power ends when its time runs out", pw.active_t <= 0.0 and p.power == "")
	dir.state = old_state

	# 1.1 enemy markers: the last 5 enemies are marked
	var mk: Node = main.hud.find_child("EnemyMarkers", true, false)
	_check("HUD has enemy markers", mk != null)
	dir.queue.clear()
	dir.state = "fighting"
	var m1: Node = await _spawn(p.global_position + Vector3(0, 0, -20))
	var m2: Node = await _spawn(p.global_position + Vector3(0, 0, 20))
	await _frames(5)
	_check("markers show when <= 5 enemies are left", mk != null and mk._active())
	for k in 6:
		await _spawn(p.global_position + Vector3(k * 2 - 6, 0, -30))
	await _frames(3)
	_check("no markers while more than 5 are left", mk != null and not mk._active())
	await _cleanup()
	dir.state = old_state
	# 1.1 loadout: revolver only, MARKSMAN, no PIERCER
	var w: Node = p.weapons
	_check("start with the revolver only (no shotgun)", w.is_unlocked("revolver") and not w.is_unlocked("shotgun"))
	_check("revolver variants: MARKSMAN (+ SHARPSHOOTER card), no PIERCER", not ("PIERCER" in w.weapons[0].variant_names) and w.weapons[0].variant_names[0] == "MARKSMAN")
	_check("shotgun is an unlock card", Upgrades.all_defs().has("unlock_shotgun"))
	# balance hooks
	_check("turret cap solo = 1", dir.turret_cap() == 1)
	dir.apply_round_scaling(10)
	var solo_hp := Tuning.enemy_hp_mult
	_check("round scaling still works", solo_hp > 1.0)
	return failures
