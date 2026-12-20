extends Node
## 1.8.0: Spring Heels 100%+, TAB stats sheet, new weapon cards (revolver / shotgun / railcannon), archetype
## card weighting + arsenal cards, level-scaled power charge, the 8th power DOPPELGANGER.
## godot --headless res://scenes/main.tscn -- --autotest --suite=build18 --map=res://scripts/tests/test_range_map.gd --no-rounds
const HUSK := preload("res://scripts/enemies/husk.gd")
var main: Node
var p: Player
var w: Node
var failures := 0

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[build18] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))

func _card(id: String, n := 1) -> void:
	Run.upgrade_stacks[id] = Run.stacks(id) + n

func _clear_cards() -> void:
	Run.upgrade_stacks.clear()

func _dummy(dist := 10.0) -> Node:
	var e: Node3D = HUSK.new()
	e.position = p.global_position - p.yaw_pivot.global_basis.z * dist + Vector3.UP * 0.1
	get_tree().current_scene.add_child(e)
	await _frames(3)
	e.set_physics_process(false)
	e.max_hp = 99999.0
	e.hp = 99999.0
	return e

func run() -> int:
	p = Game.player
	w = p.weapons
	main.director.paused_by_test = true
	Game.god_mode = true
	await _frames(10)
	# ---- 1. Spring Heels
	var d0 := Upgrades.def("jump#0")
	var d3 := Upgrades.def("jump#3")
	_check("Spring Heels starts at +100% (legendary +300%)", str(d0["desc"]).contains("100%") and str(d3["desc"]).contains("300%"), str(d0["desc"]))
	var jv := Tuning.jump_velocity
	Upgrades.apply("jump#0", p)
	_check("a common Spring Heels doubles jump height", absf(Tuning.jump_velocity * Tuning.jump_velocity / (jv * jv) - 2.0) < 0.01)
	Tuning.jump_velocity = jv
	_clear_cards()
	# ---- 2. stats sheet
	var sheet: Array = main.stats_panel.sheet()
	var labels := []
	for col in sheet:
		for sec in col:
			for row in sec[1]:
				labels.append(str(row[0]))
	_check("stats sheet lists healing, radius, attack speed, crit, speed...", labels.has("Blood drink radius") and labels.has("Fire rate / attack speed")
		and labels.has("Crit chance") and labels.has("Move speed") and labels.has("Kill heal") and labels.has("Damage taken"), str(labels.size()))
	Input.action_press("stats")
	await _frames(3)
	_check("holding TAB shows the sheet", main.stats_panel._root.visible)
	Input.action_release("stats")
	for i in 4:
		await get_tree().process_frame
	_check("releasing hides it", not main.stats_panel._root.visible, "pressed=%s" % Input.is_action_pressed("stats"))
	_check("TAB is the stats key, P the practice panel", InputMap.action_get_events("stats").any(func(ev): return ev is InputEventKey and ev.physical_keycode == KEY_TAB)
		and InputMap.action_get_events("practice_panel").any(func(ev): return ev is InputEventKey and ev.physical_keycode == KEY_P))
	# ---- 4. archetype weighting / weapon spread / arsenal cards
	var base_w := Upgrades.offer_weight("crit#1")
	_card("critdmg", 4)
	var twin0 := Upgrades.offer_weight("rev_twin")
	_card("rev_quickdraw", 2)
	_check("owning PRECISION cards makes precision cards likelier", Upgrades.offer_weight("crit#1") > base_w * 2.0
		and Upgrades.offer_weight("firerate#1") < Upgrades.offer_weight("crit#1"), "%.2f -> %.2f" % [base_w, Upgrades.offer_weight("crit#1")])
	_check("weapon cards favour weapons you have few cards for", Upgrades.offer_weight("rev_twin") < twin0 * 0.75
		and Upgrades.weapon_cards_owned("revolver") == 2, "%.2f -> %.2f" % [twin0, Upgrades.offer_weight("rev_twin")])
	_check("every card has an archetype", Upgrades.all_defs().keys().filter(func(id): return not id.begins_with("unlock_") and not id.begins_with("var_") and Upgrades.tags_of(id).is_empty()).is_empty(),
		str(Upgrades.all_defs().keys().filter(func(id): return not id.begins_with("unlock_") and not id.begins_with("var_") and Upgrades.tags_of(id).is_empty())))
	_clear_cards()
	var e: Node = await _dummy(10.0)
	_card("quickswap")
	WeaponUpgrades.note_swap()
	_check("Quickswap: +15% right after a swap", absf(WeaponUpgrades.hit_mult(e, {"source": "shotgun"}) - 1.15) < 0.01)
	_clear_cards()
	_card("combo")
	WeaponUpgrades._last_hit_weapon = ""
	var c1 := WeaponUpgrades.hit_mult(e, {"source": "revolver"})
	var c2 := WeaponUpgrades.hit_mult(e, {"source": "revolver"})
	var c3 := WeaponUpgrades.hit_mult(e, {"source": "rail"})
	_check("Combo Breaker: +35% when you switch weapons between hits", c1 == 1.0 and c2 == 1.0 and absf(c3 - 1.35) < 0.01)
	_clear_cards()
	var cd0: float = p.weapons.weapons[0].cd(1.0)
	_card("armory")
	var na := WeaponUpgrades.armory_count()
	_check("Full Armory: +5% dmg / +4% fire rate per unlocked weapon", na >= 1
		and absf(WeaponUpgrades.hit_mult(e, {"source": "minigun"}) - (1.0 + 0.05 * na)) < 0.01
		and p.weapons.weapons[0].cd(1.0) < cd0, "n=%d cd %.3f -> %.3f" % [na, cd0, p.weapons.weapons[0].cd(1.0)])
	_clear_cards()
	e.mark_t = 2.0
	_check("Marked enemies take +40% from every weapon", absf(WeaponUpgrades.hit_mult(e, {"source": "minigun"}) - 1.4) < 0.01)
	e.mark_t = 0.0
	# ---- 3. weapon cards
	w._switch_to(0)
	await _secs(0.4)
	p.look_at_point(e.head_position())
	await _frames(2)
	var hp0: float = e.hp
	w.weapons[0]._fire()
	var plain_head: float = hp0 - e.hp
	_card("rev_deadeye")
	w.weapons[0].coins = 0.0
	hp0 = e.hp
	w.weapons[0]._fire()
	_check("Deadeye: revolver headshots x2 + a coin back", absf((hp0 - e.hp) - plain_head * 2.0) < 0.05 and w.weapons[0].coins >= 1.0, "%.2f vs %.2f" % [hp0 - e.hp, plain_head])
	_clear_cards()
	p.look_at_point(e.global_position + Vector3.UP * 0.9)
	await _frames(2)
	hp0 = e.hp
	w.weapons[0]._fire()
	var body: float = hp0 - e.hp
	_card("rev_twin")
	hp0 = e.hp
	w.weapons[0]._fire()
	_check("Akimbo: a twin bullet for +60%", absf((hp0 - e.hp) - body * 1.6) < 0.05, "%.2f vs %.2f" % [hp0 - e.hp, body])
	_clear_cards()
	# shotgun
	w.unlock("shotgun")
	w._switch_to(1)
	await _secs(0.4)
	e.global_position = p.global_position - p.yaw_pivot.global_basis.z * 4.0 + Vector3.UP * 0.1
	p.look_at_point(e.global_position + Vector3.UP * 0.9)
	await _frames(3)
	var sg: Node = w.weapons[1]
	hp0 = e.hp
	sg._fire()
	await _secs(0.3)
	var blast: float = hp0 - e.hp
	_card("sg_double")
	hp0 = e.hp
	sg._fire()
	await _secs(0.3)
	_check("Double Barrel: a second blast follows", (hp0 - e.hp) > blast * 1.4, "%.2f vs %.2f" % [hp0 - e.hp, blast])
	_clear_cards()
	_card("sg_kickback")
	p.velocity = Vector3.ZERO
	hp0 = e.hp
	sg._fire()
	var kb: float = hp0 - e.hp
	_check("Kickback: shoves you back, point-blank +50%", p.velocity.length() > 5.0 and kb > blast * 1.15, "v %.1f  dmg %.2f vs %.2f" % [p.velocity.length(), kb, blast])
	_clear_cards()
	_card("sg_dragon")
	hp0 = e.hp
	sg._fire()
	var direct: float = hp0 - e.hp
	await _secs(1.7)
	_check("Dragon's Breath: blasts burn (+60%)", (hp0 - e.hp) > direct * 1.45, "%.2f vs %.2f" % [hp0 - e.hp, direct])
	_clear_cards()
	# railcannon
	w.unlock("railcannon")
	w._switch_to(3)
	await _secs(0.4)
	e.global_position = p.global_position - p.yaw_pivot.global_basis.z * 12.0 + Vector3.UP * 0.1
	p.look_at_point(e.global_position + Vector3.UP * 0.9)
	await _frames(3)
	var rc: Node = w.weapons[3]
	hp0 = e.hp
	rc._fire()
	var rail: float = hp0 - e.hp
	_card("rc_overcharge")
	hp0 = e.hp
	rc._fire()
	_check("Overcharge: +40% rail damage", absf((hp0 - e.hp) - rail * 1.4) < 0.1, "%.2f vs %.2f" % [hp0 - e.hp, rail])
	_clear_cards()
	_card("rc_aftershock")
	rc._fire()
	hp0 = e.hp
	await _secs(1.0)
	_check("Aftershock: the beam's path keeps zapping", e.hp < hp0 and rc._shock_t > 0.0)
	_clear_cards()
	_card("rc_refund")
	e.hp = 0.5
	e.max_hp = 1.0
	rc._fire()
	_check("Feedback Loop: a rail kill refunds 35% of the recharge", rc.recharge < rc.recharge_time() * 0.7, "%.2f / %.2f" % [rc.recharge, rc.recharge_time()])
	_clear_cards()
	# ---- 5. power charge scales with the round
	var r0 := Run.round
	Run.round = 1
	Run.power = "rapidshot"
	var c_1: float = main.powers.cost()
	Run.round = 26
	var c_26: float = main.powers.cost()
	Run.round = 200
	var c_200: float = main.powers.cost()
	_check("power cost grows with the round (x2 at 26, capped x4)", absf(c_26 / c_1 - 2.0) < 0.01 and absf(c_200 / c_1 - 4.0) < 0.01, "%.0f %.0f %.0f" % [c_1, c_26, c_200])
	Run.round = r0
	# ---- 6. DOPPELGANGER
	_check("8 powers, DOPPELGANGER included", Powers.ORDER.size() == 8 and Powers.ORDER.has("doppelganger"))
	Run.power = "doppelganger"
	main.powers.charge = main.powers.cost()
	main.director.state = "fighting"
	_check("DOPPELGANGER activates", main.powers.activate())
	await _frames(3)
	var twins: Array = p.get_children().filter(func(n): return n is PowerFX)
	var twin_count := 0
	for fx in twins:
		twin_count += fx._parts.filter(func(n): return n is Node3D and n.has_meta("twin")).size()
	_check("two spectral twins appear", twin_count == 2, "%d" % twin_count)
	w._switch_to(0)
	await _secs(0.4)
	e = await _dummy(10.0)
	p.look_at_point(e.global_position + Vector3.UP * 0.9)
	await _frames(3)
	hp0 = e.hp
	w.weapons[0]._fire()
	_check("every hit is echoed by both twins (x2 total)", absf((hp0 - e.hp) - body * 2.0) < 0.1, "%.2f vs %.2f" % [hp0 - e.hp, body])
	_check("you take 30% less damage", absf(Run.incoming_mult() - 0.7) < 0.01)
	main.powers._end()
	Run.power = ""
	e.queue_free()
	return failures
