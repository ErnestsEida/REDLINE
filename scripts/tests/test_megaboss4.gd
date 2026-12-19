extends Node
## 1.7.0 MEGABOSS 4: THE MAW in THE THROAT.
## godot --headless res://scenes/main.tscn -- --autotest --suite=megaboss4 --map=res://scripts/maps/the_throat.gd --no-rounds
var main: Node
var p: Player
var failures := 0
var defeated := 0
var hurt_by := {}

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[megaboss4] " + label + ("  (" + detail + ")" if detail != "" else ""))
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

func run() -> int:
	p = Game.player
	var d: Node = main.director
	d.paused_by_test = true
	Game.god_mode = false
	Events.boss_defeated.connect(func(_b): defeated += 1)
	Events.player_damaged_from.connect(func(_a, _f, src): hurt_by[src] = int(hurt_by.get(src, 0)) + 1)
	await _frames(20)
	Run.boss_stage = true
	Run.round = 99
	_check("round 100 arena is THE THROAT", Run.current_map_path().ends_with("the_throat.gd"))
	d.start_round(100)
	_check("round 100 = THE MAW alone", d.queue.size() == 1 and d.queue[0]["id"] == "maw")
	d._spawn_next()
	d.queue.clear()
	await _frames(5)
	var t: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "maw":
			t = e
	_check("THE MAW spawns", t != null and t.is_boss)
	if t == null:
		return failures
	var w := await _wait_for(func(): return t.state != "intro", 9.0)
	_check("rises (intro), floats high over the arena", w > 4.0 and t.global_position.y > 20.0, "y %.1f" % t.global_position.y)
	w = await _wait_for(func(): return _parts("maw_tendril").size() == 6, 4.0)
	_check("6 tendrils burst from the floor", w >= 0.0, "%d" % _parts("maw_tendril").size())
	var seen := {}
	var tt := 0.0
	while tt < 20.0 and not (seen.has("whip_wind") and hurt_by.has("maw")):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		seen[t.state] = true
		_keep_alive()
		p.global_position = _parts("maw_tendril")[0].global_position + Vector3(3, 0.1, 3) if not _parts("maw_tendril").is_empty() else p.global_position
	_check("tendrils whip at nearby players", seen.has("whip_wind") and hurt_by.has("maw"), str(hurt_by))
	var hp0: float = t.hp
	var y0: float = t.global_position.y
	var tens := _parts("maw_tendril")
	_hit(tens[0], 99999.0)
	_hit(tens[1], 99999.0)
	_check("the Maw itself takes no damage from tendrils", absf(t.hp - hp0) < 0.01)
	await _wait_for(func(): return false, 1.5)
	_check("2 tendrils down -> it sinks", t.global_position.y < y0 - 2.0, "%.1f -> %.1f" % [y0, t.global_position.y])
	for e in _parts("maw_tendril"):
		_hit(e, 99999.0)
	w = await _wait_for(func(): return not _parts("maw_eye").is_empty(), 3.0)
	_check("all tendrils gone -> the EYE opens", w >= 0.0)
	await _wait_for(func(): return t.global_position.y < 16.0, 6.0)
	_check("it comes down low", t.global_position.y < 16.0, "%.1f" % t.global_position.y)
	if not _parts("maw_eye").is_empty():
		hp0 = t.hp
		_hit(_parts("maw_eye")[0], 30.0)
		_check("eye damage hurts the Maw", absf((hp0 - t.hp) - 30.0) < 0.6)
	w = await _wait_for(func(): return _parts("maw_eye").is_empty() and _parts("maw_tendril").size() == 6, 14.0)
	_check("the eye closes and the tendrils grow back", w >= 0.0)
	# phase 2
	t.hp = t.max_hp * 0.61
	t.apply_part_damage(null, t.max_hp * 0.02, {})
	w = await _wait_for(func(): return t.phase == 2, 3.0)
	_check("60% -> PHASE 2 (ECHOES)", w >= 0.0)
	seen.clear()
	tt = 0.0
	while tt < 40.0 and not (seen.has(0) and seen.has(1) and seen.has(2)):
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		_keep_alive()
		if t.state == "echo_wind":
			seen[int(t._p.get("echo", -1))] = true
	_check("echoes of Abaddon, Seraph-9 and Xal'Thuun", seen.has(0) and seen.has(1) and seen.has(2), str(seen.keys()))
	w = await _wait_for(func(): return not _parts("maw_eye").is_empty(), 20.0)
	_check("the eye opens on a cycle", w >= 0.0)
	if w >= 0.0:
		hp0 = t.hp
		_hit(_parts("maw_eye")[0], 1.0, "parry")
		_check("a parried torpedo into the eye hits hard (5%)", hp0 - t.hp >= t.max_hp * 0.05 - 0.5, "%.1f" % (hp0 - t.hp))
		_hit(_parts("maw_eye")[0], t.hp - t.max_hp * 0.25 + 1.0)
	w = await _wait_for(func(): return t.phase == 3, 3.0)
	_check("25% -> PHASE 3 (SINGULARITY)", w >= 0.0, "hp %.0f" % t.hp)
	await _wait_for(func(): return t.state != "phase", 5.0)
	_check("phase 3: the eye stays open", not _parts("maw_eye").is_empty())
	p.global_position = Vector3(0, 0.1, 30)
	p.velocity = Vector3.ZERO
	await _wait_for(func(): return false, 2.0)
	var r := Vector2(p.global_position.x, p.global_position.z).length()
	_check("the singularity pulls players in", r < 28.0, "r %.1f" % r)
	hurt_by.clear()
	p.global_position = Vector3(0, 0.1, 2)
	await _wait_for(func(): return hurt_by.has("maw"), 2.0)
	_check("the centre burns", hurt_by.has("maw"))
	var d0 := defeated
	if not _parts("maw_eye").is_empty():
		_hit(_parts("maw_eye")[0], 9999999.0)
	await _frames(10)
	_check("THE MAW dies, parts gone", defeated == d0 + 1 and not is_instance_valid(t)
		and get_tree().get_nodes_in_group("enemy").filter(func(e): return str(e.enemy_id).begins_with("maw")).is_empty())
	return failures
