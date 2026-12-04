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
	sprite.pivot_offset = Vector2(80, 85)
	sprite.scale = Vector2.ONE * (float(GameData.player_scale(id)) / 2.0)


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
