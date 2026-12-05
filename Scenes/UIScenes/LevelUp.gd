extends Control
# Level-up screen: every level upgrades the hero's super power. Pick one of its stats.

var font = preload("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf")
var slot_tex = preload("res://Assets/UI/slot.png")

func _ready():
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = Color(0.09, 0.03, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	preload("res://Scenes/UIScenes/ui_kit.gd").add_bg(self)
	var info = GameData.hero_power()

	_label(Loc.t("LEVEL UP!  Lvl.%1$s   (%2$s picks left)", [GameData.level, GameData.pending_upgrades]) if GameData.pending_upgrades != 1 else Loc.t("LEVEL UP!  Lvl.%1$s   (1 pick left)", [GameData.level]), 50, Color(1.0, 0.85, 0.3), 40, 120)
	_label(Loc.t("%1$s  -  power level %2$s", [Loc.t(info["name"]), GameData.power_level()]), 34, Color(1.0, 0.6, 0.45), 120, 170)
	_label(Loc.t(info["desc"]), 24, Color(0.85, 0.7, 0.65), 170, 250, 120)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_top = 270
	row.offset_bottom = -90
	row.offset_left = 30
	row.offset_right = -30
	add_child(row)
	var choices = GameData.roll_upgrade_choices()
	if choices.is_empty():
		# everything maxed: nothing left to pick
		GameData.pending_upgrades = 0
		get_tree().change_scene_to_file("res://Scenes/UIScenes/ItemSelection.tscn")
		return
	for c in choices:
		row.add_child(_card(c))

func _label(text, size, color, top, bottom, margin = 20):
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = top
	l.offset_bottom = bottom
	l.offset_left = margin
	l.offset_right = -margin
	add_child(l)

func _card(c):
	var up = c["up"]
	var b = Button.new()
	b.custom_minimum_size = Vector2(265, 330)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb = StyleBoxTexture.new()
	sb.texture = slot_tex
	sb.texture_margin_left = 16
	sb.texture_margin_right = 16
	sb.texture_margin_top = 16
	sb.texture_margin_bottom = 16
	for n in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(n, sb)
	var icon_path = "res://Assets/Stats/" + up["icon"] + ".png"
	if ResourceLoader.exists(icon_path):
		var icon = TextureRect.new()
		icon.texture = load(icon_path)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		icon.offset_top = 14
		icon.offset_left = -44
		icon.offset_right = 44
		icon.offset_bottom = 90
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
	var cur = GameData.PowerData.format_value(up, c["cur"])
	var nxt = GameData.PowerData.format_value(up, c["next"])
	var l = Label.new()
	l.text = Loc.t(up["label"]) + "\n\n" + cur + "\n>  " + nxt + "\n\n" + str(c["picks"]) + " / " + str(GameData.PowerData.MAX_PICKS)
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 25)
	l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_bottom = -22
	l.offset_left = 10
	l.offset_right = -10
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(func(): _pick(c))
	return b

func _pick(choice):
	GameData.take_upgrade(choice)
	AudioManager.play("buy")
	if GameData.pending_upgrades > 0:
		get_tree().change_scene_to_file("res://Scenes/UIScenes/LevelUp.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/UIScenes/ItemSelection.tscn")
