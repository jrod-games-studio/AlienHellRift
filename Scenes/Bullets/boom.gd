extends Node2D
# Short-lived explosion ring, created by exploding bullets.
var radius = 60.0
var life = 0.0
const DURATION = 0.3

func _process(delta):
	life += delta
	queue_redraw()
	if life >= DURATION:
		queue_free()

func _draw():
	var t = clamp(life / DURATION, 0.0, 1.0)
	var r = radius * (0.35 + 0.65 * t)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.55, 0.15, 0.45 * (1.0 - t)))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.9, 0.5, 0.9 * (1.0 - t)), 3.0)
