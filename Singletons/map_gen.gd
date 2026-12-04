extends RefCounted
# Random level layouts on the 31 x 20 tile map (tile = 64 px, border = 1 tile of wall).
# Kinds: "arena" (no obstacles - boss waves), "rooms" (BSP rooms with wide doors),
#        "hall" (long floors / hallways with staggered gaps), "church" (4-fold symmetric nave with chapels),
#        "grove" (left/right symmetric pillar clusters).
# generate() returns {grid, kind, start}; grid[y * COLS + x] == 1 means wall.

const COLS = 31
const ROWS = 20
const KINDS = ["rooms", "hall", "church", "grove"]
static var force_kind = ""    # tools/screenshot.gd uses this to preview one layout

static func generate(wave, rng, last_kind = ""):
	if wave >= 20 or wave == 10 or wave <= 1:    # boss waves and the first level are completely open
		return _finish(_blank(), "arena", rng)
	var kinds = KINDS.duplicate()
	kinds.erase(last_kind)
	if force_kind != "":
		kinds = [force_kind]
	for attempt in range(12):
		var kind = kinds[rng.randi() % kinds.size()]
		var g = _blank()
		match kind:
			"rooms": _rooms(g, rng, 1, 1, COLS - 2, ROWS - 2, 0)
			"hall": _hall(g, rng)
			"church": _church(g, rng)
			"grove": _grove(g, rng)
		var res = _finish(g, kind, rng)
		if res["free_ratio"] >= 0.6:
			return res
	return _finish(_blank(), "arena", rng)

static func _blank():
	var g = PackedByteArray()
	g.resize(COLS * ROWS)
	g.fill(0)
	for x in range(COLS):
		g[x] = 1
		g[(ROWS - 1) * COLS + x] = 1
	for y in range(ROWS):
		g[y * COLS] = 1
		g[y * COLS + COLS - 1] = 1
	return g

static func _wl(g, x, y, v = 1):
	if x >= 1 and x <= COLS - 2 and y >= 1 and y <= ROWS - 2:
		g[y * COLS + x] = v

static func _put4(g, x, y):
	_wl(g, x, y)
	_wl(g, COLS - 1 - x, y)
	_wl(g, x, ROWS - 1 - y)
	_wl(g, COLS - 1 - x, ROWS - 1 - y)

static func _put2(g, x, y):
	_wl(g, x, y)
	_wl(g, COLS - 1 - x, y)

# ---------------------------------------------------------------- layouts --
static func _rooms(g, rng, x0, y0, x1, y1, depth):
	var w = x1 - x0 + 1
	var h = y1 - y0 + 1
	var can_v = w >= 19
	var can_h = h >= 15
	if (not can_v and not can_h) or (depth >= 1 and rng.randf() < 0.45) or depth >= 2:
		return
	var vertical = can_v and (not can_h or w >= h * 1.3 or rng.randf() < 0.4)
	if vertical:
		var wx = rng.randi_range(x0 + 6, x1 - 6)
		for y in range(y0, y1 + 1):
			_wl(g, wx, y)
		_door_v(g, rng, wx, y0, y1)
		if h >= 14:
			_door_v(g, rng, wx, y0, y1)
		_rooms(g, rng, x0, y0, wx - 1, y1, depth + 1)
		_rooms(g, rng, wx + 1, y0, x1, y1, depth + 1)
	else:
		var wy = rng.randi_range(y0 + 5, y1 - 5)
		for x in range(x0, x1 + 1):
			_wl(g, x, wy)
		_door_h(g, rng, wy, x0, x1)
		if w >= 20:
			_door_h(g, rng, wy, x0, x1)
		_rooms(g, rng, x0, y0, x1, wy - 1, depth + 1)
		_rooms(g, rng, x0, wy + 1, x1, y1, depth + 1)

static func _door_v(g, rng, wx, y0, y1):
	var size = rng.randi_range(4, 6)
	var top = rng.randi_range(y0, max(y0, y1 - size + 1))
	for y in range(top, top + size):
		_wl(g, wx, y, 0)

static func _door_h(g, rng, wy, x0, x1):
	var size = rng.randi_range(5, 7)
	var left = rng.randi_range(x0, max(x0, x1 - size + 1))
	for x in range(left, left + size):
		_wl(g, x, wy, 0)

static func _hall(g, rng):
	# 2 or 3 long "floors"; every floor wall has a wide gap, gaps alternate between the ends
	var ys = [6, 12] if rng.randf() < 0.5 else [5, 10, 15]
	var left_first = rng.randf() < 0.5
	var i = 0
	for wy in ys:
		var gap_w = rng.randi_range(5, 7)
		var at_left = (i % 2 == 0) == left_first
		var gx = 1 if at_left else COLS - 1 - gap_w
		for x in range(1, COLS - 1):
			_wl(g, x, wy)
		for x in range(gx, gx + gap_w):
			_wl(g, x, wy, 0)
		# a second, narrow shortcut in the middle on some floors
		if rng.randf() < 0.5:
			var mx = rng.randi_range(10, 18)
			for x in range(mx, mx + 4):
				_wl(g, x, wy, 0)
		# pillars to walk around
		var py = wy + 3 if wy + 3 < ROWS - 2 else wy - 3
		for px in range(rng.randi_range(5, 8), COLS - 3, rng.randi_range(9, 12)):
			_wl(g, px, py)
			if rng.randf() < 0.5:
				_wl(g, px + 1, py)
		i += 1

static func _church(g, rng):
	# nave with two rows of pillars, four chapels in the corners (door towards the nave and the side)
	var cw = rng.randi_range(7, 9)       # chapel width
	var ch = rng.randi_range(5, 6)       # chapel height
	for x in range(1, cw + 2):
		_put4(g, x, ch + 1)
	for y in range(1, ch + 2):
		_put4(g, cw + 1, y)
	# doors (3 wide) in both chapel walls
	var dy = rng.randi_range(2, ch - 2)
	for y in range(dy, dy + 3):
		_wl(g, cw + 1, y, 0); _wl(g, COLS - 1 - (cw + 1), y, 0)
		_wl(g, cw + 1, ROWS - 1 - y, 0); _wl(g, COLS - 1 - (cw + 1), ROWS - 1 - y, 0)
	var dx = rng.randi_range(2, cw - 3)
	for x in range(dx, dx + 3):
		_wl(g, x, ch + 1, 0); _wl(g, COLS - 1 - x, ch + 1, 0)
		_wl(g, x, ROWS - 1 - (ch + 1), 0); _wl(g, COLS - 1 - x, ROWS - 1 - (ch + 1), 0)
	# pillars flanking the nave
	var px0 = cw + 3
	for x in [px0, px0 + 2, px0 + 4]:
		if x < 14:
			_put4(g, x, ch + 3)
			_put4(g, x, ch + 5 if ch + 5 < 9 else ch + 4)

static func _grove(g, rng):
	# left/right symmetric clusters of pillars (1x1, 2x1, 2x2, L shapes)
	var n = rng.randi_range(5, 7)
	for i in range(n):
		var x = rng.randi_range(4, 13)
		var y = rng.randi_range(2, ROWS - 3)
		if abs(y - 9.5) < 2.5 and x < 7:
			continue       # keep the spawn side open
		var shape = rng.randi_range(0, 3)
		var cells = [[0, 0]]
		if shape == 1: cells = [[0, 0], [1, 0]]
		elif shape == 2: cells = [[0, 0], [1, 0], [0, 1], [1, 1]]
		elif shape == 3: cells = [[0, 0], [1, 0], [0, 1]]
		for c in cells:
			_put2(g, x + c[0], y + c[1])

# ---------------------------------------------------------------- finish --
static func _finish(g, kind, rng):
	var start = Vector2i(4, 9)
	# the spawn area is always open
	for y in range(start.y - 2, start.y + 3):
		for x in range(start.x - 2, start.x + 3):
			_wl(g, x, y, 0)
	# unreachable pockets become wall
	var seen = PackedByteArray()
	seen.resize(COLS * ROWS)
	seen.fill(0)
	var stack = [start]
	seen[start.y * COLS + start.x] = 1
	while not stack.is_empty():
		var c = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n = c + d
			if n.x < 0 or n.y < 0 or n.x >= COLS or n.y >= ROWS:
				continue
			var i = n.y * COLS + n.x
			if g[i] == 0 and seen[i] == 0:
				seen[i] = 1
				stack.append(n)
	var free = 0
	for i in range(COLS * ROWS):
		if g[i] == 0:
			if seen[i] == 0:
				g[i] = 1
			else:
				free += 1
	return {"grid": g, "kind": kind, "start": start, "free_ratio": float(free) / float(COLS * ROWS)}
