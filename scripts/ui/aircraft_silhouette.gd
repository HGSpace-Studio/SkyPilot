class_name AircraftSilhouette
extends Control
## AircraftSilhouette — 俯视机体剪影,用于机库大图(纯程序化绘制)。

var aircraft: Dictionary = {}
var _t := 0.0


func _ready() -> void:
	UiKit.register_redraw(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_aircraft(ac: Dictionary) -> void:
	aircraft = ac
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if size.x < 20.0:
		return
	var c := size * 0.5
	var s := minf(size.x, size.y) / 150.0

	# 转盘刻度圈
	var ring_col := Color(UiKit.C_ACCENT, 0.16)
	draw_arc(c, minf(size.x, size.y) * 0.42, 0.0, TAU, 72, ring_col, 1.0)
	draw_arc(c, minf(size.x, size.y) * 0.34, 0.0, TAU, 64, Color(ring_col, 0.5), 1.0)
	for i in 36:
		var a := TAU * i / 36.0 + _t * 0.12
		var d := Vector2(sin(a), -cos(a))
		var r0 := minf(size.x, size.y) * 0.42
		var r1 := r0 - (6.0 if i % 3 == 0 else 3.0)
		draw_line(c + d * r0, c + d * r1, ring_col, 1.0)

	# 地平线
	var horiz := Color(UiKit.C_LINE, 0.9)
	draw_line(c + Vector2(-size.x * 0.42, 0), c + Vector2(size.x * 0.42, 0), horiz, 1.0)

	var livery := Color(aircraft.get("livery", Color("2d6cdf")))
	var dark := livery.darkened(0.45)
	var light := livery.lightened(0.22)

	# 阴影
	_draw_plane(c + Vector2(4, 12), s, Color(0, 0, 0, 0.22), Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.22))
	# 机身
	_draw_plane(c, s, livery, dark, light)

	# 注册号
	var f := ThemeDB.fallback_font
	var reg := str(aircraft.get("reg", ""))
	draw_string(f, c + Vector2(-20 * s, 62 * s), reg, HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(maxf(12.0, 9.0 * s)), Color(UiKit.C_TEXT, 0.85))
	draw_string(f, c + Vector2(-20 * s, 74 * s), str(aircraft.get("type_key", "")), HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(maxf(10.0, 6.5 * s)), Color(UiKit.C_SUB, 0.9))


func _draw_plane(c: Vector2, s: float, body: Color, dark: Color, light: Color) -> void:
	# 机身
	var fus := PackedVector2Array([
		c + Vector2(0, -52) * s, c + Vector2(4.2, -34) * s, c + Vector2(5.2, -8) * s,
		c + Vector2(5.2, 26) * s, c + Vector2(3.6, 44) * s, c + Vector2(0, 50) * s,
		c + Vector2(-3.6, 44) * s, c + Vector2(-5.2, 26) * s, c + Vector2(-5.2, -8) * s,
		c + Vector2(-4.2, -34) * s,
	])
	draw_colored_polygon(fus, body)
	var fus_line := fus
	fus_line.append(fus[0])
	draw_polyline(fus_line, dark, 1.0)

	# 主翼
	var wing := PackedVector2Array([
		c + Vector2(4, -4) * s, c + Vector2(46, 18) * s, c + Vector2(46, 24) * s,
		c + Vector2(6, 12) * s, c + Vector2(-6, 12) * s, c + Vector2(-46, 24) * s,
		c + Vector2(-46, 18) * s, c + Vector2(-4, -4) * s,
	])
	draw_colored_polygon(wing, light)
	var wing_line := wing
	wing_line.append(wing[0])
	draw_polyline(wing_line, dark, 1.0)

	# 尾翼
	var tail := PackedVector2Array([
		c + Vector2(3, 30) * s, c + Vector2(21, 44) * s, c + Vector2(21, 48) * s,
		c + Vector2(3, 42) * s, c + Vector2(-3, 42) * s, c + Vector2(-21, 48) * s,
		c + Vector2(-21, 44) * s, c + Vector2(-3, 30) * s,
	])
	draw_colored_polygon(tail, light)
	var tail_line := tail
	tail_line.append(tail[0])
	draw_polyline(tail_line, dark, 1.0)

	# 垂尾(俯视为窄条)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, 26) * s, c + Vector2(2.2, 34) * s, c + Vector2(2.2, 50) * s,
		c + Vector2(-2.2, 50) * s, c + Vector2(-2.2, 34) * s,
	]), dark)

	# 发动机
	for side in [-1.0, 1.0]:
		var e := Rect2(c + Vector2(side * 22.0 - 4.0, 6.0) * s, Vector2(8, 20) * s)
		draw_rect(e, dark)
		draw_rect(e, Color(0, 0, 0, 0.25), false, 1.0)
		draw_circle(c + Vector2(side * 22.0, 6.0) * s, 4.0 * s, Color(0.1, 0.12, 0.14))

	# 舷窗
	for i in 9:
		draw_circle(c + Vector2(0, -20 + i * 5.4) * s, maxf(0.9, 1.1 * s), Color(0.08, 0.12, 0.16, 0.75))
	# 机头驾驶舱
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-3, -40) * s, c + Vector2(0, -50) * s, c + Vector2(3, -40) * s,
	]), Color(0.14, 0.22, 0.30, 0.85))
