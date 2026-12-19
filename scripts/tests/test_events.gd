extends Node
## EVENTS suite (0.5.0): random map rotation + round 16+ map events.
##   --suite=events --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[events] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _spawn(pos: Vector3) -> Node:
	var e: Node = main.spawn_enemy(main.HUSK, pos, [])
	await _frames(3)
	e.set_physics_process(false)
	e.max_hp = 9999.0
	e.hp = 9999.0
	return e

func run() -> int:
	# ---------------- map rotation
	var maps := Run.map_paths()
	_check("10 maps available (1.3)", maps.size() == 10, str(maps.size()))
	var seed0 := Run.seed_value
	var orders := {}
	var all_ok := true
	var no_repeat := true
	for sd in [11, 222, 3333, 44444, 555555, 6666666]:
		Run.seed_value = sd
		var prev_last = null
		for l in 4:
			var o: Array = Run.map_order(l)
			var sorted := o.duplicate()
			sorted.sort()
			var ref := maps.duplicate()
			ref.sort()
			if sorted != ref:
				all_ok = false
			if prev_last != null and o[0] == prev_last:
				no_repeat = false
			prev_last = o[-1]
			if l == 0:
				orders[str(o)] = true
	_check("every loop visits each map exactly once", all_ok)
	_check("a new loop never starts on the map the last one ended on", no_repeat)
	_check("different seeds give different map orders", orders.size() >= 3, "%d distinct" % orders.size())
	Run.seed_value = 777
	_check("map order is deterministic per seed", Run.map_order(0) == Run.map_order(0) and Run.map_order(2) == Run.map_order(2))
	Run.seed_value = seed0

	# ---------------- event rolls
	_check("no events before round 16", MapEvents.events_for_round(15).is_empty() and MapEvents.events_for_round(1).is_empty())
	_check("one event from round 16", MapEvents.events_for_round(16).size() == 1)
	var e26 := MapEvents.events_for_round(26)
	_check("two different events from round 26", e26.size() == 2 and e26[0] != e26[1], str(e26))
	_check("event roll deterministic", MapEvents.events_for_round(20) == MapEvents.events_for_round(20))
	var seen := {}
	for n in range(16, 120):
		for e in MapEvents.events_for_round(n):
			seen[e] = true
	_check("all %d events show up over rounds 16-119" % MapEvents.ALL.size(), seen.size() == MapEvents.ALL.size(), str(seen.keys()))
	# 1.3 stages
	var mild_ok := true
	for n in range(16, 21):
		for e in MapEvents.events_for_round(n):
			mild_ok = mild_ok and e in MapEvents.MILD
	_check("stage I (16-20) only rolls mild events", mild_ok)
	_check("stages: 16=I 21=II 26=III 31=IV", MapEvents.stage_for_round(16) == 1 and MapEvents.stage_for_round(21) == 2
		and MapEvents.stage_for_round(26) == 3 and MapEvents.stage_for_round(31) == 4)
	var e31 := MapEvents.events_for_round(31)
	var harsh_ok := e31.size() == 3
	var has_harsh := false
	for e in e31:
		has_harsh = has_harsh or e in MapEvents.HARSH
	_check("stage IV: three events incl. a harsh one", harsh_ok and has_harsh, str(e31))

	var me: MapEvents = main.map_events
	_check("main has a MapEvents node", me != null)
	var p: Player = main.player
	Game.god_mode = false
	p.global_position = Vector3(-20, 0.1, 25)
	await _frames(20)

	# ---------------- low gravity / blood moon apply + restore
	var g0 := Tuning.gravity
	var sp0 := Tuning.enemy_speed_mult
	var kh0 := Tuning.kill_heal
	me.start("low_gravity")
	me.start("blood_moon")
	_check("LOW GRAVITY lowers gravity", Tuning.gravity < g0 * 0.6, "%.1f" % Tuning.gravity)
	_check("BLOOD MOON: faster enemies + double kill heal", Tuning.enemy_speed_mult > sp0 * 1.1 and Tuning.kill_heal == kh0 * 2.0)
	_check("event label shows on the HUD", me._label.text.contains("LOW GRAVITY") and me._label.text.contains("BLOOD MOON"), me._label.text)
	Events.round_cleared.emit(16)
	_check("round clear restores gravity / speed / heal", Tuning.gravity == g0 and Tuning.enemy_speed_mult == sp0 and Tuning.kill_heal == kh0)
	_check("round clear ends events", me.active.is_empty() and me._label.text == "")

	# ---------------- rockfall hits player + enemies
	var husk: Node = await _spawn(Vector3(-17, 0.1, 25))
	me.start("rockfall")
	me._rock_t = 999.0     # no random rocks: drop one on purpose
	p.hp = 100.0
	var hp0 := p.hp
	var ehp0: float = husk.hp
	me._spawn_rock(Vector3(-19, 0.0, 25))
	await _secs(1.4)
	_check("falling rock hurts the player", p.hp < hp0, "%.0f -> %.0f" % [hp0, p.hp])
	_check("falling rock hurts enemies", husk.hp < ehp0, "%.0f -> %.0f" % [ehp0, husk.hp])
	_check("rock cleaned up", me._rocks.is_empty())
	me.stop_all()

	# ---------------- enchanting rays buff
	var dm0 := Tuning.player_damage_mult
	me.start("rays")
	var bc := Vector3(-20, 0.1, 25)
	for bm in me._beams:
		bm["pin"] = Vector2(bc.x, bc.z)
	p.global_position = bc
	await _frames(10)
	_check("standing in an enchanting ray = 1.5x damage", absf(Tuning.player_damage_mult - dm0 * 1.5) < 0.001, "%.2f" % Tuning.player_damage_mult)
	me.stop_all()
	_check("leaving the event restores damage mult", absf(Tuning.player_damage_mult - dm0) < 0.001)

	# ---------------- hellfire burns
	var husk2: Node = await _spawn(Vector3(bc.x + 1.0, 0.1, bc.z))
	me.start("hellfire")
	for bm in me._beams:
		bm["pin"] = Vector2(bc.x, bc.z)
	p.hp = 100.0
	var e2: float = husk2.hp
	p.global_position = Vector3(bc.x, 0.1, bc.z)
	await _secs(1.0)
	_check("hellfire beam burns the player", p.hp < 100.0, "%.0f" % p.hp)
	_check("hellfire beam burns enemies", husk2.hp < e2)
	me.stop_all()
	_check("beams removed", me._beams.is_empty())

	# ---------------- round start rolls events at 16+
	Events.round_started.emit(15)
	_check("round 15 start: no event", me.active.is_empty())
	Events.round_started.emit(26)
	_check("round 26 start: two events", me.active.size() == 2, str(me.active))
	Events.round_cleared.emit(26)

	# ---------------- 1.3 new events
	me.level = 2
	var ws := Tuning.walk_speed
	var es := Tuning.enemy_speed_mult
	me.start("frenzy")
	_check("FRENZY: players and enemies faster", Tuning.walk_speed > ws * 1.2 and Tuning.enemy_speed_mult > es * 1.2)
	me.start("elite_surge")
	var all_elite := true
	for i in 20:
		all_elite = all_elite and not Elites.roll(16, 0).is_empty()
	_check("ELITE SURGE: every roll is an elite", all_elite)
	me.start("minefield")
	_check("MINEFIELD: mines placed", me._mines.size() >= 8, str(me._mines.size()))
	me.start("blackout")
	_check("BLACKOUT: flashlight on", me._flashlight != null)
	me.stop_all()
	_check("stop restores speed + elites + removes mines/flashlight", Tuning.walk_speed == ws and Tuning.enemy_speed_mult == es
		and not Run.event_elite_surge and me._mines.is_empty() and me._flashlight == null)
	# acid rain: out in the open hurts
	Game.god_mode = false
	p.global_position = Vector3(-20, 0.1, 25)
	p.hp = Tuning.max_hp
	await get_tree().create_timer(0.2).timeout
	var open_sky: bool = not me._covered(p.global_position + Vector3.UP * 1.7)
	me.start("acid_rain")
	await get_tree().create_timer(2.3).timeout
	_check("ACID RAIN hurts a player out in the open", (not open_sky) or p.hp < Tuning.max_hp, "open %s hp %.0f" % [open_sky, p.hp])
	me.stop_all()
	# quake: grounded player gets hit
	p.hp = Tuning.max_hp
	me.start("quake")
	me._quake_t = 0.05
	await get_tree().create_timer(0.3).timeout
	_check("QUAKE hits a grounded player", p.hp < Tuning.max_hp, "%.0f" % p.hp)
	me.stop_all()
	Game.god_mode = true
	print("==== EVENTS: %d checks, %d failed ====" % [checks, failures])
	return failures
