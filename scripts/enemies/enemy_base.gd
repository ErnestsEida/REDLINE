class_name EnemyBase
extends CharacterBody3D
## Shared enemy logic: health, hitboxes (body + head), blood, stagger, knockback, navigation, death,
## elite modifiers (see elites.gd), per-enemy sounds and the animation hook for rigs (see rig.gd).
##
## SUBCLASS CONTRACT (see dev-docs/CONTRACTS_0.2.md):
##   _init(): set enemy_id, max_hp, body_height, head_radius, body_radius, hit_radius, colors, flying...
##   _build_visual(body_mat, head_mat): build meshes/rig under `visual` (scaled by size_mult automatically)
##   _ai(delta, to_player, dist) -> Vector3 velocity (horizontal for walkers, full 3D for flyers)
##   _animate(delta): drive the rig (called every frame from _process)
##   use hurt_player(amount, source) for melee hits, dmg(x) to scale projectile damage, atk(t) to scale wind-up times
##   sounds: snd(kind) plays "<enemy_id>_<kind>" (falls back to generic)

const BLOOD := preload("res://scripts/fx/blood.gd")
static var GORE: Script = load("res://scripts/fx/gore.gd") if ResourceLoader.exists("res://scripts/fx/gore.gd") else null

var enemy_id := "enemy"
var sound_id := ""              # 0.7.0 variants reuse their parent's sounds
var max_hp := 2.0
var hp := 2.0
var move_speed := 8.0
var dead := false
var body_height := 1.8
var head_radius := 0.3
var body_radius := 0.45
var hit_radius := 0.5          # body hitbox radius
var flying := false
var stagger_immune := false    # only parries stagger it
var body_color := Color(0.5, 0.1, 0.1)
var head_color := Color(0.8, 0.75, 0.6)

# --- elite / scaling stats (set by Elites.prepare() BEFORE add_child)
var elite_mods: Array = []     # ids from Elites.MODS
var size_mult := 1.0
var damage_mult := 1.0         # outgoing damage
var speed_mult := 1.0
var attack_speed_mult := 1.0   # >1 = faster wind-ups / cooldowns
var damage_taken_mult := 1.0
var shield_hp := 0.0
var regen_per_sec := 0.0       # fraction of max hp per second
var vampiric := false
var volatile := false
var splitting := false
var berserk := false
var burning := false
var is_split_child := false
var sandy := false            # elite: hits drop no healing blood
var is_boss := false

var state := "chase"
var state_time := 0.0
var player: Player

var nav: NavigationAgent3D
var visual: Node3D
var rig: Rig                   # optional: set in _build_visual
var skinned := false           # 1.9.0: the greybox meshes were swapped for a Blender model (MobSkin)
var _body_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _flash := 0.0
var _windup_glow := 0.0
var _knock := Vector3.ZERO
var _repath := 0.0
var _since_hit := 99.0
var _burn_tick := 0.0
var _shield_mesh: MeshInstance3D
var _tag: Label3D
var _alive_time := 0.0

# --- LAN co-op (0.4.0): the host simulates; clients run PUPPETS (no AI) from 20 Hz snapshots.
var net_puppet := false        # true on clients (set from meta "net_puppet" before _ready)
var _net_buf: Array = []       # [[recv_s, pos, yaw, vel], ...]
var _net_last_local_hit := -10.0
var _net_snap_t := 0.0
var _retarget_t := 0.0
var _time_f := 1.0   # 1.0 Chronosphere time factor (1 = normal)
const NET_SNAP_RATE := 0.05
const NET_DELAY := 0.1

func _ready() -> void:
	add_to_group("enemy")
	collision_layer = Mk.LAYER_ENEMY
	collision_mask = Mk.LAYER_WORLD | Mk.LAYER_BARRIER
	floor_max_angle = deg_to_rad(50.0)
	# size scaling applies to collision + hitboxes + visual
	body_height *= size_mult
	head_radius *= size_mult
	body_radius *= size_mult
	hit_radius *= size_mult
	max_hp *= Tuning.enemy_hp_mult
	hp = max_hp
	player = Game.player
	net_puppet = bool(get_meta("net_puppet", false))

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = body_radius
	cap.height = maxf(body_height, body_radius * 2.0)
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	add_child(cs)

	nav = NavigationAgent3D.new()
	nav.path_desired_distance = 1.0
	nav.target_desired_distance = 1.0
	nav.radius = 0.6
	nav.height = body_height
	add_child(nav)

	visual = Node3D.new()
	add_child(visual)
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = body_color
	_body_mat.roughness = 0.75
	_body_mat.emission_enabled = true
	_body_mat.emission = Color.WHITE
	_body_mat.emission_energy_multiplier = 0.0
	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = head_color
	_head_mat.roughness = 0.6
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.6, 0.1)
	_head_mat.emission_energy_multiplier = 0.0
	_build_visual(_body_mat, _head_mat)
	var slots := {"body": _body_mat, "head": _head_mat}
	slots.merge(_skin_slots())
	skinned = MobSkin.apply(visual, MobSkin.key_for(get_script()), _body_mat, _head_mat, slots) > 0
	visual.scale = Vector3.ONE * size_mult
	_optimize_visual()

	# hitboxes (Area3D, layer HITBOX) - hitscan rays hit these, not the movement capsule
	_build_hitboxes()
	Elites.decorate(self)

	Sfx.play_at("spawn", global_position + Vector3.UP, -4.0)
	snd("alert", -2.0)
	Mk.burst(get_tree().current_scene, global_position + Vector3.UP, Color(1.0, 0.4, 0.1), 20, 6.0, 0.1, 0.5, Vector3.UP, 180.0, 0.0)
	if Net.is_online():
		if Net.is_host():
			Net.announce_enemy.call_deferred(self)   # deferred: spawners set is_boss etc. right after add_child
		elif not net_puppet:
			# an enemy created locally on a client (e.g. a pack mate spawned by a puppet's _ready):
			# the host spawns the real one, so this stray copy must disappear
			dead = true
			remove_from_group("enemy")
			visible = false
			set_physics_process(false)
			queue_free.call_deferred()

## 0.9.1 perf: merge static rig meshes, and let one invisible capsule cast the shadow instead of
## every body part (shadow passes were most of the draw calls in big fights). Bosses keep real shadows.
static var _headless := -1
func _optimize_visual() -> void:
	if rig != null and not skinned:
		rig.merge_static(str(get_script().resource_path))
	if self is BossBase:
		return
	for g in visual.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proxy := MeshInstance3D.new()
	proxy.name = "ShadowProxy"
	var cm := CapsuleMesh.new()
	cm.radius = maxf(0.2, hit_radius / maxf(size_mult, 0.01))
	cm.height = maxf(body_height / maxf(size_mult, 0.01), cm.radius * 2.0)
	cm.radial_segments = 8
	cm.rings = 2
	proxy.mesh = cm
	proxy.position.y = cm.height * 0.5
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	proxy.name = "ShadowProxy"
	visual.add_child(proxy)

static func headless() -> bool:
	if _headless < 0:
		_headless = 1 if DisplayServer.get_name() == "headless" else 0
	return _headless == 1

func _build_hitboxes() -> void:
	_add_hitbox(false, CapsuleShape3D.new(), Vector3(0, (body_height - head_radius * 2.0) * 0.5, 0))
	_add_hitbox(true, SphereShape3D.new(), Vector3(0, body_height - head_radius, 0))

## World position of the weak point (used by coins / aim helpers).
func head_position() -> Vector3:
	return global_position + global_basis.y * (body_height - head_radius)

func _add_hitbox(is_head: bool, shape: Shape3D, pos: Vector3) -> void:
	var a := Area3D.new()
	a.collision_layer = Mk.LAYER_HITBOX
	a.collision_mask = 0
	a.monitoring = false
	a.set_meta("enemy", self)
	a.set_meta("head", is_head)
	var cs := CollisionShape3D.new()
	if shape is CapsuleShape3D:
		shape.radius = hit_radius * Tuning.hitbox_scale
		shape.height = maxf(body_height - head_radius * 2.0 + 0.1, hit_radius * 2.0)
	elif shape is SphereShape3D:
		shape.radius = ((head_radius + 0.05) * Tuning.head_hitbox_scale) if head_radius > 0.0 else hit_radius * Tuning.hitbox_scale
	cs.shape = shape
	a.add_child(cs)
	a.position = pos
	add_child(a)

## 1.9.0 override: extra animated materials the Blender model's material names map to (name -> material).
func _skin_slots() -> Dictionary:
	return {}

## Override: build meshes under `visual`.
func _build_visual(_bm: StandardMaterial3D, _hm: StandardMaterial3D) -> void:
	pass

## Override: per-state AI.
func _ai(_delta: float, _to_player: Vector3, _dist: float) -> Vector3:
	return Vector3.ZERO

## Override: animate the rig. Default: generic walk/idle on a biped rig if present.
func _animate(delta: float) -> void:
	if rig:
		var spd := Vector2(velocity.x, velocity.z).length()
		rig.auto_locomotion(delta, spd, move_speed * size_mult)

# ------------------------------------------------------------------ helpers for subclasses
## Scaled outgoing damage (elite damage mult + global per-round enemy damage scaling).
func dmg(amount: float) -> float:
	return amount * damage_mult

## Scaled wind-up / cooldown time (frenzied, berserk...).
func atk(t: float) -> float:
	var m := attack_speed_mult
	if berserk and hp < max_hp * 0.5:
		m *= 1.5
	return t / maxf(m, 0.1)

## Melee/contact hit on the player. Handles elite damage + vampiric.
func hurt_player(amount: float, source := "") -> void:
	if net_puppet:
		return
	if player == null or player.dead:
		return
	var before := player.hp
	player.take_damage(dmg(amount), global_position, source if source != "" else enemy_id)
	if vampiric and player.hp < before:
		heal_self((before - player.hp) * 0.02 * max_hp)

func heal_self(amount: float) -> void:
	if net_puppet:
		return
	hp = minf(max_hp, hp + amount)

## Plays "<enemy_id>_<kind>" at the enemy (if that sound exists), else `fallback`.
func snd(kind: String, volume_db := 0.0, fallback := "") -> void:
	var name := "%s_%s" % [sound_id if sound_id != "" else enemy_id, kind]
	var pos := global_position + Vector3.UP * body_height * 0.6
	if Sfx.has_sound(name):
		Sfx.play_at(name, pos, volume_db)
	elif fallback != "":
		Sfx.play_at(fallback, pos, volume_db)

func current_speed_mult() -> float:
	var m := speed_mult * Tuning.enemy_speed_mult
	if berserk and hp < max_hp * 0.5:
		m *= 1.4
	if chill_t > 0.0:
		m *= 0.55   # 0.9.0 Frost Rounds
	return m * _time_f

## 0.9.0 Frost Rounds: slow for t seconds (host; clients forward with Net.request_call).
var chill_t := 0.0
func apply_chill(t: float) -> void:
	if net_puppet:
		Net.request_call(self, "apply_chill", [t])
		return
	chill_t = maxf(chill_t, t)

func _physics_process(delta: float) -> void:
	if chill_t > 0.0:
		chill_t -= delta
	if mark_t > 0.0:
		mark_t -= delta
	if shred > 0:
		_shred_t -= delta
		if _shred_t <= 0.0:
			shred = 0
	if dead:
		return
	if net_puppet:
		_puppet_physics(delta)
		return
	# 0.9.1 perf: enemies far from their target think + move every 2nd physics tick (with 2x delta)
	if _far and not is_boss:
		_lod_acc += delta
		_lod_flip = not _lod_flip
		if _lod_flip:
			return
		delta = _lod_acc
	_lod_acc = 0.0
	_retarget_t -= delta
	if player == null or not is_instance_valid(player) or player.dead or _retarget_t <= 0.0:
		_retarget_t = 1.0
		var t := pick_target()
		if t != null:
			player = t
		if player == null:
			return
	# 1.0 powers: Chronosphere slows time around this enemy; a Spectre target is lost
	_time_f = Powers.time_factor(global_position) if Powers.any_active else 1.0
	var raw_delta := delta
	delta *= _time_f
	state_time += delta
	_alive_time += delta
	_since_hit += delta
	var to_p := player.global_position - global_position
	var dist := Vector2(to_p.x, to_p.z).length()
	_far = dist > LOD_FAR

	var move := Vector3.ZERO
	if state == "stagger":
		if state_time > stagger_time():
			_set_state("chase")
	elif player.power == "spectre" and not is_boss:
		move = Vector3.ZERO   # lost track of the Spectre: stand around confused
	else:
		move = _ai(delta, to_p, dist) * current_speed_mult()

	var step_k := raw_delta / maxf(get_physics_process_delta_time(), 0.0001)   # 2 when LOD-skipping
	if flying:
		_knock = _knock.move_toward(Vector3.ZERO, 30.0 * delta)
		velocity = move + _knock
		_slide_scaled(step_k)
	else:
		_knock = _knock.move_toward(Vector3.ZERO, 25.0 * delta)
		velocity.x = move.x + _knock.x
		velocity.z = move.z + _knock.z
		if _knock.y > 0.0:
			velocity.y = _knock.y
			_knock.y = 0.0
		velocity.y -= Tuning.gravity * delta
		if is_on_floor() and velocity.y < 0.0:
			velocity.y = -1.0
		_slide_scaled(step_k)
		_climb_assist(move, raw_delta)

	# face the player (smoothly)
	var flat := Vector3(to_p.x, 0.0, to_p.z)
	if flat.length() > 0.1 and _should_face_player():
		var target_yaw := atan2(-flat.x, -flat.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-10.0 * delta))

	_elite_tick(delta, dist)

	if global_position.y < -30.0:
		die({"source": "void"})
	elif Net.is_online():
		_net_snap_t -= delta
		if _net_snap_t <= 0.0:
			_net_snap_t = NET_SNAP_RATE
			_net_queue_snapshot()

const LOD_FAR := 32.0
var _far := false
var _lod_flip := false
var _lod_acc := 0.0

# ------------------------------------------------------------------ 1.4 climb assist
var _climb_stuck := 0.0
var _shortcut := false
var _climb_cool := 0.0
var _last_xz := Vector2.INF
const CLIMB_HEIGHT := 2.8   # ledges up to ~2.4 m (track beds, channels, ramp sides, crates)

## Ground enemies that keep walking into a ledge / wall (a sunken track bed, a ramp's side, a crate) hop
## up and over instead of being stuck until someone kills them.
func _climb_assist(move: Vector3, delta: float) -> void:
	_climb_cool -= delta
	var xz := Vector2(global_position.x, global_position.z)
	var want := Vector2(move.x, move.z).length()
	if _last_xz == Vector2.INF or not is_on_floor() or want < 1.0:
		_last_xz = xz
		_climb_stuck = maxf(0.0, _climb_stuck - delta)
		return
	var moved := xz.distance_to(_last_xz)
	_last_xz = xz
	var blocked := false
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		var other := col.get_collider()
		if absf(n.y) < 0.5 and not (other is Node and (other as Node).is_in_group("enemy")) \
				and Vector2(n.x, n.z).dot(Vector2(move.x, move.z).normalized()) < -0.3:
			blocked = true
	if blocked and moved < want * delta * 0.35:
		_climb_stuck += delta
	else:
		_climb_stuck = maxf(0.0, _climb_stuck - delta * 2.0)
	if _climb_stuck > 0.3 and _climb_cool <= 0.0:
		_climb_stuck = 0.0
		_climb_cool = 0.9
		velocity.y = sqrt(2.0 * Tuning.gravity * CLIMB_HEIGHT)
		var f := Vector3(move.x, 0.0, move.z).normalized()
		_knock.x += f.x * 3.5
		_knock.z += f.z * 3.5

## move_and_slide that covers `k` physics ticks (k = 2 for LOD-skipped enemies).
func _slide_scaled(k: float) -> void:
	if k > 1.01:
		var v := velocity
		velocity = v * k
		move_and_slide()
		velocity = velocity / k
	else:
		move_and_slide()

## Override to stop turning toward the player (e.g. during a lunge).
func _should_face_player() -> bool:
	return state != "lunge"

func _elite_tick(delta: float, dist: float) -> void:
	if regen_per_sec > 0.0 and _since_hit > 2.0 and hp < max_hp:
		heal_self(max_hp * regen_per_sec * delta)
	if burning and player != null and not player.dead:
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			if dist < 3.5 * size_mult and absf(player.global_position.y - global_position.y) < 3.0:
				player.take_damage(dmg(4.0), global_position, "burn")

var _anim_acc := 0.0
var _anim_frame := 0
func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 8.0)
	_body_mat.emission_energy_multiplier = _flash * 2.0
	_head_mat.emission_energy_multiplier = _flash * 2.0 + _windup_glow * 3.0
	if rig:
		rig.windup = _windup_glow
	if _shield_mesh:
		_shield_mesh.visible = shield_hp > 0.0
	# 0.9.1 perf: animation LOD - far enemies animate at a lower rate, a headless server not at all
	if headless() and not Game.autotest:
		return
	_anim_acc += delta
	_anim_frame += 1
	# near (< 12 m): every frame; otherwise capped at 60 Hz, 30 Hz past 30 m, 15 Hz past 50 m
	var min_dt := 0.0
	var cam := get_viewport().get_camera_3d()
	if cam != null and not is_boss:
		var d2 := cam.global_position.distance_squared_to(global_position)
		if d2 > 2500.0:
			min_dt = 1.0 / 15.0
		elif d2 > 900.0:
			min_dt = 1.0 / 30.0
		elif d2 > 144.0:
			min_dt = 1.0 / 60.0
	if _anim_acc < min_dt:
		return
	_animate(_anim_acc)
	_anim_acc = 0.0

## Steering toward a point using the navmesh (falls back to straight line) plus separation.
func _nav_dir_to(target: Vector3, delta: float) -> Vector3:
	_repath -= delta
	if _repath <= 0.0:
		_repath = 0.2
		nav.target_position = target
		_shortcut = false
		# 1.4: target just above a ledge (track bed, channel) but the walkway goes the long way round ->
		# walk straight at the wall and let _climb_assist hop it.
		var rise := target.y - global_position.y
		if not flying and rise > 0.4 and rise < CLIMB_HEIGHT:
			var straight := Vector2(target.x - global_position.x, target.z - global_position.z).length()
			var path := nav.get_current_navigation_path()
			var plen := 0.0
			var prev := global_position
			for q in path:
				plen += prev.distance_to(q)
				prev = q
			_shortcut = straight < 30.0 and (path.is_empty() or plen > straight * 1.8 + 6.0)
	var next := nav.get_next_path_position()
	var d := next - global_position
	d.y = 0.0
	if _shortcut or d.length() < 0.2 or nav.is_navigation_finished():
		d = target - global_position
		d.y = 0.0
	var dir := d.normalized() if d.length() > 0.01 else Vector3.ZERO
	return (dir + _separation()).normalized()

func _separation() -> Vector3:
	var push := Vector3.ZERO
	var r := 1.6 * maxf(size_mult, 0.7)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == self or not is_instance_valid(e):
			continue
		var d: Vector3 = global_position - e.global_position
		d.y = 0.0
		var l := d.length()
		if l < r and l > 0.01:
			push += d / l * (r - l)
	return push * 0.8

func _set_state(s: String) -> void:
	state = s
	state_time = 0.0
	if s != "windup" and not s.ends_with("windup"):
		_windup_glow = 0.0

# ------------------------------------------------------------------ damage
## Headshot multiplier per damage source (applied once, centrally; weapons just set info.head).
const HEAD_MULTS := {"revolver": 2.0, "piercer": 2.0, "sharpshooter": 2.0, "rail": 2.0, "railcannon": 2.0,
	"minigun": 1.5, "minigun_burn": 1.5, "shotgun": 1.6, "sawblade": 1.5, "cannonball": 1.5, "punch": 1.5, "knuckle": 1.5}

static func head_mult_for(source: String) -> float:
	if source in ["revolver", "piercer", "sharpshooter"]:
		return Tuning.head_mult
	return HEAD_MULTS.get(source, 1.5)

## 1.6.0 SHREDDER (minigun card): stacks of +3% damage taken, up to 15, gone 2 s after the last hit.
var shred := 0
var _shred_t := 0.0
var mark_t := 0.0   # 1.8.0 Marked for Death (revolver card): +40% damage taken while > 0

func add_shred() -> void:
	shred = mini(shred + 1, 15)
	_shred_t = 2.0

func take_damage(info: Dictionary) -> void:
	if dead:
		return
	if shred > 0 and not info.get("shredded", false):
		info = info.duplicate()
		info["amount"] = float(info.get("amount", 1.0)) * (1.0 + 0.03 * shred)
		info["shredded"] = true
	if info.get("head", false) and not info.get("head_applied", false):
		info = info.duplicate()
		info["amount"] = float(info.get("amount", 1.0)) * head_mult_for(info.get("source", ""))
		info["head_applied"] = true
	if net_puppet:
		_puppet_take_damage(info)
		return
	var amount: float = info.get("amount", 1.0)
	if is_player_source(info.get("source", "")) and not info.get("premultiplied", false):
		amount *= Tuning.player_damage_mult * _crit(info) * WeaponUpgrades.hit_mult(self, info)
		if Tuning.lifesteal > 0.0 and player != null:
			player.heal(amount * Tuning.lifesteal * 10.0)
	amount *= damage_taken_mult
	var point: Vector3 = info.get("point", global_position + Vector3.UP)
	var dir: Vector3 = info.get("dir", Vector3.UP)
	_since_hit = 0.0
	if shield_hp > 0.0:
		var absorbed := minf(shield_hp, amount)
		shield_hp -= absorbed
		amount -= absorbed
		Mk.burst(get_tree().current_scene, point, Color(0.4, 0.8, 1.0), 8, 5.0, 0.06, 0.3, -dir, 60.0, 0.0)
		if shield_hp <= 0.0:
			Sfx.play_at("shield_break" if Sfx.has_sound("shield_break") else "parry", point, -2.0)
		if amount <= 0.0:
			Events.enemy_hit.emit(self, info)
			Sfx.play("hit", -8.0)
			return
	hp -= amount
	info["final"] = amount
	if Net.is_online():
		Net.send_enemy_hit(self, info, int(info.get("peer", 0)))
	_flash = 1.0
	if rig:
		rig.flinch(dir, minf(1.0, amount / maxf(max_hp * 0.3, 0.1)))
	var scene := get_tree().current_scene
	BLOOD.spawn(scene, point, (-dir + Vector3.UP * 0.5).normalized(), 0.0 if sandy else amount * Tuning.blood_heal_per_damage,
		int(clampf(amount * 12.0, 8.0, 40.0)), _attacker(info))
	Events.enemy_hit.emit(self, info)
	if info.get("head", false):
		Sfx.play("headshot", -2.0, 0.05, Game.combo_pitch)
	else:
		Sfx.play("hit", -4.0, 0.05, Game.combo_pitch)
	if hp <= 0.0:
		die(info)
	else:
		snd("hurt", -6.0)
		if info.get("stagger", false) and (not stagger_immune or info.get("source", "") == "parry"):
			_set_state("stagger")

func stagger_time() -> float:
	return 0.45

## Damage sources that come from the player (upgrades multiply these).
const ENEMY_SOURCES := ["husk", "spitter", "brute", "drone", "shockwave", "void", "test", "drone_blast",
	"leaper", "gunner", "bloater", "sentry", "phantom", "shieldbearer", "swarmer", "summoner", "mortar",
	"burn", "volatile", "enemy", "lava", "event"]

## 0.6.0 critical hits (Crit Lens / Sharpened Edge): marks info["crit"], returns the multiplier.
func _crit(info: Dictionary) -> float:
	if Tuning.crit_chance > 0.0 and not info.get("proc", false) and randf() < Tuning.crit_chance:
		info["crit"] = true
		return Tuning.crit_mult
	return 1.0

static func is_player_source(src: String) -> bool:
	return src not in ENEMY_SOURCES

func knockback(v: Vector3) -> void:
	if net_puppet:
		Net.request_knockback(self, v)
		return
	_knock += v * knock_scale()

## Heavy enemies resist knockback.
func knock_scale() -> float:
	return 1.0 / maxf(size_mult * size_mult, 0.5)

func is_parryable() -> bool:
	return false

func parried(dir: Vector3) -> void:
	knockback(dir * 14.0 + Vector3.UP * 5.0)
	take_damage({"amount": Tuning.parry_melee_damage, "point": global_position + Vector3.UP * 1.2,
		"dir": dir, "source": "parry", "stagger": true, "airborne": player != null and player.is_airborne()})

func die(info: Dictionary) -> void:
	if dead:
		return
	dead = true
	remove_from_group("enemy")
	if Net.is_online() and not net_puppet:
		if not info.has("peer"):
			info["peer"] = Net.local_id() if is_player_source(info.get("source", "")) else 0
		Net.send_enemy_death(self, info)
	info["local"] = int(info.get("peer", Net.local_id())) == Net.local_id()
	var scene := get_tree().current_scene
	var center := global_position + Vector3.UP * body_height * 0.5
	if info.get("source", "") != "void":
		BLOOD.spawn(scene, center, Vector3.UP, 0.0 if sandy else Tuning.kill_heal, 40)
		if GORE != null and GORE.has_method("on_enemy_death"):
			GORE.on_enemy_death(self, info)   # 0.3.0 gore: dismemberment, decals (fx agent)
		else:
			_spawn_gibs(scene, center, info.get("dir", Vector3.UP))
		if Sfx.has_sound(enemy_id + "_death"):
			snd("death", 0.0)
		else:
			Sfx.play_at("enemy_die", center, 0.0)
	Game.hitstop(Tuning.hitstop_kill)
	Events.enemy_killed.emit(self, info)
	if is_boss:
		Events.boss_defeated.emit(self)
	if not net_puppet:
		# death effects that hurt / spawn things are host-side (phase 2 replicates their visuals)
		_on_death(info)
		Elites.on_death(self, info)
	queue_free()

## Override for death effects (e.g. drone explosion).
func _on_death(_info: Dictionary) -> void:
	pass

func _spawn_gibs(scene: Node, center: Vector3, dir: Vector3) -> void:
	for i in 6:
		var rb := RigidBody3D.new()
		rb.collision_layer = Mk.LAYER_DEBRIS
		rb.collision_mask = Mk.LAYER_WORLD
		var s := randf_range(0.15, 0.35) * size_mult
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3.ONE * s
		cs.shape = bs
		rb.add_child(cs)
		var col := body_color if i % 2 == 0 else Color(0.6, 0.02, 0.02)
		var gib_mesh := Mk.box(Vector3.ONE * s, Mk.mat(col))
		rb.add_child(gib_mesh)
		rb.position = center + Vector3(randf_range(-0.3, 0.3), randf_range(-0.5, 0.5), randf_range(-0.3, 0.3))
		scene.add_child(rb)
		rb.linear_velocity = (dir * 6.0 + Vector3(randf_range(-4, 4), randf_range(3, 8), randf_range(-4, 4)))
		rb.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
		var tw := rb.create_tween()
		tw.tween_interval(2.5)
		tw.tween_property(gib_mesh, "scale", Vector3.ONE * 0.01, 0.5)
		tw.tween_callback(rb.queue_free)

# ================================================================== LAN co-op
## Host: choose who to chase among all living players (sticky: only switch if someone is much closer).
func pick_target() -> Player:
	var best: Player = null
	var best_d := INF
	for p in Game.players:
		if not is_instance_valid(p) or p.dead:
			continue
		var d: float = p.global_position.distance_to(global_position)
		if p == player:
			d *= 0.7
		match p.power:   # 1.0 powers: giants draw aggro (two giants split by distance), spectres are ignored
			"gigantism": d *= 0.1
			"spectre": d *= 8.0
		if d < best_d:
			best_d = d
			best = p
	if best == null and Game.player != null and is_instance_valid(Game.player):
		best = Game.player
	return best

## Host: this enemy's snapshot row is gathered by NetSession (13 floats + state string).
func net_snapshot_row() -> Array:
	return [float(Net.net_id_of(self)), global_position.x, global_position.y, global_position.z, rotation.y,
		velocity.x, velocity.y, velocity.z, state_time, hp, max_hp, _windup_glow, shield_hp]

func _net_queue_snapshot() -> void:
	var s := Net.session()
	if s:
		s.queue_enemy(self)

## Client: snapshot from the host.
func net_push_snapshot(f: PackedFloat32Array, st: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_net_buf.append([now, Vector3(f[1], f[2], f[3]), f[4], Vector3(f[5], f[6], f[7])])
	while _net_buf.size() > 20:
		_net_buf.pop_front()
	if st != state:
		state = st
	state_time = f[8]
	# keep a locally predicted lower hp for a moment after our own hits
	if now - _net_last_local_hit > 0.3 or f[9] < hp:
		hp = f[9]
	max_hp = f[10]
	_windup_glow = f[11]
	shield_hp = f[12]

func _puppet_physics(delta: float) -> void:
	state_time += delta
	if _net_buf.is_empty():
		return
	var t := Time.get_ticks_msec() / 1000.0 - NET_DELAY
	var n := _net_buf.size()
	var pos: Vector3 = _net_buf[-1][1]
	var yaw: float = _net_buf[-1][2]
	var vel: Vector3 = _net_buf[-1][3]
	if t <= _net_buf[0][0]:
		pos = _net_buf[0][1]
		yaw = _net_buf[0][2]
	else:
		for i in range(n - 1, -1, -1):
			if _net_buf[i][0] <= t:
				if i == n - 1:
					var dt := minf(t - _net_buf[i][0], 0.15)
					pos = _net_buf[i][1] + _net_buf[i][3] * dt
					yaw = _net_buf[i][2]
					vel = _net_buf[i][3]
				else:
					var a: Array = _net_buf[i]
					var b: Array = _net_buf[i + 1]
					var k := clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
					pos = (a[1] as Vector3).lerp(b[1], k)
					if (a[1] as Vector3).distance_to(b[1]) > 10.0:
						pos = b[1]   # teleport (phantom blink, rescue) snaps
					yaw = lerp_angle(a[2], b[2], k)
					vel = (a[3] as Vector3).lerp(b[3], k)
				break
	global_position = pos
	rotation.y = yaw
	velocity = vel
	if player == null or not is_instance_valid(player):
		player = Game.player

## Client-side hit on a puppet: instant local feedback, the host applies the real damage.
func _puppet_take_damage(info: Dictionary) -> void:
	var src: String = info.get("source", "")
	if not is_player_source(src) or info.get("net_remote", false):
		return   # enemy-made damage (explosions etc.) is simulated on the host only
	var amount: float = info.get("amount", 1.0)
	if not info.get("premultiplied", false):
		amount *= Tuning.player_damage_mult * _crit(info) * WeaponUpgrades.hit_mult(self, info)
		if Tuning.lifesteal > 0.0 and Game.player != null:
			Game.player.heal(amount * Tuning.lifesteal * 10.0)
	var sent := info.duplicate()
	sent["amount"] = amount
	Net.request_damage(self, sent)
	# local prediction + feedback
	var predicted := amount * damage_taken_mult
	if shield_hp > 0.0:
		var absorbed := minf(shield_hp, predicted)
		shield_hp -= absorbed
		predicted -= absorbed
	_net_last_local_hit = Time.get_ticks_msec() / 1000.0
	hp = maxf(0.01, hp - predicted)
	info["final"] = predicted
	info["peer"] = Net.local_id()
	_net_hit_fx(info, predicted, true)
	Events.enemy_hit.emit(self, info)

## 1.6.0: the player who dealt this hit (host side), or null for non-player damage. Blood that nobody
## stood close enough to drink still heals them a little (ranged healing).
func _attacker(info: Dictionary) -> Node:
	if not is_player_source(info.get("source", "")):
		return null
	if info.has("peer") and int(info["peer"]) > 0:
		return EnemyNet.player_of_peer(int(info["peer"]))
	return Game.player

## Client: someone else's hit (or the host's) - visuals + blood (which can heal us if we're close).
func net_remote_hit(info: Dictionary) -> void:
	if dead:
		return
	_net_hit_fx(info, float(info.get("final", info.get("amount", 1.0))), false)

func _net_hit_fx(info: Dictionary, amount: float, own: bool) -> void:
	var point: Vector3 = info.get("point", global_position + Vector3.UP)
	var dir: Vector3 = info.get("dir", Vector3.UP)
	_since_hit = 0.0
	if amount <= 0.0:
		return
	_flash = 1.0
	if rig:
		rig.flinch(dir, minf(1.0, amount / maxf(max_hp * 0.3, 0.1)))
	BLOOD.spawn(get_tree().current_scene, point, (-dir + Vector3.UP * 0.5).normalized(),
		0.0 if sandy else amount * Tuning.blood_heal_per_damage, int(clampf(amount * 12.0, 8.0, 40.0)))
	if own:
		if info.get("head", false):
			Sfx.play("headshot", -2.0, 0.05, Game.combo_pitch)
		else:
			Sfx.play("hit", -4.0, 0.05, Game.combo_pitch)
	else:
		Sfx.play_at("hit", point, -8.0)
