extends TextureButton

var flag_clicked = false
var id = ""
var type = ""
var sprite_texture = null
var weapon_data = null
@onready var background = get_node(".")
@onready var sprite = get_node("MarginContainer/Sprite")

# Called when the node enters the scene tree for the first time.
func _ready():
	sprite.texture = sprite_texture
	if weapon_data.get("pixel", false):
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
	

func init(id, type):
	self.id = str(id)
	self.type = type
	self.sprite_texture = load("res://Assets/Weapons/" + type + str(id) + ".png")
	if type == "gun":
		self.weapon_data = GameData.gun_data[self.id]
	if type == "melee":
		self.weapon_data = GameData.melee_data[self.id]

func _on_pressed():
	flag_clicked = true


func _on_button_down():
	background.self_modulate = Color(0.5, 0.5, 0.5)


func _on_button_up():
	background.self_modulate = Color(1,1,1)
