class_name MegabossBase
extends BossBase
## 1.7.0: shared plumbing of every MEGABOSS (Abaddon, Seraph-9, Xal'Thuun, the Maw).
##   - the megaboss body itself has NO hitboxes and can't be moved; damage comes through PART entities
##     (scripts/enemies/megaboss/part.gd + kinds) that pass it on with apply_part_damage()
##   - phases are driven by the fight (call go_phase(n)), not by hp thresholds unless a subclass wants it
##   - attack params are mirrored to co-op puppets (set_params), HUD lines too (msg)
##   - death: the model stays behind for a death sequence; everyone is healed and paid
## Subclasses: _part_added(p), _part_destroyed(p, info), _after_part_damage(), _death_motion(model, tween).

const REWARD_STYLE := 1500.0

var parts: Array = []
var _p := {}                    # current attack params (mirrored to puppets)
var _hit_t := {}                # player -> last tick time (continuous hazards)
var _yaw_goal := 0.0
var _model: Node3D
var _n := {}                    # model node name -> Node3D
var _mats := {}                 # emissive override slot -> material

func _init() -> void:
	super._init()
	flying = true
	move_speed = 0.0
	phase_thresholds = []
	head_radius = 0.5
	body_radius = 1.0
	hit_radius = 1.0
	body_height = 6.0

func _ready() -> void:
	super._ready()
	add_to_group("megaboss")
	collision_layer = 0
	for c in get_children():
		if c is Area3D and c.has_meta("enemy"):
			c.collision_layer = 0          # only its parts can be shot
	damage_taken_mult = 0.0
	_base_dtm = 0.0
	if player:
		player.add_trauma(0.6)

func knock_scale() -> float:
	return 0.0

func _should_face_player() -> bool:
	return false

## Loads a Blender model under `visual`, indexes its nodes and swaps the emissive slots for animated materials.
func load_model(path: String, emissive: Dictionary) -> Node3D:
	var scene: PackedScene = load(path)
	_model = scene.instantiate()
	_model.name = "Model"
	visual.add_child(_model)
	for nd in _model.find_children("*", "Node3D", true, false):
		_n[str(nd.name)] = nd
	for key in emissive:
		_mats[key] = Mk.mat(emissive[key], 4.0)
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var key := str(sm.resource_name) if sm else ""
			if _mats.has(key):
				mi.set_surface_override_material(i, _mats[key])
	return _model

# ------------------------------------------------------------------ helpers
func _floor_at(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)

func _pick_target() -> Node:
	var list := EnemyNet.players_alive()
	if list.is_empty():
		return player
	return list[randi() % list.size()]

func set_params(d: Dictionary) -> void:
	_p = d
	EnemyNet.event(self, "_net_params", [d])

func _net_params(d: Dictionary) -> void:
	_p = d

func hurt_tick(pl: Node, every: float) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_hit_t.get(pl, -9.0)) < every:
		return false
	_hit_t[pl] = now
	return true

## HUD line on every peer.
func msg(text: String, time := 2.0) -> void:
	Events.hud_message.emit(text, time)
	EnemyNet.event(self, "_net_msg", [text, time])

func _net_msg(text: String, time: float) -> void:
	Events.hud_message.emit(text, time)

func chest_point() -> Vector3:
	return global_position + Vector3.UP * 20.0

func head_position() -> Vector3:
	return chest_point()

## Big ground impact (every peer).
func impact_fx(c: Vector3, size := 1.0, color := Color(1.0, 0.4, 0.1)) -> void:
	EnemyNet.event(self, "_impact_fx", [c, size, color])
	_impact_fx(c, size, color)

func _impact_fx(c: Vector3, size: float, color := Color(1.0, 0.4, 0.1)) -> void:
	var scene := get_tree().current_scene
	Mk.burst(scene, c + Vector3.UP * 0.5, Color(0.25, 0.2, 0.2), int(60 * size), 16.0 * size, 0.35, 1.2, Vector3.UP, 70.0, -14.0)
	Mk.burst(scene, c + Vector3.UP * 0.5, color, int(30 * size), 12.0 * size, 0.15, 0.6, Vector3.UP, 90.0, -8.0)
	Mk.flash_light(scene, c + Vector3.UP * 2.0, color.lightened(0.2), 8.0, 26.0 * size, 0.3)
	if Sfx.has_sound("boss_slam"):
		Sfx.play_at("boss_slam", c, 6.0)
	elif Sfx.has_sound("brute_slam"):
		Sfx.play_at("brute_slam", c, 6.0)
	var lp: Node = Game.player
	if lp and is_instance_valid(lp):
		lp.add_trauma(clampf(1.0 - lp.global_position.distance_to(c) / 60.0, 0.15, 0.8) * size)

# ------------------------------------------------------------------ parts
func on_part_added(p: Node) -> void:
	parts.append(p)
	_part_added(p)

func on_part_destroyed(p: Node, info: Dictionary) -> void:
	parts.erase(p)
	if net_puppet:
		return
	_part_destroyed(p, info)

func _part_added(_p_node: Node) -> void:
	pass

func _part_destroyed(_p_node: Node, _info: Dictionary) -> void:
	pass

func parts_of(kind: String) -> Array:
	return parts.filter(func(x): return is_instance_valid(x) and not x.dead and x.enemy_id == kind)

## Damage from a forwarding part (host).
func apply_part_damage(_p_node: Node, amount: float, info: Dictionary) -> void:
	if dead or net_puppet:
		return
	hp -= amount
	_flash = 1.0
	_after_part_damage()
	if hp <= 0.01:   # (float drift: a part with exactly the boss's hp leaves ~1e-13)
		hp = 0.0
		die(info)

func _after_part_damage() -> void:
	pass

func spawn_part(script: Script, pos: Vector3, hp_units: float, props := {}) -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var e: Node = script.new()
	e.max_hp = hp_units / maxf(Tuning.enemy_hp_mult, 0.001)
	e.titan = self
	for k in props:
		e.set(k, props[k])
	e.position = pos
	scene.add_child(e)
	return e

func retire_part(p: Node) -> void:
	if p != null and is_instance_valid(p) and not p.dead:
		parts.erase(p)
		p.retire()

func retire_parts(kind := "") -> void:
	for p in parts.duplicate():
		if kind == "" or (is_instance_valid(p) and p.enemy_id == kind):
			retire_part(p)

## Enter phase n now (host).
func go_phase(n: int) -> void:
	if dead or phase >= n:
		return
	phase = n
	_enter_phase(n)

## Minions (cap 10 alive besides the parts).
func summon(scripts: Array, count: int) -> void:
	var alive := get_tree().get_nodes_in_group("enemy").filter(func(e): return not e.is_boss and not (e.has_method("retire"))).size()
	if alive >= 10:
		return
	var pts: Array = Game.map.get_spawn_points() if Game.map else []
	pts.shuffle()
	var scene := get_tree().current_scene
	for k in mini(count, pts.size()):
		var script: Script = scripts[k % scripts.size()]
		var air: bool = EnemyRegistry.TYPES.any(func(t): return t["path"] == script.resource_path and t["flying"])
		if scene.has_method("spawn_enemy"):
			scene.spawn_enemy(script, pts[k] + (Vector3.UP * 6.0 if air else Vector3.ZERO), [])
		EnemyNet.event(self, "_summon_fx", [pts[k]])
		_summon_fx(pts[k])

func _summon_fx(pos: Vector3) -> void:
	Mk.burst(get_tree().current_scene, pos + Vector3.UP, Color(1.0, 0.3, 0.1), 30, 10.0, 0.15, 0.7, Vector3.UP, 60.0)

# ------------------------------------------------------------------ puppets
func net_extra(d: Dictionary) -> void:
	EnemyNet.apply_target(self, d)
	_net_extra(d)

func _net_extra(_d: Dictionary) -> void:
	pass

# ------------------------------------------------------------------ death
func die(info: Dictionary) -> void:
	if dead:
		return
	retire_parts()
	parts.clear()
	if _model != null and is_instance_valid(_model):   # the body stays behind for its death sequence
		var scene := get_tree().current_scene
		var xf := _model.global_transform
		visual.remove_child(_model)
		scene.add_child(_model)
		_model.global_transform = xf
		_on_model_detached()
		_death_sequence(_model)
	if Game.player and is_instance_valid(Game.player) and not Game.player.dead:
		Game.player.heal(9999.0)
	Run.style_points += REWARD_STYLE
	Events.hud_message.emit("%s HAS FALLEN\n+%d STYLE  ·  FULLY HEALED" % [boss_name.split(",")[0], int(REWARD_STYLE)], 5.0)
	super.die(info)

func _on_model_detached() -> void:
	pass

func _death_sequence(m: Node3D) -> void:
	var scene := get_tree().current_scene
	var tw := m.create_tween()
	for k in 6:
		tw.tween_callback(func():
			if not is_instance_valid(m):
				return
			var p := m.global_position + Vector3(randf_range(-14, 14), randf_range(6, 36), randf_range(-8, 8))
			Mk.burst(scene, p, Color(1.0, 0.45, 0.1), 50, 18.0, 0.3, 1.2, Vector3.UP, 180.0, -10.0)
			Mk.flash_light(scene, p, Color(1.0, 0.5, 0.2), 12.0, 50.0, 0.4)
			if Sfx.has_sound("explosion"):
				Sfx.play_at("explosion", p, 6.0)
			if Game.player:
				Game.player.add_trauma(0.4))
		tw.tween_interval(0.45)
	_death_motion(m, tw)
	tw.tween_callback(m.queue_free)

## Override: how the body leaves (default: sinks 80 m).
func _death_motion(m: Node3D, tw: Tween) -> void:
	tw.tween_property(m, "position:y", m.position.y - 80.0, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
