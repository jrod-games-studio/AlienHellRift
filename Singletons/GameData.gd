extends Node

#################
# Notes:
#
# Collision Layer = The layer on which the current object is placed
# Collision Mask = For which objects the current object scans for
#
# Create a waiting/timer function of 1 second: 
# await get_tree().create_timer(1).timeout

var MAP_W = 1960
var MAP_H = 1280
var enemy_spawn_area_position = Vector2(0,0)  # x and y of map (walls excluded) 
var enemy_spawn_area_size = Vector2(0,0)  # w and h of map (walls excluded)
var rng = RandomNumberGenerator.new()

var flag_game_won = false
var flag_game_lost = false
var flag_game_over = false
var flag_game_restarted = false

# player object
var player = null
var inventory = Control.new()  # init an empty control node, where the player items can be added as childs
var game_scene = null
var world = null              # World (tile grid, props, enemy hash) of the running level
var last_map_kind = ""

# Current wave stats
var player_id = "1"  
var wave = 0
var money = 0
var level = 0  # start level of character
var xp = 0
var pending_upgrades = 0   # level-ups waiting for a stat pick (resolved after the wave)
var upgrades = {}          # permanent stat gains picked on level-up: stat -> total
var harvesting_bonus = 0  # each time a level gots finished, harvesting increases itself by 5%. save here not in player stats as player stats get cleared
var tmp_current_score = 0
var tmp_time_left = 0
var tmp_collected_coins = 0
var tmp_money = 0
var tmp_killed_enemies = 0
var score = 0                   # +points for every kill, wave bonus, ending bonus
var score_submitted = false
var run_won = false
var combo_t = 0.0
var combo = 0

func add_score(points):
	score += int(points)

func kill_score(data):
	# tougher enemies and later waves are worth more; quick chains of kills build a combo bonus
	var base = 8.0 + float(data.get("hp", 5)) * 0.6 + float(data.get("damage", 0)) * 1.5
	if data.get("boss", false):
		base = 1500.0 + float(data.get("hp", 0)) * 0.05
	var mult = 1.0 + float(wave) * 0.12
	var t = Time.get_ticks_msec() / 1000.0
	if t - combo_t < 1.5:
		combo = min(combo + 1, 20)
	else:
		combo = 0
	combo_t = t
	return int(base * mult * (1.0 + float(combo) * 0.05))

func submit_score(won):
	if score_submitted:
		return
	score_submitted = true
	Leaderboard.submit(score, player_id, wave if not won else LAST_WAVE, won)
	PlayGames.submit_score(score)       # Google Play leaderboard (does nothing without the plugin)

var start_values = {
	"wave": 1,
	"money": 30,
}

# Content tables live in Singletons/Content/*.gd (edit them there)
const HeroData = preload("res://Singletons/Content/heroes.gd")
const WeaponData = preload("res://Singletons/Content/weapons.gd")
const ItemData = preload("res://Singletons/Content/items.gd")
const EnemyData = preload("res://Singletons/Content/enemies.gd")
const PaletteData = preload("res://Singletons/Content/palettes.gd")
const StoryData = preload("res://Singletons/Content/story.gd")
const SupportData = preload("res://Singletons/Content/support.gd")

var gun_data = WeaponData.guns()
var melee_data = WeaponData.melees()
var item_data = ItemData.items()
var enemy_data = EnemyData.enemies()

# Dictionary: keywords vs. displayed names
var dictionary = {
	"level": "Level",
	"name": "Name",
	"hp_max": "HP max",
	"hp_regeneration": "HP regeneration",
	"life_steal": "Life steal %",
	"speed": "%Speed",
	"range_collectible": "Pickup range",
	"dodge": "%Dodge",
	"cost": "Cost",
	"tier": "Tier",
	"damage": "%Damage",
	"rate": "Rate",
	"range": "Range",
	"bullet_speed": "Bullet speed",
	"attack_speed": "Attack speed",
	"melee_damage": "Melee damage",
	"ranged_damage": "Ranged damage",
	"elemental_damage": "Elemental damage",
	"crit_chance": "Crit chance",
	"engineering": "Engineering",
	"armor": "Armor",
	"luck": "Luck",
	"harvesting": "Harvesting",
	"pellets": "Pellets",
	"spread": "Spread",
	"pierce": "Pierce",
	"knockback": "Knockback",
	"burn": "Burn /s",
	"explode": "Blast radius",
	"hits": "Targets",
	"%melee_damage": "%Melee Damage",
	"%ranged_damage": "%Ranged Damage",
	"%elemental_damage": "%Elemental Damage",
	"%armor_damage": "%Armor Damage",
	"%engineering_damage": "%Engineering Damage",
	"%range_damage": "%Range Damage",
	"%attack_speed_damage": "%Attack Speed Damage",
	"%level_damage": "%Level Damage"
}

# keys of a weapon that are shown in the shop / selection screens
const WEAPON_DISPLAY_KEYS = ["damage", "range", "attack_speed", "pellets", "spread", "pierce", "hits", "knockback", "burn", "explode",
	"%melee_damage", "%ranged_damage", "%elemental_damage", "%armor_damage", "%engineering_damage", "%range_damage",
	"%attack_speed_damage", "%level_damage"]

func label(key):
	return Loc.t(dictionary.get(key, str(key).capitalize()))

# short labels for weapon cards (weapon damage is flat, the player stat "damage" is a %)
const WEAPON_LABELS = {
	"damage": "Damage", "range": "Range", "attack_speed": "Cooldown", "pellets": "Pellets", "spread": "Spread",
	"pierce": "Pierce", "hits": "Targets", "knockback": "Knockback", "burn": "Burn /s", "explode": "Blast",
	"%melee_damage": "Melee %", "%ranged_damage": "Ranged %", "%elemental_damage": "Elem. %", "%armor_damage": "Armor %",
	"%engineering_damage": "Engin. %", "%range_damage": "Range %", "%attack_speed_damage": "Atk spd %", "%level_damage": "Level %",
}

func weapon_label(key):
	return Loc.t(WEAPON_LABELS[key]) if WEAPON_LABELS.has(key) else label(key)

# 100.0 -> "100", 0.55 -> "0.55"
func fmt(v):
	if typeof(v) == TYPE_FLOAT and v == floor(v):
		return str(int(v))
	return str(v)

# Player data
var player_data = {
	"base":{
		"hp_max": 30,
		"hp_regeneration": 0, # every second + x hp: see player_base.gd
		"life_steal": 0, # x% chance to heal 1 hp per shot / swing: see gun_base.gd, melee_base.gd
		"damage": 0,  # all weapons deal x% more damage
		"melee_damage": 0,  # flat bonus, scaled by the weapon's %melee_damage (see weapon_damage)
		"ranged_damage": 0,
		"elemental_damage": 0,
		"attack_speed": 0,  # -100 ... 100 %, 100%: halves the time between attacks
		"crit_chance": 0, # 0 ... 100 %, x% chance to deal critical damage (=2x damage): see enemy_base.gd
		"engineering": 0,
		"range": 0, # add to range of guns: +x, add to range of melee: +0.5x, all weapons minimum 25
		"armor": 0, # reduce incoming damage by x% (max 80): see player_base.gd
		"dodge": 0,  # chance in % to block attack (max 60): see player_base.gd
		"speed": 0,  # -x% ... +x% move faster: see player_base.gd
		"luck": 0, # more / rarer items in the shop: see pick_shop_id
		"harvesting": 0, # +x to materials and experience after each wave, then +5% harvesting
		"range_collectible": 0, # + pickup radius for coins: see collectible_base.gd
	},
}

# apply item with the given id to the player
# --- boss strength follows the player's firepower so a boss fight always lasts a while ---
func estimate_dps():
	var total = 0.0
	for it in inventory.get_children():
		if not is_instance_valid(it) or not (it.type == "gun" or it.type == "melee"):
			continue
		var d = weapon_data_for(it.id, it.type)
		if d.has("build"):
			total += weapon_damage(d, int(it.level)) * (1.5 if d["build"] == "turret" else 1.0) / 0.6 * (1.0 + float(int(it.level)) * 0.5)
			continue
		var lv = int(it.level)
		var per = weapon_damage(d, lv) * float(d.get("pellets", 1)) * (1.0 + float(d.get("pierce", 0)) * 0.3) * (1.0 + float(d.get("hits", 1) - 1) * 0.3)
		total += per / weapon_interval(d, lv)
	return total * (1.0 + float(player.stats["crit_chance"]) / 100.0)

func boss_hp(id):
	var base = float(enemy_data[id]["hp"])
	var seconds = float(enemy_data[id].get("hp_seconds", 0.0))
	return min(500000.0, max(base, estimate_dps() * seconds))

# --- Brotato-style levels: every level gives +1 max HP and one stat pick after the wave ---
const PowerData = preload("res://Singletons/Content/powers.gd")

func hero_power():
	return PowerData.POWERS[str(player.id)]

func power_picks(key):
	return int(upgrades.get(key, 0))

func power_value(key):
	return PowerData.value(player.id, key, power_picks(key))

func power_level():
	var n = 1
	for k in upgrades.keys():
		n += int(upgrades[k])
	return n

func apply_level_bonuses():
	player.stats["hp_max"] += level      # +1 max HP per level
	player.stats["attack_speed"] = clamp(player.stats["attack_speed"], -100, 100)
	player.speed = player.SPEED * (1.0 + float(player.stats["speed"]) / 100.0)

# the level-up choices: one entry per upgradable stat of the hero power
func roll_upgrade_choices():
	var out = []
	for up in hero_power()["ups"]:
		var k = up["key"]
		var n = power_picks(k)
		if n >= PowerData.MAX_PICKS:
			continue
		out.append({"key": k, "up": up, "picks": n, "cur": PowerData.value(player.id, k, n), "next": PowerData.value(player.id, k, n + 1)})
	return out

func take_upgrade(choice):
	upgrades[choice["key"]] = power_picks(choice["key"]) + 1
	pending_upgrades = max(0, pending_upgrades - 1)

func apply_item(id):
	var item = item_data[id]
	for key in item.keys():
		if player.stats.has(key):
			player.stats[key] += item[key]


# --------------------------------------------------------------------------
# Shared weapon maths (used by gun_base.gd and melee_base.gd)
# --------------------------------------------------------------------------
const SCALING_STATS = {
	"%melee_damage": "melee_damage", "%ranged_damage": "ranged_damage", "%elemental_damage": "elemental_damage",
	"%armor_damage": "armor", "%engineering_damage": "engineering", "%range_damage": "range",
	"%attack_speed_damage": "attack_speed",
}

# --- weapon levels (4, like Brotato's tiers): buying a weapon you already own levels it up ---
const MAX_WEAPON_LEVEL = 4
const WEAPON_LEVEL_DMG = [1.0, 1.5, 2.25, 3.4]
const WEAPON_LEVEL_INTERVAL = [1.0, 0.93, 0.86, 0.78]   # multiplies the time between attacks
const WEAPON_LEVEL_RANGE = [0.0, 15.0, 30.0, 45.0]
const WEAPON_LEVEL_PRICE = [1.0, 1.8, 2.8, 4.0]
const WEAPON_LEVEL_COLORS = [Color(1, 1, 1), Color(0.55, 0.75, 1.0), Color(0.78, 0.5, 1.0), Color(1.0, 0.6, 0.2)]

func weapon_price(data, wlevel):
	return int(round(float(data["cost"]) * WEAPON_LEVEL_PRICE[clamp(wlevel, 1, MAX_WEAPON_LEVEL) - 1]))

# level of an owned weapon, 0 if not owned
func owned_weapon_level(id, kind):
	if inventory == null:
		return 0
	for it in inventory.get_children():
		if is_instance_valid(it) and it.type == kind and it.id == str(id):
			return int(it.level)
	return 0

func weapon_data_for(id, kind):
	return gun_data[str(id)] if kind == "gun" else melee_data[str(id)]

# One shop offer for a weapon slot: {"id", "level"} (level = the level you get when buying) or {} if nothing fits.
# Free slots: new weapons or upgrades of owned ones. Full slots: only upgrades of owned ones.
func pick_weapon_offer(kind, exclude = []):
	var slots_full = player.is_weapon_inventory_full()
	var owned_upgradable = []
	for it in inventory.get_children():
		if is_instance_valid(it) and it.type == kind and int(it.level) < MAX_WEAPON_LEVEL and not (kind + it.id) in exclude:
			owned_upgradable.append(it)
	if slots_full:
		if owned_upgradable.is_empty():
			return {}
		var pick = owned_upgradable[rng.randi() % owned_upgradable.size()]
		return {"id": pick.id, "level": int(pick.level) + 1}
	# free slot: sometimes offer an upgrade, otherwise a normal weighted pick
	if not owned_upgradable.is_empty() and rng.randf() < 0.35:
		var pick2 = owned_upgradable[rng.randi() % owned_upgradable.size()]
		return {"id": pick2.id, "level": int(pick2.level) + 1}
	for i in range(12):
		var id = pick_shop_id(kind)
		if (kind + id) in exclude:
			continue
		var lv = owned_weapon_level(id, kind)
		if lv >= MAX_WEAPON_LEVEL:
			continue
		return {"id": id, "level": lv + 1}
	return {}

func weapon_damage(data, wlevel = 1):
	var dmg = float(data["damage"])
	# every scaling entry adds (coefficient% of the matching player stat) to base damage
	for k in SCALING_STATS.keys():
		if data.has(k):
			dmg += float(data[k]) / 100.0 * float(player.stats[SCALING_STATS[k]])
	if data.has("%level_damage"):
		dmg += float(data["%level_damage"]) / 100.0 * float(level)
	# player stat "damage" = +x% for everything
	dmg *= (1.0 + float(player.stats["damage"]) / 100.0)
	dmg *= WEAPON_LEVEL_DMG[clamp(wlevel, 1, MAX_WEAPON_LEVEL) - 1]
	return max(1.0, dmg)

func weapon_range(data, kind, wlevel = 1):
	var r = float(data["range"])
	if kind == "melee":
		r += float(player.stats["range"]) * 0.5
	else:
		r += float(player.stats["range"])
	r += WEAPON_LEVEL_RANGE[clamp(wlevel, 1, MAX_WEAPON_LEVEL) - 1]
	return max(25.0, r)

func weapon_interval(data, wlevel = 1):
	var base = float(data["attack_speed"])
	var a = clamp(float(player.stats["attack_speed"]), -100.0, 100.0)
	var t = base
	if a > 0:
		t = base - base * 0.5 * a / 100.0
	else:
		t = base - base * 0.25 * a / 100.0   # a is negative -> slower
	t *= WEAPON_LEVEL_INTERVAL[clamp(wlevel, 1, MAX_WEAPON_LEVEL) - 1]
	return max(0.03, t)

func roll_life_steal():
	if player.stats["life_steal"] > 0 and rng.randf() * 100.0 < float(player.stats["life_steal"]):
		player.hp = min(player.hp + 1, player.stats["hp_max"])


# --------------------------------------------------------------------------
# Hero helpers
# --------------------------------------------------------------------------
const Dress = preload("res://Singletons/dress.gd")

# --- heroes that have to be unlocked by watching a rewarded ad (saved on the device) ---
const LOCKED_HEROES = ["5"]
const UNLOCK_PATH = "user://unlocks.cfg"
var _unlocked = null

func hero_unlocked(id) -> bool:
	id = str(id)
	if not LOCKED_HEROES.has(id):
		return true
	if _unlocked == null:
		_unlocked = {}
		var cf = ConfigFile.new()
		if cf.load(UNLOCK_PATH) == OK:
			for k in cf.get_section_keys("heroes") if cf.has_section("heroes") else []:
				_unlocked[k] = bool(cf.get_value("heroes", k, false))
	return _unlocked.get(id, false)

func unlock_hero(id):
	hero_unlocked(id)
	_unlocked[str(id)] = true
	var cf = ConfigFile.new()
	cf.load(UNLOCK_PATH)
	cf.set_value("heroes", str(id), true)
	cf.save(UNLOCK_PATH)

func player_scale(id):
	return preload("res://Scenes/Players/player_base.gd").HERO_SCALES.get(str(id), 2.0)

func hero_frames(id):
	return Dress.frames(str(id))

func hero_portrait(id):
	return Dress.portrait(str(id))

# --------------------------------------------------------------------------
# Shop helpers: which tier shows up depends on the wave and luck
# --------------------------------------------------------------------------
func _tier_weights():
	var w = max(1, wave)
	if w <= 2: return [100, 0, 0, 0]
	if w <= 4: return [70, 30, 0, 0]
	if w <= 8: return [40, 40, 20, 0]
	if w <= 12: return [20, 35, 35, 10]
	return [10, 25, 40, 25]

# kind = "gun" | "melee" | "item"; returns an id (String)
func pick_shop_id(kind):
	var table = item_data
	if kind == "gun": table = gun_data
	if kind == "melee": table = melee_data
	var weights = _tier_weights()
	var luck = 0.0
	if player != null:
		luck = float(player.stats["luck"])
	var total = 0.0
	var entries = []
	for id in table.keys():
		var tier = clamp(int(table[id]["tier"]), 1, 4)
		var w = float(weights[tier - 1]) * (1.0 + luck * 0.01 * (tier - 1))
		if w > 0:
			entries.append([id, w])
			total += w
	if entries.is_empty():
		return table.keys()[0]
	var r = rng.randf() * total
	for e in entries:
		r -= e[1]
		if r <= 0:
			return e[0]
	return entries[entries.size() - 1][0]


# --------------------------------------------------------------------------
# Story state
# --------------------------------------------------------------------------
var intro_seen = false
var story_mode = "intro"   # "intro" | "ending" | "defeat"
const LAST_WAVE = 20

var collectible_data = {
	"coin_money": 1
}

var wave_data = {}

func _build_wave_data():
	for w in range(1, LAST_WAVE + 1):
		var t = 20 + (w - 1) * 2
		if EnemyData.boss_for(w) != "":
			t = 80 if w == 10 else 150
		wave_data[str(w)] = {"time": t, "player_position": Vector2(300, 300)}

# Called when the node enters the scene tree for the first time.
func _ready():
	player_data.merge(HeroData.HEROES)
	_build_wave_data()
	inventory.hide()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass

func init_values_before_wave_starts():
	
	tmp_current_score = 0
	tmp_time_left = self.wave_data[str(self.wave)]["time"]
	tmp_collected_coins = 0
	tmp_money = 0
	tmp_killed_enemies = 0
	
	flag_game_won = false
	flag_game_lost = false

var revives_left = 3   # free revives per run, afterwards an ad has to be watched
const FREE_REVIVES = 3

func reset_game_values():
	self.revives_left = FREE_REVIVES
	self.wave = self.start_values["wave"]
	self.money = self.start_values["money"]	
	self.xp = 0
	self.level = 0
	self.pending_upgrades = 0
	self.upgrades = {}
	self.harvesting_bonus = 0
	self.score = 0
	self.score_submitted = false
	self.run_won = false
	self.combo = 0
	self.inventory = Control.new()
	
func select_player(id):
	self.player_id = id
	create_player()
	
func create_player():
	var player_instance = load("res://Scenes/Players/player_base.tscn")
	player = player_instance.instantiate()
	player.init(self.player_id)

func delete_player():
	if self.player != null:
		self.player.queue_free()
