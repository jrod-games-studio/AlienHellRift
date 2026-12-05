extends Control


# Called when the node enters the scene tree for the first time.
func _ready():
	preload("res://Scenes/UIScenes/ui_kit.gd").add_bg(self)
	get_tree().paused = false
	var title = get_node("MarginContainer/VBoxContainer/Control/RichTextLabel")
	title.text = Loc.t("Wave %1$s survived", [GameData.wave - 1])
	var line = Label.new()
	line.text = GameData.StoryData.wave_line(GameData.wave)
	line.add_theme_font_size_override("font_size", 30)
	line.add_theme_color_override("font_color", Color(0.95, 0.8, 0.7))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 80
	line.offset_right = -80
	get_node("MarginContainer/VBoxContainer/Control2").add_child(line)


func _on_next_button_pressed():
	if GameData.pending_upgrades > 0:
		get_tree().change_scene_to_file("res://Scenes/UIScenes/LevelUp.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/UIScenes/ItemSelection.tscn")
