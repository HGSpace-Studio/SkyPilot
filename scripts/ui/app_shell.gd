class_name AppShell
extends Control
## AppShell — 所有菜单共用的顶栏 / 底栏外壳。
## 左上品牌、居中导航、右侧机长信息 / 主题 / 选项 / 退出,底部状态条。

signal nav_selected(id: String)
signal theme_toggle_requested

const NAV_ITEMS := [
	{"id": "home", "key": "Home"},
	{"id": "world", "key": "World Map"},
	{"id": "aircraft", "key": "Aircraft"},
	{"id": "captains", "key": "Pilots"},
	{"id": "log", "key": "Log"},
]

var _nav_buttons: Dictionary = {}
var _active := "home"
var _theme_btn: Button
var _captain_dot: Panel
var _captain_label: Label
var _status_right: Label
var _status_left: Label


func setup(active: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active = active

	# 顶部 / 底部渐变,保证文字可读
	var top := UiKit.gradient("top")
	top.anchor_right = 1.0
	top.anchor_bottom = 0.0
	top.offset_top = 0
	top.offset_bottom = 150
	add_child(top)
	var bottom := UiKit.gradient("bottom")
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.anchor_right = 1.0
	bottom.offset_top = -150
	bottom.offset_bottom = 0
	add_child(bottom)

	_build_top_bar()
	_build_bottom_bar()
	refresh_profile()


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 38
	bar.offset_right = -38
	bar.offset_top = 18
	bar.offset_bottom = 62
	bar.add_theme_constant_override("separation", 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)

	var logo := TextureRect.new()
	logo.texture = load("res://hgspace-games-logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(96, 30)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.register_tint(logo)
	bar.add_child(logo)

	var word := VBoxContainer.new()
	word.add_theme_constant_override("separation", -2)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.add_child(UiKit.label("SKYPILOT", 17, "text"))
	word.add_child(UiKit.label("FLIGHT SIMULATION", 9, "dim"))
	bar.add_child(word)

	bar.add_child(UiKit.hspace(30))

	for item in NAV_ITEMS:
		var b := UiKit.button(I18n.t(str(item["key"])), func() -> void:
			nav_selected.emit(str(item["id"]))
		, false, "nav")
		_nav_buttons[str(item["id"])] = b
		bar.add_child(b)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)

	# 机长信息(纯文本,不做成按钮)
	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 8)
	cap_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_row.add_child(UiKit.hspace(6))
	_captain_dot = Panel.new()
	_captain_dot.custom_minimum_size = Vector2(8, 8)
	_captain_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_captain_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_row.add_child(_captain_dot)
	_captain_label = UiKit.label("", 12, "sub")
	cap_row.add_child(_captain_label)
	bar.add_child(cap_row)

	_theme_btn = UiKit.button(I18n.t("Theme"), func() -> void:
		theme_toggle_requested.emit()
	, false, "ghost")
	_theme_btn.custom_minimum_size = Vector2(58, 38)
	_theme_btn.tooltip_text = I18n.t("Theme")
	_theme_btn.add_theme_font_size_override("font_size", 12)
	bar.add_child(_theme_btn)

	bar.add_child(UiKit.button(I18n.t("Options"), func() -> void:
		nav_selected.emit("options")
	, false, "nav"))

	bar.add_child(UiKit.button(I18n.t("Quit"), func() -> void:
		get_tree().quit()
	, false, "nav"))

	set_active(_active)


func _build_bottom_bar() -> void:
	var line := UiKit.hairline()
	line.anchor_top = 1.0
	line.anchor_bottom = 1.0
	line.anchor_right = 1.0
	line.offset_top = -44
	add_child(line)

	var bar := HBoxContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 38
	bar.offset_right = -38
	bar.offset_top = -34
	bar.offset_bottom = -12
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)

	_status_left = UiKit.label("", 11, "dim")
	_status_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_status_left)

	_status_right = UiKit.label("", 11, "dim")
	_status_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_status_right)
	refresh_status()


func refresh_status() -> void:
	if _status_right == null:
		return
	var theme_name := I18n.t("Dark") if UiKit.mode == UiKit.Mode.DARK else I18n.t("Light")
	_status_right.text = "SKYPILOT v0.3.0   ·   THEME %s" % theme_name.to_upper()
	if _status_left != null:
		var w := GameState.weather
		_status_left.text = "ILIN 31°14'N 121°28'E   ·   RWY 18/36   ·   WIND %d°/%d KT   ·   %s" % [
			int(w.get("dir_deg", 0)), int(w.get("kt", 0)), Time.get_time_string_from_system(),
		]


func refresh_profile() -> void:
	if _captain_dot == null:
		return
	var cap := GameState.current_captain()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(cap.get("color", Color.WHITE))
	sb.set_corner_radius_all(5)
	_captain_dot.add_theme_stylebox_override("panel", sb)
	_captain_label.text = I18n.t(str(cap.get("name_key", "")))


func refresh_theme() -> void:
	if _theme_btn == null:
		return
	_theme_btn.text = I18n.t("Theme")
	refresh_status()
	refresh_profile()


func set_active(id: String) -> void:
	_active = id
	for key in _nav_buttons:
		UiKit.set_button_active(_nav_buttons[key], key == id)
