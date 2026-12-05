extends Control

const UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")
var player_id = "1"
var selected = false
var button_next = null
var button_dress = null
var text_stats = null
var info_frame = null
var player_list = null
var button_unlock = null
var unlock_status = ""

func _ready():
	UIKit.add_bg(self)
	var ui = UIKit.selector_screen(self, Loc.t("Choose your hero"), 170)
	player_list = ui["row"]
	# five heroes side by side without scrolling
	player_list.get_parent().custom_minimum_size.x = 5 * 160 + 4 * 14 + 20
	text_stats = ui["info"]
	info_frame = ui["info_frame"]
	button_dress = UIKit.button(Loc.t("Dress room"), Vector2(300, 84), 30)
	button_dress.pressed.connect(_on_dress_pressed)
	button_dress.visible = false
	ui["bottom"].add_child(button_dress)
	button_next = UIKit.button(Loc.t("Next"), Vector2(300, 84), 34)
	button_next.pressed.connect(_on_button_next_pressed)
	button_next.visible = false
	ui["bottom"].add_child(button_next)
	button_unlock = UIKit.button(Loc.t("Unlock (watch ad)"), Vector2(380, 84), 30)
	button_unlock.pressed.connect(_on_unlock_pressed)
	button_unlock.visible = false
	ui["bottom"].add_child(button_unlock)
	_fill_player_list()
	# coming back from the dress room: keep the hero selected
	if GameData.Dress.current_id != "" and GameData.player_data.has(GameData.Dress.current_id) and GameData.Dress.returning:
		GameData.Dress.returning = false
		for ch in player_list.get_children():
			if ch.id == GameData.Dress.current_id:
				_on_player_pressed(ch.id)

func _process(_delta):
	for ch in player_list.get_children():
		if is_instance_valid(ch) and ch.flag_clicked:
			ch.flag_clicked = false
			_on_player_pressed(ch.id)

func _on_player_pressed(index):
	player_id = str(index)
	selected = true
	unlock_status = ""
	var unlocked = GameData.hero_unlocked(player_id)
	button_next.visible = unlocked
	button_dress.visible = unlocked
	button_unlock.visible = not unlocked
	for ch in player_list.get_children():
		if ch.id == player_id:
			UIKit.select_slot(player_list, ch)
	_set_text_stats()
	AudioManager.play("click", -6.0)

# locked hero: a rewarded ad unlocks it for good (no free unlock when no ad can be shown)
func _on_unlock_pressed():
	button_unlock.disabled = true
	Ads.show_rewarded(_on_unlocked, false, _on_unlock_failed)

func _on_unlocked():
	GameData.unlock_hero(player_id)
	button_unlock.disabled = false
	AudioManager.play("levelup")
	for ch in player_list.get_children():
		if ch.id == player_id:
			ch.set_locked(false)
	_on_player_pressed(player_id)

func _on_unlock_failed():
	button_unlock.disabled = false
	unlock_status = Loc.t("No ad available right now. Please try again in a moment.")
	AudioManager.play("denied")
	_set_text_stats()

func _on_dress_pressed():
	GameData.Dress.current_id = player_id
	get_tree().change_scene_to_file("res://Scenes/UIScenes/DressRoom.tscn")

func _on_button_next_pressed():
	GameData.select_player(player_id)
	get_tree().change_scene_to_file("res://Scenes/UIScenes/WeaponSelection.tscn")

func _set_text_stats():
	var hero = GameData.player_data[player_id]
	var parts = []
	for p in GameData.player_data["base"].keys():
		if hero.has(p) and hero[p] != 0:
			var v = hero[p]
			var col = "#7fe08a" if v > 0 else "#ff7a6a"
			parts.append("[color=" + col + "]" + GameData.label(p) + ((" +" if v > 0 else " ") + str(v)) + "[/color]")
	var power = GameData.PowerData.POWERS.get(player_id, null)
	var txt = "[center][font_size=44][color=#ff7a50]" + hero["name"] + "[/color][/font_size]  [color=#e8c8a8]" + Loc.t(hero["title"]) + "[/color]\n"
	txt += "[color=#f5e0cc]" + Loc.t(hero["bio"]) + "[/color]\n"
	txt += "[color=#ffd66b]" + Loc.t(hero["perk"]) + "[/color]\n"
	txt += "   ".join(parts)
	if power != null:
		txt += "\n[color=#7fd8ff]" + Loc.t("Super power: %1$s", [Loc.t(power["name"])]) + "[/color] - [color=#cfe8f5]" + Loc.t(power["desc"]) + "[/color]"
	if not GameData.hero_unlocked(player_id):
		txt += "\n[color=#ffb04a]" + Loc.t("Locked - watch an ad to play %1$s in this run.", [hero["name"]]) + "[/color]"
	if unlock_status != "":
		txt += "\n[color=#ff7a6a]" + unlock_status + "[/color]"
	text_stats.text = txt + "[/center]"
	info_frame.visible = true

func _fill_player_list():
	# order: voozaah, donjimbo, estrag0n, jrxd, vmaschine (locked until an ad was watched)
	for id in [4, 3, 1, 2, 5]:
		var sel = load("res://Scenes/Players/player_selector.tscn").instantiate()
		sel.init(id)
		sel.custom_minimum_size = Vector2(160, 170)
		UIKit.pass_touch(sel)
		player_list.add_child(sel)
		UIKit.add_highlight(sel)
