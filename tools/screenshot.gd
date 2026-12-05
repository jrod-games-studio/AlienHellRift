extends Node
# Renders a scene for a few frames and saves a PNG (needs a display, e.g. xvfb-run).
#   xvfb-run -a godot --rendering-driver opengl3 --path . tools/screenshot.tscn -- <scene> <out.png> [hero] [frames] [mode]
# scene: main_menu | story_intro | story_ending | player_selection | weapon_selection | shop | game | game_boss | won
var scene_key := "game"
var out := "/tmp/shot.png"
var hero := "1"
var wait_frames := 90
var mode := ""
var wave_arg := 0
var frames := 0
var started := false

func _ready():
	var a = OS.get_cmdline_user_args()
	if a.size() > 0: scene_key = a[0]
	if a.size() > 1: out = a[1]
	if a.size() > 2: hero = a[2]
	if a.size() > 3: wait_frames = int(a[3])
	if a.size() > 4: mode = a[4]
	if a.size() > 5: wave_arg = int(a[5])
	call_deferred("_start")

func _start():
	var r = get_tree().root
	get_parent().remove_child(self)
	r.add_child(self)
	GameData.reset_game_values()
	if mode.begins_with("kind:"):
		load("res://Singletons/map_gen.gd").force_kind = mode.split(":")[1].split(" ")[0]
	GameData.select_player(hero)
	if wave_arg > 0:
		GameData.wave = wave_arg
	var path = ""
	match scene_key:
		"main_menu": path = "res://Scenes/UIScenes/MainMenu.tscn"
		"story_intro":
			GameData.story_mode = "intro"
			path = "res://Scenes/UIScenes/StoryScene.tscn"
		"story_ending":
			GameData.story_mode = "ending"
			GameData.player_id = hero
			path = "res://Scenes/UIScenes/StoryScene.tscn"
		"player_selection": path = "res://Scenes/UIScenes/PlayerSelection.tscn"
		"weapon_selection": path = "res://Scenes/UIScenes/WeaponSelection.tscn"
		"dress":
			GameData.Dress.current_id = hero
			if mode == "fun":
				var c = GameData.Dress.get_choice(hero)
				c["hair"] = 6; c["top"] = 3; c["pants"] = 7; c["chest"] = 6; c["head"] = 3; c["face"] = 2
			path = "res://Scenes/UIScenes/DressRoom.tscn"
		"shop":
			GameData.wave = 9
			GameData.money = 500
			for spec in [["1", "gun", 2], ["5", "gun", 1], ["4", "melee", 3], ["6", "gun", 4], ["7", "gun", 1], ["3", "melee", 1]] if mode == "full" else [["1", "gun", 2], ["4", "melee", 3]]:
				var wi = load("res://Scenes/Items/Item.tscn").instantiate()
				wi.set_item(spec[0], spec[1], spec[2])
				GameData.inventory.add_child(wi)
			path = "res://Scenes/UIScenes/ItemSelection.tscn"
		"levelup":
			GameData.level = 4
			GameData.pending_upgrades = 2
			path = "res://Scenes/UIScenes/LevelUp.tscn"
		"won":
			GameData.wave = 6
			path = "res://Scenes/UIScenes/GameWon.tscn"
		_:
			path = "res://Scenes/MainScenes/game_scene.tscn"
	if scene_key.begins_with("game"):
		for id in (["15", "16", "17"] if mode == "build" else ["1", "5"]):
			var it = load("res://Scenes/Items/Item.tscn").instantiate()
			it.set_item(id, "gun")
			GameData.inventory.add_child(it)
		var it2 = load("res://Scenes/Items/Item.tscn").instantiate()
		it2.set_item("4", "melee")
		GameData.inventory.add_child(it2)
	if scene_key == "player_selection" or scene_key == "weapon_selection":
		pass
	get_tree().change_scene_to_file(path)

func _process(_d):
	frames += 1
	var sc = get_tree().current_scene
	if sc == null:
		return
	if scene_key.begins_with("game") and not started and GameData.player != null and GameData.player.is_inside_tree():
		started = true
		if mode.contains("buffs"):
			for k in ["rage", "haste", "shield"]:
				GameData.player.give_buff(k)
		if mode.contains("powerups"):
			var pk = load("res://Scenes/Collectibles/powerup.gd")
			var kk = ["rage", "haste", "shield", "heal"]
			for i in range(4):
				var pu = Node2D.new()
				pu.set_script(pk)
				pu.kind = kk[i]
				pu.position = GameData.player.global_position + Vector2(-150 + i * 100, 140)
				sc.get_node("Collectibles").add_child(pu)
		var ids = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"] if scene_key == "game" else ["12"]
		if scene_key == "game_boss":
			ids = ["13"]
		var c = GameData.player.global_position
		var n = ids.size()
		for i in range(n):
			var ang = TAU * i / n
			var dist = 230.0 if scene_key == "game" else 420.0
			sc.spawn_enemy(ids[i], c + Vector2.from_angle(ang) * dist, true)
	if mode.contains("wide") and scene_key.begins_with("game"):
		sc.get_node("Camera").zoom = Vector2(0.6, 0.6)
	if scene_key.begins_with("game") and GameData.player != null and is_instance_valid(GameData.player) and GameData.player.is_inside_tree():
		GameData.player.hp = GameData.player.stats["hp_max"]   # god mode for screenshots
		GameData.flag_game_lost = false
	if scene_key == "main_menu" and frames == 20 and (mode == "about" or mode == "board"):
		var Popups = load("res://Scenes/UIScenes/menu_popups.gd")
		if mode == "about":
			Popups.show_about(sc)
		else:
			for i in range(6):
				Leaderboard.entries.append({"score": 90000 - i * 13370, "hero": str(1 + i % 4), "wave": 20 - i, "won": i == 0, "date": "2026-11-29"})
			Popups.show_leaderboard(sc)
	if scene_key == "weapon_selection" and frames == 40:
		sc._on_weapon_pressed(sc.weapon_list.get_child(1))
	if scene_key == "player_selection" and frames == 40:
		var pl = sc.player_list
		sc._on_player_pressed(hero)
	if mode == "joy" and scene_key == "game" and frames == 70:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(300, 600)
		Input.parse_input_event(ev)
	if mode == "joy" and scene_key == "game" and frames == 85:
		var em = InputEventMouseMotion.new()
		em.position = Vector2(350, 560)
		Input.parse_input_event(em)
	if mode == "shopitems" and scene_key == "shop" and frames == 40:
		var sc2 = get_tree().current_scene
		sc2.shop_list.get_parent().scroll_horizontal = 2400
	# shop with bought items (green / red parts of the bars) and a purchase in flight
	if mode == "buy" and scene_key == "shop" and frames == 20:
		var sc3 = get_tree().current_scene
		for iid in ["2", "1"]:
			var it = load("res://Scenes/Items/Item.tscn").instantiate()
			it.set_item(iid, "item")
			GameData.player.add_item(it)
		sc3._fill_inventory()
		sc3.bars.set_values(sc3.StatBars.compute())
	if mode == "buy" and scene_key == "shop" and frames == 30:
		var sc4 = get_tree().current_scene
		for c in sc4.shop_list.get_children():
			if c.item.type == "item" and not c.disabled:
				sc4._on_shop_item_pressed(c)
				break
	if mode == "stats" and scene_key == "shop" and frames == 40:
		get_tree().current_scene._on_button_player_stats_pressed()
	if mode == "stats2" and scene_key == "shop" and frames == 40:
		get_tree().current_scene._on_button_player_stats_pressed()
		get_tree().current_scene.player_stats._select(false)
	if mode == "dbg" and scene_key == "game" and frames == 100:
		var pl = GameData.player
		for slot in range(1, 4):
			var h = pl.get_node("W" + str(slot))
			var sp = h.get_node_or_null("Sparkle")
			print("[dbg] slot ", slot, " children ", h.get_children(), " sparkle ", sp != null, " emitting ", sp.emitting if sp != null else "-", " visible ", h.visible)
	if mode == "exit" and scene_key == "game" and frames == 80:
		GameData.tmp_time_left = 0   # wave survived -> hero leaves through the portal
	if mode == "lowhp" and scene_key == "game" and frames > 40 and GameData.player != null and is_instance_valid(GameData.player):
		GameData.player.hp = GameData.player.stats["hp_max"] * 0.2
	if frames == wait_frames:
		await RenderingServer.frame_post_draw
		var img = get_viewport().get_texture().get_image()
		img.save_png(out)
		print("[shot] saved ", out, " size ", img.get_size())
		get_tree().quit(0)
