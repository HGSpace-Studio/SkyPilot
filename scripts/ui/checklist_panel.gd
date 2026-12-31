class_name ChecklistPanel
extends Control
## 起飞前检查 — 四项检查逐项打勾,允许跳过。

signal completed
signal back_requested

var _rows: Array[HBoxContainer] = []
var _run_btn: Button
var _skip_btn: Button
var _done_area: HBoxContainer
var _timer: Timer
var _progress: Label
var _idx := 0


func setup() -> void:
	var col := UiKit.modal_root(self, 660)
	UiKit.modal_header(col, I18n.t("Pre-flight"), I18n.t("Pre-flight Check"), func() -> void:
		back_requested.emit()
	)
	col.add_child(UiKit.label(I18n.t("Run the four items or skip them. The engines start when the checklist is complete."), 13, "sub"))
	col.add_child(UiKit.vspace(4))

	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.custom_minimum_size = Vector2(0, 44)
		var mark := CheckMark.new()
		mark.custom_minimum_size = Vector2(22, 22)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var txt := UiKit.label("", 16, "text")
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(mark)
		row.add_child(txt)
		col.add_child(row)
		col.add_child(UiKit.hairline())
		_rows.append(row)

	_progress = UiKit.eyebrow(I18n.t("Progress: {0}/{1}", [0, 4]))
	col.add_child(_progress)
	col.add_child(UiKit.vspace(6))

	var btns := HBoxContainer.new()
	btns.name = "BtnRow"
	btns.add_theme_constant_override("separation", 12)
	col.add_child(btns)
	_run_btn = UiKit.button(I18n.t("Run check item by item"), _start_run, true)
	btns.add_child(_run_btn)
	_skip_btn = UiKit.button(I18n.t("Skip checklist"), func() -> void:
		_finish_all(false)
	, false, "ghost")
	btns.add_child(_skip_btn)

	_done_area = HBoxContainer.new()
	_done_area.visible = false
	col.add_child(_done_area)

	_timer = Timer.new()
	_timer.wait_time = 0.55
	_timer.one_shot = true
	_timer.timeout.connect(_tick_next)
	add_child(_timer)
	hide()


func open() -> void:
	_idx = 0
	for row in _rows:
		var mark: CheckMark = row.get_child(0)
		var txt: Label = row.get_child(1)
		mark.set_checked(false)
		txt.text = ""
	_run_btn.disabled = false
	_run_btn.visible = true
	_skip_btn.visible = true
	_done_area.visible = false
	for i in 4:
		var txt: Label = _rows[i].get_child(1)
		txt.text = _item_text(i)
	_update_progress()
	show()


func _start_run() -> void:
	if _idx > 0:
		return
	_run_btn.disabled = true
	_tick_next()


func _tick_next() -> void:
	_set_check(_idx, true)
	_idx += 1
	_update_progress()
	if _idx >= 4:
		_finish_all(true)
		return
	_timer.start()


func _set_check(i: int, ticked: bool) -> void:
	var row := _rows[i]
	var mark: CheckMark = row.get_child(0)
	var txt: Label = row.get_child(1)
	mark.set_checked(ticked)
	txt.text = _item_text(i)


func _item_text(i: int) -> String:
	match i:
		0:
			return I18n.t("Fuel quantity confirmed")
		1:
			var flaps: Array = GameState.selected_aircraft.get("flaps_dg", [0, 10])
			var idx := clampi(flaps.size() - 2, 0, flaps.size() - 1)
			return I18n.t("Flaps set to {0} deg", [flaps[idx]])
		2:
			return I18n.t("Runway {0} assigned", [GameState.assigned_runway])
		3:
			return I18n.t("Landing gear down and locked")
	return ""


func _update_progress() -> void:
	if _progress != null:
		_progress.text = I18n.t("Progress: {0}/{1}", [mini(_idx, 4), 4])


func _finish_all(auto: bool) -> void:
	for i in 4:
		_set_check(i, true)
	_idx = 4
	_update_progress()
	_run_btn.visible = false
	_skip_btn.visible = false
	for c in _done_area.get_children():
		c.queue_free()
	var b := UiKit.button(I18n.t("All checks passed!"), func() -> void:
		completed.emit()
	, true)
	_done_area.add_child(b)
	_done_area.visible = true


func refresh_theme() -> void:
	pass
