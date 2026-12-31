class_name UiKit
## UiKit — MSFS 风格 UI 设计系统(全部代码构建)。
## 双主题:深色玻璃(DARK) / 浅色航图(LIGHT),运行时切换。
## 所有通过本类创建的控件都会登记在 _registry,换主题时自动重刷样式。

enum Mode { DARK, LIGHT }

static var mode: int = Mode.DARK

# ---------------- 调色板(主题切换时被覆盖) ----------------
static var C_BG := Color("061019")
static var C_BG_SOLID := Color(0.031, 0.055, 0.078, 0.94)
static var C_PANEL := Color(0.043, 0.075, 0.106, 0.86)
static var C_PANEL_ALT := Color(0.063, 0.106, 0.145, 0.92)
static var C_TEXT := Color("e8f4ff")
static var C_SUB := Color("8fa8bf")
static var C_DIM := Color("5d7488")
static var C_LINE := Color(0.72, 0.88, 1.0, 0.13)
static var C_ACCENT := Color("4cb2ff")
static var C_ACCENT2 := Color("8fd8ff")
static var C_GOLD := Color("f0c36b")
static var C_DANGER := Color("ff6b5e")
static var C_HOVER := Color(1, 1, 1, 0.07)
static var C_INK := Color("06121c")
static var BG_TOP := Color("050d15")
static var BG_BOTTOM := Color("0d2133")
static var SCRIM_A := Color(0.012, 0.031, 0.047, 0.9)
static var SCRIM_B := Color(0.012, 0.031, 0.047, 0.08)
static var C_DIM_BACKDROP := Color(0.01, 0.02, 0.03, 0.55)

# HUD 固定使用浅色(飞行中始终叠在天空上)
const HUD_BG := Color(0.02, 0.045, 0.07, 0.72)
const HUD_TEXT := Color(0.92, 0.97, 1.0)
const HUD_SUB := Color(0.62, 0.74, 0.85)
const HUD_GOLD := Color(0.94, 0.82, 0.4)
const HUD_ACCENT := Color(0.42, 0.78, 1.0)

static var _registry: Array[Dictionary] = []
static var _tracking_font: FontVariation


# =====================================================================
# 主题
# =====================================================================
static func set_mode(m: int) -> void:
	mode = clampi(m, 0, 1)
	_apply_palette()
	_refresh_registry()


static func toggle_mode() -> int:
	set_mode(Mode.LIGHT if mode == Mode.DARK else Mode.DARK)
	return mode


static func _apply_palette() -> void:
	if mode == Mode.DARK:
		C_BG = Color("061019")
		C_BG_SOLID = Color(0.031, 0.055, 0.078, 0.94)
		C_PANEL = Color(0.043, 0.075, 0.106, 0.86)
		C_PANEL_ALT = Color(0.063, 0.106, 0.145, 0.92)
		C_TEXT = Color("e8f4ff")
		C_SUB = Color("8fa8bf")
		C_DIM = Color("5d7488")
		C_LINE = Color(0.72, 0.88, 1.0, 0.13)
		C_ACCENT = Color("4cb2ff")
		C_ACCENT2 = Color("8fd8ff")
		C_GOLD = Color("f0c36b")
		C_DANGER = Color("ff6b5e")
		C_HOVER = Color(1, 1, 1, 0.07)
		C_INK = Color("06121c")
		BG_TOP = Color("050d15")
		BG_BOTTOM = Color("0d2133")
		SCRIM_A = Color(0.012, 0.031, 0.047, 0.9)
		SCRIM_B = Color(0.012, 0.031, 0.047, 0.08)
		C_DIM_BACKDROP = Color(0.01, 0.02, 0.03, 0.66)
	else:
		C_BG = Color("e7eff7")
		C_BG_SOLID = Color(0.975, 0.99, 1.0, 0.96)
		C_PANEL = Color(1, 1, 1, 0.80)
		C_PANEL_ALT = Color(1, 1, 1, 0.93)
		C_TEXT = Color("0a2334")
		C_SUB = Color("46647b")
		C_DIM = Color("7c93a6")
		C_LINE = Color(0.05, 0.22, 0.35, 0.16)
		C_ACCENT = Color("0779c8")
		C_ACCENT2 = Color("0a93b8")
		C_GOLD = Color("a5740b")
		C_DANGER = Color("c23a2a")
		C_HOVER = Color(0.05, 0.2, 0.33, 0.08)
		C_INK = Color("ffffff")
		BG_TOP = Color("f8fbff")
		BG_BOTTOM = Color("d3e2ee")
		SCRIM_A = Color(0.955, 0.975, 1.0, 0.92)
		SCRIM_B = Color(0.955, 0.975, 1.0, 0.10)
		C_DIM_BACKDROP = Color(0.88, 0.92, 0.97, 0.58)


# =====================================================================
# 样式基础
# =====================================================================
static func flat_style(bg: Color, radius := 4, border := Color.TRANSPARENT, border_w := 0,
		pad_h := 18, pad_v := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0 and border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func panel_style(bg: Color = C_PANEL, radius := 6, border := true) -> StyleBoxFlat:
	return flat_style(bg, radius, C_LINE if border else Color.TRANSPARENT, 1 if border else 0, 20, 18)


# =====================================================================
# 面板
# =====================================================================
static func panel(variant := "card") -> PanelContainer:
	var p := PanelContainer.new()
	_style_panel(p, variant)
	_reg(p, "panel", {"variant": variant})
	return p


static func _style_panel(p: PanelContainer, variant: String) -> void:
	var sb: StyleBoxFlat
	match variant:
		"glass":
			sb = flat_style(C_PANEL, 6, C_LINE, 1, 24, 22)
		"card":
			sb = flat_style(C_PANEL_ALT, 4, C_LINE, 1, 18, 16)
		"modal":
			sb = flat_style(C_BG_SOLID, 6, C_LINE, 1, 24, 22)
			sb.bg_color.a = 0.97
		"dense":
			sb = flat_style(C_PANEL_ALT, 4, C_LINE, 1, 14, 12)
		"bare":
			sb = flat_style(Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 0, 0)
		"accent":
			sb = flat_style(C_PANEL_ALT, 4, C_ACCENT if mode == Mode.DARK else C_ACCENT, 1, 18, 16)
			sb.border_color.a = 0.55
		"chip":
			sb = flat_style(C_HOVER, 3, C_LINE, 1, 10, 5)
		"bar":
			sb = flat_style(C_BG_SOLID, 0, Color.TRANSPARENT, 0, 40, 12)
		"new":
			sb = flat_style(C_PANEL_ALT, 4, C_ACCENT, 1, 18, 16)
		_:
			sb = flat_style(C_PANEL_ALT, 4, C_LINE, 1, 18, 16)
	p.add_theme_stylebox_override("panel", sb)


# =====================================================================
# 文本
# =====================================================================
static func _tracking() -> FontVariation:
	if _tracking_font == null:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.spacing_glyph = 3
		_tracking_font = fv
	return _tracking_font


static func _role_color(role: String) -> Color:
	match role:
		"text": return C_TEXT
		"sub": return C_SUB
		"dim": return C_DIM
		"accent": return C_ACCENT
		"accent2": return C_ACCENT2
		"gold": return C_GOLD
		"green": return Color(0.45, 0.9, 0.5) if mode == Mode.DARK else Color(0.10, 0.55, 0.20)
		"danger": return C_DANGER
		"ink": return C_INK
		"hero": return C_TEXT
	return C_TEXT


static func label(text: String, size := 16, role := "text") -> Label:
	var l := Label.new()
	l.text = text
	var data := {"size": size, "role": "text"}
	if role is String:
		data["role"] = role
	else:
		data["role"] = "fixed"
		data["color"] = role
	_reg(l, "label", data)
	_style_label(l, data)
	return l


static func _style_label(l: Label, data: Dictionary) -> void:
	var size := int(data.get("size", 16))
	var role := str(data.get("role", "text"))
	l.add_theme_font_size_override("font_size", size)
	if role == "fixed":
		l.add_theme_color_override("font_color", data.get("color", C_TEXT))
	else:
		l.add_theme_color_override("font_color", _role_color(role))
	if role == "hero":
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(C_BG, 0.75))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25 if mode == Mode.DARK else 0.06))
		l.add_theme_constant_override("shadow_offset_y", 2)
	if role == "eyebrow":
		l.add_theme_font_override("font", _tracking())
		l.add_theme_color_override("font_color", _role_color(str(l.get_meta("ui_eyebrow_role", "dim"))))


static func eyebrow(text: String, color_role := "dim") -> Label:
	var l := label(text.to_upper(), 11, "eyebrow")
	l.set_meta("ui_eyebrow_role", color_role)
	l.add_theme_color_override("font_color", _role_color(color_role))
	return l


static func title(text: String, size := 30) -> Label:
	var l := label(text, size, "text")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func heading(text: String, size := 28) -> Label:
	return label(text, size, "text")


static func key_value(k: String, v: String, v_role := "text") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var lk := label(k, 14, "sub")
	lk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lv := label(v, 14, v_role)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(lk)
	h.add_child(lv)
	return h


# =====================================================================
# 按钮
# =====================================================================
static func button(text: String, cb: Callable, accent := false, variant := "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if variant == "":
		variant = "primary" if accent else "default"
	var data := {"variant": variant}
	_reg(b, "button", data)
	_style_button(b, data)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func _style_button(b: Button, data: Dictionary) -> void:
	var variant := str(data.get("variant", "default"))
	b.set_meta("ui_variant", variant)
	var height := 44
	var fs := 16
	var sb: StyleBoxFlat
	var sb_h: StyleBoxFlat
	var sb_p: StyleBoxFlat
	match variant:
		"primary":
			sb = flat_style(C_ACCENT, 3, Color.TRANSPARENT, 0, 26, 14)
			sb_h = flat_style(C_ACCENT.lightened(0.12), 3, Color.TRANSPARENT, 0, 26, 14)
			sb_p = flat_style(C_ACCENT.darkened(0.12), 3, Color.TRANSPARENT, 0, 26, 14)
			b.add_theme_color_override("font_color", C_INK)
			b.add_theme_color_override("font_hover_color", C_INK)
			b.add_theme_color_override("font_pressed_color", C_INK)
			height = 54
			fs = 18
		"ghost":
			sb = flat_style(Color.TRANSPARENT, 3, Color.TRANSPARENT, 0, 18, 12)
			sb_h = flat_style(C_HOVER, 3, Color.TRANSPARENT, 0, 18, 12)
			sb_p = flat_style(C_HOVER, 3, Color.TRANSPARENT, 0, 18, 12)
			b.add_theme_color_override("font_color", C_SUB)
			b.add_theme_color_override("font_hover_color", C_TEXT)
			b.add_theme_color_override("font_pressed_color", C_ACCENT)
			height = 40
			fs = 14
		"nav":
			sb = flat_style(Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 14, 10)
			sb.border_color = Color.TRANSPARENT
			sb.border_width_bottom = 2
			sb_h = sb.duplicate()
			sb_h.bg_color = C_HOVER
			sb_h.border_color = C_LINE
			sb_p = sb.duplicate()
			sb_p.bg_color = C_HOVER
			b.add_theme_color_override("font_color", C_SUB)
			b.add_theme_color_override("font_hover_color", C_TEXT)
			b.add_theme_color_override("font_pressed_color", C_ACCENT)
			height = 38
			fs = 14
			if b.has_meta("ui_active") and bool(b.get_meta("ui_active")):
				sb = sb.duplicate()
				sb.bg_color = C_HOVER
				sb.border_color = C_ACCENT
				b.add_theme_color_override("font_color", C_ACCENT)
		"seg":
			sb = flat_style(Color.TRANSPARENT, 2, C_LINE, 1, 12, 8)
			sb_h = flat_style(C_HOVER, 2, C_ACCENT, 1, 12, 8)
			sb_p = flat_style(C_ACCENT, 2, C_ACCENT, 1, 12, 8)
			b.add_theme_color_override("font_color", C_SUB)
			b.add_theme_color_override("font_hover_color", C_TEXT)
			b.add_theme_color_override("font_pressed_color", C_INK)
			b.add_theme_color_override("font_hover_pressed_color", C_INK)
			height = 38
			fs = 14
		"danger":
			sb = flat_style(Color.TRANSPARENT, 3, C_DANGER, 1, 18, 12)
			sb.border_color.a = 0.5
			sb_h = flat_style(Color(C_DANGER, 0.14), 3, C_DANGER, 1, 18, 12)
			sb_p = flat_style(Color(C_DANGER, 0.22), 3, C_DANGER, 1, 18, 12)
			b.add_theme_color_override("font_color", C_DANGER)
			b.add_theme_color_override("font_hover_color", C_DANGER)
			b.add_theme_color_override("font_pressed_color", C_DANGER)
			height = 46
		"list":
			sb = flat_style(Color.TRANSPARENT, 2, Color.TRANSPARENT, 0, 20, 14)
			sb_h = flat_style(C_HOVER, 2, C_LINE, 0, 20, 14)
			sb_p = flat_style(C_HOVER, 2, Color.TRANSPARENT, 0, 20, 14)
			b.add_theme_color_override("font_color", C_TEXT)
			b.add_theme_color_override("font_hover_color", C_TEXT)
			b.add_theme_color_override("font_pressed_color", C_ACCENT)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			height = 52
			fs = 18
			if b.has_meta("ui_active") and bool(b.get_meta("ui_active")):
				sb = sb.duplicate()
				sb.bg_color = C_HOVER
				sb.border_color = C_ACCENT
				sb.border_width_left = 2
				b.add_theme_color_override("font_color", C_ACCENT)
		_:
			sb = flat_style(Color.TRANSPARENT, 3, C_LINE, 1, 20, 12)
			sb_h = flat_style(C_HOVER, 3, C_ACCENT, 1, 20, 12)
			sb_p = flat_style(C_HOVER, 3, C_ACCENT, 1, 20, 12)
			b.add_theme_color_override("font_color", C_TEXT)
			b.add_theme_color_override("font_hover_color", C_ACCENT)
			b.add_theme_color_override("font_pressed_color", C_ACCENT2)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_p)
	if variant == "seg":
		b.add_theme_stylebox_override("disabled", sb)
	var sb_d := sb.duplicate()
	sb_d.bg_color = Color(C_PANEL_ALT, 0.55) if variant != "primary" else Color(C_SUB, 0.18)
	sb_d.border_color = Color(C_LINE, 0.5)
	b.add_theme_stylebox_override("disabled", sb_d)
	b.add_theme_color_override("font_disabled_color", Color(C_SUB, 0.55))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", fs)
	b.custom_minimum_size = Vector2(0, height)


static func set_button_active(b: Button, active: bool) -> void:
	b.set_meta("ui_active", active)
	_style_button(b, {"variant": str(b.get_meta("ui_variant", "nav"))})


static func line_edit(placeholder := "") -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0, 48)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.max_length = 8
	_reg(le, "line_edit", {})
	_style_line_edit(le)
	return le


static func _style_line_edit(le: LineEdit) -> void:
	le.add_theme_stylebox_override("normal", flat_style(C_BG_SOLID, 3, C_LINE, 1, 14, 12))
	le.add_theme_stylebox_override("focus", flat_style(C_BG_SOLID, 3, C_ACCENT, 1, 14, 12))
	le.add_theme_stylebox_override("read_only", flat_style(C_PANEL_ALT, 3, C_LINE, 1, 14, 12))
	le.add_theme_color_override("font_color", C_TEXT)
	le.add_theme_color_override("font_placeholder_color", Color(C_SUB, 0.75))
	le.add_theme_color_override("caret_color", C_ACCENT)
	le.add_theme_color_override("selection_color", Color(C_ACCENT, 0.25))
	le.add_theme_font_size_override("font_size", 20)


static func segmented(options: Array, index: int, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = i == index
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		_reg(b, "button", {"variant": "seg"})
		_style_button(b, {"variant": "seg"})
		b.pressed.connect(_seg_changed.bind(cb, i))
		h.add_child(b)
	return h


static func _seg_changed(cb: Callable, i: int) -> void:
	if cb.is_valid():
		cb.call(i)


# =====================================================================
# 布局小件
# =====================================================================
static func vspace(px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hspace(px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hairline() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 1)
	r.color = C_LINE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reg(r, "line", {})
	return r


static func accent_bar(w := 3.0, h := 0.0) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(w, h)
	r.color = C_ACCENT
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reg(r, "accent_line", {})
	return r


static func fullscreen_dim() -> ColorRect:
	var cr := ColorRect.new()
	cr.color = C_DIM_BACKDROP
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_STOP
	_reg(cr, "dim", {})
	return cr


static func gradient(kind := "page") -> TextureRect:
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reg(tr, "gradient", {"kind": kind})
	_apply_gradient(tr, kind)
	return tr


static func _apply_gradient(tr: TextureRect, kind: String) -> void:
	var grad := Gradient.new()
	var from := Vector2.ZERO
	var to := Vector2(0, 1)
	match kind:
		"page":
			grad.colors = PackedColorArray([BG_TOP, BG_BOTTOM])
		"scrim":
			grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
			grad.colors = PackedColorArray([SCRIM_A, Color(SCRIM_A.r, SCRIM_A.g, SCRIM_A.b, 0.0),
				Color(SCRIM_A.r, SCRIM_A.g, SCRIM_A.b, 0.0)])
			from = Vector2(0, 0)
			to = Vector2(1, 0)
		"scrim_right":
			grad.colors = PackedColorArray([SCRIM_B, SCRIM_A])
			from = Vector2(0, 0)
			to = Vector2(1, 0)
		"top":
			grad.colors = PackedColorArray([Color(BG_TOP, 0.92), Color(BG_TOP, 0.0)])
		"bottom":
			grad.colors = PackedColorArray([Color(BG_BOTTOM, 0.0), Color(BG_BOTTOM, 0.96)])
		"panel_glow":
			grad.colors = PackedColorArray([Color(C_ACCENT, 0.10), Color(C_ACCENT, 0.0)])
		_:
			grad.colors = PackedColorArray([BG_TOP, BG_BOTTOM])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = from
	gtex.fill_to = to
	gtex.width = 256
	gtex.height = 256
	tr.texture = gtex


static func register_tint(node: CanvasItem, role := "logo") -> void:
	_reg(node, "tint", {"role": role})
	_apply_tint(node, role)


static func _apply_tint(node: CanvasItem, _role: String) -> void:
	node.modulate = Color(1, 1, 1, 0.95) if mode == Mode.DARK else Color(0.14, 0.26, 0.36, 0.92)


static func register_redraw(node: CanvasItem) -> void:
	_reg(node, "redraw", {})


static func tag(text: String, role := "dim") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var bar := accent_bar(2, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if role != "accent" and role != "accent2":
		bar.modulate = Color(1, 1, 1, 0.45)
	h.add_child(bar)
	var l := label(text, 11, role)
	l.add_theme_font_override("font", _tracking())
	h.add_child(l)
	return h


static func chip(text: String, role := "sub") -> PanelContainer:
	var p := panel("chip")
	var l := label(text, 12, role)
	p.add_child(l)
	return p


static func stat_tile(kicker: String, value: String, unit := "") -> PanelContainer:
	var p := panel("card")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	p.add_child(col)
	col.add_child(eyebrow(kicker))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var v := label(value, 30, "text")
	row.add_child(v)
	if unit != "":
		var u := label(unit, 12, "dim")
		u.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		u.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(u)
	col.add_child(row)
	return p


static func centered_card(width: float) -> PanelContainer:
	var p := panel("glass")
	p.custom_minimum_size = Vector2(width, 0)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	return p


# =====================================================================
# 全屏模态骨架
# =====================================================================
static func modal_root(host: Control, width := 760.0) -> VBoxContainer:
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(fullscreen_dim())
	var card := panel("modal")
	card.custom_minimum_size = Vector2(width, 0)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	return col


static func modal_header(col: VBoxContainer, kicker: String, heading_text: String, close_cb := Callable()) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(eyebrow(kicker))
	texts.add_child(heading(heading_text, 28))
	row.add_child(texts)
	if close_cb.is_valid():
		var x := button(I18n.t("Close"), close_cb, false, "ghost")
		x.custom_minimum_size = Vector2(78, 40)
		row.add_child(x)
	col.add_child(row)
	col.add_child(hairline())


# =====================================================================
# 注册表刷新
# =====================================================================
static func _reg(node: Object, kind: String, data: Dictionary) -> void:
	_registry.append({"ref": weakref(node), "kind": kind, "data": data})


static func _refresh_registry() -> void:
	var alive: Array[Dictionary] = []
	for e in _registry:
		var node: Object = e["ref"].get_ref()
		if node == null:
			continue
		_apply_entry(node, str(e["kind"]), e["data"])
		alive.append(e)
	_registry = alive


static func _apply_entry(node: Object, kind: String, data: Dictionary) -> void:
	match kind:
		"button":
			if node is Button:
				_style_button(node, data)
		"label":
			if node is Label:
				_style_label(node, data)
		"panel":
			if node is PanelContainer:
				_style_panel(node, str(data.get("variant", "card")))
		"line_edit":
			if node is LineEdit:
				_style_line_edit(node)
		"line":
			if node is ColorRect:
				node.color = C_LINE
		"accent_line":
			if node is ColorRect:
				node.color = C_ACCENT
		"dim":
			if node is ColorRect:
				node.color = C_DIM_BACKDROP
		"gradient":
			if node is TextureRect:
				_apply_gradient(node, str(data.get("kind", "page")))
		"tint":
			if node is CanvasItem:
				_apply_tint(node, str(data.get("role", "logo")))
		"redraw":
			if node is CanvasItem:
				node.queue_redraw()
