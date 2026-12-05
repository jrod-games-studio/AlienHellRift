extends RefCounted
# Weapon tables.  gun()/melee() fill in defaults so every weapon has every key.
#
# scaling: {"ranged_damage": 100} = +100% of the player's Ranged Damage stat is added to base damage.
# gun extras: pellets, spread (deg), pierce (extra enemies), knockback, burn (dmg/s for 3 s),
#             explode (blast radius px)
# melee extras: hits (enemies hit per swing), knockback

const SCALING_KEYS := {
	"melee_damage": "%melee_damage", "ranged_damage": "%ranged_damage", "elemental_damage": "%elemental_damage",
	"armor": "%armor_damage", "engineering": "%engineering_damage", "range": "%range_damage",
	"attack_speed": "%attack_speed_damage", "level": "%level_damage",
}

static func _scal(d: Dictionary, scaling: Dictionary):
	for k in SCALING_KEYS.keys():
		d[SCALING_KEYS[k]] = float(scaling.get(k, 0))

static func gun(wname, cost, tier, dmg, rng, aspd, bspeed, bullet, sprite_scale = 0.3, pixel = false, scaling = {}, extra = {}) -> Dictionary:
	var d = {
		"name": wname, "cost": cost, "tier": tier, "damage": dmg, "range": rng, "attack_speed": aspd,
		"bullet_speed": bspeed, "bullet": bullet, "sprite_scale": sprite_scale, "pixel": pixel,
		"pellets": 1, "spread": 0, "pierce": 0, "knockback": 0, "burn": 0, "explode": 0,
	}
	_scal(d, scaling)
	for k in extra.keys():
		d[k] = extra[k]
	return d

static func melee(wname, cost, tier, dmg, rng, aspd, pixel = false, scaling = {}, extra = {}) -> Dictionary:
	var d = {
		"name": wname, "cost": cost, "tier": tier, "damage": dmg, "range": rng, "attack_speed": aspd,
		"pixel": pixel, "hits": 1, "knockback": 0,
	}
	_scal(d, scaling)
	for k in extra.keys():
		d[k] = extra[k]
	return d

static func guns() -> Dictionary:
	return {
		# existing hand-drawn weapons (ids 1-4)
		"1": gun("Rift Repeater", 23, 1, 2, 250, 0.2, 1000, "b1", 1.7, true, {"ranged_damage": 100}),
		"2": gun("Hellfire Pistol", 27, 1, 4, 400, 0.3, 800, "b6", 1.7, true, {"ranged_damage": 100}),
		"3": gun("Void Canon", 40, 2, 9, 450, 0.55, 700, "b8", 1.7, true, {"ranged_damage": 100}),
		"4": gun("Heavy Blaster", 36, 2, 6, 380, 0.35, 900, "b3", 1.7, true, {"ranged_damage": 80, "elemental_damage": 30}, {"pierce": 1}),
		# generated pixel weapons (ids 5+)
		"5": gun("Gut Shotgun", 30, 1, 3, 300, 0.9, 900, "b3", 1.7, true, {"ranged_damage": 100}, {"pellets": 5, "spread": 34, "knockback": 120}),
		"6": gun("Ghost Sniper", 45, 2, 16, 800, 1.1, 1500, "b4", 1.7, true, {"ranged_damage": 150}, {"pierce": 3}),
		"7": gun("Plasma SMG", 35, 2, 3, 300, 0.12, 900, "b1", 1.7, true, {"ranged_damage": 60, "elemental_damage": 50}),
		"8": gun("Brimstone Burner", 40, 2, 2, 200, 0.08, 600, "b2", 1.7, true, {"elemental_damage": 60}, {"burn": 3, "pierce": 1}),
		"9": gun("Rift Rifle", 60, 3, 7, 500, 0.25, 1100, "b8", 1.7, true, {"ranged_damage": 80, "elemental_damage": 40}, {"pierce": 2}),
		"10": gun("Hell Crossbow", 38, 2, 12, 500, 0.8, 1100, "b3", 1.7, true, {"ranged_damage": 100}, {"pierce": 2}),
		"11": gun("Skull Launcher", 55, 3, 8, 450, 1.2, 500, "b7", 1.7, true, {"ranged_damage": 60, "engineering": 50}, {"explode": 90}),
		"12": gun("Hell Minigun", 70, 4, 3, 350, 0.06, 1100, "b6", 1.7, true, {"ranged_damage": 100}, {"spread": 8}),
		"13": gun("Double Damnation", 50, 3, 4, 280, 1.0, 900, "b3", 1.7, true, {"ranged_damage": 100}, {"pellets": 8, "spread": 40, "knockback": 160}),
		# engineering kits: they build structures by themselves (see gun_base.gd / structure.gd).
		# damage scales with the Engineering stat, "attack_speed" = seconds between two builds, "range" = reach of the structure
		"15": gun("Spike Trap Kit", 26, 1, 7, 260, 2.4, 0, "b1", 1.7, true, {"engineering": 100}, {"build": "trap", "desc": "Lays spike traps that stab enemies walking over them."}),
		"16": gun("Auto-Turret Kit", 48, 2, 5, 400, 4.0, 0, "b1", 1.7, true, {"engineering": 100}, {"build": "turret", "desc": "Builds turrets that shoot the nearest enemy."}),
		"17": gun("Tesla Coil Kit", 68, 3, 7, 250, 5.0, 0, "b1", 1.7, true, {"engineering": 120}, {"build": "tesla", "desc": "Builds coils that zap several enemies at once."}),
		"14": gun("Soul Cannon", 80, 4, 14, 420, 0.7, 700, "b8", 1.7, true, {"elemental_damage": 120}, {"explode": 60, "pierce": 1}),
	}

static func melees() -> Dictionary:
	return {
		"1": melee("Plasma Tendril", 23, 1, 3, 150, 0.35, true, {"melee_damage": 100}),
		"2": melee("King Stick", 27, 1, 6, 200, 0.6, true, {"melee_damage": 100}),
		"3": melee("Bone Dagger", 20, 1, 3, 120, 0.25, true, {"melee_damage": 100}),
		"4": melee("Hell Blade", 45, 2, 9, 170, 0.5, true, {"melee_damage": 100}),
		"5": melee("Rift Spear", 35, 2, 8, 260, 0.7, true, {"melee_damage": 100}, {"hits": 2}),
		"6": melee("Hell Chainsaw", 55, 3, 2, 110, 0.08, true, {"melee_damage": 100, "engineering": 40}),
		"7": melee("Doom Hammer", 50, 3, 22, 150, 1.2, true, {"melee_damage": 150}, {"knockback": 260}),
		"8": melee("Reaper Scythe", 65, 3, 10, 220, 0.8, true, {"melee_damage": 100, "elemental_damage": 40}, {"hits": 3}),
		"9": melee("Alien Claws", 40, 2, 4, 110, 0.2, true, {"melee_damage": 100}),
		"10": melee("Rift Whip", 55, 3, 7, 320, 0.6, true, {"melee_damage": 80, "elemental_damage": 60}, {"hits": 2}),
		"11": melee("Warden's Axe", 75, 4, 18, 190, 0.7, true, {"melee_damage": 120}, {"hits": 2, "knockback": 120}),
		# flower sticks (devil sticks) - VMaschine's speciality
		"12": melee("Flower Sticks", 25, 1, 4, 170, 0.4, true, {"melee_damage": 100}, {"hits": 2, "desc": "Devil sticks with flower tassels. Every spin hits two enemies."}),
		"13": melee("Neon Flower Sticks", 48, 2, 6, 190, 0.35, true, {"melee_damage": 100, "elemental_damage": 50}, {"hits": 3, "desc": "Glowing sticks that hit three enemies at once."}),
		"14": melee("Hellbloom Sticks", 70, 3, 9, 210, 0.3, true, {"melee_damage": 110, "attack_speed": 30}, {"hits": 3, "knockback": 90, "desc": "Burning blossoms. Fast, wide and they push enemies away."}),
	}
