class_name AtcPanel
extends Control
## 塔台放行 — 三步:请求滑行 → 塔台回复 → 复诵确认 → 开始滑行。
## 通话记录以无线电日志形式呈现。

signal confirmed
signal back_requested

var _log_box: VBoxContainer
var _btn_row: HBoxContainer
var _scroll: ScrollContainer


func setup() -> void:
	var col := UiKit.modal_root(self, 760)
	UiKit.modal_header(col, I18n.t("Clearance"), I18n.t("Contact Tower"), func() -> void:
		back_requested.emit()
	)

	var live := HBoxContainer.new()
	live.add_theme_constant_override("separation", 8)
	live.add_child(UiKit.tag(I18n.t("LIVE"), "accent"))
	live.add_child(UiKit.label(I18n.t("ATC line") + "  ·  118.10 MHz", 11, "dim"))
	col.add_child(live)

	var log_card := UiKit.panel("card")
	log_card.custom_minimum_size = Vector2(0, 260)
	col.add_child(log_card)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(0, 230)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_card.add_child(_scroll)
	_log_box = VBoxContainer.new()
	_log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_constant_override("separation", 8)
	_scroll.add_child(_log_box)

	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 12)
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_btn_row)

	hide()


func open() -> void:
	_clear_log()
	_hide_btns()
	show()
	_button(I18n.t("Request Taxi"), func() -> void:
		ATCSystem.step1_request_taxi()
		_hide_btns()
		_after(2.4, func() -> void:
			_button(I18n.t("Readback and confirm"), func() -> void:
				ATCSystem.step2_readback()
				_hide_btns()
				_after(2.2, func() -> void:
					_button(I18n.t("Start taxiing"), func() -> void:
						ATCSystem.step3_start_taxi()
						confirmed.emit()
					, true)
				)
			)
		)
	, true)


func _push_line(speaker: String, text: String) -> void:
	var tag := I18n.t("Tower")
	var role := "accent"
	var color := UiKit.C_ACCENT
	if speaker == "you":
		tag = I18n.t("You")
		role = "gold"
		color = UiKit.C_GOLD
	elif speaker == "ground":
		tag = I18n.t("Ground")
		role = "green"
		color = UiKit._role_color("green")

	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var time_l := UiKit.label(Time.get_time_string_from_system(), 10, "dim")
	time_l.custom_minimum_size = Vector2(64, 0)
	head.add_child(time_l)
	var tag_l := UiKit.label(tag.to_upper(), 11, role)
	tag_l.custom_minimum_size = Vector2(90, 0)
	head.add_child(tag_l)
	row.add_child(head)

	var l := UiKit.label(text, 14, "text")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	row.add_child(l)
	_log_box.add_child(row)
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _clear_log() -> void:
	for c in _log_box.get_children():
		c.queue_free()


func _button(text: String, cb: Callable, accent := false) -> void:
	_hide_btns()
	_btn_row.add_child(UiKit.button(text, cb, accent))
	_btn_row.visible = true


func _hide_btns() -> void:
	for c in _btn_row.get_children():
		c.queue_free()
	_btn_row.visible = false


func _after(sec: float, cb: Callable) -> void:
	await get_tree().create_timer(sec).timeout
	cb.call()


func refresh_theme() -> void:
	pass
