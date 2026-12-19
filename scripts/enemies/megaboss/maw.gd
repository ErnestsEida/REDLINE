extends MegabossBase
## MEGABOSS 4 (1.7.0): THE MAW, THAT WHICH SWALLOWS. Round 100 in THE THROAT. The thing at the bottom of
## the abyss: a colossal eye in a ring of teeth floating over the arena (model: tools/blender/build_maw.py).
##   PHASE 1  TENDRILS     - 6 tendrils burst from the floor and whip at you (line telegraphs). Every 2
##                          destroyed, it sinks lower; all 6 -> it comes down and the EYE opens for 8 s.
##                          It also stares: red rings under you blast a moment later. Tendrils grow back.
##   PHASE 2  ECHOES       - (60%) it calls the other megabosses: ghost hand slams (Abaddon), torpedoes
##                          (Seraph-9 - parry one into the open eye for a big hit), serpent strike lines
##                          (Xal'Thuun). The eye opens on a cycle.
##   PHASE 3  SINGULARITY  - (25%) it pulls everyone toward its centre (dash / slide outward; the middle
##                          burns). The eye stays open; every echo comes faster.

const EYE := preload("res://scripts/enemies/megaboss/maw_eye.gd")
const TENDRIL := preload("res://scripts/enemies/megaboss/maw_tendril.gd")
const TORPEDO := "res://scripts/enemies/megaboss/seraph_torpedo.gd"
const MODEL := "res://assets/models/bosses/maw.glb"

const HIGH_Y := 30.0
const LOW_Y := 11.0
const WHIP_DAMAGE := 32.0
const GAZE_DAMAGE := 30.0
const HAND_DAMAGE := 50.0
const LINE_DAMAGE := 30.0
const TORP_DAMAGE := 30.0
const CORE_DPS := 30.0
const PULL := 5.5          # m/s toward the centre (you outrun it, barely)
const HORIZON_R := 8.0

var eye_t := 0.0             # >0: the eye is open (host decides; synced)
var _whip_cd := 2.0
var _gaze_cd := 5.0
var _echo_cd := 3.0
var _cycle := 8.0
var _tendril_due := -1.0
var _echo := 0
var _horizon_t := 0.0
var _y := HIGH_Y
var _eye_n: Node3D
var _iris: Node3D
var _lid_t: Node3D
var _lid_b: Node3D
var _horizon: MeshInstance3D
var _horizon_mat: StandardMaterial3D

func _init() -> void:
	super._init()
	enemy_id = "maw"
	boss_name = "THE MAW, THAT WHICH SWALLOWS"
	max_hp = 800.0
	body_color = Color(0.42, 0.08, 0.1)
	head_color = Color(1.0, 0.3, 0.1)
	intro_time = 6.0
	phase_time = 3.0

func _ready() -> void:
	super._ready()
	collision_mask = 0
	global_position = Vector3(0, -30.0, 0)
	if not net_puppet:
		_tendril_due = 0.6   # (counts once the intro is over)
	if not Game.autotest:
		Events.hud_message.emit("THE MAW, THAT WHICH SWALLOWS\nOPENS", 4.0)

func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	load_model(MODEL, {"eye": Color(1.0, 0.3, 0.1), "flesh_glow": Color(1.0, 0.25, 0.3)})
	_eye_n = _n.get("Eye")
	_iris = _n.get("Iris")
	_lid_t = _n.get("LidTop")
	_lid_b = _n.get("LidBottom")
	var tn: Node3D = _n.get("Tendril")
	if tn:
		tn.visible = false   # (only a template for the tendril parts)
	_horizon_mat = StandardMaterial3D.new()
	_horizon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_horizon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_horizon_mat.albedo_color = Color(0.1, 0.0, 0.05, 0.8)
	_horizon = Mk.cylinder(HORIZON_R, 0.1, _horizon_mat)
	_horizon.top_level = true
	_horizon.visible = false
	_horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(_horizon)

func chest_point() -> Vector3:
	return _iris.global_position if _iris else global_position

func head_position() -> Vector3:
	return chest_point()

func anchor_for(part: Node) -> Array:
	if part.enemy_id == "maw_eye" and _iris:
		return [_iris, Vector3.DOWN * part.body_height * 0.5]
	return []

func eye_open() -> bool:
	return eye_t > 0.0 or phase == 3

# ------------------------------------------------------------------ parts
func _raise_tendrils(count: int) -> void:
	retire_parts("maw_tendril")
	var off := randf() * TAU
	for k in count:
		var a := off + TAU * k / count
		var pos := Vector3(sin(a), 0, cos(a)) * (20.0 + (k % 2) * 12.0)
		spawn_part(TENDRIL, pos, 26.0 * Tuning.enemy_hp_mult)
		impact_fx(pos, 0.6, Color(1.0, 0.25, 0.3))
	msg("TENDRILS BURST FROM THE FLOOR - CUT THEM DOWN", 2.0)

func _open_eye(time: float) -> void:
	eye_t = time
	if parts_of("maw_eye").is_empty():
		spawn_part(EYE, chest_point() + Vector3.DOWN * 3.5, hp, {"anchor": _iris, "anchor_off": Vector3.DOWN * 3.5})
	msg("THE EYE OPENS - SHOOT IT!", 2.0)

func _close_eye() -> void:
	eye_t = 0.0
	retire_parts("maw_eye")

func on_eye_parried() -> void:
	apply_part_damage(null, max_hp * 0.05, {"source": "parry"})
	eye_t += 3.0
	msg("IT RECOILS!", 1.2)

func _part_destroyed(p: Node, _info: Dictionary) -> void:
	if p.enemy_id == "maw_tendril" and phase == 1:
		var left := parts_of("maw_tendril").size()
		if left == 0:
			_open_eye(8.0)
			_tendril_due = 8.0 + 2.5

func _after_part_damage() -> void:
	if phase == 1 and hp <= max_hp * 0.6:
		go_phase.call_deferred(2)
	elif phase == 2 and hp <= max_hp * 0.25:
		go_phase.call_deferred(3)

func _on_phase(n: int) -> void:
	attack_speed_mult = 1.15 if n == 2 else 1.3
	retire_parts("maw_tendril")
	_tendril_due = -1.0
	_close_eye()
	_cycle = 6.0
	if n == 3:
		_open_eye(9999.0)

func _phase_fx(n: int) -> void:
	super._phase_fx(n)
	Events.hud_message.emit("ECHOES OF THE FALLEN - PARRY ITS TORPEDOES INTO THE EYE" if n == 2 else "SINGULARITY - DON'T GET PULLED IN", 4.0)

# ------------------------------------------------------------------ AI (host)
func _ai(delta: float, to_p: Vector3, dist: float) -> Vector3:
	_hover(delta)
	return super._ai(delta, to_p, dist)

func _boss_ai(delta: float, _to_p: Vector3, _dist: float) -> Vector3:
	for k in ["_whip_cd", "_gaze_cd", "_echo_cd"]:
		set(k, float(get(k)) - delta)
	tick_strikes(delta)
	if _tendril_due > 0.0:
		_tendril_due -= delta
		if _tendril_due <= 0.0 and phase == 1:
			_close_eye()
			_raise_tendrils(6)
	if eye_t > 0.0 and phase != 3:
		eye_t -= delta
		if eye_t <= 0.0:
			_close_eye()
	if phase == 2:
		_cycle -= delta
		if _cycle <= 0.0:
			if eye_t > 0.0:
				_close_eye()
				_cycle = atk(11.0)
			else:
				_open_eye(6.0)
				_cycle = 6.0 + atk(11.0)
	if phase == 3:
		_horizon_tick(delta)
	match state:
		"chase":
			_choose()
		"whip_wind":
			if state_time >= atk(1.0):
				_whip()
				_set_state("recover")
		"echo_wind":
			if state_time >= atk(0.9):
				_do_echo()
				_set_state("recover")
		"recover":
			if state_time >= atk(0.7):
				_set_state("chase")
	EnemyNet.host_sync(self, delta, {"eye": eye_t > 0.0})
	return Vector3.ZERO

func _hover(delta: float) -> void:
	var low := 0
	if phase == 1:
		low = 6 - parts_of("maw_tendril").size()
	var want_y := HIGH_Y - low * 2.5
	if eye_open():
		want_y = LOW_Y if phase != 3 else 16.0
	if state == "intro":
		want_y = lerpf(-30.0, HIGH_Y, clampf(state_time / (intro_time - 1.0), 0.0, 1.0))
	_y = move_toward(_y, want_y, delta * (8.0 if state != "intro" else 20.0))
	var t := Time.get_ticks_msec() * 0.001
	global_position = Vector3(sin(t * 0.3) * 3.0, _y + sin(t * 0.9) * 1.2, cos(t * 0.25) * 3.0)
	var tgt: Node = player
	if tgt != null:
		var d: Vector3 = tgt.global_position + Vector3.UP - global_position
		var b := Basis.looking_at(d.normalized(), Vector3.UP)
		global_basis = global_basis.slerp(b, 1.0 - exp(-2.0 * delta))

func _choose() -> void:
	if phase == 1:
		if _whip_cd <= 0.0 and not parts_of("maw_tendril").is_empty():
			_whip_cd = atk(2.2)
			_start_whip()
		elif _gaze_cd <= 0.0:
			_gaze_cd = atk(7.0)
			_gaze()
	else:
		if _echo_cd <= 0.0:
			_echo_cd = atk(3.6 if phase == 2 else 2.8)
			_echo = (_echo + 1 + randi() % 2) % 3
			set_params({"echo": _echo})
			_set_state("echo_wind")
			bsnd("boss_roar", 2.0, "", true)
		elif _gaze_cd <= 0.0:
			_gaze_cd = atk(8.0)
			_gaze()

## A tendril near a player rears and cracks along a line toward them.
func _start_whip() -> void:
	var best: Node = null
	var bt: Node = null
	var bd := INF
	for tn in parts_of("maw_tendril"):
		for pl in EnemyNet.players_alive():
			var d: float = tn.global_position.distance_to(pl.global_position)
			if d < bd:
				bd = d
				best = tn
				bt = pl
	if best == null or bd > 34.0:
		return
	var o: Vector3 = best.global_position
	var dir: Vector3 = (Vector3(bt.global_position.x, 0, bt.global_position.z) - Vector3(o.x, 0, o.z)).normalized()
	set_params({"whip_o": o, "whip_d": dir, "whip_n": best.get_path()})
	line_marker(o, o + dir * 26.0, 3.0, atk(1.0), Color(1.0, 0.2, 0.25))
	best.whip(dir)
	_set_state("whip_wind")

func _whip() -> void:
	var o: Vector3 = _p["whip_o"]
	var dir: Vector3 = _p["whip_d"]
	for pl in EnemyNet.players_alive():
		var rel: Vector3 = pl.global_position - o
		var along := rel.dot(dir)
		var perp := (Vector3(rel.x, 0, rel.z) - dir * along).length()
		if along > 0.0 and along < 27.0 and perp < 1.8 and rel.y < 4.0:
			EnemyNet.hurt(self, pl, WHIP_DAMAGE, "maw")
			pl.add_impulse(dir * 16.0 + Vector3.UP * 7.0)
	for k in 5:
		EnemyNet.event(self, "_crack_fx", [o + dir * (k * 5.5 + 2.0)])
		_crack_fx(o + dir * (k * 5.5 + 2.0))

func _crack_fx(p: Vector3) -> void:
	Mk.burst(get_tree().current_scene, p + Vector3.UP * 0.4, Color(0.5, 0.06, 0.08), 12, 8.0, 0.18, 0.5, Vector3.UP, 70.0, -8.0)

## Red rings under every player; a blast from the eye a moment later.
func _gaze() -> void:
	for pl in EnemyNet.players_alive():
		queue_strike(Vector3(pl.global_position.x, 0, pl.global_position.z) + Vector3(pl.velocity.x, 0, pl.velocity.z) * 0.4, 1.4, 3.6, GAZE_DAMAGE, "gaze", Color(1.0, 0.15, 0.1))
	msg("IT LOOKS AT YOU", 1.0)

func _do_echo() -> void:
	match int(_p.get("echo", 0)):
		0:   # ABADDON: ghost hands slam down on every player
			for pl in EnemyNet.players_alive():
				queue_strike(Vector3(pl.global_position.x, 0, pl.global_position.z), 1.6, 7.0, HAND_DAMAGE, "hand", Color(1.0, 0.35, 0.05))
			msg("ECHO OF ABADDON", 1.2)
		1:   # SERAPH-9: torpedoes from the eye
			for k in (3 if phase == 2 else 4):
				var t: Node = _pick_target()
				var from := chest_point() + Vector3(randf_range(-6, 6), randf_range(-3, 3), 0)
				var dir: Vector3 = (t.global_position + Vector3.UP * 8.0 - from).normalized()
				EnemyNet.projectile({"velocity": dir * 15.0, "damage": dmg(TORP_DAMAGE), "radius": 0.9, "color": Color(1.0, 0.75, 0.25),
					"position": from, "target_peer": EnemyNet.peer_of(t)}, TORPEDO)
			msg("ECHO OF SERAPH-9 - PARRY THEM INTO THE EYE" if eye_open() else "ECHO OF SERAPH-9", 1.4)
		2:   # XAL'THUUN: racing lines of strikes
			for pl in EnemyNet.players_alive():
				var tgt := Vector3(pl.global_position.x, 0, pl.global_position.z)
				var from := tgt + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 20.0
				var dir := (tgt - from).normalized()
				for k in 10:
					queue_strike(from + dir * (k * 4.0), atk(0.7) + k * 0.09, 2.6, LINE_DAMAGE, "line", Color(0.4, 1.0, 0.5))
			msg("ECHO OF XAL'THUUN", 1.2)

func _strike(s: Array) -> void:
	var up := 6.0 if s[4] == "hand" else 4.0
	hurt_in_radius(s[0], s[2], s[3], up, Vector3.UP * 9.0)
	if s[4] == "hand":
		EnemyNet.shockwave({"damage": dmg(20.0), "max_radius": 22.0, "position": s[0] + Vector3.UP * 0.05})
	EnemyNet.event(self, "_strike_fx", [s[0], s[4]])
	_strike_fx(s[0], s[4])

func _strike_fx(g: Vector3, kind: String) -> void:
	var scene := get_tree().current_scene
	var col := Color(1.0, 0.2, 0.1)
	match kind:
		"hand":
			col = Color(1.0, 0.45, 0.1)
			var ghost := StandardMaterial3D.new()
			ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ghost.albedo_color = Color(1.0, 0.4, 0.1, 0.5)
			var hand := Mk.box(Vector3(7.0, 2.0, 9.0), ghost, g + Vector3.UP * 14.0)
			hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			scene.add_child(hand)
			var tw := hand.create_tween()
			tw.tween_property(hand, "global_position", g + Vector3.UP * 1.0, 0.12)
			tw.tween_property(ghost, "albedo_color:a", 0.0, 0.5)
			tw.tween_callback(hand.queue_free)
		"line":
			col = Color(0.4, 1.0, 0.5)
		"gaze":
			Mk.tracer(scene, chest_point(), g, Color(1.0, 0.2, 0.1), 0.6, 0.25)
	_impact_fx(g, 0.5 if kind != "hand" else 1.0, col)

## Singularity: the middle burns (host); the pull itself runs on every peer for its own player (_animate).
func _horizon_tick(delta: float) -> void:
	_horizon_t -= delta
	if _horizon_t > 0.0:
		return
	_horizon_t = 0.5
	for pl in EnemyNet.players_alive():
		var d: Vector3 = pl.global_position
		if Vector2(d.x, d.z).length() < HORIZON_R and d.y < 6.0:
			EnemyNet.hurt(self, pl, CORE_DPS * 0.5, "maw")

func _net_extra(d: Dictionary) -> void:
	if d.has("eye"):
		eye_t = 1.0 if d["eye"] else 0.0

# ------------------------------------------------------------------ posing (every peer)
func _animate(delta: float) -> void:
	if _eye_n == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var open := eye_open() and state != "intro"
	var lt := deg_to_rad(28.0 if open else -48.0)
	var lb := deg_to_rad(-26.0 if open else 46.0)
	_lid_t.rotation.x = lerp_angle(_lid_t.rotation.x, lt, 1.0 - exp(-5.0 * delta))
	_lid_b.rotation.x = lerp_angle(_lid_b.rotation.x, lb, 1.0 - exp(-5.0 * delta))
	_iris.position.x = sin(t * 1.7) * 0.25
	_iris.position.y = cos(t * 1.3) * 0.25
	_mats["eye"].emission_energy_multiplier = (8.0 if open else 2.0) + _windup_glow * 4.0 + sin(t * 5.0)
	_mats["flesh_glow"].emission_energy_multiplier = 2.5 + sin(t * 2.0) * 1.0 + (3.0 if phase == 3 else 0.0)
	_model.scale = Vector3.ONE * (1.0 + sin(t * 1.6) * 0.015)
	# SINGULARITY: pull + the burning centre
	_horizon.visible = phase == 3 and not dead
	if _horizon.visible:
		_horizon.global_position = Vector3(0, 0.08, 0)
		_horizon_mat.albedo_color.a = 0.6 + sin(t * 4.0) * 0.2
		var lp: Node = Game.player
		if lp != null and is_instance_valid(lp) and not lp.dead and not lp.get("downed"):
			var to := -Vector3(lp.global_position.x, 0, lp.global_position.z)
			if to.length() > 1.0:   # a steady drag toward the centre (collides with pillars like walking)
				lp.move_and_collide(to.normalized() * PULL * delta * clampf(to.length() / 20.0, 0.5, 1.0))
		if Engine.get_process_frames() % 6 == 0:
			var a := randf() * TAU
			Mk.burst(get_tree().current_scene, Vector3(sin(a) * 30.0, 0.5, cos(a) * 30.0), Color(0.6, 0.1, 0.2), 4, 6.0, 0.1, 1.2,
				-Vector3(sin(a), 0, cos(a)), 10.0, 0.0)

func _on_model_detached() -> void:
	_horizon.visible = false

func _death_motion(m: Node3D, tw: Tween) -> void:
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, 4.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "rotation:z", m.rotation.z + 6.0, 4.0)
