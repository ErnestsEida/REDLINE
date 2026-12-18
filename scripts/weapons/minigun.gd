extends WeaponBase
## Minigun (0.8.0, slot 3 - replaces the Nailgun). Hold LMB: the barrels spin up, then a hose of
## hitscan bullets. The longer you hold, the wider the spread. Variants (press 3 again):
##   SPINNER  : hold RMB to keep the barrels spinning without shooting (no spin-up when you fire)
##   OVERHEAT (card): firing builds heat; RMB vents it as DRAGON'S BREATH - a burst of burning rounds
##                    at triple rate that also set off cores and rockets they pass

const FIRE_INTERVAL := 0.045
const SPREAD_MIN := 1.2
const SPREAD_MAX := 4.5
const DAMAGE := 0.12
const SPINUP := 0.45
const HEAT_PER_SEC := 0.3
const MIN_VENT := 0.25
const VARIANT_NAMES := ["SPINNER", "OVERHEAT"]
const VARIANT_COLORS := [Color(1.0, 0.8, 0.3), Color(1.0, 0.35, 0.1)]

var _fire_cd := 0.0
var _spin := 0.0          # 0..1 barrel spin
var _spin_angle := 0.0
var _hold := 0.0          # seconds of continuous fire (spread)
var _shot := 0
var heat := 0.0
var vent_time := 0.0
var _barrels: Node3D
var _glow_mats: Array[StandardMaterial3D] = []
var _heat_mats: Array[StandardMaterial3D] = []
var _heat_kit: Node3D
var _belt: Node3D

func _init() -> void:
	id = "minigun"
	display_name = "MINIGUN"
	rest = Vector3(0.24, -0.26, -0.48)
	flash_color = Color(1.0, 0.75, 0.3)
	variant_names = VARIANT_NAMES
	variant_colors = VARIANT_COLORS

func build() -> void:
	var gm := VM.gunmetal()
	var st := VM.steel()
	var dk := VM.dark()
	var paint := VM.paint(Color(0.55, 0.42, 0.16))
	# body: motor housing + ammo box + carry handle
	VM.box(self, Vector3(0.1, 0.11, 0.24), paint, Vector3(0, 0.02, -0.02))
	VM.box(self, Vector3(0.104, 0.02, 0.2), gm, Vector3(0, 0.085, -0.02))
	VM.box(self, Vector3(0.09, 0.09, 0.1), dk, Vector3(0, 0.0, 0.13))                 # motor
	VM.cylz(self, 0.035, 0.05, gm, Vector3(0, 0.0, 0.2), -1.0, 12)
	VM.box(self, Vector3(0.08, 0.1, 0.12), VM.paint(Color(0.25, 0.3, 0.2)), Vector3(-0.1, -0.04, 0.0))   # ammo box
	VM.box(self, Vector3(0.02, 0.016, 0.14), dk, Vector3(0, 0.15, -0.02))              # handle
	for z in [-0.08, 0.04]:
		VM.box(self, Vector3(0.016, 0.06, 0.016), dk, Vector3(0, 0.12, z))
	# ammo belt feeding from the box (links)
	_belt = Node3D.new()
	add_child(_belt)
	for i in 7:
		var a := float(i) / 6.0
		VM.box(_belt, Vector3(0.03, 0.012, 0.016), VM.glow(Color(0.9, 0.7, 0.3), 0.4),
			Vector3(-0.07 + a * 0.05, 0.01 + sin(a * PI) * 0.03, -0.04 + a * 0.02))
	# barrel cluster (spins): 6 barrels + clamps + muzzle ring
	_barrels = Node3D.new()
	_barrels.position = Vector3(0, 0.025, -0.16)
	add_child(_barrels)
	for i in 6:
		var a := i * TAU / 6.0
		VM.cylz(_barrels, 0.011, 0.3, st, Vector3(cos(a), sin(a), 0) * 0.034 + Vector3(0, 0, -0.13), -1.0, 8)
	VM.cylz(_barrels, 0.014, 0.32, dk, Vector3(0, 0, -0.13), -1.0, 8)
	for z in [-0.02, -0.16, -0.27]:
		VM.ringz(_barrels, 0.04, 0.052, gm, Vector3(0, 0, z))
	# glowing vents along the housing (spin glow)
	for i in 3:
		var m := VM.glow(VARIANT_COLORS[0], 0.4)
		_glow_mats.append(m)
		VM.box(self, Vector3(0.106, 0.008, 0.03), m, Vector3(0, 0.05 - i * 0.025, -0.08))
	# overheat kit: radiator fins
	_heat_kit = Node3D.new()
	add_child(_heat_kit)
	for side in [-1, 1]:
		for i in 5:
			var hm := VM.glow(Color(1.0, 0.35, 0.05), 0.2)
			_heat_mats.append(hm)
			VM.box(_heat_kit, Vector3(0.012, 0.08, 0.02), hm, Vector3(side * 0.058, 0.025, -0.11 + i * 0.03))
	# grip
	VM.box(self, Vector3(0.045, 0.12, 0.055), VM.rubber(), Vector3(0, -0.08, 0.09), Vector3(18, 0, 0))
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.025, -0.47)
	add_child(muzzle)
	flash = VM.muzzle_flash(muzzle, Vector3.ZERO, flash_color, 0.09)
	on_variant_changed()

func on_variant_changed() -> void:
	if _heat_kit:
		_heat_kit.visible = variant == 1
	var c: Color = VARIANT_COLORS[variant]
	for m in _glow_mats:
		m.albedo_color = c
		m.emission = c

func hud_bars() -> Array:
	if variant == 1:
		return [{"value": heat if vent_time <= 0.0 else vent_time / 2.0, "color": VARIANT_COLORS[1], "segments": 0}]
	return [{"value": _spin, "color": VARIANT_COLORS[0], "segments": 0}]

func background_tick(delta: float) -> void:
	_fire_cd -= delta
	if vent_time > 0.0:
		vent_time -= delta
	elif not (visible and Input.is_action_pressed("fire")):
		heat = maxf(0.0, heat - 0.08 * delta)

func on_unequip() -> void:
	_spin = 0.0
	_hold = 0.0

func spinup_time() -> float:
	return SPINUP / (1.0 + 0.35 * WeaponUpgrades.lv("mg_barrels"))

func physics_tick(delta: float, can_fire: bool) -> void:
	var holding := can_fire and Input.is_action_pressed("fire")
	var spin_only := can_fire and variant == 0 and Input.is_action_pressed("alt_fire")
	var venting := variant == 1 and vent_time > 0.0
	_spin = clampf(_spin + (delta / spinup_time() if (holding or spin_only or venting) else -delta * 1.5), 0.0, 1.0)
	_hold = _hold + delta if holding else maxf(0.0, _hold - delta * 3.0)
	if (holding or venting) and _spin >= 0.999 and _fire_cd <= 0.0:
		var interval := cd(FIRE_INTERVAL) / (1.0 + 0.1 * WeaponUpgrades.lv("mg_barrels"))
		if venting:
			interval /= 3.0
		_fire_cd = interval
		_fire_bullet(venting)
		if variant == 1 and not venting:
			heat = minf(1.0, heat + HEAT_PER_SEC * interval)
	if can_fire and variant == 1 and Input.is_action_just_pressed("alt_fire") and vent_time <= 0.0:
		if heat >= MIN_VENT:
			vent_time = 0.4 + heat * 1.6
			heat = 0.0
			kick(0.05, 6.0)
			Sfx.play("nail_overheat" if Sfx.has_sound("nail_overheat") else "nailgun_alt", 0.0)
			Events.style_event.emit("DRAGON'S BREATH", 0.0)
		else:
			Events.hud_message.emit("NOT ENOUGH HEAT", 0.8)

func visual_tick(delta: float) -> void:
	update_flash(delta)
	_spin_angle += _spin * 45.0 * delta
	_barrels.rotation.z = _spin_angle
	_belt.position.y = sin(_spin_angle * 3.0) * 0.002 * _spin
	for m in _glow_mats:
		m.emission_energy_multiplier = 0.3 + _spin * 4.0
	if variant == 1:
		var h := 1.0 if vent_time > 0.0 else heat
		for m in _heat_mats:
			m.emission_energy_multiplier = 0.1 + h * 5.0 + (sin(Time.get_ticks_msec() * 0.03) * 1.5 if vent_time > 0.0 else 0.0)

func _fire_bullet(burning := false) -> void:
	fired()
	_shot += 1
	kick(0.01, 0.9, randf_range(-0.5, 0.5))
	player.add_trauma(0.025)
	Sfx.play("nailgun_fire", -9.0, 0.1)
	fire_flash(1.6, 3.5)
	var from := eye()
	var fwd := aim()
	var b := player.camera.global_basis
	var spread := lerpf(SPREAD_MIN, SPREAD_MAX, clampf(_hold / 2.0, 0.0, 1.0))
	var a := deg_to_rad(spread) * sqrt(randf())
	var ang := randf() * TAU
	var dir := (fwd + b.x * tan(a) * cos(ang) + b.y * tan(a) * sin(ang)).normalized()
	var res := ray(from, from + dir * 160.0)
	var end: Vector3 = res["position"] if not res.is_empty() else from + dir * 160.0
	var dmg := DAMAGE * (1.0 + 0.25 * WeaponUpgrades.lv("mg_rounds")) * (1.6 if burning else 1.0)
	if burning:   # dragon's breath sets off explosives it passes
		for n in props_along(from, dir, from.distance_to(end), ["core", "rocket"], 0.8):
			trigger_prop(n, dmg)
			Events.style_event.emit("IGNITION", 80.0)
	if not res.is_empty():
		apply_hit(res, dir, dmg, "minigun_burn" if burning else "minigun", burning)
	if _shot % 2 == 0 or burning:
		WeaponNet.tracer(muzzle_pos(), end, Color(1.0, 0.45, 0.1) if burning else Color(1.0, 0.85, 0.4), 0.025, 0.05)
