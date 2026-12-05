class_name Items
extends RefCounted
## Procedural loot: rarity tiers, affixes, Season 16 build-defining legendary aspects.

const SLOTS: Array = ["weapon", "helm", "chest", "boots", "ring", "amulet"]
const SLOT_LABEL: Dictionary = {"weapon": "Weapon", "helm": "Helm", "chest": "Chest Armor", "boots": "Boots", "ring": "Ring", "amulet": "Amulet"}
const SLOT_GLYPH: Dictionary = {"weapon": "W", "helm": "H", "chest": "C", "boots": "B", "ring": "R", "amulet": "A"}
const RARITY_NAMES: Array = ["Common", "Uncommon", "Rare", "Legendary"]
const RARITY_COLORS: Array = [Color(0.82, 0.82, 0.86), Color(0.28, 0.96, 0.48), Color(1.0, 0.86, 0.24), Color(1.0, 0.46, 0.10)]
const MONSTER_LEGENDARY_RATE: float = 0.01
const MONSTER_RARE_RATE: float = 0.10
const MONSTER_UNCOMMON_RATE: float = 0.27
const MONSTER_CRYSTAL_RATE: float = 0.04

const BASE_NAMES: Dictionary = {
	"weapon": ["Runeblade", "Greatsword", "Obsidian Waraxe", "Archmage Staff", "Recurve Warbow", "Bone Scythe", "Dawn Flail", "Emerald Glaive", "Abyssal Focus", "Twin Daggers"],
	"helm": ["Dented Helm", "Knight Sallet", "Cracked Coif", "Horned Mask", "Iron Crown"],
	"chest": ["Tattered Tunic", "Studded Vest", "Chain Hauberk", "Aegis Plate", "Obsidian Cuirass"],
	"boots": ["Worn Boots", "Plated Greaves", "Leather Treads", "Strider Sabatons"],
	"ring": ["Signet Ring", "Ruby Band", "Sapphire Loop", "Sunstone Ring", "Emerald Coil", "Obsidian Signet", "Bone Band"],
	"amulet": ["Runed Amulet", "Silver Pendant", "Emerald Talisman", "Scarab Charm", "Sapphire Medallion", "Cinder Locket", "Bone Idol"],
}
const MAGIC_PREFIX: Array = ["Sturdy", "Keen", "Hardened", "Fine", "Savage", "Blessed", "Wicked", "Sharp", "Solar", "Glacial", "Emerald", "Arcane"]
const RARE_A: Array = ["Grim", "Dread", "Soul", "Bone", "Plague", "Night", "Blood", "Ashen", "Void", "Cinder", "Sunscorch", "Frostpeak", "Verdant", "Sovereign"]
const RARE_B: Dictionary = {
	"weapon": ["Cleaver", "Edge", "Reaper", "Fang", "Splitter", "Scepter", "Claymore", "Warhammer", "Longbow"],
	"helm": ["Visage", "Crown", "Cowl", "Mask", "Helm"],
	"chest": ["Bulwark", "Carapace", "Shroud", "Plate", "Mantle"],
	"boots": ["Treads", "Stride", "Greaves", "Steps", "Sabatons"],
	"ring": ["Loop", "Band", "Coil", "Seal", "Signet", "Circlet"],
	"amulet": ["Talisman", "Heart", "Eye", "Idol", "Pendant", "Medallion", "Scarab"],
}
const LEGENDARY_NAMES: Dictionary = {
	"weapon": ["The Mortacrux", "Ashbringer's Wrath", "Soulrender", "Stormcaller's Rod", "Kepeleke's Glaive", "Sunscorch Greatsword", "Frostpeak Cleaver", "Emerald Fang"],
	"helm": ["Crown of the Damned", "Tempest Roar", "Visage of Embers", "Helm of the Lich"],
	"chest": ["Bulwark of Ages", "Razorplate", "Shroud of False Death", "Heart of the Abyss"],
	"boots": ["Windstep Greaves", "Flickerstep", "Treads of the Dead", "Boots of Perdition"],
	"ring": ["Ring of Starless Skies", "Band of Ruin", "Seal of the Ember King", "Ouroboros", "Pharaoh's Solar Signet", "Ring of the Verdant Heart", "Glacier Monarch's Band"],
	"amulet": ["Banished Lord's Talisman", "Eye of Malice", "Tear of the Abyss", "Heart of the Void", "Amulet of the Black Star", "Sun Pharaoh's Scarab", "Crown Medallion of Ashfall"],
}

# fmt uses {v}; dec = show one decimal
const AFFIXES: Dictionary = {
	"dmg": {"fmt": "+{v}% Damage", "lo": 4.0, "hi": 9.0, "dec": false},
	"life": {"fmt": "+{v} Maximum Life", "lo": 12.0, "hi": 24.0, "dec": false},
	"armor": {"fmt": "+{v} Armor", "lo": 7.0, "hi": 14.0, "dec": false},
	"crit": {"fmt": "+{v}% Critical Chance", "lo": 1.5, "hi": 3.5, "dec": true},
	"critdmg": {"fmt": "+{v}% Critical Damage", "lo": 8.0, "hi": 22.0, "dec": false},
	"aspd": {"fmt": "+{v}% Attack Speed", "lo": 2.0, "hi": 5.5, "dec": true},
	"mspd": {"fmt": "+{v}% Movement Speed", "lo": 2.0, "hi": 4.5, "dec": true},
	"lifekill": {"fmt": "+{v} Life on Kill", "lo": 2.0, "hi": 5.0, "dec": false},
	"res": {"fmt": "+{v} Maximum Resource", "lo": 6.0, "hi": 12.0, "dec": false},
	"rregen": {"fmt": "+{v} Resource per second", "lo": 0.5, "hi": 1.3, "dec": true},
	"thorns": {"fmt": "+{v} Thorns", "lo": 16.0, "hi": 36.0, "dec": false},
	"minion": {"fmt": "+{v}% Minion Damage", "lo": 10.0, "hi": 22.0, "dec": false},
}

const ASPECTS: Dictionary = {
	"explosive": {"name": "Aspect of Detonation", "text": "Your hits explode for 40% damage to nearby enemies."},
	"lightning": {"name": "Aspect of the Storm", "text": "25% chance to chain lightning to 3 nearby enemies."},
	"vampiric": {"name": "Aspect of the Leech", "text": "Heal for 1.5% of your maximum life with each hit."},
	"bulwark": {"name": "Aspect of the Bulwark", "text": "You take 15% less damage."},
	"gravitational": {"name": "Gravitational Aspect", "text": "+20% Skill Damage and 18% faster cooldowns."},
	"mortacrux": {"name": "Aspect of the Mortacrux", "text": "Minions deal +50% damage; kills can trigger a shadow nova."},
	"retribution": {"name": "Aspect of Retribution", "text": "+120 Thorns; taking damage unleashes a holy shockwave."},
	"trampled": {"name": "Aspect of Trampled Earth", "text": "+18% Move Speed and +30% Critical Damage."},
}

static func generate(ilvl: int, boost: float = 0.0, force_rarity: int = -1, force_slot: String = "") -> Dictionary:
	var rarity: int = force_rarity
	if rarity < 0:
		# Exact 1.0% Legendary chance; Uncommon & Rare fill the rest (no plain Common junk drops!)
		var r: float = randf()
		var leg: float = MONSTER_LEGENDARY_RATE
		var rare: float = clampf(0.25 + 0.12 * boost, 0.25, 0.44)
		if r < leg:
			rarity = 3
		elif r < leg + rare:
			rarity = 2
		else:
			rarity = 1
	var slot: String = force_slot
	if slot == "":
		slot = SLOTS[randi() % SLOTS.size()]
	var item: Dictionary = {"slot": slot, "rarity": rarity, "ilvl": ilvl, "affixes": [], "aspect": ""}
	# Fair tapered endgame scaling curve (prevents Floor 25+ gear from becoming absurdly OP!)
	var sc: float = 1.0 + minf(float(ilvl - 1), 12.0) * 0.055 + sqrt(maxf(0.0, float(ilvl - 13))) * 0.14
	var rar_mult: float = 1.0 + rarity * 0.11
	var roll_var: float = randf_range(0.90, 1.12)
	if slot == "weapon":
		var avg: float = (5.5 + minf(float(ilvl), 14.0) * 1.15 + sqrt(maxf(0.0, float(ilvl - 14))) * 3.4) * rar_mult * roll_var
		item["dmin"] = roundf(avg * 0.82)
		item["dmax"] = roundf(avg * 1.18)
	else:
		var base_armor: float = {"helm": 7.0, "chest": 14.0, "boots": 5.0, "ring": 0.0, "amulet": 0.0}[slot]
		item["armor"] = roundf(base_armor * sc * rar_mult * roll_var)
	var n_aff: int = 0
	match rarity:
		1: n_aff = 2 if slot in ["ring", "amulet"] else randi_range(1, 2)
		2: n_aff = 4 if slot in ["ring", "amulet"] else randi_range(3, 4)
		3: n_aff = 4
	var ids: Array = AFFIXES.keys()
	if slot in ["ring", "amulet"]:
		# Rings & Amulets bias strongly toward prized offensive, crit & utility stats!
		var prio: Array = ["crit", "critdmg", "dmg", "aspd", "life", "rregen", "mspd", "lifekill"]
		prio.shuffle()
		ids = prio
	else:
		ids.shuffle()
	for i in n_aff:
		var id: String = ids[i]
		var d: Dictionary = AFFIXES[id]
		var v: float = randf_range(d["lo"], d["hi"]) * (0.78 * sc) * (1.0 + rarity * 0.05)
		if d["dec"]:
			v = snappedf(v, 0.1)
		else:
			v = roundf(v)
		(item["affixes"] as Array).append({"id": id, "val": maxf(v, 0.1 if d["dec"] else 1.0)})
	if rarity == 3:
		var keys: Array = ASPECTS.keys()
		item["aspect"] = keys[randi() % keys.size()]
	match rarity:
		0:
			item["name"] = (BASE_NAMES[slot] as Array)[randi() % (BASE_NAMES[slot] as Array).size()]
		1:
			var b: Array = BASE_NAMES[slot]
			item["name"] = "%s %s" % [MAGIC_PREFIX[randi() % MAGIC_PREFIX.size()], b[randi() % b.size()]]
		2:
			var bb: Array = RARE_B[slot]
			item["name"] = "%s %s" % [RARE_A[randi() % RARE_A.size()], bb[randi() % bb.size()]]
		_:
			var ln: Array = LEGENDARY_NAMES[slot]
			item["name"] = ln[randi() % ln.size()]
	return item

static func reroll_affixes(item: Dictionary) -> Dictionary:
	## Uses an Arcane Crystal to reroll all random affixes on an item with boosted rolls (+12% potency!).
	if item.is_empty():
		return item
	var slot: String = String(item.get("slot", "weapon"))
	var rarity: int = clampi(int(item.get("rarity", 1)), 1, 3)
	var ilvl: int = maxi(1, int(item.get("ilvl", 1)))
	var sc: float = (1.0 + minf(float(ilvl - 1), 12.0) * 0.055 + sqrt(maxf(0.0, float(ilvl - 13))) * 0.14) * 1.08
	var n_aff: int = maxi(2, (item.get("affixes", []) as Array).size())
	if rarity >= 2:
		n_aff = maxi(3, n_aff)
	if rarity >= 3:
		n_aff = 4
	var ids: Array = AFFIXES.keys()
	if slot in ["ring", "amulet"]:
		ids = ["crit", "critdmg", "dmg", "aspd", "life", "rregen", "mspd", "lifekill"]
	ids.shuffle()
	var out_aff: Array = []
	for i in mini(n_aff, ids.size()):
		var id: String = ids[i]
		var d: Dictionary = AFFIXES[id]
		var v: float = randf_range(d["lo"], d["hi"]) * (0.78 * sc) * (1.0 + rarity * 0.06)
		v = snappedf(v, 0.1) if d["dec"] else roundf(v)
		out_aff.append({"id": id, "val": maxf(v, 0.1 if d["dec"] else 1.0)})
	item["affixes"] = out_aff
	return item


static func drop_rates_summary() -> String:
	return "Kill Drops: Gold 25% (Low) · Uncommon 27% · Rare 10% · Legendary 1.0% · Crystal 4%"


static func value(item: Dictionary) -> int:
	# Hard-economy low salvage/sell value so earning gold is genuinely challenging
	var r: int = clampi(int(item.get("rarity", 0)), 0, 3)
	var ilvl: int = maxi(1, int(item.get("ilvl", 1)))
	match r:
		0: return maxi(1, 2 + int(ilvl / 3))
		1: return 4 + int(ilvl * 0.8)
		2: return 10 + int(ilvl * 1.6)
		_: return 26 + int(ilvl * 3.0)

static func affix_text(a: Dictionary) -> String:
	var d: Dictionary = AFFIXES[a["id"]]
	var v: float = a["val"]
	var vs: String = ("%.1f" % v) if d["dec"] else ("%d" % int(roundf(v)))
	return (d["fmt"] as String).replace("{v}", vs)

static func totals(equipment: Dictionary) -> Dictionary:
	var t: Dictionary = {
		"dmg": 0.0, "life": 0.0, "armor": 0.0, "crit": 0.0, "critdmg": 0.0, "aspd": 0.0, "mspd": 0.0,
		"lifekill": 0.0, "res": 0.0, "rregen": 0.0, "thorns": 0.0, "minion": 0.0,
		"wmin": 0.0, "wmax": 0.0, "aspects": [],
	}
	for slot in equipment.keys():
		var it = equipment[slot]
		if it == null:
			continue
		if it.has("dmin"):
			t["wmin"] = it["dmin"]
			t["wmax"] = it["dmax"]
		if it.has("armor"):
			t["armor"] += it["armor"]
		for a in it["affixes"]:
			if t.has(a["id"]):
				t[a["id"]] += a["val"]
		if it["aspect"] != "":
			(t["aspects"] as Array).append(it["aspect"])
	return t

## Returns an Array of [text, Color, font_size]
static func tooltip_lines(item: Dictionary, header: String = "") -> Array:
	var lines: Array = []
	var rc: Color = RARITY_COLORS[item["rarity"]]
	if header != "":
		lines.append([header, Color(0.6, 0.6, 0.6), 13])
	lines.append([item["name"], rc, 19])
	lines.append(["%s %s" % [RARITY_NAMES[item["rarity"]], SLOT_LABEL[item["slot"]]], Color(0.65, 0.65, 0.65), 14])
	lines.append(["Item Level %d" % item["ilvl"], Color(0.65, 0.65, 0.65), 14])
	lines.append(["", Color.WHITE, 6])
	if item.has("dmin"):
		lines.append(["%d - %d Damage" % [item["dmin"], item["dmax"]], Color(1, 1, 1), 17])
	elif item["armor"] > 0:
		lines.append(["%d Armor" % item["armor"], Color(1, 1, 1), 17])
	for a in item["affixes"]:
		lines.append([affix_text(a), Color(0.55, 0.75, 1.0), 15])
	if item["aspect"] != "":
		var asp: Dictionary = ASPECTS[item["aspect"]]
		lines.append(["", Color.WHITE, 6])
		lines.append([asp["name"], Color(1.0, 0.55, 0.15), 15])
		lines.append([asp["text"], Color(1.0, 0.75, 0.45), 13])
	lines.append(["", Color.WHITE, 6])
	lines.append(["Salvage value: %d gold" % value(item), Color(0.9, 0.8, 0.3), 13])
	return lines
