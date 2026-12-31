class_name FlightHUD
extends Control
## FlightHUD — 极简飞行界面:
## 底部 = 仪表带(速度/高度/航向/升降率/油门/燃油/形态);
## 右侧 = 本次航班任务卡。其余信息一律不显示。

var plane: SkyAircraft
var game_flow: Node

# 由 GameFlow 填充
var phase_text := ""
var task_text := ""
var callsign := ""
var show_takeoff_bar := false
var runway_left_m := 0.0
var required_m := 0.0
var show_hud := true
var mission_visible := true
var input_hint := ""

var _redraw_accum := 0.0
var _t := 0.0
var _sb_panel: StyleBoxFlat
var _sb_soft: StyleBoxFlat


func setup(p: SkyAircraft, flow: Node) -> void:
	plane = p
	game_flow = flow
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show()


func _process(delta: float) -> void:
	_t += delta
	if not visible:
		return
	_redraw_accum += delta
	if _redraw_accum > 0.05:
		_redraw_accum = 0.0
		queue_redraw()


func _style_panel() -> StyleBoxFlat:
	if _sb_panel == null:
		_sb_panel = StyleBoxFlat.new()
		_sb_panel.bg_color = Color(0.02, 0.04, 0.06, 0.78)
		_sb_panel.border_color = Color(0.55, 0.78, 1.0, 0.14)
		_sb_panel.set_border_width_all(1)
		_sb_panel.set_corner_radius_all(6)
	if _sb_soft == null:
		_sb_soft = StyleBoxFlat.new()
		_sb_soft.bg_color = Color(0.04, 0.07, 0.10, 0.55)
		_sb_soft.set_corner_radius_all(4)
	return _sb_panel


func _draw() -> void:
	if not show_hud or plane == null:
		return
	var f := ThemeDB.fallback_font
	var sb := _style_panel()

	_draw_instruments(f, sb)
	if mission_visible:
		_draw_mission(f, sb)

	# 失速警告
	if GameState.flow == GameState.Flow.AIRBORNE and plane.is_stalled() and plane.altitude_m() > 5.0:
		var pulse := 0.55 + 0.45 * sin(_t * 18.0)
		var warn := I18n.t("STALL! Lower the nose, push thrust!")
		draw_string(f, Vector2(size.x * 0.5 - 170, size.y * 0.26), warn, HORIZONTAL_ALIGNMENT_LEFT, -1, 28,
			Color(1.0, 0.28, 0.22, pulse))
		draw_rect(Rect2(Vector2(size.x * 0.5 - 180, size.y * 0.26 - 26), Vector2(360, 46)),
			Color(1.0, 0.2, 0.15, 0.10 * pulse), true)


# ---------------------------------------------------------------- instruments
func _draw_instruments(f: Font, sb: StyleBoxFlat) -> void:
	var w := minf(size.x - 64.0, 1000.0)
	var h := 104.0
	var x := (size.x - w) * 0.5
	var y := size.y - h - 24.0
	draw_style_box(sb, Rect2(x, y, w, h))

	var spd := plane.speed_kt()
	var alt := plane.altitude_m()
	var hdg := plane.heading_deg()
	var vs := plane.vspeed_mps()

	# 四个主仪表
	var col_w := 118.0
	var px := x + 26.0
	var label_y := y + 26.0
	var value_y := y + 76.0
	_gauge(f, px, label_y, value_y, I18n.t("Speed"), "%3d" % int(spd), "KT", col_w)
	_gauge(f, px + col_w, label_y, value_y, I18n.t("Altitude"), "%4d" % int(alt), "M", col_w)
	_gauge(f, px + col_w * 2.0, label_y, value_y, I18n.t("Heading"), "%03d" % int(hdg), "", col_w)
	_gauge(f, px + col_w * 3.0, label_y, value_y, I18n.t("V/S"), "%+5.1f" % vs, "M/S", col_w)

	# 分隔线
	for i in 3:
		var sx := x + 18.0 + col_w * (i + 1) - 14.0
		draw_line(Vector2(sx, y + 20), Vector2(sx, y + h - 20), Color(0.55, 0.75, 0.95, 0.12), 1.0)

	# 右侧:起飞时显示滑跑进度,其余时间显示推力/形态
	var rx := x + 26.0 + col_w * 4.0 + 4.0
	draw_line(Vector2(rx - 16, y + 20), Vector2(rx - 16, y + h - 20), Color(0.55, 0.75, 0.95, 0.12), 1.0)
	if show_takeoff_bar:
		_draw_takeoff(f, rx, y, h)
	else:
		_bar(f, rx, y + 26, 130, 7, plane.throttle_now(), I18n.t("Power"), Color(0.40, 0.86, 0.55))
		var fuelp := plane.fuel_pct()
		_bar(f, rx, y + 54, 130, 7, fuelp, I18n.t("Fuel"),
			Color(1.0, 0.38, 0.28) if fuelp < 0.18 else Color(0.86, 0.80, 0.42))
		var gear_txt := I18n.t("Gear Down") if plane.gear_down_now() else I18n.t("Gear Up")
		var gear_col := Color(0.55, 0.9, 0.62) if plane.gear_down_now() else Color(0.62, 0.68, 0.76)
		draw_string(f, Vector2(rx, y + 84), gear_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, gear_col)
		draw_string(f, Vector2(rx + 128, y + 84), I18n.t("Flaps") + " %d°" % int(round(plane.flaps_target() * 45.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.HUD_SUB)


func _gauge(f: Font, x: float, ly: float, vy: float, label: String, value: String, unit: String, w: float) -> void:
	draw_string(f, Vector2(x, ly), label.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
		Color(0.55, 0.70, 0.84, 0.9))
	draw_string(f, Vector2(x, vy), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UiKit.HUD_TEXT)
	var vw := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	if unit != "":
		draw_string(f, Vector2(x + vw + 6, vy - 2), unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color(0.55, 0.70, 0.84, 0.9))


func _bar(f: Font, x: float, y: float, w: float, h: float, v: float, label: String, color: Color) -> void:
	draw_string(f, Vector2(x, y - 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 0.70, 0.84, 0.9))
	draw_style_box(_sb_soft, Rect2(x, y, w, h))
	draw_rect(Rect2(x, y, maxf(w * clampf(v, 0.0, 1.0), 2.0), h), color)
	draw_string(f, Vector2(x + w + 8, y + h), "%d%%" % int(round(v * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
		UiKit.HUD_TEXT)


func _draw_takeoff(f: Font, x: float, y: float, h: float) -> void:
	var vrot := float(GameState.selected_aircraft.get("v_rotate_kt", 80))
	var speed := plane.forward_kt()
	var progress := clampf(speed / maxf(vrot, 1.0), 0.0, 1.0)
	var w := 330.0
	var by := y + 40.0

	draw_string(f, Vector2(x, y + 26), I18n.t("Takeoff roll — holding W"), HORIZONTAL_ALIGNMENT_LEFT, w, 11,
		Color(0.94, 0.82, 0.40))
	draw_style_box(_sb_soft, Rect2(x, by, w, 8))
	draw_rect(Rect2(x, by, w * progress, 8), Color(0.35, 0.70, 1.0))
	draw_line(Vector2(x + w, by - 4), Vector2(x + w, by + 12), Color(0.95, 0.85, 0.3), 1.5)
	draw_string(f, Vector2(x, by + 24), "%d / %d KT" % [int(speed), int(vrot)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
		UiKit.HUD_TEXT)
	draw_string(f, Vector2(x + 110, by + 24), I18n.t("Runway left") + " %d m" % int(maxf(runway_left_m, 0.0)),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.HUD_SUB)
	if required_m > 0.0:
		draw_string(f, Vector2(x, by + 40), I18n.t("Required") + " %d m" % int(required_m),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.HUD_SUB)


# ---------------------------------------------------------------- mission
func _draw_mission(f: Font, sb: StyleBoxFlat) -> void:
	var w := 300.0
	var x := size.x - w - 24.0
	var y := 26.0
	var height := 306.0
	draw_style_box(sb, Rect2(x, y, w, height))

	var col := Color(0.55, 0.70, 0.84, 0.9)
	var px := x + 18.0
	var py := y + 26.0

	draw_string(f, Vector2(px, py), I18n.t("Mission Briefing").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	draw_string(f, Vector2(px, py + 28), callsign if callsign != "" else "— — —",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.HUD_GOLD)
	draw_multiline_string(f, Vector2(px, py + 46), phase_text, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 10, 1, UiKit.HUD_SUB)
	draw_line(Vector2(px, py + 58), Vector2(px + w - 36, py + 58), Color(0.55, 0.75, 0.95, 0.14), 1.0)

	var ty := py + 84.0
	draw_multiline_string(f, Vector2(px, ty), task_text, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 15, 2, UiKit.HUD_TEXT)

	var lines: Array[String] = []
	if game_flow != null and game_flow.has_method("mission_lines"):
		lines = game_flow.mission_lines()
	var oy := ty + 44.0
	for i in mini(lines.size(), 3):
		var line := lines[i]
		var done := line.begins_with("[x]")
		var box := Rect2(px, oy - 10, 10, 10)
		draw_rect(box, Color(0.55, 0.75, 0.95, 0.12), true)
		draw_rect(box, Color(0.55, 0.75, 0.95, 0.35), false, 1.0)
		if done:
			draw_line(Vector2(px + 2, oy - 5), Vector2(px + 4.5, oy - 2.5), UiKit.HUD_ACCENT, 1.6)
			draw_line(Vector2(px + 4.5, oy - 2.5), Vector2(px + 8, oy - 8), UiKit.HUD_ACCENT, 1.6)
		var txt := line.replace("[x] ", "").replace("[ ] ", "")
		draw_string(f, Vector2(px + 18, oy), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 50, 11,
			UiKit.HUD_TEXT if done else UiKit.HUD_SUB)
		oy += 20.0

	# 底部数据
	var by := y + height - 32.0
	var info := ""
	for i in range(3, lines.size()):
		info += lines[i] + "   "
	if info == "":
		info = I18n.t("Wind") + " %.0f kt" % GameState.crosswind_kt()
	draw_string(f, Vector2(px, by), info.strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, w - 36, 9, Color(0.55, 0.70, 0.84, 0.8))

	# 操作提示(极简)
	draw_string(f, Vector2(px, y + height - 12), "E " + I18n.t("Map") + "   ·   F1 " + I18n.t("View") + "   ·   Q " + I18n.t("Gear"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.50, 0.64, 0.78, 0.6))
