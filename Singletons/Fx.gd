extends Node
# Gore + juice: pooled blood/gib/spark particles, floor splatter decals, screen shake and flashes.
# All calls are safe when no game scene is running (they simply do nothing).

const BLOOD_COLORS = [Color(0.35, 0.9, 0.25), Color(0.85, 0.2, 0.95), Color(0.85, 0.05, 0.12),
	Color(0.2, 0.8, 0.95), Color(1.0, 0.5, 0.1)]
const MAX_DECALS = 160
const PARTICLE_POOL = 64

var layer_floor = null     # decals, drawn right above the map
var layer_top = null       # particles, drawn above everything in the world
var decal_tex = []
var decals = []
var decal_i = 0
var parts = []
var impacts = []
var impact_i = 0
var part_i = 0
var shake_amp = 0.0
var shake_t = 0.0
var shake_dur = 0.01
var rng = RandomNumberGenerator.new()

func _ready():
	rng.randomize()
	_make_decal_textures()

func _process(delta):
	if shake_t > 0.0:
		shake_t -= delta
		var cam = get_viewport().get_camera_2d()
		if cam != null:
			var k = clamp(shake_t / shake_dur, 0.0, 1.0)
			cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake_amp * k
		if shake_t <= 0.0 and cam != null:
			cam.offset = Vector2.ZERO

# ---------------------------------------------------------------- setup ---
func setup_for_scene(game_scene):
	# called by game_scene._ready
	for n in [layer_floor, layer_top]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	decals.clear()
	parts.clear()
	impacts.clear()
	impact_i = 0
	decal_i = 0
	part_i = 0
	layer_floor = Node2D.new()
	layer_floor.name = "FxFloor"
	game_scene.add_child(layer_floor)
	game_scene.move_child(layer_floor, game_scene.get_node("Map").get_index() + 1)
	layer_top = Node2D.new()
	layer_top.name = "FxTop"
	game_scene.add_child(layer_top)
	game_scene.move_child(layer_top, game_scene.get_node("Bullets").get_index() + 1)
	for i in range(PARTICLE_POOL):
		var p = CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.local_coords = false
		layer_top.add_child(p)
		parts.append(p)

	for i in range(40):
		var im = Node2D.new()
		im.set_script(load("res://Scenes/FX/impact_fx.gd"))
		im.visible = false
		im.set_process(false)
		layer_top.add_child(im)
		impacts.append(im)

func impact(pos, color, dir = Vector2.ZERO, kind = "hit"):
	if not _ok() or impacts.is_empty():
		return
	var im = impacts[impact_i]
	impact_i = (impact_i + 1) % impacts.size()
	im.fire(pos, color, dir, kind)

func clear_decals():
	for d in decals:
		if is_instance_valid(d):
			d.queue_free()
	decals.clear()
	decal_i = 0

func _ok():
	return layer_top != null and is_instance_valid(layer_top) and layer_top.is_inside_tree()

func color_for_enemy(id):
	return BLOOD_COLORS[int(str(id)) % BLOOD_COLORS.size()]

# ---------------------------------------------------------------- decals --
func _make_decal_textures():
	for v in range(6):
		var img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
		var blobs = []
		for i in range(rng.randi_range(3, 6)):
			blobs.append([Vector2(12, 12) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 5), rng.randf_range(2.5, 6.5)])
		for i in range(rng.randi_range(4, 8)):
			blobs.append([Vector2(12, 12) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7, 11), rng.randf_range(0.8, 1.8)])
		for y in range(24):
			for x in range(24):
				var inside = false
				for b in blobs:
					if Vector2(x, y).distance_to(b[0]) <= b[1]:
						inside = true
						break
				if inside:
					var edge = Vector2(x, y).distance_to(Vector2(12, 12)) / 12.0
					var shade = 1.0 - 0.25 * edge
					img.set_pixel(x, y, Color(shade, shade, shade, 1))
		decal_tex.append(ImageTexture.create_from_image(img))

func splat(pos, color, size = 1.0):
	if not _ok():
		return
	var s
	if decals.size() < MAX_DECALS:
		s = Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer_floor.add_child(s)
		decals.append(s)
	else:
		s = decals[decal_i]
		decal_i = (decal_i + 1) % MAX_DECALS
	s.texture = decal_tex[rng.randi() % decal_tex.size()]
	s.position = pos
	s.rotation = rng.randf() * TAU
	s.scale = Vector2.ONE * size * rng.randf_range(1.2, 2.2)
	s.modulate = Color(color.r * 0.65, color.g * 0.65, color.b * 0.65, 0.9)

# ------------------------------------------------------------- particles --
func _burst(pos, dir, color, amount, speed_min, speed_max, spread_deg, life, size_min, size_max, gravity = Vector2.ZERO, damp = 120.0):
	if not _ok():
		return
	var p = parts[part_i]
	part_i = (part_i + 1) % parts.size()
	p.emitting = false
	p.restart()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.global_position = pos
	p.direction = dir if dir != Vector2.ZERO else Vector2.RIGHT
	p.spread = spread_deg
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.gravity = gravity
	p.damping_min = damp * 0.6
	p.damping_max = damp * 1.2
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	p.color = color
	var g = Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	p.color_ramp = g
	p.emitting = true

func blood(pos, dir, color, amount = 10):
	_burst(pos, dir, color, amount, 80, 260, 45.0, 0.45, 2.0, 4.5)
	if rng.randf() < 0.55:
		splat(pos + dir * rng.randf_range(4, 18), color, 0.6)

# player's shot / swing lands on an enemy: bigger spray in the enemy's blood colour
func enemy_hit(pos, dir, color):
	impact(pos, color, dir, "hit")
	_burst(pos, dir, color, 12, 90, 300, 55.0, 0.5, 2.5, 5.5)
	_burst(pos, dir, color.lightened(0.5), 5, 60, 180, 80.0, 0.3, 1.5, 3.0, Vector2.ZERO, 260.0)
	if rng.randf() < 0.55:
		splat(pos + dir * rng.randf_range(4, 18), color, 0.6)

# an enemy fires: coloured muzzle flash puff
func enemy_fire(pos, dir, color):
	impact(pos, color.lightened(0.3), dir, "flash")
	_burst(pos, dir, color.lightened(0.35), 9, 110, 260, 32.0, 0.28, 2.5, 5.0, Vector2.ZERO, 380.0)
	_burst(pos, dir, Color(1, 1, 1), 3, 50, 140, 22.0, 0.16, 2.0, 3.5, Vector2.ZERO, 300.0)

# an enemy hits the player in melee: red claw sparks + enemy-coloured shards
func melee_hit(pos, dir, color):
	impact(pos, color, dir, "slash")
	_burst(pos, dir, Color(1.0, 0.3, 0.25), 12, 100, 280, 70.0, 0.32, 2.5, 4.5, Vector2.ZERO, 330.0)
	_burst(pos, dir, color.lightened(0.3), 6, 60, 190, 100.0, 0.35, 2.0, 3.5, Vector2.ZERO, 250.0)
	shake(3.0, 0.1)

func portal(pos, color, dur = 1.0, radius = 36.0, parent = null):
	var p = Node2D.new()
	p.set_script(load("res://Scenes/FX/portal_fx.gd"))
	p.setup(color, dur, radius)
	if parent == null:
		parent = layer_top if _ok() else null
	if parent == null:
		return null
	parent.add_child(p)
	p.position = pos if parent == layer_top else Vector2.ZERO
	return p

func hit_spark(pos, dir):
	_burst(pos, -dir, Color(1.0, 0.9, 0.5), 6, 120, 280, 60.0, 0.22, 1.5, 3.0, Vector2.ZERO, 300.0)

func muzzle(pos, dir):
	_burst(pos, dir, Color(1.0, 0.75, 0.3), 5, 90, 220, 28.0, 0.12, 2.0, 3.5, Vector2.ZERO, 500.0)

func death(pos, color, big = 1.0):
	var n = int(14 * big)
	_burst(pos, Vector2.RIGHT, color, n, 60, 300 * big, 180.0, 0.7, 2.5, 5.5 * big)
	# darker chunks
	_burst(pos, Vector2.RIGHT, color.darkened(0.55), int(7 * big), 40, 210 * big, 180.0, 0.9, 4.0, 7.0 * big, Vector2.ZERO, 160.0)
	for i in range(int(3 * big)):
		splat(pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2, 26 * big), color, rng.randf_range(0.7, 1.3) * big)
	AudioManager.play("enemy_die", -3.0)
	AudioManager.play("splat", -5.0)

func explosion(pos, radius):
	_burst(pos, Vector2.RIGHT, Color(1.0, 0.55, 0.1), 28, 80, radius * 2.5, 180.0, 0.5, 3.0, 7.0, Vector2.ZERO, 200.0)
	_burst(pos, Vector2.RIGHT, Color(1.0, 0.95, 0.6), 12, 40, radius * 1.5, 180.0, 0.3, 4.0, 8.0, Vector2.ZERO, 300.0)
	shake(5.0, 0.2)
	AudioManager.play("explosion", -2.0)

func pickup(pos, color):
	_burst(pos, Vector2.UP, color, 12, 40, 160, 180.0, 0.45, 2.0, 4.0, Vector2.ZERO, 200.0)

func boss_death(pos, color):
	for i in range(6):
		var off = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 70)
		death(pos + off, color, 2.0)
		explosion(pos + off, 90)
	shake(14.0, 0.8)
	AudioManager.play("boss_die")

# ---------------------------------------------------------------- shake ---
func shake(amount, duration = 0.15):
	if amount >= shake_amp * clamp(shake_t / shake_dur, 0.0, 1.0):
		shake_amp = amount
		shake_t = duration
		shake_dur = duration

# ----------------------------------------------------------- helpers ------
var _glow = null
func glow_texture():
	if _glow == null:
		var g = Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var t = GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 96
		t.height = 96
		_glow = t
	return _glow

func float_text(pos, text, color = Color.WHITE):
	if not _ok():
		return
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", load("res://Assets/Fonts/PixelCustom/pixel_clean_zero.ttf"))
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	l.position = pos - Vector2(80, 0)
	l.size = Vector2(160, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 50
	layer_top.add_child(l)
	var tw = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 70, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)

func ring(pos, radius, color, duration = 0.5):
	if not _ok():
		return
	var r = Node2D.new()
	r.set_script(load("res://Scenes/Players/ring_fx.gd"))
	r.radius = radius
	r.color = color
	r.duration = duration
	r.position = pos
	layer_top.add_child(r)
