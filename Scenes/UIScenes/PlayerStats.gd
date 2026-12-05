extends Control
# Stats overlay of the shop. Built in code: a CanvasLayer dim that always covers the whole screen, a framed panel with the
# tabs "Primary" (all hero stats) and "Secondary" (derived values: what the stats actually do), and one shop-style box per stat.

const UIKit = preload("res://Scenes/UIScenes/ui_kit.gd")

var layer = null
var grid = null
var tab_primary = null
var tab_secondary = null
var showing_primary = true

func _ready():
	# throw away the old scene layout
	for c in get_children():
		c.queue_free()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	layer.visible = false

func _build():
	layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var pop = UIKit.popup(layer, Loc.t("Stats"), Vector2(1000, 740))
	var box = pop["box"]
	var tabs = HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 18)
	box.add_child(tabs)
	tab_primary = UIKit.button(Loc.t("Primary"), Vector2(260, 64), 28)
	tab_primary.pressed.connect(func(): _select(true))
	UIKit.add_highlight(tab_primary)
	tabs.add_child(tab_primary)
	tab_secondary = UIKit.button(Loc.t("Secondary"), Vector2(260, 64), 28)
	tab_secondary.pressed.connect(func(): _select(false))
	UIKit.add_highlight(tab_secondary)
	tabs.add_child(tab_secondary)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var close_btn = UIKit.button(Loc.t("Back"), Vector2(260, 66), 28)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close)
	box.add_child(close_btn)

func open():
	layer.visible = true
	_select(showing_primary)

func close():
	layer.visible = false

func _select(primary):
	showing_primary = primary
	UIKit.select_slot(tab_primary.get_parent(), tab_primary if primary else tab_secondary)
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	if GameData.player == null or not is_instance_valid(GameData.player):
		return
	if primary:
		var stats = GameData.player.stats
		for key in stats.keys():
			_entry(key, GameData.label(key), float(stats[key]), "", true)
	else:
		for e in _secondary_entries():
			_entry(e[0], e[1], e[2], e[3], e[4])

# derived values: what the primary stats actually result in (all caps of the game rules included)
func _secondary_entries():
	var p = GameData.player
	var s = p.stats
	var a = clamp(float(s["attack_speed"]), -100.0, 100.0)
	var interval = 1.0 - 0.5 * a / 100.0 if a > 0 else 1.0 - 0.25 * a / 100.0
	var fire_rate = (1.0 / max(0.05, interval) - 1.0) * 100.0
	var weapons = p.weapon_count()
	return [
		["armor", Loc.n("Damage reduction"), snapped(clamp(float(s["armor"]), -50.0, 80.0), 0.1), "%", true],
		["dodge", Loc.n("Dodge chance"), snapped(min(float(s["dodge"]), 60.0), 0.1), "%", true],
		["speed", Loc.n("Move speed"), snapped(float(p.speed), 1.0), " px/s", false],
		["attack_speed", Loc.n("Fire rate"), snapped(fire_rate, 0.1), "%", true],
		["crit_chance", Loc.n("Crit chance"), snapped(clamp(float(s["crit_chance"]), 0.0, 100.0), 0.1), "%", true],
		["range_collectible", Loc.n("Pickup radius"), 138.0 + float(s["range_collectible"]), " px", false],
		["hp_regeneration", Loc.n("Regeneration"), float(s["hp_regeneration"]), " HP/s", true],
		["harvesting", Loc.n("Next wave bonus"), float(s["harvesting"]), Loc.n(" coins+xp"), true],
		["engineering", Loc.n("Weapons carried"), float(weapons), " / " + str(p.NUM_WEAPON_SLOTS), false],
		["hp_max", Loc.n("Free revives"), float(GameData.revives_left), " / " + str(GameData.FREE_REVIVES), false],
	]

func _entry(key, text, value, suffix, colored):
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 72)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UIKit._box(UIKit.SLOT_TEX, 14))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var path = "res://Assets/Stats/" + key + ".png"
	if ResourceLoader.exists(path):
		icon.texture = load(path)
	row.add_child(icon)
	var name_l = UIKit.label(Loc.t(text), 24, Color(0.96, 0.88, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_l.clip_text = true
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_l)
	var col = Color(1, 1, 1)
	var txt = GameData.fmt(value)
	if colored and value > 0:
		col = Color(0.36, 1.0, 0.42)
		txt = "+" + txt
	elif colored and value < 0:
		col = Color(1.0, 0.31, 0.31)
	var val_l = UIKit.label(txt + Loc.t(suffix), 26, col, HORIZONTAL_ALIGNMENT_RIGHT)
	val_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	val_l.custom_minimum_size = Vector2(150, 0)
	val_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	val_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(val_l)
	grid.add_child(card)
