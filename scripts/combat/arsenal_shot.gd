extends Node3D
## 0.9.0 "arsenal" projectiles from upgrade cards: spectral daggers, micro-missiles, firework sparks,
## cluster bomblets. Simulated by the shooter (like rockets); other co-op peers see a ghost via
## WeaponNet.mirror (physics off on ghosts). Damage is a player hit flagged proc (no on-hit chains).

const SELF := "res://scripts/combat/arsenal_shot.gd"
const COLORS := {"dagger": Color(0.55, 0.85, 1.0), "missile": Color(1.0, 0.55, 0.2), "spark": Color(1.0, 0.4, 0.9),
	"bomblet": Color(1.0, 0.75, 0.2)}

var kind := "dagger"
var velocity := Vector3.ZERO
var damage := 1.0
var pierce := 0              # daggers: enemies it passes through
var blast := 0.0             # >0: explodes with this radius
var homing := 0.0            # turn rate (rad/s)
var fuse := 3.0              # life / bomblet timer
var hue := 0.0               # fireworks
var _hit := {}
var _trail_t := 0.0
var _mesh: Node3D
var _col := Color.WHITE

func _ready() -> void:
	_col = COLORS.get(kind, Color.WHITE)
	if kind == "spark":
		_col = Color.from_hsv(hue, 0.8, 1.0)
	var m := Mk.mat(_col, 4.0)
	_mesh = Node3D.new()
	add_child(_mesh)
	match kind:
		"dagger":
			var blade := Mk.box(Vector3(0.05, 0.02, 0.7), m)
			_mesh.add_child(blade)
			_mesh.add_child(Mk.box(Vector3(0.22, 0.03, 0.05), Mk.mat(Color(1, 1, 1), 2.0), Vector3(0, 0, 0.3)))
		"missile":
			_mesh.add_child(Mk.box(Vector3(0.09, 0.09, 0.4), Mk.mat(Color(0.8, 0.8, 0.85))))
			_mesh.add_child(Mk.box(Vector3(0.07, 0.07, 0.1), m, Vector3(0, 0, 0.24)))
			_mesh.add_child(Mk.box(Vector3(0.26, 0.02, 0.08), Mk.mat(Color(0.5, 0.5, 0.55)), Vector3(0, 0, 0.14)))
		"spark":
			_mesh.add_child(Mk.sphere(0.12, m))
		"bomblet":
			_mesh.add_child(Mk.sphere(0.14, Mk.mat(Color(0.15, 0.15, 0.15))))
			_mesh.add_child(Mk.sphere(0.06, m, Vector3(0, 0.12, 0)))
	var l := OmniLight3D.new()
	l.light_color = _col
	l.light_energy = 1.2
	l.omni_range = 3.0
	l.shadow_enabled = false
	add_child(l)

func _process(delta: float) -> void:
	if velocity.length() > 0.1:
		var fwd := velocity.normalized()
		if absf(fwd.dot(Vector3.UP)) < 0.98:
			_mesh.global_basis = Basis.looking_at(fwd, Vector3.UP)
	if kind == "bomblet":
		_mesh.rotate_x(delta * 10.0)
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.03
		var c := Color(0.6, 0.6, 0.6) if kind == "missile" else _col
		Mk.burst(get_tree().current_scene, global_position, c, 1, 0.5, 0.06 if kind == "missile" else 0.04, 0.35, Vector3.UP, 30.0, 0.0)

func _nearest_enemy(r: float, cone := -1.0) -> Node:
	var best: Node = null
	var bd := r
	var fwd := velocity.normalized()
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead or _hit.has(e):
			continue
		var c: Vector3 = e.global_position + Vector3.UP * float(e.body_height) * 0.5
		var to := c - global_position
		var d := to.length()
		if d < bd and (cone < -0.99 or fwd.dot(to / maxf(d, 0.01)) > cone):
			bd = d
			best = e
	return best

func _physics_process(delta: float) -> void:
	fuse -= delta
	if kind == "bomblet":
		velocity.y -= 22.0 * delta
	if homing > 0.0:
		var t := _nearest_enemy(40.0, -0.2)
		if t:
			var c: Vector3 = t.global_position + Vector3.UP * float(t.body_height) * 0.5
			var want := (c - global_position).normalized() * velocity.length()
			velocity = velocity.lerp(want, clampf(homing * delta, 0.0, 1.0))
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, Mk.LAYER_WORLD | Mk.LAYER_HITBOX)
	q.collide_with_areas = true
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	if not res.is_empty():
		var col: Object = res["collider"]
		if col.has_meta("enemy"):
			var e: Node = col.get_meta("enemy")
			if is_instance_valid(e) and not e.dead and not _hit.has(e):
				_hit[e] = true
				if blast > 0.0:
					_explode(res["position"])
					return
				e.take_damage({"amount": damage, "point": res["position"], "dir": velocity.normalized(),
					"source": "arsenal", "proc": true, "head": col.get_meta("head", false)})
				Mk.burst(get_tree().current_scene, res["position"], _col, 8, 5.0, 0.05, 0.3)
				if pierce <= 0:
					queue_free()
					return
				pierce -= 1
		elif kind == "bomblet":
			velocity = velocity.bounce(res["normal"]) * 0.45
			global_position = res["position"] + res["normal"] * 0.15
			return
		else:
			if col is WorldProp:
				WorldProp.hit(col, damage)
			if blast > 0.0:
				_explode(res["position"])
			else:
				Mk.burst(get_tree().current_scene, res["position"], _col, 6, 4.0, 0.04, 0.25)
				queue_free()
			return
	global_position = to
	if fuse <= 0.0:
		if blast > 0.0:
			_explode(global_position)
		else:
			queue_free()

func _explode(pos: Vector3) -> void:
	Explosion.explode(pos, blast, damage, 0.0, 4.0, "arsenal", _col)
	queue_free()
