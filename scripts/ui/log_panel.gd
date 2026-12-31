class_name LogPanel
extends Control
## 飞行日志 — 全屏统计页:概览数据、最近航班表、徽章与呼号收藏。

signal close_requested

const HEADERS := ["Callsign", "Distance flown", "Rating", "Date"]

var _content: VBoxContainer
var _stats_row: HBoxContainer
var _badges: HBoxContainer
var _favs: HFlowContainer


func setup() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.gradient("page"))

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 88)
	margin.add_theme_constant_override("margin_right", 88)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 58)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UiKit.eyebrow(I18n.t("Log")))
	title_box.add_child(UiKit.heading(I18n.t("Flight Log"), 30))
	head.add_child(title_box)
	head.add_child(UiKit.button(I18n.t("Clear log"), func() -> void:
		GameState.save_data["log"] = []
		GameState.save_save()
		refresh()
	, false, "ghost"))
	head.add_child(UiKit.button(I18n.t("Back"), func() -> void:
		close_requested.emit()
	, false, "ghost"))
	root.add_child(head)
	root.add_child(UiKit.hairline())

	_stats_row = HBoxContainer.new()
	_stats_row.add_theme_constant_override("separation", 12)
	root.add_child(_stats_row)

	var card := UiKit.panel("card")
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.eyebrow(I18n.t("Recent flights")))
	col.add_child(UiKit.hairline())
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	col.add_child(_content)

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 28)
	root.add_child(meta)
	var badges_box := VBoxContainer.new()
	badges_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badges_box.add_child(UiKit.eyebrow(I18n.t("Airport badges")))
	_badges = HBoxContainer.new()
	_badges.add_theme_constant_override("separation", 6)
	badges_box.add_child(_badges)
	meta.add_child(badges_box)
	var favs_box := VBoxContainer.new()
	favs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	favs_box.add_child(UiKit.eyebrow(I18n.t("Callsign collection")))
	_favs = HFlowContainer.new()
	favs_box.add_child(_favs)
	meta.add_child(favs_box)

	hide()


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var log: Array = GameState.save_data.get("log", [])
	for c in _stats_row.get_children():
		c.queue_free()
	_stats_row.add_child(UiKit.stat_tile(I18n.t("Total flights"), str(int(GameState.save_data.get("flights", 0)))))
	_stats_row.add_child(UiKit.stat_tile(I18n.t("Safe landings"), str(int(GameState.save_data.get("landings", 0)))))
	_stats_row.add_child(UiKit.stat_tile(I18n.t("Total distance"), "%.0f" % float(GameState.save_data.get("distance_km", 0.0)), I18n.t("km")))

	if log.is_empty():
		_content.add_child(UiKit.label(I18n.t("No records yet. Fly a flight!"), 15, "dim"))
	else:
		_content.add_child(_header())
		_content.add_child(UiKit.hairline())
		var show_n := mini(log.size(), 10)
		for i in range(log.size() - 1, log.size() - show_n - 1, -1):
			_content.add_child(_entry_row(log[i]))

	for c in _badges.get_children():
		c.queue_free()
	var badges: Array = GameState.save_data.get("badges", [])
	if badges.is_empty():
		_badges.add_child(UiKit.chip("—", "dim"))
	else:
		for b in badges:
			_badges.add_child(UiKit.chip(str(b), "gold"))

	for c in _favs.get_children():
		c.queue_free()
	var favs: Array = GameState.save_data.get("callsign_favs", [])
	if favs.is_empty():
		_favs.add_child(UiKit.chip("—", "dim"))
	else:
		for f in favs:
			_favs.add_child(UiKit.chip(str(f), "accent"))


func _header() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	for key in HEADERS:
		var l := UiKit.eyebrow(I18n.t(key))
		l.custom_minimum_size = Vector2(210, 0)
		h.add_child(l)
	return h


func _entry_row(e: Dictionary) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var vals: Array = [
		str(e.get("callsign", "—")),
		"%.1f km" % float(e.get("distance_km", 0.0)),
		str(e.get("rating", "—")),
		str(e.get("date", "")),
	]
	var colors: Array = ["text", "sub", "", "dim"]
	for i in vals.size():
		var role := str(colors[i])
		if i == 2:
			role = _rating_role(str(e.get("rating", "")))
		var l := UiKit.label(str(vals[i]), 14, role)
		l.custom_minimum_size = Vector2(210, 0)
		h.add_child(l)
	return h


func _rating_role(r: String) -> String:
	match r:
		"S": return "gold"
		"A": return "green"
		"B": return "accent2"
	return "sub"


func refresh_theme() -> void:
	refresh()
