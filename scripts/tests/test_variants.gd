extends Node
## Boss tests. Map-agnostic: uses Game.map spawn points.
## godot --headless res://scenes/main.tscn -- --autotest --suite=bosses --map=res://scripts/tests/test_range_map.gd --no-rounds
## godot --headless res://scenes/main.tscn -- --autotest --suite=bosses --map=res://scripts/maps/foundry.gd --no-rounds

var main: Node
var p: Player
var failures := 0
var defeated := 0
var spawned_evt := 0

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[variants] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))

func _reset_player() -> void:
	p.hp = Tuning.max_hp
	p.hard_damage = 0.0
	p.dead = false
	p.velocity = Vector3.ZERO

func _cleanup() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die({"source": "test"})
	for n in get_tree().get_nodes_in_group("enemy_projectile"):
		n.queue_free()
	await _frames(10)

func _wait_hurt(limit: float) -> float:
	var start := p.hp
	var t := 0.0
	while t < limit:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if p.hp < start:
			return t
		if p.hp <= 30.0:
			p.hp = Tuning.max_hp   # keep the player alive while measuring
			start = p.hp
	return -1.0

## A spawn point 14-24 m away from the player (the boss arrives at range like in a real round).
func _boss_spot() -> Vector3:
	var pts: Array = Game.map.get_spawn_points()
	var best: Vector3 = pts[0]
	var best_score := INF
	for q in pts:
		var d: float = q.distance_to(p.global_position)
		var score := absf(d - 16.0) + absf(q.y - p.global_position.y) * 3.0
		if score < best_score:
			best_score = score
			best = q
	return best

func run() -> int:
	p = Game.player
	if main.get("director") and main.director:
		main.director.paused_by_test = true
	Game.god_mode = false
	await _frames(30)
	var ids := ["ghoul", "ravager", "acid_spitter", "stalker", "hornet", "heavy_gunner", "sniper", "detonator",
		"juggernaut", "warden", "inferno_sentry", "wraith", "siege_mortar"]
	for id in ids:
		await _cleanup()
		var sp: Transform3D = Game.map.get_player_spawn()
		p.global_position = sp.origin
		_reset_player()
		await _frames(5)
		var t: Dictionary = EnemyRegistry.by_id(id)
		var pos := _boss_spot()
		if t.get("flying", false):
			pos += Vector3.UP * 4.0
		if id in ["inferno_sentry", "wraith", "siege_mortar"]:   # open firing lane (same as the parents' tests)
			p.global_position = Vector3(-20, 0.1, 25)
			p.velocity = Vector3.ZERO
			pos = Vector3(-20, 0.1, 13 if id == "wraith" else 10)
			await _frames(20)
		var e: Node = main.spawn_enemy(load(t["path"]), pos, [])
		await _frames(3)
		_check(id + " spawns", is_instance_valid(e) and e.enemy_id == id and e.sound_id != "", "%s" % (e.enemy_id if is_instance_valid(e) else "-"))
		if id == "warden":
			var buddy: Node = main.spawn_enemy(load(EnemyRegistry.by_id("husk")["path"]), pos + Vector3(2, 0, 0), [])
			await _frames(3)
			buddy.set_physics_process(false)
			buddy.hp = buddy.max_hp * 0.3
			var h0: float = buddy.hp
			await _secs(2.0)
			_check("warden heals nearby enemies", is_instance_valid(buddy) and buddy.hp > h0, "%.2f -> %.2f" % [h0, buddy.hp if is_instance_valid(buddy) else -1.0])
			continue
		if id == "juggernaut":
			var h1: float = e.hp
			e.take_damage({"amount": 1.0, "point": e.global_position, "dir": Vector3.FORWARD, "source": "revolver"})
			_check("juggernaut takes reduced damage", absf((h1 - e.hp) - 0.6) < 0.05, "%.2f" % (h1 - e.hp))
		if id == "stalker":
			await _secs(1.0)
			var cloaked := false
			for m in e.visual.find_children("*", "GeometryInstance3D", true, false):
				if m.transparency > 0.5:
					cloaked = true
					break
			_check("stalker is cloaked while hunting", cloaked or e.state != "chase", e.state)
		var tt := await _wait_hurt(18.0)
		_check(id + " hurts the player within 18 s", tt >= 0.0, "%.1f s state %s" % [tt, e.state if is_instance_valid(e) else "dead"])
	await _cleanup()
	Game.god_mode = true
	print("==== VARIANTS: %d failed ====" % failures)
	return failures
