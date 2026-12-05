extends CharacterBody2D

@onready var animated_sprite = get_node("AnimatedSprite2D")

var stats = GameData.player_data["base"].duplicate()
var hp = 0

var type = "player"
var id = ""
var num_weapons_in_inventory = 0
var next_free_weapon_slot = 1
var NUM_WEAPON_SLOTS = 6

var SPEED = 400  # base speed for all players
var speed = 0.0  # actual speed: speed = SPEED + %SPEED

# temporary power-ups (see Scenes/Collectibles/powerup.gd)
const BUFF_TIME = {"rage": 8.0, "haste": 8.0, "shield": 12.0}
const BUFF_COLOR = {"rage": Color(1.0, 0.45, 0.2), "haste": Color(0.3, 0.85, 1.0), "shield": Color(0.5, 0.6, 1.0)}
var buffs = {}            # name -> seconds left
var shield_hp = 0.0
var attack_mult = 1.0     # >1 = shoots/swings faster
var speed_mult = 1.0
var aura = null
var power = null          # hero_power.gd node (the hero's super power)

var active_timers = 0
var attack_timer = 0.0   # > 0 while the "attack" animation should play
var facing_left = false
const HERO_SCALE = 2.0
# per hero: donjimbo is the tallest, voozaah the biggest (bulkiest) but not taller than donjimbo
const HERO_SCALES = {"1": 2.0, "2": 2.0, "3": 2.6, "4": 2.45, "5": 2.0}

var cnt = 0
var hp_old = hp

# Called when the node enters the scene tree for the first time.
func _ready():
	# connect camera (needed in game scene)
	_connect_camera_to_player()
	
func _connect_camera_to_player():
	# connect camera to player
	var remote_transform = RemoteTransform2D.new()
	remote_transform.remote_path = "/root/GameScene/Camera"
	GameData.player.add_child(remote_transform)
	
func init(id):
	self.id = id
	# init() runs before the node is in the tree, so @onready vars are not set yet
	var spr = get_node("AnimatedSprite2D")
	spr.sprite_frames = GameData.hero_frames(id)
	spr.material = GameData.Dress.material(str(id))
	var hs = HERO_SCALES.get(str(id), HERO_SCALE)
	spr.scale = Vector2(hs, hs)
	_split_weapon_layers()
	spr.offset = Vector2(0, -10)    # frames have 12 empty rows on top (dress room head items)
	spr.play("idle")
	apply_items()
	# set stats
	#set_stats(id)
	
	# add weapons
	#_add_default_guns()
	
	# add items
	#_add_default_items()
	
func _physics_process(delta):
	if bullet_iframes > 0.0:
		bullet_iframes -= delta
	
	_update_sprite_animation(delta)
	
	_tick_buffs(delta)

	# count passed time
	cnt += delta
	
	# every second do: hp_regeneration
	if cnt >=1:
		cnt = 0 
		_hp_regeneration()

	# prevent too high hp
	if self.hp > self.stats["hp_max"]:
		self.hp = self.stats["hp_max"]	
		#print("HP clamped")
		
	# as soon as hp changes, show hp bar
	if self.hp != self.hp_old:
		#print("HP changed!")
		self.hp_old = self.hp
		_update_hp_bars()
				
var frozen = false   # no more movement (wave finished, hero is leaving)

func freeze():
	frozen = true
	velocity = Vector2.ZERO
	attack_timer = 0.0
	_update_sprite_animation(0.0)

func move(direction, speed_norm):
	if frozen:
		velocity = Vector2.ZERO
		return
	self.velocity = direction * (speed_norm * float(self.speed) * speed_mult)
	move_and_slide()
	
func play_attack():
	# called by weapons whenever they fire / swing
	attack_timer = 0.3

func _update_sprite_animation(delta):
	if attack_timer > 0:
		attack_timer -= delta
	var spd = self.velocity.length()
	if self.velocity.x > 5:
		facing_left = false
	elif self.velocity.x < -5:
		facing_left = true
	animated_sprite.flip_h = facing_left
	if attack_timer > 0 and spd > 5:
		# walking and shooting at the same time: legs keep walking, the arm keeps firing
		_switch_anim("walk_attack", true)
		animated_sprite.speed_scale = clamp(spd / 200.0, 0.5, 2.0)
	elif attack_timer > 0:
		if animated_sprite.animation != "attack" or not animated_sprite.is_playing():
			animated_sprite.play("attack")
		animated_sprite.speed_scale = 1.0
	elif spd > 5:
		_switch_anim("walk", true)
		animated_sprite.speed_scale = clamp(spd / 200.0, 0.5, 2.0)
	else:
		if animated_sprite.animation != "idle" or not animated_sprite.is_playing():
			animated_sprite.play("idle")
		animated_sprite.speed_scale = 1.0

# change animation but keep the walk cycle position (walk <-> walk_attack stay in step)
func _switch_anim(name, keep_phase):
	if animated_sprite.animation == name:
		if not animated_sprite.is_playing():
			animated_sprite.play(name)
		return
	var f = animated_sprite.frame
	var p = animated_sprite.frame_progress
	var was_walk = animated_sprite.animation == "walk" or animated_sprite.animation == "walk_attack"
	animated_sprite.play(name)
	if keep_phase and was_walk:
		animated_sprite.set_frame_and_progress(f, p)

func give_buff(kind):
	if kind == "heal":
		hp = min(float(stats["hp_max"]), hp + float(stats["hp_max"]) * 0.3)
		return
	buffs[kind] = BUFF_TIME[kind]
	if kind == "shield":
		shield_hp = 15.0 + 2.0 * float(GameData.wave)
	_refresh_buffs()

func clear_buffs():
	buffs.clear()
	shield_hp = 0.0
	_refresh_buffs()

func _tick_buffs(delta):
	if buffs.is_empty():
		return
	for k in buffs.keys():
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			buffs.erase(k)
			if k == "shield":
				shield_hp = 0.0
			_refresh_buffs()
	if aura != null and is_instance_valid(aura):
		aura.scale = Vector2.ONE * (2.1 + sin(Time.get_ticks_msec() / 130.0) * 0.15)

func _refresh_buffs():
	attack_mult = 1.65 if buffs.has("rage") else 1.0
	speed_mult = 1.5 if buffs.has("haste") else 1.0
	# sprite tint + glowing aura show which boosts are active
	var tint = Color(1, 1, 1)
	var glow = Color(0, 0, 0, 0)
	var n = 0
	for k in buffs.keys():
		var c = BUFF_COLOR[k]
		tint = Color(tint.r * (0.5 + c.r), tint.g * (0.5 + c.g), tint.b * (0.5 + c.b))
		glow = Color(glow.r + c.r, glow.g + c.g, glow.b + c.b, 0.8)
		n += 1
	if n == 0:
		animated_sprite.self_modulate = Color(1, 1, 1)
		if aura != null and is_instance_valid(aura):
			aura.queue_free()
		aura = null
		return
	animated_sprite.self_modulate = Color(clamp(tint.r, 0.6, 1.6), clamp(tint.g, 0.6, 1.6), clamp(tint.b, 0.6, 1.6))
	if aura == null or not is_instance_valid(aura):
		aura = Sprite2D.new()
		aura.texture = Fx.glow_texture()
		var mat = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		aura.material = mat
		aura.show_behind_parent = true
		add_child(aura)
	aura.modulate = Color(glow.r / n, glow.g / n, glow.b / n, 1.0)
	aura.scale = Vector2(2.1, 2.1)

# Enemy projectiles: after one hit the hero is briefly immune to further bullets, so a dense boss ring cannot stack
# a dozen hits in a few frames (instant death); a single bullet never takes more than 30 % of the max HP.
var bullet_iframes = 0.0

func on_bullet_hit(damage):
	if bullet_iframes > 0.0:
		return false
	bullet_iframes = 0.5
	on_hit(min(damage, float(stats["hp_max"]) * 0.3))
	return true

func on_hit(damage):
	
	# chance of "dodge" % that damage is blocked
	if GameData.rng.randi_range(0, 100) < min(self.stats["dodge"], 60):
		return
		
	# apply armor -> reduce incoming damage by x%
	damage = damage * (1.0 - clamp(self.stats["armor"], -50, 80) / 100.0)
	
	# shield soaks damage first
	if shield_hp > 0.0:
		var soak = min(shield_hp, damage)
		shield_hp -= soak
		damage -= soak
		AudioManager.play("shield", -8.0)
		Fx.hit_spark(global_position, Vector2.from_angle(randf() * TAU))
		if shield_hp <= 0.0:
			buffs.erase("shield")
			_refresh_buffs()
		if damage <= 0.0:
			return

	# apply damage
	hp -= damage
	Fx.blood(global_position, Vector2.from_angle(randf() * TAU), Color(0.85, 0.05, 0.12), 8)
	Fx.shake(4.0, 0.15)
	AudioManager.play("player_hurt", -3.0)
	var tw = create_tween()
	animated_sprite.modulate = Color(2.2, 0.6, 0.6)
	tw.tween_property(animated_sprite, "modulate", Color(1, 1, 1), 0.18)
	
	if hp <= 0:
		on_die()
	
	_update_hp_bars()
	
	#print("on hit: hp " + str(hp))
	
func spawn(custom_pos = null):
	
	# apply items
	apply_items()
	
	# set player start position
	self.position = GameData.wave_data[str(GameData.wave)]["player_position"] if custom_pos == null else custom_pos
	
	# add to game scene
	add_to_scene()
	# the camera starts right at the hero (otherwise the first frames show the scene's default camera position)
	var cam = GameData.game_scene.get_node_or_null("Camera")
	if cam != null:
		cam.global_position = global_position
		cam.reset_smoothing()
		
	# init current hp
	self.hp = stats["hp_max"]
	self.hp_old = self.hp
	
	# reset flags
	GameData.flag_game_lost = false
	frozen = false
	clear_buffs()
	# hero super power
	if power == null or not is_instance_valid(power):
		power = Node.new()
		power.set_script(load("res://Scenes/Players/hero_power.gd"))
		add_child(power)
	power.reset()
	_arrive_in_portal()

func _arrive_in_portal():
	# the hero steps out of a plasma portal
	var hs = HERO_SCALES.get(str(id), HERO_SCALE)
	Fx.portal(global_position, Color(0.3, 0.78, 1.0), 1.1, 78.0)
	AudioManager.play("portal_player", -3.0, 1.0, 0.0)
	var spr = get_node_or_null("AnimatedSprite2D")
	modulate.a = 0.0
	if spr != null:
		spr.scale = Vector2(0.05, hs * 1.5)
	var tw = create_tween()
	tw.tween_interval(0.35)
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.45)
	if spr != null:
		tw.tween_property(spr, "scale", Vector2(hs, hs), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func leave_in_portal():
	freeze()
	# the hero is sucked into a plasma portal and vanishes (awaitable)
	var hs = HERO_SCALES.get(str(id), HERO_SCALE)
	Fx.portal(global_position, Color(0.3, 0.78, 1.0), 1.3, 78.0)
	AudioManager.play("portal_player", -3.0, 1.0, 0.0)
	var spr = get_node_or_null("AnimatedSprite2D")
	var tw = create_tween()
	tw.tween_interval(0.4)
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	if spr != null:
		tw.tween_property(spr, "scale", Vector2(0.05, hs * 1.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw.finished
	await get_tree().create_timer(0.45).timeout

func revive():
	#print("REVIVE**************")
	# init hp
	#_init_hp_bar()
	#_update_hp_bars()
	spawn(_safe_revive_position())

func _safe_revive_position():
	# random free spot on the map, as far from the enemies as we can find
	var w = GameData.world
	var best = null
	var best_d = -1.0
	for i in 40:
		var c = w.random_free_pos(GameData.rng)
		var nearest = INF
		for e in GameData.game_scene.get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.flag_indicator_over:
				nearest = min(nearest, e.global_position.distance_to(c))
		if nearest > best_d:
			best_d = nearest
			best = c
		if nearest > 650.0:
			break
	return best

func on_die():
	Fx.death(global_position, Color(0.85, 0.05, 0.12), 2.0)
	AudioManager.play("player_die")
	GameData.flag_game_lost = true
	remove_from_scene()

func remove_from_scene():
	GameData.game_scene.get_node("Players").remove_child(self)

func add_to_scene():
	GameData.game_scene.get_node("Players").add_child(self)

func _update_hp_bars():
	# update HUD in the game scene
	GameData.game_scene.update_HUD()
	
	# update the local hp bar
	$HP/TextureProgressBar.value = self.hp
	
	_show_local_hp_bar()
	
func _show_local_hp_bar():
	$HP.show()
	if is_inside_tree():
		active_timers += 1
		await get_tree().create_timer(2).timeout
		active_timers -= 1
		
	if active_timers == 0:
		$HP.hide()
	
func _init_hp_bar():

	# init hp bar
	#GameData.tmp_player_hp = self.hp
	$HP/TextureProgressBar.max_value = self.stats["hp_max"]
	$HP/TextureProgressBar.value = self.stats["hp_max"]
	$HP.hide()
	
func _hp_regeneration():
	if hp < self.stats["hp_max"]:
		self.hp += self.stats["hp_regeneration"]


#########################
# Items and stats
########################

func set_stats(id):
	
	# first reset stats, in case this function gots called more often than once
	self.stats = GameData.player_data["base"].duplicate()
	
	# now update all stats based on the choosen character
	self.id = id
	var parameter = GameData.player_data["base"].keys()
	
	for p in parameter:
		if p != "items" and p != "guns":
			if GameData.player_data[id].has(p):
				self.stats[p] += GameData.player_data[id][p]

	# limit stats
	self.stats["attack_speed"] = clamp(self.stats["attack_speed"], -100, 100)

	# set current hp
	self.hp = self.stats["hp_max"]
	self.hp_old = self.hp
	
	# extra speed:
	self.speed = self.SPEED * (1.0 + float(self.stats["speed"])/100.0)
	
	# apply additional harvesting bonus
	self.stats["harvesting"] += GameData.harvesting_bonus

	# init hp bar
	_init_hp_bar()
	
func _reset_stats():
	set_stats(self.id)

func weapon_count():
	var n = 0
	for it in GameData.inventory.get_children():
		if is_instance_valid(it) and (it.type == "gun" or it.type == "melee"):
			n += 1
	return n

# The weapons do not sit in the hero's hands: he keeps them floating around him with magic.
# Every weapon holder is a direct child of the hero so it can be sorted in front of / behind the sprite by tree order.
func _split_weapon_layers():
	if has_node("W1"):
		return
	var old = get_node("Weapons")
	for slot in range(1, 7):
		var h = old.get_node(str(slot))
		var own = h.owner
		h.owner = null            # avoids the "owner inconsistent" warning on reparent
		old.remove_child(h)
		h.name = "W" + str(slot)
		add_child(h)
		h.owner = own
	old.queue_free()
	_front = [false, false, false, false, false, false]
	for slot in range(1, 7):
		var h = get_node("W" + str(slot))
		h.position = Vector2.ZERO
		h.add_child(_make_sparkle())

func _holder(slot):
	return get_node("W" + str(slot))

# endless glittering trail behind every floating weapon
func _make_sparkle():
	var sp = CPUParticles2D.new()
	sp.name = "Sparkle"
	sp.emitting = false
	sp.amount = 28
	sp.lifetime = 0.7
	sp.local_coords = false
	sp.direction = Vector2.UP
	sp.spread = 180.0
	sp.initial_velocity_min = 6.0
	sp.initial_velocity_max = 30.0
	sp.gravity = Vector2(0, -20)
	sp.scale_amount_min = 2.5
	sp.scale_amount_max = 5.0
	var g = Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.75, 0.5, 1.0, 0.9), Color(0.45, 0.8, 1.0, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	sp.color_ramp = g
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	return sp

var float_t = 0.0
var _front = []
var _sparkle_t = 0.0
const ORBIT_RX = 78.0
const ORBIT_RY = 40.0

func _process(delta):
	_float_weapons(delta)

func _float_weapons(delta):
	float_t += delta
	var n = weapon_count()
	if n <= 0 or not has_node("W1"):
		return
	var spr = get_node_or_null("AnimatedSprite2D")
	var si = spr.get_index() if spr != null else 0
	var scale_f = HERO_SCALES.get(str(id), HERO_SCALE) / HERO_SCALE
	var speed = 0.9
	for i in range(n):
		var h = _holder(i + 1)
		var ang = float_t * speed + float(i) * TAU / float(n)
		var bob = sin(float_t * 2.4 + float(i) * 1.7) * 5.0
		h.position = Vector2(cos(ang) * ORBIT_RX * scale_f, sin(ang) * ORBIT_RY * scale_f - 12.0 + bob)
		# in the lower half of the ellipse a weapon is nearer to the camera: draw it in front of the hero
		var front = sin(ang) > 0.0
		if front != _front[i]:
			_front[i] = front
			move_child(h, si + 1 if front else si)
			si = spr.get_index() if spr != null else 0
	for slot in range(1, 7):
		var sp = _holder(slot).get_node_or_null("Sparkle")
		if sp != null:
			sp.emitting = slot <= n

func is_weapon_slot_free():
	return self.next_free_weapon_slot <= self.NUM_WEAPON_SLOTS

func is_weapon_inventory_full():
	#print("is weapon inventory full? " + str(self.num_weapons_in_inventory >= self.NUM_WEAPON_SLOTS))
	return weapon_count() >= self.NUM_WEAPON_SLOTS

func _remove_weapons():
	for slot in range(1,7):
		var holder = _holder(slot)
		for child in holder.get_children():
			if child.name == "Sparkle":
				continue
			holder.remove_child(child)
			child.queue_free()
	next_free_weapon_slot = 1
	
func _add_default_items():
	for id in GameData.player_data[self.id]["items"]:
		var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
		new_item.set_item(str(id), "item")
		add_item(new_item)
	
func _add_default_guns():
	for id in GameData.player_data[self.id]["guns"]:
		var new_item = load("res://Scenes/Items/Item.tscn").instantiate()
		new_item.set_item(str(id), "gun")  # second argument empty string, because id is already "gun1"
		add_item(new_item)
	
func add_item(item):
	# buying a weapon you already own levels it up instead of taking another slot
	if item.type == "gun" or item.type == "melee":
		for owned in GameData.inventory.get_children():
			if is_instance_valid(owned) and owned.type == item.type and owned.id == item.id:
				owned.level = min(GameData.MAX_WEAPON_LEVEL, int(owned.level) + 1)
				item.queue_free()
				apply_items()
				return
	# check if not too much weapons
	if item.type == "gun" or item.type == "melee":
		if self.num_weapons_in_inventory < self.NUM_WEAPON_SLOTS:
			self.num_weapons_in_inventory += 1
		else:
			return
			
	GameData.inventory.add_child(item)
	
	# Apply items
	apply_items()

func _weapon_to_hand(id, type, level = 1):
	if not is_weapon_slot_free():
		return
	var weapon_new = null
	if type == "gun":
		weapon_new = load("res://Scenes/Weapons/gun_base.tscn").instantiate()
	if type == "melee":
		weapon_new = load("res://Scenes/Weapons/melee_base.tscn").instantiate()
	if weapon_new == null:
		return
	weapon_new.id = id
	weapon_new.level = level
	_holder(next_free_weapon_slot).add_child(weapon_new)
	next_free_weapon_slot += 1
		
func apply_items():
	
	#print("APPLY ITEMS")
	
	# reset stats to default value
	_reset_stats()
	_remove_weapons()
	
	# apply all items that are stored in node "Items"
	var inv_list = GameData.inventory
	for i in range(inv_list.get_child_count()):
		if is_instance_valid(inv_list.get_child(i)):
			var item =  inv_list.get_child(i)
			#print("Apply " + item.type + item.id)
			if item.type == "item":
				GameData.apply_item(item.id)
				#Callable(GameData, GameData.item_data[item.id]["effect"]).call()
			if item.type == "gun" or item.type == "melee":
				self._weapon_to_hand(item.id, item.type, int(item.level))
				
	
	GameData.apply_level_bonuses()
