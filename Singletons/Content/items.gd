extends RefCounted
# Passive items. Any stat key that exists in GameData.player_data["base"] can be used.
# tier 1-4 (common -> legendary). icons: res://Assets/Items/item<ID>.png

static func it(iname, cost, tier, stats: Dictionary, flavor = "") -> Dictionary:
	var d = {"name": iname, "cost": cost, "tier": tier, "flavor": flavor}
	for k in stats.keys():
		d[k] = stats[k]
	return d

static func items() -> Dictionary:
	return {
		# original items (ids 1-6) - values kept, themed names
		"1": it("Rift Tonic", 10, 1, {"hp_max": 4}, "Tastes like batteries."),
		"2": it("Warden's Plate", 10, 1, {"armor": 9, "dodge": 4, "hp_max": -6}, "Heavy. Very heavy."),
		"3": it("Soul Leech", 24, 1, {"life_steal": 5, "damage": -20}, "It feeds. You feed."),
		"4": it("Alien Amulet", 28, 1, {"hp_regeneration": 1}, "Warm, and slightly humming."),
		"5": it("Ring of Attraction", 10, 1, {"speed": 10, "harvesting": 10}, "Souls cling to it."),
		"6": it("Hellspore Serum", 10, 1, {"speed": 30, "attack_speed": 20, "hp_regeneration": -2}, "Fast now. Pay later."),
		# generated icons (ids 7+)
		"7": it("Demon Heart", 14, 1, {"hp_max": 6}),
		"8": it("Bone Buckler", 13, 1, {"armor": 5, "hp_max": 2}),
		"9": it("Vampire Fang", 30, 2, {"life_steal": 6, "damage": 5}),
		"10": it("Emerald Charm", 15, 1, {"hp_regeneration": 1, "luck": 3}),
		"11": it("Ring of Greed", 12, 1, {"harvesting": 8, "range_collectible": 40}),
		"12": it("Hell Torch", 26, 2, {"elemental_damage": 3, "damage": 3}),
		"13": it("Skull Totem", 28, 2, {"damage": 8, "hp_max": -4}),
		"14": it("Third Eye", 28, 2, {"range": 40, "crit_chance": 5}),
		"15": it("Rusty Gear", 15, 1, {"engineering": 2, "attack_speed": 4}),
		"16": it("Rift Boots", 14, 1, {"speed": 10, "dodge": 2}),
		"17": it("Frost Crystal", 24, 2, {"elemental_damage": 2, "armor": 3}),
		"18": it("Necro Grimoire", 45, 3, {"elemental_damage": 4, "ranged_damage": 2, "melee_damage": 2, "hp_max": -5}),
		"19": it("Berserker Mask", 27, 2, {"melee_damage": 4, "damage": 4, "hp_max": -5}),
		"20": it("Soul Coin", 10, 1, {"harvesting": 10, "luck": 2}),
		"21": it("Claw Charm", 26, 2, {"crit_chance": 8, "attack_speed": 4}),
		"22": it("Four-Leaf Clover", 13, 1, {"luck": 10}),
		"23": it("Warden's Helm", 40, 3, {"armor": 8, "hp_max": 8, "speed": -5}),
		"24": it("Iron Fist", 26, 2, {"melee_damage": 5, "armor": 2}),
		"25": it("Imp Wings", 25, 2, {"speed": 12, "dodge": 5}),
		"26": it("Hell Bomb", 42, 3, {"damage": 12, "speed": -5}),
		"27": it("Lucky Star", 38, 3, {"luck": 12, "crit_chance": 6, "harvesting": 4}),
		"28": it("Lightning Core", 44, 3, {"attack_speed": 14, "speed": 5}),
		"29": it("Blood Drop", 27, 2, {"life_steal": 4, "hp_max": 3}),
		"30": it("Dark Elixir", 40, 3, {"hp_max": 10, "damage": 6, "speed": -4}),
		"31": it("Verdant Heart", 42, 3, {"hp_max": 12, "hp_regeneration": 1}),
		"32": it("Golden Aegis", 70, 4, {"armor": 14, "hp_max": 10, "dodge": 5}),
		"33": it("Toxic Skull", 46, 3, {"elemental_damage": 6, "life_steal": 3, "hp_max": -6}),
		"34": it("Madness Eye", 68, 4, {"crit_chance": 15, "range": 30, "luck": 5, "hp_max": -10}),
		"35": it("Rift Shard", 44, 3, {"ranged_damage": 5, "elemental_damage": 3, "range": 20}),
		"36": it("Cold Flame", 66, 4, {"elemental_damage": 9, "attack_speed": 8}),
		"37": it("Master Cogs", 40, 3, {"engineering": 5, "attack_speed": 8, "armor": 2}),
		"38": it("Void Boots", 40, 3, {"speed": 20, "dodge": 6, "hp_max": -4}),
		"39": it("Hunter's Crosshair", 26, 2, {"range": 60, "ranged_damage": 2}),
		"40": it("Soul Magnet", 14, 1, {"range_collectible": 80, "harvesting": 4}),
		"41": it("Pink Katana", 46, 3, {"melee_damage": 7, "crit_chance": 6, "attack_speed": 6}),
		"42": it("Golden Round", 28, 2, {"ranged_damage": 4, "damage": 3}),
		"43": it("Void Mask", 72, 4, {"damage": 16, "dodge": 8, "hp_max": -14}),
		"44": it("Grimoire of Pain", 75, 4, {"damage": 12, "elemental_damage": 6, "melee_damage": 3, "ranged_damage": 3, "hp_max": -12}),
		"45": it("Angel Feather", 70, 4, {"speed": 15, "hp_regeneration": 2, "dodge": 8}),
		"46": it("Frozen Star", 68, 4, {"luck": 15, "harvesting": 12, "crit_chance": 8}),
	}
