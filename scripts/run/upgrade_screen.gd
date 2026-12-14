extends CanvasLayer
## Pick 1 of 3 upgrade cards. Blocks gameplay via NetUi (a pause offline). Click a card or press 1/2/3.
## emits `picked(id)` then frees itself.

signal picked(id: String)

var offers: Array = []
var player: Node

var _cards: Array[Control] = []
var _row: HBoxContainer
var _reroll_btn: Button
var _rerolls_left := 0
var _done := false
var _prev_music := ""
var _blocked := false
var _armed_at := 0
var _lmb_held_at_open := false
var _shown_armed := false

## Picks need a press made after the cards appear: clients open this mid-fight, and 1/2/3 and LMB are also gameplay keys.
const ARM_DELAY_MS := 600

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Not a raw pause: online, Game._process unpauses the tree every frame, which would leave weapons live under the cards.
	NetUi.block(get_tree(), true)
	_blocked = true
	if not Game.autotest:
		_armed_at = Time.get_ticks_msec() + ARM_DELAY_MS
		_lmb_held_at_open = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_prev_music = Music.current_track
	Music.play("upgrade", 0.6)
	Sfx.play("upgrade_appear", 0.0, 0.0)
	Events.upgrade_offered.emit(offers)
	_rerolls_left = Tuning.rerolls
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 28)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)

	var title := Label.new()
	title.text = "ROUND %d CLEAR  -  CHOOSE AN UPGRADE" % Run.round
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	v.add_child(title)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 26)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_row)
	_fill_cards()

	_reroll_btn = Button.new()
	_reroll_btn.focus_mode = Control.FOCUS_NONE
	_reroll_btn.custom_minimum_size = Vector2(260, 44)
	_reroll_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll_btn.add_theme_font_size_override("font_size", 20)
	_reroll_btn.pressed.connect(func():
		if _is_armed():
			reroll())
	v.add_child(_reroll_btn)
	_update_reroll()

	var hint := Label.new()
	hint.text = "CLICK A CARD OR PRESS 1 / 2 / 3   -   R: REROLL"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1, 1, 1, 0.6)
	v.add_child(hint)

func _fill_cards() -> void:
	for c in _cards:
		c.queue_free()
	_cards.clear()
	for i in offers.size():
		var card := _make_card(offers[i], i)
		_row.add_child(card)
		_cards.append(card)
		card.modulate.a = 0.0
		var tw := card.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(card, "modulate:a", 1.0 if _shown_armed else 0.5, 0.2)
		if Upgrades.rarity_of(offers[i]) == "legendary":
			Sfx.play("boss_spawn" if Sfx.has_sound("boss_spawn") else "upgrade_appear", -8.0)

func _update_reroll() -> void:
	if _reroll_btn == null:
		return
	_reroll_btn.text = "REROLL  (%d LEFT)" % _rerolls_left
	_reroll_btn.disabled = _rerolls_left <= 0

func reroll() -> void:
	if _done or _rerolls_left <= 0:
		return
	_rerolls_left -= 1
	Upgrades.reroll_count += 1
	var fresh := Upgrades.roll(player, 3)
	if fresh.is_empty():
		return
	offers = fresh
	Sfx.play("weapon_variant_swap" if Sfx.has_sound("weapon_variant_swap") else "swap", -4.0)
	_fill_cards()
	_update_reroll()

func _make_card(id: String, index: int) -> Control:
	var d := Upgrades.def(id)
	var col := Upgrades.color(id)
	d = d.duplicate()
	d["abbr"] = d.get("abbr", "?")
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 380)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.06, 0.96)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(20)
	sb.shadow_color = Color(col.r, col.g, col.b, 0.35)
	sb.shadow_size = 0
	panel.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)

	var key := _lbl("[%d]" % (index + 1), 18, Color(1, 1, 1, 0.5))
	v.add_child(key)
	var rarity := _lbl(str(d.get("rarity", "")).to_upper(), 16, col)
	v.add_child(rarity)
	var icon := ColorRect.new()
	icon.custom_minimum_size = Vector2(72, 72)
	icon.color = col.darkened(0.3)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var abbr := _lbl(d.get("abbr", "?"), 30, Color.WHITE)
	abbr.set_anchors_preset(Control.PRESET_FULL_RECT)
	abbr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(abbr)
	v.add_child(icon)
	var name_l := _lbl(d.get("name", id), 28, Color.WHITE)
	v.add_child(name_l)
	var desc := _lbl(d.get("desc", ""), 18, Color(0.85, 0.85, 0.85))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(256, 0)
	v.add_child(desc)
	var have := Run.stacks(Upgrades.base_id(id))
	var mx := int(d.get("max", 1))
	var lvl_txt := ""
	if mx >= 20:
		lvl_txt = "OWNED: %d" % have if have > 0 else "NEW"
	elif mx > 1:
		lvl_txt = "LEVEL %d / %d" % [have + 1, mx]
	var lvl := _lbl(lvl_txt, 15, Color(1, 1, 1, 0.55))
	v.add_child(lvl)

	if Upgrades.rarity_of(id) == "legendary":
		sb.shadow_size = 14
		sb.set_border_width_all(5)
		var glow := panel.create_tween().set_loops()
		glow.tween_property(sb, "shadow_color:a", 0.8, 0.5)
		glow.tween_property(sb, "shadow_color:a", 0.25, 0.5)
	panel.resized.connect(func(): panel.pivot_offset = panel.size * 0.5)
	panel.mouse_entered.connect(func(): _hover(panel, sb, true))
	panel.mouse_exited.connect(func(): _hover(panel, sb, false))
	panel.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _is_armed():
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

func _hover(panel: Control, sb: StyleBoxFlat, on: bool) -> void:
	if _done:
		return
	var tw := panel.create_tween()
	tw.tween_property(panel, "scale", Vector2.ONE * (1.06 if on else 1.0), 0.1)
	sb.shadow_size = 18 if on else 0
	if on:
		Sfx.play("ui_hover", -8.0, 0.05)

func pick(index: int) -> void:
	if _done or index < 0 or index >= offers.size():
		return
	_done = true
	var id: String = offers[index]
	Upgrades.apply(id, player)
	Sfx.play("upgrade_pick", 0.0, 0.0)
	var card := _cards[index]
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE * 1.15, 0.12)
	if Game.autotest:
		_finish(id)
	else:
		tw.tween_interval(0.25)
		tw.tween_callback(_finish.bind(id))

func _is_armed() -> bool:
	return not _lmb_held_at_open and Time.get_ticks_msec() >= _armed_at

func _process(_delta: float) -> void:
	if _lmb_held_at_open and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_lmb_held_at_open = false
	if not _shown_armed and _is_armed():
		_shown_armed = true
		for c in _cards:
			c.create_tween().tween_property(c, "modulate:a", 1.0, 0.12)

func _unblock() -> void:
	if _blocked:
		_blocked = false
		NetUi.block(get_tree(), false)

func _exit_tree() -> void:
	_unblock()

func _finish(id: String) -> void:
	_unblock()
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _prev_music != "" and _prev_music != "upgrade":
		Music.play(_prev_music, 0.6)
	picked.emit(id)
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo and _is_armed():
		match event.physical_keycode:
			KEY_1: pick(0)
			KEY_2: pick(1)
			KEY_3: pick(2)
			KEY_R: reroll()
	# swallow everything else (Esc must not open the pause menu while choosing)
	get_viewport().set_input_as_handled()
