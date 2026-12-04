extends Node2D
# Projectile fired by enemies. Damages the player on contact (plain distance test, no physics).

var direction = Vector2.RIGHT
var speed = 250.0
var damage = 2.0
var life = 4.0
var sprite_name = "e1"
const HIT_R = 9.0 + 38.0

func setup(dir, spd, dmg, sprite_id):
	direction = dir
	speed = spd
	damage = dmg
	sprite_name = sprite_id

func _ready():
	$Sprite2D.texture = load("res://Assets/Bullets/" + sprite_name + ".png")
	$Sprite2D.rotation = direction.angle()

func _physics_process(delta):
	position += direction * speed * delta
	life -= delta
	if life <= 0.0 or GameData.world.wall_at(position):
		queue_free()
		return
	var p = GameData.player
	if p != null and is_instance_valid(p) and p.is_inside_tree() and not GameData.flag_game_lost:
		if p.global_position.distance_squared_to(global_position) < HIT_R * HIT_R:
			# during the hero's short bullet-invulnerability a bullet just flies through
			if p.on_bullet_hit(damage):
				queue_free()
