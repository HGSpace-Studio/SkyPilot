class_name CaptainPanel
extends Control
## 机长 — 全屏飞行员选择页:卡片式展示加成与解锁条件。

signal captain_selected(id: String)
signal close_requested

var _grid: GridContainer


func setup() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.gradient("page"))

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 88)
	margin.add_theme_constant_override("margin_right", 88)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 58)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UiKit.eyebrow(I18n.t("Pilots")))
	title_box.add_child(UiKit.heading(I18n.t("Captain System"), 30))
	var sub := UiKit.label(I18n.t("Choose your captain. Each brings a small, balanced bonus."), 13, "sub")
	title_box.add_child(sub)
	head.add_child(title_box)
	head.add_child(UiKit.button(I18n.t("Back"), func() -> void:
		close_requested.emit()
	, false, "ghost"))
	root.add_child(head)
	root.add_child(UiKit.hairline())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_grid)

	hide()


func refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for c in FlightDB.CAPTAINS:
		_grid.add_child(_make_card(c))


func _make_card(cap: Dictionary) -> PanelContainer:
	var id := str(cap["id"])
	var unlocked := GameState.is_captain_unlocked(id)
	var in_use := str(GameState.save_data.get("captain", "eagle")) == id

	var p := UiKit.panel("accent" if in_use else "card")
	p.custom_minimum_size = Vector2(0, 216)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var badge := Panel.new()
	badge.custom_minimum_size = Vector2(40, 40)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(cap["color"])
	bs.set_corner_radius_all(20)
	badge.add_theme_stylebox_override("panel", bs)
	head.add_child(badge)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiKit.label(I18n.t(str(cap["name_key"])), 19, "text"))
	names.add_child(UiKit.eyebrow(I18n.t("In use") if in_use else (I18n.t("Unlocked") if unlocked else I18n.t("Locked")),
		"accent" if in_use else ("sub" if unlocked else "dim")))
	head.add_child(names)
	col.add_child(head)
	col.add_child(UiKit.hairline())

	var b: Dictionary = cap["bonus"]
	col.add_child(UiKit.key_value(I18n.t("Takeoff/landing stability"), I18n.t("+{0}%", [int(b["stability"] * 100)])))
	col.add_child(UiKit.key_value(I18n.t("Mission points"), I18n.t("+{0}%", [int(b["points"] * 100)])))
	col.add_child(UiKit.key_value(I18n.t("Fuel efficiency"), I18n.t("+{0}%", [int(b["fuel"] * 100)])))
	col.add_child(UiKit.key_value(I18n.t("ATC tolerance"), I18n.t("+{0} s", [int(b["atc_sec"])])))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	if in_use:
		var l := UiKit.label(I18n.t("In use"), 13, "gold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	elif unlocked:
		var btn := UiKit.button(I18n.t("Use"), func() -> void:
			GameState.save_data["captain"] = id
			GameState.save_save()
			captain_selected.emit(id)
			refresh()
		)
		btn.custom_minimum_size = Vector2(0, 38)
		col.add_child(btn)
	else:
		var u: Dictionary = cap["unlock"]
		var cond := I18n.t("Unlock condition: {0}", [I18n.t(str(cap["cond_key"]))])
		var l := UiKit.label(cond, 11, "dim")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
		var kind := str(u["kind"])
		var prog := GameState.progress_of(kind)
		var target := int(u["target"])
		col.add_child(UiKit.label(I18n.t("Progress: {0}/{1}", [mini(prog, target), target]), 11, "gold"))
	return p


func refresh_theme() -> void:
	queue_redraw()
