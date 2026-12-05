extends TextureRect

var id = ""  # e.g. 1, 2, 3 ...
var level = 1   # weapons only: 1-4
var type = ""  # e.g. item, gun, ...
var icon_texture = null
var data = null
var cost = 0  # cost is also included in data, but here it is more confortable to access
@onready var icon = get_node("CenterContainer/Icon")

# Called when the node enters the scene tree for the first time.
func _ready():
	icon.texture = icon_texture
	if icon_texture != null and icon_texture.get_width() <= 64:
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	refresh_level()

# level badge (bottom-right) + slot colour for weapons
var badge = null
func refresh_level():
	if type != "gun" and type != "melee":
		return
	self_modulate = Color(1, 1, 1).lerp(GameData.WEAPON_LEVEL_COLORS[level - 1], 0.6)
	if badge == null:
		badge = Label.new()
		badge.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
		badge.add_theme_font_size_override("font_size", 30 if custom_minimum_size.x >= 110 else 20)
		badge.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
		badge.add_theme_constant_override("outline_size", 8)
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -70
		badge.offset_top = -44 if custom_minimum_size.x >= 110 else -28
		badge.offset_right = -8 if custom_minimum_size.x >= 110 else -4
		badge.offset_bottom = -4 if custom_minimum_size.x >= 110 else -2
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(badge)
	badge.text = Loc.t("Lv.%1$s", [level])
	badge.add_theme_color_override("font_color", GameData.WEAPON_LEVEL_COLORS[level - 1].lightened(0.1))
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func set_item(id, type, level = 1):
	self.id = id
	self.type = type
	self.level = level
	
	if type == "item":
		self.icon_texture = load("res://Assets/Items/item" + id + ".png")
		self.data = GameData.item_data[id]
	if type == "gun":
		self.icon_texture = load("res://Assets/Weapons/gun" + id + ".png")
		self.data = GameData.gun_data[id]
	if type == "melee":
		self.icon_texture = load("res://Assets/Weapons/melee" + id + ".png")
		self.data = GameData.melee_data[id]
		
	self.cost = int(self.data["cost"])
	if type == "gun" or type == "melee":
		self.cost = GameData.weapon_price(self.data, level)
