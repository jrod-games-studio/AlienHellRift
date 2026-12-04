extends Node2D
# Generic melee weapon; stats come from GameData.melee_data (Singletons/Content/weapons.gd)

var type = "melee" # body type, needed for collision detection
var level = 1
var id = ""  # "1", "2" ...

var data = {}
var attack_speed = 0.0  # in seconds
var reach = 0.0  # in pixel
var damage = 0.0

var enemy_array = []
var enemy = null
var _retarget_t = 0

var cnt_attack = 0.0
var initial_position = Vector2.ZERO

@onready var texture_node = get_node("SpriteNode/Texture")
@onready var sprite_node = get_node("SpriteNode")

func _ready():
	$Range.monitoring = false   # targeting uses the World spatial hash, no physics area needed
	data = GameData.melee_data[id]
	modulate = Color(1, 1, 1).lerp(GameData.WEAPON_LEVEL_COLORS[level - 1], 0.45)
	_init_weapon()

func _process(delta):
	_aim_at_enemy(delta)
	_attack(delta)

func _init_weapon():
	self.reach = GameData.weapon_range(data, "melee", level)
	self.attack_speed = GameData.weapon_interval(data, level)
	self.damage = GameData.weapon_damage(data, level)
	var shape = CircleShape2D.new()   # own shape, the scene's shape is shared
	shape.radius = self.reach
	$Range/Shape.shape = shape
	initial_position = sprite_node.position
	texture_node.texture = load("res://Assets/Weapons/melee" + str(id) + ".png")
	if data.get("pixel", false):
		texture_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _aim_at_enemy(_delta):
	_select_enemy()
	if enemy != null:
		self.look_at(enemy.global_position)

func _attack(delta):
	cnt_attack += delta * GameData.player.attack_mult
	if cnt_attack >= attack_speed and enemy != null:
		cnt_attack = 0
		_play_attack_animation()
		GameData.player.play_attack()
		GameData.roll_life_steal()
		var targets = _nearest_enemies(int(data.get("hits", 1)))
		AudioManager.play("melee_swing", -4.0)
		# the blade also chews through nearby walls
		GameData.world.hit_walls_radius(global_position + Vector2.from_angle(global_rotation) * min(reach, 70.0), 40.0, self.damage)
		for t in targets:
			t.on_hit(self.damage)
			Fx.hit_spark(t.global_position, (t.global_position - global_position).normalized())
			if data.get("knockback", 0) > 0:
				t.knockback((t.global_position - self.global_position).normalized() * float(data["knockback"]))

func _nearest_enemies(n):
	var list = []
	for e in GameData.world.enemies_near(global_position, reach):
		if is_instance_valid(e) and not e.dead and e.charm_t <= 0.0 and e.global_position.distance_squared_to(global_position) <= reach * reach:
			list.append(e)
	if list.is_empty() and enemy != null and is_instance_valid(enemy):
		list.append(enemy)    # a plant / hell object
	list.sort_custom(func(a, b): return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return list.slice(0, n)

func _play_attack_animation():
	var distance = (enemy.global_position - self.global_position).length()
	var target_position = initial_position + Vector2(min(distance, reach), 0) # weapon is already rotated towards the enemy
	var animation_duration = 0.08
	var tween = create_tween()
	tween.tween_property(sprite_node, "position", target_position, animation_duration)
	tween.tween_property(sprite_node, "position", initial_position, animation_duration)

func _on_range_body_entered(body):
	if "type" in body:
		if body.type == "enemy":
			enemy_array.append(body)

func _on_range_body_exited(body):
	if "type" in body:
		if body.type == "enemy":
			enemy_array.erase(body)

func _select_enemy():
	# cheap targeting: look up the spatial hash (every few frames), keep the old target while it stays valid
	_retarget_t -= 1
	if enemy != null and is_instance_valid(enemy) and not enemy.dead and enemy.charm_t <= 0.0 \
			and enemy.global_position.distance_squared_to(global_position) <= reach * reach and _retarget_t > 0:
		return
	_retarget_t = 4
	enemy = null
	var best = INF
	var w = GameData.world
	for e in w.enemies_near(global_position, reach):
		if not is_instance_valid(e) or e.dead or e.charm_t > 0.0:
			continue
		var d = e.global_position.distance_squared_to(global_position)
		if d < best and d <= reach * reach:
			best = d
			enemy = e
	if enemy == null:
		# nothing alive in range: shoot at the closest destroyable plant / hell object instead
		for p in w.props.values():
			if not is_instance_valid(p):
				continue
			var d2 = p.global_position.distance_squared_to(global_position)
			if d2 < best and d2 <= reach * reach * 0.64:
				best = d2
				enemy = p
	if enemy == null:
		# no enemy and no plant: cut a way through the closest wall
		enemy = w.nearest_wall(global_position, reach * 0.8)
