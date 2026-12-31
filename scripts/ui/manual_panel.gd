class_name ManualPanel
extends Control
## 飞行手册 — 机型数据 / 性能极限 / 今日呼号(半教学半填空)。

signal callsign_confirmed(callsign: String, flight_number: String)
signal favorited(callsign: String)
signal back_requested

var _num_edit: LineEdit
var _cs_value: Label
var _hint: Label
var _confirm_btn: Button
var _fav_btn: Button
var _grid_1: VBoxContainer
var _grid_2: VBoxContainer
var _prefix_label: Label
var _current_prefix := "CSN"


func setup() -> void:
	var col := UiKit.modal_root(self, 820)
	UiKit.modal_header(col, "FLIGHT MANUAL", I18n.t("Flight Manual"), func() -> void:
		back_requested.emit()
	)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	col.add_child(cards)

	var card1 := UiKit.panel("card")
	card1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(card1)
	var c1 := VBoxContainer.new()
	c1.add_theme_constant_override("separation", 8)
	card1.add_child(c1)
	c1.add_child(UiKit.eyebrow(I18n.t("Section 1 · Aircraft data")))
	_grid_1 = VBoxContainer.new()
	_grid_1.add_theme_constant_override("separation", 5)
	c1.add_child(_grid_1)

	var card2 := UiKit.panel("card")
	card2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(card2)
	var c2 := VBoxContainer.new()
	c2.add_theme_constant_override("separation", 8)
	card2.add_child(c2)
	c2.add_child(UiKit.eyebrow(I18n.t("Section 2 · Performance limits")))
	_grid_2 = VBoxContainer.new()
	_grid_2.add_theme_constant_override("separation", 5)
	c2.add_child(_grid_2)

	col.add_child(UiKit.vspace(4))
	col.add_child(UiKit.eyebrow(I18n.t("Section 3 · Today's callsign")))
	col.add_child(UiKit.label(I18n.t("Fill in the flight number, the system will generate your callsign."), 13, "sub"))

	var entry := HBoxContainer.new()
	entry.add_theme_constant_override("separation", 14)
	_prefix_label = UiKit.label("CSN  +", 24, "gold")
	entry.add_child(_prefix_label)
	_num_edit = UiKit.line_edit(I18n.t("Please enter a 1-4 digit flight number"))
	_num_edit.custom_minimum_size = Vector2(286, 48)
	_num_edit.text_changed.connect(_on_num_changed)
	entry.add_child(_num_edit)
	entry.add_child(UiKit.hspace(4))
	entry.add_child(UiKit.hspace(6))
	_cs_value = UiKit.label("— — —", 32, "accent")
	entry.add_child(_cs_value)
	col.add_child(entry)

	_hint = UiKit.label("", 12, "sub")
	col.add_child(_hint)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	_confirm_btn = UiKit.button(I18n.t("Contact Tower"), _try_confirm, true)
	_confirm_btn.disabled = true
	btns.add_child(_confirm_btn)
	_fav_btn = UiKit.button(I18n.t("Favorite this callsign"), _try_favorite)
	_fav_btn.disabled = true
	btns.add_child(_fav_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(spacer)
	btns.add_child(UiKit.button(I18n.t("Back"), func() -> void:
		back_requested.emit()
	, false, "ghost"))
	col.add_child(btns)

	hide()


func _fill(host: VBoxContainer, keys: Array, vals: Array) -> void:
	for c in host.get_children():
		c.queue_free()
	for i in keys.size():
		host.add_child(UiKit.key_value(str(keys[i]), str(vals[i])))


func open_for(aircraft: Dictionary) -> void:
	var flaps: PackedStringArray = []
	for x in aircraft["flaps_dg"]:
		flaps.append(str(x))
	_fill(_grid_1,
		[I18n.t("Aircraft No."), I18n.t("Type"), I18n.t("Callsign Template"), I18n.t("Airline")],
		[str(aircraft["reg"]), I18n.t(str(aircraft["type_key"])), str(aircraft["callsign_prefix"]) + " + 0000",
			I18n.t(str(aircraft["airline_key"]))])
	_fill(_grid_2,
		[I18n.t("Max Speed"), I18n.t("Stall Speed"), I18n.t("Rotate Speed"), I18n.t("Landing Speed"),
			I18n.t("Flaps"), I18n.t("Landing Gear")],
		[I18n.t("{0} kt", [aircraft["max_speed_kt"]]), I18n.t("{0} kt", [aircraft["stall_speed_kt"]]),
			I18n.t("{0} kt", [aircraft["v_rotate_kt"]]), I18n.t("{0} kt", [aircraft["v_land_kt"]]),
			" / ".join(flaps) + "°", I18n.t("Retractable") if aircraft["gear_retract"] else "—"])
	set_prefix(str(aircraft["callsign_prefix"]))
	_num_edit.text = ""
	_on_num_changed("")
	show()
	_num_edit.grab_focus()


func _on_num_changed(new_text: String) -> void:
	var digits := ""
	for ch in new_text:
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits.length() > 4:
		digits = digits.substr(0, 4)
	if new_text != digits:
		_num_edit.text = digits
		_num_edit.caret_column = digits.length()
	var valid := digits.length() >= 1
	if valid:
		_cs_value.text = _current_prefix + digits
		_hint.text = I18n.t("Callsign confirmed. Prepare to contact ground.")
		_hint.add_theme_color_override("font_color", UiKit._role_color("green"))
		_confirm_btn.disabled = false
		_fav_btn.disabled = false
	else:
		_cs_value.text = "— — —"
		_hint.text = I18n.t("Please enter a 1-4 digit flight number")
		_hint.add_theme_color_override("font_color", UiKit.C_SUB)
		_confirm_btn.disabled = true
		_fav_btn.disabled = true


func _try_confirm() -> void:
	var digits := _num_edit.text
	if digits.length() < 1:
		return
	callsign_confirmed.emit(_current_prefix + digits, digits)


func _try_favorite() -> void:
	favorited.emit(_current_prefix + _num_edit.text)


func set_prefix(p: String) -> void:
	_current_prefix = p
	if _prefix_label != null:
		_prefix_label.text = p + "  +"


func refresh_theme() -> void:
	pass
