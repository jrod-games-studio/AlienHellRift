extends StaticBody2D
# Destroyable alien plant / hell object. Blocks like a wall until it is shot or cut down.
# Mimics the enemy interface (on_hit, knockback, dead ...) so weapons can target it when nothing alive is in range.

var type = "prop"
var kind = 1
var cell = Vector2i.ZERO
var hp = 20.0
var hp_max = 20.0
var dead = false
var charm_t = 0.0
var flag_indicator_over = true
var velocity = Vector2.ZERO
var hit_r = 34.0
var sprite = null

func setup(prop_kind, c, wave):
	kind = prop_kind
	cell = c
	hp_max = 18.0 + wave * 4.0
	hp = hp_max
	position = GameData.world.cell_center(c.x, c.y)

func _ready():
	collision_layer = 1
	collision_mask = 0
	var cs = CollisionShape2D.new()
	var rs = RectangleShape2D.new()
	rs.size = Vector2(58, 58)
	cs.shape = rs
	add_child(cs)
	sprite = Sprite2D.new()
	sprite.texture = load("res://Assets/Props/prop" + str(kind) + ".png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(1.25, 1.25)
	sprite.offset = Vector2(0, -6)
	add_child(sprite)
	GameData.world.add_prop(cell.x, cell.y, self)

func on_hit(dmg):
	if dead:
		return
	hp -= dmg
	AudioManager.play("hit", -10.0, 0.8)
	Fx.hit_spark(global_position, Vector2.from_angle(randf() * TAU))
	var tw = create_tween()
	sprite.modulate = Color(2.0, 2.0, 2.0)
	tw.tween_property(sprite, "modulate", Color(1, 1, 1), 0.1)
	var sq = create_tween()
	sprite.scale = Vector2(1.45, 1.05)
	sq.tween_property(sprite, "scale", Vector2(1.25, 1.25), 0.15)
	if hp <= 0.0:
		_destroy()

func knockback(_v):
	pass

func bullet_hit(b):
	if b.try_hit(self):
		on_hit(b.damage)
		b.after_hit(self)

func _destroy():
	dead = true
	GameData.world.remove_prop(cell.x, cell.y)
	Fx.death(global_position, Color(0.45, 0.85, 0.5), 1.4)
	AudioManager.play("splat", -4.0)
	GameData.add_score(15)
	var gs = GameData.game_scene
	if gs != null and is_instance_valid(gs):
		# loot: a few coins, sometimes a heal
		for i in range(randi_range(1, 3)):
			var c = load("res://Scenes/Collectibles/coin.tscn").instantiate()
			c.position = global_position + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 26.0)
			c.value = 1
			gs.get_node("Collectibles").add_child(c)
		if randf() < 0.18:
			var pu = Node2D.new()
			pu.set_script(load("res://Scenes/Collectibles/powerup.gd"))
			pu.kind = "heal"
			pu.position = global_position
			gs.get_node("Collectibles").call_deferred("add_child", pu)
	queue_free()
