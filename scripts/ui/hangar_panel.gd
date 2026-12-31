class_name HangarPanel
extends Control
## 机库 — MSFS 风格机型选择:左侧列表,右侧大图与性能参数。

signal aircraft_chosen(aircraft: Dictionary)
signal close_requested

var _selected_id := ""
var _rows: Dictionary = {}
var _list: VBoxContainer
var _silhouette: AircraftSilhouette
var _reg: Label
var _type: Label
var _airline: Label
var _spec_host: VBoxContainer
var _desc: Label
var _select_btn: Button


func setup() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.fullscreen_dim())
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
	title_box.add_child(UiKit.eyebrow(I18n.t("Hangar")))
	title_box.add_child(UiKit.heading(I18n.t("Choose your aircraft"), 30))
	head.add_child(title_box)
	head.add_child(UiKit.button(I18n.t("Back"), func() -> void:
		close_requested.emit()
	, false, "ghost"))
	root.add_child(head)
	root.add_child(UiKit.hairline())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# -------- 左:机型列表 --------
	var list_card := UiKit.panel("card")
	list_card.custom_minimum_size = Vector2(360, 0)
	body.add_child(list_card)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	list_card.add_child(_list)
	_list.add_child(UiKit.eyebrow(I18n.t("Available aircraft")))
	_list.add_child(UiKit.vspace(4))
	for ac in FlightDB.AIRCRAFT:
		_list.add_child(_make_row(ac))
	_list.add_child(UiKit.vspace(6))
	var tip := UiKit.label(I18n.t("Pick an aircraft to inspect its performance, then confirm below."), 12, "dim")
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(tip)

	# -------- 右:详情 --------
	var detail := UiKit.panel("card")
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 10)
	detail.add_child(dcol)

	_silhouette = AircraftSilhouette.new()
	_silhouette.custom_minimum_size = Vector2(0, 300)
	_silhouette.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dcol.add_child(_silhouette)
	dcol.add_child(UiKit.hairline())

	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 28)
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dcol.add_child(lower)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.custom_minimum_size = Vector2(390, 0)
	left.size_flags_horizontal = Control.SIZE_FILL
	left.add_child(UiKit.eyebrow(I18n.t("Aircraft data")))
	left.add_child(UiKit.vspace(4))
	_reg = UiKit.label("—", 34, "text")
	left.add_child(_reg)
	_type = UiKit.label("", 17, "sub")
	left.add_child(_type)
	_airline = UiKit.label("", 13, "dim")
	left.add_child(_airline)
	left.add_child(UiKit.vspace(10))
	_spec_host = VBoxContainer.new()
	_spec_host.add_theme_constant_override("separation", 5)
	left.add_child(_spec_host)
	lower.add_child(left)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(320, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(UiKit.eyebrow(I18n.t("Notes")))
	_desc = UiKit.label("", 14, "sub")
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(320, 0)
	right.add_child(_desc)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	_select_btn = UiKit.button(I18n.t("Select this aircraft"), _confirm, true)
	right.add_child(_select_btn)
	lower.add_child(right)

	hide()


func _make_row(ac: Dictionary) -> Button:
	var b := UiKit.button("", func() -> void:
		_select(str(ac["id"]))
	, false, "list")
	b.custom_minimum_size = Vector2(0, 66)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows[str(ac["id"])] = b

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(4, 34)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ac["livery"])
	sb.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("panel", sb)
	row.add_child(bar)

	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", -2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(UiKit.label(str(ac["reg"]), 20, "text"))
	texts.add_child(UiKit.label(I18n.t(str(ac["type_key"])), 12, "sub"))
	row.add_child(texts)

	var speed := UiKit.label(I18n.t("{0} kt", [ac["max_speed_kt"]]), 12, "dim")
	speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(speed)
	b.add_child(row)
	return b


func open(selected_id := "") -> void:
	show()
	_select(selected_id if selected_id != "" else str(FlightDB.AIRCRAFT[0]["id"]))


func _select(id: String) -> void:
	_selected_id = id
	var ac := FlightDB.get_aircraft(id)
	for key in _rows:
		UiKit.set_button_active(_rows[key], key == id)
	_silhouette.set_aircraft(ac)
	_reg.text = str(ac["reg"])
	_type.text = I18n.t(str(ac["type_key"]))
	_airline.text = I18n.t(str(ac["airline_key"]))
	_desc.text = I18n.t(str(_desc_key(id)))
	for c in _spec_host.get_children():
		c.queue_free()
	_spec_host.add_child(UiKit.key_value(I18n.t("Max Speed"), I18n.t("{0} kt", [ac["max_speed_kt"]])))
	_spec_host.add_child(UiKit.key_value(I18n.t("Stall Speed"), I18n.t("{0} kt", [ac["stall_speed_kt"]])))
	_spec_host.add_child(UiKit.key_value(I18n.t("Rotate Speed"), I18n.t("{0} kt", [ac["v_rotate_kt"]])))
	_spec_host.add_child(UiKit.key_value(I18n.t("Landing Speed"), I18n.t("{0} kt", [ac["v_land_kt"]])))
	var flaps: PackedStringArray = []
	for x in ac["flaps_dg"]:
		flaps.append(str(x))
	_spec_host.add_child(UiKit.key_value(I18n.t("Flaps"), " / ".join(flaps) + "°"))
	_spec_host.add_child(UiKit.key_value(I18n.t("Landing Gear"), I18n.t("Retractable") if ac["gear_retract"] else "—"))


func _desc_key(id: String) -> String:
	match id:
		"lark": return "A light single-engine trainer. Gentle handling, ideal for learning the local route."
		"albatross": return "A twin-engine light transport. Faster cruise and a longer range, still forgiving."
		"heron": return "A twin turboprop freighter. Heavy, stable, and it demands higher takeoff and landing speeds."
	return ""


func _confirm() -> void:
	var ac := FlightDB.get_aircraft(_selected_id)
	aircraft_chosen.emit(ac)
	hide()


func refresh_theme() -> void:
	queue_redraw()
