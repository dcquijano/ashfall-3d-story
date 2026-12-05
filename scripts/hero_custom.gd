class_name HeroCustom
extends RefCounted
## Hero Identity, Physical Customization (Body, Muscle, Height, Skin, Hair, Beard, Eyes),
## and 8 Collectible 3D Costumes with Dye Palettes & Lore Name Pools.

const BODY_TYPES: Array = [
	{"name": "Slender", "w": 0.84, "slender": true},
	{"name": "Athletic", "w": 0.96, "slender": false},
	{"name": "Heroic", "w": 1.08, "slender": false},
	{"name": "Colossus", "w": 1.24, "slender": false},
]

const MUSCLES: Array = [
	{"name": "Lean", "torso": 0.90, "limb": 0.88},
	{"name": "Toned", "torso": 1.00, "limb": 1.00},
	{"name": "Muscular", "torso": 1.18, "limb": 1.22},
	{"name": "Titan", "torso": 1.34, "limb": 1.40},
]

const HEIGHTS: Array = [
	{"name": "Compact", "scale": 0.92},
	{"name": "Standard", "scale": 1.00},
	{"name": "Tall", "scale": 1.08},
	{"name": "Towering", "scale": 1.16},
]

const SKINS: Array = [
	{"name": "Pale Ivory", "col": Color(0.88, 0.80, 0.74)},
	{"name": "Fair", "col": Color(0.84, 0.68, 0.56)},
	{"name": "Warm Bronze", "col": Color(0.72, 0.52, 0.38)},
	{"name": "Olive", "col": Color(0.68, 0.56, 0.42)},
	{"name": "Deep Umber", "col": Color(0.42, 0.28, 0.20)},
	{"name": "Ashen Obsidian", "col": Color(0.46, 0.44, 0.50)},
]

const HAIR_STYLES: Array = [
	"Short Crop",
	"Long Flowing",
	"Battle Ponytail",
	"Spiky Warlock",
	"Braided Crown",
	"Mohawk Crest",
	"Shaved",
]

const HAIR_COLORS: Array = [
	{"name": "Raven Black", "col": Color(0.11, 0.10, 0.13)},
	{"name": "Ash White", "col": Color(0.86, 0.85, 0.82)},
	{"name": "Chestnut Brown", "col": Color(0.36, 0.22, 0.14)},
	{"name": "Crimson Red", "col": Color(0.64, 0.14, 0.12)},
	{"name": "Burnished Gold", "col": Color(0.82, 0.64, 0.26)},
	{"name": "Frost Silver", "col": Color(0.64, 0.74, 0.84)},
	{"name": "Abyssal Violet", "col": Color(0.42, 0.18, 0.56)},
]

const BEARDS: Array = [
	"Clean Shaven",
	"Short Stubble",
	"Knight's Beard",
	"Elder Full Beard",
]

const EYE_GLOWS: Array = [
	{"name": "Class Default", "col": Color(0, 0, 0, 0), "energy": 2.4},
	{"name": "Ember Gold", "col": Color(1.0, 0.78, 0.24), "energy": 2.6},
	{"name": "Arcane Cyan", "col": Color(0.35, 0.88, 1.0), "energy": 2.8},
	{"name": "Blood Crimson", "col": Color(1.0, 0.16, 0.14), "energy": 2.8},
	{"name": "Emerald Spirit", "col": Color(0.32, 1.0, 0.62), "energy": 2.6},
	{"name": "Natural Dark", "col": Color(0.12, 0.10, 0.10), "energy": 0.0},
]

const COSTUMES: Array = [
	{
		"id": "default", "name": "Class Regalia",
		"desc": "Traditional Season 16 class armor, cloak & class headwear.",
		"armor": Color(0, 0, 0, 0), "trim": Color(0.76, 0.60, 0.28), "glow": Color(0, 0, 0, 0), "cloak": Color(0, 0, 0, 0),
	},
	{
		"id": "blood_knight", "name": "Blood Knight Plate",
		"desc": "Crimson-forged dread plate, spiked pauldrons & horned greathelm.",
		"armor": Color(0.46, 0.08, 0.09), "trim": Color(0.84, 0.66, 0.30), "glow": Color(1.0, 0.16, 0.14), "cloak": Color(0.28, 0.04, 0.05),
	},
	{
		"id": "archangel", "name": "Celestial Archangel",
		"desc": "Ivory-and-gold seraphic plate with radiant 3D golden wings & halo.",
		"armor": Color(0.84, 0.80, 0.72), "trim": Color(0.95, 0.78, 0.32), "glow": Color(1.0, 0.92, 0.52), "cloak": Color(0.72, 0.66, 0.56),
	},
	{
		"id": "shadow_assassin", "name": "Shadow Assassin",
		"desc": "Matte obsidian stealth garb, midnight hood & crimson shadow scarf.",
		"armor": Color(0.11, 0.11, 0.15), "trim": Color(0.55, 0.14, 0.18), "glow": Color(0.95, 0.20, 0.26), "cloak": Color(0.06, 0.06, 0.09),
	},
	{
		"id": "frostborne", "name": "Frostborne Warlord",
		"desc": "Glacial runic steel, white wolf-fur shoulder mantle & ice spikes.",
		"armor": Color(0.22, 0.42, 0.58), "trim": Color(0.78, 0.90, 0.98), "glow": Color(0.42, 0.88, 1.0), "cloak": Color(0.14, 0.24, 0.34),
	},
	{
		"id": "hellfire", "name": "Infernal Hellfire",
		"desc": "Charred obsidian plate laced with molten magma veins & demon horns.",
		"armor": Color(0.18, 0.10, 0.10), "trim": Color(1.0, 0.42, 0.10), "glow": Color(1.0, 0.38, 0.08), "cloak": Color(0.22, 0.07, 0.05),
	},
	{
		"id": "royal_noble", "name": "Royal Ashfall Noble",
		"desc": "Deep sapphire velvet coat, gilded filigree & white ermine mantle.",
		"armor": Color(0.14, 0.22, 0.46), "trim": Color(0.94, 0.78, 0.34), "glow": Color(0.60, 0.82, 1.0), "cloak": Color(0.38, 0.09, 0.14),
	},
	{
		"id": "wildheart", "name": "Emerald Wildheart",
		"desc": "Ancient forest bark-plate, living antlers & glowing emerald core.",
		"armor": Color(0.16, 0.34, 0.20), "trim": Color(0.68, 0.56, 0.32), "glow": Color(0.32, 0.96, 0.56), "cloak": Color(0.10, 0.22, 0.12),
	},
]

const DYES: Array = [
	{"name": "Original", "tint": Color(0, 0, 0, 0), "trim": Color(0, 0, 0, 0)},
	{"name": "Obsidian & Gold", "tint": Color(0.12, 0.12, 0.16), "trim": Color(0.92, 0.74, 0.28)},
	{"name": "Crimson & Iron", "tint": Color(0.50, 0.10, 0.12), "trim": Color(0.66, 0.68, 0.72)},
	{"name": "Ivory & Brass", "tint": Color(0.78, 0.74, 0.66), "trim": Color(0.84, 0.64, 0.26)},
	{"name": "Emerald & Silver", "tint": Color(0.14, 0.38, 0.26), "trim": Color(0.80, 0.86, 0.90)},
	{"name": "Royal Violet", "tint": Color(0.32, 0.14, 0.44), "trim": Color(0.92, 0.78, 0.36)},
]

const NAME_POOLS: Dictionary = {
	"sorcerer": ["Kaelen", "Lyris", "Alaric", "Seraphina", "Vaelen", "Caelum"],
	"rogue": ["Vex", "Kestrel", "Shade", "Sylva", "Corvus", "Nyx"],
	"druid": ["Torvald", "Bryn", "Oakhart", "Elowen", "Fenrir", "Rowan"],
	"warlock": ["Morgath", "Malakor", "Vesper", "Lilithan", "Dreadon", "Xalath"],
	"paladin": ["Aurelius", "Cassian", "Valeria", "Gideon", "Solara", "Roland"],
	"spiritborn": ["Koa", "Zahara", "Talon", "Nyxia", "Riku", "Soren"],
	"necromancer": ["Draven", "Morwen", "Voss", "Orlok", "Selene", "Thanatos"],
	"barbarian": ["Thane", "Ragnar", "Brynja", "Kael", "Ulric", "Grom"],
	"monk": ["Shen", "Kharazim", "Tenzin", "Meilin", "Bodhi", "Jiro"],
	"demon_hunter": ["Valla", "Vane", "Sylas", "Kira", "Dante", "Nadia"],
	"blood_knight": ["Alucard", "Sorin", "Carmilla", "Vladis", "Lucian", "Riven"],
	"ronin": ["Kenshin", "Musashi", "Akira", "Tomoe", "Raiden", "Hattori"],
}

const STARTING_STAT_POINTS: int = 10
const LEVEL_STAT_POINTS: int = 5

const STAT_ORDER: Array = ["str", "dex", "int", "vit", "will", "fort"]
const STAT_DEFS: Dictionary = {
	"str": {"name": "Strength", "tag": "STR", "col": Color(1.0, 0.42, 0.28), "desc": "+1.8% Damage  ·  +2.5 Armor per pt"},
	"dex": {"name": "Dexterity", "tag": "DEX", "col": Color(0.45, 0.96, 0.58), "desc": "+0.75% Crit  ·  +1.1% Atk Spd  ·  +0.7% Move"},
	"int": {"name": "Intelligence", "tag": "INT", "col": Color(0.42, 0.78, 1.0), "desc": "+1.5% Dmg  ·  +2% Minion  ·  +3 Res & Regen"},
	"vit": {"name": "Vitality", "tag": "VIT", "col": Color(0.98, 0.26, 0.30), "desc": "+18 Max Life  ·  +0.6 Life on Kill per pt"},
	"will": {"name": "Willpower", "tag": "WIL", "col": Color(0.84, 0.52, 1.0), "desc": "+2.2% Crit Damage  ·  -0.8% Skill Cooldown"},
	"fort": {"name": "Fortitude", "tag": "FRT", "col": Color(1.0, 0.82, 0.34), "desc": "+5 Armor  ·  +7 Thorns  ·  +2% Gold & XP"},
}

const STAT_PRESETS: Array = [
	{"name": "Balanced", "w": {"str": 2, "dex": 2, "int": 2, "vit": 2, "will": 1, "fort": 1}},
	{"name": "Slayer (DPS)", "w": {"str": 4, "dex": 3, "int": 0, "vit": 1, "will": 2, "fort": 0}},
	{"name": "Juggernaut", "w": {"str": 2, "dex": 0, "int": 0, "vit": 4, "will": 0, "fort": 4}},
	{"name": "Crit & Speed", "w": {"str": 1, "dex": 5, "int": 0, "vit": 1, "will": 3, "fort": 0}},
	{"name": "Arcane Lord", "w": {"str": 0, "dex": 1, "int": 5, "vit": 1, "will": 3, "fort": 0}},
]


static func default_stats() -> Dictionary:
	return {"str": 0, "dex": 0, "int": 0, "vit": 0, "will": 0, "fort": 0}


static func sanitize_stats(raw) -> Dictionary:
	var out: Dictionary = default_stats()
	if raw is Dictionary:
		for k in STAT_ORDER:
			out[k] = maxi(0, int(raw.get(k, 0)))
	return out


static func total_spent(st: Dictionary) -> int:
	var s: int = 0
	for k in STAT_ORDER:
		s += maxi(0, int(st.get(k, 0)))
	return s


static func preset_stats(idx: int, budget: int) -> Dictionary:
	var out: Dictionary = default_stats()
	var pr: Dictionary = STAT_PRESETS[clampi(idx, 0, STAT_PRESETS.size() - 1)]["w"]
	var wsum: int = 0
	for k in STAT_ORDER:
		wsum += int(pr.get(k, 0))
	if wsum <= 0 or budget <= 0:
		return out
	var used: int = 0
	for k in STAT_ORDER:
		var v: int = int(floor(float(budget) * float(pr.get(k, 0)) / float(wsum)))
		out[k] = v
		used += v
	# Distribute any remainder points to highest-weight attributes
	var rem: int = budget - used
	while rem > 0:
		var best_k: String = "str"
		var best_w: int = -1
		for k in STAT_ORDER:
			var wk: int = int(pr.get(k, 0))
			if wk > best_w:
				best_w = wk
				best_k = k
		out[best_k] += 1
		rem -= 1
	return out


static func random_name(cls_id: String) -> String:
	var pool: Array = NAME_POOLS.get(cls_id, ["Kaelen", "Veyra", "Thane", "Draven"])
	return pool[randi() % pool.size()]


static func presets_for(cls_id: String) -> Array:
	return NAME_POOLS.get(cls_id, ["Kaelen", "Veyra", "Thane", "Draven"])


static func default_for(cls_id: String) -> Dictionary:
	var pool: Array = presets_for(cls_id)
	var body_def: int = 2 if cls_id in ["barbarian", "paladin", "druid", "blood_knight"] else (0 if cls_id in ["rogue", "sorcerer", "necromancer", "demon_hunter"] else 1)
	var mus_def: int = 2 if cls_id in ["barbarian", "druid", "paladin", "monk", "blood_knight"] else 1
	return {
		"hero_name": pool[0],
		"body_type": body_def,
		"muscle": mus_def,
		"height": 1,
		"skin": 1,
		"hair_style": 0,
		"hair_color": 0,
		"beard": 0,
		"eye_glow": 0,
		"costume": 0,
		"dye": 0,
		"show_helm": false, # false by default so custom Hair & Face shine immediately in Creator!
	}


static func randomize_for(cls_id: String, keep_name: String = "") -> Dictionary:
	var nm: String = keep_name if keep_name.strip_edges() != "" else random_name(cls_id)
	return {
		"hero_name": nm,
		"body_type": randi() % BODY_TYPES.size(),
		"muscle": randi() % MUSCLES.size(),
		"height": randi() % HEIGHTS.size(),
		"skin": randi() % SKINS.size(),
		"hair_style": randi() % HAIR_STYLES.size(),
		"hair_color": randi() % HAIR_COLORS.size(),
		"beard": randi() % BEARDS.size(),
		"eye_glow": randi() % EYE_GLOWS.size(),
		"costume": randi() % COSTUMES.size(),
		"dye": randi() % DYES.size(),
		"show_helm": randf() < 0.45,
	}


static func sanitize(app: Dictionary, cls_id: String) -> Dictionary:
	var d: Dictionary = default_for(cls_id)
	for k in d.keys():
		if app.has(k):
			d[k] = app[k]
	var nm: String = String(d["hero_name"]).strip_edges().substr(0, 18)
	if nm == "":
		nm = presets_for(cls_id)[0]
	d["hero_name"] = nm
	d["body_type"] = clampi(int(d["body_type"]), 0, BODY_TYPES.size() - 1)
	d["muscle"] = clampi(int(d["muscle"]), 0, MUSCLES.size() - 1)
	d["height"] = clampi(int(d["height"]), 0, HEIGHTS.size() - 1)
	d["skin"] = clampi(int(d["skin"]), 0, SKINS.size() - 1)
	d["hair_style"] = clampi(int(d["hair_style"]), 0, HAIR_STYLES.size() - 1)
	d["hair_color"] = clampi(int(d["hair_color"]), 0, HAIR_COLORS.size() - 1)
	d["beard"] = clampi(int(d["beard"]), 0, BEARDS.size() - 1)
	d["eye_glow"] = clampi(int(d["eye_glow"]), 0, EYE_GLOWS.size() - 1)
	d["costume"] = clampi(int(d["costume"]), 0, COSTUMES.size() - 1)
	d["dye"] = clampi(int(d["dye"]), 0, DYES.size() - 1)
	d["show_helm"] = bool(d["show_helm"])
	return d
