extends TextureButton

var flag_clicked = false
var item = null
#var item_data = null

var item_node = null
var text_name = null
var text_cost = null
var text_stats = null
const CARD_W = 270
const CARD_H = 372
# compact = the smaller card of the shop grid (ItemSelection): same content, smaller sizes
var compact = false
const SIZES = {
	false: {"w": 270, "h": 372, "name": 26, "name_h": 62, "slot": 112, "item": 0.75, "stats": 18, "coin": 40, "cost": 32},
	true: {"w": 196, "h": 268, "name": 19, "name_h": 46, "slot": 72, "item": 0.48, "stats": 15, "coin": 28, "cost": 24},
}

func _lbl(size, color, align = HORIZONTAL_ALIGNMENT_CENTER):
	var l = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0, 0.04))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_layout():
	# throw away the old scene layout, build a clean centered card
	for c in get_children():
		c.queue_free()
	var z = SIZES[compact]
	custom_minimum_size = Vector2(z["w"], z["h"])
	size = custom_minimum_size
	pivot_offset = custom_minimum_size / 2.0
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10 if compact else 14
	box.offset_right = -10 if compact else -14
	box.offset_top = 8 if compact else 12
	box.offset_bottom = -8 if compact else -12
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	text_name = _lbl(z["name"], Color(1.0, 0.82, 0.5))
	text_name.custom_minimum_size = Vector2(0, z["name_h"])
	text_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(text_name)
	var slot_holder = CenterContainer.new()
	slot_holder.custom_minimum_size = Vector2(0, z["slot"])
	slot_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(slot_holder)
	item_node = Control.new()
	item_node.custom_minimum_size = Vector2(z["slot"], z["slot"])
	item_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_holder.add_child(item_node)
	# rich text so "+" stats can be green and "-" stats red
	text_stats = RichTextLabel.new()
	text_stats.bbcode_enabled = true
	text_stats.fit_content = false
	text_stats.scroll_active = false
	text_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_stats.add_theme_font_size_override("normal_font_size", z["stats"])
	text_stats.add_theme_color_override("default_color", Color(0.93, 0.86, 0.8))
	text_stats.add_theme_color_override("font_outline_color", Color(0.12, 0, 0.04))
	text_stats.add_theme_constant_override("outline_size", 4)
	text_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text_stats)
	var cost_row = HBoxContainer.new()
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.add_theme_constant_override("separation", 8)
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(cost_row)
	var coin = TextureRect.new()
	coin.texture = load("res://Assets/HUD/coin.png")
	coin.custom_minimum_size = Vector2(z["coin"], z["coin"])
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_child(coin)
	text_cost = _lbl(z["cost"], Color(1.0, 0.9, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
	text_cost.autowrap_mode = TextServer.AUTOWRAP_OFF
	cost_row.add_child(text_cost)

# Called when the node enters the scene tree for the first time.
func _ready():
	_build_layout()
	self.item.custom_minimum_size = Vector2(150, 150)
	self.item.scale = Vector2.ONE * SIZES[compact]["item"]
	self.item.position = Vector2.ZERO
	item_node.add_child(self.item)
	refresh()

# re-reads what buying this would do (owning the weapon already turns it into a level-up)
func refresh():
	var it = self.item
	if it.type == "gun" or it.type == "melee":
		var owned = GameData.owned_weapon_level(it.id, it.type)
		var new_level = owned + 1 if owned > 0 else 1
		if owned >= GameData.MAX_WEAPON_LEVEL:
			new_level = GameData.MAX_WEAPON_LEVEL
		it.level = new_level
		it.cost = GameData.weapon_price(it.data, new_level)
		it.refresh_level()
		var tag = ""
		if owned >= GameData.MAX_WEAPON_LEVEL:
			tag = "\n" + Loc.t("(MAX)")
		elif owned > 0:
			tag = "\n" + Loc.t("UPGRADE Lv.%1$s > %2$s", [owned, new_level])
		text_name.text = Loc.t(it.data["name"]) + tag
	else:
		text_name.text = Loc.t(it.data["name"])
	text_cost.text = str(it.cost)
	text_stats.text = _generate_item_description(it)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	modulate = Color(0.5, 0.45, 0.5) if disabled else Color(1, 1, 1)

func _generate_item_description(item):
	var text = ""
	if item.type == "item":
		var item_data = GameData.item_data[item.id]
		for key in item_data.keys():
			if GameData.player.stats.has(key):
				var v = item_data[key]
				if v > 0:
					text += "[color=#5CFF6A]" + GameData.label(key) + ": +" + str(v) + "[/color]\n"
				if v < 0:
					text += "[color=#FF5050]" + GameData.label(key) + ": " + str(v) + "[/color]\n"
		if item_data.get("flavor", "") != "":
			text += Loc.t(item_data["flavor"]).replace("[", "[lb]") + "\n"
	if item.type == "gun" or item.type == "melee":
		var item_data = GameData.gun_data[item.id] if item.type == "gun" else GameData.melee_data[item.id]
		for key in GameData.WEAPON_DISPLAY_KEYS:
			if item_data.has(key) and item_data[key] != 0 and not (key == "pellets" and item_data[key] == 1):
				var v = item_data[key]
				if key == "damage":
					v = snapped(float(v) * GameData.WEAPON_LEVEL_DMG[item.level - 1], 0.1)
				if key == "attack_speed":
					v = snapped(float(v) * GameData.WEAPON_LEVEL_INTERVAL[item.level - 1], 0.01)
				if key == "range":
					v = float(v) + GameData.WEAPON_LEVEL_RANGE[item.level - 1]
				text += GameData.weapon_label(key) + ": " + GameData.fmt(v) + "\n"
	return "[center]" + text + "[/center]"

func set_item(item):
	self.item = item
	
func _on_pressed():
	print("shop pressed")
	flag_clicked = true


func _on_button_down():
	self.scale = Vector2(0.8, 0.8)


func _on_button_up():
	self.scale = Vector2(1, 1)
