extends RefCounted
# Enemy table.  Sprites: res://Assets/Enemies/alien<ID>.png
#
# move:   "chase" | "charge" | "keep" (stays at range, backs off) | "flutter" (wobbling chase)
# shoot:  {cd, count, spread (deg, total fan), speed, damage, bullet ("e1".."e3"), ring (bool: shoots all around)}
# split:  {id, count}   spawn these when killed
# summon: {cd, id, count}
# bounce: true = after a hit the enemy backs off (classic), false = keeps hitting every 0.8 s while touching

static func e(ename, hp, dmg, spd, coins, sprite_scale, radius, move, extra = {}) -> Dictionary:
	var d = {
		"name": ename, "hp": hp, "damage": dmg, "speed": spd, "coins": coins, "scale": sprite_scale,
		"radius": radius, "move": move, "bounce": true, "boss": false,
	}
	for k in extra.keys():
		d[k] = extra[k]
	return d

static func enemies() -> Dictionary:
	return {
		"1": e("Imp Grunt", 5, 2, 170, 1, 1.4, 0.8, "chase"),
		"2": e("Rift Crawler", 3, 1.5, 270, 1, 1.2, 0.7, "chase"),
		"3": e("Bone Brute", 26, 4, 110, 2, 1.8, 1.1, "chase"),
		"4": e("Eye Floater", 8, 2, 120, 1, 1.4, 0.8, "keep", {"keep": 330, "shoot": {"cd": 2.4, "count": 1, "spread": 0, "speed": 300, "damage": 3, "bullet": "e1", "ring": false}}),
		"5": e("Spore Blob", 14, 2.5, 100, 1, 1.5, 0.9, "chase", {"split": {"id": "6", "count": 2}}),
		"6": e("Spore Spawn", 3, 1.5, 170, 1, 1.4, 0.6, "chase"),
		"7": e("Horn Charger", 16, 4, 120, 2, 1.5, 1.0, "charge", {"charge_cd": 3.0, "charge_speed": 620}),
		"8": e("Wing Fiend", 6, 2, 260, 1, 1.5, 0.8, "flutter"),
		"9": e("Hellhound", 11, 3, 300, 1, 1.4, 0.8, "chase"),
		"10": e("Rift Shaman", 14, 2, 100, 2, 1.5, 0.8, "keep", {"keep": 380, "shoot": {"cd": 3.0, "count": 3, "spread": 40, "speed": 280, "damage": 3, "bullet": "e2", "ring": false}}),
		"11": e("Magma Golem", 70, 6, 80, 4, 1.7, 1.2, "chase", {"bounce": false}),
		"12": e("Warden of Screams", 1500, 10, 110, 40, 2.2, 3.0, "charge", {"boss": true, "hp_seconds": 22.5, "bounce": false, "charge_cd": 3.5, "charge_speed": 560, "title": "BOSS: THE WARDEN OF SCREAMS",
			"shoot": {"cd": 2.8, "count": 14, "spread": 360, "speed": 240, "damage": 3, "bullet": "e1", "ring": true}}),
		"13": e("The Tech Billionaire", 12000, 16, 95, 80, 2.2, 3.0, "keep", {"boss": true, "hp_seconds": 100.0, "bounce": false, "keep": 300, "title": "FINAL BOSS: THE TECH BILLIONAIRE",
			"shoot": {"cd": 1.9, "count": 24, "spread": 360, "speed": 270, "damage": 6, "bullet": "e3", "ring": true},
			"summon": {"cd": 5.0, "id": "2", "count": 6}}),
	}

# Which enemies may appear (id -> spawn weight) in a wave.
static func pool(wave: int) -> Dictionary:
	var p = {"1": 10}
	if wave >= 3: p["2"] = 6
	if wave >= 5: p["5"] = 4
	if wave >= 6: p["4"] = 3; p["7"] = 3
	if wave >= 8: p["8"] = 4; p["3"] = 2
	if wave >= 11: p["9"] = 4; p["10"] = 3
	if wave >= 15: p["11"] = 2
	return p

static func boss_for(wave: int) -> String:
	if wave == 10: return "12"
	if wave == 20: return "13"
	return ""
