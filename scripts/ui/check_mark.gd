class_name CheckMark
extends Control
## 代码绘制的方形勾选框,避免依赖字体符号。

var checked := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(20, 20)
	UiKit.register_redraw(self)


func set_checked(v: bool) -> void:
	if checked == v:
		queue_redraw()
		return
	checked = v
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	var r := Rect2(Vector2.ZERO, Vector2(s, s))
	var line := UiKit.C_ACCENT if checked else UiKit.C_DIM
	draw_rect(r, Color(UiKit.C_PANEL_ALT, 0.55), true)
	draw_rect(r, line, false, 1.5)
	if checked:
		draw_line(Vector2(s * 0.22, s * 0.52), Vector2(s * 0.43, s * 0.72), UiKit.C_ACCENT, 2.0)
		draw_line(Vector2(s * 0.43, s * 0.72), Vector2(s * 0.78, s * 0.28), UiKit.C_ACCENT, 2.0)
