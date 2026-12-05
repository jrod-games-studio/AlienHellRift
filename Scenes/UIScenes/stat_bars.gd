extends Control
# Shop: the hero's primary stats as bars.
#   warm colour = the hero's own value (base + hero bonus + levels)
#   green       = what items add
#   red         = what items take away (drawn over the end of the bar)
# animate_to() lets the bars grow / shrink after a purchase and pops "+9" / "-6" next to them.

# the stats that make the heroes different (Singletons/Content/heroes.gd)
const KEYS = ["hp_max", "damage", "melee_damage", "ranged_damage", "elemental_damage", "attack_speed",
	"crit_chance", "armor", "dodge", "speed", "range", "luck", "harvesting"]
# value range of every bar (caps of the game rules where there is one)
const RANGES = {
	"hp_max": [0, 100], "damage": [-30, 100], "melee_damage": [-10, 30], "ranged_damage": [-10, 30],
	"elemental_damage": [-10, 30], "attack_speed": [-50, 100], "crit_chance": [0, 100], "armor": [-30, 80],
	"dodge": [-30, 60], "speed": [-50, 80], "range": [-100, 200], "luck": [-30, 100], "harvesting": [-20, 80],
}
const ROW_H = 30
const ICON = 24
const LABEL_W = 128
const VALUE_W = 44
const COL_BASE = Color(0.95, 0.66, 0.32)
const COL_PLUS = Color(0.36, 0.92, 0.46)
const COL_MINUS = Color(1.0, 0.3, 0.28)
const COL_BG = Color(0.1, 0.04, 0.09)

var shown = {}      # key -> [base, plus, minus] currently drawn (animated)
var icons = {}
var _from = {}
var _to = {}


func _ready():
	custom_minimum_size = Vector2(0, KEYS.size() * ROW_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in KEYS:
		var p = "res://Assets/Stats/" + k + ".png"
		icons[k] = load(p) if ResourceLoader.exists(p) else null


# key -> [base, plus, minus] from the hero, the level and the bought items
static func compute() -> Dictionary:
	var out = {}
	var hero = GameData.player_data.get(str(GameData.player_id), {})
	var base_stats = GameData.player_data["base"]
	for k in KEYS:
		var b = float(base_stats.get(k, 0)) + float(hero.get(k, 0))
		if k == "hp_max":
			b += GameData.level
		out[k] = [b, 0.0, 0.0]
	for it in GameData.inventory.get_children():
		if not is_instance_valid(it) or it.type != "item":
			continue
		var d = GameData.item_data[it.id]
		for k in KEYS:
			var v = float(d.get(k, 0))
			if v > 0:
				out[k][1] += v
			elif v < 0:
				out[k][2] -= v
	return out


func set_values(v: Dictionary):
	shown = v.duplicate(true)
	queue_redraw()


# animates from the current bars to v; returns {key: change of the total}
func animate_to(v: Dictionary, duration := 0.6) -> Dictionary:
	var changes = {}
	_from = shown.duplicate(true)
	_to = v.duplicate(true)
	for k in KEYS:
		var a = _from.get(k, [0.0, 0.0, 0.0])
		var b = _to[k]
		var d = (b[0] + b[1] - b[2]) - (a[0] + a[1] - a[2])
		if abs(d) > 0.001:
			changes[k] = d
	var tw = create_tween()
	tw.tween_method(_blend, 0.0, 1.0, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in changes:
		_pop(k, changes[k])
	return changes


func _blend(t):
	for k in KEYS:
		var a = _from.get(k, [0.0, 0.0, 0.0])
		var b = _to[k]
		shown[k] = [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)]
	queue_redraw()


func row_center(k) -> Vector2:
	var i = KEYS.find(k)
	return global_position + Vector2(size.x - VALUE_W * 0.5, i * ROW_H + ROW_H * 0.5)


func _pop(k, d):
	var l = Label.new()
	l.text = ("+" if d > 0 else "") + GameData.fmt(snapped(d, 0.1))
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", COL_PLUS if d > 0 else COL_MINUS)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 20
	var i = KEYS.find(k)
	l.position = Vector2(size.x - VALUE_W - 70, i * ROW_H - 4)
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 26, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.5)
	tw.tween_callback(l.queue_free)


func _x(k, v, x0, x1):
	var r = RANGES[k]
	return x0 + (x1 - x0) * clamp((v - r[0]) / float(r[1] - r[0]), 0.0, 1.0)


func _draw():
	var font = get_theme_default_font()
	var fs = 15
	var x0 = ICON + 6 + LABEL_W
	var x1 = size.x - VALUE_W - 6
	for i in range(KEYS.size()):
		var k = KEYS[i]
		var y = i * ROW_H
		if icons.get(k) != null:
			draw_texture_rect(icons[k], Rect2(0, y + (ROW_H - ICON) * 0.5, ICON, ICON), false)
		var name = GameData.label(k).replace("%", "")
		draw_string_outline(font, Vector2(ICON + 6, y + ROW_H * 0.5 + fs * 0.35), name, HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 4, fs, 4, Color(0.1, 0, 0.05))
		draw_string(font, Vector2(ICON + 6, y + ROW_H * 0.5 + fs * 0.35), name, HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 4, fs, Color(0.95, 0.87, 0.8))
		# bar background + zero line
		var by = y + 7
		var bh = ROW_H - 14
		draw_rect(Rect2(x0 - 1, by - 1, x1 - x0 + 2, bh + 2), Color(0.3, 0.12, 0.16))
		draw_rect(Rect2(x0, by, x1 - x0, bh), COL_BG)
		var v = shown.get(k, [0.0, 0.0, 0.0])
		var base = v[0]
		var top = v[0] + v[1]
		var total = top - v[2]
		var xz = _x(k, 0.0, x0, x1)
		var xb = _x(k, base, x0, x1)
		var xt = _x(k, top, x0, x1)
		var xf = _x(k, total, x0, x1)
		draw_rect(Rect2(min(xz, xb), by, abs(xb - xz), bh), COL_BASE)
		draw_rect(Rect2(min(xz, xb), by, abs(xb - xz), 3), COL_BASE.lightened(0.35))
		if v[1] > 0.0:
			draw_rect(Rect2(min(xb, xt), by, abs(xt - xb), bh), COL_PLUS)
			draw_rect(Rect2(min(xb, xt), by, abs(xt - xb), 3), COL_PLUS.lightened(0.4))
		if v[2] > 0.0:
			# the part that items take away: striped red over the end of the bar
			var rx = min(xf, xt)
			var rw = abs(xt - xf)
			draw_rect(Rect2(rx, by, rw, bh), Color(COL_MINUS, 0.85))
			var sx = rx
			while sx < rx + rw:
				draw_line(Vector2(sx, by + bh), Vector2(min(sx + 5, rx + rw), by), Color(0.45, 0.05, 0.08), 1.0)
				sx += 5
		if RANGES[k][0] < 0:
			draw_line(Vector2(xz, by - 2), Vector2(xz, by + bh + 2), Color(1, 1, 1, 0.5), 1.0)
		draw_line(Vector2(xf, by - 3), Vector2(xf, by + bh + 3), Color(1, 1, 1), 2.0)
		# total value
		var col = Color(0.98, 0.92, 0.82)
		if total > base + 0.01:
			col = COL_PLUS
		elif total < base - 0.01:
			col = COL_MINUS
		# whole numbers stay whole while the bar animates
		var goal = _to.get(k, v)
		var goal_total = goal[0] + goal[1] - goal[2]
		var txt = str(int(round(total))) if abs(goal_total - round(goal_total)) < 0.001 else GameData.fmt(snapped(total, 0.1))
		draw_string_outline(font, Vector2(x1 + 6, y + ROW_H * 0.5 + fs * 0.4), txt, HORIZONTAL_ALIGNMENT_RIGHT, VALUE_W, fs + 2, 4, Color(0.1, 0, 0.05))
		draw_string(font, Vector2(x1 + 6, y + ROW_H * 0.5 + fs * 0.4), txt, HORIZONTAL_ALIGNMENT_RIGHT, VALUE_W, fs + 2, col)
