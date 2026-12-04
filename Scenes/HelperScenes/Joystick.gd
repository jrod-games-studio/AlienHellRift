extends Node2D


const JOYSTICK_LENGTH = 100

var difference = Vector2.ZERO  # difference between first click and current finger position
var direction = Vector2.ZERO  # direction of joystick, influences direction of player
var distance = 0  # joystick distance
var speed = 0  # player speed, calculated from joystick distance
var click_position = Vector2.ZERO  # position of first screen touch/click
var click_position_joystick = Vector2.ZERO
var click_position_player = Vector2.ZERO
var flag_is_clicked = false  # is sceen touched? 
var head_position = Vector2.ZERO  # current joystick head position

@onready var game_scene = get_node("/root/GameScene")
#@onready var player = get_node("/root/GameScene/Players")

# Called when the node enters the scene tree for the first time.
func _ready():
	# custom graphics: drop Joystick_body.png / Joystick_head.png into Assets/Joystick/ and they are picked up automatically
	for pair in [["Body", "res://Assets/Joystick/Joystick_body.png"], ["Head", "res://Assets/Joystick/Joystick_head.png"]]:
		if ResourceLoader.exists(pair[1]):
			get_node(pair[0]).texture = load(pair[1])
	hide()


var need_release = false   # a finger that was down while the hero was dead / leaving must be lifted first

# The joystick is driven by polling the real pointer state every frame (touch is emulated as mouse button 1), so a lost
# press / release event (revive screen, pause, focus change) can never leave it dead or stuck.
func _process(delta):
	var pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var player = GameData.player
	var player_ok = player != null and is_instance_valid(player) and player.is_inside_tree()
	
	if GameData.flag_game_lost or GameData.flag_game_won or get_tree().paused or not player_ok:
		if flag_is_clicked:
			_stop(player_ok)
		need_release = pressed
		return
	
	if not pressed:
		need_release = false
		if flag_is_clicked:
			_stop(true)
		elif player.velocity != Vector2.ZERO:
			player.move(Vector2.ZERO, 0)   # make sure the idle animation plays
		return
	if need_release:
		return
	
	if not flag_is_clicked:
		flag_is_clicked = true
		click_position = get_local_mouse_position()
		click_position_joystick = click_position
		click_position_player = player.get_position()
		self.show()
		set_body_position(click_position)
		set_head_position(click_position)
	update_head_position()
	move_player()

func _stop(player_ok):
	flag_is_clicked = false
	difference = Vector2.ZERO
	direction = Vector2.ZERO
	distance = 0
	speed = 0
	hide()
	if player_ok:
		GameData.player.move(direction, speed)   # velocity 0 -> "idle" animation


func set_body_position(pos: Vector2):
	$Body.position = pos
	
func set_head_position(pos: Vector2):
	$Head.position = pos
	
func update_head_position():
	difference = get_local_mouse_position() - click_position
	direction = difference.normalized()
	distance = difference.length()
	# limit relative head position to "Joystick length"
	distance = clamp(distance, 0, JOYSTICK_LENGTH)	
	speed = distance/JOYSTICK_LENGTH
	$Head.position = click_position + (direction * distance)

func update_click_position_relative_to_player():
	click_position = click_position_joystick + (click_position_player - GameData.player.get_position())
	
func update_joystick_position():
	$Head.position = click_position_joystick + (click_position_player - GameData.player.get_position())
	$Body.position = click_position_joystick + (click_position_player - GameData.player.get_position())

	
func move_player():
	GameData.player.move(direction, speed)
