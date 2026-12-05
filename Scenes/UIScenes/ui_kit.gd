extends RefCounted
# Small helpers so every menu looks the same (pixel font comes from the project theme).

const BUTTON_TEX = preload("res://Assets/UI/button.png")
const BUTTON_PRESSED_TEX = preload("res://Assets/UI/button_pressed.png")
const PANEL_TEX = preload("res://Assets/UI/panel.png")
const BUTTON_S_TEX = preload("res://Assets/UI/button_s.png")
const BUTTON_S_PRESSED_TEX = preload("res://Assets/UI/button_s_pressed.png")
const SLOT_TEX = preload("res://Assets/UI/slot.png")

static func _box(tex, margin = 20):
	var sb = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	return sb

static func _cap_box(tex, h = 80.0):
	# capsule button: full round caps (40 px) left/right, only a thin stretchable band in the middle
	var sb = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 40
	sb.texture_margin_right = 40
	# top + bottom border must not be taller than the button, else the 9-slice overlaps (artefacts)
	var mv = min(34, int(h / 2.0) - 1)
	sb.texture_margin_top = mv
	sb.texture_margin_bottom = mv
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	# own small padding, otherwise the 34 px texture margins would force every button to >= 96 px height
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

static func button(text, size = Vector2(260, 72), font_size = 30):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.85, 0.6))
	b.add_theme_color_override("font_outline_color", Color(0.2, 0.0, 0.05))
	b.add_theme_constant_override("outline_size", 5)
	var normal = _cap_box(BUTTON_S_TEX, size.y)
	var pressed = _cap_box(BUTTON_S_PRESSED_TEX, size.y)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", normal)
	return b

# square icon button drawn at its final pixel size (never stretched)
static func icon_button(normal_tex, pressed_tex, tooltip = ""):
	var b = TextureButton.new()
	b.texture_normal = normal_tex
	b.texture_pressed = pressed_tex
	b.texture_hover = normal_tex
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.tooltip_text = tooltip
	return b

static func label(text, size = 28, color = Color(0.96, 0.88, 0.8), align = HORIZONTAL_ALIGNMENT_CENTER):
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.0, 0.04))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

# full screen dimmed overlay with a centred panel; returns {root, box (VBoxContainer), close}
static func popup(parent, title, panel_size = Vector2(900, 640)):
	var root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(PANEL_TEX, 24))
	panel.custom_minimum_size = panel_size
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x / 2
	panel.offset_right = panel_size.x / 2
	panel.offset_top = -panel_size.y / 2
	panel.offset_bottom = panel_size.y / 2
	root.add_child(panel)
	var m = MarginContainer.new()
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 36)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 24)
	panel.add_child(m)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	m.add_child(box)
	box.add_child(label(title, 46, Color(1.0, 0.45, 0.3)))
	parent.add_child(root)
	return {"root": root, "box": box}

const MENU_BG = preload("res://Assets/UI/menu_bg.png")

# dark alien / bionic backdrop right above the flat ColorRect that every menu scene has
static func add_bg(root):
	var cr = null
	for ch in root.get_children():
		if ch is ColorRect:
			cr = ch
			break
	var tr = TextureRect.new()
	tr.texture = MENU_BG
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(tr)
	root.move_child(tr, (cr.get_index() + 1) if cr != null else 0)

# gold highlight frame on a selectable slot (hidden until select_slot() picks it)
# lets a finger drag that starts on a slot scroll the ScrollContainer around it (taps still press it)
static func pass_touch(ctrl):
	ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for c in ctrl.get_children():
		if c is Control:
			pass_touch(c)

static func add_highlight(btn):
	var hl = Panel.new()
	hl.name = "Hl"
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.84, 0.36, 0.14)
	sb.border_color = Color(1.0, 0.86, 0.38)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(8)
	hl.add_theme_stylebox_override("panel", sb)
	hl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hl.visible = false
	btn.add_child(hl)

static func select_slot(row, chosen):
	for ch in row.get_children():
		var hl = ch.get_node_or_null("Hl")
		if hl != null:
			hl.visible = (ch == chosen)
		ch.self_modulate = Color(1.25, 1.1, 0.8) if ch == chosen else Color(1, 1, 1)

# Shared layout of the hero / weapon selection screens: title, a narrow framed scroll row, an info box that only
# appears once something is selected, and a button row. Returns the nodes the screen scripts need.
static func selector_screen(root, title, slot_h = 170):
	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 14)
	root.add_child(vb)
	var t = label(title, 46, Color(1.0, 0.55, 0.35))
	t.add_theme_constant_override("outline_size", 8)
	t.custom_minimum_size = Vector2(0, 90)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var center = CenterContainer.new()
	vb.add_child(center)
	var frame = PanelContainer.new()
	var sbp = StyleBoxTexture.new()
	sbp.texture = PANEL_TEX
	sbp.texture_margin_left = 24; sbp.texture_margin_right = 24; sbp.texture_margin_top = 24; sbp.texture_margin_bottom = 24
	sbp.content_margin_left = 20; sbp.content_margin_right = 20; sbp.content_margin_top = 16; sbp.content_margin_bottom = 16
	frame.add_theme_stylebox_override("panel", sbp)
	center.add_child(frame)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, slot_h + 30)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(740, slot_h + 24)
	scroll.add_child(row)
	var info_center = CenterContainer.new()
	info_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(info_center)
	var info_frame = PanelContainer.new()
	var sbi = sbp.duplicate()
	info_frame.add_theme_stylebox_override("panel", sbi)
	info_frame.custom_minimum_size = Vector2(920, 300)
	info_frame.visible = false
	info_center.add_child(info_frame)
	var info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = false
	info.scroll_active = false
	info.custom_minimum_size = Vector2(860, 270)
	info.add_theme_font_size_override("normal_font_size", 24)
	info.add_theme_font_size_override("bold_font_size", 26)
	info.add_theme_font_size_override("italics_font_size", 26)
	info_frame.add_child(info)
	var bottom = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 30)
	bottom.custom_minimum_size = Vector2(0, 110)
	vb.add_child(bottom)
	return {"row": row, "info": info, "info_frame": info_frame, "bottom": bottom}
