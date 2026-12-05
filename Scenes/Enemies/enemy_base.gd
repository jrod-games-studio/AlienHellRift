extends Node2D
# One script for every enemy.  Which enemy it is comes from GameData.enemy_data
# (Singletons/Content/enemies.gd).  Call setup(id, wave) before add_child().

var type = "enemy"

var enemy_id = "1"
var wave = 1
var data = {}

var speed = 200.0
var damage = 5.0
var hp_max = 2.0
var hp = 2.0
var move_kind = "chase"
var bounce = true

var flag_is_hitting = false     # "bounce" enemies back off after a hit
var flag_indicator_over = false
var dead = false
var touching_player = false
var contact_timer = 0.0
var t = 0.0
var knock_vel = Vector2.ZERO
var velocity = Vector2.ZERO     # read by the guns to lead their aim
var body_r = 20.0               # walls / separation radius
var hit_r = 24.0                # bullet hit radius
const PLAYER_HIT_R = 51.0

# charge state: 0 = walking, 1 = telegraph, 2 = dashing
var charge_state = 0
var charge_t = 0.0
var charge_dir = Vector2.ZERO
# shooting / summoning
var shoot_t = 0.0
var summon_t = 0.0
var strafe_sign = 1.0
var enraged = false
var rage_stage = 0
var extra_shots = 0
var extra_summons = 0
# status effects from hero powers
var frozen_t = 0.0
var vuln = 0.0
var charm_t = 0.0
var charm_dmg = 0.0
var charm_hit_t = 0.0
var doom_t = -1.0
var doom_dmg = 0.0
var doom_blast = 0.0
var cd_mult = 1.0
var powerup_scene = preload("res://Scenes/Collectibles/powerup.gd")
# burning
var burn_dps = 0.0
var burn_t = 0.0

var coin = preload("res://Scenes/Collectibles/coin.tscn")
var enemy_bullet = preload("res://Scenes/Enemies/enemy_bullet.tscn")

@onready var game_scene = get_node("/root/GameScene")
@onready var sprite = $Sprite2D
var base_scale = Vector2.ONE

func setup(id, w):
	enemy_id = str(id)
	wave = w
	data = GameData.enemy_data[enemy_id]
	var boss = data.get("boss", false)
	var k = float(w - 1)
	hp_max = GameData.boss_hp(enemy_id) if boss else float(data["hp"]) * (1.0 + k * 0.18)
	hp = hp_max
	damage = float(data["damage"]) * (1.0 + k * 0.06)
	speed = float(data["speed"]) * randf_range(0.92, 1.08)
	move_kind = data["move"]
	bounce = data.get("bounce", true)
	strafe_sign = 1.0 if randf() < 0.5 else -1.0
	shoot_t = randf() * 1.5
	summon_t = 0.0

func _ready():
	add_to_group("enemies")
	var tex = load("res://Assets/Enemies/alien" + enemy_id + ".png")
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sc = float(data["scale"])
	base_scale = Vector2(sc, sc)
	sprite.scale = base_scale
	var r = float(data["radius"])
	body_r = 31.6 * r
	hit_r = 33.4 * r
	var h = tex.get_height() * sc
	$HP.position.y = 33.0 - h / 2.0
	$HP/TextureProgressBar.max_value = hp_max
	$HP/TextureProgressBar.value = hp
	$HP.hide()

func _physics_process(delta):
	if not flag_indicator_over or dead:
		return
	if hp <= 0:
		on_die()
		return
	if data.get("boss", false) and rage_stage < 2 and hp < hp_max * (0.66 if rage_stage == 0 else 0.33):
		_enrage()
	t += delta
	_tick_burn(delta)
	if _tick_status(delta):
		return
	if GameData.player == null or not is_instance_valid(GameData.player):
		return

	var to_player = GameData.player.global_position - global_position
	var dist = to_player.length()
	var dir = to_player.normalized()
	var vel = Vector2.ZERO

	match move_kind:
		"chase":
			vel = dir * speed
		"flutter":
			vel = (dir + dir.orthogonal() * sin(t * 5.0) * 0.9).normalized() * speed
		"keep":
			var keep = float(data.get("keep", 300))
			if dist > keep:
				vel = dir * speed
			elif dist < keep * 0.6:
				vel = -dir * speed * 0.8
			else:
				vel = dir.orthogonal() * strafe_sign * speed * 0.5
		"charge":
			vel = _charge_velocity(delta, dir, dist)

	if flag_is_hitting and bounce:
		vel = -dir * speed * 4.0
	if touching_player and not bounce:
		contact_timer += delta
		if contact_timer >= 0.8:
			contact_timer = 0.0
			_hit_player(GameData.player)

	if knock_vel.length() > 1.0:
		vel += knock_vel
		knock_vel = knock_vel.move_toward(Vector2.ZERO, 900.0 * delta)

	velocity = vel
	_move(delta)
	_check_contact()

	# cosmetics: squash wobble, look towards the player
	var w = sin(t * 8.0 + float(get_instance_id() % 7)) * 0.05
	sprite.scale = Vector2(base_scale.x * (1.0 + w), base_scale.y * (1.0 - w))
	if abs(dir.x) > 0.2:
		sprite.flip_h = dir.x < 0

	_tick_attacks(delta, dist, dir)

# ---- cheap movement: tile walls + props via the World grid, soft separation via the enemy hash ----
func _move(delta):
	var w = GameData.world
	var r = min(body_r, 28.0) * 0.8
	var p = position + velocity * delta   # ghosts: walls and props do not block enemies
	if not data.get("boss", false):
		var near = w.enemies_near(p, body_r * 2.0)
		var n = 0
		for e in near:
			if e == self or e.dead:
				continue
			var d = p - e.position
			var dist = d.length()
			var min_d = (body_r + e.body_r) * 0.75
			if dist < min_d and dist > 0.01:
				var push = d / dist * (min_d - dist) * (0.5 if not e.data.get("boss", false) else 1.0)
				p += push
			n += 1
			if n >= 8:
				break
	var b = w.bounds()
	p.x = clamp(p.x, b.position.x + r, b.end.x - r)
	p.y = clamp(p.y, b.position.y + r, b.end.y - r)
	position = p

func _check_contact():
	var pl = GameData.player
	if pl == null or not is_instance_valid(pl) or not pl.is_inside_tree():
		return
	var inside = pl.global_position.distance_squared_to(global_position) < pow(hit_r + PLAYER_HIT_R, 2.0)
	if inside and not touching_player:
		touching_player = true
		contact_timer = 0.0
		if bounce:
			flag_is_hitting = true
		_hit_player(pl)
	elif not inside and touching_player:
		touching_player = false
		flag_is_hitting = false

func _charge_velocity(delta, dir, dist):
	charge_t += delta
	match charge_state:
		0:
			if charge_t >= float(data.get("charge_cd", 3.0)) and dist < 650.0:
				charge_state = 1
				charge_t = 0.0
				charge_dir = dir
				sprite.modulate = Color(1.0, 0.45, 0.45)
			return dir * speed
		1:
			if charge_t >= 0.6:
				charge_state = 2
				charge_t = 0.0
			return Vector2.ZERO
		2:
			if charge_t >= 0.7:
				charge_state = 0
				charge_t = 0.0
				sprite.modulate = Color(1, 1, 1)
			return charge_dir * float(data.get("charge_speed", 600))
	return dir * speed

func _enrage():
	rage_stage += 1
	enraged = true
	speed *= 1.25
	cd_mult *= 0.72
	extra_shots += 6
	extra_summons += 2
	_update_tint()
	AudioManager.play("boss_roar")
	Fx.shake(9.0, 0.6)
	Fx.explosion(global_position, 120.0)
	game_scene._show_banner_text(Loc.t("%1$s ENRAGES!", [Loc.t(str(data.get("title", "")))]) if rage_stage == 1 else Loc.t("%1$s GOES BERSERK!", [Loc.t(str(data.get("title", "")))]), Color(1.0, 0.3, 0.2), 2.0)

# ---- status effects (hero powers) ----
func _update_tint():
	if charm_t > 0.0:
		sprite.self_modulate = Color(1.5, 0.6, 1.3)
	elif frozen_t > 0.0:
		sprite.self_modulate = Color(0.55, 0.9, 1.5)
	elif rage_stage > 0:
		sprite.self_modulate = Color(1.0, 0.55 - 0.15 * rage_stage, 0.5 - 0.15 * rage_stage)
	else:
		sprite.self_modulate = Color(1, 1, 1)

func freeze(duration, v):
	if data.get("boss", false):
		duration *= 0.35
	frozen_t = max(frozen_t, duration)
	vuln = max(vuln, v)
	_update_tint()

func charm(duration, dmg):
	if data.get("boss", false):
		return
	charm_t = max(charm_t, duration)
	charm_dmg = dmg
	frozen_t = 0.0
	touching_player = false
	flag_is_hitting = false
	_update_tint()

func doom(delay, dmg, blast):
	if doom_t >= 0.0:
		return
	doom_t = delay
	doom_dmg = dmg
	doom_blast = blast

func _explode_doom():
	doom_t = -1.0
	sprite.self_modulate = Color(1, 1, 1)
	Fx.explosion(global_position, doom_blast)
	var d = doom_dmg * (0.4 if data.get("boss", false) else 1.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and is_instance_valid(e) and not e.dead and e.global_position.distance_to(global_position) <= doom_blast:
			e.on_hit(d * 0.6)
	hp -= d
	_show_local_hp_bar()

# returns true when the enemy does nothing else this frame
func _tick_status(delta):
	if doom_t >= 0.0:
		doom_t -= delta
		sprite.self_modulate = Color(1.8, 0.9, 0.3) if fmod(doom_t * 14.0, 2.0) < 1.0 else Color(1, 1, 1)
		if doom_t < 0.0:
			_explode_doom()
	if frozen_t > 0.0:
		frozen_t -= delta
		if frozen_t <= 0.0:
			vuln = 0.0
			_update_tint()
		knock_vel = knock_vel.move_toward(Vector2.ZERO, 900.0 * delta)
		velocity = knock_vel
		_move(delta)
		return true
	if charm_t > 0.0:
		charm_t -= delta
		if charm_t <= 0.0:
			_update_tint()
		else:
			_charm_behaviour(delta)
			return true
	return false

func _charm_behaviour(delta):
	var target = null
	var best = INF
	var w = GameData.world
	for rad in [350.0, 900.0]:
		for e in w.enemies_near(global_position, rad):
			if e == self or not is_instance_valid(e) or e.dead or e.charm_t > 0.0 or not e.flag_indicator_over:
				continue
			var dd = e.global_position.distance_squared_to(global_position)
			if dd < best:
				best = dd
				target = e
		if target != null:
			break
	var vel = Vector2.ZERO
	if target != null:
		var dir = (target.global_position - global_position).normalized()
		vel = dir * speed * 1.4
		if abs(dir.x) > 0.2:
			sprite.flip_h = dir.x < 0
		if best < pow(70.0 + float(data["radius"]) * 20.0, 2.0):
			charm_hit_t -= delta
			if charm_hit_t <= 0.0:
				charm_hit_t = 0.4
				target.on_hit(charm_dmg)
				Fx.hit_spark(target.global_position, dir)
	elif GameData.player != null and is_instance_valid(GameData.player):
		var to_p = GameData.player.global_position - global_position
		if to_p.length() > 160.0:
			vel = to_p.normalized() * speed
	if knock_vel.length() > 1.0:
		vel += knock_vel
		knock_vel = knock_vel.move_toward(Vector2.ZERO, 900.0 * delta)
	velocity = vel
	_move(delta)

func _tick_attacks(delta, dist, dir):
	if data.has("shoot"):
		var s = data["shoot"]
		shoot_t += delta
		if shoot_t >= float(s["cd"]) * cd_mult and dist < 750.0 and charge_state != 1:
			shoot_t = 0.0
			_shoot(s, dir)
	if data.has("summon"):
		var s = data["summon"]
		summon_t += delta
		if summon_t >= float(s["cd"]) * cd_mult:
			summon_t = 0.0
			for i in range(int(s["count"]) + extra_summons):
				var off = Vector2.from_angle(randf() * TAU) * randf_range(70.0, 160.0)
				game_scene.spawn_enemy(str(s["id"]), global_position + off, true)

func _shoot(s, dir):
	Fx.enemy_fire(global_position + dir * body_r * 0.8, dir, Fx.color_for_enemy(enemy_id))
	var count = int(s["count"]) + extra_shots
	var base = dir.angle()
	var ring = s.get("ring", false)
	var phase = randf() * TAU
	for i in range(count):
		var ang = base
		if ring:
			ang = phase + TAU * float(i) / float(count)
		elif count > 1:
			ang = base + deg_to_rad(float(s["spread"])) * (float(i) / float(count - 1) - 0.5)
		var b = enemy_bullet.instantiate()
		b.setup(Vector2.from_angle(ang), float(s["speed"]), float(s["damage"]) * (1.0 + float(wave - 1) * 0.04), str(s["bullet"]))
		b.position = global_position
		game_scene.get_node("Bullets").add_child(b)

func _tick_burn(delta):
	if burn_t > 0.0:
		burn_t -= delta
		hp -= burn_dps * delta
		$HP/TextureProgressBar.value = hp
		if burn_t <= 0.0:
			burn_dps = 0.0
			if charge_state == 0:
				sprite.modulate = Color(1, 1, 1)
		elif charge_state == 0:
			sprite.modulate = Color(1.0, 0.65, 0.35)

func spawn_now(x, y, instant = false):
	if instant:
		self.position = GameData.world.nearest_free(Vector2(x, y))
		$Indicator.hide()
		flag_indicator_over = true
		return
	# set enemy far away from map
	var offset_x = -99999
	var offset_y = -99999
	self.position = Vector2(offset_x, offset_y)
	# show indicator of future enemy position
	$Indicator.hide()
	AudioManager.play("portal_enemy", -17.0, 1.0, 0.05)
	# swirling plasma portal at the spawn spot
	var fx = Node2D.new()
	fx.set_script(load("res://Scenes/FX/portal_fx.gd"))
	fx.setup(Fx.color_for_enemy(enemy_id).lightened(0.1), 1.0, clamp(body_r * 1.1, 26.0, 70.0))
	add_child(fx)
	fx.position = Vector2(x - offset_x, y - offset_y)
	await get_tree().create_timer(1).timeout
	if not is_inside_tree():
		return
	flag_indicator_over = true
	# set enemy to actual position
	self.position = GameData.world.nearest_free(Vector2(x, y))
	Fx.enemy_fire(global_position, Vector2.UP, Fx.color_for_enemy(enemy_id))

# called by player bullets (bullet_base.gd) when they overlap this enemy
func bullet_hit(body):
	if charm_t > 0.0 or dead:
		return   # allies are not shot
	if body.try_hit(self):
		on_hit(body.damage)
		if body.knockback > 0:
			knockback(body.direction * body.knockback)
		if body.burn > 0:
			apply_burn(body.burn + GameData.player.stats["elemental_damage"] * 0.3)
		body.after_hit(self)

func _hit_player(body):
	if frozen_t > 0.0 or charm_t > 0.0:
		return
	if not GameData.flag_game_lost and is_instance_valid(body) and body.is_inside_tree():
		Fx.melee_hit(body.global_position, (body.global_position - global_position).normalized(), Fx.color_for_enemy(enemy_id))
		body.on_hit(damage)

func on_hit(dmg):
	if dead:
		return
	# chance of critical damage (2x damage) is x %
	if GameData.rng.randi_range(0, 100) < GameData.player.stats["crit_chance"]:
		dmg *= 2
	if frozen_t > 0.0:
		dmg *= 1.0 + vuln
	hp -= dmg
	var pl = GameData.player
	var away = Vector2.from_angle(randf() * TAU)
	if pl != null and is_instance_valid(pl) and pl.is_inside_tree():
		away = (global_position - pl.global_position).normalized()
	Fx.enemy_hit(global_position, away, Fx.color_for_enemy(enemy_id))
	AudioManager.play("hit", -7.0)
	_show_local_hp_bar()
	var tw = create_tween()
	sprite.modulate = Color(2.0, 2.0, 2.0)
	tw.tween_property(sprite, "modulate", Color(1, 1, 1), 0.12)

func knockback(v):
	if data.get("boss", false):
		v *= 0.1
	knock_vel += v

func apply_burn(dps):
	burn_dps = max(burn_dps, dps)
	burn_t = 3.0

func _show_local_hp_bar():
	$HP/TextureProgressBar.value = self.hp
	$HP.show()
	await get_tree().create_timer(2).timeout
	if is_instance_valid(self) and is_inside_tree():
		$HP.hide()

func on_die():
	if dead:
		return
	dead = true
	GameData.tmp_killed_enemies += 1
	var pts = GameData.kill_score(data)
	GameData.add_score(pts)
	if pts >= 60 or data.get("boss", false):
		Fx.float_text(global_position + Vector2(0, -30), "+" + str(pts), Color(1.0, 0.85, 0.3))
	if data.get("boss", false):
		Fx.boss_death(global_position, Fx.color_for_enemy(enemy_id))
	else:
		Fx.death(global_position, Fx.color_for_enemy(enemy_id), 1.0 + 0.5 * float(data.get("scale", 1.0) > 1.4))
	drop_coins()
	_drop_powerup()
	if data.has("split"):
		for i in range(int(data["split"]["count"])):
			var off = Vector2.from_angle(randf() * TAU) * 30.0
			game_scene.spawn_enemy(str(data["split"]["id"]), global_position + off, true)
	queue_free()

func _drop_powerup():
	var chance = 0.025 + float(GameData.player.stats["luck"]) * 0.0004
	if data.get("boss", false):
		chance = 1.0
	elif data.get("scale", 1.0) > 1.5:
		chance += 0.03
	if randf() >= chance:
		return
	var pu = Node2D.new()
	pu.set_script(powerup_scene)
	pu.kind = powerup_scene.random_kind()
	pu.position = global_position
	game_scene.get_node("Collectibles").call_deferred("add_child", pu)

func drop_coins():
	var n = int(data["coins"])
	var pieces = min(n, 6)
	var value = int(ceil(float(n) / float(pieces)))
	for i in range(pieces):
		var new_coin = coin.instantiate()
		new_coin.value = value
		new_coin.position = self.position + Vector2.from_angle(randf() * TAU) * (randf_range(0.0, 22.0) if pieces > 1 else 0.0)
		game_scene.get_node("Collectibles").call_deferred("add_child", new_coin)
