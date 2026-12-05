extends TextureButton

var flag_clicked = false
var id = ""
var sprite_texture = null
@onready var background = get_node(".")
@onready var sprite = get_node("Sprite")

# Called when the node enters the scene tree for the first time.
func _ready():
	sprite.texture = sprite_texture
	sprite.material = GameData.Dress.material(id)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# the big heroes also look big here (donjimbo tallest, voozaah the bulkiest)
	sprite.pivot_offset = Vector2(custom_minimum_size.x * 0.5, 85) if custom_minimum_size.x > 0 else Vector2(80, 85)
	sprite.scale = Vector2.ONE * (float(GameData.player_scale(id)) / 2.0)
	set_locked(not GameData.hero_unlocked(id))

# locked heroes show as a dark silhouette with a padlock until they are unlocked
var lock_label = null

func set_locked(locked):
	sprite.self_modulate = Color(0.08, 0.05, 0.1) if locked else Color(1, 1, 1)
	if locked and lock_label == null:
		lock_label = Label.new()
		lock_label.text = Loc.t("LOCKED")
		lock_label.add_theme_font_size_override("font_size", 26)
		lock_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.3))
		lock_label.add_theme_color_override("font_outline_color", Color(0.15, 0.0, 0.05))
		lock_label.add_theme_constant_override("outline_size", 6)
		lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock_label.offset_left = -80
		lock_label.offset_right = 80
		lock_label.offset_top = -16
		lock_label.offset_bottom = 16
		lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lock_label)
	if lock_label != null:
		lock_label.visible = locked


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
	#if not flag_clicked:
	#	background.self_modulate = Color(1,1,1)

func init(id):
	self.id = str(id)
	self.sprite_texture = GameData.hero_portrait(str(id))

func _on_pressed():
	flag_clicked = true


func _on_button_down():
	background.self_modulate = Color(0.5, 0.5, 0.5)


func _on_button_up():
	background.self_modulate = Color(1,1,1)
