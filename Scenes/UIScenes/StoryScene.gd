extends Control
# Story pages (intro / ending / defeat).  The whole UI is built in code.
# GameData.story_mode decides which text is shown and where we go afterwards.

var pages = []
var page = 0
var chars = 0.0
var label = null
var hint = null
var next_scene = "res://Scenes/UIScenes/PlayerSelection.tscn"
var font = preload("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf")

func _ready():
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg = ColorRect.new()
	bg.color = Color(0.07, 0.02, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	preload("res://Scenes/UIScenes/ui_kit.gd").add_bg(self)

	var title = Label.new()
	title.text = GameData.StoryData.TITLE
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2))
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.05))
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 30
	title.offset_bottom = 120
	add_child(title)

	label = Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.8))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 120
	label.offset_right = -120
	label.offset_top = 130
	label.offset_bottom = -240
	add_child(label)

	hint = Label.new()
	hint.text = Loc.t("tap to continue")
	hint.add_theme_font_override("font", font)
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(0.6, 0.45, 0.4))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -50
	hint.offset_bottom = -10
	add_child(hint)

	if GameData.story_mode == "ending" or GameData.story_mode == "defeat":
		var won = GameData.story_mode == "ending"
		GameData.submit_score(won)
		var sl = Label.new()
		sl.text = Loc.t("Final score %1$s   rank #%2$s", [GameData.score, Leaderboard.rank_of(GameData.score)])
		sl.add_theme_font_override("font", font)
		sl.add_theme_font_size_override("font_size", 34)
		sl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
		sl.add_theme_color_override("font_outline_color", Color(0.2, 0, 0.05))
		sl.add_theme_constant_override("outline_size", 6)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		sl.offset_top = 125
		sl.offset_bottom = 170
		add_child(sl)
	match GameData.story_mode:
		"ending":
			pages = [GameData.StoryData.ending_for(GameData.player_id)]
			next_scene = "res://Scenes/UIScenes/MainMenu.tscn"
			_add_portraits([GameData.player_id], 6)
		"defeat":
			pages = [Loc.t(GameData.StoryData.DEFEAT)]
			next_scene = "res://Scenes/UIScenes/MainMenu.tscn"
		_:
			pages = GameData.StoryData.INTRO.map(func(p): return Loc.t(p))
			next_scene = "res://Scenes/UIScenes/PlayerSelection.tscn"
			_add_portraits(["4", "3", "1", "2"], 3)   # same order as the hero selection
			var skip = Button.new()
			skip.text = Loc.t("Skip")
			skip.add_theme_font_override("font", font)
			skip.add_theme_font_size_override("font_size", 28)
			skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			skip.offset_left = -150
			skip.offset_top = 20
			skip.offset_right = -20
			skip.offset_bottom = 70
			skip.pressed.connect(_finish)
			add_child(skip)
	_show_page()

func _add_portraits(ids, scale_factor):
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -64 * scale_factor - 40
	row.offset_bottom = -40
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for id in ids:
		var tr = TextureRect.new()
		tr.texture = GameData.hero_portrait(id)
		tr.material = GameData.Dress.material(str(id))
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.custom_minimum_size = Vector2(64, 64) * scale_factor
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tr)

func _show_page():
	label.text = pages[page]
	chars = 0.0
	label.visible_characters = 0

func _process(delta):
	if label != null and label.visible_characters >= 0:
		chars += delta * 55.0
		label.visible_characters = int(chars)
		if chars >= label.get_total_character_count():
			label.visible_characters = -1

func _input(event):
	var pressed = false
	if event is InputEventMouseButton and event.pressed:
		pressed = true
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = true
	if not pressed:
		return
	if label.visible_characters >= 0:
		label.visible_characters = -1     # first tap: show the full page
		return
	page += 1
	if page >= pages.size():
		_finish()
	else:
		_show_page()

func _finish():
	get_tree().change_scene_to_file(next_scene)
