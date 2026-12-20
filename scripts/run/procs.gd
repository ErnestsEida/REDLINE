extends Node
class_name Procs
## 0.6.0 proc items (Risk of Rain style) + passive weapons (Vampire Survivors style).
## Child of main. Reacts to the LOCAL player's hits and kills only; proc damage is flagged
## info.proc so procs never trigger other on-hit procs (kills from procs still count).
##   on hit : Tinder (burn), Arc Coil (chain lightning), Echo Strike, Hydra Rounds, Executioner
##   on kill: Gasoline (corpse blast), Overkill (excess splash), Warcry (damage buff), Death Nova
##   passive: Orbiting Blades, Wrath of Heaven (auto lightning), Undying (regen)
## Damage units are the game's internal ones (the HUD shows them x10).

var player: Node = null
var _dots: Array[Dictionary] = []      # {e, per, left, t}
var _echoes: Array[Dictionary] = []    # {e, amount, t, point}
var _warcry := 0
var _warcry_t := 0.0
var _kills := 0
var _sky_t := 2.5
var _regen_t := 0.0
var _blades: Array[Node3D] = []
var _blade_angle := 0.0
var _blade_cd := {}                    # enemy instance id -> time of next blade hit
var _blade_mat: StandardMaterial3D
var _time := 0.0

func _ready() -> void:
	Events.enemy_hit.connect(_on_hit)
	Events.enemy_killed.connect(_on_kill)
	_blade_mat = Mk.mat(Color(0.75, 0.9, 1.0), 2.5)

## 1.8.0: burn `per` damage every 0.5 s, `ticks` times (Dragon's Breath).
func add_burn(e: Node, per: float, ticks: int) -> void:
	_dots.append({"e": e, "per": per, "left": ticks, "t": 0.5})

static func _local_player_hit(info: Dictionary) -> bool:
	if info.get("proc", false) or not EnemyBase.is_player_source(str(info.get("source", ""))):
		return false
	return int(info.get("peer", Net.local_id())) == Net.local_id()

func _enemies_near(pos: Vector3, radius: float, exclude: Node = null, by_center := false) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == exclude or not is_instance_valid(e) or e.dead:
			continue
		var d: float = (center_of(e) if by_center else e.global_position).distance_to(pos)
		if d < radius:
			out.append([d, e])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(x): return x[1])

static func center_of(e: Node) -> Vector3:
	return e.global_position + Vector3.UP * float(e.body_height) * 0.5

func _hit(e, amount: float, premultiplied := true, color := Color(0.75, 0.6, 1.0)) -> void:
	if not is_instance_valid(e) or e.dead or amount <= 0.0:
		return
	var c := center_of(e)
	e.take_damage({"amount": amount, "point": c, "dir": Vector3.DOWN, "source": "proc", "proc": true,
		"premultiplied": premultiplied, "stagger": false})
	Mk.burst(get_tree().current_scene, c, color, 6, 4.0, 0.06, 0.3)

func _bolt(from: Vector3, to: Vector3, color := Color(0.6, 0.85, 1.0)) -> void:
	var scene := get_tree().current_scene
	var prev := from
	for k in 4:   # jagged
		var p := from.lerp(to, float(k + 1) / 4.0)
		if k < 3:
			p += Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6))
		Mk.tracer(scene, prev, p, color, 0.07, 0.15)
		prev = p

# ------------------------------------------------------------------ on hit
func _on_hit(e: Node, info: Dictionary) -> void:
	if not Run.active or not _local_player_hit(info) or not is_instance_valid(e):
		return
	var dmg: float = float(info.get("final", info.get("amount", 0.0)))
	if dmg <= 0.0:
		return
	# Executioner
	var ex := Run.stacks("executioner")
	if ex > 0 and not e.dead and not e.is_boss and e.hp > 0.0 and e.hp < e.max_hp * (0.10 + 0.05 * ex):
		_hit(e, e.hp + 1.0, true, Color(1.0, 0.15, 0.1))
		Events.style_event.emit("EXECUTED", 40.0)
		return
	var tinder := Run.stacks("tinder")
	if tinder > 0 and randf() < 0.15 * tinder:
		_dots.append({"e": e, "per": dmg * 0.25, "left": 3, "t": 0.5})
	var arc := Run.stacks("arc")
	if arc > 0 and randf() < 0.15:
		var from := center_of(e)
		for t in _enemies_near(e.global_position, 9.0, e).slice(0, 1 + arc):
			_bolt(from, center_of(t))
			_hit(t, dmg * 0.6, true, Color(0.6, 0.85, 1.0))
		Sfx.play_at("tesla_zap" if Sfx.has_sound("tesla_zap") else "hit", from, -6.0)
	var echo := Run.stacks("echo")
	if echo > 0 and randf() < 0.12 * echo:
		_echoes.append({"e": e, "amount": dmg, "t": 0.15})
	var hydra := Run.stacks("hydra")
	if hydra > 0 and randf() < 0.2 * hydra:
		var others := _enemies_near(e.global_position, 15.0, e)
		if not others.is_empty():
			_bolt(center_of(e), center_of(others[0]), Color(0.4, 1.0, 0.5))
			_hit(others[0], dmg, true, Color(0.4, 1.0, 0.5))

# ------------------------------------------------------------------ on kill
func _on_kill(e: Node, info: Dictionary) -> void:
	if not Run.active or not is_instance_valid(e):
		return
	if not EnemyBase.is_player_source(str(info.get("source", ""))) or int(info.get("peer", Net.local_id())) != Net.local_id():
		return
	var pos := center_of(e)
	var gas := Run.stacks("gasoline")
	if gas > 0:
		Explosion.visual(pos, 3.5 + 0.5 * gas, Color(1.0, 0.5, 0.1))
		for t in _enemies_near(pos, 3.5 + 0.5 * gas, e):
			_hit(t, 2.0 * gas, true, Color(1.0, 0.5, 0.1))
	var ok := Run.stacks("overkill")
	if ok > 0:
		var excess := maxf(0.0, -float(e.hp)) + 0.2
		var near := _enemies_near(pos, 12.0, e)
		if not near.is_empty():
			_bolt(pos, center_of(near[0]), Color(1.0, 0.3, 0.3))
			_hit(near[0], excess * ok, true, Color(1.0, 0.3, 0.3))
	var wc := Run.stacks("warcry")
	if wc > 0:
		_warcry = mini(_warcry + 1, 10 * wc)
		_warcry_t = 5.0
		Run.proc_damage_mult = 1.0 + 0.03 * _warcry
	var nova := Run.stacks("nova")
	if nova > 0:
		_kills += 1
		if _kills >= maxi(4, 10 - 2 * nova):
			_kills = 0
			_death_nova()

func _death_nova() -> void:
	var p := _player()
	if p == null:
		return
	var c: Vector3 = p.global_position + Vector3.UP
	Explosion.visual(c, 10.0, Color(0.8, 0.2, 1.0))
	Sfx.play_at("explosion", c, -2.0)
	for t in _enemies_near(c, 10.0):
		_hit(t, 3.0 + 0.15 * Run.round, false, Color(0.8, 0.2, 1.0))
	Events.style_event.emit("DEATH NOVA", 60.0)

# ------------------------------------------------------------------ passive
func _player() -> Node:
	var p: Node = Game.player
	return p if p != null and is_instance_valid(p) and not p.dead else null

func _physics_process(delta: float) -> void:
	_time += delta
	if not Run.active:
		return
	# burn ticks
	for i in range(_dots.size() - 1, -1, -1):
		var d: Dictionary = _dots[i]
		d["t"] -= delta
		if d["t"] <= 0.0:
			d["t"] = 0.5
			d["left"] -= 1
			_hit(d["e"], d["per"], true, Color(1.0, 0.45, 0.1))
			if d["left"] <= 0 or not is_instance_valid(d["e"]) or d["e"].dead:
				_dots.remove_at(i)
	# echo strikes
	for i in range(_echoes.size() - 1, -1, -1):
		_echoes[i]["t"] -= delta
		if _echoes[i]["t"] <= 0.0:
			_hit(_echoes[i]["e"], _echoes[i]["amount"], true, Color(0.9, 0.9, 1.0))
			_echoes.remove_at(i)
	# warcry decay
	if _warcry > 0:
		_warcry_t -= delta
		if _warcry_t <= 0.0:
			_warcry = 0
			Run.proc_damage_mult = 1.0
	var p := _player()
	_update_blades(delta, p)
	# Wrath of Heaven
	var sky := Run.stacks("skyfury")
	if sky > 0 and p != null:
		_sky_t -= delta
		if _sky_t <= 0.0:
			_sky_t = 2.5 * pow(0.75, sky - 1)
			var near := _enemies_near(p.global_position, 35.0)
			if not near.is_empty():
				var t: Node = near[randi() % near.size()]
				var c := center_of(t)
				_bolt(c + Vector3.UP * 30.0, c, Color(1.0, 0.95, 0.6))
				Mk.flash_light(get_tree().current_scene, c, Color(1.0, 0.95, 0.6), 6.0, 10.0, 0.12)
				Sfx.play_at("rail_fire" if Sfx.has_sound("rail_fire") else "explosion", c, -6.0)
				_hit(t, 5.0 + 0.2 * Run.round, false, Color(1.0, 0.95, 0.6))
	# Undying regen
	var ud := Run.stacks("undying")
	if ud > 0 and p != null:
		_regen_t -= delta
		if _regen_t <= 0.0:
			_regen_t = 0.5
			p.heal(0.75 * ud)

func _update_blades(delta: float, p: Node) -> void:
	var want := (1 + Run.stacks("orbit")) if Run.stacks("orbit") > 0 and p != null else 0
	while _blades.size() < want:
		var b := Mk.box(Vector3(0.9, 0.08, 0.25), _blade_mat)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().current_scene.add_child(b)
		_blades.append(b)
	while _blades.size() > want:
		_blades.pop_back().queue_free()
	if want == 0:
		return
	_blade_angle += delta * 3.4
	var center: Vector3 = p.global_position + Vector3.UP * 1.0
	var dmg := 0.8 + 0.04 * Run.round
	for i in _blades.size():
		var a := _blade_angle + TAU * float(i) / float(_blades.size())
		var pos := center + Vector3(cos(a), 0.15 * sin(a * 2.0), sin(a)) * 2.7
		var b := _blades[i]
		b.global_position = pos
		b.rotation = Vector3(0, -a + _time * 9.0, 0)
		for e in _enemies_near(pos, 1.3 + 0.5, null, true):
			var id: int = e.get_instance_id()
			if _time >= float(_blade_cd.get(id, 0.0)):
				_blade_cd[id] = _time + 0.4
				_hit(e, dmg, false, Color(0.75, 0.9, 1.0))

func _exit_tree() -> void:
	Run.proc_damage_mult = 1.0
	for b in _blades:
		if is_instance_valid(b):
			b.queue_free()
