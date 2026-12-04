extends Node
# Headless smoke test. Run from the project folder with:
#   godot --headless --fixed-fps 60 --path . tools/smoke_test.tscn -- [hero_id] [weapon_id] [weapon_type]
# It picks a hero, adds a starting weapon, loads the game scene, plays a few
# seconds with a fake joystick and prints any script errors Godot reports.

var hero_id := "1"
var weapon_id := "1"
var weapon_type := "gun"
var frames := 0
var max_frames := 1800

func _ready():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0: hero_id = args[0]
	if args.size() > 1: weapon_id = args[1]
	if args.size() > 2: weapon_type = args[2]
	if args.size() > 3: max_frames = int(args[3])
	print("[smoke] hero=", hero_id, " weapon=", weapon_type, weapon_id)
	call_deferred("_start")

func _start():
	# live on the root so we survive scene changes
	var r = get_tree().root
	get_parent().remove_child(self)
	r.add_child(self)
	GameData.reset_game_values()
	GameData.select_player(hero_id)
	var item = load("res://Scenes/Items/Item.tscn").instantiate()
	item.set_item(weapon_id, weapon_type)
	GameData.inventory.add_child(item)
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")

func _process(_delta):
	frames += 1
	var scene = get_tree().current_scene
	if scene != null and scene.name == "GameScene":
		var p = GameData.player
		if p != null and is_instance_valid(p) and p.is_inside_tree():
			p.hp = p.stats["hp_max"]
			var t = frames / 60.0
			p.move(Vector2(cos(t), sin(t * 0.7)).normalized(), 1.0)
	# in a real game scene the wave timer would end the test early, keep it running
	if scene != null and scene.name == "GameScene":
		GameData.tmp_time_left = max(GameData.tmp_time_left, 5)
	if frames >= max_frames:
		print("[smoke] finished ", frames, " frames; enemies alive: ", get_tree().get_nodes_in_group("enemies").size(),
			" kills: ", GameData.tmp_killed_enemies, " coins: ", GameData.tmp_collected_coins)
		get_tree().quit(0)
