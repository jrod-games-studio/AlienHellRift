extends Node2D
# Expanding shock ring used by hero powers (and other effects).
var radius = 200.0
var color = Color.WHITE
var duration = 0.5
var t = 0.0

func _ready():
	z_index = 20

func _process(delta):
	t += delta
	queue_redraw()
	if t >= duration:
		queue_free()

func _draw():
	var k = clamp(t / duration, 0.0, 1.0)
	var r = radius * (1.0 - pow(1.0 - k, 3.0))
	var a = 1.0 - k
	draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, 0.10 * a))
	draw_arc(Vector2.ZERO, r, 0, TAU, 72, Color(color.r, color.g, color.b, 0.9 * a), 6.0 * a + 1.0)
	draw_arc(Vector2.ZERO, r * 0.86, 0, TAU, 72, Color(1, 1, 1, 0.5 * a), 2.0)
