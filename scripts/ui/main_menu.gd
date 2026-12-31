class_name MainMenu
extends Control
## 主菜单 — MSFS 风格首页:左侧品牌大标题与主行动按钮,右侧保留 3D 机坪实景。
## 顶部/底部由 AppShell 提供,导航信号交给 GameFlow。

signal start_flight

var shell: AppShell
var _stats_row: HBoxContainer
var _ac_reg: Label
var _ac_type: Label
var _ac_livery: Panel
var _ac_captain: Label


func setup() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# 左侧压暗,让 3D 机坪作为"实景壁纸"透出来
	add_child(UiKit.gradient("scrim"))

	var col := VBoxContainer.new()
	col.anchor_left = 0.0
	col.anchor_right = 0.0
	col.anchor_top = 0.0
	col.anchor_bottom = 1.0
	col.offset_left = 64
	col.offset_right = 700
	col.offset_top = 96
	col.offset_bottom = -72
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)

	col.add_child(UiKit.eyebrow("ILIN INTERNATIONAL  ·  RWY 18/36"))
	col.add_child(UiKit.vspace(12))

	var hero := UiKit.label("SKYPILOT", 80, "hero")
	hero.name = "Hero"
	col.add_child(hero)
	col.add_child(UiKit.label("FLIGHT SIMULATION", 12, "accent2"))
	col.add_child(UiKit.vspace(16))
	col.add_child(UiKit.accent_bar(60, 3))
	col.add_child(UiKit.vspace(18))

	var desc := UiKit.label(I18n.t("Free flight from ILIN International. Taxi via Alpha to runway 18, climb to 260 m, fly to waypoint ALPHA and return to land."), 15, "sub")
	desc.custom_minimum_size = Vector2(500, 0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)
	col.add_child(UiKit.vspace(30))

	var cta := HBoxContainer.new()
	cta.add_theme_constant_override("separation", 12)
	var fly := UiKit.button(I18n.t("Start Flight"), func() -> void:
		start_flight.emit()
	, true)
	fly.custom_minimum_size = Vector2(300, 60)
	fly.add_theme_font_size_override("font_size", 19)
	cta.add_child(fly)
	col.add_child(cta)

	col.add_child(UiKit.vspace(34))

	_stats_row = HBoxContainer.new()
	_stats_row.add_theme_constant_override("separation", 10)
	_stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_stats_row)

	_build_aircraft_card()

	shell = AppShell.new()
	add_child(shell)
	shell.setup("home")

	refresh_settings()


func _build_aircraft_card() -> void:
	var card := UiKit.panel("card")
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -388
	card.offset_right = -48
	card.offset_top = -236
	card.offset_bottom = -76
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_ac_livery = Panel.new()
	_ac_livery.custom_minimum_size = Vector2(4, 34)
	_ac_livery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_ac_livery)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	title_box.add_child(UiKit.eyebrow(I18n.t("Current aircraft")))
	head.add_child(title_box)
	col.add_child(head)

	_ac_reg = UiKit.label("—", 30, "text")
	col.add_child(_ac_reg)
	_ac_type = UiKit.label("", 14, "sub")
	col.add_child(_ac_type)
	col.add_child(UiKit.vspace(2))
	_ac_captain = UiKit.label("", 12, "dim")
	col.add_child(_ac_captain)
	var ready := HBoxContainer.new()
	ready.add_theme_constant_override("separation", 8)
	ready.add_child(UiKit.accent_bar(2, 10))
	var rl := UiKit.label("READY FOR FLIGHT", 9, "accent2")
	rl.add_theme_font_override("font", UiKit._tracking())
	ready.add_child(rl)
	col.add_child(ready)


func refresh_settings() -> void:
	_refresh_stats()
	_refresh_aircraft_card()
	if shell != null:
		shell.refresh_profile()


func _refresh_stats() -> void:
	if _stats_row == null:
		return
	for c in _stats_row.get_children():
		c.queue_free()
	var flights := int(GameState.save_data.get("flights", 0))
	var landings := int(GameState.save_data.get("landings", 0))
	var dist := float(GameState.save_data.get("distance_km", 0.0))
	_stats_row.add_child(UiKit.stat_tile(I18n.t("Total flights"), str(flights)))
	_stats_row.add_child(UiKit.stat_tile(I18n.t("Safe landings"), str(landings)))
	_stats_row.add_child(UiKit.stat_tile(I18n.t("Total distance"), "%.0f" % dist, I18n.t("km")))


func _refresh_aircraft_card() -> void:
	var ac: Dictionary = GameState.selected_aircraft
	if ac.is_empty():
		ac = FlightDB.AIRCRAFT[0]
	if _ac_livery != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(ac.get("livery", Color.WHITE))
		sb.set_corner_radius_all(2)
		_ac_livery.add_theme_stylebox_override("panel", sb)
	_ac_reg.text = str(ac.get("reg", "—"))
	_ac_type.text = I18n.t(str(ac.get("type_key", ""))) + "  ·  " + I18n.t(str(ac.get("airline_key", "")))
	var cap := GameState.current_captain()
	_ac_captain.text = I18n.t("Current captain") + "  ·  " + I18n.t(str(cap.get("name_key", "")))


func open_menu() -> void:
	show()
	if shell != null:
		shell.set_active("home")
	refresh_settings()


func refresh_theme() -> void:
	if shell != null:
		shell.refresh_theme()
	refresh_settings()
