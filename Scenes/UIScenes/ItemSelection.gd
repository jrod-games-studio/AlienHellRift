extends Control


@onready var shop_list = get_node("M1/VBoxContainer/Middle/BG/MarginContainer/ScrollContainer/shop") 
@onready var inv_list = get_node("M1/VBoxContainer/Bottom/HBoxContainer/inventory/ScrollContainer2/inventory")
@onready var text_money = get_node("M1/VBoxContainer/Top/HBoxContainer/Money/HBoxContainer/C2/text")
@onready var button_play = get_node("M1/VBoxContainer/Bottom/HBoxContainer/Button/ButtonNext")
@onready var player_stats = get_node("SlotPlayerStats/PlayerStats")

# Called when the node enters the scene tree for the first time.
func _ready():
	preload("res://Scenes/UIScenes/ui_kit.gd").add_bg(self)
	get_tree().paused = false
	_init_UI()
	
	
	
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):

	# test if any shop item got clicked
	for i in range(shop_list.get_child_count()):
		if is_instance_valid(shop_list.get_child(i)):
			if shop_list.get_child(i).flag_clicked:
				shop_list.get_child(i).flag_clicked = false
				_on_shop_item_pressed(shop_list.get_child(i))
			


func _on_button_next_pressed():	
	# switch to the next scene
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")

func _style_lists():
	# shop: one horizontally scrolling row, only as wide as its cards
	shop_list.custom_minimum_size = Vector2(0, 0)
	shop_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	shop_list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	get_node("M1/VBoxContainer/Top").custom_minimum_size = Vector2(0, 84)
	shop_list.add_theme_constant_override("h_separation", 14)
	var shop_scroll = shop_list.get_parent()
	var shop_margin = shop_scroll.get_parent()
	for side in ["left", "right"]:
		shop_margin.add_theme_constant_override("margin_" + side, 24)
	shop_scroll.clip_contents = true
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	shop_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# inventory: grid of compact slots, scrolls vertically (weapons first, then items)
	inv_list.custom_minimum_size = Vector2(0, 0)
	inv_list.columns = 5
	inv_list.add_theme_constant_override("h_separation", 8)
	inv_list.add_theme_constant_override("v_separation", 8)
	inv_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	inv_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var inv_scroll = inv_list.get_parent()
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	inv_scroll.offset_left = 18
	inv_scroll.offset_right = -14
	inv_scroll.offset_top = 14
	inv_scroll.offset_bottom = -14
	var bottom = get_node("M1/VBoxContainer/Bottom")
	bottom.custom_minimum_size = Vector2(0, 222)

func _init_UI():
	_style_lists()
	_fill_shop()
	_fill_inventory()
	_update_UI()
	button_play.get_node("Label").text = Loc.t("Go (Wave %1$s)", [GameData.wave])
	

func _update_UI():
	_enable_or_disable_shop_items()
	text_money.text = str(GameData.money)

func _fill_shop():
	
	var item_list = [] 
	
	# weapons: 3 guns + 3 melee slots. Only offers that add a weapon (free slot) or level one up.
	var taken = []
	for kind in ["gun", "melee"]:
		for i in range(3):
			var offer = GameData.pick_weapon_offer(kind, taken)
			if offer.is_empty():
				continue
			taken.append(kind + str(offer["id"]))
			var new_shop_item = load("res://Scenes/Items/ShopItem.tscn").instantiate()
			var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
			new_item.set_item(str(offer["id"]), kind, int(offer["level"]))
			new_shop_item.set_item(new_item)
			item_list.append(new_shop_item)
	
	# load all items
	var num_items = 6
	var num_different_items = len(GameData.item_data.keys())
	for i in range(1, num_items+1):
		var idx = GameData.pick_shop_id("item")
		var new_shop_item = load("res://Scenes/Items/ShopItem.tscn").instantiate()
		var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
		new_item.set_item(str(idx), "item")
		new_shop_item.set_item(new_item)
		item_list.append(new_shop_item)
		
	# add items to shop
	for shop_item in item_list:
		shop_list.add_child(shop_item)

func _on_shop_item_pressed(shop_item):
	_buy_item(shop_item)
	_move_item_to_player_inventory(shop_item)
	_update_UI()

func _buy_item(shop_item):
	GameData.money -= shop_item.item.cost
	AudioManager.play("buy")
	
func _fill_inventory():
	_reset_inventory()
	for i in range(GameData.inventory.get_child_count()):
		if is_instance_valid(GameData.inventory.get_child(i)):
			var item = GameData.inventory.get_child(i)
			_add_item_to_inventory(item.id, item.type, item.level)
	
func _enable_or_disable_shop_items():

	# for all items in the shop
	var num_children = shop_list.get_child_count()
	for i in range(num_children):
		var shop_item = shop_list.get_child(i) 
		
		# Weapons: owned -> level-up (needs level < max), not owned -> needs a free slot
		if shop_item.item.type == "gun" or shop_item.item.type == "melee":
			shop_item.refresh()
			var owned = GameData.owned_weapon_level(shop_item.item.id, shop_item.item.type)
			var allowed = false
			if owned > 0:
				allowed = owned < GameData.MAX_WEAPON_LEVEL
			else:
				allowed = not GameData.player.is_weapon_inventory_full()
			shop_item.disabled = not (allowed and shop_item.item.cost <= GameData.money)
				
		# Items:
		# check if enough money
		if shop_item.item.type == "item":
			if shop_item.item.cost <= GameData.money:
				shop_item.disabled = false
			else:
				shop_item.disabled = true
				
func _add_item_to_inventory(id, type, level = 1):
	# item has to be created new, can't reuse the item in shop_item.item for some reason
	var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
	new_item.custom_minimum_size = Vector2(92, 92)
	new_item.scale = Vector2.ONE
	new_item.set_item(id, type, level)
	new_item.tooltip_text = Loc.t(new_item.data["name"]) + ("  " + Loc.t("Lv.%1$s", [level]) if type != "item" else "")
	inv_list.add_child(new_item)
	
func _reset_inventory():
	# Assuming 'inv_list' is the reference to your GridContainer
	var num_children = inv_list.get_child_count()
	# Loop through and remove each child
	for i in range(num_children):
		var child = inv_list.get_child(0)  # Get the first child
		inv_list.remove_child(child)
		child.queue_free()  # Optionally free the memory occupied by each child
		
func _add_item_to_player(id, type, level = 1):

	if type == "item" or type == "gun" or type == "melee":
		var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
		new_item.set_item(id, type, level)
		GameData.player.add_item(new_item)
	
func _move_item_to_player_inventory(shop_item):
	# add to inventory
	#_add_item_to_inventory(shop_item.item.id, shop_item.item.type)
	
	# to player
	_add_item_to_player(shop_item.item.id, shop_item.item.type, shop_item.item.level)
	
	# update inventory
	_fill_inventory()
	
	# remove from shop
	shop_list.remove_child(shop_item)


func _on_button_player_stats_pressed():
	# (re)apply all items and (re)calculate all stats to display up2date values
	GameData.player.apply_items()
	# show the panel
	player_stats.open()
