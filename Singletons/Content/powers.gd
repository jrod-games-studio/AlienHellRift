extends RefCounted
# Hero super powers. Each hero has one power that fires automatically; character level-ups
# upgrade ONLY this power (pick one of its stats per level, max MAX_PICKS picks per stat).
# "mul": value = base * step^picks     "add": value = base + step * picks

const MAX_PICKS = 8

const POWERS := {
	"1": {
		"name": "Handpan Trance",
		"desc": "Estrag0n plays his handpan and opens his mind. Every enemy in the aura is entranced: frozen in place, listening to his telepathy.",
		"icon": "luck",
		"base": {"range": 340.0, "interval": 9.0, "duration": 3.5, "vuln": 0.10},
		"ups": [
			{"key": "range", "label": "Aura range", "mode": "mul", "step": 1.15, "unit": "px", "icon": "range"},
			{"key": "interval", "label": "Time between songs", "mode": "mul", "step": 0.9, "unit": "s", "icon": "attack_speed"},
			{"key": "duration", "label": "Trance duration", "mode": "add", "step": 0.5, "unit": "s", "icon": "speed"},
			{"key": "vuln", "label": "Telepathy: extra damage taken", "mode": "add", "step": 0.10, "unit": "%", "icon": "damage"},
		],
	},
	"2": {
		"name": "Alien Sympathy",
		"desc": "Jrxd's psy-signal makes hell aliens sympathise with him. Affected aliens turn on their own and fight for him for a while.",
		"icon": "elemental_damage",
		"base": {"range": 240.0, "interval": 12.0, "duration": 5.0, "damage": 12.0},
		"ups": [
			{"key": "range", "label": "Aura range", "mode": "mul", "step": 1.15, "unit": "px", "icon": "range"},
			{"key": "interval", "label": "Time between signals", "mode": "mul", "step": 0.9, "unit": "s", "icon": "attack_speed"},
			{"key": "duration", "label": "Loyalty duration", "mode": "add", "step": 1.0, "unit": "s", "icon": "speed"},
			{"key": "damage", "label": "Allies' damage", "mode": "add", "step": 6.0, "unit": "", "icon": "damage"},
		],
	},
	"3": {
		"name": "Breakdance Whirl",
		"desc": "Donjimbo drops into a breakdance spin and smashes everything around him with feet and fists.",
		"icon": "melee_damage",
		"base": {"range": 150.0, "interval": 7.0, "duration": 2.5, "damage": 10.0},
		"ups": [
			{"key": "range", "label": "Spin reach", "mode": "mul", "step": 1.12, "unit": "px", "icon": "range"},
			{"key": "interval", "label": "Time between spins", "mode": "mul", "step": 0.9, "unit": "s", "icon": "attack_speed"},
			{"key": "duration", "label": "Spin duration", "mode": "add", "step": 0.4, "unit": "s", "icon": "speed"},
			{"key": "damage", "label": "Damage per hit", "mode": "add", "step": 5.0, "unit": "", "icon": "damage"},
		],
	},
	"4": {
		"name": "Horror Rap",
		"desc": "Voozaah spits horror rap so insane that enemies within hearing range explode, hurting their neighbours.",
		"icon": "ranged_damage",
		"base": {"range": 300.0, "interval": 10.0, "damage": 60.0, "blast": 90.0},
		"ups": [
			{"key": "range", "label": "Hearing range", "mode": "mul", "step": 1.15, "unit": "px", "icon": "range"},
			{"key": "interval", "label": "Time between verses", "mode": "mul", "step": 0.9, "unit": "s", "icon": "attack_speed"},
			{"key": "damage", "label": "Explosion damage", "mode": "add", "step": 30.0, "unit": "", "icon": "damage"},
			{"key": "blast", "label": "Blast radius", "mode": "add", "step": 25.0, "unit": "px", "icon": "engineering"},
		],
	},
	"5": {
		"name": "Soul Inhale",
		"desc": "She breathes in the nearest alien souls. Their ghosts fly into her, the aliens die and their life heals her.",
		"icon": "life_steal",
		"base": {"range": 230.0, "interval": 11.0, "souls": 3.0, "heal": 2.0},
		"ups": [
			{"key": "range", "label": "Inhale range", "mode": "mul", "step": 1.12, "unit": "px", "icon": "range"},
			{"key": "interval", "label": "Time between breaths", "mode": "mul", "step": 0.9, "unit": "s", "icon": "attack_speed"},
			{"key": "souls", "label": "Souls per breath", "mode": "add", "step": 1.0, "unit": "", "icon": "luck"},
			{"key": "heal", "label": "HP per soul", "mode": "add", "step": 1.0, "unit": "", "icon": "hp_regeneration"},
		],
	},
}

static func value(hero_id, key, picks) -> float:
	var p = POWERS[str(hero_id)]
	var base = float(p["base"][key])
	for u in p["ups"]:
		if u["key"] == key:
			if u["mode"] == "mul":
				return base * pow(float(u["step"]), picks)
			return base + float(u["step"]) * picks
	return base

static func format_value(up: Dictionary, v: float) -> String:
	if up["unit"] == "%":
		return "+" + str(int(round(v * 100.0))) + "%"
	if up["unit"] == "s":
		return str(snapped(v, 0.1)) + "s"
	if up["unit"] == "px":
		return str(int(round(v)))
	return str(int(round(v)))
