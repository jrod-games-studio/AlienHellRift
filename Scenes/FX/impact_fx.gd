extends Node2D
# Pooled hit effect: expanding ring + radial streaks ("hit"), crossing claw slashes ("slash"), small flash ring ("flash").

var t = 99.0
var dur = 0.24
var kind = "hit"
var col = Color.WHITE
var dir = Vector2.RIGHT
var seed_v = 0.0

func fire(pos, c, d, k):
	position = pos
	col = c
	dir = d if d != Vector2.ZERO else Vector2.RIGHT
	kind = k
	t = 0.0
	dur = 0.26 if k != "flash" else 0.18
	seed_v = randf() * TAU
	visible = true
	set_process(true)

func _process(delta):
	t += delta
	if t >= dur:
		visible = false
		set_process(false)
		return
	queue_redraw()

func _draw():
	var p = clamp(t / dur, 0.0, 1.0)
	var fade = 1.0 - p
	match kind:
		"hit":
			draw_circle(Vector2.ZERO, 12.0 * fade + 3.0, Color(1, 1, 1, 0.55 * fade))
			draw_arc(Vector2.ZERO, 6.0 + 26.0 * p, 0.0, TAU, 20, Color(col.r, col.g, col.b, fade), 4.0 * fade + 1.0)
			for i in range(8):
				var a = seed_v + i * TAU / 8.0
				var v = Vector2.from_angle(a)
				draw_line(v * (10.0 + 14.0 * p), v * (18.0 + 26.0 * p), Color(col.r, col.g, col.b, fade), 3.0 * fade + 1.0)
		"slash":
			var a0 = dir.angle() + 0.9
			for s in [0.0, 1.6]:
				var v = Vector2.from_angle(a0 + s)
				draw_line(-v * (14.0 + 10.0 * p), v * (14.0 + 10.0 * p), Color(1.0, 0.25, 0.2, fade), 5.0 * fade + 1.0)
				draw_line(-v * 10.0, v * 10.0 * (1.0 + p), Color(1, 1, 1, fade), 2.0)
		_:
			draw_circle(Vector2.ZERO, 9.0 * fade + 2.0, Color(col.r, col.g, col.b, 0.7 * fade))
			draw_arc(Vector2.ZERO, 5.0 + 14.0 * p, 0.0, TAU, 16, Color(1, 1, 1, fade), 2.0)
