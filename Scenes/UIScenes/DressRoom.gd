extends Control
# Dress room: recolour hair / outfit / pants and add a chest symbol, head item and face item (some of them silly).

const UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")
const Dress = preload("res://Singletons/dress.gd")

var hero_id = "1"
var preview = null
var rows = {}     # key -> HBox / HFlow with the option buttons

func _ready():
	UIKit.add_bg(self)
	hero_id = Dress.current_id
	var hero = GameData.player_data[hero_id]
	var title = UIKit.label(Loc.t("Dress room") + "  -  " + hero["name"], 44, Color(1.0, 0.55, 0.35))
	title.add_theme_constant_override("outline_size", 8)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 14
	title.offset_bottom = 74
	add_child(title)
	# preview
	var frame = NinePatchRect.new()
	frame.texture = load("res://Assets/UI/panel.png")
	for m in ["left", "right", "top", "bottom"]:
		frame.set("patch_margin_" + m, 24)
	frame.position = Vector2(30, 90)
	frame.size = Vector2(380, 520)
	add_child(frame)
	preview = AnimatedSprite2D.new()
	preview.position = Vector2(220, 350)
	preview.scale = Vector2(5.2, 5.2)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(preview)
	var rows_box = VBoxContainer.new()
	rows_box.position = Vector2(440, 84)
	rows_box.size = Vector2(740, 600)
	rows_box.add_theme_constant_override("separation", 6)
	add_child(rows_box)
	_add_swatch_row(rows_box, "hair", Loc.n("Hair"), Dress.HAIR_COLORS)
	_add_swatch_row(rows_box, "top", Loc.n("Outfit"), Dress.CLOTH_COLORS)
	_add_swatch_row(rows_box, "pants", Loc.n("Pants"), Dress.CLOTH_COLORS)
	_add_chest_row(rows_box)
	_add_icon_row(rows_box, "head", Loc.n("Head item"), Dress.HEAD_NAMES)
	_add_icon_row(rows_box, "face", Loc.n("Face item"), Dress.FACE_NAMES)
	var bottom = HBoxContainer.new()
	bottom.position = Vector2(30, 690)
	bottom.size = Vector2(1140, 90)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 24)
	add_child(bottom)
	var b_rand = UIKit.button(Loc.t("Surprise me"), Vector2(280, 80), 28)
	b_rand.pressed.connect(func(): Dress.randomize_choice(hero_id); _refresh())
	bottom.add_child(b_rand)
	var b_reset = UIKit.button(Loc.t("Reset"), Vector2(220, 80), 28)
	b_reset.pressed.connect(func(): Dress.reset(hero_id); _refresh())
	bottom.add_child(b_reset)
	var b_done = UIKit.button(Loc.t("Done"), Vector2(280, 80), 32)
	b_done.pressed.connect(_on_done)
	bottom.add_child(b_done)
	_refresh()

func _on_done():
	Dress.returning = true
	get_tree().change_scene_to_file("res://Scenes/UIScenes/PlayerSelection.tscn")

func _row_label(parent, text):
	var l = UIKit.label(Loc.t(text), 22, Color(1.0, 0.85, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
	parent.add_child(l)

func _add_swatch_row(parent, key, text, colors):
	_row_label(parent, text)
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	parent.add_child(flow)
	rows[key] = flow
	for i in range(colors.size() + 1):
		var b = Button.new()
		b.custom_minimum_size = Vector2(52, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("value", i)
		b.set_meta("color", colors[i - 1] if i > 0 else Color(0.3, 0.3, 0.34))
		if i == 0:
			b.text = Loc.t("orig")
			b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_on_pick.bind(key, i))
		flow.add_child(b)

func _add_icon_row(parent, key, text, names):
	_row_label(parent, text)
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	parent.add_child(flow)
	rows[key] = flow
	for i in range(names.size() + 1):
		var b = Button.new()
		b.custom_minimum_size = Vector2(60, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("value", i)
		b.set_meta("color", Color(0.16, 0.07, 0.14))
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if i == 0:
			b.text = Loc.t("none")
			b.add_theme_font_size_override("font_size", 14)
		else:
			b.icon = load("res://Assets/Dress/" + key + "_" + str(i) + ".png")
			b.expand_icon = true
			b.tooltip_text = Loc.t(names[i - 1])
		b.pressed.connect(_on_pick.bind(key, i))
		flow.add_child(b)

func _add_chest_row(parent):
	_row_label(parent, Loc.n("T-shirt symbol"))
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	parent.add_child(flow)
	rows["chest"] = flow
	var default_file = int(Dress.DEFAULT_CHEST.get(hero_id, 0))
	var entries = [[0, Loc.t("orig")]]
	if default_file > 0:
		entries.append([1, Loc.t("none")])
	for k in range(1, Dress.CHEST_NAMES.size() + 1):
		if k != default_file:
			entries.append([k + 1, ""])
	for e in entries:
		var b = Button.new()
		b.custom_minimum_size = Vector2(60, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("value", e[0])
		b.set_meta("color", Color(0.16, 0.07, 0.14))
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if e[1] != "":
			b.text = e[1]
			b.add_theme_font_size_override("font_size", 14)
		else:
			b.icon = load("res://Assets/Dress/chest_" + str(e[0] - 1) + ".png")
			b.expand_icon = true
			b.tooltip_text = Loc.t(Dress.CHEST_NAMES[e[0] - 2])
		b.pressed.connect(_on_pick.bind("chest", e[0]))
		flow.add_child(b)

func _on_pick(key, value):
	Dress.set_choice(hero_id, key, value)
	AudioManager.play("click", -6.0)
	_refresh()

func _style(color, selected):
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(5 if selected else 2)
	sb.border_color = Color(1.0, 0.88, 0.35) if selected else Color(0.1, 0.03, 0.08)
	return sb

func _refresh():
	var c = Dress.get_choice(hero_id)
	for key in rows.keys():
		for b in rows[key].get_children():
			var sel = int(b.get_meta("value")) == int(c[key])
			var sb = _style(b.get_meta("color"), sel)
			for st in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(st, sb)
	preview.sprite_frames = Dress.frames(hero_id)
	preview.material = Dress.material(hero_id)
	preview.play("idle")
