extends Node
# Headless full-run test: plays waves back to back, shops, fights bosses, reaches the ending.
#   godot --headless --fixed-fps 60 --path . tools/full_run.tscn -- [hero] [start_wave] [wave_seconds] [max_frames]

var hero_id := "1"
var start_wave := 1
var wave_seconds := 6
var max_frames := 60000
var frames := 0
var last_scene := ""
var last_wave := 0
var boss_frames := 0
var clear_frames := 0

func _ready():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0: hero_id = args[0]
	if args.size() > 1: start_wave = int(args[1])
	if args.size() > 2: wave_seconds = int(args[2])
	if args.size() > 3: max_frames = int(args[3])
	call_deferred("_start")

func _start():
	var r = get_tree().root
	get_parent().remove_child(self)
	r.add_child(self)
	GameData.reset_game_values()
	GameData.wave = start_wave
	for w in GameData.wave_data.keys():
		if GameData.EnemyData.boss_for(int(w)) == "":
			GameData.wave_data[w]["time"] = wave_seconds
		else:
			GameData.wave_data[w]["time"] = wave_seconds * 2
	GameData.select_player(hero_id)
	GameData.money = 300
	var item = load("res://Scenes/Items/Item.tscn").instantiate()
	item.set_item("1", "gun")
	GameData.inventory.add_child(item)
	get_tree().change_scene_to_file("res://Scenes/MainScenes/game_scene.tscn")

func _process(_delta):
	frames += 1
	var scene = get_tree().current_scene
	if scene == null:
		return
	var sname = scene.scene_file_path.get_file().get_basename()
	if sname != last_scene:
		last_scene = sname
		print("[run] scene ", sname, " wave ", GameData.wave, " money ", GameData.money, " frame ", frames)
	match sname:
		"game_scene":
			var p = GameData.player
			if p != null and is_instance_valid(p) and p.is_inside_tree():
				p.hp = p.stats["hp_max"]
				var t = frames / 60.0
				if scene.portal == null:
					p.move(Vector2(cos(t), sin(t * 0.7)).normalized(), 1.0)
				# test the powerups + final boss: grab buffs, kill the final boss after a few seconds, walk into the portal
				if frames % 600 == 0:
					p.give_buff(["rage", "haste", "shield"][(frames / 600) % 3])
				if frames % 600 == 0:
					print("[run] w", GameData.wave, " boss=", scene.boss, " valid=", is_instance_valid(scene.boss), " portal=", scene.portal, " enemies=", get_tree().get_nodes_in_group("enemies").size(), " time=", GameData.tmp_time_left)
				# timer over: the wave only ends when every enemy is dead, so the test kills the rest
				if scene.clearing:
					clear_frames += 1
					if clear_frames % 120 == 60:
						for e in scene.enemy_array:
							if is_instance_valid(e) and not e.dead:
								e.on_die()
				else:
					clear_frames = 0
				if scene.portal != null:
					p.move((scene.portal.global_position - p.global_position).normalized(), 1.0)
				elif scene.boss_active and is_instance_valid(scene.boss) and scene.boss.flag_indicator_over and GameData.wave >= GameData.LAST_WAVE:
					boss_frames += 1
					if boss_frames == 200:
						scene.boss.hp = scene.boss.hp_max * 0.4
					if boss_frames == 500:
						scene.boss.hp = 0
		"GameWon":
			if frames % 10 == 0:
				scene._on_next_button_pressed()
		"LevelUp":
			if frames % 10 == 0:
				for b in scene.find_children("*", "Button", true, false):
					b.pressed.emit()
					break
		"ItemSelection":
			if frames % 5 == 0:
				GameData.money += 400
				var shop = scene.shop_list
				for c in shop.get_children():
					if is_instance_valid(c) and not c.disabled:
						scene._on_shop_item_pressed(c)
						break
				scene._update_UI()
				var all_disabled = true
				for c in shop.get_children():
					if not c.disabled:
						all_disabled = false
				if all_disabled or shop.get_child_count() == 0:
					var ws = []
					for it in GameData.inventory.get_children():
						if it.type == "gun" or it.type == "melee":
							ws.append(it.type + it.id + ":L" + str(it.level))
					print("[run] shop done: wave ", GameData.wave, " weapons(", GameData.player.weapon_count(), ") ", ws)
					scene._on_button_next_pressed()
		"StoryScene":
			print("[run] STORY SCENE mode=", GameData.story_mode, " (run complete)")
			get_tree().quit(0)
	if frames >= max_frames:
		print("[run] max frames reached at wave ", GameData.wave)
		get_tree().quit(1)
