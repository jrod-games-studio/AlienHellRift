extends Node2D
const PlasmaDraw = preload("res://Scenes/FX/plasma_draw.gd")
# The way out of hell. Appears where the final boss dies; touching it ends the run (victory).

var t = 0.0
var entered = false
var grow = 0.0
const RADIUS = 110.0

func _ready():
	z_index = 4
	var area = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs = CollisionShape2D.new()
	var sh = CircleShape2D.new()
	sh.radius = RADIUS * 0.55
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(_on_body)
	area.name = "Area"
	add_child(area)
	var glow = Sprite2D.new()
	glow.texture = Fx.glow_texture()
	glow.modulate = Color(0.5, 0.9, 1.0, 0.6)
	glow.scale = Vector2(4.0, 4.0)
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	glow.show_behind_parent = true
	add_child(glow)
	AudioManager.play("portal_open")

func _process(delta):
	t += delta
	grow = min(1.0, grow + delta * 0.8)
	if grow >= 0.9 and not entered:
		for b in $Area.get_overlapping_bodies():
			_on_body(b)
	queue_redraw()
	if int(t * 10) % 4 == 0 and randf() < 0.4:
		Fx.pickup(global_position + Vector2.from_angle(randf() * TAU) * RADIUS * grow, Color(0.6, 0.95, 1.0))
	if fmod(t, 1.0) < delta:
		AudioManager.play("portal_hum", -8.0)

func _draw():
	PlasmaDraw.draw(self, RADIUS * grow, t, 1.7, Color(0.3, 0.72, 1.0))

func _on_body(body):
	if entered or grow < 0.9 or not ("type" in body) or body.type != "player":
		return
	entered = true
	AudioManager.play("victory")
	Fx.float_text(global_position, Loc.t("ESCAPE!"), Color(0.7, 0.95, 1.0))
	GameData.flag_game_won = true
