extends Node
class_name Arsenal
## 0.9.0 visual "arsenal" upgrade cards (main.arsenal). Local player only; projectiles are mirrored to
## co-op peers (WeaponNet.mirror), beams/bursts use WeaponNet FX, enemy effects route through the host.
##   Spectral Daggers (rare)  every 3rd shot (minigun: 8th) also throws piercing ghost daggers
##   Frost Rounds (rare)      hits chill enemies (45% slower for 2 s) with an icy burst
##   Fireworks (rare)         kills launch firework sparks that dive into nearby enemies
##   Micro-Missiles (epic)    every 4th shot (minigun: 12th) fires homing missiles from your shoulder
##   Seeker Drones (epic)     drones hover over your shoulders and laser nearby enemies
##   Cluster Bombs (epic)     your explosions scatter bouncing bomblets
##   Prism Beam (legendary)   every 3rd shot (minigun: 10th) also fires a piercing rainbow beam
##   Singularity (legendary)  kills can tear open a black hole that drags enemies in and grinds them

const SHOT := preload("res://scripts/combat/arsenal_shot.gd")

var _shots := 0
var _drones: Array[Node3D] = []
var _drone_t := 0.0
var _drone_mat: StandardMaterial3D
var _holes: Array[Dictionary] = []    # {node, t, tick}
var _time := 0.0

func _ready() -> void:
	Events.player_fired.connect(_on_fired)
	Events.enemy_hit.connect(_on_hit)
	Events.enemy_killed.connect(_on_kill)
	_drone_mat = Mk.mat(Color(0.4, 1.0, 0.8), 3.0)

func _p() -> Node:
	var p: Node = Game.player
	return p if p != null and is_instance_valid(p) and not p.dead and not p.get("ghost") else null

func _scene() -> Node:
	return get_tree().current_scene

static func _center(e: Node) -> Vector3:
	return e.global_position + Vector3.UP * float(e.body_height) * 0.5

func _enemies_near(pos: Vector3, r: float) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and _center(e).distance_to(pos) < r:
			out.append(e)
	out.sort_custom(func(a, b): return _center(a).distance_to(pos) < _center(b).distance_to(pos))
	return out

func _launch(kind: String, pos: Vector3, vel: Vector3, props: Dictionary) -> Node3D:
	var s: Node3D = SHOT.new()
	s.kind = kind
	s.velocity = vel
	for k in props:
		s.set(k, props[k])
	s.position = pos
	_scene().add_child(s)
	var mp := props.duplicate()
	mp["kind"] = kind
	WeaponNet.mirror(s, SHOT.SELF, mp)
	return s

# ------------------------------------------------------------------ on fire
func _on_fired(weapon_id: String, _variant: int) -> void:
	var p := _p()
	if p == null:
		return
	_shots += 1
	var mini := weapon_id == "minigun"
	var eye: Vector3 = p.camera.global_position
	var fwd: Vector3 = p.aim_forward()
	var right: Vector3 = p.camera.global_basis.x
	var dg := Run.stacks("daggers")
	if dg > 0 and _shots % (8 if mini else 3) == 0:
		for i in dg:
			var off := right * (i - (dg - 1) * 0.5) * 0.35
			_launch("dagger", eye + fwd * 0.8 + off, fwd * 60.0, {"damage": 1.0 + 0.4 * dg, "pierce": 3, "fuse": 2.0})
		WeaponNet.sound("coin_hit" if Sfx.has_sound("coin_hit") else "hit", eye, -10.0)
	var ms := Run.stacks("missiles")
	if ms > 0 and _shots % (12 if mini else 4) == 0:
		for i in ms:
			var side := (-1.0 if i % 2 == 0 else 1.0)
			var pos := eye + right * side * 0.5 + Vector3.UP * 0.35
			_launch("missile", pos, (fwd + Vector3.UP * 0.35 + right * side * 0.4).normalized() * 26.0,
				{"damage": 1.4, "blast": 2.6, "homing": 5.0, "fuse": 3.5})
		Sfx.play("rocket_fire" if Sfx.has_sound("rocket_fire") else "nailgun_alt", -12.0)
	var pr := Run.stacks("prism")
	if pr > 0 and _shots % (10 if mini else 3) == 0:
		_prism(eye, fwd, 2.0 * pr)

func _prism(eye: Vector3, fwd: Vector3, dmg: float) -> void:
	var space := get_viewport().get_world_3d().direct_space_state
	var end := eye + fwd * 120.0
	var wq := PhysicsRayQueryParameters3D.create(eye, end, Mk.LAYER_WORLD)
	var wr := space.intersect_ray(wq)
	if not wr.is_empty():
		end = wr["position"]
	var hit := {}
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead:
			continue
		var c := _center(e)
		var t := clampf((c - eye).dot(fwd), 0.0, eye.distance_to(end))
		if (eye + fwd * t).distance_to(c) < float(e.body_radius) + 0.5 and t > 0.5:
			hit[e] = c
	for e in hit:
		e.take_damage({"amount": dmg, "point": hit[e], "dir": fwd, "source": "arsenal", "proc": true, "stagger": true})
	# rainbow beam: 6 coloured segments, slightly offset
	var from: Vector3 = eye + fwd * 0.6 + Vector3.DOWN * 0.15
	for k in 6:
		var a := from.lerp(end, float(k) / 6.0)
		var b := from.lerp(end, float(k + 1) / 6.0)
		WeaponNet.tracer(a, b, Color.from_hsv(float(k) / 6.0, 0.75, 1.0), 0.08, 0.25)
	WeaponNet.flash(end, Color(1, 1, 1), 4.0, 6.0, 0.1)
	Sfx.play("rail_fire" if Sfx.has_sound("rail_fire") else "hit", -10.0)

# ------------------------------------------------------------------ on hit / kill
func _on_hit(e: Node, info: Dictionary) -> void:
	if info.get("proc", false) or not is_instance_valid(e):
		return
	if not EnemyBase.is_player_source(str(info.get("source", ""))) or int(info.get("peer", Net.local_id())) != Net.local_id():
		return
	var fr := Run.stacks("frost")
	if fr > 0:
		e.apply_chill(1.2 + 0.4 * fr)
		var c: Vector3 = info.get("point", _center(e))
		if randf() < 0.35:
			WeaponNet.burst(c, Color(0.6, 0.9, 1.0), 6, 3.0, 0.06, 0.5, Vector3.UP, 120.0, -2.0)

func _on_kill(e: Node, info: Dictionary) -> void:
	if not is_instance_valid(e) or _p() == null:
		return
	if not EnemyBase.is_player_source(str(info.get("source", ""))) or int(info.get("peer", Net.local_id())) != Net.local_id():
		return
	var c := _center(e)
	var fw := Run.stacks("fireworks")
	if fw > 0:
		var n := 2 + fw
		for i in n:
			var a := TAU * i / n
			_launch("spark", c + Vector3.UP * 0.5, Vector3(cos(a) * 4.0, 14.0, sin(a) * 4.0),
				{"damage": 0.8, "blast": 1.6, "homing": 3.5, "fuse": 2.5, "hue": randf()})
		WeaponNet.burst(c, Color.from_hsv(randf(), 0.7, 1.0), 16, 8.0, 0.07, 0.5, Vector3.UP, 70.0)
	var sg := Run.stacks("singularity")
	if sg > 0 and randf() < 0.1 + 0.05 * sg and _holes.size() < 2:
		_open_hole(c)

# ------------------------------------------------------------------ explosions (Explosion.explode hook)
func on_player_explosion(pos: Vector3, radius: float, source: String) -> void:
	var cb := Run.stacks("cluster")
	if cb <= 0 or source in ["arsenal", "barrel"] or _p() == null:
		return
	for i in 3 * cb:
		var a := randf() * TAU
		_launch("bomblet", pos + Vector3.UP * 0.4, Vector3(cos(a) * randf_range(4.0, 8.0), randf_range(6.0, 10.0), sin(a) * randf_range(4.0, 8.0)),
			{"damage": 1.0, "blast": 2.2, "fuse": randf_range(0.6, 0.9)})

# ------------------------------------------------------------------ singularity
func _open_hole(c: Vector3) -> void:
	var root := Node3D.new()
	var core := Mk.sphere(0.6, Mk.mat(Color(0.02, 0.0, 0.05)))
	root.add_child(core)
	var rm := Mk.mat(Color(0.7, 0.2, 1.0), 4.0)
	for k in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.0 + k * 0.5
		tm.outer_radius = 1.12 + k * 0.5
		ring.mesh = tm
		ring.material_override = rm
		ring.rotation.x = 0.4 + k * 0.9
		root.add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.2, 1.0)
	l.light_energy = 3.0
	l.omni_range = 9.0
	root.add_child(l)
	root.position = c + Vector3.UP * 0.5
	_scene().add_child(root)
	WeaponNet.burst(c, Color(0.7, 0.2, 1.0), 30, 10.0, 0.08, 0.6, Vector3.UP, 180.0, 0.0)
	_holes.append({"node": root, "t": 2.5 + 0.5 * Run.stacks("singularity"), "tick": 0.0})
	Events.style_event.emit("SINGULARITY", 80.0)

# ------------------------------------------------------------------ passive
func _physics_process(delta: float) -> void:
	_time += delta
	var p := _p()
	_tick_drones(delta, p)
	for i in range(_holes.size() - 1, -1, -1):
		var h: Dictionary = _holes[i]
		var node: Node3D = h["node"]
		h["t"] -= delta
		h["tick"] -= delta
		if is_instance_valid(node):
			node.rotate_y(delta * 6.0)
			node.scale = Vector3.ONE * (1.0 + 0.1 * sin(_time * 12.0))
			if h["tick"] <= 0.0:
				h["tick"] = 0.25
				for e in _enemies_near(node.global_position, 9.0):
					var to: Vector3 = node.global_position - _center(e)
					e.knockback(to.normalized() * minf(12.0, to.length() * 3.0) + Vector3.UP * 1.0)
					if to.length() < 3.0:
						e.take_damage({"amount": 0.6, "point": _center(e), "dir": to.normalized(), "source": "arsenal", "proc": true})
				WeaponNet.burst(node.global_position, Color(0.7, 0.2, 1.0), 6, 3.0, 0.06, 0.4, Vector3.UP, 180.0, 0.0)
		if h["t"] <= 0.0:
			if is_instance_valid(node):
				WeaponNet.flash(node.global_position, Color(0.8, 0.3, 1.0), 6.0, 10.0, 0.2)
				node.queue_free()
			_holes.remove_at(i)

func _tick_drones(delta: float, p: Node) -> void:
	var want := Run.stacks("drones") if p != null else 0
	while _drones.size() < want:
		var d := Node3D.new()
		d.add_child(Mk.box(Vector3(0.28, 0.08, 0.28), Mk.mat(Color(0.25, 0.27, 0.3))))
		d.add_child(Mk.sphere(0.09, _drone_mat, Vector3(0, -0.06, -0.08)))
		for s in [-1.0, 1.0]:
			d.add_child(Mk.box(Vector3(0.3, 0.02, 0.06), Mk.mat(Color(0.6, 0.6, 0.65)), Vector3(s * 0.22, 0.05, 0)))
		_scene().add_child(d)
		_drones.append(d)
	while _drones.size() > want:
		_drones.pop_back().queue_free()
	if want == 0:
		return
	for i in _drones.size():
		var a := _time * 1.5 + TAU * i / _drones.size()
		_drones[i].global_position = p.global_position + Vector3(cos(a) * 1.1, 2.3 + 0.12 * sin(_time * 3.0 + i), sin(a) * 1.1)
	_drone_t -= delta
	if _drone_t > 0.0:
		return
	_drone_t = 0.9 / maxf(1.0, float(want) * 0.7)
	var d: Node3D = _drones[randi() % _drones.size()]
	var space := get_viewport().get_world_3d().direct_space_state
	for e in _enemies_near(d.global_position, 25.0):
		var c := _center(e)
		var q := PhysicsRayQueryParameters3D.create(d.global_position, c, Mk.LAYER_WORLD)
		if not space.intersect_ray(q).is_empty():
			continue
		WeaponNet.tracer(d.global_position, c, Color(0.4, 1.0, 0.8), 0.04, 0.1)
		e.take_damage({"amount": 0.6 + 0.05 * Run.round, "point": c, "dir": (c - d.global_position).normalized(), "source": "arsenal", "proc": true})
		break

func _exit_tree() -> void:
	for d in _drones:
		if is_instance_valid(d):
			d.queue_free()
