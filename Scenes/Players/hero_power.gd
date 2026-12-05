extends Node
# Runs the hero's super power (see Singletons/Content/powers.gd). Child of the player.
# Auto-fires whenever the cooldown is over and at least one enemy is in range.

var hero_id = "1"
var cd = 3.0
var spin_t = 0.0
var spin_tick = 0.0
var picks = {}

func _ready():
	hero_id = str(get_parent().id)
	reset()

func reset():
	cd = 2.5
	spin_t = 0.0
	_stop_spin()

func v(key):
	return GameData.power_value(key)

func time_left():
	return max(0.0, cd)

func is_ready():
	return cd <= 0.0 and spin_t <= 0.0

func _process(delta):
	if get_tree().paused or GameData.flag_game_lost or GameData.flag_game_won:
		return
	var player = get_parent()
	if spin_t > 0.0:
		_spin(delta, player)
		return
	cd -= delta
	if cd <= 0.0 and _enemies_in_range(v("range")).size() > 0:
		_cast(player)
		cd = v("interval")
	elif cd < 0.0:
		cd = 0.0

func _enemies_in_range(r, include_charmed = false):
	var out = []
	var p = get_parent().global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead and e.flag_indicator_over and (include_charmed or e.charm_t <= 0.0) and e.global_position.distance_to(p) <= r:
			out.append(e)
	return out

func _cast(player):
	var pos = player.global_position
	match hero_id:
		"1":
			Fx.ring(pos, v("range"), Color(0.4, 0.9, 1.0), 0.7)
			AudioManager.play(["power_trance", "power_trance1", "power_trance2", "power_trance3", "power_trance4"][randi() % 5], -7.0, 1.0, 0.02)
			Fx.float_text(pos + Vector2(0, -50), Loc.t("TRANCE"), Color(0.5, 0.95, 1.0))
			for e in _enemies_in_range(v("range")):
				e.freeze(v("duration"), v("vuln"))
		"2":
			Fx.ring(pos, v("range"), Color(1.0, 0.45, 0.95), 0.7)
			AudioManager.play("power_charm", 0.0, 1.0, 0.02)
			AudioManager.play(["jrxd_hehe", "jrxd_welcome"][randi() % 2], 2.0, 1.0, 0.03)
			Fx.float_text(pos + Vector2(0, -50), Loc.t("SYMPATHY"), Color(1.0, 0.6, 1.0))
			for e in _enemies_in_range(v("range")):
				e.charm(v("duration"), v("damage"))
		"3":
			spin_t = v("duration")
			spin_tick = 0.0
			AudioManager.play("power_spin", 0.0, 1.0, 0.02)
			AudioManager.play(["donjimbo_yeah", "donjimbo_woo"][randi() % 2], 2.0, 1.0, 0.03)
			Fx.float_text(pos + Vector2(0, -50), Loc.t("BREAKDANCE!"), Color(1.0, 0.8, 0.3))
		"4":
			Fx.ring(pos, v("range"), Color(0.9, 0.2, 0.3), 0.7)
			Fx.shake(5.0, 0.3)
			AudioManager.play("power_rap", 0.0, 1.0, 0.02)
			Fx.float_text(pos + Vector2(0, -50), Loc.t("HORROR RAP"), Color(1.0, 0.3, 0.35))
			for e in _enemies_in_range(v("range")):
				e.doom(randf_range(0.5, 1.1), v("damage"), v("blast"))
		"5":
			# Soul Inhale: the nearest souls fly into VMaschine, their bodies die and their life heals her
			var targets = _enemies_in_range(v("range"))
			targets.sort_custom(func(a, b): return a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos))
			Fx.ring(pos, v("range"), Color(1.0, 0.45, 0.65), 0.8)
			AudioManager.play("power_inhale", 0.0, 1.0, 0.03)
			Fx.float_text(pos + Vector2(0, -50), Loc.t("SOUL INHALE"), Color(1.0, 0.6, 0.75))
			for i in range(min(int(v("souls")), targets.size())):
				_inhale(targets[i], player, i * 0.08)

const INHALE_TIME = 0.55

func _inhale(e, player, delay):
	# bosses are too big to swallow: they only lose a piece of their soul
	if e.data.get("boss", false):
		_soul_wisps(e.global_position, player, delay)
		e.on_hit(v("heal") * 15.0)
		return
	e.freeze(INHALE_TIME + delay + 0.2, 0.0)
	e.flag_indicator_over = false          # weapons and powers ignore it from now on
	_soul_wisps(e.global_position, player, delay)
	var tw = e.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(e, "modulate", Color(0.55, 1.0, 1.0, 0.35), 0.15)
	tw.tween_property(e, "scale", e.scale * 0.15, INHALE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_method(func(t): _pull(e, player, t), 0.0, 1.0, INHALE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _swallow(e, player))

func _pull(e, player, t):
	if is_instance_valid(e) and is_instance_valid(player):
		e.global_position = e.global_position.lerp(player.global_position, t * 0.35)

func _swallow(e, player):
	if not is_instance_valid(e) or e.dead:
		return
	e.on_die()
	if is_instance_valid(player) and player.is_inside_tree():
		var heal = int(v("heal"))
		player.hp = min(player.hp + heal, player.stats["hp_max"])
		Fx.pickup(player.global_position, Color(1.0, 0.5, 0.7))
		Fx.float_text(player.global_position + Vector2(randf_range(-20, 20), -30), "+" + str(heal) + " HP", Color(1.0, 0.6, 0.75))

# a few ghostly lights stream from the enemy into her
func _soul_wisps(from, player, delay):
	var scene = get_tree().current_scene
	if scene == null:
		return
	for k in range(4):
		var g = Sprite2D.new()
		g.texture = Fx.glow_texture()
		g.scale = Vector2.ONE * randf_range(0.25, 0.4)
		g.modulate = Color(0.7, 1.0, 1.0, 0.0) if k % 2 == 0 else Color(1.0, 0.6, 0.85, 0.0)
		g.z_index = 40
		g.global_position = from + Vector2(randf_range(-14, 14), randf_range(-24, 4))
		scene.add_child(g)
		var start = g.global_position
		var side = Vector2(randf_range(-60, 60), randf_range(-50, 10))
		var tw = g.create_tween()
		tw.tween_interval(delay + k * 0.06)
		tw.tween_property(g, "modulate:a", 0.9, 0.1)
		var fly = func(t):
			if is_instance_valid(player) and is_instance_valid(g):
				var target = player.global_position + Vector2(0, -18)
				g.global_position = start.lerp(target, t) + side * sin(t * PI) * (1.0 - t)
				g.scale = Vector2.ONE * lerp(0.4, 0.1, t)
		tw.tween_method(fly, 0.0, 1.0, INHALE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(g.queue_free)

func _spin(delta, player):
	spin_t -= delta
	spin_tick -= delta
	var spr = player.animated_sprite
	spr.rotation += delta * 20.0
	if spin_tick <= 0.0:
		spin_tick = 0.15
		var dmg = (v("damage") + float(GameData.player.stats["melee_damage"]) * 0.8) * (1.0 + float(GameData.player.stats["damage"]) / 100.0)
		var pos = player.global_position
		Fx.ring(pos, v("range") * 0.8, Color(1.0, 0.8, 0.3), 0.25)
		AudioManager.play("melee_swing", -4.0, 1.4)
		for e in _enemies_in_range(v("range"), true):
			e.on_hit(dmg)
			e.knockback((e.global_position - pos).normalized() * 380.0)
			Fx.hit_spark(e.global_position, (e.global_position - pos).normalized())
	if spin_t <= 0.0:
		_stop_spin()
		cd = v("interval")

func _stop_spin():
	var p = get_parent()
	if p != null and "animated_sprite" in p and p.animated_sprite != null:
		p.animated_sprite.rotation = 0.0
