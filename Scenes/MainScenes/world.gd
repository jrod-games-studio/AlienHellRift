extends RefCounted
# Cheap "physics" for everything except the player: tile wall grid, destroyable props and a
# spatial hash for enemies.  Enemies, bullets and coins are plain Node2Ds that ask this class.

const COLS = 31
const ROWS = 20
const TILE = 64.0
const HASH = 128.0

var grid = PackedByteArray()
var props = {}          # cell index -> prop node (blocks like a wall until destroyed)
var buckets = {}        # spatial hash of live enemies
var kind = "arena"
var wall_hp = {}        # cell index -> remaining hp of inner walls (outer border is indestructible)

func setup(g, map_kind):
	grid = g
	kind = map_kind
	props.clear()
	wall_hp.clear()

func bounds():
	return Rect2(TILE, TILE, (COLS - 2) * TILE, (ROWS - 2) * TILE)

func cell_index(cx, cy):
	return cy * COLS + cx

func cell_center(cx, cy):
	return Vector2((cx + 0.5) * TILE, (cy + 0.5) * TILE)

func blocked_cell(cx, cy):
	if cx < 0 or cy < 0 or cx >= COLS or cy >= ROWS:
		return true
	var i = cy * COLS + cx
	return grid[i] != 0 or props.has(i)

func wall_at(p):
	return blocked_cell(floori(p.x / TILE), floori(p.y / TILE))

func circle_blocked(p, r):
	return wall_at(p) or wall_at(p + Vector2(r, 0)) or wall_at(p - Vector2(r, 0)) \
		or wall_at(p + Vector2(0, r)) or wall_at(p - Vector2(0, r))

# move a circle, sliding along walls (axis by axis)
func move_circle(pos, d, r):
	var out = pos
	var cx = Vector2(pos.x + d.x, pos.y)
	if not circle_blocked(cx, r):
		out.x = cx.x
	var cy = Vector2(out.x, pos.y + d.y)
	if not circle_blocked(cy, r):
		out.y = cy.y
	return out

func nearest_free(pos):
	var cx = clampi(floori(pos.x / TILE), 0, COLS - 1)
	var cy = clampi(floori(pos.y / TILE), 0, ROWS - 1)
	if not blocked_cell(cx, cy):
		return pos
	for ring in range(1, 8):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if max(abs(dx), abs(dy)) != ring:
					continue
				if not blocked_cell(cx + dx, cy + dy):
					return cell_center(cx + dx, cy + dy)
	return cell_center(4, 9)

func random_free_pos(rng, avoid = null, min_dist = 0.0):
	var best = cell_center(4, 9)
	var best_d = -1.0
	for i in range(50):
		var cx = rng.randi_range(2, COLS - 3)
		var cy = rng.randi_range(2, ROWS - 3)
		if blocked_cell(cx, cy):
			continue
		var p = cell_center(cx, cy)
		if avoid == null:
			return p
		var d = p.distance_to(avoid)
		if d >= min_dist:
			return p
		if d > best_d:
			best_d = d
			best = p
	return best

# a free spot within `spread` px of `center`
func free_near(rng, center, spread):
	for i in range(12):
		var p = center + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
		if not circle_blocked(p, 24.0) and bounds().has_point(p):
			return p
	return nearest_free(center)

# ------------------------------------------------------------ enemy hash --
func rebuild_enemies(list):
	buckets.clear()
	for e in list:
		if is_instance_valid(e) and e.flag_indicator_over and not e.dead:
			var k = Vector2i(floori(e.position.x / HASH), floori(e.position.y / HASH))
			if buckets.has(k):
				buckets[k].append(e)
			else:
				buckets[k] = [e]

func enemies_near(pos, radius):
	var out = []
	var x0 = floori((pos.x - radius) / HASH)
	var x1 = floori((pos.x + radius) / HASH)
	var y0 = floori((pos.y - radius) / HASH)
	var y1 = floori((pos.y + radius) / HASH)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var b = buckets.get(Vector2i(cx, cy))
			if b != null:
				out.append_array(b)
	return out

# ------------------------------------------------------- destroyable walls --
func is_border(cx, cy):
	return cx <= 0 or cy <= 0 or cx >= COLS - 1 or cy >= ROWS - 1

func hit_wall(cx, cy, dmg):
	if cx < 0 or cy < 0 or cx >= COLS or cy >= ROWS or is_border(cx, cy):
		return
	var i = cy * COLS + cx
	if grid[i] == 0:
		return
	var gs = GameData.game_scene
	if not wall_hp.has(i):
		wall_hp[i] = 30.0 + 6.0 * float(GameData.wave)
	wall_hp[i] -= dmg
	if wall_hp[i] <= 0.0:
		grid[i] = 0
		wall_hp.erase(i)
		if gs != null and is_instance_valid(gs):
			gs.on_wall_destroyed(cx, cy)
	elif gs != null and is_instance_valid(gs):
		gs.on_wall_hit(cx, cy, wall_hp[i] / (30.0 + 6.0 * float(GameData.wave)))

# closest destructible inner wall cell within radius (a weapon target), or null
func nearest_wall(p, radius):
	var x0 = floori((p.x - radius) / TILE)
	var x1 = floori((p.x + radius) / TILE)
	var y0 = floori((p.y - radius) / TILE)
	var y1 = floori((p.y + radius) / TILE)
	var best = null
	var best_d = radius * radius
	for cy in range(maxi(y0, 1), mini(y1, ROWS - 2) + 1):
		for cx in range(maxi(x0, 1), mini(x1, COLS - 2) + 1):
			if grid[cy * COLS + cx] == 0:
				continue
			var c = cell_center(cx, cy)
			var d = c.distance_squared_to(p)
			if d < best_d:
				best_d = d
				best = Vector2i(cx, cy)
	if best == null:
		return null
	return load("res://Scenes/MainScenes/wall_target.gd").new().setup(best, cell_center(best.x, best.y))

func hit_wall_at(p, dmg):
	hit_wall(floori(p.x / TILE), floori(p.y / TILE), dmg)

# explosions / sweeping blades: every inner wall cell whose centre is within radius
func hit_walls_radius(p, radius, dmg):
	var x0 = floori((p.x - radius) / TILE)
	var x1 = floori((p.x + radius) / TILE)
	var y0 = floori((p.y - radius) / TILE)
	var y1 = floori((p.y + radius) / TILE)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if cx >= 0 and cy >= 0 and cx < COLS and cy < ROWS and grid[cy * COLS + cx] != 0 \
					and cell_center(cx, cy).distance_to(p) <= radius + TILE * 0.5:
				hit_wall(cx, cy, dmg)

# ------------------------------------------------------------------ props --
func add_prop(cx, cy, node):
	props[cell_index(cx, cy)] = node

func remove_prop(cx, cy):
	props.erase(cell_index(cx, cy))

func prop_at(p):
	return props.get(cell_index(clampi(floori(p.x / TILE), 0, COLS - 1), clampi(floori(p.y / TILE), 0, ROWS - 1)))
