extends Control


# Called when the node enters the scene tree for the first time.
var score_label = null

func _ready():
	preload("res://Scenes/UIScenes/ui_kit.gd").add_bg(self)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func show_window():
	if score_label == null:
		score_label = Label.new()
		score_label.add_theme_font_size_override("font_size", 40)
		score_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
		score_label.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
		score_label.add_theme_constant_override("outline_size", 8)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		score_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		score_label.offset_left = -300
		score_label.offset_right = 300
		score_label.offset_top = 200
		score_label.offset_bottom = 250
		add_child(score_label)
	score_label.text = Loc.t("Score %1$s   (best %2$s)", [GameData.score, max(Leaderboard.best, GameData.score)])
	#GameData.player.remove_from_scene()
	# TODO:
	# GameData.player.set_pre_death()
	_update_revive_label()
	self.show()

# TODO(ads): call the rewarded-ad plugin here and only grant the revive when the ad was completed.
func _watch_ad_then(on_done):
	# Rewarded ad via the GodotAdMob plugin (Singletons/Ads.gd); without the
	# plugin the revive is granted immediately, as before.
	Ads.show_rewarded(on_done)

func _update_revive_label():
	var l = get_node_or_null("MarginContainer/VBoxContainer/Control2/ReviveButton/Label")
	if l == null:
		return
	var txt = Loc.t("Revive (%1$s free)", [GameData.revives_left]) if GameData.revives_left > 0 else Loc.t("Revive (watch ad)")
	if l is RichTextLabel:
		l.bbcode_enabled = true
		l.offset_left = -230
		l.offset_right = 230
		l.add_theme_font_size_override("normal_font_size", 40)
		l.text = "[center]" + txt + "[/center]"
	else:
		l.add_theme_font_size_override("font_size", 40)
		l.text = txt

var reviving = false

func _on_revive_button_pressed():
	if reviving:
		return
	if GameData.revives_left > 0:
		reviving = true
		await _fly_heart()
		GameData.revives_left -= 1
		_do_revive()
		reviving = false
	else:
		_watch_ad_then(_do_revive)

# the heart from the HUD flies over the screen to the revive button, then the hero comes back
func _fly_heart():
	var gs = GameData.game_scene
	var idx = GameData.revives_left - 1
	var hud_heart = null
	if gs != null and idx >= 0 and idx < gs.heart_nodes.size():
		hud_heart = gs.heart_nodes[idx]
	var fly = TextureRect.new()
	fly.texture = load("res://Assets/HUD/heart.png")
	fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fly.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fly.size = Vector2(50, 50)
	fly.pivot_offset = Vector2(25, 25)
	fly.z_index = 100
	var start = Vector2(1000, 60)
	if hud_heart != null:
		start = hud_heart.global_position
		hud_heart.texture = load("res://Assets/HUD/heart_empty.png")
	add_child(fly)
	fly.global_position = start
	var btn = get_node_or_null("MarginContainer/VBoxContainer/Control2/ReviveButton")
	var target = get_viewport_rect().size * 0.5 - Vector2(25, 25)
	if btn != null:
		target = btn.global_position + btn.size * 0.5 - Vector2(25, 25)
	AudioManager.play("heal", -2.0)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(fly, "global_position", target, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fly, "scale", Vector2(3.2, 3.2), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	var tw2 = create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(fly, "scale", Vector2(5.5, 5.5), 0.25)
	tw2.tween_property(fly, "modulate:a", 0.0, 0.25)
	await tw2.finished
	fly.queue_free()

func _do_revive():
	GameData.game_scene.update_hearts()
	GameData.delete_player() # delete player and re-create it, in order to prevent error that enemy applies damage from previews scene ("STATE RETENTION")
	GameData.create_player()
	GameData.player.revive()
	self.hide()
	
	

func _on_exit_button_pressed():
	GameData.submit_score(false)
	GameData.story_mode = "defeat"
	get_tree().change_scene_to_file("res://Scenes/UIScenes/StoryScene.tscn")
