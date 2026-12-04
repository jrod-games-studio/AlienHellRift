extends Node2D
# Coins etc.  No physics: plain distance tests.  Old coins silently pay out and vanish so
# hundreds of drops cannot slow the game down.

const speed = 650.0
const RANGE_COLLECTIBLE = 100
const MAX_LIFE = 45.0        # seconds on the floor before an uncollected coin is lost
const MAX_COINS = 320        # more than this: the oldest ones are lost

var player_position = Vector2.ZERO
var distance = null
var flag_is_collected = false
var flag_touched_player = false
var silent = false
var life = 0.0
var pickup_r2 = 0.0

var type = "collectible"

@onready var game_scene = get_node("/root/GameScene")

func _ready():
	add_to_group("coins")
	var r = RANGE_COLLECTIBLE + float(GameData.player.stats["range_collectible"]) + 38.0
	pickup_r2 = r * r
	var coins = get_tree().get_nodes_in_group("coins")
	if coins.size() > MAX_COINS:
		for i in range(coins.size() - MAX_COINS):
			coins[i].expire()

func expire():
	if not flag_touched_player:
		silent = true
		flag_touched_player = true

func _physics_process(delta):
	if GameData.flag_game_lost or GameData.flag_game_won:
		queue_free()
		return
	if flag_touched_player:
		return
	var pl = GameData.player
	if pl == null or not is_instance_valid(pl) or not pl.is_inside_tree():
		return
	if flag_is_collected:
		move_to_player(delta, pl)
		return
	life += delta
	if life > MAX_LIFE:
		expire()
		return
	if pl.position.distance_squared_to(position) < pickup_r2:
		flag_is_collected = true
	# blink before it expires
	if life > MAX_LIFE - 4.0:
		visible = int(life * 6.0) % 2 == 0

func move_to_player(delta, pl):
	var difference = pl.position - position
	distance = difference.length()
	if distance <= 14.0 or distance <= speed * delta:
		touched_player()
		return
	position += difference / distance * speed * delta

func touched_player():
	flag_touched_player = true
