extends Control
class_name WeaponSelector
## 0.4.1 weapon selection UI (child of the HUD root):
##  - HOLD the weapon-wheel key (Q): radial wheel with every weapon (inner ring) and every
##    variant (outer ring). Move the mouse toward a slice, release to equip it. Locked
##    things are greyed with a lock. Offline the game slows down while the wheel is open.
##  - Variant strip under the weapon panel: all variants of the equipped weapon, the active
##    one lit in its colour, locked ones dimmed.
##  - Switch toast: big "SHOTGUN / CORE EJECT" flash near the crosshair on every change.

var player: Node = null
var open := false
var _pick := Vector2.ZERO      # virtual cursor (accumulated mouse motion)
var _hover_w := -1
var _hover_v := -1
var _state: Array = []
var _toast_text := ""
var _toast_sub := ""
var _toast_col := Color.WHITE
var _toast_t := 0.0
var _last_sig := ""
var _strip_sig := ""
var _strip: HBoxContainer
var _font: Font

const R_IN := 80.0
const R_MID := 175.0
const R_OUT := 265.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 4)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)

func _wm() -> Node:
	if player == null or not is_instance_valid(player):
		return null
	return player.weapons

func _input(event: InputEvent) -> void:
	var wm := _wm()
	if wm == null:
		return
	if event.is_action_pressed("weapon_wheel") and not get_tree().paused and not player.dead:
		_open_wheel()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("weapon_wheel") and open:
		_close_wheel(true)
		get_viewport().set_input_as_handled()
	elif open and event is InputEventMouseMotion:
		_pick += event.relative * 1.4
		if _pick.length() > R_OUT:
			_pick = _pick.normalized() * R_OUT
		get_viewport().set_input_as_handled()
	elif open and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_close_wheel(false)   # right click = cancel
		get_viewport().set_input_as_handled()

func _open_wheel() -> void:
	open = true
	_pick = Vector2.ZERO
	_hover_w = -1
	_hover_v = -1
	_wm().wheel_open = true
	if not Net.is_online():
		Game.wheel_slow = true
	Sfx.play("ui_click" if Sfx.has_sound("ui_click") else "swap", -10.0)

func _close_wheel(apply: bool) -> void:
	open = false
	Game.wheel_slow = false
	var wm := _wm()
	if wm == null:
		return
	wm.wheel_open = false
	if apply and _hover_w >= 0:
		wm.select(_hover_w, _hover_v)
	queue_redraw()

func _exit_tree() -> void:
	Game.wheel_slow = false

## Slice layout: every weapon gets an equal angular share, its variants split that share.
func _slices() -> Array:
	var out := []
	var n := _state.size()
	if n == 0:
		return out
	var share := TAU / n
	for i in n:
		var a0 := -PI * 0.5 + share * (i - 0.5)
		var vars: Array = _state[i]["variants"]
		var vs := []
		var nv: int = maxi(1, vars.size())
		for v in vars.size():
			vs.append([a0 + share * v / nv, a0 + share * (v + 1) / nv])
		out.append({"a0": a0, "a1": a0 + share, "vars": vs})
	return out

func _process(delta: float) -> void:
	var wm := _wm()
	visible = wm != null
	if wm == null:
		return
	if open and (player.dead or get_tree().paused):
		_close_wheel(false)
	_state = wm.wheel_state()
	_update_hover()
	_update_toast(delta)
	_update_strip()
	queue_redraw()

func _update_hover() -> void:
	_hover_w = -1
	_hover_v = -1
	if not open or _pick.length() < R_IN * 0.6:
		return
	var ang := _pick.angle()
	var sl := _slices()
	for i in sl.size():
		var d := wrapf(ang - sl[i]["a0"], 0.0, TAU)
		if d < sl[i]["a1"] - sl[i]["a0"]:
			if not _state[i]["unlocked"]:
				return
			_hover_w = i
			if _pick.length() >= R_MID - 10.0:
				var vs: Array = sl[i]["vars"]
				for v in vs.size():
					if wrapf(ang - vs[v][0], 0.0, TAU) < vs[v][1] - vs[v][0] and _state[i]["variants"][v]["unlocked"]:
						_hover_v = v
			return

func _update_toast(delta: float) -> void:
	var cur := {}
	for w in _state:
		if w["active"]:
			cur = w
	if cur.is_empty():
		return
	var vname := ""
	var vcol := Color.WHITE
	for v in cur["variants"]:
		if v["active"]:
			vname = v["name"]
			vcol = v["color"]
	var sig: String = cur["id"] + "/" + vname
	if sig != _last_sig:
		if _last_sig != "":
			_toast_text = cur["name"]
			_toast_sub = vname
			_toast_col = vcol
			_toast_t = 1.3
		_last_sig = sig
	_toast_t = maxf(0.0, _toast_t - delta / maxf(0.05, Engine.time_scale))

func _update_strip() -> void:
	var vp := get_viewport_rect().size
	_strip.position = Vector2(vp.x - 360, vp.y - 26)
	var cur := {}
	for w in _state:
		if w["active"]:
			cur = w
	if cur.is_empty():
		return
	var sig := ""
	for v in cur["variants"]:
		sig += "%s%s%s|" % [v["name"], v["unlocked"], v["active"]]
	if sig == _strip_sig:
		return
	_strip_sig = sig
	for c in _strip.get_children():
		c.queue_free()
	var vars: Array = cur["variants"]
	if vars.size() <= 1:
		return
	var wbox := 330.0 / vars.size() - 4.0
	for v in vars:
		var box := ColorRect.new()
		box.custom_minimum_size = Vector2(wbox, 20)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col: Color = v["color"]
		box.color = Color(col.r, col.g, col.b, 0.85) if v["active"] else (Color(0, 0, 0, 0.55) if v["unlocked"] else Color(0, 0, 0, 0.3))
		var l := Label.new()
		l.text = ("> " + v["name"] + " <") if v["active"] else (v["name"] if v["unlocked"] else "LOCKED")
		l.add_theme_font_size_override("font_size", 11)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.modulate = Color.WHITE if v["unlocked"] else Color(1, 1, 1, 0.35)
		box.add_child(l)
		_strip.add_child(box)

# ------------------------------------------------------------------ drawing
func _arc_poly(c: Vector2, r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var steps := maxi(4, int((a1 - a0) / 0.06))
	for k in steps + 1:
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(c + Vector2.from_angle(a) * r1)
	for k in range(steps, -1, -1):
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(c + Vector2.from_angle(a) * r0)
	draw_colored_polygon(pts, col)

func _text(pos: Vector2, s: String, size: int, col: Color) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos - Vector2(w * 0.5, -size * 0.35)
	draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color.BLACK)
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw() -> void:
	var vp := get_viewport_rect().size
	var c := vp * 0.5
	# switch toast (below the crosshair)
	if _toast_t > 0.0 and not open:
		var a := clampf(_toast_t / 0.4, 0.0, 1.0)
		_text(c + Vector2(0, 70), _toast_text, 26, Color(1, 1, 1, a))
		if _toast_sub != "":
			_text(c + Vector2(0, 98), _toast_sub, 18, Color(_toast_col.r, _toast_col.g, _toast_col.b, a))
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.6))
	var sl := _slices()
	for i in sl.size():
		var w: Dictionary = _state[i]
		var a0: float = sl[i]["a0"] + 0.015
		var a1: float = sl[i]["a1"] - 0.015
		var hov := i == _hover_w
		var base := Color(0.08, 0.08, 0.1, 0.85)
		if not w["unlocked"]:
			base = Color(0.05, 0.05, 0.05, 0.55)
		elif hov:
			base = Color(0.9, 0.5, 0.15, 0.9)
		elif w["active"]:
			base = Color(0.45, 0.25, 0.1, 0.9)
		_arc_poly(c, R_IN, R_MID - 4.0, a0, a1, base)
		var mid := (a0 + a1) * 0.5
		var tp := c + Vector2.from_angle(mid) * (R_IN + R_MID) * 0.5
		var tcol := Color.WHITE if w["unlocked"] else Color(1, 1, 1, 0.3)
		_text(tp - Vector2(0, 8), "%s  %s" % [w["key"], str(w["name"]).replace("ROCKET LAUNCHER", "ROCKETS")], 16, tcol)
		if not w["unlocked"]:
			_text(tp + Vector2(0, 12), "LOCKED", 12, Color(1, 0.4, 0.3, 0.6))
		elif w["active"]:
			_text(tp + Vector2(0, 12), "EQUIPPED", 11, Color(1, 0.8, 0.5, 0.9))
		# variants (outer ring)
		var vs: Array = sl[i]["vars"]
		for v in vs.size():
			var vd: Dictionary = w["variants"][v]
			var b0: float = vs[v][0] + 0.02
			var b1: float = vs[v][1] - 0.02
			var vc: Color = vd["color"]
			var fill := Color(0.06, 0.06, 0.08, 0.8)
			if not (w["unlocked"] and vd["unlocked"]):
				fill = Color(0.03, 0.03, 0.03, 0.5)
			elif hov and v == _hover_v:
				fill = Color(vc.r, vc.g, vc.b, 0.95)
			elif vd["active"]:
				fill = Color(vc.r, vc.g, vc.b, 0.5)
			_arc_poly(c, R_MID, R_OUT, b0, b1, fill)
			if vd["active"] and w["unlocked"]:
				_arc_poly(c, R_OUT + 2.0, R_OUT + 7.0, b0, b1, Color(vc.r, vc.g, vc.b, 1.0))
			var vm := (b0 + b1) * 0.5
			var vp2 := c + Vector2.from_angle(vm) * (R_MID + R_OUT) * 0.5
			var ok: bool = w["unlocked"] and vd["unlocked"]
			_text(vp2, vd["name"] if vd["unlocked"] else "LOCKED", 13, Color.WHITE if ok else Color(1, 1, 1, 0.3))
	# centre: what releasing will do
	draw_circle(c, R_IN - 6.0, Color(0, 0, 0, 0.75))
	var info := "RELEASE TO KEEP"
	if _hover_w >= 0:
		info = _state[_hover_w]["name"]
	_text(c - Vector2(0, 10), info, 13, Color.WHITE)
	if _hover_w >= 0 and _hover_v >= 0:
		var vd2: Dictionary = _state[_hover_w]["variants"][_hover_v]
		_text(c + Vector2(0, 10), vd2["name"], 12, vd2["color"].lerp(Color.WHITE, 0.3))
	_text(c + Vector2(0, R_OUT + 30.0), "MOVE MOUSE  -  RELEASE TO EQUIP  -  RIGHT CLICK TO CANCEL", 13, Color(1, 1, 1, 0.7))
	# pointer
	draw_line(c, c + _pick, Color(1, 1, 1, 0.35), 2.0)
	draw_circle(c + _pick, 5.0, Color(1, 0.85, 0.5))
