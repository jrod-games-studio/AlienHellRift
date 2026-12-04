extends "res://Scenes/Collectibles/collectible_base.gd"

var value = 1   # set by the enemy that dropped the coin

@onready var spr = get_node_or_null("Sprite2D2")
var phase = randf() * TAU

func _process(delta):
	# spinning + bobbing: ready for pickup
	if spr != null:
		var t = Time.get_ticks_msec() / 1000.0
		spr.scale.x = 0.25 * max(0.08, abs(cos(t * 4.2 + phase)))
		spr.position.y = sin(t * 3.0 + phase) * 4.0
	
	# if coin was collected, add money and delete coin
	if self.flag_touched_player and silent:
		queue_free()      # expired uncollected: the coin is lost, not paid out
		return
	if self.flag_touched_player:
		GameData.tmp_collected_coins += value
		GameData.money += GameData.collectible_data["coin_money"] * value
		# increase experience by the same amount like the money
		GameData.xp += GameData.collectible_data["coin_money"] * value
		if not silent:
			AudioManager.play("coin", -6.0, 1.0 + min(0.4, float(GameData.tmp_collected_coins % 10) * 0.04), 0.03)
		self.game_scene.update_HUD()
		self.queue_free()
