extends RefCounted
# Shared plasma-ball drawing used by every portal (enemy spawn, hero arrival/exit, final escape portal).

static func _blob(R, wob, phase, t, n = 28):
	var pts = PackedVector2Array()
	for i in range(n):
		var a = TAU * i / n
		var r = R * (1.0 + wob * sin(a * 3.0 + t * 5.0 + phase) + wob * 0.6 * sin(a * 5.0 - t * 7.0 + phase * 2.0) + wob * 0.4 * sin(a * 2.0 + t * 3.0))
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts

# a boiling ball of plasma: wobbling blob, swirling lobes inside, crackling filaments
static func draw(ci, R, t, seed_v, color):
	var c1 = color
	var c2 = color.lightened(0.5)
	var c3 = color.darkened(0.2)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.8, 1.0))
	ci.draw_circle(Vector2.ZERO, R * 1.35, Color(c1.r, c1.g, c1.b, 0.12))
	ci.draw_colored_polygon(_blob(R * 1.15, 0.1, 0.0, t), Color(c1.r, c1.g, c1.b, 0.25))
	ci.draw_colored_polygon(_blob(R * 0.95, 0.12, 1.3, t), Color(c3.r, c3.g, c3.b, 0.7))
	ci.draw_colored_polygon(_blob(R * 0.72, 0.16, 2.6, t), Color(c1.r, c1.g, c1.b, 0.7))
	ci.draw_colored_polygon(_blob(R * 0.45, 0.2, 4.0, t), Color(c2.r, c2.g, c2.b, 0.75))
	for i in range(9):
		var a = seed_v + t * (2.0 + (i % 3) * 1.1) * (1.0 if i % 2 == 0 else -1.0) + i * 0.7
		var rr = R * (0.15 + 0.55 * (0.5 + 0.5 * sin(t * 2.5 + i * 1.7)))
		var c = [c2, c1, c3][i % 3]
		ci.draw_circle(Vector2(cos(a), sin(a)) * rr, R * (0.14 + 0.06 * sin(t * 6.0 + i)), Color(c.r, c.g, c.b, 0.6))
	for k in range(3):
		var a0 = seed_v + t * 1.5 + k * TAU / 3.0
		var pts = PackedVector2Array([Vector2.ZERO])
		for j in range(1, 5):
			var rr = R * 0.9 * j / 4.0
			var aa = a0 + sin(t * 9.0 + j * 2.0 + k) * 0.5
			pts.append(Vector2(cos(aa), sin(aa)) * rr)
		ci.draw_polyline(pts, Color(c2.r, c2.g, c2.b, 0.9), 2.0)
	ci.draw_circle(Vector2.ZERO, R * (0.14 + 0.04 * sin(t * 12.0)), Color(1, 1, 1, 0.85))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
