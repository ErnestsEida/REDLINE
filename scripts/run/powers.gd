extends Node
class_name Powers
## 1.0 character powers. Each player picks ONE before round 1 (Run.power) and keeps it for the run.
## The power charges from fighting (damage dealt normalised by enemy scaling, kills, damage taken,
## parries, style rank) and is fired with V (action "power") for a short, huge effect.
##   main.powers: the LOCAL player's charge / activation / effects + HUD
##   Player.power (synced in net_state "pw"): the active power of every player -> visuals for everyone,
##   enemy aggro (Gigantism / Spectre) and Chronosphere time slow on the host.
## Damage dealt by powers scales with Tuning.enemy_hp_mult so they stay strong in late rounds.

const DEFS := {
	"gigantism": {"name": "GIGANTISM", "abbr": "GI", "dur": 15.0, "cost": 230.0, "color": Color(1.0, 0.55, 0.15),
		"desc": "Grow 6x tall for 15 s. Triple health, take 60% less damage, every enemy comes for YOU (they leave your team alone), a roar drags them in and your steps shake the ground."},
	"rapidshot": {"name": "RAPIDSHOT", "abbr": "RS", "dur": 10.0, "cost": 170.0, "color": Color(1.0, 0.85, 0.2),
		"desc": "10 s of x2.5 fire rate and +25% damage. Golden guns, no mercy."},
	"chronosphere": {"name": "CHRONOSPHERE", "abbr": "CH", "dur": 10.0, "cost": 200.0, "color": Color(0.35, 0.75, 1.0),
		"desc": "A 16 m time dome follows you for 10 s: enemies inside move and attack at 25% speed. Your team shares it."},
	"hellfire": {"name": "HELLFIRE", "abbr": "HF", "dur": 12.0, "cost": 200.0, "color": Color(1.0, 0.3, 0.05),
		"desc": "Burst into flames for 12 s: an inferno burns everything within 7 m, +30% speed, explosions and fire can't hurt you."},
	"berserker": {"name": "BERSERKER", "abbr": "BK", "dur": 12.0, "cost": 180.0, "color": Color(0.9, 0.05, 0.1),
		"desc": "Rage for 12 s: melee hits x4 harder and twice as often, heal from all damage you deal, +35% speed, 50% less damage taken."},
	"spectre": {"name": "SPECTRE", "abbr": "SP", "dur": 10.0, "cost": 180.0, "color": Color(0.7, 0.6, 1.0),
		"desc": "Fade out for 10 s: enemies lose track of you, x1.75 damage, 70% less damage taken, +40% speed."},
	"stormcaller": {"name": "STORMCALLER", "abbr": "ST", "dur": 12.0, "cost": 220.0, "color": Color(0.55, 0.85, 1.0),
		"desc": "Become the storm for 12 s: lightning hammers enemies within 25 m three times a second and you float on low gravity."},
	"doppelganger": {"name": "DOPPELGANGER", "abbr": "DG", "dur": 12.0, "cost": 200.0, "color": Color(0.3, 1.0, 0.8),
		"desc": "Two spectral twins fight at your side for 12 s: every hit you land is echoed by both for 50% damage each, and you take 30% less damage."},
}
const ORDER := ["gigantism", "rapidshot", "chronosphere", "hellfire", "berserker", "spectre", "stormcaller", "doppelganger"]
const TWIN_ECHO := 0.5
const COST_PER_ROUND := 0.04        # 1.8.0: charge cost grows 4% per round (x2 at round 26), capped x4
const GIANT_SCALE := 6.0
const CHRONO_RADIUS := 16.0
const CHRONO_FACTOR := 0.25
const SCRIPT_PATH := "res://scripts/run/powers.gd"

static var any_active := false      # someone (any player) has a power running: enemies check time_factor

var charge := 0.0
var active_t := 0.0
var _applied := ""                  # power whose stat changes are currently applied
var _tick := 0.0
var _stomp_t := 0.0
var _heal_budget := 0.0
var _layer: CanvasLayer
var _bar: ProgressBar
var _bar_fill: StyleBoxFlat
var _label: Label
var _tint: ColorRect
var _fx := {}                       # player -> PowerFX node
var picked_peers := {}              # host: peer -> power id (pre-run pick)

func _ready() -> void:
	any_active = false
	Events.enemy_hit.connect(_on_hit)
	Events.enemy_killed.connect(_on_kill)
	Events.player_damaged.connect(_on_damaged)
	Events.parried.connect(func(_k): _gain(5.0))
	_build_hud()

static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})

func cost() -> float:
	return float(def(Run.power).get("cost", 200.0)) * level_mult()

## 1.8.0: powers get harder to charge as the run goes on.
static func level_mult() -> float:
	return clampf(1.0 + COST_PER_ROUND * float(maxi(Run.round - 1, 0)), 1.0, 4.0)

## 1.8.0 DOPPELGANGER: where a player's twins stand (left / right, a step ahead - visible in first person).
static func twin_points(p: Node) -> Array:
	var b: Basis = p.global_basis
	var yaw_n: Node3D = p.get("yaw_pivot")
	if yaw_n != null:
		b = yaw_n.global_basis
	var t := Time.get_ticks_msec() * 0.001
	var base: Vector3 = p.global_position
	return [base - b.x * 2.0 - b.z * 0.9 + Vector3.UP * (0.15 + sin(t * 2.3) * 0.12),
		base + b.x * 2.0 - b.z * 0.9 + Vector3.UP * (0.15 + sin(t * 2.3 + 1.6) * 0.12)]

func ready_to_fire() -> bool:
	return Run.power != "" and active_t <= 0.0 and charge >= cost()

# ------------------------------------------------------------------ charging
func _charging() -> bool:
	var sc := get_tree().current_scene
	var dir = sc.get("director") if sc else null
	if Run.power == "" or active_t > 0.0:
		return false
	return dir == null or dir.state == "fighting"

func _gain(points: float) -> void:
	if not _charging():
		return
	var rank := 0
	var sc := get_tree().current_scene
	var style = sc.get("style") if sc else null
	if style != null and style.has_method("rank"):
		rank = style.rank()
	charge = minf(cost(), charge + points * (1.0 + 0.15 * rank))

func _on_hit(e: Node, info: Dictionary) -> void:
	if not Procs._local_player_hit(info) or not is_instance_valid(e):
		return
	var dmg := float(info.get("final", float(info.get("amount", 1.0)) * Tuning.player_damage_mult))
	var norm := clampf(dmg / maxf(Tuning.enemy_hp_mult, 0.1), 0.0, 5.0)
	_gain(norm * 1.5)
	if active_t > 0.0 and Run.power == "doppelganger" and Game.player and not info.get("proc", false) \
			and str(info.get("source", "")) != "power" and not e.dead:
		var pt: Vector3 = info.get("point", Procs.center_of(e))
		for tp in twin_points(Game.player):
			var from: Vector3 = tp + Vector3.UP * 1.3
			Mk.tracer(get_tree().current_scene, from, pt, def("doppelganger")["color"], 0.04, 0.12)
			Net.queue_fx(SCRIPT_PATH, "fx_twin_shot", [from, pt])
			if is_instance_valid(e) and not e.dead:
				e.take_damage({"amount": dmg * TWIN_ECHO, "point": pt, "dir": (pt - from).normalized(),
					"source": "power", "proc": true, "premultiplied": true, "stagger": false})
	if active_t > 0.0 and Run.power == "berserker" and Game.player and _heal_budget > 0.0:
		var h := minf(_heal_budget, norm * 4.0)
		_heal_budget -= h
		Game.player.heal(h)

func _on_kill(e: Node, info: Dictionary) -> void:
	if int(info.get("peer", Net.local_id())) != Net.local_id():
		return
	_gain(4.0 + (6.0 if is_instance_valid(e) and e.get("elite_mods") is Array and not e.elite_mods.is_empty() else 0.0))

func _on_damaged(amount: float) -> void:
	_gain(amount * 0.35)

# ------------------------------------------------------------------ activation
func activate() -> bool:
	var p: Node = Game.player
	if not ready_to_fire() or p == null or p.dead:
		return false
	charge = 0.0
	active_t = float(def(Run.power)["dur"])
	_tick = 0.0
	_stomp_t = 0.0
	p.power = Run.power
	_apply(Run.power)
	var d := def(Run.power)
	Events.hud_message.emit(str(d["name"]) + "!", 1.6)
	Events.style_event.emit(str(d["name"]), 120.0)
	Sfx.play("boss_spawn", -2.0, 0.0, 1.4)
	p.add_trauma(0.6)
	_announce_fx(p.global_position, d["color"])
	Net.queue_fx(SCRIPT_PATH, "fx_activate", [p.global_position, d["color"]])
	match Run.power:
		"gigantism":
			_roar(p)
		"spectre":
			Sfx.play("teleport", 0.0)
	return true

func _end() -> void:
	active_t = 0.0
	var p: Node = Game.player
	if p != null and is_instance_valid(p):
		p.power = ""
	_apply("")
	Events.hud_message.emit("POWER FADED", 0.8)

## Stat changes of the local player's power (on = id, off = "").
func _apply(id: String) -> void:
	if _applied == id:
		return
	_unapply(_applied)
	_applied = id
	var p: Node = Game.player
	match id:
		"gigantism":
			Run.power_incoming = 0.4
			var bonus := Tuning.max_hp * 2.0
			Tuning.max_hp += bonus
			set_meta("giant_bonus", bonus)
			if p: p.heal(bonus)
		"rapidshot":
			Tuning.fire_rate_mult *= 2.5
			Run.power_damage_mult = 1.25
		"hellfire":
			_speed(1.3)
		"berserker":
			Run.power_melee = 4.0
			Run.power_incoming = 0.5
			_speed(1.35)
			_heal_budget = 0.0
		"spectre":
			Run.power_damage_mult = 1.75
			Run.power_incoming = 0.3
			_speed(1.4)
		"stormcaller":
			Tuning.gravity *= 0.4
		"doppelganger":
			Run.power_incoming = 0.7
	any_active = id != "" or _remote_active()

func _unapply(id: String) -> void:
	var p: Node = Game.player
	match id:
		"gigantism":
			var bonus := float(get_meta("giant_bonus", 0.0))
			Tuning.max_hp -= bonus
			if p and is_instance_valid(p):
				p.hp = minf(p.hp, Tuning.max_hp - p.hard_damage)
				p.hard_damage = minf(p.hard_damage, Tuning.max_hp - 1.0)
				p.eye_bonus = 0.0
		"rapidshot":
			Tuning.fire_rate_mult /= 2.5
		"hellfire":
			_speed(1.0 / 1.3)
		"berserker":
			_speed(1.0 / 1.35)
		"spectre":
			_speed(1.0 / 1.4)
		"stormcaller":
			Tuning.gravity /= 0.4
	Run.power_damage_mult = 1.0
	Run.power_incoming = 1.0
	Run.power_melee = 1.0

func _speed(f: float) -> void:
	Tuning.walk_speed *= f
	Tuning.air_max_speed *= f

func _exit_tree() -> void:
	_apply("")
	any_active = false

# ------------------------------------------------------------------ per frame
func _process(delta: float) -> void:
	var p: Node = Game.player
	if Input.is_action_just_pressed("power") and not get_tree().paused:
		activate()
	if active_t > 0.0:
		active_t -= delta
		if p == null or not is_instance_valid(p) or p.dead or active_t <= 0.0:
			_end()
		else:
			_active_tick(p, delta)
	any_active = active_t > 0.0 or _remote_active()
	_update_fx(delta)
	_update_hud()

func _remote_active() -> bool:
	for pl in Game.players:
		if is_instance_valid(pl) and pl.power != "":
			return true
	return false

func _active_tick(p: Node, delta: float) -> void:
	_tick -= delta
	_heal_budget = minf(25.0, _heal_budget + delta * 25.0)
	var hpm := maxf(Tuning.enemy_hp_mult, 1.0)
	match Run.power:
		"gigantism":
			# camera up to a giant's eyes (kept under the ceiling)
			var want := 6.0
			var from: Vector3 = p.global_position + Vector3.UP * 1.6
			var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * (want + 0.6), Mk.LAYER_WORLD)
			var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				want = maxf(0.0, from.distance_to(hit["position"]) - 0.8)
			p.eye_bonus = lerpf(p.eye_bonus, want, 1.0 - exp(-6.0 * delta))
			_stomp_t -= delta
			if _stomp_t <= 0.0 and p.is_on_floor() and Vector2(p.velocity.x, p.velocity.z).length() > 3.0:
				_stomp_t = 0.55
				_stomp(p, hpm)
		"hellfire":
			if _tick <= 0.0:
				_tick = 0.25
				for e in _enemies_near(p.global_position, 7.0):
					e.take_damage({"amount": 0.55 * hpm, "point": Procs.center_of(e), "dir": Vector3.UP,
						"source": "power", "proc": true, "premultiplied": true, "stagger": false})
		"stormcaller":
			if _tick <= 0.0:
				_tick = 0.33
				var near := _enemies_near(p.global_position, 25.0)
				if not near.is_empty():
					var e: Node = near[randi() % near.size()]
					var c := Procs.center_of(e)
					var sky := c + Vector3(randf_range(-2, 2), 14.0, randf_range(-2, 2))
					fx_bolt(sky, c)
					Net.queue_fx(SCRIPT_PATH, "fx_bolt", [sky, c])
					for e2 in _enemies_near(c, 3.0):
						e2.take_damage({"amount": (2.2 if e2 == e else 1.0) * hpm, "point": Procs.center_of(e2),
							"dir": Vector3.DOWN, "source": "power", "proc": true, "premultiplied": true, "stagger": true})

func _enemies_near(pos: Vector3, r: float) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(pos) < r:
			out.append(e)
	return out

func _stomp(p: Node, hpm: float) -> void:
	var pos: Vector3 = p.global_position
	Sfx.play_at("slam", pos, 2.0)
	p.add_trauma(0.25)
	fx_shock(pos, Color(1.0, 0.6, 0.2), 7.0)
	Net.queue_fx(SCRIPT_PATH, "fx_shock", [pos, Color(1.0, 0.6, 0.2), 7.0])
	for e in _enemies_near(pos, 7.0):
		var away: Vector3 = e.global_position - pos
		away.y = 0.0
		e.knockback(away.normalized() * 8.0 + Vector3.UP * 7.0)
		e.take_damage({"amount": 2.5 * hpm, "point": Procs.center_of(e), "dir": Vector3.DOWN,
			"source": "power", "proc": true, "premultiplied": true, "stagger": true})

## Gigantism roar: everything within 35 m is dragged toward the giant.
func _roar(p: Node) -> void:
	var pos: Vector3 = p.global_position
	for e in _enemies_near(pos, 35.0):
		if e.is_boss:
			continue
		var to: Vector3 = pos - e.global_position
		to.y = 0.0
		var d := to.length()
		if d > 2.0:
			e.knockback(to.normalized() * clampf(d * 0.9, 6.0, 24.0) + Vector3.UP * 6.0)
	fx_shock(pos, Color(1.0, 0.5, 0.1), 35.0)
	Net.queue_fx(SCRIPT_PATH, "fx_shock", [pos, Color(1.0, 0.5, 0.1), 35.0])

## Host + clients: how fast time runs for an enemy at pos (Chronosphere domes of every player).
static func time_factor(pos: Vector3) -> float:
	for pl in Game.players:
		if is_instance_valid(pl) and pl.power == "chronosphere" and not pl.dead \
				and pl.global_position.distance_squared_to(pos) < CHRONO_RADIUS * CHRONO_RADIUS:
			return CHRONO_FACTOR
	return 1.0

# ------------------------------------------------------------------ effects (every peer)
static func _scene() -> Node:
	var ml := Engine.get_main_loop()
	return (ml as SceneTree).current_scene if ml is SceneTree else null

static func fx_activate(pos: Vector3, col: Color) -> void:
	var sc := _scene()
	if sc == null:
		return
	Mk.burst(sc, pos + Vector3.UP, col, 40, 12.0, 0.12, 0.7, Vector3.UP, 180.0, -6.0)
	Mk.flash_light(sc, pos + Vector3.UP * 2.0, col, 8.0, 14.0, 0.3)
	Sfx.play_at("boss_spawn", pos, -6.0)

func _announce_fx(pos: Vector3, col: Color) -> void:
	fx_activate(pos, col)

static func fx_twin_shot(from: Vector3, to: Vector3) -> void:
	var sc := _scene()
	if sc:
		Mk.tracer(sc, from, to, Color(0.3, 1.0, 0.8), 0.04, 0.12)

static func fx_bolt(from: Vector3, to: Vector3) -> void:
	var sc := _scene()
	if sc == null:
		return
	var prev := from
	for k in 5:
		var p := from.lerp(to, float(k + 1) / 5.0)
		if k < 4:
			p += Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1))
		Mk.tracer(sc, prev, p, Color(0.7, 0.9, 1.0), 0.14, 0.18)
		prev = p
	Mk.burst(sc, to, Color(0.6, 0.85, 1.0), 10, 8.0, 0.07, 0.3)
	Mk.flash_light(sc, to, Color(0.5, 0.8, 1.0), 6.0, 10.0, 0.1)
	Sfx.play_at("tesla_zap", to, 0.0)

static func fx_shock(pos: Vector3, col: Color, radius: float) -> void:
	var sc := _scene()
	if sc == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	ring.mesh = tm
	var m := Mk.mat(col, 3.0, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.add_child(ring)
	ring.global_position = pos + Vector3.UP * 0.2
	ring.scale = Vector3.ONE * 0.5
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.35)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.chain().tween_callback(ring.queue_free)
	Mk.burst(sc, pos + Vector3.UP * 0.3, col.darkened(0.3), 14, 7.0, 0.12, 0.5, Vector3.UP, 80.0)

## Per-player looks for the active power (giant avatar, dome, flames, ghosting...). Runs on every peer.
func _update_fx(delta: float) -> void:
	for pl in Game.players:
		if not is_instance_valid(pl):
			continue
		var fx: Node3D = _fx.get(pl)
		if fx == null or not is_instance_valid(fx):
			fx = PowerFX.new()
			fx.player = pl
			pl.add_child(fx)
			_fx[pl] = fx
		fx.update(delta)

# ------------------------------------------------------------------ HUD
func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 3
	add_child(_layer)
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0, 0, 0, 0)
	_layer.add_child(_tint)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -190
	box.offset_right = 190
	box.offset_top = -150
	box.offset_bottom = -104
	box.add_theme_constant_override("separation", 2)
	_layer.add_child(box)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(380, 12)
	_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override("background", bg)
	_bar_fill = StyleBoxFlat.new()
	_bar_fill.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override("fill", _bar_fill)
	box.add_child(_bar)
	_layer.visible = false

func _update_hud() -> void:
	_layer.visible = Run.power != ""
	if not _layer.visible:
		return
	var d := def(Run.power)
	var col: Color = d.get("color", Color.WHITE)
	if active_t > 0.0:
		_bar.value = active_t / float(d["dur"])
		_bar_fill.bg_color = col.lightened(0.3)
		_label.text = "%s  %.1fs" % [d["name"], active_t]
		_label.add_theme_color_override("font_color", col.lightened(0.4))
		var tint := col
		tint.a = 0.10 + 0.03 * sin(Time.get_ticks_msec() * 0.008)
		if Run.power == "spectre":
			tint = Color(0.3, 0.25, 0.45, 0.25)
		_tint.color = tint
	else:
		_tint.color = Color(0, 0, 0, 0)
		var k := charge / cost()
		_bar.value = k
		if k >= 1.0:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01)
			_bar_fill.bg_color = col.lerp(Color.WHITE, pulse * 0.5)
			_label.text = "%s READY  -  PRESS [V]" % d["name"]
			_label.add_theme_color_override("font_color", col.lerp(Color.WHITE, pulse))
		else:
			_bar_fill.bg_color = col.darkened(0.35)
			_label.text = "%s  %d%%" % [d["name"], int(k * 100.0)]
			_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))

# ------------------------------------------------------------------ pre-run pick (co-op sync)
## Every peer -> everyone: this player picked a power (host waits for all before round 1).
static func net_picked(peer: int, id: String) -> void:
	var sc := _scene()
	if sc == null or not ("powers" in sc) or sc.powers == null:
		return
	sc.powers.picked_peers[peer] = id

func local_pick(id: String) -> void:
	Run.power = id
	charge = 0.0
	picked_peers[Net.local_id() if Net.is_online() else 1] = id
	if Net.is_online():
		Net.broadcast_static(SCRIPT_PATH, "net_picked", [Net.local_id(), id])
	Run.save_rejoin()

## Host: players that still have to choose a power.
func waiting_count() -> int:
	if not Net.is_online():
		return 0 if Run.power != "" else 1
	var n := 0
	for peer in Net.players.keys():
		if not picked_peers.has(int(peer)):
			n += 1
	return n
