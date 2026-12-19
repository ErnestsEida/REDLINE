extends Node
class_name Buffs
## 0.8.0 timed power-up buffs for the LOCAL player (main.buffs) + the host's drop/prop spawner.
##   HEALTH +35 HP | QUAD x2 damage 10 s | HASTE +35% move, x2 stamina regen 10 s | AEGIS absorbs 3 hits
##   RICOCHET ROUNDS 12 s: bullet hits arc to a nearby enemy (50%) | EXPLOSIVE ROUNDS 10 s: hits burst
##   BLOODLUST 10 s: hits heal
## HUD: buff chips above the health bar + a soft screen tint. Host: enemies drop power-ups (3%, elites 15%,
## returning bosses always) and every round spawns supply crates + explosive barrels around the arena.

const DURATION := {"quad": 10.0, "haste": 10.0, "ricochet": 12.0, "explosive": 10.0, "bloodlust": 10.0, "aegis": 20.0}
const HITSCAN := ["revolver", "piercer", "sharpshooter", "minigun", "minigun_burn", "shotgun", "rail", "railcannon"]
const MAX_CRATES := 3
const MAX_BARRELS := 8

var timers := {}            # kind -> seconds left
var aegis := 0              # hits left
var _ric_cd := 0.0
var _exp_cd := 0.0
var _heal_budget := 0.0
var _haste_on := false
var _layer: CanvasLayer
var _chips: HBoxContainer
var _tint: ColorRect
var _chip_sig := ""

func _ready() -> void:
	Events.enemy_hit.connect(_on_hit)
	Events.enemy_killed.connect(_on_kill)
	Events.round_started.connect(_on_round_started)
	_layer = CanvasLayer.new()
	_layer.layer = 2
	add_child(_layer)
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0, 0, 0, 0)
	_layer.add_child(_tint)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_chips)

func active(kind: String) -> bool:
	return float(timers.get(kind, 0.0)) > 0.0

func give(kind: String) -> void:
	var p: Node = Game.player
	if p == null:
		return
	var info: Dictionary = PowerUp.KINDS.get(kind, {})
	Events.hud_message.emit(str(info.get("name", kind)) + "!", 1.2)
	Events.style_event.emit("POWER UP", 30.0)
	match kind:
		"health":
			p.heal(35.0)
			return
		"aegis":
			aegis = 3
	timers[kind] = DURATION.get(kind, 10.0)
	_apply()

func _apply() -> void:
	Run.pickup_damage_mult = 2.0 if active("quad") else 1.0
	var want_haste := active("haste")
	if want_haste != _haste_on:
		var f := 1.35 if want_haste else 1.0 / 1.35
		Tuning.walk_speed *= f
		Tuning.air_max_speed *= f
		Tuning.stamina_regen *= (2.0 if want_haste else 0.5)
		_haste_on = want_haste

## Called by Player.take_damage: true = the hit was absorbed by AEGIS.
func absorb_hit() -> bool:
	if aegis <= 0 or not active("aegis"):
		return false
	aegis -= 1
	var p: Node = Game.player
	if p:
		Mk.burst(get_tree().current_scene, p.global_position + Vector3.UP, Color(0.35, 0.55, 1.0), 24, 7.0, 0.08, 0.4, Vector3.UP, 180.0)
		Sfx.play("parry", -4.0)
		p.add_trauma(0.2)
	if aegis <= 0:
		timers.erase("aegis")
	return true

func _process(delta: float) -> void:
	_ric_cd -= delta
	_exp_cd -= delta
	_heal_budget = minf(15.0, _heal_budget + delta * 15.0)
	var changed := false
	for k in timers.keys():
		timers[k] -= delta
		if timers[k] <= 0.0:
			timers.erase(k)
			changed = true
			if k == "aegis":
				aegis = 0
	if changed:
		_apply()
	_update_hud()

func _exit_tree() -> void:
	timers.clear()
	_apply()
	Run.pickup_damage_mult = 1.0

# ------------------------------------------------------------------ hit effects (local player)
func _on_hit(e: Node, info: Dictionary) -> void:
	if info.get("proc", false) or not is_instance_valid(e) or timers.is_empty():
		return
	var src := str(info.get("source", ""))
	if not EnemyBase.is_player_source(src) or int(info.get("peer", Net.local_id())) != Net.local_id():
		return
	var dmg: float = float(info.get("final", info.get("amount", 0.0)))
	if dmg <= 0.0:
		return
	var c: Vector3 = info.get("point", e.global_position + Vector3.UP)
	if active("bloodlust") and Game.player and _heal_budget > 1.0:
		_heal_budget -= 1.0
		Game.player.heal(1.0)
	if active("ricochet") and src in HITSCAN and _ric_cd <= 0.0:
		_ric_cd = 0.06
		var best: Node = null
		var bd := 12.0
		for o in get_tree().get_nodes_in_group("enemy"):
			if o == e or not is_instance_valid(o) or o.dead:
				continue
			var d: float = o.global_position.distance_to(e.global_position)
			if d < bd:
				bd = d
				best = o
		if best:
			var to: Vector3 = best.global_position + Vector3.UP * float(best.body_height) * 0.5
			WeaponNet.tracer(c, to, Color(1.0, 0.82, 0.25), 0.05, 0.12)
			best.take_damage({"amount": dmg * 0.5, "point": to, "dir": (to - c).normalized(), "source": "proc",
				"proc": true, "premultiplied": true})
	if active("explosive") and _exp_cd <= 0.0 and not src in ["explosion", "rocket", "rocket_blast", "barrel"]:
		_exp_cd = 0.12
		Explosion.visual(c, 2.0, Color(1.0, 0.5, 0.1))
		if Net.is_online():
			Net.queue_fx(Explosion.SELF, "visual", [c, 2.0, Color(1.0, 0.5, 0.1)])
		for o in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(o) or o.dead:
				continue
			var oc: Vector3 = o.global_position + Vector3.UP * float(o.body_height) * 0.5
			if oc.distance_to(c) < 2.6 + float(o.body_radius):
				o.take_damage({"amount": dmg * 0.4 + 0.15, "point": oc, "dir": (oc - c).normalized(), "source": "proc",
					"proc": true, "premultiplied": true})
		WorldProp.hit_in_radius(c, 2.6, 0.5)

# ------------------------------------------------------------------ host: drops + props
func _on_kill(e: Node, _info: Dictionary) -> void:
	if (Net.is_online() and not Net.is_host()) or not is_instance_valid(e) or not Run.active:
		return
	var chance := 0.03
	if e.get("elite_mods") is Array and not (e.elite_mods as Array).is_empty():
		chance = 0.15
	if e.has_meta("rotation"):
		chance = 1.0
	if Run.rng.randf() < chance:
		PowerUp.drop(Vector3(e.global_position.x, _floor_y(e.global_position), e.global_position.z))

func _floor_y(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 30.0, Mk.LAYER_WORLD)
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if not hit.is_empty() else p.y

func _on_round_started(n: int) -> void:
	if (Net.is_online() and not Net.is_host()) or Game.map == null or not Game.map.has_method("get_spawn_points"):
		return
	var pts: Array = Game.map.get_spawn_points()
	if pts.is_empty():
		return
	var crates := get_tree().get_nodes_in_group("hittable_prop").filter(func(x): return x.kind == "crate").size()
	var barrels := get_tree().get_nodes_in_group("hittable_prop").filter(func(x): return x.kind == "barrel").size()
	var want_c := mini(1 + n / 8, MAX_CRATES - crates)
	var want_b := mini(2 + n / 6, MAX_BARRELS - barrels)
	for i in want_c + want_b:
		var base: Vector3 = pts[Run.rng.randi() % pts.size()]
		for attempt in 6:
			var a := Run.rng.randf() * TAU
			var p := base + Vector3(cos(a), 0, sin(a)) * Run.rng.randf_range(2.5, 5.0)
			p.y = _floor_y(p + Vector3.UP * 2.0)
			if Game.map.has_method("spawn_point_ok") and not Game.map.spawn_point_ok(p + Vector3.UP * 0.1):
				continue
			if _near_prop(p, 2.0):
				continue
			WorldProp.spawn_prop("crate" if i < want_c else "barrel", p)
			break

func _near_prop(p: Vector3, r: float) -> bool:
	for x in get_tree().get_nodes_in_group("hittable_prop"):
		if x.global_position.distance_to(p) < r:
			return true
	return false

# ------------------------------------------------------------------ HUD
func _update_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	_chips.position = Vector2(vp.x * 0.5 - _chips.size.x * 0.5, vp.y - 196)   # 1.3: above the character power bar
	var sig := ""
	for k in timers:
		sig += "%s%d|" % [k, int(ceil(timers[k] * 4.0))]
	sig += str(aegis)
	if sig != _chip_sig:
		_chip_sig = sig
		for c in _chips.get_children():
			c.queue_free()
		for k in timers:
			var info: Dictionary = PowerUp.KINDS.get(k, {})
			var col: Color = info.get("color", Color.WHITE)
			var chip := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.85)
			sb.border_color = col
			sb.set_border_width_all(2)
			sb.content_margin_left = 8
			sb.content_margin_right = 8
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			chip.add_theme_stylebox_override("panel", sb)
			var l := Label.new()
			var extra := (" x%d" % aegis) if k == "aegis" else ""
			l.text = "%s%s  %.0f" % [str(info.get("name", k)), extra, ceil(timers[k])]
			l.add_theme_font_size_override("font_size", 14)
			l.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.4))
			chip.add_child(l)
			_chips.add_child(chip)
	# soft edge tint of the strongest buff
	if timers.is_empty():
		_tint.color.a = move_toward(_tint.color.a, 0.0, 0.02)
	else:
		var k: String = "quad" if active("quad") else timers.keys()[0]
		var c: Color = PowerUp.KINDS.get(k, {}).get("color", Color.WHITE)
		var pulse := 0.05 + 0.025 * sin(Time.get_ticks_msec() * 0.006)
		_tint.color = Color(c.r, c.g, c.b, pulse)
