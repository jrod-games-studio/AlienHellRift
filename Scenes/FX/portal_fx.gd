extends Node2D
const PlasmaDraw = preload("res://Scenes/FX/plasma_draw.gd")
# Swirling plasma portal (drawn in code). Used for enemy spawns (child of the enemy) and for the hero arriving.
# open -> hold -> collapse over `dur` seconds, frees itself at the end.

var color = Color(0.6, 0.9, 1.0)
var dur = 1.0
var radius = 36.0
var t = 0.0
var seed_v = 0.0

func setup(c, d, r):
	color = c
	dur = d
	radius = r
	seed_v = randf() * TAU
	z_index = 4

func _process(delta):
	t += delta
	if t >= dur:
		queue_free()
		return
	queue_redraw()

func _open_amount():
	var p = t / dur
	if p < 0.3:
		return sin(p / 0.3 * PI * 0.5)           # opens
	if p > 0.8:
		return cos((p - 0.8) / 0.2 * PI * 0.5)   # collapses
	return 1.0

func _draw():
	var o = _open_amount()
	if o <= 0.01:
		return
	PlasmaDraw.draw(self, radius * o, t, seed_v, color)
