extends RefCounted
# Dress room: per hero colour tints (hair / outfit / pants through a shader mask) and pixel accessories that are
# composited onto the hero sheet at runtime (head item, face item, chest symbol).

const SHADER = preload("res://Assets/Shaders/dress.gdshader")
const SAVE_PATH = "user://dress.cfg"
const ANIMS = [["idle", 4, 5.0], ["walk", 6, 10.0], ["attack", 4, 14.0], ["walk_attack", 6, 10.0]]

const HAIR_COLORS = [Color(0.24, 0.16, 0.12), Color(0.1, 0.09, 0.11), Color(0.9, 0.78, 0.43), Color(0.82, 0.39, 0.16), Color(0.92, 0.92, 0.95),
	Color(1.0, 0.43, 0.7), Color(0.27, 0.51, 1.0), Color(0.31, 0.9, 0.47), Color(0.67, 0.31, 0.94), Color(0.86, 0.16, 0.2)]
const CLOTH_COLORS = [Color(0.16, 0.14, 0.19), Color(0.92, 0.92, 0.95), Color(0.84, 0.18, 0.22), Color(0.98, 0.55, 0.16), Color(0.98, 0.84, 0.24),
	Color(0.24, 0.78, 0.4), Color(0.24, 0.78, 0.9), Color(0.24, 0.4, 0.9), Color(0.59, 0.27, 0.86), Color(1.0, 0.47, 0.75), Color(0.86, 0.7, 0.2)]
const HEAD_NAMES = ["Crown", "Party hat", "Traffic cone", "Rubber duck", "Cowboy hat", "Halo", "Devil horns", "Flower pot"]
const FACE_NAMES = ["Shades", "Clown nose", "Moustache", "Mask", "Nerd glasses", "Disguise"]
const CHEST_NAMES = ["Skull", "Heart", "Star", "Alien", "Smiley", "Pizza", "Eye", "Cat", "Logo alien", "Pentagram"]
const DEFAULT_CHEST = {"2": 9, "4": 10}     # symbol file of the "orig" look: jrxd logo alien, voozaah pentagram (hero ids)
# chest value: 0 = orig (hero default symbol), 1 = none, k >= 2 = symbol file k - 1
const FRAME_H = 76                          # 64 + 12 empty rows on top for tall head items
const KEYS = ["hair", "top", "pants", "chest", "head", "face"]

static var meta = null
static var choices = {}
static var _loaded = false
static var _cache = {}
static var current_id = "1"      # hero being dressed / re-selected when returning
static var returning = false

static func _meta():
	if meta == null:
		var f = FileAccess.open("res://Assets/Heroes/dress_meta.json", FileAccess.READ)
		meta = JSON.parse_string(f.get_as_text())
	return meta

static func _load():
	if _loaded:
		return
	_loaded = true
	var cf = ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		for sec in cf.get_sections():
			var d = {}
			for k in KEYS:
				d[k] = int(cf.get_value(sec, k, 0))
			choices[sec] = d

static func get_choice(id):
	_load()
	id = str(id)
	if not choices.has(id):
		var d = {}
		for k in KEYS:
			d[k] = 0
		choices[id] = d
	return choices[id]

static func set_choice(id, key, value):
	get_choice(id)[key] = value
	save()

static func reset(id):
	for k in KEYS:
		get_choice(id)[k] = 0
	save()

static func randomize_choice(id):
	var c = get_choice(id)
	c["hair"] = randi() % (HAIR_COLORS.size() + 1)
	c["top"] = randi() % (CLOTH_COLORS.size() + 1)
	c["pants"] = randi() % (CLOTH_COLORS.size() + 1)
	c["chest"] = randi() % (CHEST_NAMES.size() + 2)
	c["head"] = randi() % (HEAD_NAMES.size() + 1)
	c["face"] = randi() % (FACE_NAMES.size() + 1)
	save()

static func save():
	var cf = ConfigFile.new()
	for sec in choices.keys():
		for k in KEYS:
			cf.set_value(sec, k, choices[sec][k])
	cf.save(SAVE_PATH)

static func _folder(id):
	return GameData.player_data[str(id)]["folder"]

static func chest_file(id):
	var v = int(get_choice(id)["chest"])
	if v == 0:
		return int(DEFAULT_CHEST.get(str(id), 0))
	if v == 1:
		return 0
	return v - 1

static func _signature(id):
	var c = get_choice(id)
	return str(id) + "|" + str(chest_file(id)) + "|" + str(c["head"]) + "|" + str(c["face"])

# the hero sheet (+ matching mask sheet) with the chosen accessories drawn in
static func sheets(id):
	var sig = _signature(id)
	if _cache.has(sig):
		return _cache[sig]
	var folder = _folder(id)
	var sheet = (load("res://Assets/Heroes/" + folder + "/sheet.png") as Texture2D).get_image()
	var mask = (load("res://Assets/Heroes/" + folder + "/mask.png") as Texture2D).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	mask.convert(Image.FORMAT_RGBA8)
	var c = get_choice(id)
	var anchors = _meta()["anchors"][folder]
	var idx = 0
	var row = 0
	for a in ANIMS:
		for i in range(a[1]):
			var an = anchors[idx]
			var origin = Vector2i(i * 64, row * FRAME_H)
			var hx = int(an[0]); var hy = int(an[1]); var ry = int(an[3])
			if chest_file(id) > 0:
				_stamp(sheet, mask, "chest_" + str(chest_file(id)), origin, int(an[4]), int(an[5]), 0.5, 0.5, 0)
			if c["face"] > 0:
				_stamp(sheet, mask, "face_" + str(c["face"]), origin, hx, hy + 1, 0.5, 0.5, 0)
			if c["head"] > 0:
				var lift = 3 if c["head"] == 6 else 0
				_stamp(sheet, mask, "head_" + str(c["head"]), origin, hx, hy - ry + 3 - lift, 0.5, 1.0, 0)
			idx += 1
		row += 1
	var out = {"sheet": ImageTexture.create_from_image(sheet), "mask": ImageTexture.create_from_image(mask)}
	_cache[sig] = out
	return out

static func _stamp(sheet, mask, name, origin, cx, cy, ax, ay, _unused):
	var tex = load("res://Assets/Dress/" + name + ".png") as Texture2D
	var src = tex.get_image()
	src.convert(Image.FORMAT_RGBA8)
	var dst = origin + Vector2i(cx - int(src.get_width() * ax), cy - int(src.get_height() * ay))
	var rect = Rect2i(Vector2i.ZERO, src.get_size())
	sheet.blend_rect(src, rect, dst)
	var black = Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	black.fill(Color(0, 0, 0, 1))
	mask.blit_rect_mask(black, src, rect, dst)

static func frames(id):
	var tex = sheets(id)["sheet"]
	var sf = SpriteFrames.new()
	sf.remove_animation("default")
	var row = 0
	for a in ANIMS:
		sf.add_animation(a[0])
		sf.set_animation_loop(a[0], a[0] != "attack")
		sf.set_animation_speed(a[0], a[2])
		for i in range(a[1]):
			var at = AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 64, row * FRAME_H, 64, FRAME_H)
			sf.add_frame(a[0], at)
		row += 1
	return sf

static func material(id):
	var c = get_choice(id)
	var folder = _folder(id)
	var tags = _meta()["tags"][folder]
	var m = ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mask_tex", sheets(id)["mask"])
	var pal = [["hair", HAIR_COLORS], ["top", CLOTH_COLORS], ["pants", CLOTH_COLORS]]
	for p in pal:
		var k = p[0]
		var v = int(c[k])
		var col = Color(0, 0, 0, 0)
		if v > 0:
			col = p[1][v - 1]
			col.a = 1.0
		m.set_shader_parameter(k + "_t", col)
		var t = tags[k]
		m.set_shader_parameter(k + "_ref", Vector3(t[0] / 255.0, t[1] / 255.0, t[2] / 255.0))
	return m

static func portrait(id):
	var at = AtlasTexture.new()
	at.atlas = sheets(id)["sheet"]
	at.region = Rect2(0, 0, 64, FRAME_H)
	return at
