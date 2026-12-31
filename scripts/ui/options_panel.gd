class_name OptionsPanel
extends Control
## 选项 — 左侧分类栏 + 右侧设置行(MSFS 风格全屏选项页)。

signal close_requested
signal language_changed
signal ui_theme_changed

const CATEGORIES := ["general", "assist", "language", "about"]

var _rail: VBoxContainer
var _content: VBoxContainer
var _rail_buttons: Dictionary = {}
var _category := "general"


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
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UiKit.eyebrow(I18n.t("Options")))
	title_box.add_child(UiKit.heading(I18n.t("Options"), 30))
	head.add_child(title_box)
	head.add_child(UiKit.button(I18n.t("Close"), func() -> void:
		close_requested.emit()
	, false, "ghost"))
	root.add_child(head)
	root.add_child(UiKit.hairline())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 28)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	_rail = VBoxContainer.new()
	_rail.custom_minimum_size = Vector2(280, 0)
	_rail.add_theme_constant_override("separation", 4)
	body.add_child(_rail)
	for key in CATEGORIES:
		var b := UiKit.button(_cat_name(key), func() -> void:
			_open_category(key)
		, false, "list")
		_rail_buttons[key] = b
		_rail.add_child(b)

	var card := UiKit.panel("card")
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(card)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	scroll.add_child(_content)

	hide()


func _cat_name(key: String) -> String:
	match key:
		"general": return I18n.t("General")
		"assist": return I18n.t("Assistance")
		"language": return I18n.t("Language")
		"about": return I18n.t("About")
	return key


func open(category := "general") -> void:
	show()
	_open_category(category)


func _open_category(key: String) -> void:
	_category = key
	for k in _rail_buttons:
		UiKit.set_button_active(_rail_buttons[k], k == key)
	for c in _content.get_children():
		c.queue_free()
	match key:
		"general": _build_general()
		"assist": _build_assist()
		"language": _build_language()
		"about": _build_about()


func _section(heading_text: String, desc := "") -> void:
	_content.add_child(UiKit.vspace(2))
	_content.add_child(UiKit.eyebrow(heading_text))
	if desc != "":
		var d := UiKit.label(desc, 12, "dim")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(d)


func _row(label_text: String, control: Control, hint := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(UiKit.label(label_text, 15, "text"))
	if hint != "":
		var h := UiKit.label(hint, 11, "dim")
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(h)
	row.add_child(texts)
	control.custom_minimum_size = Vector2(330, 0)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	_content.add_child(row)
	_content.add_child(UiKit.hairline())


func _build_general() -> void:
	_section(I18n.t("Appearance"), I18n.t("Switch between the night chart and the daylight chart."))
	var theme_seg := UiKit.segmented([I18n.t("Dark"), I18n.t("Light")], UiKit.mode, func(i: int) -> void:
		GameState.set_theme_mode(i)
		UiKit.set_mode(i)
		ui_theme_changed.emit()
		refresh_theme()
	)
	_row(I18n.t("Theme"), theme_seg, I18n.t("Applies to every menu and panel."))

	_section(I18n.t("Default flight conditions"), I18n.t("Used when you open the world map."))
	var time_seg := UiKit.segmented([I18n.t("Random"), I18n.t("Day"), I18n.t("Dusk"), I18n.t("Night")],
		GameState.time_mode, func(i: int) -> void:
			GameState.set_time_mode(i)
	)
	_row(I18n.t("Time"), time_seg)

	var wind_seg := UiKit.segmented([I18n.t("Random"), I18n.t("Light wind"), I18n.t("Crosswind"), I18n.t("Strong wind")],
		GameState.wind_mode, func(i: int) -> void:
			GameState.set_wind_mode(i)
	)
	_row(I18n.t("Wind"), wind_seg)


func _build_assist() -> void:
	_section(I18n.t("Assistance"), I18n.t("How much the aircraft helps you hold the attitude."))
	var seg := UiKit.segmented([I18n.t("Novice assist"), I18n.t("Moderate assist"), I18n.t("Realistic")],
		GameState.use_assist(), func(i: int) -> void:
			GameState.set_assist(i)
	)
	_row(I18n.t("Assist Level"), seg, I18n.t("Novice auto-levels the wings; realistic leaves everything to you."))
	_content.add_child(UiKit.vspace(6))
	var note := UiKit.label(I18n.t("Assist affects pitch and roll authority during flight, never the scoring rules."), 12, "dim")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(note)


func _build_language() -> void:
	_section(I18n.t("Language"), I18n.t("The interface reloads immediately."))
	var langs := ["zh_CN", "en", "zh_TW"]
	var names := ["简体中文", "English", "繁體中文"]
	var idx := maxi(langs.find(I18n.current_lang), 0)
	var seg := UiKit.segmented(names, idx, func(i: int) -> void:
		I18n.set_language(langs[i])
		language_changed.emit()
	)
	_row(I18n.t("Interface language"), seg)


func _build_about() -> void:
	_section(I18n.t("About"))
	var lines := [
		["SKYPILOT", "v0.3.0  ·  " + I18n.t("Flight Simulation")],
		["HGSpace Studio", I18n.t("A HGSpace Studio Game · 哈格蟹工作室")],
		["ILIN", I18n.t("International Airport") + "  ·  RWY 18/36  ·  ELEV 4 m"],
	]
	for pair in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var k := UiKit.label(str(pair[0]), 14, "text")
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		var v := UiKit.label(str(pair[1]), 13, "dim")
		row.add_child(v)
		_content.add_child(row)
		_content.add_child(UiKit.hairline())

	_section(I18n.t("Controls"))
	var controls := UiKit.label(I18n.t("Controls help"), 13, "sub")
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(controls)


func refresh_theme() -> void:
	pass
