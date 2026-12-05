extends Node2D

@onready var enemy_node = $Enemies
@onready var player_node = $Players
@onready var map_node = $Map
@onready var game_lost_scene = get_node("UI/GameLost/GameLost")

@onready var xp_bar_node = get_node("UI/HUD/XP/TextureProgressBar")
@onready var level_node = get_node("UI/HUD/XP/Label")
@onready var hp_bar_node = get_node("UI/HUD/HP/TextureProgressBar")
@onready var money_node = get_node("UI/HUD/Money/Value")
@onready var time_node = get_node("UI/HUD/BoxContainer/Time/Value")

# map
var map1 = preload("res://Scenes/Maps/Map1.tscn")
const MapGen = preload("res://Singletons/map_gen.gd")
const World = preload("res://Scenes/MainScenes/world.gd")
const PowerupScript = preload("res://Scenes/Collectibles/powerup.gd")
var world = null
var prop_scene = preload("res://Scenes/Props/prop.gd")

# enemy
var enemy_scene = preload("res://Scenes/Enemies/enemy_base.tscn")
var enemy_array = []
const MAX_ENEMIES = 110
var _frame = 0
var SPAWN_TIME_MAX = 3
var spawn_time = SPAWN_TIME_MAX
var spawn_time_cnt = 0
var spawn_index = 0
var boss = null
var banner = null

var flag_first_time = true
var flag_weapon2 = false
var flag_weapon3 = false

# time counter
var passed_time_wave = 0

# when the timer hits 0 the spawning stops and the wave is won once every enemy is dead
var clearing = false
var clear_label = null
var clear_blink = 0.0
var clear_empty_t = 0.0

# Called when the node enters the scene tree for the first time.
func _ready():
	GameData.game_scene = self
	AudioManager.play_music("game")     # Assets/Music/game.ogg, or music.ogg when there is no own game track
	Fx.setup_for_scene(self)
	#init_player()
	init_map()
	start_wave()
	init_HUD()
	#spawn_player()
	#spawn_weapons("1")
	
	game_lost_scene.hide()
	get_node("UI/GameLost").mouse_filter = Control.MOUSE_FILTER_IGNORE   # never swallow input while the lost screen is hidden
	_create_banner()
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
var low_vignette = null
var low_t = 0.0

# <= 30 % HP: the HP display blinks red and the screen edges pulse red
func _update_low_hp(delta):
	var p = GameData.player
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	var ratio = float(p.hp) / max(1.0, float(p.stats["hp_max"]))
	var hp_box = hp_bar_node.get_parent()
	if low_vignette == null:
		var g = Gradient.new()
		g.colors = PackedColorArray([Color(1, 0.05, 0.05, 0.0), Color(1, 0.05, 0.05, 0.0), Color(1, 0.05, 0.08, 0.6)])
		g.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
		var gt = GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 256
		gt.height = 256
		low_vignette = TextureRect.new()
		low_vignette.texture = gt
		low_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		low_vignette.stretch_mode = TextureRect.STRETCH_SCALE
		low_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		low_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
		low_vignette.visible = false
		$UI.add_child(low_vignette)
		$UI.move_child(low_vignette, 0)
	if ratio <= 0.3 and p.hp > 0:
		low_t += delta
		var k = 0.5 + 0.5 * sin(low_t * (7.0 + (0.3 - ratio) * 25.0))
		hp_box.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.15, 0.15), k)
		low_vignette.visible = true
		low_vignette.modulate.a = 0.3 + 0.7 * k
	else:
		low_t = 0.0
		hp_box.modulate = Color(1, 1, 1)
		low_vignette.visible = false

func _physics_process(_delta):
	# spatial hash of the enemies for bullets / weapons / separation (enemies move after this, they are children)
	_frame += 1
	if _frame % 30 == 0:
		enemy_array = enemy_array.filter(func(e): return is_instance_valid(e) and not e.dead)
	if world != null:
		world.rebuild_enemies(enemy_array)

func _process(delta):
	
	if not GameData.flag_game_lost and not GameData.flag_game_won:
		spawn_enemies(delta)
		update_time_counter(delta)
		_update_clearing(delta)
		_update_boss()
		_ambient(delta)
		_update_low_hp(delta)
		_update_buff_hud()
		_update_power_hud()
		_update_score_hud()
	
	if GameData.flag_game_won:
		on_game_won()
	if GameData.flag_game_lost:
		on_game_lost()
		

func _is_final_wave():
	return GameData.wave >= GameData.LAST_WAVE

var portal = null
var boss_active = false
var boss_pos = Vector2(1000, 600)
var boss_bar = null
var boss_label = null
var ambient_t = 4.0

func _update_boss():
	if not boss_active:
		return
	if is_instance_valid(boss):
		boss_pos = boss.global_position
		_update_boss_bar()
		return
	# the boss just died
	boss_active = false
	boss = null
	_hide_boss_bar()
	if _is_final_wave():
		_open_portal()
	else:
		GameData.flag_game_won = true   # mid-bosses end the wave

func _open_portal():
	# everything that is still alive dies with the boss
	for e in enemy_array:
		if is_instance_valid(e) and not e.dead:
			e.hp = 0
	spawn_time_cnt = -9999.0     # stop spawning
	portal = Node2D.new()
	portal.set_script(load("res://Scenes/Collectibles/portal.gd"))
	portal.position = boss_pos
	add_child(portal)
	_show_banner_text(Loc.t("THE RIFT TEARS OPEN!") + "\n" + Loc.t("Run for the portal - leave hell behind!"), Color(0.6, 0.95, 1.0), 5.0)

func _create_boss_bar():
	boss_bar = TextureProgressBar.new()
	boss_bar.texture_under = load("res://Assets/HUD/hp_bar.png")
	boss_bar.texture_progress = load("res://Assets/HUD/hp_bar.png")
	boss_bar.texture_over = load("res://Assets/HUD/hp_bar_frame.png")
	boss_bar.tint_under = Color(0.25, 0.05, 0.1)
	boss_bar.tint_progress = Color(0.95, 0.15, 0.2)
	boss_bar.nine_patch_stretch = true
	boss_bar.stretch_margin_left = 2
	boss_bar.stretch_margin_right = 2
	boss_bar.stretch_margin_top = 1
	boss_bar.stretch_margin_bottom = 1
	boss_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boss_bar.position = Vector2(250, 100)
	boss_bar.custom_minimum_size = Vector2(700, 34)
	boss_bar.size = Vector2(700, 34)
	boss_bar.visible = false
	$UI.add_child(boss_bar)
	boss_label = Label.new()
	boss_label.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
	boss_label.add_theme_font_size_override("font_size", 26)
	boss_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.7))
	boss_label.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
	boss_label.add_theme_constant_override("outline_size", 6)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.position = Vector2(250, 66)
	boss_label.size = Vector2(700, 30)
	boss_label.visible = false
	$UI.add_child(boss_label)

func _update_boss_bar():
	if boss_bar == null:
		_create_boss_bar()
	var show_bar = boss.flag_indicator_over and GameData.wave != 10   # wave 10: only the timer matters
	boss_bar.visible = show_bar
	boss_label.visible = show_bar
	boss_label.text = Loc.t(str(boss.data["name"]))
	boss_bar.max_value = boss.hp_max
	boss_bar.value = max(0.0, boss.hp)

func _hide_boss_bar():
	if boss_bar != null:
		boss_bar.visible = false
		boss_label.visible = false

var score_label = null

func _update_score_hud():
	if score_label == null:
		score_label = Label.new()
		score_label.add_theme_font_size_override("font_size", 30)
		score_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
		score_label.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
		score_label.add_theme_constant_override("outline_size", 6)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		score_label.offset_left = -360
		score_label.offset_right = -20
		score_label.offset_top = 14
		score_label.offset_bottom = 54
		$UI.add_child(score_label)
	score_label.text = Loc.t("Score %1$s", [GameData.score])

var power_label = null

func _update_power_hud():
	var p = GameData.player
	if p == null or not is_instance_valid(p) or p.power == null:
		return
	if power_label == null:
		power_label = Label.new()
		power_label.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
		power_label.add_theme_font_size_override("font_size", 26)
		power_label.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
		power_label.add_theme_constant_override("outline_size", 6)
		power_label.position = Vector2(24, 735)
		power_label.size = Vector2(600, 32)
		$UI.add_child(power_label)
	var info = GameData.hero_power()
	var txt = Loc.t(info["name"]) + " " + Loc.t("Lv.%1$s", [GameData.power_level()]) + "   "
	if p.power.spin_t > 0.0:
		txt += Loc.t("ACTIVE")
		power_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	elif p.power.is_ready():
		txt += Loc.t("READY")
		power_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	else:
		txt += str(snapped(p.power.time_left(), 0.1)) + "s"
		power_label.add_theme_color_override("font_color", Color(0.9, 0.75, 0.7))
	power_label.text = txt

var buff_labels = {}

func _update_buff_hud():
	var p = GameData.player
	if p == null or not is_instance_valid(p):
		return
	for k in ["rage", "haste", "shield"]:
		var active = p.buffs.has(k)
		if active and not buff_labels.has(k):
			var l = Label.new()
			l.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
			l.add_theme_font_size_override("font_size", 28)
			l.add_theme_color_override("font_color", p.BUFF_COLOR[k].lightened(0.2))
			l.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
			l.add_theme_constant_override("outline_size", 6)
			l.position = Vector2(24, 170 + buff_labels.size() * 34)
			l.size = Vector2(300, 32)
			$UI.add_child(l)
			buff_labels[k] = l
		if active:
			var txt = Loc.t(PowerupScript.KINDS[k]["name"]) + "  " + str(snapped(p.buffs[k], 0.1)) + "s"
			if k == "shield":
				txt += "  (" + str(int(p.shield_hp)) + ")"
			buff_labels[k].text = txt
		elif buff_labels.has(k):
			buff_labels[k].queue_free()
			buff_labels.erase(k)
			var i = 0
			for kk in buff_labels.keys():
				buff_labels[kk].position.y = 170 + i * 34
				i += 1

func _ambient(delta):
	# distant moans and growls from the Rift
	ambient_t -= delta
	if ambient_t <= 0.0:
		ambient_t = randf_range(3.5, 8.0)
		AudioManager.play_random(["moan1", "moan2", "moan3", "growl"], -12.0)

func start_wave():
	GameData.init_values_before_wave_starts()
	flag_weapon2 = false
	flag_weapon3 = false
	
	# reset spawn time of enemies
	spawn_time = max(1.6, SPAWN_TIME_MAX - GameData.wave * 0.07)
	spawn_index = 0
	
	# respawn player
	get_tree().paused = true
	await get_tree().create_timer(1).timeout
	#player_node.get_node("PlayerBase").on_spawn()
	spawn_player()
	#spawn_weapons("gun1", "1")
	get_tree().paused = false
	remove_enemies()
	Fx.clear_decals()
	_show_banner()
	var boss_id = GameData.EnemyData.boss_for(GameData.wave)
	if boss_id != "":
		boss = spawn_enemy(boss_id, Vector2(1000, 600))
		boss_active = true
		AudioManager.play("boss_roar")
		Fx.shake(8.0, 0.6)

func update_time_counter(delta):
	passed_time_wave += delta
	
	if passed_time_wave >= 1:
		passed_time_wave = 0 
		GameData.tmp_time_left -= 1
		update_HUD()
		
	if GameData.tmp_time_left <= 0 and not _is_final_wave() and not clearing:
		_start_clearing()

func _alive_enemies() -> int:
	var n = 0
	for e in enemy_array:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n

func _start_clearing():
	clearing = true
	spawn_time_cnt = -1.0e9          # no more spawns this wave
	get_node("UI/HUD/BoxContainer").visible = false
	clear_label = Label.new()
	clear_label.name = "ClearWave"
	clear_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	clear_label.offset_top = 20
	clear_label.offset_bottom = 130
	clear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_label.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
	clear_label.add_theme_font_size_override("font_size", 40)
	clear_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.25))
	clear_label.add_theme_color_override("font_outline_color", Color(0.15, 0.0, 0.03))
	clear_label.add_theme_constant_override("outline_size", 10)
	clear_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(clear_label)
	AudioManager.play("boss_roar", -10.0)

func _update_clearing(delta):
	if not clearing:
		return
	var left = _alive_enemies()
	clear_blink += delta
	if clear_label != null:
		clear_label.text = Loc.t("CLEAR THE WAVE!") + "\n" + Loc.t("%1$s enemies left", [left])
		clear_label.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * cos(clear_blink * 7.0))
	# a short grace period: splitters spawn their children in the frame they die
	clear_empty_t = clear_empty_t + delta if left == 0 else 0.0
	if clear_empty_t >= 0.4:
		clearing = false
		if clear_label != null:
			clear_label.queue_free()
			clear_label = null
		GameData.flag_game_won = true
	
func spawn_enemies(delta):
	
	spawn_time_cnt += delta
	if spawn_time_cnt > spawn_time:
		spawn_time_cnt = 0
		spawn_index += 1
		
		# how many enemies in this group: grows with wave and with time inside the wave
		var count = min(3 + int(GameData.wave / 2) + int(spawn_index / 2), 16)
		
		# boss fights: only a few helpers next to the boss
		if GameData.wave == 10:
			count = max(1, int(count * 0.3))
		elif _is_final_wave():
			count = max(2, int(count * 0.55))
		# hard cap so the CPU stays happy
		var alive = enemy_array.size()
		if alive > MAX_ENEMIES:
			return
		count = min(count, MAX_ENEMIES - alive)

		# a group spawns together somewhere free and away from the player
		var center = world.random_free_pos(GameData.rng, GameData.player.global_position, 520.0)
		var pool = GameData.EnemyData.pool(GameData.wave)
		for i in range(0, count):
			spawn_enemy(_pick_enemy_id(pool), world.free_near(GameData.rng, center, 220.0))

func _pick_enemy_id(pool):
	var total = 0.0
	for id in pool.keys():
		total += float(pool[id])
	var r = GameData.rng.randf() * total
	for id in pool.keys():
		r -= float(pool[id])
		if r <= 0.0:
			return str(id)
	return str(pool.keys()[0])

# create an enemy of the given type. instant = no spawn warning (used for splits / summons)
func spawn_enemy(id, pos, instant = false):
	var new_enemy = enemy_scene.instantiate()
	new_enemy.setup(id, GameData.wave)
	enemy_array.append(new_enemy)
	enemy_node.add_child(new_enemy)
	new_enemy.spawn_now(pos.x, pos.y, instant)
	return new_enemy

# ---------------------------------------------------------------- banner --
func _create_banner():
	banner = Label.new()
	banner.name = "WaveBanner"
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 150
	banner.offset_bottom = 330
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
	banner.add_theme_font_size_override("font_size", 34)
	banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	banner.add_theme_color_override("font_outline_color", Color(0.1, 0.0, 0.05))
	banner.add_theme_constant_override("outline_size", 8)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	$UI.add_child(banner)

func _show_banner_text(text, color = Color(1.0, 0.85, 0.6), hold = 2.0):
	if banner == null:
		return
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	banner.modulate.a = 1.0
	var tw = create_tween()
	tw.tween_interval(hold)
	tw.tween_property(banner, "modulate:a", 0.0, 1.0)

func _show_banner():
	var w = GameData.wave
	var text = Loc.t("WAVE %1$s", [w]) + "  -  " + GameData.StoryData.zone_name(w) + "\n" + GameData.StoryData.wave_line(w)
	var boss_id = GameData.EnemyData.boss_for(w)
	if boss_id != "":
		text = Loc.t(GameData.enemy_data[boss_id]["title"]) + "\n" + GameData.StoryData.wave_line(w)
	_show_banner_text(text, Color(1.0, 0.85, 0.6), 3.0)

func remove_enemies():
	for enemy in enemy_array:
		if is_instance_valid(enemy):
			enemy.queue_free()

func spawn_player():
	GameData.player.spawn()

#func init_player():
#	GameData.player.game_scene = self


func init_map():
	var new_map = map1.instantiate()
	map_node.add_child(new_map)
	# random level layout (boss waves are completely open)
	var res = MapGen.generate(GameData.wave, GameData.rng, GameData.last_map_kind)
	GameData.last_map_kind = res["kind"]
	world = World.new()
	world.setup(res["grid"], res["kind"])
	GameData.world = world
	var tm = new_map.get_node("TileMap")
	wall_tilemap = tm
	tm.clear()
	for y in range(World.ROWS):
		for x in range(World.COLS):
			if res["grid"][y * World.COLS + x] != 0:
				tm.set_cell(0, Vector2i(x, y), 0, Vector2i(0, 0))
	GameData.wave_data[str(GameData.wave)]["player_position"] = world.cell_center(res["start"].x, res["start"].y)
	# the hero only spawns after a short pause: until then the camera already looks at the spawn point
	var cam = get_node_or_null("Camera")
	if cam != null:
		cam.global_position = GameData.wave_data[str(GameData.wave)]["player_position"]
		cam.reset_smoothing()
	_spawn_props(res)
	GameData.PaletteData.apply(new_map.get_node("TextureRect"), GameData.wave)
	GameData.PaletteData.apply(new_map.get_node("TileMap"), GameData.wave)
	GameData.enemy_spawn_area_position = new_map.get_node("EnemySpawnArea").position
	GameData.enemy_spawn_area_size = new_map.get_node("EnemySpawnArea").size

var wall_tilemap = null

func on_wall_hit(cx, cy, ratio):
	var pos = world.cell_center(cx, cy)
	Fx.hit_spark(pos, Vector2.from_angle(randf() * TAU))
	AudioManager.play("hit", -12.0, 0.6)

func on_wall_destroyed(cx, cy):
	var pos = world.cell_center(cx, cy)
	if wall_tilemap != null and is_instance_valid(wall_tilemap):
		wall_tilemap.erase_cell(0, Vector2i(cx, cy))
	Fx.death(pos, Color(0.55, 0.4, 0.5), 1.6)
	Fx.shake(3.0, 0.15)
	AudioManager.play("explosion", -12.0, 1.3)
	if randf() < 0.25:
		var c = load("res://Scenes/Collectibles/coin.tscn").instantiate()
		c.position = pos
		c.value = 1
		get_node("Collectibles").call_deferred("add_child", c)

func _spawn_props(res):
	if res["kind"] == "arena":
		return
	var rng = GameData.rng
	var target = rng.randi_range(7, 11)
	var placed = []
	for attempt in range(220):
		if placed.size() >= target:
			break
		var cx = rng.randi_range(3, World.COLS - 4)
		var cy = rng.randi_range(3, World.ROWS - 4)
		if abs(cx - res["start"].x) < 6 and abs(cy - res["start"].y) < 5:
			continue
		var ok = true
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if world.blocked_cell(cx + dx, cy + dy):
					ok = false
		for p in placed:
			if abs(p.x - cx) < 4 and abs(p.y - cy) < 4:
				ok = false
		if not ok:
			continue
		placed.append(Vector2i(cx, cy))
		var prop = StaticBody2D.new()
		prop.set_script(prop_scene)
		prop.setup(rng.randi_range(1, 6), Vector2i(cx, cy), GameData.wave)
		map_node.add_child(prop)
		# mirror on symmetric maps
		if res["kind"] == "church" or res["kind"] == "grove":
			var mx = World.COLS - 1 - cx
			if mx != cx and abs(mx - cx) >= 4 and not world.blocked_cell(mx, cy):
				placed.append(Vector2i(mx, cy))
				var p2 = StaticBody2D.new()
				p2.set_script(prop_scene)
				p2.setup(prop.kind, Vector2i(mx, cy), GameData.wave)
				map_node.add_child(p2)

var heart_nodes = []

func _build_hearts():
	if not heart_nodes.is_empty():
		return
	var box = HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	box.offset_left = -430
	box.offset_right = -250
	box.offset_top = 8
	box.offset_bottom = 60
	box.alignment = BoxContainer.ALIGNMENT_END
	$UI.add_child(box)
	for i in range(GameData.FREE_REVIVES):
		var h = TextureRect.new()
		h.texture = load("res://Assets/HUD/heart.png")
		h.custom_minimum_size = Vector2(50, 50)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.add_child(h)
		heart_nodes.append(h)

func update_hearts():
	_build_hearts()
	for i in range(heart_nodes.size()):
		var full = i < GameData.revives_left
		heart_nodes[i].texture = load("res://Assets/HUD/heart.png" if full else "res://Assets/HUD/heart_empty.png")

func init_HUD():
	update_hearts()
	for path in ["UI/HUD/Score/Label", "UI/HUD/BoxContainer/Time/Label"]:
		var te = get_node_or_null(path)
		if te != null:
			te.text = Loc.t("Score:") if path.contains("Score") else Loc.t("Time: ")
	# the final boss fight has no timer
	get_node("UI/HUD/BoxContainer").visible = not _is_final_wave()
	hp_bar_node.max_value = GameData.player.stats["hp_max"]
	money_node.text = str(GameData.money)
	hp_bar_node.value = GameData.player.stats["hp_max"]
	time_node.text = str(GameData.wave_data[str(GameData.wave)]["time"])
	_update_xp_level()
	
	#print("init UI HUD: hp " + str(GameData.player.stats["hp_max"]))
	
func update_HUD():
	hp_bar_node.value = GameData.player.hp
	money_node.text = str(GameData.money)
	time_node.text = Loc.t("BOSS") if (_is_final_wave() and GameData.tmp_time_left <= 0) else str(max(0, GameData.tmp_time_left))
	_update_xp_level()

func _xp_for_level(l):
	# xp needed to go from level l-1 to l
	return (l + 3) * (l + 3)

func _update_xp_level():
	# level up as often as the collected xp allows
	var total = 0
	for i in range(1, GameData.level + 2):
		total += _xp_for_level(i)
	while GameData.xp >= total:
		GameData.level += 1
		GameData.pending_upgrades += 1
		_on_level_up()
		total += _xp_for_level(GameData.level + 1)
	var next_level = GameData.level + 1
	var need = _xp_for_level(next_level)
	xp_bar_node.max_value = need
	xp_bar_node.value = GameData.xp - (total - need)
	level_node.text = Loc.t("Lvl.%1$s", [GameData.level]) + ("  (+" + str(GameData.pending_upgrades) + ")" if GameData.pending_upgrades > 0 else "")

func _on_level_up():
	# +1 max hp right away (the stat is re-applied from the level every wave)
	if GameData.player != null and is_instance_valid(GameData.player) and GameData.player.is_inside_tree():
		GameData.player.stats["hp_max"] += 1
		GameData.player.hp += 1
		Fx.pickup(GameData.player.global_position, Color(1.0, 0.9, 0.3))
		hp_bar_node.max_value = GameData.player.stats["hp_max"]
	AudioManager.play("levelup", -3.0)
	_show_banner_text(Loc.t("LEVEL UP!  upgrade your super power after the wave"), Color(1.0, 0.9, 0.3))

var win_started = false

func on_game_won():
	if win_started:
		return
	win_started = true
	if _is_final_wave():
		AudioManager.play_music_reversed()     # escaped the Rift: the music rewinds from where it is
	# the hero leaves through a plasma portal; the next screen only appears when that animation is done
	var p = GameData.player
	if p != null and is_instance_valid(p) and p.is_inside_tree():
		p.freeze()
		await p.leave_in_portal()
	_finish_win()

func _finish_win():
	# remove player from scene before changing scene! If not, player object will be deleted 
	GameData.player.remove_from_scene()
	
	# wave clear bonus
	GameData.add_score(100 * GameData.wave)
	if GameData.wave >= GameData.LAST_WAVE:
		GameData.add_score(10000)
		GameData.run_won = true
	# go to next wave
	GameData.wave += 1
	
	_apply_harvesting()
	_update_xp_level()   # harvesting xp can level you up too
	
	# activate pause in order to stop game and change to next scene
	get_tree().paused = true
	if GameData.wave > GameData.LAST_WAVE:
		GameData.story_mode = "ending"
		get_tree().change_scene_to_file("res://Scenes/UIScenes/StoryScene.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/UIScenes/GameWon.tscn")

func on_game_lost():
	
	#get_tree().paused = true  # TODO: remove this line and fix bug of enemy attack to player when respawning player
	if banner != null:
		banner.visible = false
	if low_vignette != null:
		low_vignette.visible = false
	game_lost_scene.show_window()
	#get_tree().change_scene_to_file("res://Scenes/UIScenes/GameLost.tscn")

func _apply_harvesting():
	# apply harvesting (=You earn x materials and XP at the end of a wave. 
	# Increased by 5% every time it activates. (Rounded up))
	var h = int(GameData.player.stats["harvesting"])
	GameData.money += h
	GameData.xp += h
	
	if h > 0:
		GameData.harvesting_bonus = max(1, int(ceil(h * 5.0/100.0)))
	if h < 0:
		GameData.harvesting_bonus = 0
