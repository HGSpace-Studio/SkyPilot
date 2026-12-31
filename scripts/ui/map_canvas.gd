class_name MapCanvas
extends Control
## MapCanvas — 机场航图(程序化绘制)。
## 为了在横向屏幕上尽量放大,航图顺时针旋转 90°:北在右侧,东在上方。
## 深色=夜航图,浅色=白昼图。

var _t := 0.0
var _redraw_accum := 0.0
var scale_px := 0.42
var _center := Vector2.ZERO
var plane: SkyAircraft
var highlight_runway := false
var waypoint_active := false
var waypoint_target := Vector3.ZERO
var show_close_hint := false

const CX := 0.0
const CZ := 0.0


func _ready() -> void:
	UiKit.register_redraw(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_redraw_accum += delta
	if _redraw_accum > 0.05:
		_redraw_accum = 0.0
		queue_redraw()


func set_plane(p: SkyAircraft) -> void:
	plane = p
	queue_redraw()


func refresh_theme() -> void:
	queue_redraw()


## 世界 (x 东 / z 南) → 屏幕(北在右,东在上)
func _p(x: float, z: float) -> Vector2:
	return _center + Vector2(-(z - CZ) * scale_px, -(x - CX) * scale_px)


func _col(dark: Color, light: Color) -> Color:
	return dark if UiKit.mode == UiKit.Mode.DARK else light


func _draw() -> void:
	if size.x < 100.0 or size.y < 100.0:
		return
	scale_px = minf(size.x / 1400.0, size.y / 780.0)
	_center = Vector2(size.x * 0.5 - 120.0, size.y * 0.5)

	_draw_backdrop()
	_draw_terrain()
	_draw_grid()
	_draw_airfield_ground()
	_draw_taxiways()
	_draw_runway()
	_draw_buildings()
	_draw_route()
	_draw_plane()
	_draw_compass()
	_draw_scale()
	_draw_title_block()
	_draw_edge_markers()
	if show_close_hint:
		var hf := ThemeDB.fallback_font
		draw_string(hf, Vector2(size.x - 128, 26), "M  " + I18n.t("Close"), HORIZONTAL_ALIGNMENT_RIGHT, 104, 10,
			_col(Color(0.55, 0.72, 0.85, 0.8), Color(0.30, 0.45, 0.58, 0.8)))


func _draw_backdrop() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _col(Color("0a1722"), Color("eef5fb")))
	draw_rect(Rect2(Vector2.ZERO, size), _col(Color(0.55, 0.78, 1.0, 0.16), Color(0.05, 0.25, 0.4, 0.18)), false, 1.0)


func _draw_terrain() -> void:
	var river: Array[Vector2] = []
	for i in range(40):
		var t := i / 39.0
		var x := -760.0 + sin(t * 6.2) * 70.0 + t * 90.0
		var z := lerpf(-900.0, 1300.0, t)
		river.append(_p(x, z))
	draw_polyline(PackedVector2Array(river), _col(Color(0.12, 0.28, 0.40, 0.70), Color(0.52, 0.72, 0.86, 0.70)), 3.0)

	_contour([Vector2(-720, -520), Vector2(-430, -600), Vector2(-300, -380), Vector2(-380, -140),
		Vector2(-640, -100), Vector2(-780, -280)], 0.20)
	_contour([Vector2(420, -420), Vector2(760, -520), Vector2(940, -300), Vector2(860, 40),
		Vector2(560, 80), Vector2(380, -180)], 0.16)
	_contour([Vector2(300, 620), Vector2(640, 520), Vector2(860, 760), Vector2(700, 1080),
		Vector2(380, 1000), Vector2(220, 820)], 0.14)
	_contour([Vector2(-560, 760), Vector2(-260, 680), Vector2(-180, 980), Vector2(-420, 1180),
		Vector2(-680, 1040)], 0.12)


func _contour(pts: Array, alpha: float) -> void:
	var poly := PackedVector2Array()
	for v in pts:
		poly.append(_p(v.x, v.y))
	draw_colored_polygon(poly, _col(Color(0.10, 0.20, 0.18, alpha), Color(0.78, 0.88, 0.82, alpha + 0.18)))
	var line := poly
	line.append(poly[0])
	draw_polyline(line, _col(Color(0.30, 0.55, 0.48, 0.22), Color(0.35, 0.55, 0.50, 0.22)), 1.0)


func _draw_grid() -> void:
	var minor := _col(Color(0.55, 0.78, 1.0, 0.075), Color(0.05, 0.25, 0.4, 0.08))
	var major := _col(Color(0.55, 0.78, 1.0, 0.15), Color(0.05, 0.25, 0.4, 0.16))
	var x := -2000.0
	while x <= 2000.0:
		var col := major if int(x) % 1000 == 0 else minor
		draw_line(_p(x, -1200), _p(x, 1500), col, 1.0)
		x += 250.0
	var z := -1200.0
	while z <= 1500.0:
		var col := major if int(z) % 1000 == 0 else minor
		draw_line(_p(-2000, z), _p(2000, z), col, 1.0)
		z += 250.0


func _rect_world(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	var a := _p(x0, z0)
	var b := _p(x1, z1)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x), absf(b.y - a.y)))


func _draw_airfield_ground() -> void:
	var area := _rect_world(-320, -720, 320, 240)
	draw_rect(area, _col(Color(0.11, 0.17, 0.19, 0.55), Color(0.90, 0.94, 0.96, 0.90)))
	draw_rect(area, _col(Color(0.45, 0.62, 0.72, 0.16), Color(0.30, 0.45, 0.58, 0.18)), false, 1.0)

	var apron := _rect_world(-160, -20, 10, 150)
	draw_rect(apron, _col(Color(0.17, 0.22, 0.24, 0.75), Color(0.82, 0.87, 0.90, 1.0)))
	for i in 3:
		var x0 := -140.0 + i * 40.0
		draw_line(_p(x0, 20), _p(x0, 66), _col(Color(0.55, 0.6, 0.62, 0.55), Color(0.55, 0.62, 0.68, 0.6)), 1.0)
		draw_line(_p(x0 - 4, 20), _p(x0 + 4, 20), _col(Color(0.55, 0.6, 0.62, 0.55), Color(0.55, 0.62, 0.68, 0.6)), 1.0)


func _draw_taxiways() -> void:
	var pts := FlightDB.TAXI_WAYPOINTS
	if pts.size() < 2:
		return
	var poly := PackedVector2Array()
	for v in pts:
		poly.append(_p(v.x, v.z))
	draw_polyline(poly, _col(Color(0.23, 0.27, 0.29, 0.95), Color(0.70, 0.76, 0.80, 1.0)), maxf(11.0 * scale_px, 4.0))
	draw_polyline(poly, _col(Color(0.62, 0.66, 0.68, 0.75), Color(0.45, 0.52, 0.58, 0.8)), 1.0)
	draw_string(ThemeDB.fallback_font, _p(-46, -300) + Vector2(0, -10), "TWY ALPHA", HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		_col(Color(0.55, 0.72, 0.85, 0.85), Color(0.30, 0.45, 0.58, 0.95)))


func _draw_runway() -> void:
	var rw := FlightDB.RUNWAY
	var half := float(rw["width"]) * 0.5
	var rect := _rect_world(-half, float(rw["z_from"]), half, float(rw["z_to"]))
	draw_rect(rect, _col(Color(0.26, 0.29, 0.32, 1.0), Color(0.66, 0.71, 0.75, 1.0)))
	draw_rect(rect, _col(Color(0.80, 0.88, 0.96, 0.55), Color(0.25, 0.40, 0.55, 0.55)), false, 1.0)
	if highlight_runway:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		draw_rect(rect.grow(7.0), Color(0.20, 0.60, 1.0, 0.25 + 0.45 * pulse), false, 3.0)

	var f := ThemeDB.fallback_font
	var lbl_col := _col(Color(0.95, 0.98, 1.0, 0.95), Color(0.10, 0.22, 0.32, 0.95))
	var cy := rect.position.y + rect.size.y * 0.5
	# 中线虚线(沿屏幕 X)
	var x0 := rect.position.x
	var w := rect.size.x
	var i := 0
	while i < 30:
		var xa := x0 + w * (i / 30.0 + 0.012)
		var xb := x0 + w * (i / 30.0 + 0.038)
		draw_line(Vector2(xa, cy), Vector2(xb, cy), _col(Color(0.92, 0.95, 0.97, 0.85), Color(0.98, 0.99, 1.0, 0.95)), 1.2)
		i += 1
	# 两端入口条(沿屏幕 Y)
	for k in 5:
		var off := 12.0 + k * 9.0
		var xa := _p(0, float(rw["z_from"]) + off).x
		var xb := _p(0, float(rw["z_to"]) - off).x
		draw_line(Vector2(xa, _p(-11, 0).y), Vector2(xa, _p(-2, 0).y),
			_col(Color(0.9, 0.95, 1, 0.8), Color(1, 1, 1, 0.95)), 1.2)
		draw_line(Vector2(xa, _p(2, 0).y), Vector2(xa, _p(11, 0).y),
			_col(Color(0.9, 0.95, 1, 0.8), Color(1, 1, 1, 0.95)), 1.2)
		draw_line(Vector2(xb, _p(-11, 0).y), Vector2(xb, _p(-2, 0).y),
			_col(Color(0.9, 0.95, 1, 0.8), Color(1, 1, 1, 0.95)), 1.2)
		draw_line(Vector2(xb, _p(2, 0).y), Vector2(xb, _p(11, 0).y),
			_col(Color(0.9, 0.95, 1, 0.8), Color(1, 1, 1, 0.95)), 1.2)

	var a18 := _p(0, float(rw["z_from"]))
	var a36 := _p(0, float(rw["z_to"]))
	draw_string(f, a18 + Vector2(-18, 22), "18", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lbl_col)
	draw_string(f, a36 + Vector2(4, -10), "36", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lbl_col)
	draw_string(f, _p(half + 22, 60) + Vector2(0, 0), "RWY 18/36", HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		_col(Color(0.55, 0.68, 0.8, 0.8), Color(0.30, 0.45, 0.58, 0.9)))


func _draw_buildings() -> void:
	var f := ThemeDB.fallback_font
	for b in FlightDB.MAP_BUILDINGS:
		var kind := str(b["kind"])
		var rect := _rect_world(float(b["x"]) - float(b["w"]) * 0.5, float(b["z"]) - float(b["d"]) * 0.5,
			float(b["x"]) + float(b["w"]) * 0.5, float(b["z"]) + float(b["d"]) * 0.5)
		var fill := _col(Color(0.30, 0.37, 0.43, 0.95), Color(0.62, 0.70, 0.76, 1.0))
		var line := _col(Color(0.55, 0.68, 0.8, 0.7), Color(0.25, 0.38, 0.5, 0.7))
		if kind == "terminal":
			fill = _col(Color(0.35, 0.46, 0.55, 0.98), Color(0.52, 0.65, 0.75, 1.0))
		elif kind == "tower":
			fill = _col(Color(0.44, 0.60, 0.76, 0.98), Color(0.32, 0.52, 0.70, 1.0))
		draw_rect(rect, fill)
		draw_rect(rect, line, false, 1.0)
		if kind == "tower":
			draw_string(f, rect.position + Vector2(rect.size.x + 4, 6), "TWR", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, line)
		elif kind == "terminal":
			draw_string(f, rect.position + Vector2(4, -4), "TERMINAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
				_col(Color(0.55, 0.72, 0.85, 0.85), Color(0.20, 0.34, 0.46, 0.95)))
		elif kind == "hangar":
			draw_string(f, rect.position + Vector2(4, -4), "HGR", HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				_col(Color(0.5, 0.64, 0.76, 0.75), Color(0.25, 0.4, 0.52, 0.9)))
	var apron := _p(-70, 150)
	draw_string(f, apron + Vector2(-18, 4), "APRON A", HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		_col(Color(0.5, 0.64, 0.76, 0.85), Color(0.25, 0.4, 0.52, 0.95)))


func _draw_route() -> void:
	var accent := UiKit.C_ACCENT
	var path: Array[Vector2] = []
	for v in FlightDB.TAXI_WAYPOINTS:
		path.append(_p(v.x, v.z))
	path.append(_p(0, 600))
	path.append(_p(0, 1800))
	_dashed_polyline(path, Color(accent, 0.9), 2.0, _t * 26.0)
	var back: Array[Vector2] = [_p(110, 1800), _p(170, 900), _p(90, 600)]
	_dashed_polyline(back, Color(accent, 0.35), 1.4, -_t * 18.0)


func _dashed_polyline(points: Array[Vector2], color: Color, width: float, offset: float) -> void:
	for i in range(points.size() - 1):
		_dashed(points[i], points[i + 1], color, width, offset)


func _dashed(p0: Vector2, p1: Vector2, color: Color, width: float, offset: float) -> void:
	var total := p0.distance_to(p1)
	if total <= 0.0:
		return
	var dir := (p1 - p0) / total
	var t := fposmod(offset, 16.0)
	while t < total:
		var seg := minf(t + 8.0, total)
		if t >= 0.0:
			draw_line(p0 + dir * t, p0 + dir * seg, color, width)
		t += 16.0


func _draw_plane() -> void:
	var wpos := FlightDB.START_POS
	var hdg := 0.0
	if plane != null and plane.is_inside_tree():
		wpos = plane.pos()
		hdg = plane.heading_deg()
	var p := _p(wpos.x, wpos.z)
	var accent := UiKit.C_ACCENT
	draw_arc(p, 14.0, 0.0, TAU, 28, Color(accent, 0.22 + 0.14 * sin(_t * 3.0)), 1.5)
	var dir := Vector2(cos(deg_to_rad(hdg)), -sin(deg_to_rad(hdg)))
	var tip := p + dir * 10.0
	var l := p + dir.rotated(deg_to_rad(140.0)) * 7.0
	var r := p + dir.rotated(deg_to_rad(-140.0)) * 7.0
	draw_colored_polygon(PackedVector2Array([tip, l, r]), accent)
	draw_polyline(PackedVector2Array([tip, l, r, tip]), _col(Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.8)), 1.0)
	draw_string(ThemeDB.fallback_font, p + Vector2(-10, 20), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, accent)


func _draw_compass() -> void:
	var c := Vector2(size.x - 500, size.y - 74)
	var r := 24.0
	var col := _col(Color(0.6, 0.78, 0.95, 0.5), Color(0.20, 0.36, 0.5, 0.5))
	draw_arc(c, r, 0.0, TAU, 48, col, 1.0)
	draw_arc(c, r * 0.55, 0.0, TAU, 32, Color(col, 0.5), 1.0)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector2(cos(a), -sin(a))
		var inner := c + d * (r - (8.0 if i % 2 == 0 else 4.0))
		var outer := c + d * r
		draw_line(inner, outer, col, 1.0)
	# 北 = 屏幕右
	draw_colored_polygon(PackedVector2Array([c + Vector2(r - 4, 0), c + Vector2(-2, -3.5), c + Vector2(-2, 3.5)]),
		UiKit.C_ACCENT)
	draw_string(ThemeDB.fallback_font, c + Vector2(r + 6, 4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func _draw_scale() -> void:
	var x0 := 22.0
	var y0 := size.y - 24.0
	var meters := 500.0
	var w := meters * scale_px
	var col := _col(Color(0.6, 0.78, 0.95, 0.7), Color(0.2, 0.36, 0.5, 0.7))
	draw_line(Vector2(x0, y0), Vector2(x0 + w, y0), col, 1.5)
	draw_line(Vector2(x0, y0 - 4), Vector2(x0, y0 + 4), col, 1.5)
	draw_line(Vector2(x0 + w, y0 - 4), Vector2(x0 + w, y0 + 4), col, 1.5)
	draw_string(ThemeDB.fallback_font, Vector2(x0, y0 - 8), "500 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func _draw_title_block() -> void:
	var block := Rect2(Vector2(18, 18), Vector2(272, 76))
	draw_rect(block, _col(Color(0.03, 0.08, 0.12, 0.78), Color(1, 1, 1, 0.78)))
	draw_rect(block, _col(Color(0.5, 0.75, 1.0, 0.16), Color(0.05, 0.25, 0.4, 0.16)), false, 1.0)
	draw_rect(Rect2(block.position, Vector2(3, block.size.y)), UiKit.C_ACCENT)
	var f := ThemeDB.fallback_font
	draw_string(f, block.position + Vector2(16, 27), "ILIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
		_col(Color(0.92, 0.97, 1.0), Color(0.06, 0.15, 0.22)))
	draw_string(f, block.position + Vector2(78, 27), I18n.t("International Airport"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
		_col(Color(0.62, 0.76, 0.88), Color(0.30, 0.45, 0.58)))
	draw_string(f, block.position + Vector2(16, 46), "AIRPORT DIAGRAM  ·  RWY 18/36", HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		_col(Color(0.50, 0.66, 0.80, 0.9), Color(0.35, 0.50, 0.62, 0.95)))
	draw_string(f, block.position + Vector2(16, 62), "31°14'N 121°28'E   ·   ELEV 4 m   ·   VFR", HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		_col(Color(0.42, 0.56, 0.70, 0.85), Color(0.42, 0.55, 0.66, 0.95)))


func _draw_edge_markers() -> void:
	var f := ThemeDB.fallback_font
	var target := _p(0, 1800)
	if target.x < 40.0:
		var p := Vector2(30.0, clampf(target.y, 60.0, size.y - 60.0))
		var pulse := 0.65 + 0.35 * sin(_t * 4.0)
		draw_circle(p, 6.0, Color(UiKit.C_GOLD, 0.30 * pulse))
		draw_line(p + Vector2(-8, 0), p + Vector2(0, -6), Color(UiKit.C_GOLD, pulse), 1.5)
		draw_line(p + Vector2(0, -6), p + Vector2(8, 0), Color(UiKit.C_GOLD, pulse), 1.5)
		draw_line(p + Vector2(8, 0), p + Vector2(0, 6), Color(UiKit.C_GOLD, pulse), 1.5)
		draw_line(p + Vector2(0, 6), p + Vector2(-8, 0), Color(UiKit.C_GOLD, pulse), 1.5)
		draw_string(f, p + Vector2(12, 4), "ALPHA  " + I18n.t("waypoint") + "  ·  1.2 km", HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color(UiKit.C_GOLD, 0.95))
