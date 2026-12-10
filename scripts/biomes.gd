class_name Biomes
extends RefCounted
## Centralized data-driven Biome Registry for Ashfall 3D.
## Unifies all 14 canonical Story Realms (0..13) with 8 expanded open-world Regions (14..21).

static var _cache: Array = [] # Array[BiomeDef]
static var _by_id: Dictionary = {} # id -> BiomeDef

const MATERIALS: Dictionary = {
	"iron_ore": {"name": "Sanctuary Iron", "col": Color(0.68, 0.72, 0.78), "desc": "Forged from fallen abbey vaults and fortress rubble."},
	"whisper_wood": {"name": "Forsaken Heartwood", "col": Color(0.45, 0.74, 0.42), "desc": "Ancient dark timber harvested in the Forsaken Forest."},
	"glacial_shard": {"name": "Glacial Rime Shard", "col": Color(0.52, 0.88, 1.0), "desc": "Crystallized frost core from the Frozen Highlands."},
	"sun_glass": {"name": "Forgotten Sunglass", "col": Color(0.98, 0.80, 0.36), "desc": "Vitrified desert glass forged beneath scorching dunes."},
	"ashen_cinder": {"name": "Ashen Cinder", "col": Color(1.0, 0.46, 0.16), "desc": "Smoldering volcanic ash infused with the Ashen Curse."},
	"bog_ichor": {"name": "Mire Ichor", "col": Color(0.44, 0.90, 0.34), "desc": "Alchemical venom distilled from the Rotting Marshlands."},
	"crimson_hematite": {"name": "Crimson Hematite", "col": Color(0.95, 0.24, 0.30), "desc": "Blood-forged ore mined in the Crimson Kingdom."},
	"void_dust": {"name": "Shattered Void Dust", "col": Color(0.76, 0.46, 1.0), "desc": "Star-fractured dust drifted from the Shattered Void."},
	"abyssal_pearl": {"name": "Drowned Salt Pearl", "col": Color(0.30, 0.86, 0.82), "desc": "Tide-worn relic pried from shipwrecks along the Drowned Coast."},
	"scorched_shard": {"name": "Scorched Relic Shard", "col": Color(1.0, 0.62, 0.22), "desc": "Seasonal Season 1 shard used to empower Ashen Relics."},
	"sovereign_ember": {"name": "Sovereign's Ember", "col": Color(1.0, 0.32, 0.14), "desc": "Rare core dropped by Vaelkor and Corrupted Bosses."},
}

const CRAFT_RECIPES: Array = [
	{
		"id": "temper_weapon_mat",
		"name": "Masterwork Weapon Tempering",
		"desc": "Reforge equipped weapon (+10% damage, preserves Legendary aspect).",
		"gold": 250,
		"mats": {"iron_ore": 3, "whisper_wood": 2},
		"category": "upgrade",
	},
	{
		"id": "reinforce_armor_mat",
		"name": "Highland Plate Reinforcement",
		"desc": "Reinforce equipped Chest Armor (+18 Armor & +24 Max Life).",
		"gold": 240,
		"mats": {"iron_ore": 3, "glacial_shard": 2},
		"category": "upgrade",
	},
	{
		"id": "forge_regional_cache",
		"name": "Forge Regional Masterwork Gear",
		"desc": "Craft a level-matched Rare item (strict 1.0% Legendary chance).",
		"gold": 320,
		"mats": {"sun_glass": 2, "bog_ichor": 2, "crimson_hematite": 1},
		"category": "gear",
	},
	{
		"id": "void_transmute_crystal",
		"name": "Transmute Arcane Crystal",
		"desc": "Condense regional reagents into 1 permanent Arcane Crystal.",
		"gold": 400,
		"mats": {"void_dust": 2, "abyssal_pearl": 2},
		"category": "currency",
	},
	{
		"id": "brew_ashen_ward",
		"name": "Brew Ward of the Badlands",
		"desc": "Craft a 10-minute Ward (+15% Damage & +20 Armor against Cursed foes).",
		"gold": 180,
		"mats": {"ashen_cinder": 3, "bog_ichor": 1},
		"category": "consumable",
	},
]

const EXPANDED_SPECS: Array = [
	{
		"id": "forsaken_forest",
		"name": "Forsaken Forest",
		"subtitle": "Whispering Pine & Ruined Timberlands",
		"theme_idx": 14,
		"min_level": 1,
		"story_req_act": 0,
		"discovery_req": "Open to all adventurers from Sanctuary",
		"env_kit": "forsaken_forest",
		"weather_probs": {"cloudy": 0.30, "rain_storm": 0.28, "heavy_fog": 0.24, "sunny": 0.14, "blood_moon": 0.04},
		"supports_env_seasons": true,
		"spawn_table": [["ghoul", 8.0], ["archer", 6.0], ["marauder", 6.0], ["shaman", 4.0], ["brute", 3.0]],
		"elite_variants": ["Hollow Stalker", "Thornback Ravager", "Mistwood Hunter"],
		"regional_boss": {
			"id": "sylvan_reaper", "name": "Galdreth, the Hollow Stag", "title": "Warden of the Forsaken Wood",
			"hp_mult": 1.65, "dmg_mult": 1.15, "col": Color(0.28, 0.52, 0.30), "eye": Color(0.42, 1.0, 0.56),
			"aura": Color(0.32, 0.88, 0.44), "desc": "An ancient spirit-elk twisted by fallen ash and blackened roots.",
		},
		"preferred_layouts": [0, 2, 5],
		"resources": ["whisper_wood", "iron_ore"],
		"loot_tags": ["ranger", "druid", "nature"],
		"waypoint_name": "Briarwatch Crossing",
		"settlement_name": "Briarwatch Outpost",
		"hazards": ["spore_burst", "storm_lightning"],
		"exploration_rewards": {"xp": 260, "gold": 140, "material": "whisper_wood", "mat_amt": 5, "title": "Pathfinder of the Woods"},
		"ambient_profile": "forest",
		"map_pos": Vector2(0.16, 0.30),
		"map_color": Color(0.36, 0.72, 0.40),
		"description": "Towering blackened pines, overgrown stone bridges, moss-choked abbey ruins, and mist-drenched hollows surrounding Sanctuary.",
		"lore": "Before the Black Star fell, the Forsaken Forest supplied timber for Ashfall's walls. Now wolves and hollow woodsmen stalk the rain-slick trails.",
		"landmarks": ["Mossbound Stone Bridge", "Ruined Woodcutter Lodge", "Weeping Hollow Shrine"],
	},
	{
		"id": "frozen_highlands",
		"name": "Frozen Highlands",
		"subtitle": "Frostbitten Peaks & Glacial Keeps",
		"theme_idx": 15,
		"min_level": 8,
		"story_req_act": 2,
		"discovery_req": "Clear Act II or unlock Adventure Mode",
		"env_kit": "frozen_highlands",
		"weather_probs": {"blizzard": 0.44, "cloudy": 0.24, "heavy_fog": 0.16, "sunny": 0.12, "cosmic_storm": 0.04},
		"supports_env_seasons": true,
		"spawn_table": [["knight", 7.0], ["brute", 6.0], ["archer", 5.0], ["skeleton", 5.0], ["shaman", 4.0]],
		"elite_variants": ["Frostmane Reaver", "Rimebound Sentinel", "Glacier Howler"],
		"regional_boss": {
			"id": "boreal_jarl", "name": "Hrothgar, the Frostbound Jarl", "title": "Sovereign of the Shattered Peaks",
			"hp_mult": 1.85, "dmg_mult": 1.24, "col": Color(0.55, 0.78, 0.96), "eye": Color(0.45, 0.95, 1.0),
			"aura": Color(0.42, 0.86, 1.0), "desc": "A giant northern warlord frozen mid-oath and awoken by winter storms.",
		},
		"preferred_layouts": [1, 4, 6],
		"resources": ["glacial_shard", "iron_ore"],
		"loot_tags": ["frost", "heavy_armor", "nordic"],
		"waypoint_name": "Frostgate Bastion",
		"settlement_name": "Frostgate Refuge",
		"hazards": ["frost_squall", "ice_fissure"],
		"exploration_rewards": {"xp": 480, "gold": 260, "material": "glacial_shard", "mat_amt": 5, "title": "Highland Frostbreaker"},
		"ambient_profile": "blizzard",
		"map_pos": Vector2(0.44, 0.14),
		"map_color": Color(0.56, 0.86, 1.0),
		"description": "Wind-carved mountain passes, frozen waterfalls, abandoned northern castles, and snow-buried siege roads.",
		"lore": "The high passes once held back the boreal frost-tribes. Today only howling blizzards and frozen banners remain atop the battlements.",
		"landmarks": ["Frozen Waterfall Gorge", "Abandoned Highland Keep", "Rime-Covered Watchbridge"],
	},
	{
		"id": "forgotten_sands",
		"name": "Forgotten Sands",
		"subtitle": "Sunscorch Dunes & Buried Obelisks",
		"theme_idx": 16,
		"min_level": 5,
		"story_req_act": 1,
		"discovery_req": "Clear Act I or unlock Adventure Mode",
		"env_kit": "forgotten_sands",
		"weather_probs": {"sandstorm": 0.40, "sunny": 0.36, "cloudy": 0.14, "ashfall_storm": 0.06, "blood_moon": 0.04},
		"supports_env_seasons": false,
		"spawn_table": [["skeleton", 8.0], ["archer", 6.0], ["cultist", 5.0], ["marauder", 5.0], ["brute", 3.0]],
		"elite_variants": ["Dune Scourge", "Sun-Cursed Vizier", "Sirocco Raider"],
		"regional_boss": {
			"id": "sand_colossus", "name": "Khepri-Ra, the Dune Sovereign", "title": "Keeper of the Sunken Vaults",
			"hp_mult": 1.75, "dmg_mult": 1.20, "col": Color(0.90, 0.72, 0.36), "eye": Color(1.0, 0.82, 0.25),
			"aura": Color(0.98, 0.74, 0.26), "desc": "A gilded desert guardian risen from collapsed solar catacombs.",
		},
		"preferred_layouts": [0, 3, 5],
		"resources": ["sun_glass", "iron_ore"],
		"loot_tags": ["solar", "treasure", "desert"],
		"waypoint_name": "Mirage Caravanserai",
		"settlement_name": "Sunwell Camp",
		"hazards": ["sand_vortex", "heat_flare"],
		"exploration_rewards": {"xp": 380, "gold": 220, "material": "sun_glass", "mat_amt": 5, "title": "Dune Seeker"},
		"ambient_profile": "desert",
		"map_pos": Vector2(0.32, 0.78),
		"map_color": Color(0.94, 0.78, 0.42),
		"description": "Endless ochre dunes, wind-scoured aqueduct ruins, hidden desert caves, and emerald oasis springs.",
		"lore": "Beneath these shifting wastes lie seven trade dynasties swallowed overnight when the first sun-shrine cracked.",
		"landmarks": ["Sunken Oasis Cistern", "Collapsed Aqueduct Arch", "Amber Canyon Cave"],
	},
	{
		"id": "ashen_badlands",
		"name": "Ashen Badlands",
		"subtitle": "Cinder Wastes & Epicenter of the Ashen Curse",
		"theme_idx": 17,
		"min_level": 10,
		"story_req_act": 0,
		"discovery_req": "Open to Eternal & Season 1 Heroes",
		"env_kit": "ashen_badlands",
		"weather_probs": {"ashfall_storm": 0.52, "cloudy": 0.18, "blood_moon": 0.14, "heavy_fog": 0.10, "rain_storm": 0.06},
		"supports_env_seasons": false,
		"spawn_table": [["knight", 6.0], ["cultist", 6.0], ["marauder", 6.0], ["brute", 5.0], ["shaman", 4.0]],
		"elite_variants": ["Cinderbound Executioner", "Ash-Cursed Zealot", "Pyre Juggernaut"],
		"regional_boss": {
			"id": "ashen_warden", "name": "Pyre-Lord Malvok", "title": "Herald of the Ashen Sovereign",
			"hp_mult": 2.0, "dmg_mult": 1.30, "col": Color(0.42, 0.20, 0.14), "eye": Color(1.0, 0.42, 0.10),
			"aura": Color(1.0, 0.36, 0.12), "desc": "Commander of Vaelkor's vanguard who ignites the badland craters.",
		},
		"preferred_layouts": [1, 4, 6],
		"resources": ["ashen_cinder", "scorched_shard"],
		"loot_tags": ["ashen", "seasonal", "fire"],
		"waypoint_name": "Cinderfall Watch",
		"settlement_name": "Cinderfall Garrison",
		"hazards": ["ash_eruption", "cinder_fall"],
		"exploration_rewards": {"xp": 620, "gold": 340, "material": "ashen_cinder", "mat_amt": 6, "title": "Cinderwalker"},
		"ambient_profile": "ash_storm",
		"map_pos": Vector2(0.58, 0.46),
		"map_color": Color(1.0, 0.46, 0.22),
		"description": "Scorched basalt plateaus, smoldering craters, shattered obsidian bridges, and ancient cursed shrines pulsing with embers.",
		"lore": "Where the ash storm first tore open the sky, basalt spires cracked and ancient shrines awoke to herald Vaelkor, the Ashen Sovereign.",
		"landmarks": ["Shattered Basalt Bridge", "Awakened Ashen Shrine", "Caldera Spire Ruins"],
	},
	{
		"id": "rotting_marshlands",
		"name": "Rotting Marshlands",
		"subtitle": "Plague Fens & Sunken Timber Bridges",
		"theme_idx": 18,
		"min_level": 12,
		"story_req_act": 3,
		"discovery_req": "Clear Act III or unlock Adventure Mode",
		"env_kit": "rotting_marshlands",
		"weather_probs": {"heavy_fog": 0.40, "rain_storm": 0.34, "cloudy": 0.18, "blood_moon": 0.08},
		"supports_env_seasons": true,
		"spawn_table": [["ghoul", 8.0], ["shaman", 7.0], ["brute", 5.0], ["cultist", 5.0], ["skeleton", 4.0]],
		"elite_variants": ["Blight-Spore Stalker", "Fen Witch-Hound", "Plague Hulk"],
		"regional_boss": {
			"id": "fen_matron", "name": "Vespera, the Mire Hag", "title": "Weaver of the Blighted Fens",
			"hp_mult": 1.90, "dmg_mult": 1.25, "col": Color(0.32, 0.56, 0.26), "eye": Color(0.56, 1.0, 0.30),
			"aura": Color(0.40, 0.92, 0.34), "desc": "A twisted swamp oracle commanding venomous roots and drowned dead.",
		},
		"preferred_layouts": [0, 2, 3],
		"resources": ["bog_ichor", "whisper_wood"],
		"loot_tags": ["poison", "alchemy", "marsh"],
		"waypoint_name": "Rotbridge Ferry",
		"settlement_name": "Stiltwatch Hamlet",
		"hazards": ["mire_miasma", "plague_geyser"],
		"exploration_rewards": {"xp": 560, "gold": 300, "material": "bog_ichor", "mat_amt": 5, "title": "Mire Cleanser"},
		"ambient_profile": "marsh",
		"map_pos": Vector2(0.24, 0.58),
		"map_color": Color(0.46, 0.78, 0.34),
		"description": "Gnarled cypress swamps, rickety wooden walkways over murky rivers, half-sunken villages, and glowing fungal caverns.",
		"lore": "Once fertile river valleys, the marshlands drowned when tainted runoff from the Bonewood Catacombs poisoned the water table.",
		"landmarks": ["Sunken Ferry Walkway", "Drowned Village Belltower", "Fungal Mire Cavern"],
	},
	{
		"id": "crimson_kingdom",
		"name": "Crimson Kingdom",
		"subtitle": "Sanguine Castles & Blood-Moon Ramparts",
		"theme_idx": 19,
		"min_level": 16,
		"story_req_act": 5,
		"discovery_req": "Clear Act V or unlock Adventure Mode",
		"env_kit": "crimson_kingdom",
		"weather_probs": {"blood_moon": 0.42, "cloudy": 0.24, "rain_storm": 0.20, "heavy_fog": 0.14},
		"supports_env_seasons": true,
		"spawn_table": [["knight", 8.0], ["marauder", 7.0], ["cultist", 6.0], ["archer", 5.0], ["brute", 4.0]],
		"elite_variants": ["Sanguine Templar", "Crimson Inquisitor", "Blood-Oath Duelist"],
		"regional_boss": {
			"id": "scarlet_duke", "name": "Archduke Cassian", "title": "Scourge of the Crimson Crown",
			"hp_mult": 2.15, "dmg_mult": 1.34, "col": Color(0.72, 0.14, 0.18), "eye": Color(1.0, 0.18, 0.22),
			"aura": Color(0.96, 0.18, 0.24), "desc": "An undying gothic sovereign who rules over endless blood-lit tournaments.",
		},
		"preferred_layouts": [1, 2, 4],
		"resources": ["crimson_hematite", "iron_ore"],
		"loot_tags": ["blood", "vampiric", "gothic"],
		"waypoint_name": "Scarlet Gatehouse",
		"settlement_name": "Redwall Keep",
		"hazards": ["blood_sigil", "crimson_nova"],
		"exploration_rewards": {"xp": 740, "gold": 420, "material": "crimson_hematite", "mat_amt": 5, "title": "Bane of the Crimson Court"},
		"ambient_profile": "crimson",
		"map_pos": Vector2(0.76, 0.30),
		"map_color": Color(0.92, 0.26, 0.32),
		"description": "Towering gothic fortresses, crimson-bannered bridges, noble courtyards stained by ancient sieges, and candlelit cathedrals.",
		"lore": "The high lords of the eastern marches struck a pact beneath the Scarlet Moon to outlive Ashfall's fall—and doomed their subjects to eternal dusk.",
		"landmarks": ["Bloodstone Drawbridge", "Sanguine Cathedral Nave", "Abandoned Tournament Yard"],
	},
	{
		"id": "shattered_void",
		"name": "Shattered Void",
		"subtitle": "Astral Chasms & Floating Monoliths",
		"theme_idx": 20,
		"min_level": 20,
		"story_req_act": 7,
		"discovery_req": "Clear Act VII or unlock Adventure Mode",
		"env_kit": "shattered_void",
		"weather_probs": {"cosmic_storm": 0.56, "heavy_fog": 0.18, "cloudy": 0.16, "ashfall_storm": 0.10},
		"supports_env_seasons": false,
		"spawn_table": [["cultist", 8.0], ["knight", 6.0], ["shaman", 6.0], ["archer", 5.0], ["brute", 4.0]],
		"elite_variants": ["Riftborne Harbinger", "Astral Warden", "Null-Blade Stalker"],
		"regional_boss": {
			"id": "void_archon", "name": "Zel'vath, the Rift Sovereign", "title": "Architect of the Shattered Sky",
			"hp_mult": 2.35, "dmg_mult": 1.40, "col": Color(0.54, 0.30, 0.88), "eye": Color(0.76, 0.45, 1.0),
			"aura": Color(0.68, 0.36, 1.0), "desc": "A fractured celestial entity weaving rifts between broken realities.",
		},
		"preferred_layouts": [3, 4, 6],
		"resources": ["void_dust", "scorched_shard"],
		"loot_tags": ["astral", "arcane", "endgame"],
		"waypoint_name": "Astral Fracture Anchor",
		"settlement_name": "Starwatch Spire",
		"hazards": ["void_tear", "cosmic_bolt"],
		"exploration_rewards": {"xp": 920, "gold": 540, "material": "void_dust", "mat_amt": 5, "title": "Voidwalker"},
		"ambient_profile": "void",
		"map_pos": Vector2(0.86, 0.56),
		"map_color": Color(0.72, 0.44, 1.0),
		"description": "Suspended obsidian islands, levitating rune-arches, shimmering cosmic storms, and fractured starlight bridges.",
		"lore": "When the Black Star fractured the firmament, chunks of ancient sanctums tore free into a breathless astral expanse.",
		"landmarks": ["Fractured Starlight Bridge", "Levitating Observatory", "Null-Rift Monolith"],
	},
	{
		"id": "drowned_coast",
		"name": "Drowned Coast",
		"subtitle": "Storm-Battered Cliffs & Sunken Shipwrecks",
		"theme_idx": 21,
		"min_level": 14,
		"story_req_act": 4,
		"discovery_req": "Clear Act IV or unlock Adventure Mode",
		"env_kit": "drowned_coast",
		"weather_probs": {"rain_storm": 0.42, "heavy_fog": 0.28, "cloudy": 0.18, "sunny": 0.12},
		"supports_env_seasons": true,
		"spawn_table": [["marauder", 7.0], ["ghoul", 6.0], ["archer", 6.0], ["brute", 5.0], ["shaman", 4.0]],
		"elite_variants": ["Tidebound Corsair", "Barnacle Hulk", "Storm-Caller Siren"],
		"regional_boss": {
			"id": "drowned_admiral", "name": "Captain Vaelen the Drowned", "title": "Scourge of the Sunken Fleet",
			"hp_mult": 2.0, "dmg_mult": 1.28, "col": Color(0.24, 0.58, 0.62), "eye": Color(0.32, 1.0, 0.92),
			"aura": Color(0.26, 0.88, 0.86), "desc": "The phantom admiral of Ashfall's lost armada, bound to the crashing tides.",
		},
		"preferred_layouts": [0, 5, 6],
		"resources": ["abyssal_pearl", "iron_ore"],
		"loot_tags": ["tidal", "storm", "coastal"],
		"waypoint_name": "Saltbreak Lighthouse",
		"settlement_name": "Saltbreak Harbor",
		"hazards": ["tidal_surge", "storm_lightning"],
		"exploration_rewards": {"xp": 660, "gold": 380, "material": "abyssal_pearl", "mat_amt": 5, "title": "Tidebreaker"},
		"ambient_profile": "coast",
		"map_pos": Vector2(0.68, 0.82),
		"map_color": Color(0.34, 0.82, 0.84),
		"description": "Jagged sea cliffs, foaming river deltas, shattered galleon hulls, salt-encrusted sea caves, and a ruined coastal lighthouse.",
		"lore": "Ashfall's grand supply fleet tried to outrun the ash clouds and shattered against the reefs. Every low tide brings their dead ashore.",
		"landmarks": ["Ruined Saltbreak Lighthouse", "Shattered Flagship Hull", "Tidal Sea Cave"],
	},
]


static func ensure_loaded() -> void:
	if not _cache.is_empty():
		return
	_cache.clear()
	_by_id.clear()
	# 1. Build BiomeDef resources for all 14 canonical Story Campaign realms (0..13)
	var camp_pos: Array = [
		Vector2(0.11, 0.42), Vector2(0.20, 0.68), Vector2(0.28, 0.48), Vector2(0.36, 0.30),
		Vector2(0.46, 0.24), Vector2(0.50, 0.64), Vector2(0.58, 0.78), Vector2(0.64, 0.22),
		Vector2(0.72, 0.44), Vector2(0.78, 0.16), Vector2(0.66, 0.62), Vector2(0.40, 0.76),
		Vector2(0.84, 0.70), Vector2(0.91, 0.38),
	]
	var camp_weathers: Array = [
		{"heavy_fog": 0.38, "cloudy": 0.34, "rain_storm": 0.18, "sunny": 0.10},
		{"rain_storm": 0.40, "cloudy": 0.26, "heavy_fog": 0.20, "sunny": 0.14},
		{"sandstorm": 0.38, "sunny": 0.42, "cloudy": 0.14, "ashfall_storm": 0.06},
		{"heavy_fog": 0.46, "cloudy": 0.28, "rain_storm": 0.18, "blood_moon": 0.08},
		{"blizzard": 0.50, "cloudy": 0.22, "heavy_fog": 0.16, "sunny": 0.12},
		{"ashfall_storm": 0.50, "blood_moon": 0.22, "cloudy": 0.18, "heavy_fog": 0.10},
		{"rain_storm": 0.42, "heavy_fog": 0.30, "cloudy": 0.18, "sunny": 0.10},
		{"cosmic_storm": 0.54, "heavy_fog": 0.20, "cloudy": 0.16, "blood_moon": 0.10},
		{"blood_moon": 0.46, "cloudy": 0.24, "rain_storm": 0.18, "heavy_fog": 0.12},
		{"sunny": 0.44, "cloudy": 0.26, "cosmic_storm": 0.20, "rain_storm": 0.10},
		{"ashfall_storm": 0.54, "cloudy": 0.20, "blood_moon": 0.16, "heavy_fog": 0.10},
		{"heavy_fog": 0.44, "rain_storm": 0.32, "cloudy": 0.16, "blood_moon": 0.08},
		{"cloudy": 0.36, "sunny": 0.24, "ashfall_storm": 0.22, "cosmic_storm": 0.18},
		{"cosmic_storm": 0.42, "blood_moon": 0.34, "ashfall_storm": 0.24},
	]
	var camp_mats: Array = [
		["iron_ore"], ["whisper_wood"], ["sun_glass"], ["bog_ichor"], ["glacial_shard"],
		["ashen_cinder"], ["abyssal_pearl"], ["void_dust"], ["crimson_hematite"], ["sun_glass"],
		["ashen_cinder"], ["bog_ichor"], ["iron_ore"], ["void_dust"],
	]
	for i in mini(14, Data.THEMES.size()):
		var th: Dictionary = Data.THEMES[i]
		var act_d: Dictionary = Story.ACTS[i] if i < Story.ACTS.size() else {}
		var b := BiomeDef.new()
		b.id = String(th["id"])
		b.name = String(th["name"])
		b.subtitle = String(th["biome"])
		b.region_group = "campaign"
		b.theme_idx = i
		b.is_expanded = false
		b.min_level = 1 + i * 2
		b.story_req_act = i # Act I (i=0) requires 0; Act II requires 1, etc.
		b.discovery_req = "Campaign Act %d" % (i + 1)
		b.floor_tex_path = "res://assets/textures/floor_%s.png" % b.id
		b.normal_tex_path = "res://assets/textures/floor_%s_n.png" % b.id
		b.env_kit = b.id
		b.lighting_profile = {
			"ambient": th["ambient"], "dir_col": th["dir_col"], "dir_e": th["dir_e"], "torch": th["torch"],
		}
		b.weather_probs = camp_weathers[i]
		b.supports_env_seasons = i in [0, 1, 3, 4, 8, 11]
		b.env_season_tints = {
			"spring": Color(0.96, 1.04, 0.96),
			"summer": Color(1.06, 1.02, 0.94),
			"autumn": Color(1.08, 0.92, 0.80),
			"winter": Color(0.86, 0.96, 1.12),
		}
		b.spawn_table = [["skeleton", 8.0], ["ghoul", 6.0], ["marauder", 6.0], ["archer", 5.0], ["knight", 4.0], ["cultist", 4.0]]
		b.elite_variants = ["Cursed Champion", "Dread Reaver", "Black Star Zealot"]
		b.regional_boss = {
			"id": "act_%d_boss" % (i + 1),
			"name": String(th["boss"]),
			"title": String(act_d.get("title", b.name)),
			"hp_mult": 1.0, "dmg_mult": 1.0,
			"col": th["boss_col"], "eye": th["eye"], "aura": th["torch"],
			"desc": String(act_d.get("intro_text", "")),
		}
		b.preferred_layouts = [i % 7, (i + 2) % 7]
		b.resources = camp_mats[i]
		b.loot_tags = [b.id, "campaign"]
		b.waypoint_name = "%s Waypoint" % b.name
		b.settlement_name = "Sanctuary Camp"
		b.hazards = ["ember_burst"] if i in [5, 10] else ["shadow_nova"]
		b.exploration_rewards = {"xp": 200 + i * 65, "gold": 100 + i * 35, "material": camp_mats[i][0], "mat_amt": 3, "title": ""}
		b.ambient_profile = b.id
		b.seasonal_compatible = true
		b.map_pos = camp_pos[i]
		b.map_color = th["torch"]
		b.description = String(act_d.get("intro_text", b.subtitle))
		var lore_arr: Array = act_d.get("lore", [])
		b.lore = String(lore_arr[0]) if not lore_arr.is_empty() else b.description
		b.landmarks = ["Sanctuary Town Gate", String(act_d.get("shrine_name", "Ancient Shrine")), "Boss Citadel"]
		_cache.append(b)
		_by_id[b.id] = b

	# 2. Build BiomeDef resources for the 8 new expanded explorable regions (14..21)
	for sp in EXPANDED_SPECS:
		var ti: int = int(sp["theme_idx"])
		var th2: Dictionary = Data.THEMES[ti] if ti < Data.THEMES.size() else Data.THEMES[0]
		var b2 := BiomeDef.new()
		b2.id = String(sp["id"])
		b2.name = String(sp["name"])
		b2.subtitle = String(sp["subtitle"])
		b2.region_group = "expanded"
		b2.theme_idx = ti
		b2.is_expanded = true
		b2.min_level = int(sp["min_level"])
		b2.story_req_act = int(sp["story_req_act"])
		b2.discovery_req = String(sp["discovery_req"])
		b2.terrain_asset_path = "res://assets/models/biomes/%s.glb" % b2.id
		b2.floor_tex_path = "res://assets/textures/floor_%s.png" % b2.id
		b2.normal_tex_path = "res://assets/textures/floor_%s_n.png" % b2.id
		b2.env_kit = String(sp["env_kit"])
		b2.lighting_profile = {
			"ambient": th2["ambient"], "dir_col": th2["dir_col"], "dir_e": th2["dir_e"], "torch": th2["torch"],
		}
		b2.weather_probs = sp["weather_probs"]
		b2.supports_env_seasons = bool(sp["supports_env_seasons"])
		b2.env_season_tints = {
			"spring": Color(0.95, 1.06, 0.95),
			"summer": Color(1.07, 1.03, 0.92),
			"autumn": Color(1.10, 0.90, 0.76),
			"winter": Color(0.84, 0.96, 1.14),
		}
		b2.spawn_table = sp["spawn_table"]
		b2.elite_variants = sp["elite_variants"]
		b2.regional_boss = sp["regional_boss"]
		b2.preferred_layouts = sp["preferred_layouts"]
		b2.resources = sp["resources"]
		b2.loot_tags = sp["loot_tags"]
		b2.waypoint_name = String(sp["waypoint_name"])
		b2.settlement_name = String(sp["settlement_name"])
		b2.hazards = sp["hazards"]
		b2.exploration_rewards = sp["exploration_rewards"]
		b2.ambient_profile = String(sp["ambient_profile"])
		b2.seasonal_compatible = true
		b2.map_pos = sp["map_pos"]
		b2.map_color = sp["map_color"]
		b2.description = String(sp["description"])
		b2.lore = String(sp["lore"])
		b2.landmarks = sp["landmarks"]
		_cache.append(b2)
		_by_id[b2.id] = b2


static func all() -> Array:
	ensure_loaded()
	return _cache


static func expanded_only() -> Array:
	ensure_loaded()
	var out: Array = []
	for b in _cache:
		if b.is_expanded:
			out.append(b)
	return out


static func campaign_only() -> Array:
	ensure_loaded()
	var out: Array = []
	for b in _cache:
		if not b.is_expanded:
			out.append(b)
	return out


static func get_by_id(bid: String) -> BiomeDef:
	ensure_loaded()
	return _by_id.get(bid, _cache[0] if not _cache.is_empty() else null)


static func get_by_theme_idx(idx: int) -> BiomeDef:
	ensure_loaded()
	if idx >= 0 and idx < _cache.size():
		return _cache[idx]
	return _cache[0]


static func is_unlocked(b: BiomeDef, completed_acts: Array, campaign_skipped: bool, player_level: int = 1) -> bool:
	if b == null:
		return false
	if b.story_req_act <= 0:
		return true
	if campaign_skipped:
		return true
	if completed_acts.size() >= b.story_req_act:
		return true
	if completed_acts.has(b.story_req_act):
		return true
	# Expanded regions also unlock naturally once the hero reaches their recommended level
	if b.is_expanded and player_level >= b.min_level:
		return true
	return false


static func roll_weather_for(b: BiomeDef, env_season: String = "autumn") -> String:
	ensure_loaded()
	if b == null or b.weather_probs.is_empty():
		return "cloudy"
	var weights: Dictionary = b.weather_probs.duplicate()
	# Environmental season biases weather probabilities naturally
	if b.supports_env_seasons:
		match env_season:
			"winter":
				weights["blizzard"] = float(weights.get("blizzard", 0.08)) * 1.9 + 0.14
				weights["sunny"] = float(weights.get("sunny", 0.10)) * 0.6
			"spring":
				weights["rain_storm"] = float(weights.get("rain_storm", 0.12)) * 1.5 + 0.08
				weights["sunny"] = float(weights.get("sunny", 0.15)) * 1.25
			"summer":
				weights["sunny"] = float(weights.get("sunny", 0.18)) * 1.65 + 0.10
			"autumn":
				weights["heavy_fog"] = float(weights.get("heavy_fog", 0.12)) * 1.45 + 0.06
				weights["cloudy"] = float(weights.get("cloudy", 0.18)) * 1.25
	var total: float = 0.0
	for k in weights.keys():
		total += maxf(0.0, float(weights[k]))
	if total <= 0.001:
		return "cloudy"
	var r: float = randf() * total
	var acc: float = 0.0
	for k in weights.keys():
		acc += maxf(0.0, float(weights[k]))
		if r <= acc:
			return String(k)
	return String(weights.keys()[0])


static func pick_enemy_for(b: BiomeDef, floor_n: int) -> String:
	if b != null and not b.spawn_table.is_empty():
		var total: float = 0.0
		for row in b.spawn_table:
			total += float(row[1])
		var r: float = randf() * total
		var acc: float = 0.0
		for row in b.spawn_table:
			acc += float(row[1])
			if r <= acc:
				return String(row[0])
	# Fallback to global Data.SPAWN_TABLE
	var pool: Array = []
	var tot: float = 0.0
	for row in Data.SPAWN_TABLE:
		if floor_n >= int(row[1]):
			pool.append(row)
			tot += float(row[2])
	var rr: float = randf() * maxf(tot, 0.01)
	var a2: float = 0.0
	for row in pool:
		a2 += float(row[2])
		if rr <= a2:
			return String(row[0])
	return "skeleton"


static func material_name(mat_id: String) -> String:
	return String(MATERIALS.get(mat_id, {}).get("name", mat_id.capitalize()))


static func material_color(mat_id: String) -> Color:
	return MATERIALS.get(mat_id, {}).get("col", Color(0.82, 0.78, 0.68))
