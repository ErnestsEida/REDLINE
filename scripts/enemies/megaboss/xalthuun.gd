extends MegabossBase
## MEGABOSS 3 (1.7.0): XAL'THUUN, THE SERPENT GOD. Round 75 in THE SUNKEN SANCTUM. A ~110 m feathered
## serpent (model: tools/blender/build_serpent.py -> xalthuun.glb; the body is a chain of segments that
## follows the head). Touching its body hurts.
##   PHASE 1  THE BINDING  - capture the 3 ALTARS (stand in a ring ~6 s; more players = faster) while it
##                          lunges, spits venom and coils around you. All 3 lit -> it is BOUND: its head is
##                          pinned and the CROWN GEM opens for 10 s. Altars reset. 60% -> phase 2.
##   PHASE 2  THE SHEDDING - 6 glowing SCALE CORES ride on its body while it races around the arena: break
##                          them all -> it is stunned, gem open for 8 s. 25% -> phase 3.
##   PHASE 3  THE ECLIPSE  - the sun goes dark, venom rains, altars are back (faster captures, 8 s gems).

const GEM := preload("res://scripts/enemies/megaboss/serpent_gem.gd")
const SCALE := preload("res://scripts/enemies/megaboss/serpent_scale.gd")
const MODEL := "res://assets/models/bosses/xalthuun.glb"
const SEGMENTS := 26
const SPACING := 4.2
const SCALE_SEGS := [4, 7, 10, 13, 16, 19]

const BODY_DAMAGE := 16.0
const LUNGE_DAMAGE := 48.0
const LUNGE_RADIUS := 5.0
const VENOM_DAMAGE := 14.0
const POOL_DPS := 10.0
const CONSTRICT_DAMAGE := 40.0
const RAIN_DAMAGE := 26.0
const ALTAR_R := 4.5

var altar_prog := [0.0, 0.0, 0.0]
var _pts: Array = []           # body chain points (every peer)
var _segs: Array = []          # segment nodes
var _tail: Node3D
var _head: Node3D
var _jaw: Node3D
var _gem: Node3D
var _head_pos := Vector3.ZERO
var _head_dir := Vector3.FORWARD
var _t := 0.0
var _ang := 0.0
var _lunge_cd := 3.0
var _spit_cd := 6.0
var _coil_cd := 12.0
var _rain_cd := 4.0
var _pools: Array = []
var _pool_tick := 0.0
var _altar_fx: Array = []      # [ring mesh, pillar mesh] per altar
var _chain_fx: Array = []
var _eclipse := 0.0

func _init() -> void:
	super._init()
	enemy_id = "xalthuun"
	boss_name = "XAL'THUUN, THE SERPENT GOD"
	max_hp = 700.0
	body_color = Color(0.12, 0.32, 0.22)
	head_color = Color(0.2, 0.5, 0.3)
	intro_time = 6.0
	phase_time = 3.0

func _ready() -> void:
	super._ready()
	collision_mask = 0
	_ang = PI   # emerges on the far side
	_head_pos = Vector3(0, -12, -30)
	global_position = _head_pos
	for i in SEGMENTS:
		_pts.append(_head_pos + Vector3(0, -1.0 * i, SPACING * 0.95 * (i + 3)))
	if not Game.autotest:
		Events.hud_message.emit("XAL'THUUN, THE SERPENT GOD\nAWAKENS", 4.0)
		msg("LIGHT THE THREE ALTARS TO BIND IT", 4.0)

# ------------------------------------------------------------------ model
func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	load_model(MODEL, {"gem": Color(0.3, 1.0, 0.6), "glow": Color(0.4, 1.0, 0.6), "eye": Color(1.0, 0.85, 0.2)})
	_head = _n.get("Head")
	_jaw = _n.get("Jaw")
	_gem = _n.get("Gem")
	var seg: Node3D = _n.get("Segment")
	_tail = _n.get("Tail")
	# the head stays under the entity (which sits at the head); segments + tail are world-space
	var holder := Node3D.new()
	holder.top_level = true
	holder.name = "Body"
	visual.add_child(holder)
	if seg:
		seg.get_parent().remove_child(seg)
		for i in SEGMENTS:
			var s: Node3D = seg.duplicate() if i > 0 else seg
			s.name = "Seg%d" % i
			holder.add_child(s)
			_segs.append(s)
			_n["Seg%d" % i] = s
	if _tail:
		_tail.get_parent().remove_child(_tail)
		holder.add_child(_tail)
	if _head:
		_head.position = Vector3(0, 0, 11.0)   # entity origin = the snout (lunges land on target)
	# altar rings + light pillars + binding chains (every peer)
	var ring_m := StandardMaterial3D.new()
	ring_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_m.albedo_color = Color(0.4, 1.0, 0.6)
	var pil_m := StandardMaterial3D.new()
	pil_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pil_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pil_m.albedo_color = Color(0.4, 1.0, 0.6, 0.35)
	for k in 3:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		ring.mesh = tm
		ring.material_override = ring_m
		ring.top_level = true
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(ring)
		var pil := Mk.cylinder(1.2, 60.0, pil_m)
		pil.top_level = true
		pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(pil)
		var ch := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.4, 0.4, 1.0)
		ch.mesh = bm
		ch.material_override = ring_m
		ch.top_level = true
		ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(ch)
		_altar_fx.append([ring, pil])
		_chain_fx.append(ch)

func _altars() -> Array:
	return Game.map.altars if Game.map != null and "altars" in Game.map else [Vector3(0, 0, -32), Vector3(28, 0, 16), Vector3(-28, 0, 16)]

func chest_point() -> Vector3:
	return _gem.global_position if _gem else global_position

func head_position() -> Vector3:
	return chest_point()

func anchor_for(part: Node) -> Array:
	if part.enemy_id == "xal_gem":
		return [_gem, Vector3.DOWN * part.body_height * 0.5] if _gem else []
	var best: Node3D = null
	var bd := INF
	for i in SCALE_SEGS:
		var s: Node3D = _n.get("Seg%d" % i)
		if s == null:
			continue
		var d := (s.global_transform * Vector3(0, 3.0, 2.2)).distance_to(part.global_position + Vector3.UP * 1.5)
		if d < bd:
			bd = d
			best = s
	return [best, Vector3(0, 1.5, 2.2)] if best else []

# ------------------------------------------------------------------ parts / phases
func _gem_open(time: float) -> void:
	retire_parts("xal_gem")
	spawn_part(GEM, _gem.global_position + Vector3.DOWN * 2.2 if _gem else global_position, hp, {"anchor": _gem, "anchor_off": Vector3.DOWN * 2.2})
	set_params(_p.merged({"gem_t": time}, true))
	msg("THE CROWN GEM IS EXPOSED - STRIKE!", 2.5)

func _raise_scales() -> void:
	retire_parts("xal_scale")
	for i in SCALE_SEGS:
		var s: Node3D = _n.get("Seg%d" % i)
		if s:
			spawn_part(SCALE, s.global_transform * Vector3(0, 1.5, 2.2), 14.0 * Tuning.enemy_hp_mult, {"anchor": s, "anchor_off": Vector3(0, 1.5, 2.2)})
	msg("BREAK THE GLOWING SCALES", 2.5)

func _part_destroyed(p: Node, info: Dictionary) -> void:
	if p.enemy_id == "xal_scale":
		apply_part_damage(p, max_hp * 0.03, info)
		if parts_of("xal_scale").is_empty() and phase == 2 and state not in ["stunned"]:
			_start_pinned("stunned", 8.0)

func _after_part_damage() -> void:
	if phase == 1 and hp <= max_hp * 0.6:
		go_phase.call_deferred(2)
	elif phase == 2 and hp <= max_hp * 0.25:
		go_phase.call_deferred(3)

func _on_phase(n: int) -> void:
	attack_speed_mult = 1.15 if n == 2 else 1.3
	retire_parts("xal_gem")
	altar_prog = [0.0, 0.0, 0.0]
	if n == 2:
		_raise_scales.call_deferred()
	else:
		retire_parts("xal_scale")

func _phase_fx(n: int) -> void:
	super._phase_fx(n)
	Events.hud_message.emit("IT SHEDS ITS SKIN - BREAK THE GLOWING SCALES" if n == 2 else "THE ECLIPSE - LIGHT THE ALTARS AGAIN", 4.0)

# ------------------------------------------------------------------ AI (host)
func _ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_t += delta
	if state in ["intro", "phase"]:
		var goal := _slither_goal(delta) if state == "phase" else Vector3(sin(_ang) * 28.0, lerpf(-12.0, 8.0, clampf(state_time / (intro_time - 1.0), 0.0, 1.0)), cos(_ang) * 28.0)
		if state == "intro":
			_ang += delta * 0.25
		_move_head(goal, delta, 14.0)
	return super._ai(delta, to_p, dist)

func _boss_ai(delta: float, _to_p: Vector3, _dist: float) -> Vector3:
	for k in ["_lunge_cd", "_spit_cd", "_coil_cd", "_rain_cd"]:
		set(k, float(get(k)) - delta)
	tick_strikes(delta)
	_tick_pools(delta)
	_body_contact()
	if phase != 2 and state not in ["bound", "break_free"]:
		_tick_altars(delta)
	var tgt: Node = player
	match state:
		"chase":
			_move_head(_slither_goal(delta), delta, 16.0 if phase == 2 else 12.0)
			if phase != 2 and altar_prog.all(func(v): return v >= 1.0):
				_start_pinned("bound", 10.0 if phase == 1 else 8.0)
			elif phase == 3 and _rain_cd <= 0.0:
				_rain_cd = atk(7.0)
				_venom_rain()
			elif _lunge_cd <= 0.0 and tgt:
				_lunge_cd = atk(5.0 if phase != 2 else 4.0)
				var aim := _ground(tgt.global_position + tgt.velocity * 0.4)
				set_params({"aim": aim})
				ground_marker(aim, LUNGE_RADIUS, atk(1.0) + 0.35, Color(0.4, 1.0, 0.5))
				_set_state("rear")
				bsnd("boss_roar", 2.0, "windup", true)
			elif _spit_cd <= 0.0 and tgt:
				_spit_cd = atk(7.0)
				set_params({"aim": _ground(tgt.global_position)})
				_set_state("spit_wind")
			elif phase != 2 and _coil_cd <= 0.0 and tgt:
				_coil_cd = atk(14.0)
				var c := _ground(tgt.global_position)
				set_params({"coil": c})
				ground_marker(c, 10.0, 2.8, Color(0.4, 1.0, 0.5))
				_set_state("coil")
				msg("IT COILS AROUND YOU - GET OUT!", 1.6)
		"rear":
			var aim: Vector3 = _p["aim"]
			var back := (_head_pos - aim)
			back.y = 0.0
			_move_head(aim + back.normalized() * 14.0 + Vector3.UP * 14.0, delta, 18.0)
			if state_time >= atk(1.0):
				_set_state("lunge")
		"lunge":
			var aim: Vector3 = _p["aim"]
			_move_head(aim + Vector3.UP * 2.6, delta, 70.0)
			if state_time >= 0.35:
				hurt_in_radius(aim, LUNGE_RADIUS, LUNGE_DAMAGE, 5.0, Vector3.UP * 10.0)
				impact_fx(aim, 0.9, Color(0.4, 1.0, 0.5))
				_set_state("lunge_rec")
		"lunge_rec":
			if state_time >= atk(1.1):
				_set_state("chase")
		"spit_wind":
			var aim: Vector3 = _p["aim"]
			var back := (_head_pos - aim)
			back.y = 0.0
			_move_head(aim + back.normalized() * 22.0 + Vector3.UP * 10.0, delta, 14.0)
			if state_time >= atk(0.9):
				_spit(aim)
				_set_state("recover")
		"coil":
			var c: Vector3 = _p["coil"]
			var a := state_time / 2.8 * TAU + float(_p.get("a0", 0.0))
			if state_time < 0.02:
				_p["a0"] = atan2(_head_pos.x - c.x, _head_pos.z - c.z)
			_move_head(c + Vector3(sin(a), 0, cos(a)) * 10.0 + Vector3.UP * 2.6, delta, 40.0)
			if state_time >= 2.8:
				for pl in EnemyNet.players_alive():
					var d: Vector3 = pl.global_position - c
					if Vector2(d.x, d.z).length() < 9.0 and d.y < 4.0:
						EnemyNet.hurt(self, pl, CONSTRICT_DAMAGE, "xalthuun")
				impact_fx(c, 1.2, Color(0.4, 1.0, 0.5))
				_set_state("recover")
		"bound", "stunned":
			_move_head(_p.get("pin", Vector3(0, 2.6, 24)), delta, 20.0)
			if state_time >= float(_p.get("gem_t", 10.0)):
				retire_parts("xal_gem")
				altar_prog = [0.0, 0.0, 0.0]
				_set_state("break_free")
				bsnd("boss_roar", 6.0, "", true)
				msg("IT BREAKS FREE", 1.5)
		"break_free":
			_move_head(_p.get("pin", Vector3.ZERO) + Vector3.UP * 12.0, delta, 12.0)
			if state_time >= 1.6:
				if phase == 2:
					_raise_scales()
				_set_state("chase")
		"recover":
			_move_head(_slither_goal(delta), delta, 12.0)
			if state_time >= atk(0.7):
				_set_state("chase")
	EnemyNet.host_sync(self, delta, {"alt": [snappedf(altar_prog[0], 0.05), snappedf(altar_prog[1], 0.05), snappedf(altar_prog[2], 0.05)]})
	return Vector3.ZERO

func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)

func _slither_goal(delta: float) -> Vector3:
	var spd := 0.32 if phase == 2 else 0.2
	_ang += spd * delta
	var r := 27.0 + 9.0 * sin(_t * 0.37)
	return Vector3(sin(_ang) * r, 2.6 + absf(sin(_t * 0.9)) * 1.5, cos(_ang) * r)

func _move_head(goal: Vector3, delta: float, speed: float) -> void:
	var to := goal - _head_pos
	var step := minf(to.length(), speed * delta)
	if to.length() > 0.01:
		_head_dir = _head_dir.lerp(to.normalized(), 1.0 - exp(-6.0 * delta)).normalized()
		_head_pos += to.normalized() * step
	global_position = _head_pos

func _start_pinned(kind: String, time: float) -> void:
	var lit := _altars()
	var pin := Vector3(0, 2.6, 22.0)
	if player:
		var d := _ground(player.global_position)
		pin = d.normalized() * 22.0 + Vector3.UP * 2.6 if d.length() > 1.0 else pin
	set_params({"pin": pin, "gem_t": time})
	_set_state(kind)
	bsnd("boss_roar", 6.0, "", true)
	msg("XAL'THUUN IS BOUND!" if kind == "bound" else "IT REELS - STRIKE THE GEM!", 2.0)
	_gem_open.call_deferred(time)

func _tick_altars(delta: float) -> void:
	var alts := _altars()
	var rate := (1.0 / 6.0) if phase == 1 else (1.0 / 4.0)
	for k in alts.size():
		if altar_prog[k] >= 1.0:
			continue
		var n := 0
		for pl in EnemyNet.players_alive():
			var d: Vector3 = pl.global_position - alts[k]
			if Vector2(d.x, d.z).length() < ALTAR_R and absf(d.y) < 3.0:
				n += 1
		if n > 0:
			altar_prog[k] = minf(1.0, altar_prog[k] + rate * delta * (1.0 + 0.5 * (n - 1)))
			if altar_prog[k] >= 1.0:
				msg("AN ALTAR BURNS (%d / 3)" % altar_prog.filter(func(v): return v >= 1.0).size(), 1.6)
				EnemyNet.event(self, "_altar_fx_lit", [alts[k]])
				_altar_fx_lit(alts[k])
		else:
			altar_prog[k] = maxf(0.0, altar_prog[k] - 0.06 * delta)

func _altar_fx_lit(p: Vector3) -> void:
	Mk.burst(get_tree().current_scene, p + Vector3.UP * 2.0, Color(0.4, 1.0, 0.6), 40, 12.0, 0.15, 0.8, Vector3.UP, 40.0)
	Mk.flash_light(get_tree().current_scene, p + Vector3.UP * 3.0, Color(0.4, 1.0, 0.6), 10.0, 30.0, 0.5)
	if Sfx.has_sound("rail_fire"):
		Sfx.play_at("rail_fire", p, 2.0)

func _body_contact() -> void:
	for pl in EnemyNet.players_alive():
		for i in range(0, _pts.size(), 2):
			var d: Vector3 = pl.global_position + Vector3.UP * 0.9 - _pts[i]
			if d.length() < 3.4 and hurt_tick(pl, 0.8):
				EnemyNet.hurt(self, pl, BODY_DAMAGE, "xalthuun")
				var away := Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.FORWARD
				pl.add_impulse(away * 14.0 + Vector3.UP * 7.0)
				break

func _spit(aim: Vector3) -> void:
	var from := global_position + _head_dir * 6.0
	for k in 5:
		var off := Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		var dir := (aim + off + Vector3.UP - from).normalized()
		shoot(from, dir * 24.0, VENOM_DAMAGE, 0.55, Color(0.5, 1.0, 0.3))
	for k in 3:
		var p := aim + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		queue_strike(p, 1.2, 4.0, VENOM_DAMAGE, "venom", Color(0.5, 1.0, 0.3))
	snd("attack", 2.0, "enemy_shoot")

func _venom_rain() -> void:
	for pl in EnemyNet.players_alive():
		for k in 6:
			var a := randf() * TAU
			queue_strike(_ground(pl.global_position) + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 12.0), 1.6 + randf() * 0.8, 3.5, RAIN_DAMAGE, "rain", Color(0.5, 1.0, 0.3))
	msg("VENOM RAIN", 1.2)

func _strike(s: Array) -> void:
	hurt_in_radius(s[0], s[2], s[3], 4.0)
	if s[4] == "venom":
		_pools.append([s[0], 5.0])
	EnemyNet.event(self, "_venom_fx", [s[0], s[4] == "venom"])
	_venom_fx(s[0], s[4] == "venom")

func _venom_fx(g: Vector3, pool: bool) -> void:
	var scene := get_tree().current_scene
	Mk.burst(scene, g + Vector3.UP * 0.3, Color(0.5, 1.0, 0.3), 20, 8.0, 0.14, 0.6, Vector3.UP, 80.0, -6.0)
	if pool:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.4, 1.0, 0.25, 0.55)
		var disc := Mk.cylinder(4.0, 0.06, m, g + Vector3.UP * 0.05)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(disc)
		var tw := disc.create_tween()
		tw.tween_interval(4.2)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
		tw.tween_callback(disc.queue_free)

func _tick_pools(delta: float) -> void:
	_pool_tick -= delta
	var tick := _pool_tick <= 0.0
	if tick:
		_pool_tick = 0.5
	for i in range(_pools.size() - 1, -1, -1):
		_pools[i][1] -= delta
		if _pools[i][1] <= 0.0:
			_pools.remove_at(i)
	if not tick:
		return
	for pl in EnemyNet.players_alive():
		for pool in _pools:
			var d: Vector3 = pl.global_position - pool[0]
			if Vector2(d.x, d.z).length() < 4.0 and d.y < 2.0:
				EnemyNet.hurt(self, pl, POOL_DPS * 0.5, "xalthuun")
				break

func _net_extra(d: Dictionary) -> void:
	if d.has("alt"):
		altar_prog = d["alt"]

# ------------------------------------------------------------------ posing (every peer)
func _animate(delta: float) -> void:
	if _head == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var hp_ := global_position
	if net_puppet:
		var mv := hp_ - _head_pos
		if mv.length() > 0.05:
			_head_dir = _head_dir.lerp(mv.normalized(), 1.0 - exp(-6.0 * delta)).normalized()
		_head_pos = hp_
	# head orientation: entity basis looks along the head direction
	var look := _head_dir
	if state in ["bound", "stunned"]:
		look = (-_ground(hp_)).normalized() * -1.0 + Vector3.DOWN * 0.3
	elif state in ["rear", "spit_wind"] and _p.has("aim"):
		look = (_p["aim"] - hp_).normalized()
	if look.length() > 0.01:
		var b := Basis.looking_at(look.normalized(), Vector3.UP if absf(look.normalized().y) < 0.97 else Vector3.FORWARD)
		global_basis = global_basis.slerp(b.orthonormalized(), 1.0 - exp(-8.0 * delta))
	var jaw := 0.15 + absf(sin(t * 1.4)) * 0.1
	if state in ["rear", "spit_wind", "phase", "intro", "break_free", "lunge"]:
		jaw = 0.65
	elif state in ["bound", "stunned"]:
		jaw = 0.4
	_jaw.rotation.x = lerp_angle(_jaw.rotation.x, jaw, 0.15)
	# body chain: segment i follows segment i-1 at SPACING (the neck starts behind the skull)
	var neck := hp_ + global_basis.z * 14.0
	if _pts.is_empty():
		return
	_pts[0] = neck
	for i in range(1, _pts.size()):
		var d: Vector3 = _pts[i] - _pts[i - 1]
		if d.length() > SPACING:
			_pts[i] = _pts[i - 1] + d.normalized() * SPACING
		if i > 5:   # the body lies on the ground away from the head
			_pts[i].y = move_toward(_pts[i].y, 2.6, delta * 4.0)
		_pts[i].y = maxf(_pts[i].y, 2.4)
	for i in _segs.size():
		var s: Node3D = _segs[i]
		var a: Vector3 = _pts[i]
		var bpt: Vector3 = _pts[i + 1] if i + 1 < _pts.size() else a + (a - _pts[i - 1])
		s.global_position = a
		var fwd := (a - bpt)
		if fwd.length() > 0.01:
			s.look_at(a + fwd, Vector3.UP if absf(fwd.normalized().y) < 0.97 else Vector3.FORWARD)
		s.rotate_object_local(Vector3.FORWARD, sin(t * 2.0 + i * 0.5) * 0.08)
	if _tail and _pts.size() >= 2:
		var a: Vector3 = _pts[-1]
		var fwd: Vector3 = _pts[-2] - a
		_tail.global_position = a
		if fwd.length() > 0.01:
			_tail.look_at(a + fwd, Vector3.UP)
	# altars + chains
	var alts := _altars()
	for k in mini(alts.size(), _altar_fx.size()):
		var ring: MeshInstance3D = _altar_fx[k][0]
		var pil: MeshInstance3D = _altar_fx[k][1]
		var prog: float = altar_prog[k] if k < altar_prog.size() else 0.0
		var show_alt := phase != 2
		ring.visible = show_alt
		ring.global_position = alts[k] + Vector3.UP * 0.1
		ring.scale = Vector3(ALTAR_R * maxf(prog, 0.05), 2.0, ALTAR_R * maxf(prog, 0.05))
		pil.visible = show_alt and prog >= 1.0
		pil.global_position = alts[k] + Vector3.UP * 30.0
		var ch: MeshInstance3D = _chain_fx[k]
		ch.visible = state in ["bound"] and show_alt
		if ch.visible:
			var a: Vector3 = alts[k] + Vector3.UP * 2.0
			var b2 := hp_
			ch.global_position = (a + b2) * 0.5
			ch.look_at(b2, Vector3.UP)
			ch.scale = Vector3(1, 1, a.distance_to(b2))
	_mats["gem"].emission_energy_multiplier = 4.0 + (8.0 if state in ["bound", "stunned"] else 0.0) + sin(t * 4.0)
	_mats["glow"].emission_energy_multiplier = 3.0 + (4.0 if phase == 2 else 0.0)
	_eclipse = move_toward(_eclipse, 1.0 if phase == 3 else 0.0, delta * 0.3)
	if Game.map and Game.map.has_method("set_eclipse"):
		Game.map.set_eclipse(_eclipse)

func _on_model_detached() -> void:
	var holder: Node3D = visual.get_node_or_null("Body")
	if holder:
		var scene := get_tree().current_scene
		visual.remove_child(holder)
		scene.add_child(holder)
		var tw := holder.create_tween()
		tw.tween_interval(2.5)
		for s in _segs:
			tw.parallel().tween_property(s, "position:y", s.position.y - 30.0, 4.0).set_delay(2.5)
		tw.tween_callback(holder.queue_free)
	for f in _altar_fx:
		f[0].visible = false
		f[1].visible = false
	for c in _chain_fx:
		c.visible = false

func _death_motion(m: Node3D, tw: Tween) -> void:
	tw.tween_property(m, "position:y", m.position.y - 30.0, 4.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
