extends Node2D
# A structure built by an engineering kit: spike trap, auto-turret or tesla coil.  Pure code, no physics.

var kind = "trap"
var dmg = 5.0
var reach = 300.0
var life = 20.0
var age = 0.0
var cd = 0.0
var charges = 14          # traps wear out
var flash = 0.0
var bolts = []            # [from, to, time left] short tracer / lightning lines (local coordinates)

func setup(k, d, r, l):
	kind = k
	dmg = d
	reach = r
	life = l
	z_index = 0
	scale = Vector2(1.45, 1.45)

func _process(delta):
	age += delta
	life -= delta
	flash = max(0.0, flash - delta)
	for b in bolts:
		b[2] -= delta
	bolts = bolts.filter(func(b): return b[2] > 0.0)
	if life <= 0.0 or charges <= 0 or GameData.flag_game_lost or GameData.flag_game_won:
		if kind != "trap" or charges <= 0 or life <= 0.0:
			Fx.hit_spark(global_position, Vector2.UP)
		queue_free()
		return
	cd -= delta
	if cd <= 0.0:
		match kind:
			"trap": _trap()
			"turret": _turret()
			"tesla": _tesla()
	queue_redraw()

func _live(r):
	var out = []
	for e in GameData.world.enemies_near(global_position, r):
		if is_instance_valid(e) and not e.dead and e.charm_t <= 0.0 and e.flag_indicator_over:
			out.append(e)
	return out

func _trap():
	cd = 0.25
	var hit = 0
	for e in _live(44.0 + e_radius_bonus()):
		e.on_hit(dmg)
		Fx.enemy_hit(e.global_position, Vector2.UP, Color(0.85, 0.85, 0.9))
		hit += 1
	if hit > 0:
		flash = 0.2
		charges -= 1
		cd = 0.5
		AudioManager.play("hit", -12.0, 1.3)

func e_radius_bonus():
	return 6.0

func _turret():
	cd = 0.55
	var best = null
	var bd = INF
	for e in _live(reach):
		var d = e.global_position.distance_squared_to(global_position)
		if d < bd:
			bd = d
			best = e
	if best == null:
		return
	best.on_hit(dmg)
	bolts.append([Vector2(0, -14), best.global_position - global_position, 0.07])
	flash = 0.07
	Fx.enemy_fire(global_position + Vector2(0, -14), (best.global_position - global_position).normalized(), Color(1.0, 0.8, 0.3))
	AudioManager.play("shoot2", -14.0, 1.2)

func _tesla():
	cd = 1.1
	var list = _live(reach)
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	var n = min(list.size(), 3 + int(dmg / 12.0))
	for i in range(n):
		var e = list[i]
		e.on_hit(dmg)
		bolts.append([Vector2(0, -22), e.global_position - global_position, 0.18])
		Fx.hit_spark(e.global_position, Vector2.UP)
	flash = 0.18
	AudioManager.play("power_spin", -20.0, 2.2)

func _draw():
	var fade = clamp(life / 2.0, 0.0, 1.0)
	var spawn_k = clamp(age / 0.25, 0.0, 1.0)
	var ink = Color(0.06, 0.02, 0.1)
	match kind:
		"trap":
			draw_rect(Rect2(-18, -6, 36, 12), ink)
			draw_rect(Rect2(-16, -4, 32, 8), Color(0.32, 0.3, 0.38))
			var up = 10.0 if flash > 0.0 else 4.0
			for i in range(5):
				var x = -14 + i * 7
				draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 3), Vector2(x, 3 - up * spawn_k - 3), Vector2(x + 3, 3)]), Color(0.86, 0.88, 0.95) if flash > 0.0 else Color(0.62, 0.64, 0.74))
		"turret":
			draw_rect(Rect2(-14, 2, 28, 10), ink)
			draw_rect(Rect2(-12, 4, 24, 7), Color(0.34, 0.36, 0.5))
			draw_rect(Rect2(-9, -8, 18, 12), ink)
			draw_rect(Rect2(-7, -6, 14, 9), Color(0.5, 0.56, 0.72))
			var tip = Vector2(0, -14)
			draw_rect(Rect2(-3, -17, 6, 8), ink)
			draw_circle(tip, 2.5 + (3.0 if flash > 0.0 else 0.0), Color(1.0, 0.85, 0.35) if flash > 0.0 else Color(0.9, 0.35, 0.3))
		"tesla":
			draw_rect(Rect2(-10, 4, 20, 8), ink)
			draw_rect(Rect2(-8, 5, 16, 6), Color(0.36, 0.3, 0.5))
			draw_rect(Rect2(-3, -16, 6, 20), ink)
			draw_rect(Rect2(-2, -15, 4, 18), Color(0.6, 0.6, 0.78))
			var pulse = 7.0 + sin(age * 9.0) * 1.5 + (3.0 if flash > 0.0 else 0.0)
			draw_circle(Vector2(0, -22), pulse + 2.0, Color(0.45, 0.8, 1.0, 0.25))
			draw_circle(Vector2(0, -22), pulse, Color(0.55, 0.85, 1.0))
			draw_circle(Vector2(0, -22), pulse * 0.45, Color(1, 1, 1))
	for b in bolts:
		var a = b[0]
		var z = b[1]
		var col = Color(1.0, 0.9, 0.5) if kind == "turret" else Color(0.7, 0.95, 1.0)
		if kind == "turret":
			draw_line(a, z, col, 3.0)
		else:
			var pts = PackedVector2Array([a])
			var steps = 5
			for i in range(1, steps):
				var p = a.lerp(z, float(i) / steps) + Vector2(randf_range(-9, 9), randf_range(-9, 9))
				pts.append(p)
			pts.append(z)
			draw_polyline(pts, col, 3.0)
			draw_polyline(pts, Color(1, 1, 1), 1.2)
