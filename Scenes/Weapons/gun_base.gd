extends Node2D
# Generic gun.  All guns use this scene; what makes a gun is its row in
# GameData.gun_data (see Singletons/Content/weapons.gd).

var type = "gun" # body type, needed for collision detection
var level = 1
var id = ""  # "1", "2" ...

var data = {}
var attack_speed = 0.0  # seconds between shots
var reach = 0.0  # range in pixel (not called "range" so the built-in stays usable)
var damage = 0.0

var enemy_array = []
var enemy = null
var _retarget_t = 0

var bullet_array = []
var cnt_shoot = 0.0
@onready var bullet_node = get_node("/root/GameScene/Bullets")
@onready var nozzl_node = $SpriteNode/BulletNozzl
var sprite = null

func _ready():
	$Range.monitoring = false   # targeting uses the World spatial hash, no physics area needed
	data = GameData.gun_data[id]
	modulate = Color(1, 1, 1).lerp(GameData.WEAPON_LEVEL_COLORS[level - 1], 0.45)
	_init_gun()
	_build_sprite()
	if data.has("build"):
		return    # engineering kit: no bullets
	_load_bullets()

func _exit_tree():
	for st in structures:
		if is_instance_valid(st):
			st.queue_free()
	structures.clear()
	# bullets live in the game scene, so free them with the gun
	for b in bullet_array:
		if is_instance_valid(b):
			b.queue_free()
	bullet_array.clear()

func _process(delta):
	if data.has("build"):
		_build_tick(delta)
		return
	_aim_at_enemy(delta)
	_shoot(delta)

# ---- engineering kits: build towers / traps by themselves ----
const BUILD_MAX = {"trap": [3, 2], "turret": [1, 1], "tesla": [0, 1]}     # [base, per weapon level]
const BUILD_LIFE = {"trap": 30.0, "turret": 24.0, "tesla": 20.0}
var structures = []

func _build_tick(delta):
	cnt_shoot += delta * GameData.player.attack_mult
	if cnt_shoot < attack_speed:
		return
	var pl = GameData.player
	var w = GameData.world
	# only build while there is something to fight
	var near = w.enemies_near(pl.global_position, 900.0)
	var target = null
	var best = INF
	for e in near:
		if is_instance_valid(e) and not e.dead and e.charm_t <= 0.0:
			var d = e.global_position.distance_squared_to(pl.global_position)
			if d < best:
				best = d
				target = e
	if target == null:
		return
	cnt_shoot = 0.0
	var kind = str(data["build"])
	var mx = int(BUILD_MAX[kind][0]) + int(BUILD_MAX[kind][1]) * level
	structures = structures.filter(func(s): return is_instance_valid(s))
	while structures.size() >= mx:
		structures.pop_front().queue_free()
	var dir = (target.global_position - pl.global_position).normalized()
	var spot = pl.global_position + dir * (150.0 if kind != "tesla" else 90.0)
	if kind == "trap":
		spot = pl.global_position + dir * randf_range(120.0, min(240.0, reach))
	var pos = w.free_near(GameData.rng, spot, 90.0)
	var st = Node2D.new()
	st.set_script(load("res://Scenes/Weapons/structure.gd"))
	st.setup(kind, GameData.weapon_damage(data, level), reach, BUILD_LIFE[kind])
	# lower layer (above the map, below heroes / enemies / bullets)
	var layer = Fx.layer_floor if Fx.layer_floor != null and is_instance_valid(Fx.layer_floor) else bullet_node
	layer.add_child(st)
	st.global_position = pos
	structures.append(st)
	GameData.player.play_attack()
	Fx.pickup(pos, Color(0.5, 0.9, 1.0))
	AudioManager.play("powerup", -14.0, 1.4)

func _init_gun():
	self.reach = GameData.weapon_range(data, "gun", level)
	self.attack_speed = GameData.weapon_interval(data, level)
	self.damage = GameData.weapon_damage(data, level)
	var shape = CircleShape2D.new()   # own shape, the scene's shape is shared between all guns
	shape.radius = self.reach
	$Range/Shape.shape = shape

func _build_sprite():
	sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	var tex = load("res://Assets/Weapons/gun" + id + ".png")
	sprite.texture = tex
	var sc = float(data.get("sprite_scale", 1.0))
	sprite.scale = Vector2(sc, sc)
	if data.get("pixel", false):
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$SpriteNode.add_child(sprite)
	$SpriteNode.move_child(sprite, 0)
	# the weapon pivots around its grip (held in the hand), not around its centre
	var shift = tex.get_width() * sc * 0.3
	sprite.position = Vector2(shift, 0)
	nozzl_node.position = Vector2(shift + tex.get_width() * sc * 0.5, 0)

func _aim_at_enemy(_delta):
	_select_enemy()
	if enemy != null:
		self.look_at(enemy.global_position)
		if sprite != null:
			sprite.flip_v = abs(wrapf(rotation, -PI, PI)) > PI / 2.0

func _shoot(delta):
	cnt_shoot += delta * GameData.player.attack_mult
	if cnt_shoot >= attack_speed and enemy != null:
		cnt_shoot = 0
		_fire()

func _fire():
	var pellets = int(data.get("pellets", 1))
	var spread = float(data.get("spread", 0))
	var origin = nozzl_node.global_position
	var bspeed = float(data["bullet_speed"])
	# aim a little ahead of a moving enemy
	var dist = origin.distance_to(enemy.global_position)
	var aim_pos = enemy.global_position
	if "velocity" in enemy:
		aim_pos += enemy.velocity * clamp(dist / max(bspeed, 1.0), 0.0, 1.0) * 0.8
	var base_angle = (aim_pos - origin).angle()
	var fired = false
	for i in range(pellets):
		var bullet = _free_bullet()
		if bullet == null:
			break
		var ang = base_angle
		if pellets > 1:
			ang += deg_to_rad(spread) * (float(i) / float(pellets - 1) - 0.5)
			ang += deg_to_rad(spread) * randf_range(-0.04, 0.04)
		elif spread > 0:
			ang += deg_to_rad(spread) * randf_range(-0.5, 0.5)
		bullet.fire(origin, Vector2.from_angle(ang), damage, bspeed, reach, data)
		fired = true
	if fired:
		GameData.roll_life_steal()
		GameData.player.play_attack()
		$AnimationPlayer.play("Shoot")
		AudioManager.play(AudioManager.shoot_sound_for(data), -6.0)
		Fx.muzzle(origin, Vector2.from_angle(base_angle))

func _free_bullet():
	for b in bullet_array:
		if is_instance_valid(b) and not b.flag_bullet_started:
			return b
	return null

func _load_bullets():
	var pellets = int(data.get("pellets", 1))
	var flight_time = reach * 1.25 / max(float(data["bullet_speed"]), 1.0)
	var count = int(ceil(flight_time / max(attack_speed, 0.03))) * pellets + pellets * 2 + 4
	count = clampi(count, 8, 120)
	for i in range(count):
		var new_bullet = load("res://Scenes/Bullets/bullet_base.tscn").instantiate()
		new_bullet.setup(data)
		bullet_array.append(new_bullet)
		bullet_node.add_child(new_bullet)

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
