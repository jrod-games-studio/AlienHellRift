extends Node
# godot --headless --fixed-fps 60 --path . tools/wall_test.tscn
# Inner walls can be destroyed, the outer border cannot; the hero moves again after a revive.
var frames := 0
var walls0 := 0
func _count():
	var n = 0
	for cy in range(1, 19):
		for cx in range(1, 30):
			if GameData.world.grid[cy * 31 + cx] != 0:
				n += 1
	return n
func _ready():
	call_deferred("_start")
func _start():
	var r = get_tree().root
	get_parent().remove_child(self)
	r.add_child(self)
	GameData.reset_game_values()
	GameData.wave = 3
	GameData.select_player("2")
	var item = load("res://Scenes/Items/Item.tscn").instantiate()
	item.set_item("1", "gun")
	GameData.inventory.add_child(item)
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")
func _process(_d):
	frames += 1
	var scene = get_tree().current_scene
	if scene == null or scene.name != "GameScene":
		return
	GameData.tmp_time_left = max(GameData.tmp_time_left, 5)
	if frames == 150:
		walls0 = _count()
		var w0 = GameData.world
		for cy in range(2, 18):
			for cx in range(2, 29):
				if w0.grid[cy * 31 + cx] != 0 and not w0.blocked_cell(cx + 2, cy) and not w0.blocked_cell(cx + 1, cy):
					GameData.player.global_position = w0.cell_center(cx + 2, cy)
					break
		GameData.game_scene.spawn_time_cnt = -1000.0   # no enemies: weapons must go for the walls
	if frames == 1500:
		print("[wall] inner walls ", walls0, " -> ", _count())
	if frames == 1510 or frames == 1501:
		get_tree().quit(0)
	if frames == 200 and false:
		var w = GameData.world
		var inner = Vector2i(-1, -1)
		for cy in range(2, 18):
			for cx in range(2, 29):
				if w.grid[cy * 31 + cx] != 0 and inner.x < 0:
					inner = Vector2i(cx, cy)
		print("[wall] kind ", w.kind, " inner wall ", inner)
		if inner.x >= 0:
			for i in 40:
				w.hit_wall(inner.x, inner.y, 10.0)
			print("[wall] inner destroyed: ", w.grid[inner.y * 31 + inner.x] == 0, " tile erased: ", scene.wall_tilemap.get_cell_source_id(0, inner) == -1)
		for i in 40:
			w.hit_wall(0, 5, 10.0)
		print("[wall] border intact: ", w.grid[5 * 31 + 0] != 0)
		GameData.player.hp = 0
		GameData.player.on_die()
	if frames == 240:
		scene.game_lost_scene._on_revive_button_pressed()
	if frames == 400:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(300, 300)
		Input.parse_input_event(ev)
	if frames == 1400 and false:
		var jn = scene.get_node("UI/Joystick")
		print("[wall] joystick active after revive: ", jn.flag_is_clicked)
		get_tree().quit(0)
