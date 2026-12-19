extends Node
## Spawns rounds of enemies from the map's spawn points.
## Round clear -> breather -> next round. Every 5th clear -> upgrade screen, then a portal to the next map.
## Enemy types come from EnemyRegistry; elite modifiers from Elites.roll() (scale forever with the round).

const HUSK := preload("res://scripts/enemies/husk.gd")
const SPITTER := preload("res://scripts/enemies/spitter.gd")
const DRONE := preload("res://scripts/enemies/drone.gd")
const BRUTE := preload("res://scripts/enemies/brute.gd")
const UPGRADE_SCREEN := preload("res://scripts/run/upgrade_screen.gd")
const PORTAL := preload("res://scripts/run/portal.gd")
const SHOP := preload("res://scripts/run/shop_kiosk.gd")

const UPGRADE_EVERY := 1   # 0.6.0: a pick after every round
const MAP_EVERY := 5

const BREATHER := 3.0
const SPAWN_INTERVAL := 0.35
const FIRST_DELAY := 2.0

var map: Node
var player: Node
var state := "idle"        # idle | breather | fighting | upgrade | portal | over
var queue: Array = []      # scripts waiting to spawn
var spawned_this_round := 0
var breather_left := 0.0
var _spawn_timer := 0.0
var upgrade_screen: Node = null
var portal: Node = null
var shop: Node = null
var paused_by_test := false
var _clear_frames := 0
# --- LAN co-op: the host runs this director; clients mirror its state (apply_net_state)
var net_queue_left := 0         # clients: enemies still queued on the host
var net_waiting := 0            # clients: players still picking their upgrade (host: waiting_picks())
var _pending_picks := {}        # host: peers that still have to pick an upgrade
var _host_picked := true        # host: has the host itself picked this round's card yet
var _q_send_t := 0.0

func _ready() -> void:
	Events.run_ended.connect(func(_s): state = "over")
	Events.enemy_killed.connect(_on_enemy_killed)

## 0.7.0: a defeated boss joins the regular rotation (Risk of Rain style).
func _on_enemy_killed(e: Node, _info: Dictionary) -> void:
	if _is_client() or not is_instance_valid(e) or not e.is_boss:
		return
	var id: String = e.enemy_id
	if not EnemyRegistry.boss_by_id(id).is_empty() and not Run.defeated_bosses.has(id):
		Run.defeated_bosses[id] = Run.round

## Defeated bosses that may show up in round n as regular (weaker) spawns.
func rotation_bosses(n: int) -> Array:
	var out := []
	var slots := 1 + n / 20
	for id in Run.defeated_bosses:
		if out.size() >= slots:
			break
		var since: int = n - int(Run.defeated_bosses[id])
		if since < 3:
			continue
		if Run.rng.randf() < minf(0.6, 0.15 + 0.03 * since):
			out.append(EnemyRegistry.boss_by_id(id).merged({"cost": 0, "flying": false, "rotation_boss": true}))
	return out

## Called by main.gd once map + player exist (online: by NetSession once every peer has loaded).
func begin() -> void:
	state = "breather"
	breather_left = FIRST_DELAY
	var next := Run.round + 1
	Events.hud_message.emit("%s\nROUND %d" % [map.map_name if map else "", next], FIRST_DELAY)
	_net_state()
	open_power_pick()

# ------------------------------------------------------------------ 1.0 character power pick
var power_pick: Node = null
var _power_msg_t := 0.0
var _power_wait := 0.0

func _powers() -> Node:
	var sc := get_parent()
	return sc.get("powers") if sc else null

## Before round 1: everyone chooses a character power (skipped in practice, autotest and rejoins).
func open_power_pick() -> void:
	if Run.round != 0 or Run.practice or Game.autotest or Net.dedicated or Run.power != "" or power_pick != null:
		return
	if _powers() == null:
		return
	power_pick = load("res://scripts/run/power_pick.gd").new()
	power_pick.powers = _powers()
	get_parent().add_child(power_pick)

## Host: hold the first countdown while somebody is still choosing.
func _power_hold() -> bool:
	if Run.round != 0 or Run.practice or Game.autotest:
		return false
	var pw := _powers()
	if pw == null:
		return false
	var n: int = pw.waiting_count()
	if n > 0 and Net.is_online():
		_power_wait += get_physics_process_delta_time()
		if _power_wait > 60.0:
			return false   # don't let one AFK player block the run forever
	if n > 0:
		_power_msg_t -= get_physics_process_delta_time()
		if _power_msg_t <= 0.0 and Net.is_online():
			_power_msg_t = 1.0
			var txt := "WAITING FOR %d PLAYER%s TO CHOOSE A POWER" % [n, "" if n == 1 else "S"]
			Events.hud_message.emit(txt, 1.1)
			_net_state("hud", {"text": txt, "dur": 1.1})
	return n > 0

func _is_client() -> bool:
	return Net.is_online() and not Net.is_host()

## Host -> clients: current state snapshot.
func _net_state(ev := "state", extra := {}) -> void:
	if not (Net.is_online() and Net.is_host()):
		return
	var d := {"ev": ev, "state": state, "round": Run.round, "breather": breather_left, "q": queue.size(),
		"map": Run.map_index, "loop": Run.loop, "w": waiting_picks()}
	d.merge(extra, true)
	Net.send_director_state(d)

## Client: mirror the host's director.
func apply_net_state(d: Dictionary) -> void:
	if Net.is_host():
		return
	var ev: String = d.get("ev", "state")
	if int(d.get("map", Run.map_index)) != Run.map_index or int(d.get("loop", Run.loop)) != Run.loop:
		return   # stale message from the previous map
	net_queue_left = int(d.get("q", net_queue_left))
	net_waiting = int(d.get("w", net_waiting))
	match ev:
		"hud":
			Events.hud_message.emit(str(d.get("text", "")), float(d.get("dur", 1.5)))
			return
		"q":
			return
		"round_start":
			var n := int(d["round"])
			Run.round = n
			apply_round_scaling(n)
			_map_round_start(n)
			state = "fighting"
			Game.timer_running = true
			Sfx.play("round_start", 0.0, 0.0)
			Events.round_started.emit(n)
			Events.hud_message.emit("ROUND %d" % n, 1.5)
			return
		"round_clear":
			var n := int(d["round"])
			Events.round_cleared.emit(n)
			Sfx.play("round_clear", 0.0, 0.0)
			Events.hud_message.emit("ROUND %d CLEAR" % n, 1.5)
	var new_state: String = d.get("state", state)
	Run.round = int(d.get("round", Run.round))
	breather_left = float(d.get("breather", breather_left))
	if new_state == state:
		return
	state = new_state
	match state:
		"breather":
			if Run.round == 0:
				Events.hud_message.emit("%s\nROUND %d" % [map.map_name if map else "", 1], breather_left)
				open_power_pick()
		"upgrade":
			# 0.9.0: same beat as the host before the cards appear (no misclick on the last shot)
			if not Game.autotest:
				await get_tree().create_timer(1.6).timeout
				if state != "upgrade" or upgrade_screen != null:
					return
			open_upgrade_screen()
		"portal":
			open_portal()

## Host: a peer picked its upgrade card.
func net_upgrade_picked(peer: int) -> void:
	_pending_picks.erase(peer)
	if state == "upgrade" and _pending_picks.is_empty() and upgrade_screen == null and _host_picked:
		_after_clear()
	else:
		_net_state()   # everyone sees "WAITING FOR N PLAYERS" tick down

## Players who still have to pick their upgrade card (co-op). Host computes, clients read net_waiting.
func waiting_picks() -> int:
	if _is_client():
		return net_waiting
	return _pending_picks.size() + (0 if _host_picked else 1)

func net_peer_left(peer: int) -> void:
	net_upgrade_picked(peer)

func _all_down() -> bool:
	for p in Game.players:
		if is_instance_valid(p) and not p.dead:
			return false
	return true

func alive_count() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n

func remaining() -> int:
	return alive_count() + (net_queue_left if _is_client() else queue.size())

func remaining_net() -> int:
	return alive_count() + (net_queue_left if _is_client() else queue.size())

func max_alive() -> int:
	var extra := 3 * (Net.player_count() - 1)
	return mini(8 + Run.round / 2 + Run.loop * 2 + extra, 18 + extra)

## Co-op: more players = bigger rounds (+60% budget per extra player).
func round_budget(n: int) -> float:
	var base := 4.0 + n * 2.2 + pow(n, 1.25) * 0.3 + Run.loop * 10.0
	return base * (1.0 + 0.6 * (Net.player_count() - 1))

func _physics_process(delta: float) -> void:
	if _is_client():
		if state == "breather":
			breather_left = maxf(0.0, breather_left - delta)
		return
	if paused_by_test or player == null or not is_instance_valid(player):
		return
	if (player.dead and not Net.is_online()) or (Net.is_online() and _all_down()):
		return
	if Net.is_online() and state == "fighting":
		_q_send_t -= delta
		if _q_send_t <= 0.0:
			_q_send_t = 0.5
			_net_state("q")
	match state:
		"breather":
			if _power_hold():
				return
			breather_left -= delta
			if breather_left <= 0.0:
				start_round(Run.round + 1)
		"fighting":
			_spawn_timer -= delta
			if queue.size() > 0 and _spawn_timer <= 0.0 and alive_count() < max_alive():
				_spawn_timer = SPAWN_INTERVAL
				_spawn_next()
			# require 3 quiet frames (split children / deferred spawns may still be arriving)
			if queue.is_empty() and alive_count() == 0:
				_clear_frames += 1
				if _clear_frames >= 3:
					_clear_frames = 0
					_round_cleared()
			else:
				_clear_frames = 0

# ------------------------------------------------------------------ rounds
func start_round(n: int) -> void:
	Run.round = n
	apply_round_scaling(n)
	if Run.daily:
		Run.rng.seed = Run.seed_value + n * 104729
		seed(Run.seed_value + n * 7919)   # same elite rolls / AI randomness per round for everyone today
	_map_round_start(n)
	queue = compose_round(n)
	if Run.boss_stage:   # 1.6.0: the megaboss arena - only the megaboss
		queue.clear()
		var mb := EnemyRegistry.megaboss_for_round(n)
		if not mb.is_empty():
			queue.append(mb.merged({"cost": 0, "flying": false, "boss": true, "megaboss": true}))
	var boss := EnemyRegistry.boss_for_round(n)
	if not boss.is_empty():
		queue.push_front(boss.merged({"cost": 10, "flying": false, "boss": true}))
	for rb in ([] if Run.boss_stage else rotation_bosses(n)):   # returning bosses arrive mid-wave
		queue.insert(Run.rng.randi_range(queue.size() / 2, queue.size()), rb)
	spawned_this_round = 0
	_spawn_timer = 0.0
	state = "fighting"
	Game.timer_running = true
	Sfx.play("round_start", 0.0, 0.0)
	Events.round_started.emit(n)
	Events.hud_message.emit("ROUND %d" % n, 1.5)
	_net_state("round_start")

## Map reshape. Online: every peer seeds the global RNG the same way first, so random layouts match.
func _map_round_start(n: int) -> void:
	if not (map and map.has_method("on_round_start")):
		return
	map.on_round_start(n)   # maps seed their own layout RNG from (run seed, round, map, loop): same on every peer

## Enemy scaling for round n (also run by clients so incoming-damage multipliers match).
func apply_round_scaling(n: int) -> void:
	# gentle scaling per round + strong per loop
	# 0.6.0: upgrades every round -> steeper growth, compounding after round 15
	Tuning.enemy_hp_mult = (1.0 + (n - 1) * 0.05) * pow(1.025, maxi(0, n - 15)) + Run.loop * 0.6
	Tuning.enemy_speed_mult = 1.0 + minf((n - 1) * 0.008, 0.15) + Run.loop * 0.06
	# outgoing enemy damage grows forever (gently)
	Tuning.enemy_damage_mult = (1.0 + (n - 1) * 0.025 + Run.loop * 0.3) * Tuning.armor_mult
	# difficulty on top
	Tuning.enemy_hp_mult *= float(Run.diff("hp"))
	Tuning.enemy_speed_mult *= float(Run.diff("speed"))
	Tuning.enemy_damage_mult *= float(Run.diff("dmg"))
	# co-op: +25% hp per extra player (0.9: +35%; the enemy COUNT also grows +60% per extra player)
	Tuning.enemy_hp_mult *= 1.0 + 0.25 * (Net.player_count() - 1)

## Budget-based composition from EnemyRegistry, shuffled. Entries: registry dicts.
func compose_round(n: int) -> Array:
	var budget := round_budget(n)
	var out := []
	var counts := {}
	var safety := 0
	var types := EnemyRegistry.available()
	while budget >= 1.0 and safety < 300:
		safety += 1
		var options := []
		var total := 0.0
		for t in types:
			var eff_first: int = maxi(1, int(t["first"]) - Run.loop * 10)
			if n < eff_first or t["cost"] > budget:
				continue
			var cap: int = t["max"]
			if cap > 0 and counts.get(t["id"], 0) >= cap + n / 8 + Run.loop:
				continue
			options.append(t)
			# brand-new types show up a bit more often in their debut rounds
			total += t["weight"] * (1.5 if n - eff_first < 2 else 1.0)
		if options.is_empty():
			break
		var r := Run.rng.randf() * total
		var pick: Dictionary = options[0]
		for t in options:
			r -= t["weight"] * (1.5 if n - maxi(1, int(t["first"]) - Run.loop * 10) < 2 else 1.0)
			if r <= 0.0:
				pick = t
				break
		out.append(pick)
		counts[pick["id"]] = counts.get(pick["id"], 0) + 1
		budget -= pick["cost"]
	for i in range(out.size() - 1, 0, -1):   # seeded shuffle
		var j := Run.rng.randi() % (i + 1)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	if out.is_empty():
		out.append(EnemyRegistry.by_id("husk"))
	return out

const TURRETS := ["sentry", "inferno_sentry"]

## 1.0: how many turrets may be alive at once (they used to stack up and laser players from every side).
func turret_cap() -> int:
	return 1 + Net.player_count() / 2

func turrets_alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e.get("enemy_id") in TURRETS:
			n += 1
	return n

func _spawn_next() -> void:
	var t: Dictionary = queue.pop_front()
	if str(t.get("id", "")) in TURRETS and turrets_alive() >= turret_cap():
		# too many turrets up: send it to the back of the queue (or drop it if only turrets are left)
		var others := queue.filter(func(q): return not (str(q.get("id", "")) in TURRETS))
		if not others.is_empty():
			queue.append(t)
		return
	var script: Script = load(t["path"])
	var pos := pick_spawn_point(t["flying"])
	if t.get("megaboss", false):
		pos = Vector3.ZERO   # stands in the middle of the arena
	if t.get("boss", false):
		var b := spawn_enemy(script, pos, [])
		b.is_boss = true
		Events.boss_spawned.emit(b)
		Events.hud_message.emit(str(t.get("name", "BOSS")), 2.5)
	elif t.get("rotation_boss", false):
		var rb := spawn_enemy(script, pos, [], 0.6)
		if rb:
			rb.is_boss = true
			rb.set_meta("rotation", true)
			Events.boss_spawned.emit(rb)
			Events.hud_message.emit("%s RETURNS" % str(t.get("name", "BOSS")), 2.0)
	else:
		var mods := Elites.roll(Run.elite_round(Run.round), Run.loop)
		spawn_enemy(script, pos, mods)
		for g in int(t.get("group", 1)) - 1:   # packs (ghouls, hornets)
			var off := Vector3(cos(g * 2.1) * 1.8, 0.0, sin(g * 2.1) * 1.8)
			spawn_enemy(script, pos + off, Elites.roll(Run.elite_round(Run.round), Run.loop))
		if t["cost"] >= 5:
			Events.hud_message.emit("%s INCOMING" % str(t["id"]).to_upper(), 1.2)
	spawned_this_round += 1

## Prefer points > 12 m away and out of the player's direct line of sight.
func pick_spawn_point(air: bool) -> Vector3:
	var pts: Array = map.get_air_spawn_points() if air else map.get_spawn_points()
	if pts.is_empty():
		return player.global_position + Vector3(10, 1, 0)
	var eye: Vector3 = player.camera.global_position
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var scored := []
	for p in pts:
		var d: float = p.distance_to(player.global_position)
		var score := Run.rng.randf() * 4.0
		if d > 12.0:
			score += 10.0
		elif d < 6.0:
			score -= 20.0
		var q := PhysicsRayQueryParameters3D.create(eye, p + Vector3.UP, Mk.LAYER_WORLD)
		if not space.intersect_ray(q).is_empty():
			score += 6.0   # hidden: nicer to appear from cover
		scored.append([score, p])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	# pick among the best few so enemies come from several directions
	var top := mini(3, scored.size())
	return scored[Run.rng.randi() % top][1]

func spawn_enemy(script: Script, pos: Vector3, mods: Array = [], hp_scale := 1.0) -> Node:
	if _is_client():
		return null   # only the host spawns enemies; clients get them replicated
	var e: Node3D = script.new()
	e.max_hp *= hp_scale
	if not mods.is_empty():
		Elites.prepare(e, mods)
	e.position = pos
	get_tree().current_scene.add_child(e)
	return e

func _round_cleared() -> void:
	var n := Run.round
	Events.round_cleared.emit(n)
	Sfx.play("round_clear", 0.0, 0.0)
	Events.hud_message.emit("ROUND %d CLEAR" % n, 1.5)
	_net_state("round_clear")
	if n % UPGRADE_EVERY == 0:
		state = "upgrade"
		_host_picked = Net.dedicated   # a dedicated server has nothing to pick
		_pending_picks.clear()
		for id in Net.players:
			if id != Net.local_id():
				_pending_picks[id] = true
		_net_state()
		# 0.9.0: co-op has no slow-mo, so give a longer beat before the cards appear
		if Net.dedicated:
			if _pending_picks.is_empty():
				_after_clear()
			return   # wait for the players' picks (net_upgrade_picked)
		await get_tree().create_timer((1.6 if Net.is_online() else 0.8) if not Game.autotest else 0.05).timeout
		if state != "upgrade":
			return
		open_upgrade_screen()
	else:
		_after_clear()

func open_upgrade_screen() -> void:
	var offers := Upgrades.roll(player, 3)
	if offers.is_empty():
		_after_upgrade("")
		return
	upgrade_screen = UPGRADE_SCREEN.new()
	upgrade_screen.offers = offers
	upgrade_screen.player = player
	upgrade_screen.picked.connect(_after_upgrade)
	get_tree().current_scene.add_child(upgrade_screen)

func _after_upgrade(_id: String) -> void:
	upgrade_screen = null
	_host_picked = true
	if Net.is_online() and Net.is_host():
		_net_state()
	if _is_client():
		Net.send_upgrade_picked(_id)
		Events.hud_message.emit("WAITING FOR TEAMMATES", 2.0)
		return
	if Net.is_online() and not _pending_picks.is_empty():
		Events.hud_message.emit("WAITING FOR TEAMMATES", 2.0)
		return
	_after_clear()

func _after_clear() -> void:
	if Run.round % MAP_EVERY == 0 or (Run.is_megaboss_round(Run.round + 1) and not Run.boss_stage):
		open_portal()
	else:
		state = "breather"
		breather_left = BREATHER
	_net_state()

func open_portal() -> void:
	state = "portal"
	Game.timer_running = false
	portal = PORTAL.new()
	portal.rift = Run.is_megaboss_round(Run.round + 1) and not Run.boss_stage   # 1.6.0: red rift to the megaboss
	portal.position = map.get_portal_position()
	get_tree().current_scene.add_child(portal)
	Events.portal_opened.emit()
	if portal.rift:
		Events.hud_message.emit("A RIFT TEARS OPEN\nSOMETHING COLOSSAL WAITS BEYOND  ·  SHOP NEXT TO IT", 4.0)
	else:
		Events.hud_message.emit("PORTAL OPEN\nENTER TO DESCEND  ·  SHOP NEXT TO IT", 3.0)
	open_shop()

## Shop kiosk next to the portal (spend style points). Placed on free floor near the portal.
func open_shop() -> void:
	if shop != null and is_instance_valid(shop):
		return
	shop = SHOP.new()
	shop.position = find_kiosk_spot(map.get_portal_position())
	get_tree().current_scene.add_child(shop)

func find_kiosk_spot(center: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for r in [5.0, 6.5, 4.0, 8.0]:
		for i in 8:
			var a := i * TAU / 8.0
			var c := center + Vector3(cos(a) * r, 0, sin(a) * r)
			var q := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 4.0, c + Vector3.DOWN * 6.0, Mk.LAYER_WORLD)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit["normal"].y < 0.8:
				continue
			var pos: Vector3 = hit["position"]
			var sq := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(1.6, 2.2, 1.6)
			sq.shape = b
			sq.transform = Transform3D(Basis(), pos + Vector3.UP * 1.25)
			sq.collision_mask = Mk.LAYER_WORLD
			if not space.intersect_shape(sq, 1).is_empty():
				continue
			return pos
	return center + Vector3(4, 0, 0)
