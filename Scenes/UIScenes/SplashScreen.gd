extends Control


# Called when the node enters the scene tree for the first time.
func _ready():
	$M/Logo/AnimatedSprite2D.play()
	#$M/Logo/AnimationPlayer.play()


# scip animation if any key or touch pressed
func _input(event):
	if event is InputEventKey or InputEventScreenTouch:
		if event.is_pressed():
			go_menu_scene()

func go_menu_scene():
	get_tree().change_scene_to_file("res://Scenes/UIScenes/MainMenu.tscn")


func _on_animation_player_animation_finished(anim_name):
	go_menu_scene()
