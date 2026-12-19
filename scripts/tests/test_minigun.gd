extends Node
## 1.6.0: minigun major cards (Shredder, Explosive Tips, Barrel Fever, Juggernaut, Lead Storm), base buff,
## ranged blood healing, elite modifier names hidden by default.
## godot --headless res://scenes/main.tscn -- --autotest --suite=minigun --map=res://scripts/tests/test_range_map.gd --no-rounds

const HUSK := preload("res://scripts/enemies/husk.gd")

var main: Node
var p: Player
var w: Node
var failures := 0
var blasts := 0

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[minigun] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _secs(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))

func _card(id: String) -> void:
	Run.upgrade_stacks[id] = Run.stacks(id) + 1

func _dummy() -> Node:
	var e: Node3D = HUSK.new()
	e.position = p.global_position - p.yaw_pivot.global_basis.z * 10.0 + Vector3.UP * 0.1
	get_tree().current_scene.add_child(e)
	await _frames(3)
	e.set_physics_process(false)
	e.max_hp = 99999.0
	e.hp = 99999.0
	p.look_at_point(e.global_position + Vector3.UP * 0.9)
	return e

## Damage the minigun deals to a dummy in `t` seconds of fire (after a full spin-up).
func _burst(t: float) -> float:
	var e := await _dummy()
	var mg: Node = w.weapons[2]
	Input.action_press("alt_fire")   # SPINNER pre-spin
	await _secs(0.8)
	var hp0: float = e.hp
	Input.action_press("fire")
	await _secs(t)
	Input.action_release("fire")
	Input.action_release("alt_fire")
	var dealt: float = hp0 - e.hp
	e.queue_free()
	await _secs(0.6)
	mg._hold = 0.0
	return dealt

func run() -> int:
	p = Game.player
	w = p.weapons
	main.director.paused_by_test = true
	Game.god_mode = true
	Events.enemy_hit.connect(func(_e, info): if info.get("source", "") == "minigun_blast": blasts += 1)
	await _frames(10)
	# ---- elite names are off by default (effects only), the setting brings them back
	var g: Node3D = HUSK.new()
	Elites.prepare(g, ["giant"])
	g.position = p.global_position + Vector3(6, 0.1, 0)
	get_tree().current_scene.add_child(g)
	await _frames(3)
	_check("elite names hidden by default", g._tag != null and not g._tag.visible)
	Settings.set_value("elite_labels", true)
	await _frames(2)
	_check("ELITE MODIFIER NAMES setting shows them (live)", g._tag.visible)
	Settings.set_value("elite_labels", false)
	await _frames(2)
	_check("...and hides them again", not g._tag.visible)
	g.die({"source": "test"})
	# ---- ranged healing
	Game.god_mode = false
	p.hp = 40.0
	p.hard_damage = 0.0
	var far: Node3D = HUSK.new()
	far.position = p.global_position + Vector3(0, 0.1, -30)
	get_tree().current_scene.add_child(far)
	await _frames(3)
	far.set_physics_process(false)
	far.max_hp = 999.0
	far.hp = 999.0
	far.take_damage({"amount": 1.0, "point": far.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver", "premultiplied": true})
	await _secs(0.7)
	var want := 1.0 * Tuning.blood_heal_per_damage * Tuning.ranged_heal_frac
	_check("hitting a far enemy heals a share (ranged healing)", absf(p.hp - (40.0 + want)) < 0.6, "%.1f -> %.1f (want +%.1f)" % [40.0, p.hp, want])
	p.hp = 40.0
	far.global_position = p.global_position + Vector3(0, 0.1, -2.5)
	far.take_damage({"amount": 1.0, "point": far.global_position + Vector3.UP, "dir": Vector3.FORWARD, "source": "revolver", "premultiplied": true})
	await _secs(0.3)
	_check("close hits still heal in full (blood)", p.hp >= 40.0 + Tuning.blood_heal_per_damage - 0.6, "%.1f" % p.hp)
	far.die({"source": "test"})
	Game.god_mode = true
	# ---- minigun
	w.unlock("minigun")
	w._switch_to(2)
	await _secs(0.5)
	var base := await _burst(1.5)
	_check("base minigun damage (buffed)", base > 3.0, "%.1f in 1.5 s" % base)
	_card("mg_fever")
	_card("mg_fever")
	var fever := await _burst(1.5)
	_check("BARREL FEVER ramps damage", fever > base * 1.25, "%.1f vs %.1f" % [fever, base])
	_card("mg_storm")
	var storm := await _burst(1.5)
	_check("LEAD STORM adds a second bullet", storm > fever * 1.2, "%.1f vs %.1f" % [storm, fever])
	_card("mg_shredder")
	var e := await _dummy()
	Input.action_press("alt_fire")
	await _secs(0.8)
	Input.action_press("fire")
	await _secs(1.0)
	Input.action_release("fire")
	Input.action_release("alt_fire")
	_check("SHREDDER stacks on the target (cap 15)", e.shred == 15, "%d" % e.shred)
	var hp1: float = e.hp
	e.take_damage({"amount": 10.0, "point": e.global_position + Vector3.UP, "source": "revolver", "premultiplied": true})
	_check("shredded enemies take +45% from everything", absf((hp1 - e.hp) - 14.5) < 0.2, "%.2f" % (hp1 - e.hp))
	e.set_physics_process(true)
	await _secs(2.4)
	_check("shred fades after 2 s", e.shred == 0, "%d" % e.shred)
	e.queue_free()
	await _secs(0.3)
	blasts = 0
	_card("mg_explosive")
	await _burst(1.5)
	_check("EXPLOSIVE TIPS: bullets explode", blasts >= 3, "%d blasts" % blasts)
	# juggernaut
	Game.god_mode = false
	p.hp = 100.0
	p.take_damage(10.0)
	var plain := 100.0 - p.hp
	await _secs(0.3)
	_card("mg_juggernaut")
	var e2 := await _dummy()
	Input.action_press("alt_fire")
	await _secs(0.8)
	Input.action_press("fire")
	await _secs(0.3)
	p.hp = 100.0
	p._invuln = 0.0
	p.take_damage(10.0)
	var tough := 100.0 - p.hp
	Input.action_release("fire")
	Input.action_release("alt_fire")
	_check("JUGGERNAUT: -35% damage while firing", absf(tough - plain * 0.65) < 0.2, "%.2f vs %.2f" % [tough, plain])
	e2.queue_free()
	Game.god_mode = true
	_check("all 5 new cards have icons", ["mg_shredder", "mg_explosive", "mg_fever", "mg_juggernaut", "mg_storm"].all(func(i): return Upgrades.icon(i) != null))
	return failures
