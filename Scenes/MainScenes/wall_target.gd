extends RefCounted
# A destructible inner wall cell as a weapon target (same interface as enemies / props for the weapon scripts).

var cell = Vector2i.ZERO
var global_position = Vector2.ZERO
var position = Vector2.ZERO
var charm_t = 0.0
var flag_indicator_over = true
var type = "wall"
var hit_r = 30.0
var dead:
	get:
		return GameData.world == null or GameData.world.grid[cell.y * 31 + cell.x] == 0

func setup(c, center):
	cell = c
	global_position = center
	position = center
	return self

func on_hit(dmg):
	GameData.world.hit_wall(cell.x, cell.y, dmg)

func knockback(_v):
	pass
