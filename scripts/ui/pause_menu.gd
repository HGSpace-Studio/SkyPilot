class_name PauseMenu
extends Control
## 暂停菜单 — 飞行中 ESC 调出的 MSFS 风格暂停页。

signal resume_requested
signal restart_requested
signal world_map_requested
signal quit_requested

var _callsign: Label
var _aircraft: Label
var _phase: Label


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	add_child(UiKit.fullscreen_dim())

	var card := UiKit.panel("glass")
	card.custom_minimum_size = Vector2(620, 0)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	col.add_child(UiKit.eyebrow(I18n.t("Flight paused")))
	col.add_child(UiKit.heading(I18n.t("Paused"), 34))
	col.add_child(UiKit.vspace(4))

	var info := UiKit.panel("card")
	var icol := VBoxContainer.new()
	icol.add_theme_constant_override("separation", 6)
	info.add_child(icol)
	_callsign = UiKit.label("", 20, "accent")
	icol.add_child(_callsign)
	_aircraft = UiKit.label("", 13, "sub")
	icol.add_child(_aircraft)
	_phase = UiKit.label("", 12, "dim")
	icol.add_child(_phase)
	col.add_child(info)

	col.add_child(UiKit.vspace(4))
	col.add_child(UiKit.button(I18n.t("Resume flight"), func() -> void:
		resume_requested.emit()
	, true))
	col.add_child(UiKit.button(I18n.t("Restart flight"), func() -> void:
		restart_requested.emit()
	, false, "ghost"))
	col.add_child(UiKit.button(I18n.t("Return to world map"), func() -> void:
		world_map_requested.emit()
	, false, "ghost"))
	col.add_child(UiKit.hairline())
	col.add_child(UiKit.button(I18n.t("Quit game"), func() -> void:
		quit_requested.emit()
	, false, "danger"))

	var hint := UiKit.label(I18n.t("Press ESC to resume"), 11, "dim")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)


func open(callsign: String, aircraft: String, phase: String) -> void:
	_callsign.text = callsign
	_aircraft.text = aircraft
	_phase.text = phase
	show()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func refresh_theme() -> void:
	pass
