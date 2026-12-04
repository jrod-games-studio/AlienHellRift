extends Node2D
# Player bullet.  Pooled by gun_base.gd: parked far away until fired.

@onready var sprite = get_node("MarginContainer/TextureRect")

var type = "bullet"

var speed = 0.0
var damage = 0.0
var pierce_left = 0
var knockback = 0.0
var burn = 0.0
var explode = 0.0
var max_dist = 600.0
var travelled = 0.0
var flag_bullet_started = false
var direction = Vector2.RIGHT
var hit_enemies = []
var texture = null   # set by setup() before the bullet enters the tree
var pixel = false

const PARK = Vector2(-99999, -99999)

func _ready():
	reset_bullet()
	set_physics_process(false)
	sprite.texture = self.texture
	if pixel:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _physics_process(delta):
	if not flag_bullet_started:
		return
	rotation = direction.angle()
	var step = direction * speed * delta
	var n = maxi(1, ceili(step.length() / 18.0))   # sub-steps so fast bullets cannot skip an enemy
	for i in range(n):
		global_position += step / float(n)
		travelled += speed * delta / float(n)
		if _check_hits() or travelled >= max_dist:
			if flag_bullet_started:
				reset_bullet()
			return

# cheap hit test (no physics): walls, destroyable props, enemies via the spatial hash.  true = bullet is spent
func _check_hits():
	var w = GameData.world
	var prop = w.prop_at(global_position)
	if prop != null and is_instance_valid(prop):
		prop.bullet_hit(self)
		return not flag_bullet_started
	if w.wall_at(global_position):
		w.hit_wall_at(global_position, damage)
		return true
	for e in w.enemies_near(global_position, 100.0):
		if not is_instance_valid(e) or e.dead:
			continue
		if e.global_position.distance_squared_to(global_position) < pow(e.hit_r + 6.0, 2.0):
			e.bullet_hit(self)
			if not flag_bullet_started:
				return false
	return false

# data = weapon dictionary from GameData.gun_data
func setup(data):
	var name = str(data.get("bullet", "b1"))
	var path = "res://Assets/Bullets/" + name + ".png"
	self.texture = load(path)
	self.pixel = data.get("pixel", false)

func fire(from, dir, dmg, spd, rng, data):
	global_position = from
	direction = dir.normalized()
	damage = dmg
	speed = min(spd, 1700.0)
	max_dist = rng * 1.25
	travelled = 0.0
	pierce_left = int(data.get("pierce", 0))
	knockback = float(data.get("knockback", 0))
	burn = float(data.get("burn", 0))
	explode = float(data.get("explode", 0))
	hit_enemies.clear()
	flag_bullet_started = true
	set_physics_process(true)

# enemy asks: may this bullet damage me? (each enemy is only hit once per bullet)
func try_hit(enemy):
	if not flag_bullet_started:
		return false
	if enemy in hit_enemies:
		return false
	hit_enemies.append(enemy)
	return true

func after_hit(enemy):
	if explode > 0:
		_explode(enemy)
	pierce_left -= 1
	if pierce_left < 0:
		reset_bullet()

func _explode(center_enemy):
	var boom = Node2D.new()
	boom.set_script(load("res://Scenes/Bullets/boom.gd"))
	boom.radius = explode
	boom.global_position = global_position
	get_parent().add_child(boom)
	Fx.explosion(global_position, explode)
	GameData.world.hit_walls_radius(global_position, explode, damage * 0.7)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == center_enemy or not is_instance_valid(e):
			continue
		if e.global_position.distance_to(global_position) <= explode:
			e.on_hit(damage * 0.7)

func on_hit():
	# kept for compatibility with older code
	reset_bullet()

func reset_bullet():
	flag_bullet_started = false
	set_physics_process(false)
	global_position = PARK
	hit_enemies.clear()
