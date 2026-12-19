extends Node
## 1.7.0 MEGABOSS 3: XAL'THUUN in THE SUNKEN SANCTUM.
## godot --headless res://scenes/main.tscn -- --autotest --suite=megaboss3 --map=res://scripts/maps/sunken_sanctum.gd --no-rounds
var main: Node
var p: Player
var failures := 0
var defeated := 0
var hurt_by := {}

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[megaboss3] " + label + ("  (" + detail + ")" if detail != "" else ""))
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

func _hit(e: Node, amount: float) -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver", "premultiplied": true})

func _wait_for(cond: Callable, limit: float, hold := Vector3.INF) -> float:
	var t := 0.0
	while t < limit:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		_keep_alive()
		if hold != Vector3.INF:
			p.global_position = hold
			p.velocity = Vector3.ZERO
		if cond.call():
			return t
	return -1.0

func run() -> int:
	p = Game.player
	var d: Node = main.director
	d.paused_by_test = true
	Game.god_mode = false
	Events.boss_defeated.connect(func(_b): defeated += 1)
	Events.player_damaged_from.connect(func(_a, _f, src): hurt_by[src] = int(hurt_by.get(src, 0)) + 1)
	await _frames(20)
	Run.boss_stage = true
	Run.round = 74
	_check("round 75 arena is THE SUNKEN SANCTUM", Run.current_map_path().ends_with("sunken_sanctum.gd"))
	d.start_round(75)
	_check("round 75 = XAL'THUUN alone", d.queue.size() == 1 and d.queue[0]["id"] == "xalthuun")
	d._spawn_next()
	d.queue.clear()
	await _frames(5)
	var t: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "xalthuun":
			t = e
	_check("XAL'THUUN spawns", t != null and t.is_boss)
	if t == null:
		return failures
	_check("a body of 26 segments + tail", t._segs.size() == 26 and t._tail != null)
	var w := await _wait_for(func(): return t.state != "intro", 9.0)
	_check("rises (intro) then hunts", w > 4.0)
	await _frames(240)
	var span := 0.0
	for i in range(1, t._pts.size()):
		span += t._pts[i].distance_to(t._pts[i - 1])
	_check("the body trails behind the head (colossal length)", span > 40.0, "%.0f m" % span)
	# it attacks: lunge + spit + coil + body contact
	var seen := {}
	var tt := 0.0
	while tt < 40.0 and not (seen.has("lunge") and seen.has("spit_wind") and seen.has("coil")):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		seen[t.state] = true
		_keep_alive()
	_check("phase 1 attacks: lunge, venom spit, coil", seen.has("lunge") and seen.has("spit_wind") and seen.has("coil"), str(seen.keys()))
	_check("its attacks hurt the player", hurt_by.has("xalthuun") or hurt_by.has("projectile"), str(hurt_by))
	# capture the altars
	var alts: Array = Game.map.altars
	for k in 3:
		w = await _wait_for(func(): return t.altar_prog[k] >= 1.0 or t.state in ["bound"], 12.0, alts[k] + Vector3.UP * 1.2)
		if t.state == "bound":
			break
	_check("standing on the 3 altars lights them", t.altar_prog.all(func(v): return v >= 1.0) or t.state == "bound", str(t.altar_prog))
	p.global_position = Vector3(0, 0.1, 40)
	w = await _wait_for(func(): return t.state == "bound", 15.0)
	_check("all altars lit -> XAL'THUUN is BOUND", w >= 0.0, t.state)
	w = await _wait_for(func(): return not _parts("xal_gem").is_empty(), 3.0)
	_check("the crown gem opens", w >= 0.0)
	if w >= 0.0:
		var g: Node = _parts("xal_gem")[0]
		var hp0: float = t.hp
		_hit(g, 25.0)
		_check("gem damage hurts the god", absf((hp0 - t.hp) - 25.0) < 0.6)
		_check("the head lies near the ground while bound", t.global_position.y < 6.0, "%.1f" % t.global_position.y)
	w = await _wait_for(func(): return t.state == "break_free", 13.0)
	_check("it breaks free after the window, altars reset", w >= 0.0 and t.altar_prog.all(func(v): return v < 0.01))
	# phase 2
	t.hp = t.max_hp * 0.61
	t.apply_part_damage(null, t.max_hp * 0.02, {})
	w = await _wait_for(func(): return t.phase == 2, 3.0)
	_check("60% -> PHASE 2", w >= 0.0)
	w = await _wait_for(func(): return _parts("xal_scale").size() == 6, 6.0)
	_check("6 scale cores ride on its body", w >= 0.0, "%d" % _parts("xal_scale").size())
	if w >= 0.0:
		var sc: Node = _parts("xal_scale")[0]
		await _frames(30)
		var seg_d: float = INF
		for s in t._segs:
			seg_d = minf(seg_d, (s.global_transform * Vector3(0, 3.0, 2.2)).distance_to(sc.global_position + Vector3.UP * 1.5))
		_check("scale cores move with the body", seg_d < 1.0, "%.2f" % seg_d)
		for s in _parts("xal_scale"):
			_hit(s, 99999.0)
	w = await _wait_for(func(): return t.state == "stunned", 3.0)
	_check("all scales broken -> stunned, gem open", w >= 0.0)
	await _frames(5)
	if not _parts("xal_gem").is_empty():
		_hit(_parts("xal_gem")[0], t.hp - t.max_hp * 0.25 + 1.0)
	w = await _wait_for(func(): return t.phase == 3, 3.0)
	_check("25% -> PHASE 3 (THE ECLIPSE)", w >= 0.0, "hp %.0f" % t.hp)
	await _wait_for(func(): return t._eclipse > 0.6, 8.0)
	_check("the sky goes dark", Game.map._env.ambient_light_energy < 0.4, "%.2f" % Game.map._env.ambient_light_energy)
	seen.clear()
	await _wait_for(func(): return t.state == "chase", 5.0)
	tt = 0.0
	while tt < 15.0 and not seen.has("rain"):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		_keep_alive()
		if t.strikes.any(func(s): return s[4] == "rain"):
			seen["rain"] = true
	_check("venom rain in phase 3", seen.has("rain"))
	for k in 3:
		await _wait_for(func(): return t.altar_prog[k] >= 1.0 or t.state == "bound", 8.0, alts[k] + Vector3.UP * 1.2)
	p.global_position = Vector3(0, 0.1, 40)
	w = await _wait_for(func(): return not _parts("xal_gem").is_empty(), 15.0)
	_check("phase 3: altars bind it again (faster)", w >= 0.0)
	var d0 := defeated
	if w >= 0.0:
		var gg: Node = _parts("xal_gem")[0]
		_hit(gg, 9999999.0)
	await _frames(10)
	_check("XAL'THUUN dies, parts gone (%d %s %s)" % [defeated - d0, is_instance_valid(t), str(get_tree().get_nodes_in_group("enemy").map(func(e): return e.enemy_id))], defeated == d0 + 1 and not is_instance_valid(t)
		and get_tree().get_nodes_in_group("enemy").filter(func(e): return str(e.enemy_id).begins_with("xal")).is_empty())
	return failures
