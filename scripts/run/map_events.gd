extends Node
class_name MapEvents
## 0.5.0 map events / modifiers. From round 16 on (after round 15) every round rolls a random
## event (two from round 26), so replaying a map is never quite the same:
##   ROCKFALL         rocks rain down on telegraphed red rings (hurts players AND enemies)
##   ENCHANTING RAYS  golden light columns roam the arena: stand inside = 1.5x damage + regen
##   HELLFIRE BEAMS   red sky-lasers sweep across the arena (burn players and enemies)
##   BLOOD MOON       red sky, enemies 20% faster, kills heal double
##   LOW GRAVITY      gravity 55%: huge jumps, long air time
## The pick is seeded from (run seed, round, map, loop): every co-op peer rolls the same events.
## Each peer applies damage to its OWN player; damage to enemies is applied by the host only.
## Events end when the round is cleared.

const FIRST_ROUND := 16
const DOUBLE_ROUND := 26
const ALL := ["rockfall", "rays", "hellfire", "blood_moon", "low_gravity"]
const INFO := {
	"rockfall": ["ROCKFALL", "WATCH FOR THE RED RINGS", Color(1.0, 0.55, 0.25)],
	"rays": ["ENCHANTING RAYS", "STAND IN THE LIGHT: 1.5x DAMAGE + REGEN", Color(1.0, 0.85, 0.35)],
	"hellfire": ["HELLFIRE BEAMS", "DODGE THE SKY LASERS", Color(1.0, 0.2, 0.15)],
	"blood_moon": ["BLOOD MOON", "ENEMIES FASTER, KILLS HEAL DOUBLE", Color(0.9, 0.1, 0.12)],
	"low_gravity": ["LOW GRAVITY", "JUMP HIGHER, FALL SLOWER", Color(0.55, 0.8, 1.0)],
}

var map: Node = null
var active: Array[String] = []
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _rock_t := 0.0
var _rocks: Array[Dictionary] = []     # {pos, t, ring, rock}
var _beams: Array[Dictionary] = []     # {kind, node, phase, speed, radius, tick}
var _in_ray := false
var _ray_heal_t := 0.0
var _saved := {}
var _label: Label
var _rock_mat: StandardMaterial3D

func _ready() -> void:
	Events.round_started.connect(_on_round_started)
	Events.round_cleared.connect(func(_n): stop_all())
	Events.run_ended.connect(func(_s): stop_all())
	var cl := CanvasLayer.new()
	cl.layer = 3
	add_child(cl)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-300, 92)
	_label.size = Vector2(600, 30)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_label)
	_rock_mat = Mk.mat(Color(0.35, 0.28, 0.25))

static func events_for_round(n: int) -> Array[String]:
	var out: Array[String] = []
	if n < FIRST_ROUND:
		return out
	var r := RandomNumberGenerator.new()
	r.seed = hash([Run.seed_value, "map_event", n, Run.map_index, Run.loop]) & 0x7fffffff
	var pool: Array = ALL.duplicate()
	var count := 2 if n >= DOUBLE_ROUND else 1
	for i in count:
		var k := r.randi_range(0, pool.size() - 1)
		out.append(pool[k])
		pool.remove_at(k)
	return out

func _on_round_started(n: int) -> void:
	stop_all()
	var evs := events_for_round(n)
	if evs.is_empty():
		return
	rng.seed = hash([Run.seed_value, "map_event_fx", n, Run.map_index, Run.loop]) & 0x7fffffff
	for e in evs:
		start(e)
	# announce after the "ROUND N" banner
	var names: Array[String] = []
	for e in evs:
		names.append(INFO[e][0])
	get_tree().create_timer(1.6, false).timeout.connect(func():
		if not active.is_empty():
			Events.hud_message.emit("EVENT: " + " + ".join(names), 2.5)
			Sfx.play("boss_spawn" if Sfx.has_sound("boss_spawn") else "round_start", -6.0))

func start(e: String) -> void:
	if e in active:
		return
	active.append(e)
	_t = 0.0
	match e:
		"rays":
			for i in 2:
				_add_beam("rays", 3.5, 0.06 + 0.02 * i, Color(1.0, 0.85, 0.35, 0.22))
		"hellfire":
			for i in 3:
				_add_beam("hellfire", 1.6, 0.11 + 0.03 * i, Color(1.0, 0.15, 0.1, 0.35))
		"blood_moon":
			_saved["enemy_speed_mult"] = Tuning.enemy_speed_mult
			_saved["kill_heal"] = Tuning.kill_heal
			Tuning.enemy_speed_mult *= 1.2
			Tuning.kill_heal *= 2.0
			_tint(true)
		"low_gravity":
			_saved["gravity"] = Tuning.gravity
			Tuning.gravity *= 0.55
	_update_label()

func stop_all() -> void:
	if "blood_moon" in active:
		Tuning.enemy_speed_mult = _saved.get("enemy_speed_mult", Tuning.enemy_speed_mult)
		Tuning.kill_heal = _saved.get("kill_heal", Tuning.kill_heal)
		_tint(false)
	if "low_gravity" in active:
		Tuning.gravity = _saved.get("gravity", Tuning.gravity)
	_set_ray_buff(false)
	for b in _beams:
		if is_instance_valid(b["node"]):
			b["node"].queue_free()
	for r in _rocks:
		for k in ["ring", "rock"]:
			if is_instance_valid(r[k]):
				r[k].queue_free()
	_beams.clear()
	_rocks.clear()
	active.clear()
	_saved.clear()
	_update_label()

func _exit_tree() -> void:
	stop_all()

func _update_label() -> void:
	if _label == null:
		return
	var parts: Array[String] = []
	for e in active:
		parts.append(INFO[e][0])
	_label.text = ("EVENT: " + "  +  ".join(parts)) if not parts.is_empty() else ""
	if not active.is_empty():
		_label.add_theme_color_override("font_color", INFO[active[0]][2])

# ------------------------------------------------------------------ helpers
func _bounds() -> AABB:
	if map and map.has_method("get_bounds"):
		return map.get_bounds()
	return AABB(Vector3(-30, 0, -30), Vector3(60, 20, 60))

func _players() -> Array:
	var ps := get_tree().get_nodes_in_group("player").filter(func(p): return is_instance_valid(p) and not p.dead)
	ps.sort_custom(func(a, b): return int(a.get("owner_peer")) < int(b.get("owner_peer")))
	return ps

func _local_player() -> Node:
	return Game.player if Game.player != null and is_instance_valid(Game.player) else null

func _ground_at(xz: Vector2, from_y: float) -> Variant:
	var space := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(xz.x, from_y, xz.y), Vector3(xz.x, from_y - 80.0, xz.y), Mk.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else null

func _hurt_enemies(center: Vector3, radius: float, dmg: float, vertical := false) -> void:
	if not Net.is_authority():
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.global_position - center
		if vertical:
			d.y = 0.0
		if d.length() < radius:
			e.take_damage({"amount": dmg, "point": e.global_position, "dir": Vector3.DOWN, "source": "event", "stagger": true})

# ------------------------------------------------------------------ per-frame
func _physics_process(delta: float) -> void:
	if active.is_empty():
		return
	_t += delta
	if "rockfall" in active:
		_tick_rocks(delta)
	if not _beams.is_empty():
		_tick_beams(delta)

func _tick_rocks(delta: float) -> void:
	_rock_t -= delta
	if _rock_t <= 0.0:
		_rock_t = rng.randf_range(0.35, 0.8)
		var ps := _players()
		var b := _bounds()
		var xz: Vector2
		if not ps.is_empty() and rng.randf() < 0.7:
			var p: Node3D = ps[rng.randi() % ps.size()]
			var v: Vector3 = p.global_position + Vector3(p.velocity.x, 0, p.velocity.z) * 0.6
			xz = Vector2(v.x, v.z) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
		else:
			xz = Vector2(rng.randf_range(b.position.x, b.end.x), rng.randf_range(b.position.z, b.end.z))
		var top := b.end.y - 1.0
		var ref_y: float = ps[0].global_position.y + 25.0 if not ps.is_empty() else top
		var g = _ground_at(xz, minf(top, ref_y))
		if g != null:
			_spawn_rock(g)
	var scene := get_tree().current_scene
	for i in range(_rocks.size() - 1, -1, -1):
		var r: Dictionary = _rocks[i]
		r["t"] += delta
		var k: float = r["t"] / 1.1
		if is_instance_valid(r["rock"]):
			r["rock"].global_position = r["pos"] + Vector3.UP * (28.0 * (1.0 - k * k) + 1.0)
			r["rock"].rotation += Vector3(3.0, 2.0, 1.0) * delta
		if is_instance_valid(r["ring"]):
			r["ring"].scale = Vector3.ONE * (0.6 + 0.4 * k)
		if k >= 1.0:
			var pos: Vector3 = r["pos"]
			Explosion.visual(pos + Vector3.UP * 0.5, 3.0, Color(0.8, 0.55, 0.35))
			Mk.burst(scene, pos + Vector3.UP * 0.4, Color(0.45, 0.38, 0.33), 18, 8.0, 0.15, 0.7, Vector3.UP, 60.0)
			Sfx.play_at("slam" if Sfx.has_sound("slam") else "explosion", pos, -2.0)
			var lp := _local_player()
			if lp and not lp.dead and lp.global_position.distance_to(pos) < 3.2:
				lp.take_damage(22.0, pos, "event")
				lp.add_impulse((lp.global_position - pos).normalized() * 8.0 + Vector3.UP * 6.0)
			_hurt_enemies(pos, 3.5, 45.0)
			for key in ["ring", "rock"]:
				if is_instance_valid(r[key]):
					r[key].queue_free()
			_rocks.remove_at(i)

func _spawn_rock(pos: Vector3) -> void:
	var scene := get_tree().current_scene
	var rm := Mk.mat(Color(1.0, 0.2, 0.1), 2.0, true)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color.a = 0.6
	var ring := Mk.cylinder(3.2, 0.05, rm, pos + Vector3.UP * 0.06)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(ring)
	var rock := Mk.box(Vector3(1.8, 1.5, 1.7), _rock_mat, pos + Vector3.UP * 29.0)
	scene.add_child(rock)
	_rocks.append({"pos": pos, "t": 0.0, "ring": ring, "rock": rock})

func _add_beam(kind: String, radius: float, speed: float, col: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b := _bounds()
	var h := b.size.y + 20.0
	var node := Mk.cylinder(radius, h, m, Vector3(0, b.position.y + h * 0.5 - 5.0, 0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var core := Mk.cylinder(radius * 0.25, h, m)
	node.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Color(col.r, col.g, col.b)
	light.light_energy = 2.0
	light.omni_range = radius * 4.0
	light.shadow_enabled = false
	node.add_child(light)
	get_tree().current_scene.add_child(node)
	_beams.append({"kind": kind, "node": node, "phase": rng.randf() * TAU, "phase2": rng.randf() * TAU,
		"speed": speed, "radius": radius, "tick": 0.0, "light": light})

## Beam positions follow slow Lissajous paths over the inner 70% of the arena (same on every peer).
func _beam_pos(bm: Dictionary) -> Vector2:
	if bm.has("pin"):
		return bm["pin"]   # tests
	var b := _bounds()
	var c := Vector2(b.get_center().x, b.get_center().z)
	var ext := Vector2(b.size.x, b.size.z) * 0.35
	var s: float = bm["speed"]
	return c + Vector2(sin(_t * s * TAU * 0.6 + bm["phase"]) * ext.x, sin(_t * s * TAU * 0.43 + bm["phase2"]) * ext.y)

func _tick_beams(delta: float) -> void:
	var lp := _local_player()
	var in_ray := false
	for bm in _beams:
		var node: Node3D = bm["node"]
		if not is_instance_valid(node):
			continue
		var xz := _beam_pos(bm)
		node.global_position = Vector3(xz.x, node.global_position.y, xz.y)
		var r: float = bm["radius"]
		var pulse := 1.0 + 0.08 * sin(_t * 9.0)
		node.scale = Vector3(pulse, 1.0, pulse)
		var lp_in := false
		if lp and not lp.dead:
			var pxz := Vector2(lp.global_position.x, lp.global_position.z)
			lp_in = pxz.distance_to(xz) < r
		bm["tick"] -= delta
		if bm["kind"] == "rays":
			in_ray = in_ray or lp_in
		elif bm["tick"] <= 0.0:
			bm["tick"] = 0.35
			if lp_in:
				lp.take_damage(9.0, Vector3(xz.x, lp.global_position.y, xz.y), "event")
				Mk.burst(get_tree().current_scene, lp.global_position + Vector3.UP, Color(1.0, 0.3, 0.1), 8, 5.0, 0.08, 0.4)
			_hurt_enemies(Vector3(xz.x, 0, xz.y), r + 0.5, 14.0, true)
			Mk.burst(get_tree().current_scene, Vector3(xz.x, lp.global_position.y if lp else 0.0, xz.y), Color(1.0, 0.25, 0.1), 4, 4.0, 0.08, 0.35, Vector3.UP, 30.0)
	_set_ray_buff(in_ray)
	if _in_ray and lp:
		_ray_heal_t -= delta
		if _ray_heal_t <= 0.0:
			_ray_heal_t = 0.5
			lp.heal(3.0)

func _set_ray_buff(on: bool) -> void:
	if on == _in_ray:
		return
	_in_ray = on
	if on:
		Run.event_damage_mult = 1.5
		Tuning.player_damage_mult *= 1.5
		Events.hud_message.emit("ENCHANTED  x1.5 DAMAGE", 0.8)
		Sfx.play("upgrade_pick" if Sfx.has_sound("upgrade_pick") else "round_start", -10.0)
	else:
		Run.event_damage_mult = 1.0
		Tuning.player_damage_mult /= 1.5

# ------------------------------------------------------------------ blood moon
func _tint(on: bool) -> void:
	if map == null:
		return
	for c in map.get_children():
		if c is WorldEnvironment and c.environment:
			var env: Environment = c.environment
			if on:
				_saved["fog"] = env.fog_light_color
				_saved["amb"] = env.ambient_light_color
				env.fog_light_color = Color(0.55, 0.05, 0.05)
				env.ambient_light_color = Color(0.9, 0.25, 0.2)
			else:
				env.fog_light_color = _saved.get("fog", env.fog_light_color)
				env.ambient_light_color = _saved.get("amb", env.ambient_light_color)
		elif c is DirectionalLight3D:
			if on:
				_saved["sun"] = c.light_color
				c.light_color = Color(1.0, 0.3, 0.25)
			else:
				c.light_color = _saved.get("sun", c.light_color)
