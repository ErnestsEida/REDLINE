extends Node
## UPGRADES suite (0.6.0): tiers, rarity odds, every card applies, procs, crits, reroll.
##   --suite=upgrades --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node3D
var failures := 0
var checks := 0

func _check(label: String, ok: bool, detail := "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + "[upgrades] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _spawn(pos: Vector3, hp := 9999.0) -> Node:
	var e: Node = main.spawn_enemy(main.HUSK, pos, [])
	await _frames(3)
	e.set_physics_process(false)
	e.max_hp = hp
	e.hp = hp
	return e

func _cleanup() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die({"source": "test"})
	await _frames(3)

func _shoot(e: Node, amount: float) -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver"})

func run() -> int:
	var p: Player = main.player
	Game.god_mode = true
	p.global_position = Vector3(-20, 0.1, 25)
	await _frames(20)

	# ---------------- definitions
	var defs := Upgrades.all_defs()
	var bad_desc := []
	var tiers := {"common": 0, "rare": 0, "epic": 0, "legendary": 0}
	for id in Upgrades.DEFS:
		var d: Dictionary = Upgrades.DEFS[id]
		if d.get("tiered", false):
			for t in 4:
				var txt: String = Upgrades.def(id + "#" + str(t))["desc"]
				if txt.contains("%"+"s") or txt == "":
					bad_desc.append(id)
		elif tiers.has(d.get("rarity", "")):
			tiers[d["rarity"]] += 1
	_check("tiered descriptions fill in their values", bad_desc.is_empty(), str(bad_desc))
	_check("every fixed rarity has cards (rare/epic/legendary)", tiers["rare"] >= 8 and tiers["epic"] >= 6 and tiers["legendary"] >= 4, str(tiers))
	_check("rarity of a tiered offer follows its tier", Upgrades.rarity_of("damage#3") == "legendary" and Upgrades.rarity_of("damage#0") == "common")

	# ---------------- odds climb with rounds and luck
	var r0 := Run.round
	var share := func(n: int) -> float:
		var w: Array = Upgrades.tier_weights(n)
		return (w[2] + w[3]) / (w[0] + w[1] + w[2] + w[3])
	var s1: float = share.call(1)
	var s40: float = share.call(40)
	_check("epic+legendary odds grow with rounds", s40 > s1 * 2.5, "%.2f -> %.2f" % [s1, s40])
	Tuning.luck = 1.0
	var s1l: float = share.call(1)
	Tuning.luck = 0.0
	_check("luck raises rare odds", s1l > s1 * 1.3, "%.2f -> %.2f" % [s1, s1l])
	var counts := {"common": 0, "rare": 0, "epic": 0, "legendary": 0, "weapon": 0}
	Run.round = 45
	for i in 200:
		for o in Upgrades.roll(p, 3):
			counts[Upgrades.rarity_of(o)] += 1
	Run.round = r0
	_check("late rolls include legendaries", counts["legendary"] > 10 and counts["epic"] > 30, str(counts))
	var distinct_ok := true
	for i in 100:
		var r: Array = Upgrades.roll(p, 3)
		var bases := {}
		for o in r:
			bases[Upgrades.base_id(o)] = true
		if r.size() != 3 or bases.size() != 3:
			distinct_ok = false
	_check("always 3 offers with distinct cards", distinct_ok)

	# ---------------- every card applies at every tier without breaking anything
	var applied := 0
	for id in defs:
		if defs[id].get("tiered", false):
			for t in 4:
				Upgrades.apply(id + "#" + str(t), p)
				applied += 1
		elif not defs[id].has("weapon"):
			Upgrades.apply(id, p)
			applied += 1
	await _frames(10)
	_check("every card applies (%d)" % applied, applied > 80 and Tuning.max_hp > 100.0 and Run.damage_base > 2.0 and not p.dead,
		"dmg %.2f hp %.0f" % [Run.damage_base, Tuning.max_hp])
	_check("HUD lists owned upgrades grouped", main.hud._up_row.get_child_count() > 30 and main.hud._up_rows >= 2, "%d icons %d rows" % [main.hud._up_row.get_child_count(), main.hud._up_rows])

	# reset to a clean stat sheet for the proc checks
	Tuning.reset()
	Run.upgrade_stacks.clear()
	Run.upgrade_power.clear()
	Run.upgrades_taken.clear()
	Run.damage_base = 1.0
	await _frames(3)

	# ---------------- crits
	Tuning.crit_chance = 1.0
	var e1: Node = await _spawn(Vector3(-20, 0.1, 18))
	var hp1: float = e1.hp
	var crit_seen := [false]
	var cb := func(_e, info):
		if info.get("crit", false):
			crit_seen[0] = true
	Events.enemy_hit.connect(cb)
	_shoot(e1, 1.0)
	Events.enemy_hit.disconnect(cb)
	_check("crit doubles damage and flags the hit", absf((hp1 - e1.hp) - 2.0) < 0.01 and crit_seen[0], "%.2f" % (hp1 - e1.hp))
	Tuning.crit_chance = 0.0
	await _cleanup()

	# ---------------- executioner
	Run.upgrade_stacks["executioner"] = 1
	var e2: Node = await _spawn(Vector3(-20, 0.1, 18), 10.0)
	e2.hp = 1.6
	_shoot(e2, 0.2)
	await _frames(3)
	_check("Executioner kills low-health enemies outright", not is_instance_valid(e2) or e2.dead)
	Run.upgrade_stacks.erase("executioner")
	await _cleanup()

	# ---------------- gasoline + overkill + warcry on kill
	Run.upgrade_stacks["gasoline"] = 2
	Run.upgrade_stacks["warcry"] = 1
	var victim: Node = await _spawn(Vector3(-20, 0.1, 18), 1.0)
	var near: Node = await _spawn(Vector3(-18.5, 0.1, 18))
	var nhp: float = near.hp
	_shoot(victim, 5.0)
	await _frames(3)
	_check("Gasoline: kills explode into neighbours", near.hp < nhp, "%.1f -> %.1f" % [nhp, near.hp])
	await _frames(2)
	_check("Warcry: kills raise damage temporarily", Run.proc_damage_mult > 1.0, "%.2f" % Run.proc_damage_mult)
	Run.upgrade_stacks.erase("gasoline")
	Run.upgrade_stacks.erase("warcry")
	await _cleanup()

	# ---------------- arc coil / hydra (forced high stacks)
	Run.upgrade_stacks["hydra"] = 5   # 100% chance
	var a: Node = await _spawn(Vector3(-20, 0.1, 18))
	var b: Node = await _spawn(Vector3(-17, 0.1, 18))
	var bhp: float = b.hp
	_shoot(a, 1.0)
	await _frames(3)
	_check("Hydra Rounds strikes another enemy", b.hp < bhp)
	Run.upgrade_stacks.erase("hydra")
	await _cleanup()

	# ---------------- orbiting blades
	Run.upgrade_stacks["orbit"] = 2
	p.global_position = Vector3(-20, 0.1, 25)
	var o: Node = await _spawn(Vector3(-17.3, 0.1, 25))
	var ohp: float = o.hp
	await _secs(1.5)
	_check("Orbiting Blades: 3 blades spawn", main.procs._blades.size() == 3)
	_check("Orbiting Blades hurt enemies they touch", o.hp < ohp, "%.1f -> %.1f" % [ohp, o.hp])
	Run.upgrade_stacks.erase("orbit")
	await _frames(3)
	_check("blades removed without the card", main.procs._blades.is_empty())
	await _cleanup()

	# ---------------- wrath of heaven
	var s: Node = await _spawn(Vector3(-20, 0.1, 15))
	var shp: float = s.hp
	Run.upgrade_stacks["skyfury"] = 1
	main.procs._sky_t = 0.0
	await _frames(5)
	_check("Wrath of Heaven strikes an enemy", s.hp < shp)
	Run.upgrade_stacks.erase("skyfury")
	await _cleanup()

	# ---------------- reroll
	var us: Node = main.UPGRADE_SCREEN.new() if "UPGRADE_SCREEN" in main else preload("res://scripts/run/upgrade_screen.gd").new()
	us.offers = Upgrades.roll(p, 3)
	us.player = p
	get_tree().current_scene.add_child(us)
	await get_tree().process_frame
	var before: Array = us.offers.duplicate()
	var changed := false
	for i in 1:
		us.reroll()
		if us.offers != before:
			changed = true
	_check("reroll gives new offers and uses up the free reroll", changed and us._rerolls_left == 0 and us._reroll_btn.disabled)
	us.pick(0)
	await _frames(3)
	_check("pick after reroll closes the screen", not get_tree().paused)

	Tuning.reset()
	Run.upgrade_stacks.clear()
	Run.upgrade_power.clear()
	Run.upgrades_taken.clear()
	Run.damage_base = 1.0
	print("==== UPGRADES: %d checks, %d failed ====" % [checks, failures])
	return failures
