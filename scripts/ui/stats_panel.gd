extends CanvasLayer
class_name StatsPanel
## 1.8.0: hold TAB (action "stats") for the character sheet: every stat your upgrades changed, your build
## archetypes, weapons + their cards, procs, and the power. Read-only; it doesn't pause the game.

var _root: Control
var _cols: Array[VBoxContainer] = []
var _refresh := 0.0

func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48 if side in ["left", "right"] else 36)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	v.add_child(_lbl("CHARACTER  ·  hold [TAB]", 28, Color(1.0, 0.85, 0.5)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 36)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	for k in 3:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 2)
		h.add_child(c)
		_cols.append(c)
	_root.visible = false

func _process(delta: float) -> void:
	var want := Input.is_action_pressed("stats") and Run.active and not _blocked()
	if want != _root.visible:
		_root.visible = want
		_refresh = 0.0
	if _root.visible:
		_refresh -= delta
		if _refresh <= 0.0:
			_refresh = 0.5
			_build()

func _blocked() -> bool:
	var sc := get_tree().current_scene
	var pp = sc.get("practice_panel") if sc else null
	return pp != null and pp.has_method("is_open") and pp.is_open()

# ------------------------------------------------------------------ content
static func pct(v: float, base: float) -> String:
	if base == 0.0:
		return "%.2f" % v
	var d := (v / base - 1.0) * 100.0
	return ("+" if d >= 0.0 else "") + "%d%%" % int(round(d))

func _d(name: String) -> float:
	return float(Tuning._defaults.get(name, Tuning.get(name)))

## [section title, [[label, value], ...]] for the three columns (also used by tests).
func sheet() -> Array:
	var p: Node = Game.player
	var hp := "%d / %d" % [int(p.hp), int(Tuning.max_hp)] if p else "%d" % int(Tuning.max_hp)
	var heal := [
		["Health", hp],
		["Blood heal (close hits)", "%.1f HP per damage  (%s)" % [Tuning.blood_heal_per_damage, pct(Tuning.blood_heal_per_damage, _d("blood_heal_per_damage"))]],
		["Blood drink radius", "%.1f m" % (Tuning.blood_radius + 1.0)],
		["Ranged healing", "%d%% of the blood heal" % int(Tuning.ranged_heal_frac * 100.0)],
		["Kill heal", "+%d HP" % int(Tuning.kill_heal)],
		["Lifesteal", "%.1f%% of damage dealt" % (Tuning.lifesteal * 1000.0)],
		["Parry heal", "+%d HP" % int(Tuning.parry_heal)],
		["Hard damage share", "%d%% of each hit" % int(Tuning.hard_ratio * 100.0)],
		["Damage taken", "%d%%" % int(Tuning.armor_mult * Run.incoming_mult() * 100.0)],
		["Second winds", str(Run.second_winds)],
	]
	var offense := [
		["Damage", "x%.2f" % Tuning.player_damage_mult],
		["Fire rate / attack speed", "x%.2f" % (Tuning.fire_rate_mult * (1.0 + 0.04 * WeaponUpgrades.armory_count()))],
		["Crit chance", "%d%%" % int(Tuning.crit_chance * 100.0)],
		["Crit damage", "x%.2f" % Tuning.crit_mult],
		["Headshot multiplier", "x%.1f" % Tuning.head_mult],
		["Explosion radius", "%.1f m  (%s)" % [Tuning.explosion_radius, pct(Tuning.explosion_radius, _d("explosion_radius"))]],
		["Explosion damage", pct(Tuning.explosion_damage, _d("explosion_damage"))],
		["Shotgun pellets", str(Tuning.shotgun_pellets)],
		["Coins", "%d max, %.2f / s" % [int(Tuning.coin_max), Tuning.coin_regen]],
		["Punch damage", "%.1f" % Tuning.punch_damage],
	]
	var move := [
		["Move speed", "%.1f m/s  (%s)" % [Tuning.walk_speed, pct(Tuning.walk_speed, _d("walk_speed"))]],
		["Jump height", pct(Tuning.jump_velocity * Tuning.jump_velocity, _d("jump_velocity") * _d("jump_velocity"))],
		["Slide speed", pct(Tuning.slide_speed, _d("slide_speed"))],
		["Dashes (stamina)", "%d, +%.1f / s" % [int(Tuning.stamina_max), Tuning.stamina_regen]],
		["Dash distance", "%.1f m" % Tuning.dash_distance],
		["Wall jumps", str(Tuning.wall_jumps)],
		["Luck (rarer cards)", "+%d%%" % int(Tuning.luck * 100.0)],
		["Style gain (money)", "x%.2f" % Tuning.style_gain],
		["Free rerolls", str(Tuning.rerolls)],
	]
	# power
	var pw := []
	if Run.power != "":
		var d := Powers.def(Run.power)
		var sc := get_tree().current_scene
		var pows = sc.get("powers") if sc else null
		var cost := float(d.get("cost", 200.0)) * Powers.level_mult()
		var ch: float = pows.charge if pows != null else 0.0
		pw = [[str(d["name"]), "%d%% charged" % int(clampf(ch / cost, 0.0, 1.0) * 100.0)],
			["Charge cost", "%d  (x%.2f at round %d)" % [int(cost), Powers.level_mult(), Run.round]],
			["Duration", "%d s" % int(d["dur"])]]
	# archetypes
	var arch := []
	var counts := Upgrades.archetype_counts()
	var keys := counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b])
	for k in keys:
		arch.append([str(Upgrades.ARCHETYPES[k]["name"]), "%d cards  (+%d%% to show up)" % [counts[k], int(25.0 * minf(counts[k], 6.0))]])
	if arch.is_empty():
		arch.append(["-", "pick cards to start a build"])
	# weapons
	var wl := []
	if p and p.weapons:
		for wid in p.weapons.WEAPON_IDS:
			if not p.weapons.is_unlocked(wid):
				continue
			var cards := []
			for id in Run.upgrade_stacks:
				var dd: Dictionary = Upgrades.all_defs().get(id, {})
				if str(dd.get("requires_weapon", "")) == wid:
					cards.append(str(dd["name"]) + ("" if int(Run.upgrade_stacks[id]) == 1 else " x%d" % Run.upgrade_stacks[id]))
			wl.append([str(wid).to_upper(), ", ".join(cards) if not cards.is_empty() else "no cards yet"])
	# procs / special cards
	var procs := []
	for id in Run.upgrade_stacks:
		var dd: Dictionary = Upgrades.all_defs().get(id, {})
		if dd.is_empty() or dd.get("tiered", false) or dd.has("requires_weapon") or dd.has("weapon"):
			continue
		procs.append([str(dd["name"]), "x%d" % int(Run.upgrade_stacks[id])])
	return [
		[["SURVIVAL", heal], ["POWER", pw]],
		[["OFFENSE", offense], ["WEAPONS", wl]],
		[["MOVEMENT & MISC", move], ["BUILD ARCHETYPES", arch], ["SPECIAL CARDS", procs]],
	]

func _build() -> void:
	var data := sheet()
	for i in _cols.size():
		var c := _cols[i]
		for ch in c.get_children():
			ch.queue_free()
		for section in data[i]:
			if section[1].is_empty():
				continue
			c.add_child(_lbl(section[0], 18, Color(1.0, 0.75, 0.35)))
			for row in section[1]:
				var r := HBoxContainer.new()
				var a := _lbl(str(row[0]), 14, Color(1, 1, 1, 0.75))
				a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				r.add_child(a)
				var b := _lbl(str(row[1]), 14, Color(1, 1, 1))
				b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.custom_minimum_size.x = 220
				r.add_child(b)
				c.add_child(r)
			c.add_child(_spacer())

func _spacer() -> Control:
	var s := Control.new()
	s.custom_minimum_size.y = 10
	return s

func _lbl(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l
