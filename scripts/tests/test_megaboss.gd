extends Node
## 1.6.0 MEGABOSS: ABADDON in THE MAW. Run flow + the whole fight through its parts.
## godot --headless res://scenes/main.tscn -- --autotest --suite=megaboss --map=res://scripts/maps/the_maw.gd --no-rounds
var main: Node
var p: Player
var failures := 0
var defeated := 0

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[megaboss] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))

func _keep_alive() -> void:
	p.hp = Tuning.max_hp
	p.hard_damage = 0.0
	p.dead = false

func _parts(kind: String) -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(e): return e.enemy_id == "abaddon_" + kind and not e.dead)

func _hit(e: Node, amount: float) -> void:
	e.take_damage({"amount": amount, "point": e.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver", "premultiplied": true})

## Wait (keeping the player alive) until cond() or timeout; returns the time waited or -1.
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
	await _frames(20)
	# ------------------------------------------------------------ run flow (pure)
	_check("every 25th round is a megaboss round", Run.is_megaboss_round(25) and Run.is_megaboss_round(50) and not Run.is_megaboss_round(20) and not Run.is_megaboss_round(30))
	_check("no regular boss on round 25", EnemyRegistry.boss_for_round(25).is_empty())
	_check("megaboss for round 25 is ABADDON", EnemyRegistry.megaboss_for_round(25).get("id", "") == "abaddon")
	_check("boss cycle skips the megaboss rounds", EnemyRegistry.boss_for_round(30)["id"] == "high_priest"
		and EnemyRegistry.boss_for_round(60)["id"] == "tempest" and EnemyRegistry.boss_for_round(65)["id"] == "mirror"
		and EnemyRegistry.boss_for_round(50).is_empty(),
		"%s %s %s" % [EnemyRegistry.boss_for_round(30)["id"], EnemyRegistry.boss_for_round(60)["id"], EnemyRegistry.boss_for_round(65)["id"]])
	_check("4 megabosses on 25 / 50 / 75 / 100, each with its own arena", [25, 50, 75, 100].map(func(n): return EnemyRegistry.megaboss_for_round(n)["id"]) == ["abaddon", "seraph", "xalthuun", "maw"]
		and EnemyRegistry.megaboss_for_round(125)["id"] == "abaddon" and EnemyRegistry.MEGABOSSES.all(func(m): return ResourceLoader.exists(m["map"])))
	_check("ABADDON is never a regular / rotation boss", EnemyRegistry.boss_by_id("abaddon").is_empty())
	var saved := [Run.map_index, Run.loop, Run.round, Run.boss_stage]
	Run.map_index = 4
	Run.boss_stage = false
	Run.round = 24
	Run.advance_map_state()
	_check("portal after round 24 leads to the megaboss arena (same map index)", Run.boss_stage and Run.map_index == 4
		and Run.current_map_path() == Run.MEGABOSS_MAP)
	Run.round = 25
	Run.advance_map_state()
	_check("portal after the megaboss moves on to the next map", not Run.boss_stage and Run.map_index == 5)
	Run.round = 19
	Run.boss_stage = false
	Run.advance_map_state()
	_check("normal portals still work", not Run.boss_stage and Run.map_index == 6)
	Run.map_index = saved[0]
	Run.loop = saved[1]
	Run.round = saved[2]
	Run.boss_stage = saved[3]
	# rift portal after round 24
	Run.round = 24
	Run.boss_stage = false
	d._after_clear()
	await _frames(3)
	_check("round 24 clear opens a RIFT portal", d.state == "portal" and d.portal != null and d.portal.rift)
	_clear_portal(d)
	Run.boss_stage = true
	Run.round = 25
	d._after_clear()
	await _frames(3)
	_check("megaboss round clear opens a normal portal", d.state == "portal" and d.portal != null and not d.portal.rift)
	_clear_portal(d)
	# ------------------------------------------------------------ the arena round
	p.global_position = Game.map.get_player_spawn().origin
	Run.round = 24
	d.state = "idle"
	d.start_round(25)
	_check("round 25 queue is only the megaboss", d.queue.size() == 1 and d.queue[0].get("megaboss", false), str(d.queue.size()))
	d._spawn_next()
	d.queue.clear()
	await _frames(5)
	var t: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "abaddon":
			t = e
	_check("ABADDON spawns in the middle as a boss", t != null and t.is_boss and t.global_position.length() < 0.5)
	if t == null:
		return failures
	var others := get_tree().get_nodes_in_group("enemy").filter(func(e): return e != t)
	_check("nothing else spawns with it", others.is_empty(), str(others.size()))
	_check("model loaded and rigged", t._torso != null and t._head != null and t._upper.size() == 2 and t._fingers[1].size() == 5)
	var meshes: int = t.visual.find_children("*", "MeshInstance3D", true, false).size()
	_check("colossal model (20+ parts)", meshes >= 20, "%d" % meshes)
	_check("the titan itself can't be hit", t.collision_layer == 0 and t.get_children().filter(func(c): return c is Area3D and c.collision_layer != 0).is_empty())
	_check("much harder than a regular boss (600 base hp)", t.max_hp >= 600.0 * Tuning.enemy_hp_mult - 0.1, "%.0f" % t.max_hp)
	# intro
	var w := await _wait_for(func(): return t.state != "intro", 9.0)
	_check("rises out of the abyss (intro) then fights", w > 5.0, "%.1f s" % w)
	var head_y: float = t.eye_point().y
	_check("towers over the arena (eyes 30 m+ up)", head_y > 30.0, "%.1f" % head_y)
	# IK reach over the whole ring (both hands, near / far, titan still turning by up to 0.3 rad)
	t.set_physics_process(false)
	var worst := 0.0
	for r in [24.5, 30.0, 36.0, 42.0]:
		for a in [0.0, 1.2, 2.5, 4.0, 5.5]:
			for hi in 2:
				var tp0 := Vector3(sin(a) * r, 0, cos(a) * r)
				var dir0 := Vector3(tp0.x, 0, tp0.z).normalized()
				t._p = {"hand": hi, "target": tp0, "dir": dir0}
				t.rotation.y = atan2(-tp0.x, -tp0.z) + (0.25 if hi == 1 else -0.25) + 0.3 * (1.0 if a > 2.0 else -1.0)
				t._set_state("slam_rest")
				t._wrist_init = false
				t._animate(10.0)
				t._animate(10.0)
				var want := tp0 - dir0 * 2.6 + Vector3.UP * 2.3
				worst = maxf(worst, (t._hand[hi].global_position - want).length())
	_check("IK reaches every slam target on the ring", worst < 1.0, "worst %.2f m" % worst)
	t._set_state("chase")
	t._p = {}
	t.set_physics_process(true)
	# ------------------------------------------------------------ phase 1: hands
	p.global_position = Vector3(0, 0.1, -34)
	w = await _wait_for(func(): return t.state == "slam_rest", 12.0)
	_check("slams a hand onto the ring", w >= 0.0, "%.1f s state %s" % [w, t.state])
	var hand: int = int(t._p.get("hand", 0))
	var tp: Vector3 = t._p.get("target", Vector3.ZERO)
	var wrist_err: float = (t._hand[hand].global_position - (tp - t._p["dir"] * 2.6 + Vector3.UP * 2.3)).length()
	_check("IK puts the hand on the target", wrist_err < 3.0, "%.2f m" % wrist_err)
	await _frames(3)
	var cores := _parts("core")
	_check("the resting hand opens its eye core", cores.size() == 1, "%d" % cores.size())
	if cores.size() == 1:
		var c: Node = cores[0]
		_check("core sits on the hand", c.global_position.distance_to(t.core_point(hand)) < 3.0)
		var hp0: float = t.hp
		_hit(c, 10.0)
		_check("core damage hurts the titan", absf((hp0 - t.hp) - 10.0) < 0.6, "%.2f" % (hp0 - t.hp))
		_hit(c, 99999.0)
		await _frames(3)
		_check("breaking the core breaks the hand", t.hand_broken[hand] and absf(t.hp - t.max_hp * (5.0 / 6.0)) < 1.0, "hp %.0f / %.0f" % [t.hp, t.max_hp])
	w = await _wait_for(func(): return t.state == "slam_rest" and int(t._p.get("hand", -1)) != hand, 25.0)
	_check("the other hand slams too", w >= 0.0)
	await _frames(3)
	cores = _parts("core")
	if cores.size() == 1:
		_hit(cores[0], 99999.0)
	w = await _wait_for(func(): return t.phase == 2, 3.0)
	_check("both hands broken -> PHASE 2 at 2/3 hp", w >= 0.0 and absf(t.hp - t.max_hp * (2.0 / 3.0)) < 1.5, "phase %d hp %.0f" % [t.phase, t.hp])
	# ------------------------------------------------------------ phase 2: pylons, fall, heart
	w = await _wait_for(func(): return _parts("pylon").size() == 4, 8.0)
	_check("4 pylons rise", w >= 0.0, "%d" % _parts("pylon").size())
	var hp1: float = t.hp
	w = await _wait_for(func(): return t.state == "beam", 20.0)
	_check("eye beam in phase 2", w >= 0.0)
	# beam vs cover: behind a monolith the beam can't reach
	for pl in _parts("pylon"):
		_hit(pl, 99999.0)
	await _frames(3)
	_check("no damage to the titan from pylons", absf(t.hp - hp1) < 0.01)
	w = await _wait_for(func(): return t.state == "fallen", 20.0)
	_check("all pylons down -> THE TITAN FALLS", w >= 0.0, "state %s" % t.state)
	await _frames(5)
	var hearts := _parts("heart")
	_check("the heart is exposed", hearts.size() == 1)
	if hearts.size() == 1:
		var hpos: Vector3 = hearts[0].global_position
		_check("heart lies on / just above the ring", Vector2(hpos.x, hpos.z).length() > 18.0 and hpos.y < 12.0, str(hpos))
		var hp2: float = t.hp
		_hit(hearts[0], 20.0)
		_check("heart damage hurts the titan", absf((hp2 - t.hp) - 20.0) < 0.6)
		_hit(hearts[0], t.hp - t.max_hp * 0.25 + 1.0)
		w = await _wait_for(func(): return t.phase == 3, 3.0)
		_check("25% -> PHASE 3", w >= 0.0, "phase %d hp %.0f" % [t.phase, t.hp])
		_check("the heart closes on the phase change", _parts("heart").is_empty())
	# ------------------------------------------------------------ phase 3: apocalypse
	w = await _wait_for(func(): return _parts("pylon").size() == 3, 8.0)
	_check("phase 3 raises 3 pylons", w >= 0.0, "%d" % _parts("pylon").size())
	w = await _wait_for(func(): return t.state == "apoc_wind", 20.0)
	_check("APOCALYPSE charges in phase 3", w >= 0.0)
	if w >= 0.0:
		# hide behind a monolith (outer side, looking from the titan)
		var mono: Vector3 = Game.map.monoliths[0]
		var out := Vector3(mono.x, 0, mono.z).normalized()
		p.global_position = mono + out * 2.8 + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		var before := p.hp
		await _wait_for(func(): return t.state != "apoc_wind", 6.0)
		await _frames(2)
		_check("hiding behind a monolith survives APOCALYPSE", p.hp >= before - 0.01, "%.0f -> %.0f" % [before, p.hp])
		w = await _wait_for(func(): return t.state == "apoc_wind", 40.0)
		if w >= 0.0:
			p.global_position = Vector3(0, 0.1, 30)
			var b2 := p.hp
			var got := false
			var tt := 0.0
			while tt < 6.0 and not got:
				await get_tree().physics_frame
				tt += 1.0 / Engine.physics_ticks_per_second
				p.global_position = Vector3(0, 0.1, 30)
				got = p.hp < b2 - 20.0
			_check("standing in the open gets hit by APOCALYPSE", got)
			_keep_alive()
	# ------------------------------------------------------------ death
	var d0 := defeated
	for pl in _parts("pylon"):
		_hit(pl, 99999.0)
	w = await _wait_for(func(): return not _parts("heart").is_empty(), 25.0)
	if w >= 0.0:
		_hit(_parts("heart")[0], 999999.0)
	await _frames(10)
	_check("ABADDON dies (boss_defeated)", defeated == d0 + 1 and not is_instance_valid(t))
	_check("its parts are gone (round can clear)", get_tree().get_nodes_in_group("enemy").filter(func(e): return str(e.enemy_id).begins_with("abaddon")).is_empty())
	_check("never joins the rotation", not Run.defeated_bosses.has("abaddon"))
	return failures

func _clear_portal(d: Node) -> void:
	if d.portal and is_instance_valid(d.portal):
		d.portal.queue_free()
	d.portal = null
	if d.shop and is_instance_valid(d.shop):
		d.shop.queue_free()
	d.shop = null
	d.state = "idle"
