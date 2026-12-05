extends Control

# Called when the node enters the scene tree for the first time.
func _ready():
	# deactivate pause, because pause is set to true in game_scene after game is won or lost
	preload("res://Scenes/UIScenes/ui_kit.gd").add_bg(self)
	get_tree().paused = false
	# a new run starts from here: ad-unlocked heroes (VMaschine) are locked again
	GameData.reset_unlocks()
	GameData.reset_game_values()
	_add_title()
	_add_bottom_bar()
	AudioManager.play_music("menu")

func _add_title():
	var font = load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf")
	var title = Label.new()
	title.text = GameData.StoryData.TITLE
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2))
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.05))
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 60
	title.offset_bottom = 190
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	var tag = Label.new()
	tag.text = Loc.t("Fight your way out of the Rift.")
	tag.add_theme_font_override("font", font)
	tag.add_theme_font_size_override("font_size", 32)
	tag.add_theme_color_override("font_color", Color(0.9, 0.75, 0.65))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tag.offset_top = 190
	tag.offset_bottom = 240
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)

func _add_bottom_bar():
	var UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")
	var Popups = preload("res://Scenes/UIScenes/menu_popups.gd")
	if Leaderboard.best > 0:
		var best = UIKit.label(Loc.t("Best score %1$s", [Leaderboard.best]), 30, Color(1.0, 0.9, 0.5))
		best.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		best.offset_left = -300
		best.offset_right = 300
		best.offset_top = -176
		best.offset_bottom = -136
		best.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(best)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -120
	row.offset_bottom = -30
	add_child(row)
	var sfx = UIKit.button("", Vector2(250, 80), 26)
	var music = UIKit.button("", Vector2(250, 80), 26)
	var refresh = func():
		sfx.text = Loc.t("Sound: ON") if AudioManager.sfx_enabled else Loc.t("Sound: OFF")
		music.text = Loc.t("Music: ON") if AudioManager.music_enabled else Loc.t("Music: OFF")
	refresh.call()
	sfx.pressed.connect(func():
		AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
		refresh.call())
	music.pressed.connect(func():
		AudioManager.set_music_enabled(not AudioManager.music_enabled)
		refresh.call())
	row.add_child(sfx)
	row.add_child(music)
	var lb = UIKit.button(Loc.t("Highscores"), Vector2(250, 80), 26)
	lb.pressed.connect(func(): Popups.show_leaderboard(self))
	row.add_child(lb)
	var about = UIKit.button(Loc.t("About / Donate"), Vector2(290, 80), 26)
	about.pressed.connect(func(): Popups.show_about(self))
	row.add_child(about)

func _on_texture_button_pressed():
	if not GameData.intro_seen:
		GameData.intro_seen = true
		GameData.story_mode = "intro"
		get_tree().change_scene_to_file("res://Scenes/UIScenes/StoryScene.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/UIScenes/PlayerSelection.tscn")
