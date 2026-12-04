extends Node
# godot --headless --fixed-fps 60 --path . tools/revive_test.tscn
# Kills the hero in a crowd, presses revive and prints how far the nearest enemy is.
var frames := 0
func _ready():
	call_deferred("_start")
func _start():
	var r = get_tree().root
	get_parent().remove_child(self)
	r.add_child(self)
	GameData.reset_game_values()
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
	if frames == 400:
		for i in 25:
			scene.spawn_enemy("1", GameData.player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(60, 300), true)
		GameData.player.hp = 0
		GameData.player.on_die()
	if frames == 440:
		print("[revive] lost flag ", GameData.flag_game_lost, " score ", GameData.score)
		scene.game_lost_scene._on_revive_button_pressed()
	if frames == 570:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(300, 300)
		Input.parse_input_event(ev)
	if frames == 580:
		var jn = scene.get_node("UI/Joystick")
		print("[revive] joystick clicked ", jn.flag_is_clicked, " visible ", jn.visible, " lost ", GameData.flag_game_lost)
	if frames == 600:
		var p = GameData.player
		var nearest = INF
		for e in get_tree().get_nodes_in_group("enemies"):
			nearest = min(nearest, e.global_position.distance_to(p.global_position))
		print("[revive] player at ", p.global_position, " nearest enemy ", snapped(nearest, 1.0), " in tree ", p.is_inside_tree())
		get_tree().quit(0)
