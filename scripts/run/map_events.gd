extends Node
class_name MapEvents
## 0.5.0 map events / modifiers. From round 16 on (after round 15) every round rolls a random
## event (two from round 26), so replaying a map is never quite the same:
##   ROCKFALL         rocks rain down on telegraphed red rings (hurts players AND enemies)
##   ENCHANTING RAYS  golden light columns roam the arena: stand inside = 1.5x damage + regen
##   HELLFIRE BEAMS   red sky-lasers sweep across the arena (burn players and enemies)
##   BLOOD MOON       red sky, enemies 20% faster, kills heal double
##   LOW GRAVITY      gravity 55%: huge jumps, long air time
## 1.3 new: ACID RAIN (out in the open = damage), QUAKE (telegraphed ground shockwaves: be airborne),
##   MINEFIELD (blinking mines, anyone sets them off), BLACKOUT (dark arena, flashlight), ELITE SURGE (every
##   new enemy is an elite), FRENZY (players AND enemies 30% faster).
## 1.3 STAGES: I r16-20 one mild event, II r21-25 one from everything, III r26-30 two (one harsh),
##   IV r31+ three (one harsh). Harsh events get stronger with the stage (intensity = stage).
## The pick is seeded from (run seed, round, map, loop): every co-op peer rolls the same events.
## Each peer applies damage to its OWN player; damage to enemies is applied by the host only.
## Events end when the round is cleared.

const FIRST_ROUND := 16
const DOUBLE_ROUND := 26
const TRIPLE_ROUND := 31
const MILD := ["rays", "blood_moon", "low_gravity", "frenzy", "blackout"]
const HARSH := ["rockfall", "hellfire", "acid_rain", "quake", "minefield", "elite_surge"]
const ALL := ["rockfall", "rays", "hellfire", "blood_moon", "low_gravity", "acid_rain", "quake", "minefield",
	"blackout", "elite_surge", "frenzy"]
const STAGE_NAMES := ["", "I", "II", "III", "IV"]
const INFO := {
	"rockfall": ["ROCKFALL", "WATCH FOR THE RED RINGS", Color(1.0, 0.55, 0.25)],
	"rays": ["ENCHANTING RAYS", "STAND IN THE LIGHT: 1.5x DAMAGE + REGEN", Color(1.0, 0.85, 0.35)],
	"hellfire": ["HELLFIRE BEAMS", "DODGE THE SKY LASERS", Color(1.0, 0.2, 0.15)],
	"blood_moon": ["BLOOD MOON", "ENEMIES FASTER, KILLS HEAL DOUBLE", Color(0.9, 0.1, 0.12)],
	"low_gravity": ["LOW GRAVITY", "JUMP HIGHER, FALL SLOWER", Color(0.55, 0.8, 1.0)],
	"acid_rain": ["ACID RAIN", "STAY UNDER COVER", Color(0.55, 1.0, 0.3)],
	"quake": ["QUAKE", "JUMP WHEN THE GROUND SHAKES", Color(0.85, 0.6, 0.35)],
	"minefield": ["MINEFIELD", "WATCH YOUR STEP (THEY HURT ENEMIES TOO)", Color(1.0, 0.3, 0.2)],
	"blackout": ["BLACKOUT", "THE LIGHTS ARE OUT", Color(0.6, 0.6, 0.8)],
	"elite_surge": ["ELITE SURGE", "EVERY NEW ENEMY IS AN ELITE", Color(1.0, 0.75, 0.2)],
	"frenzy": ["FRENZY", "EVERYONE MOVES 30% FASTER", Color(1.0, 0.45, 0.7)],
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
var level := 1                          # 1.3: stage = intensity of harsh events
var _acid_t := 0.0
var _rain: CPUParticles3D
var _quake_t := 0.0
var _quake_warned := false
var _mines: Array[Dictionary] = []      # {pos, node, mat}
var _flashlight: SpotLight3D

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

static func stage_for_round(n: int) -> int:
	if n < FIRST_ROUND:
		return 0
	if n < 21:
		return 1
	if n < DOUBLE_ROUND:
		return 2
	if n < TRIPLE_ROUND:
		return 3
	return 4

static func events_for_round(n: int) -> Array[String]:
	var out: Array[String] = []
	var st := stage_for_round(n)
	if st == 0:
		return out
	var r := RandomNumberGenerator.new()
	r.seed = hash([Run.seed_value, "map_event", n, Run.map_index, Run.loop]) & 0x7fffffff
	var pool: Array = ALL.duplicate()
	if st == 1:
		pool = MILD.duplicate()
	elif st >= 3:
		var h: String = HARSH[r.randi_range(0, HARSH.size() - 1)]   # later stages always bring a harsh one
		out.append(h)
		pool.erase(h)
	var count: int = [0, 1, 1, 2, 3][st]
	while out.size() < count and not pool.is_empty():
		var k := r.randi_range(0, pool.size() - 1)
		out.append(pool[k])
		pool.remove_at(k)
	return out

func _on_round_started(n: int) -> void:
	stop_all()
	if Run.boss_stage:
		return   # 1.6.0: no events in the megaboss arena
	var evs := events_for_round(n)
	if evs.is_empty():
		return
	rng.seed = hash([Run.seed_value, "map_event_fx", n, Run.map_index, Run.loop]) & 0x7fffffff
	level = maxi(1, stage_for_round(n))
	for e in evs:
		start(e)
	# announce after the "ROUND N" banner
	var names: Array[String] = []
	for e in evs:
		names.append(INFO[e][0])
	get_tree().create_timer(1.6, false).timeout.connect(func():
		if not active.is_empty():
			Events.hud_message.emit("EVENT STAGE %s\n%s" % [STAGE_NAMES[level], " + ".join(names)], 2.5)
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
			for i in 3 + (1 if level >= 3 else 0) + (1 if level >= 4 else 0):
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
		"frenzy":
			for k in ["enemy_speed_mult", "walk_speed", "air_max_speed"]:
				_saved["fz_" + k] = Tuning.get(k)
				Tuning.set(k, Tuning.get(k) * 1.3)
		"elite_surge":
			Run.event_elite_surge = true
		"acid_rain":
			_acid_t = 1.5
			_start_rain()
		"quake":
			_quake_t = _quake_interval()
			_quake_warned = false
		"minefield":
			_place_mines(8 + 4 * level)
		"blackout":
			_blackout(true)
	_update_label()

func stop_all() -> void:
	if "blood_moon" in active:
		Tuning.enemy_speed_mult = _saved.get("enemy_speed_mult", Tuning.enemy_speed_mult)
		Tuning.kill_heal = _saved.get("kill_heal", Tuning.kill_heal)
		_tint(false)
	if "low_gravity" in active:
		Tuning.gravity = _saved.get("gravity", Tuning.gravity)
	if "frenzy" in active:
		for k in ["enemy_speed_mult", "walk_speed", "air_max_speed"]:
			Tuning.set(k, _saved.get("fz_" + k, Tuning.get(k)))
	if "blackout" in active:
		_blackout(false)
	Run.event_elite_surge = false
	if _rain and is_instance_valid(_rain):
		_rain.queue_free()
	_rain = null
	for m in _mines:
		if is_instance_valid(m["node"]):
			m["node"].queue_free()
	_mines.clear()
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
	_label.text = ("EVENT %s: " % STAGE_NAMES[clampi(level, 0, 4)] + "  +  ".join(parts)) if not parts.is_empty() else ""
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
	if "acid_rain" in active:
		_tick_acid(delta)
	if "quake" in active:
		_tick_quake(delta)
	if not _mines.is_empty():
		_tick_mines(delta)

func _tick_rocks(delta: float) -> void:
	_rock_t -= delta
	if _rock_t <= 0.0:
		_rock_t = rng.randf_range(0.35, 0.8) / (1.0 + 0.3 * (level - 1))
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

# ------------------------------------------------------------------ 1.3 acid rain
func _start_rain() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_rain = CPUParticles3D.new()
	_rain.amount = 260
	_rain.lifetime = 0.9
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(14, 0.5, 14)
	_rain.position = Vector3(0, 10, 0)
	_rain.direction = Vector3.DOWN
	_rain.spread = 4.0
	_rain.gravity = Vector3(0, -30, 0)
	_rain.initial_velocity_min = 18.0
	_rain.initial_velocity_max = 24.0
	_rain.mesh = Mk.box_mesh(Vector3(0.03, 0.6, 0.03))
	var m := Mk.mat(Color(0.5, 1.0, 0.3), 1.5, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.45
	_rain.material_override = m
	_rain.local_coords = false
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(_rain)

## Is this point under a roof? (ray straight up)
func _covered(pos: Vector3) -> bool:
	var space := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos, pos + Vector3.UP * 60.0, Mk.LAYER_WORLD)
	return not space.intersect_ray(q).is_empty()

func _tick_acid(delta: float) -> void:
	if _rain and is_instance_valid(_rain):
		_rain.global_rotation = Vector3.ZERO
	_acid_t -= delta
	if _acid_t > 0.0:
		return
	_acid_t = 0.5
	var lp := _local_player()
	if lp and not lp.dead and not _covered(lp.global_position + Vector3.UP * 1.7):
		lp.take_damage(1.5 + 0.75 * level, lp.global_position + Vector3.UP * 3.0, "event")
		Events.hud_message.emit("ACID RAIN - TAKE COVER", 0.6)

# ------------------------------------------------------------------ 1.3 quake
func _quake_interval() -> float:
	return maxf(4.5, 9.0 - level) + rng.randf_range(0.0, 2.0)

func _tick_quake(delta: float) -> void:
	_quake_t -= delta
	var lp := _local_player()
	if not _quake_warned and _quake_t <= 1.3:
		_quake_warned = true
		Events.hud_message.emit("QUAKE!  JUMP!", 1.2)
		Sfx.play("boss_spawn" if Sfx.has_sound("boss_spawn") else "slam", -4.0, 0.0, 0.6)
		if lp:
			lp.add_trauma(0.35)
	if _quake_t > 0.0:
		return
	_quake_t = _quake_interval()
	_quake_warned = false
	if lp:
		lp.add_trauma(0.8)
		Powers.fx_shock(lp.global_position, Color(0.85, 0.6, 0.35), 18.0)
		if not lp.dead and lp.is_on_floor():
			lp.take_damage(10.0 + 4.0 * level, lp.global_position + Vector3.DOWN, "event")
			lp.add_impulse(Vector3.UP * 9.0)
	Sfx.play("slam" if Sfx.has_sound("slam") else "explosion", 2.0)
	if Net.is_authority():
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and not e.dead and not e.get("flying") and e.is_on_floor():
				e.knockback(Vector3.UP * 7.0)
				e.take_damage({"amount": 12.0 * level, "point": e.global_position, "dir": Vector3.UP, "source": "event", "stagger": true})

# ------------------------------------------------------------------ 1.3 minefield
func _place_mines(n: int) -> void:
	var b := _bounds()
	var scene := get_tree().current_scene
	var tries := 0
	while _mines.size() < n and tries < n * 6:
		tries += 1
		var xz := Vector2(rng.randf_range(b.position.x + 4, b.end.x - 4), rng.randf_range(b.position.z + 4, b.end.z - 4))
		var g = _ground_at(xz, b.end.y - 1.0)
		if g == null:
			continue
		var m := Mk.mat(Color(1.0, 0.15, 0.1), 3.0, true)
		var node := Mk.cylinder(0.45, 0.14, Mk.mat(Color(0.18, 0.18, 0.2)), g + Vector3.UP * 0.07)
		var dot := Mk.sphere(0.12, m, Vector3.UP * 0.1)
		node.add_child(dot)
		scene.add_child(node)
		_mines.append({"pos": g, "node": node, "mat": m, "ph": rng.randf() * TAU})

func _tick_mines(_delta: float) -> void:
	var blink := 0.5 + 0.5 * sin(_t * 8.0)
	var lp := _local_player()
	for i in range(_mines.size() - 1, -1, -1):
		var mn: Dictionary = _mines[i]
		var pos: Vector3 = mn["pos"]
		mn["mat"].emission_energy_multiplier = 0.5 + 4.0 * blink
		var hit := false
		for pl in Game.players:
			if is_instance_valid(pl) and not pl.dead and pl.global_position.distance_to(pos) < 1.4:
				hit = true
		if not hit:
			for e in get_tree().get_nodes_in_group("enemy"):
				if is_instance_valid(e) and not e.dead and e.global_position.distance_to(pos) < 1.4:
					hit = true
					break
		if not hit:
			continue
		Explosion.visual(pos + Vector3.UP * 0.4, 4.0, Color(1.0, 0.45, 0.15))
		Sfx.play_at("explosion", pos, 0.0)
		if lp and not lp.dead and lp.global_position.distance_to(pos) < 4.0:
			lp.take_damage(18.0 + 6.0 * level, pos, "event")
			lp.add_impulse((lp.global_position - pos).normalized() * 9.0 + Vector3.UP * 9.0)
		_hurt_enemies(pos, 4.5, 30.0 + 15.0 * level)
		if is_instance_valid(mn["node"]):
			mn["node"].queue_free()
		_mines.remove_at(i)

# ------------------------------------------------------------------ 1.3 blackout
func _blackout(on: bool) -> void:
	if map == null:
		return
	for c in map.get_children():
		if c is WorldEnvironment and c.environment:
			var env: Environment = c.environment
			if on:
				_saved["bo_amb"] = env.ambient_light_energy
				_saved["bo_fog"] = env.fog_light_color
				_saved["bo_bg"] = env.background_energy_multiplier
				env.ambient_light_energy *= 0.2
				env.fog_light_color = Color(0.02, 0.02, 0.04)
				env.background_energy_multiplier = 0.15
			else:
				env.ambient_light_energy = _saved.get("bo_amb", env.ambient_light_energy)
				env.fog_light_color = _saved.get("bo_fog", env.fog_light_color)
				env.background_energy_multiplier = _saved.get("bo_bg", env.background_energy_multiplier)
		elif c is DirectionalLight3D:
			if on:
				_saved["bo_sun"] = c.light_energy
				c.light_energy = 0.08
			else:
				c.light_energy = _saved.get("bo_sun", c.light_energy)
	var cam := get_viewport().get_camera_3d()
	if on and cam:
		_flashlight = SpotLight3D.new()
		_flashlight.spot_range = 40.0
		_flashlight.spot_angle = 28.0
		_flashlight.light_energy = 6.0
		_flashlight.light_color = Color(1.0, 0.95, 0.85)
		_flashlight.shadow_enabled = false
		cam.add_child(_flashlight)
	elif not on and _flashlight and is_instance_valid(_flashlight):
		_flashlight.queue_free()
		_flashlight = null
