extends Node2D
# Temporary power-up dropped by enemies. Walk over it to activate.
# kinds: rage (fire rate), haste (speed), shield (absorbs damage), heal (instant hp)

const KINDS = {
	"rage":   {"color": Color(1.0, 0.5, 0.15), "name": "RAGE", "text": "FIRE RATE UP!"},
	"haste":  {"color": Color(0.3, 0.85, 1.0), "name": "HASTE", "text": "SPEED UP!"},
	"shield": {"color": Color(0.5, 0.6, 1.0), "name": "SHIELD", "text": "SHIELD!"},
	"heal":   {"color": Color(0.35, 0.95, 0.5), "name": "HEAL", "text": "HEALED!"},
}
const LIFETIME = 14.0

var kind = "rage"
var age = 0.0
var taken = false

static func random_kind():
	var r = randf()
	if r < 0.3:
		return "rage"
	if r < 0.6:
		return "haste"
	if r < 0.85:
		return "shield"
	return "heal"

func _ready():
	var info = KINDS[kind]
	var spr = Sprite2D.new()
	spr.name = "Icon"
	spr.texture = load("res://Assets/Powerups/" + kind + ".png")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.9, 0.9)
	add_child(spr)
	var glow = Sprite2D.new()
	glow.name = "Glow"
	glow.texture = Fx.glow_texture()
	glow.modulate = Color(info["color"].r, info["color"].g, info["color"].b, 0.7)
	glow.scale = Vector2(1.3, 1.3)
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	glow.show_behind_parent = true
	add_child(glow)
	var area = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2   # player layer
	var cs = CollisionShape2D.new()
	var sh = CircleShape2D.new()
	sh.radius = 42.0
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(_on_body)
	add_child(area)
	z_index = 5

func _process(delta):
	age += delta
	var spr = $Icon
	spr.position.y = sin(age * 4.0) * 4.0
	$Glow.scale = Vector2.ONE * (1.3 + sin(age * 6.0) * 0.12)
	if age > LIFETIME - 4.0:
		modulate.a = 0.4 + 0.6 * abs(sin(age * 10.0))
	if age >= LIFETIME or GameData.flag_game_lost or GameData.flag_game_won:
		queue_free()

func _on_body(body):
	if taken or not ("type" in body) or body.type != "player":
		return
	taken = true
	body.give_buff(kind)
	Fx.pickup(global_position, KINDS[kind]["color"])
	Fx.float_text(global_position + Vector2(0, -30), Loc.t(KINDS[kind]["text"]), KINDS[kind]["color"])
	AudioManager.play("heal" if kind == "heal" else ("shield" if kind == "shield" else "powerup"))
	queue_free()
