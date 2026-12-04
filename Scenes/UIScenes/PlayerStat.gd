extends Control

var stats = null
var key = null
@onready var icon_node = get_node("TextureButton/MarginContainer/HBoxContainer/Control/Icon")
@onready var name_node = get_node("TextureButton/MarginContainer/HBoxContainer/Control2/Name")
@onready var value_node = get_node("TextureButton/MarginContainer/HBoxContainer/Control3/Aligner/Value")

# Called when the node enters the scene tree for the first time.
func _ready():
	_set_text()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
	
	
func set_stat(stats, key):
	self.stats = stats
	self.key = key
	
func _set_text():
	
	#ToDo
	if ResourceLoader.exists("res://Assets/Stats/" + key + ".png"):
		icon_node.texture = load("res://Assets/Stats/" + key + ".png")
		icon_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	if stats[key] > 0:
		name_node.push_color("green")
		name_node.add_text(GameData.label(key) + ":")
		value_node.push_color("green")
		value_node.add_text("+" + str(stats[key]))
	if stats[key] < 0:
		name_node.push_color("red")
		name_node.add_text(GameData.label(key) + ":")
		value_node.push_color("red")
		value_node.add_text(str(stats[key]))
	if stats[key] == 0:
		name_node.push_color("white")
		name_node.add_text(GameData.label(key) + ":")
		value_node.push_color("white")
		value_node.add_text("" + str(stats[key]))
	


func _on_texture_button_button_down():
	pass # Replace with function body.
