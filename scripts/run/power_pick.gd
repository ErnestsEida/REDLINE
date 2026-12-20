extends CanvasLayer
## 1.0: choose your character power before round 1 (kept for the whole run). Click or press 1-8.
## Single-player pauses the game; co-op keeps running (the host holds the countdown until everyone picked).

signal picked(id: String)

var powers: Node
var _done := false
var _cards: Array[Control] = []
var _lock := 0.5

func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Net.is_online():
		get_tree().paused = true
	NetUi.block(get_tree(), true)   # 1.1: no moving / shooting while choosing (co-op too)
	_locked = true
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_lock = 0.0
	Sfx.play("upgrade_appear", 0.0, 0.0)
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	center.add_child(v)
	var title := _lbl("CHOOSE YOUR POWER", 40, Color(1.0, 0.85, 0.5))
	v.add_child(title)
	v.add_child(_lbl("It charges as you fight. Press [V] to unleash it. You keep it for the whole run.", 18, Color(1, 1, 1, 0.7)))
	var rows := [Powers.ORDER.slice(0, 4), Powers.ORDER.slice(4)]
	var i := 0
	for r in rows:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		v.add_child(row)
		for id in r:
			var c := _card(id, i)
			row.add_child(c)
			_cards.append(c)
			i += 1

func _card(id: String, index: int) -> Control:
	var d := Powers.def(id)
	var col: Color = d["color"]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(270, 250)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.06, 0.96)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(col.r, col.g, col.b, 0.4)
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	v.add_child(_lbl("[%d]   %d s" % [index + 1, int(d["dur"])], 15, Color(1, 1, 1, 0.5)))
	v.add_child(_lbl(d["name"], 26, col))
	var desc := _lbl(d["desc"], 15, Color(0.88, 0.88, 0.88))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(240, 0)
	v.add_child(desc)
	panel.resized.connect(func(): panel.pivot_offset = panel.size * 0.5)
	panel.mouse_entered.connect(func():
		if not _done:
			panel.create_tween().tween_property(panel, "scale", Vector2.ONE * 1.05, 0.1)
			sb.shadow_size = 16
			Sfx.play("ui_hover", -8.0, 0.05))
	panel.mouse_exited.connect(func():
		panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.1)
		sb.shadow_size = 0)
	panel.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pick(index))
	return panel

func _lbl(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _process(delta: float) -> void:
	_lock -= delta

func pick(index: int) -> void:
	if _done or _lock > 0.0 or index < 0 or index >= Powers.ORDER.size():
		return
	_done = true
	var id: String = Powers.ORDER[index]
	if powers:
		powers.local_pick(id)
	else:
		Run.power = id
	Sfx.play("upgrade_pick", 0.0, 0.0)
	Events.hud_message.emit(str(Powers.def(id)["name"]) + "\nPRESS [V] WHEN CHARGED", 2.5)
	_release_lock()
	if not Net.is_online():
		get_tree().paused = false
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	picked.emit(id)
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k >= KEY_1 and k <= KEY_8:
			pick(k - KEY_1)
	get_viewport().set_input_as_handled()

var _locked := false
func _release_lock() -> void:
	if _locked:
		_locked = false
		NetUi.block(get_tree(), false)

func _exit_tree() -> void:
	_release_lock()
