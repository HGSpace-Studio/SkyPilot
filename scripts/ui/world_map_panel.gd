class_name WorldMapPanel
extends Control
## 世界地图 / 飞行计划 — MSFS 风格准备界面:左侧航图,右侧航班计划、机型、飞行条件与 FLY。

signal fly_requested
signal aircraft_requested
signal manual_requested
signal conditions_changed

var shell: AppShell
var map: MapCanvas

var _ac_bar: Panel
var _ac_reg: Label
var _ac_type: Label
var _callsign: Label
var _cond_summary: Label
var _time_row: HBoxContainer
var _wind_row: HBoxContainer


func setup() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.gradient("page"))

	# 地图铺满整屏(右侧面板浮在航图之上)
	var map_host := Control.new()
	map_host.anchor_right = 1.0
	map_host.anchor_bottom = 1.0
	map_host.offset_left = 38
	map_host.offset_top = 142
	map_host.offset_right = -38
	map_host.offset_bottom = -58
	map_host.clip_contents = true
	map_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(map_host)
	map = MapCanvas.new()
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_host.add_child(map)

	# 右侧渐变遮罩,让浮层面板与航图分离
	var scrim := UiKit.gradient("scrim_right")
	scrim.anchor_left = 1.0
	scrim.anchor_right = 1.0
	scrim.anchor_top = 0.0
	scrim.anchor_bottom = 1.0
	scrim.offset_left = -520
	scrim.offset_right = 0
	scrim.offset_top = 142
	scrim.offset_bottom = -58
	add_child(scrim)

	# 页头
	var head := HBoxContainer.new()
	head.anchor_left = 0.0
	head.anchor_top = 0.0
	head.anchor_right = 1.0
	head.anchor_bottom = 0.0
	head.offset_left = 38
	head.offset_right = -38
	head.offset_top = 82
	head.offset_bottom = 134
	head.add_theme_constant_override("separation", 12)
	add_child(head)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	title_box.add_child(UiKit.eyebrow(I18n.t("Flight planner")))
	title_box.add_child(UiKit.heading(I18n.t("World Map"), 28))
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_box)
	head.add_child(UiKit.tag("ILIN  ·  RWY 18/36"))
	head.add_child(UiKit.tag(I18n.t("VFR")))

	# 右侧飞行计划浮层
	var side := VBoxContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.0
	side.anchor_bottom = 1.0
	side.offset_left = -438
	side.offset_right = -38
	side.offset_top = 150
	side.offset_bottom = -58
	side.add_theme_constant_override("separation", 10)
	add_child(side)

	side.add_child(_build_plan_card())
	side.add_child(_build_aircraft_card())
	side.add_child(_build_conditions_card())

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)

	var fly := UiKit.button(I18n.t("FLY"), func() -> void:
		fly_requested.emit()
	, true)
	fly.custom_minimum_size = Vector2(0, 58)
	fly.add_theme_font_size_override("font_size", 21)
	side.add_child(fly)
	var hint := UiKit.label(I18n.t("Next: flight manual and pre-flight checklist."), 10, "dim")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(hint)

	shell = AppShell.new()
	add_child(shell)
	shell.setup("world")
	hide()


func _build_plan_card() -> PanelContainer:
	var card := UiKit.panel("dense")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	col.add_child(UiKit.eyebrow(I18n.t("Flight plan")))
	col.add_child(UiKit.vspace(2))
	col.add_child(_plan_row(I18n.t("Departure"), "ILIN", I18n.t("Runway 18")))
	col.add_child(UiKit.hairline())
	col.add_child(_plan_row(I18n.t("Arrival"), "ILIN", I18n.t("Local circuit")))
	col.add_child(UiKit.hairline())
	col.add_child(_plan_row(I18n.t("Route"), "ALPHA", I18n.t("Training route") + "  ·  1.2 km"))
	return card


func _plan_row(kicker: String, title: String, sub: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var bar := UiKit.accent_bar(2, 36)
	row.add_child(bar)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", -4)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(UiKit.eyebrow(kicker))
	var t := UiKit.label(title, 16, "text")
	texts.add_child(t)
	var s := UiKit.label(sub, 10, "dim")
	texts.add_child(s)
	row.add_child(texts)
	return row


func _build_aircraft_card() -> PanelContainer:
	var card := UiKit.panel("dense")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.eyebrow(I18n.t("Aircraft")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_ac_bar = Panel.new()
	_ac_bar.custom_minimum_size = Vector2(4, 38)
	_ac_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_ac_bar)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", -2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ac_reg = UiKit.label("—", 21, "text")
	_ac_type = UiKit.label("", 11, "sub")
	texts.add_child(_ac_reg)
	texts.add_child(_ac_type)
	row.add_child(texts)
	row.add_child(UiKit.button(I18n.t("Change"), func() -> void:
		aircraft_requested.emit()
	, false, "ghost"))
	col.add_child(row)
	col.add_child(UiKit.hairline())
	var cs_row := HBoxContainer.new()
	cs_row.add_theme_constant_override("separation", 8)
	cs_row.add_child(UiKit.label(I18n.t("Callsign"), 12, "sub"))
	_callsign = UiKit.label(I18n.t("Pending"), 13, "accent")
	cs_row.add_child(_callsign)
	col.add_child(cs_row)
	return card


func _build_conditions_card() -> PanelContainer:
	var card := UiKit.panel("dense")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.eyebrow(I18n.t("Flight conditions")))

	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 10)
	var time_label := UiKit.label(I18n.t("Time"), 11, "sub")
	time_label.custom_minimum_size = Vector2(44, 0)
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_row.add_child(time_label)
	_time_row = UiKit.segmented([I18n.t("Random"), I18n.t("Day"), I18n.t("Dusk"), I18n.t("Night")],
		GameState.time_mode, _on_time_pick)
	_time_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_row.add_child(_time_row)
	col.add_child(time_row)

	var wind_row := HBoxContainer.new()
	wind_row.add_theme_constant_override("separation", 10)
	var wind_label := UiKit.label(I18n.t("Wind"), 11, "sub")
	wind_label.custom_minimum_size = Vector2(44, 0)
	wind_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wind_row.add_child(wind_label)
	_wind_row = UiKit.segmented([I18n.t("Random"), I18n.t("Light wind"), I18n.t("Crosswind"), I18n.t("Strong wind")],
		GameState.wind_mode, _on_wind_pick)
	_wind_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wind_row.add_child(_wind_row)
	col.add_child(wind_row)

	_cond_summary = UiKit.label("", 11, "dim")
	_cond_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_cond_summary)
	return card


func _on_time_pick(idx: int) -> void:
	GameState.set_time_mode(idx)
	_refresh_conditions()
	conditions_changed.emit()


func _on_wind_pick(idx: int) -> void:
	GameState.set_wind_mode(idx)
	_refresh_conditions()
	conditions_changed.emit()


func open() -> void:
	show()
	if shell != null:
		shell.set_active("world")
	refresh()


func refresh() -> void:
	var ac: Dictionary = GameState.selected_aircraft
	if ac.is_empty():
		ac = FlightDB.AIRCRAFT[0]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ac.get("livery", Color.WHITE))
	sb.set_corner_radius_all(2)
	_ac_bar.add_theme_stylebox_override("panel", sb)
	_ac_reg.text = str(ac.get("reg", "—"))
	_ac_type.text = I18n.t(str(ac.get("type_key", ""))) + "  ·  " + I18n.t(str(ac.get("airline_key", "")))
	var cs := GameState.callsign
	_callsign.text = cs if cs != "" else I18n.t("Pending")
	_sync_segments()
	_refresh_conditions()
	if shell != null:
		shell.refresh_profile()
		shell.refresh_status()


func _sync_segments() -> void:
	var i := 0
	for c in _time_row.get_children():
		if c is Button:
			(c as Button).button_pressed = i == GameState.time_mode
		i += 1
	i = 0
	for c in _wind_row.get_children():
		if c is Button:
			(c as Button).button_pressed = i == GameState.wind_mode
		i += 1


func _refresh_conditions() -> void:
	var t_name := I18n.t("Day")
	match GameState.resolved_time:
		2: t_name = I18n.t("Dusk")
		3: t_name = I18n.t("Night")
	var temp := 24
	match GameState.resolved_time:
		2: temp = 17
		3: temp = 11
	var w := GameState.weather
	var cross := float(w.get("cross_kt", 0.0))
	var wind_txt := I18n.t("Wind") + " %d° / %d kt" % [int(w.get("dir_deg", 0)), int(w.get("kt", 0))]
	var cross_txt := I18n.t("Crosswind") + " %.0f kt" % cross
	_cond_summary.text = "%s  ·  %s  ·  %d°C\n%s  ·  %s" % [
		t_name, I18n.t("VFR"), temp, wind_txt, cross_txt,
	]


func refresh_theme() -> void:
	if shell != null:
		shell.refresh_theme()
	if map != null:
		map.refresh_theme()
