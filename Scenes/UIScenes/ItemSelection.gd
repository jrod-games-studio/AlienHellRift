extends Control
# Shop between the waves.
#   left : the hero (animated, dressed), his primary stats as bars, owned weapons and items
#   right: the offers as a scrollable grid of cards, "Go" button below
# Buying flies the item to the hero (or the weapon into its slot); then the bars grow / shrink,
# numbers pop and the hero sparkles. The "Stats" button still shows every stat as numbers.

const UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")
const StatBars = preload("res://Scenes/UIScenes/stat_bars.gd")
const ITEM_SCENE = preload("res://Scenes/Items/Item.tscn")
const SHOP_ITEM_SCENE = preload("res://Scenes/Items/ShopItem.tscn")
const ShopCard = preload("res://Scenes/Items/ShopItem.gd")
const LEFT_W = 548
const WEAPON_SLOT = 62
const ITEM_SLOT = 50

var shop_list = null        # GridContainer with the ShopItem cards (also used by tools/full_run.gd)
var bars = null
var weapons_row = null
var items_grid = null
var text_money = null
var button_play = null
var hero_sprite = null
var hero_holder = null
var fx_layer = null
var weapon_slots = {}       # "gun3" -> slot node (fly target)
var left_panel = null
@onready var player_stats = get_node("SlotPlayerStats/PlayerStats")


func _ready():
	UIKit.add_bg(self)
	get_tree().paused = false
	get_node("M1").queue_free()             # the old scene layout; everything is built below
	_build()
	_fill_shop()
	_fill_inventory()
	bars.set_values(StatBars.compute())
	_update_UI()
	move_child(get_node("SlotPlayerStats"), -1)     # the stats popup stays on top
	_relayout()
	get_viewport().size_changed.connect(_relayout)


# wide phone screens (the game stretches to the full width): longer stat bars on the left and as many
# shop columns as fit on the right, so both halves stay filled
func _relayout():
	var w = get_viewport_rect().size.x
	var lw = clamp(w * 0.42, LEFT_W, 760.0)
	left_panel.custom_minimum_size.x = lw
	var right_w = w - lw - 14 * 3 - 32
	shop_list.columns = max(3, int((right_w + 10) / (ShopCard.SIZES[true]["w"] + 10)))


func _process(_delta):
	# test if any shop item got clicked
	for c in shop_list.get_children():
		if is_instance_valid(c) and c.flag_clicked:
			c.flag_clicked = false
			_on_shop_item_pressed(c)


# ---------------------------------------------------------------- layout --
func _panel(min_w = 0):
	var p = PanelContainer.new()
	var sb = UIKit._box(UIKit.PANEL_TEX, 24)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.x = min_w
	return p


func _small_label(text, size = 20, color = Color(1.0, 0.75, 0.45)):
	var l = UIKit.label(text, size, color, HORIZONTAL_ALIGNMENT_LEFT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build():
	# top bar: stats button left, money right
	var stats_btn = UIKit.icon_button(load("res://Assets/UI/button_square.png"), load("res://Assets/UI/button_square_pressed.png"), Loc.t("Stats"))
	stats_btn.position = Vector2(18, 14)
	stats_btn.pressed.connect(_on_button_player_stats_pressed)
	add_child(stats_btn)
	var money_row = HBoxContainer.new()
	money_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	money_row.offset_left = -300
	money_row.offset_right = -24
	money_row.offset_top = 14
	money_row.offset_bottom = 80
	money_row.alignment = BoxContainer.ALIGNMENT_END
	money_row.add_theme_constant_override("separation", 10)
	add_child(money_row)
	var coin = TextureRect.new()
	coin.texture = load("res://Assets/HUD/coin.png")
	coin.custom_minimum_size = Vector2(56, 56)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	money_row.add_child(coin)
	text_money = UIKit.label("0", 44, Color(1.0, 0.92, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
	text_money.autowrap_mode = TextServer.AUTOWRAP_OFF
	text_money.custom_minimum_size = Vector2(150, 0)
	text_money.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money_row.add_child(text_money)

	var main = HBoxContainer.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.offset_left = 14
	main.offset_right = -14
	main.offset_top = 92
	main.offset_bottom = -10
	main.add_theme_constant_override("separation", 14)
	add_child(main)

	# ---- left: hero, bars, inventory
	var left = _panel(LEFT_W)
	left_panel = left
	main.add_child(left)
	var lv = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	left.add_child(lv)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	lv.add_child(top)
	var hero_box = VBoxContainer.new()
	hero_box.custom_minimum_size = Vector2(140, 0)
	top.add_child(hero_box)
	var hero = GameData.player_data[str(GameData.player_id)]
	var hn = UIKit.label(hero["name"], 26, Color(1.0, 0.55, 0.35))
	hero_box.add_child(hn)
	hero_holder = Control.new()
	hero_holder.custom_minimum_size = Vector2(140, 230)
	hero_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_box.add_child(hero_holder)
	hero_sprite = AnimatedSprite2D.new()
	hero_sprite.sprite_frames = GameData.hero_frames(GameData.player_id)
	hero_sprite.material = GameData.Dress.material(str(GameData.player_id))
	hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var hs = 3.0 * float(GameData.player_scale(GameData.player_id)) / 2.0
	hero_sprite.scale = Vector2(hs, hs)
	hero_sprite.position = Vector2(70, 120)
	hero_holder.add_child(hero_sprite)
	hero_sprite.play("idle")
	bars = Control.new()
	bars.set_script(StatBars)
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(bars)
	lv.add_child(_small_label(Loc.t("Weapons")))
	weapons_row = HBoxContainer.new()
	weapons_row.add_theme_constant_override("separation", 6)
	lv.add_child(weapons_row)
	lv.add_child(_small_label(Loc.t("Items")))
	var items_scroll = ScrollContainer.new()
	items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items_scroll.custom_minimum_size = Vector2(0, ITEM_SLOT + 6)
	lv.add_child(items_scroll)
	items_grid = GridContainer.new()
	items_grid.columns = 9
	items_grid.add_theme_constant_override("h_separation", 6)
	items_grid.add_theme_constant_override("v_separation", 6)
	items_scroll.add_child(items_grid)

	# ---- right: offers + go
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	main.add_child(right)
	var shop_panel = _panel()
	shop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(shop_panel)
	var shop_scroll = ScrollContainer.new()
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_panel.add_child(shop_scroll)
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_scroll.add_child(center)
	shop_list = GridContainer.new()
	shop_list.columns = 3
	shop_list.add_theme_constant_override("h_separation", 10)
	shop_list.add_theme_constant_override("v_separation", 10)
	center.add_child(shop_list)
	button_play = UIKit.button(Loc.t("Go (Wave %1$s)", [GameData.wave]), Vector2(420, 86), 36)
	button_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button_play.pressed.connect(_on_button_next_pressed)
	right.add_child(button_play)

	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)


func _on_button_next_pressed():
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")


func _update_UI():
	_enable_or_disable_shop_items()
	text_money.text = str(GameData.money)


# ------------------------------------------------------------------ shop --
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
			item_list.append(_card(str(offer["id"]), kind, int(offer["level"])))
	for i in range(6):
		item_list.append(_card(str(GameData.pick_shop_id("item")), "item", 1))
	for c in item_list:
		shop_list.add_child(c)
		(func(): UIKit.pass_touch(c)).call_deferred()     # a finger drag on a card scrolls the grid


func _card(id, kind, level):
	var card = SHOP_ITEM_SCENE.instantiate()
	card.compact = true
	var it = ITEM_SCENE.instantiate()
	it.set_item(id, kind, level)
	card.set_item(it)
	return card


func _enable_or_disable_shop_items():
	for shop_item in shop_list.get_children():
		if not is_instance_valid(shop_item) or shop_item.is_queued_for_deletion():
			continue
		# Weapons: owned -> level-up (needs level < max), not owned -> needs a free slot
		if shop_item.item.type == "gun" or shop_item.item.type == "melee":
			shop_item.refresh()
			var owned = GameData.owned_weapon_level(shop_item.item.id, shop_item.item.type)
			var allowed = owned < GameData.MAX_WEAPON_LEVEL if owned > 0 else not GameData.player.is_weapon_inventory_full()
			shop_item.disabled = not (allowed and shop_item.item.cost <= GameData.money)
		if shop_item.item.type == "item":
			shop_item.disabled = shop_item.item.cost > GameData.money


func _on_shop_item_pressed(shop_item):
	var it = shop_item.item
	var tex = it.icon_texture
	var kind = it.type
	var id = it.id
	var from = shop_item.get_global_rect().get_center()
	if shop_item.item_node != null:
		from = shop_item.item_node.get_global_rect().get_center()
	_buy_item(shop_item)
	_move_item_to_player_inventory(shop_item)
	_update_UI()
	var target = _hero_center()
	if kind != "item" and weapon_slots.has(kind + id):
		target = weapon_slots[kind + id].get_global_rect().get_center()
	_fly(tex, from, target, func(): _arrived(kind, id))


func _buy_item(shop_item):
	GameData.money -= shop_item.item.cost
	AudioManager.play("buy")


func _add_item_to_player(id, type, level = 1):
	if type == "item" or type == "gun" or type == "melee":
		var new_item = ITEM_SCENE.instantiate()
		new_item.set_item(id, type, level)
		GameData.player.add_item(new_item)


func _move_item_to_player_inventory(shop_item):
	_add_item_to_player(shop_item.item.id, shop_item.item.type, shop_item.item.level)
	_fill_inventory()
	shop_list.remove_child(shop_item)
	shop_item.queue_free()


# ------------------------------------------------------------- inventory --
func _fill_inventory():
	for c in weapons_row.get_children() + items_grid.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	weapon_slots.clear()
	var n_weapons = 0
	for it in GameData.inventory.get_children():
		if not is_instance_valid(it):
			continue
		if it.type == "gun" or it.type == "melee":
			var w = _inv_item(it.id, it.type, it.level, WEAPON_SLOT)
			weapons_row.add_child(w)
			weapon_slots[it.type + it.id] = w
			n_weapons += 1
	for i in range(n_weapons, GameData.player.NUM_WEAPON_SLOTS):
		var empty = TextureRect.new()
		empty.texture = UIKit.SLOT_TEX
		empty.custom_minimum_size = Vector2(WEAPON_SLOT, WEAPON_SLOT)
		empty.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		empty.stretch_mode = TextureRect.STRETCH_SCALE
		empty.modulate = Color(1, 1, 1, 0.35)
		weapons_row.add_child(empty)
	for it in GameData.inventory.get_children():
		if is_instance_valid(it) and it.type == "item":
			items_grid.add_child(_inv_item(it.id, it.type, 1, ITEM_SLOT))


func _inv_item(id, type, level, px):
	var n = ITEM_SCENE.instantiate()
	n.custom_minimum_size = Vector2(px, px)
	n.scale = Vector2.ONE
	n.set_item(id, type, level)
	n.tooltip_text = Loc.t(n.data["name"]) + ("  " + Loc.t("Lv.%1$s", [level]) if type != "item" else "")
	return n


# ------------------------------------------------------------- animation --
func _hero_center():
	return hero_holder.get_global_rect().get_center()


# the bought icon flies in an arc to its target
func _fly(tex, from, to, on_done):
	var icon = TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size = Vector2(64, 64)
	icon.pivot_offset = icon.size / 2.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(icon)
	var ctrl = (from + to) * 0.5 + Vector2(0, -180)
	var move = func(t):
		var p = from * (1.0 - t) * (1.0 - t) + ctrl * 2.0 * (1.0 - t) * t + to * t * t
		icon.global_position = p - icon.size / 2.0
		icon.scale = Vector2.ONE * lerp(1.25, 0.6, t)
		icon.rotation = sin(t * PI) * 0.6
	move.call(0.0)
	var tw = icon.create_tween()
	tw.tween_method(move, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		icon.queue_free()
		on_done.call())


func _arrived(kind, id):
	if kind == "item":
		var changes = bars.animate_to(StatBars.compute())
		AudioManager.play("powerup", -4.0)
		_sparkle(_hero_center(), Color(1.0, 0.85, 0.4))
		for k in changes:
			_sparkle(bars.row_center(k), StatBars.COL_PLUS if changes[k] > 0 else StatBars.COL_MINUS, 5, 26.0)
		var tw = hero_sprite.create_tween()
		var s = hero_sprite.scale
		hero_sprite.modulate = Color(1.6, 1.5, 1.2)
		tw.tween_property(hero_sprite, "scale", s * 1.12, 0.08)
		tw.tween_property(hero_sprite, "scale", s, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(hero_sprite, "modulate", Color(1, 1, 1), 0.35)
	else:
		AudioManager.play("levelup", -8.0)
		var slot = weapon_slots.get(kind + id)
		if slot != null and is_instance_valid(slot):
			_sparkle(slot.get_global_rect().get_center(), GameData.WEAPON_LEVEL_COLORS[clamp(int(slot.level) - 1, 0, 3)])
			slot.pivot_offset = slot.size / 2.0
			var tw = slot.create_tween()
			tw.tween_property(slot, "scale", Vector2.ONE * 1.25, 0.08)
			tw.tween_property(slot, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sparkle(pos, color, count = 12, dist = 70.0):
	for i in range(count):
		var g = TextureRect.new()
		g.texture = Fx.glow_texture()
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.size = Vector2(22, 22)
		g.modulate = color
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.global_position = pos - g.size / 2.0
		fx_layer.add_child(g)
		var dir = Vector2.from_angle(randf() * TAU) * randf_range(dist * 0.5, dist)
		var tw = g.create_tween()
		tw.tween_property(g, "global_position", g.global_position + dir, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(g, "modulate:a", 0.0, 0.5).set_delay(0.15)
		tw.tween_callback(g.queue_free)


func _on_button_player_stats_pressed():
	# (re)apply all items and (re)calculate all stats to display up2date values
	GameData.player.apply_items()
	player_stats.open()
