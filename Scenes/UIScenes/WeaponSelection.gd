extends Control

const UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")
var weapon = null
var button_next = null
var text_stats = null
var info_frame = null
var weapon_list = null
const SLOT_W = 124

func _ready():
	UIKit.add_bg(self)
	var ui = UIKit.selector_screen(self, Loc.t("Choose your first weapon"), 170)
	weapon_list = ui["row"]
	text_stats = ui["info"]
	info_frame = ui["info_frame"]
	button_next = UIKit.button(Loc.t("Start"), Vector2(300, 84), 34)
	button_next.pressed.connect(_on_button_next_pressed)
	button_next.visible = false
	ui["bottom"].add_child(button_next)
	_fill_weapon_list()
	# all starter weapons side by side: slimmer slots and a frame as wide as the screen allows,
	# so nothing has to be scrolled (and if it ever does, a finger drag on the slots scrolls)
	var n = weapon_list.get_child_count()
	weapon_list.add_theme_constant_override("separation", 10)
	weapon_list.custom_minimum_size.x = 0
	weapon_list.get_parent().custom_minimum_size.x = min(n * SLOT_W + (n - 1) * 10 + 20, 1100)

func _process(_delta):
	for ch in weapon_list.get_children():
		if is_instance_valid(ch) and ch.flag_clicked:
			ch.flag_clicked = false
			_on_weapon_pressed(ch)

func _on_weapon_pressed(w):
	weapon = w
	button_next.visible = true
	UIKit.select_slot(weapon_list, w)
	_set_text_stats(w)
	AudioManager.play("click", -6.0)

func _on_button_next_pressed():
	_add_weapon_to_inventory()
	# straight into the first wave: the shop opens after every cleared wave
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")

func _add_weapon_to_inventory():
	var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
	new_item.set_item(weapon.id, weapon.type)
	GameData.inventory.add_child(new_item)

func _set_text_stats(w):
	var weapon_data = w.weapon_data
	var parts = []
	for p in GameData.WEAPON_DISPLAY_KEYS:
		if weapon_data.has(p) and weapon_data[p] != 0 and not (p == "pellets" and weapon_data[p] == 1):
			parts.append("[color=#ffd66b]" + GameData.weapon_label(p) + "[/color] " + GameData.fmt(weapon_data[p]))
	var txt = "[center][font_size=44][color=#ff7a50]" + Loc.t(weapon_data["name"]) + "[/color][/font_size]\n"
	if weapon_data.has("desc"):
		txt += "[color=#f5e0cc]" + Loc.t(str(weapon_data["desc"])) + "[/color]\n"
	txt += "\n"
	for i in range(parts.size()):
		txt += parts[i] + ("\n" if i % 3 == 2 and i < parts.size() - 1 else "     ")
	text_stats.text = txt + "[/center]"
	info_frame.visible = true

func _fill_weapon_list():
	# starter weapons are the tier 1 ones; the rest has to be found in the shop
	for id in GameData.gun_data.keys():
		if GameData.gun_data[id]["tier"] == 1:
			_add_selector(id, "gun")
	for id in GameData.melee_data.keys():
		if GameData.melee_data[id]["tier"] == 1:
			_add_selector(id, "melee")

func _add_selector(id, kind):
	var sel = load("res://Scenes/Weapons/weapon_selector.tscn").instantiate()
	sel.init(id, kind)
	sel.ignore_texture_size = true
	sel.custom_minimum_size = Vector2(SLOT_W, SLOT_W)    # square like the slot frame, so the highlight fits
	sel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIKit.pass_touch(sel)
	weapon_list.add_child(sel)
	UIKit.add_highlight(sel)
