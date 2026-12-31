class_name TutorialPanel
extends Control
## 首次飞行教程卡 — 左上角小卡片,按飞行阶段自动切换内容。

signal skip_requested

var _step: Label
var _title: Label
var _body: Label
var _card: PanelContainer
var _tween: Tween


func setup() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(24, 24)
	size = Vector2(360, 168)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_card = UiKit.panel("glass")
	_card.custom_minimum_size = Vector2(360, 0)
	_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_card.size = Vector2(360, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_step = UiKit.eyebrow("TUTORIAL 1 / 5", "accent")
	head.add_child(_step)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(UiKit.button(I18n.t("Skip tutorial"), func() -> void:
		skip_requested.emit()
	, false, "ghost"))
	col.add_child(head)

	_title = UiKit.label("", 17, "text")
	col.add_child(_title)
	_body = UiKit.label("", 12, "sub")
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(300, 0)
	col.add_child(_body)

	modulate.a = 0.0
	visible = false


func show_step(idx: int, total: int, title: String, body: String) -> void:
	_step.text = "TUTORIAL  %d / %d" % [idx + 1, total]
	_title.text = title
	_body.text = body
	if not visible:
		visible = true
		modulate.a = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)


func hide_card() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(hide)


func refresh_theme() -> void:
	pass
