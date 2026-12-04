extends Node
# godot --headless --fixed-fps 60 --path . tools/stress_test.tscn
# 110 enemies + 130 coins + 4 rapid-fire guns; prints the average wall time per frame.
var frames := 0
var t0 := 0
func _ready():
	call_deferred("_start")
func _start():
	var r = get_tree().root
	get_parent().remove_child(self)
	r.add_child(self)
	GameData.reset_game_values()
	GameData.wave = 8
	GameData.select_player("4")
	for spec in [["2", "gun"], ["5", "gun"], ["6", "gun"], ["3", "gun"]]:
		var it = load("res://Scenes/Items/Item.tscn").instantiate()
		it.set_item(spec[0], spec[1])
		GameData.inventory.add_child(it)
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")
func _process(_d):
	frames += 1
	var scene = get_tree().current_scene
	if scene == null or scene.name != "GameScene":
		return
	GameData.tmp_time_left = max(GameData.tmp_time_left, 5)
	var p = GameData.player
	if p != null and is_instance_valid(p) and p.is_inside_tree():
		p.hp = p.stats["hp_max"]
		p.move(Vector2(cos(frames / 60.0), sin(frames / 90.0)).normalized(), 1.0)
	if frames == 150:
		for i in 110:
			scene.spawn_enemy(str(1 + i % 8), p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(150, 700), true)
		for i in 130:
			var c = load("res://Scenes/Collectibles/coin.tscn").instantiate()
			c.position = p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(200, 900)
			scene.get_node("Collectibles").add_child(c)
		t0 = Time.get_ticks_msec()
	if frames == 150 + 600:
		var ms = float(Time.get_ticks_msec() - t0) / 600.0
		print("[stress] avg ms/frame: ", snapped(ms, 0.01), "  enemies ", get_tree().get_nodes_in_group("enemies").size(), " coins ", get_tree().get_nodes_in_group("coins").size())
		get_tree().quit(0)
