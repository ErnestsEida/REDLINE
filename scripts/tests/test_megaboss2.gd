extends Node
## 1.7.0 MEGABOSS 2: SERAPH-9 in THE HALO.
## godot --headless res://scenes/main.tscn -- --autotest --suite=megaboss2 --map=res://scripts/maps/the_halo.gd --no-rounds
var main: Node
var p: Player
var failures := 0
var defeated := 0
var hurt_by := {}

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[megaboss2] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _keep_alive() -> void:
	p.hp = Tuning.max_hp
	p.hard_damage = 0.0
	p.dead = false

func _parts(kind: String) -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(e): return e.enemy_id == kind and not e.dead)

func _hit(e: Node, amount: float, source := "revolver") -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": source, "premultiplied": true})

func _wait_for(cond: Callable, limit: float) -> float:
	var t := 0.0
	while t < limit:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		_keep_alive()
		if cond.call():
			return t
	return -1.0

## Spawn a torpedo next to the player and parry it straight at the angel.
func _parry_torpedo(t: Node) -> void:
	var from := p.global_position + Vector3(0, 1.5, -2.0)
	var tp: Node = EnemyNet.projectile({"velocity": Vector3(0, 0, 1) * 10.0, "damage": 1.0, "radius": 0.9,
		"color": Color(1, 0.75, 0.25), "position": from, "target_peer": 1}, t.TORPEDO)
	await _frames(2)
	tp.reflect((t.chest_point() - from).normalized())

func run() -> int:
	p = Game.player
	var d: Node = main.director
	d.paused_by_test = true
	Game.god_mode = false
	Events.boss_defeated.connect(func(_b): defeated += 1)
	Events.player_damaged_from.connect(func(_a, _f, src): hurt_by[src] = int(hurt_by.get(src, 0)) + 1)
	await _frames(20)
	# run flow
	var saved := [Run.map_index, Run.round, Run.boss_stage]
	Run.boss_stage = false
	Run.round = 49
	Run.advance_map_state()
	_check("portal after round 49 leads to THE HALO", Run.boss_stage and Run.current_map_path().ends_with("the_halo.gd"), Run.current_map_path())
	Run.map_index = saved[0]
	Run.round = saved[1]
	Run.boss_stage = saved[2]
	# spawn through the director like a real round 50
	Run.boss_stage = true
	Run.round = 49
	d.start_round(50)
	_check("round 50 = SERAPH-9 alone", d.queue.size() == 1 and d.queue[0]["id"] == "seraph")
	d._spawn_next()
	d.queue.clear()
	await _frames(5)
	var t: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "seraph":
			t = e
	_check("SERAPH-9 spawns", t != null and t.is_boss)
	if t == null:
		return failures
	_check("model loaded (wings, arms, plates)", t._wings.size() == 6 and t._arm_r != null and t._n.has("Plate4"))
	var w := await _wait_for(func(): return t.state != "intro", 8.0)
	_check("descends (intro) then fights", w > 3.0)
	var r := Vector2(t.global_position.x, t.global_position.z).length()
	_check("flies outside the platform, high up", r > 45.0 and t.global_position.y > 15.0, "r %.1f y %.1f" % [r, t.global_position.y])
	await _frames(5)
	_check("4 armour plates", _parts("seraph_plate").size() == 4)
	var pl0: Node = _parts("seraph_plate")[0]
	_hit(pl0, 9999.0)
	await _frames(2)
	_check("bullets don't break armour", _parts("seraph_plate").size() == 4)
	var hp0: float = t.hp
	await _parry_torpedo(t)
	w = await _wait_for(func(): return _parts("seraph_plate").size() == 3, 4.0)
	_check("a PARRIED torpedo homes in and breaks a plate", w >= 0.0, "%d left" % _parts("seraph_plate").size())
	_check("breaking a plate hurts it (6%)", absf((hp0 - t.hp) - t.max_hp * 0.06) < 1.0)
	_check("the broken plate disappears from the model", t._n.values().filter(func(n): return str(n.name).begins_with("Plate") and not n.visible).size() == 1)
	# it attacks: torpedoes + fans + lance rain
	var seen := {}
	var tt := 0.0
	while tt < 30.0 and not (seen.has("torps") and seen.has("fan") and seen.has("lance_wind")):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		seen[t.state] = true
		_keep_alive()
	_check("phase 1 attacks: torpedoes, blade fan, lance rain", seen.has("torps") and seen.has("fan") and seen.has("lance_wind"), str(seen.keys()))
	await _wait_for(func(): return hurt_by.has("projectile"), 20.0)
	_check("its torpedoes reach the player", hurt_by.has("projectile"), str(hurt_by))
	for e in _parts("seraph_plate"):
		_hit(e, 1.0, "parry")
	w = await _wait_for(func(): return t.phase == 2, 3.0)
	_check("all plates gone -> PHASE 2", w >= 0.0)
	w = await _wait_for(func(): return not _parts("seraph_core").is_empty(), 3.0)
	_check("the core is exposed", w >= 0.0)
	await _wait_for(func(): return t.state != "phase", 5.0)
	var core: Node = _parts("seraph_core")[0]
	var hp1: float = t.hp
	_hit(core, 50.0)
	_check("the core is shielded (bullets do nothing)", absf(t.hp - hp1) < 0.01 and t.core_shielded())
	_hit(core, 1.0, "parry")
	await _frames(2)
	_check("a parried torpedo cracks the shield", not t.core_shielded() and t.shield_t > 5.0)
	hp1 = t.hp
	_hit(core, 30.0)
	_check("then core damage hurts it", absf((hp1 - t.hp) - 30.0) < 0.6)
	seen.clear()
	tt = 0.0
	while tt < 25.0 and not (seen.has("orbital_wind") and seen.has("summon")):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		seen[t.state] = true
		_keep_alive()
	_check("phase 2 attacks: orbital strikes + drones", seen.has("orbital_wind") and seen.has("summon"), str(seen.keys()))
	if t.core_shielded():
		_hit(core, 1.0, "parry")
	_hit(core, t.hp - t.max_hp * 0.30 + 1.0)
	w = await _wait_for(func(): return t.phase == 3, 3.0)
	_check("30% -> PHASE 3 (FALLEN ANGEL)", w >= 0.0, "hp %.0f" % t.hp)
	w = await _wait_for(func(): return t._landed, 10.0)
	r = Vector2(t.global_position.x, t.global_position.z).length()
	_check("it drops to the rim", w >= 0.0 and r < 62.0 and t.global_position.y < 22.0, "r %.1f y %.1f" % [r, t.global_position.y])
	hp1 = t.hp
	_hit(core, 10.0)
	_check("phase 3: the core is always open", absf((hp1 - t.hp) - 10.0) < 0.6)
	seen.clear()
	tt = 0.0
	while tt < 30.0 and not (seen.has("stab_wind") and seen.has("sector_wind") and seen.has("stomp_wind")):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		seen[t.state] = true
		_keep_alive()
	_check("phase 3 attacks: lance stab, overload sectors, stomps", seen.has("stab_wind") and seen.has("sector_wind") and seen.has("stomp_wind"), str(seen.keys()))
	var d0 := defeated
	_hit(core, 999999.0)
	await _frames(10)
	_check("SERAPH-9 dies (boss_defeated), parts gone", defeated == d0 + 1 and not is_instance_valid(t)
		and get_tree().get_nodes_in_group("enemy").filter(func(e): return str(e.enemy_id).begins_with("seraph")).is_empty())
	return failures
