extends Camera2D

@export var tilemap: TileMap


# Called when the node enters the scene tree for the first time.
func _ready():

	#var mapRect = map_node.get_node("Map1")#tilemap.get_used_rect()
	#var tileSize = tilemap.cell_quadrant_size
	#var worldSizePixels = mapRect.size * tileSize
	limit_right = 1960 #worldSizePixels.x
	limit_bottom = 1280 #worldSizePixels.y


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
