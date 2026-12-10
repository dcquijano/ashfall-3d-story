class_name SeasonMgr
extends Node
## Centralized Season Manager: Eternal & Seasonal Realms, Season 1 (The Ashen Curse),
## 7-Chapter Seasonal Journey, Daily/Weekly/Seasonal Objectives, 100-Tier Free Reward Track,
## Seasons 2-10 Configurable Roadmap, and Idempotent End-of-Season Rollover.

var game

const ACTIVE_SEASON_ID: String = "s1_ashen_curse"
const SEASON_HISTORY_PATH: String = "user://season_history.json"
const ARCHIVED_HEROES_PATH: String = "user://archived_heroes.json"
const ACCOUNT_META_PATH: String = "user://account_meta.json"

var seasons: Array = [] # Array[SeasonDef]
var seasons_by_id: Dictionary = {}
var active_season: SeasonDef = null
var server_time_verified: bool = false
var verified_utc_unix: int = 0

# Season 1: 5 Temporary Ashen Relics (stripped cleanly on season rollover)
const ASHEN_RELICS: Array = [
	{
		"id": "emberheart", "name": "Relic of the Emberheart", "max_rank": 5,
		"cost_cinders": 18, "cost_shards": 2,
		"desc": "+6% Damage per rank & ignites nearby Cursed foes on hit.",
		"bonus": {"dmg": 6.0, "crit": 2.0}, "col": Color(1.0, 0.42, 0.14),
	},
	{
		"id": "ashstride", "name": "Relic of Ashstride", "max_rank": 5,
		"cost_cinders": 16, "cost_shards": 2,
		"desc": "+5% Move Speed & +4% Attack Speed per rank inside Ashen Storms.",
		"bonus": {"mspd": 5.0, "aspd": 4.0}, "col": Color(1.0, 0.66, 0.24),
	},
	{
		"id": "sovereign_ward", "name": "Ward of the Fallen Abbey", "max_rank": 5,
		"cost_cinders": 18, "cost_shards": 2,
		"desc": "+22 Armor & +35 Max Life per rank against Corrupted & Titan attacks.",
		"bonus": {"armor": 22.0, "life": 35.0}, "col": Color(0.92, 0.78, 0.44),
	},
	{
		"id": "cinder_nova", "name": "Cinder Conduit", "max_rank": 5,
		"cost_cinders": 20, "cost_shards": 3,
		"desc": "+8% Critical Damage & +2 Life on Kill per rank while Cursed.",
		"bonus": {"critdmg": 8.0, "lifekill": 2.0}, "col": Color(1.0, 0.28, 0.16),
	},
	{
		"id": "pyre_harvest", "name": "Censer of Ash Harvest", "max_rank": 5,
		"cost_cinders": 15, "cost_shards": 2,
		"desc": "+10% Ashen Cinder & Gold find +4% Minion Damage per rank.",
		"bonus": {"goldfind": 10.0, "minion": 4.0}, "col": Color(0.98, 0.56, 0.20),
	},
]

# Season 1: Vaelkor, the Ashen Sovereign
const VAELKOR_BOSS: Dictionary = {
	"id": "vaelkor",
	"name": "Vaelkor, the Ashen Sovereign",
	"title": "Season 1 Pinnacle Boss · Lord of the Ashen Curse",
	"biome_idx": 17, # Ashen Badlands
	"col": Color(0.32, 0.14, 0.12),
	"eye": Color(1.0, 0.44, 0.08),
	"aura": Color(1.0, 0.34, 0.10),
	"hp_mult": 3.4,
	"dmg_mult": 1.46,
	"phases": ["Phase I: Ashen Sovereignty", "Phase II: The Cinder Tempest", "Phase III: Cataclysm of Ash"],
	"desc": "Awakened by the Black Star's ash storm, Vaelkor commands cursed shrines and three escalating phases of molten cataclysm.",
	"intro_lines": [
		"The ash storm parts above the shattered basalt caldera. Ancient shrines flare in unison...",
		"Vaelkor, the Ashen Sovereign, rises from the cinder throne — his blazing blade split by living fire.",
		"\"Mortals of Sanctuary... every ember you carry belongs to the Ashen Crown!\"",
	],
}

# 7-Chapter Seasonal Journey (Season 1)
const JOURNEY_CHAPTERS: Array = [
	{
		"chapter": 1, "id": "ch1_awakening", "title": "Chapter 1 — The Awakening",
		"reward_xp": 400, "reward_cinders": 35, "reward_title": "Ash-Touched",
		"objectives": [
			{"id": "j1_lvl", "label": "Reach Hero Level 3", "metric": "level", "goal": 3},
			{"id": "j1_kills", "label": "Slay 15 Monsters in any Realm", "metric": "kills", "goal": 15},
			{"id": "j1_shrine", "label": "Activate 1 Ancient Shrine", "metric": "shrines", "goal": 1},
		],
	},
	{
		"chapter": 2, "id": "ch2_darkness", "title": "Chapter 2 — Into the Darkness",
		"reward_xp": 650, "reward_cinders": 55, "reward_title": "Cinder Scout",
		"objectives": [
			{"id": "j2_discover", "label": "Discover 2 Expanded Biomes", "metric": "biomes_discovered", "goal": 2},
			{"id": "j2_cursed", "label": "Slay 8 Cursed Monsters", "metric": "cursed_kills", "goal": 8},
			{"id": "j2_relic", "label": "Upgrade any Ashen Relic to Rank 1", "metric": "relic_ranks", "goal": 1},
		],
	},
	{
		"chapter": 3, "id": "ch3_hunter", "title": "Chapter 3 — Rise of the Hunter",
		"reward_xp": 950, "reward_cinders": 80, "reward_title": "Curse Hunter",
		"objectives": [
			{"id": "j3_elites", "label": "Defeat 6 Elite Monsters", "metric": "elite_kills", "goal": 6},
			{"id": "j3_event", "label": "Complete 1 Dynamic World Event", "metric": "events_done", "goal": 1},
			{"id": "j3_craft", "label": "Craft or Temper Gear once", "metric": "crafts_done", "goal": 1},
		],
	},
	{
		"chapter": 4, "id": "ch4_corrupted", "title": "Chapter 4 — The Corrupted Lands",
		"reward_xp": 1350, "reward_cinders": 110, "reward_title": "Ashen Warden",
		"objectives": [
			{"id": "j4_badlands", "label": "Explore the Ashen Badlands", "metric": "visited_badlands", "goal": 1},
			{"id": "j4_dungeon", "label": "Clear 2 Corrupted or Regional Bosses", "metric": "bosses_slain", "goal": 2},
			{"id": "j4_cinders", "label": "Collect 60 Ashen Cinders", "metric": "cinders_earned", "goal": 60},
		],
	},
	{
		"chapter": 5, "id": "ch5_titans", "title": "Chapter 5 — Slayer of Titans",
		"reward_xp": 1900, "reward_cinders": 150, "reward_title": "Titanbane of Ash",
		"objectives": [
			{"id": "j5_wb", "label": "Defeat 1 Colossal World Boss Titan", "metric": "world_boss_kills", "goal": 1},
			{"id": "j5_lvl", "label": "Reach Hero Level 15", "metric": "level", "goal": 15},
			{"id": "j5_relics", "label": "Reach 5 Total Ashen Relic Ranks", "metric": "relic_ranks", "goal": 5},
		],
	},
	{
		"chapter": 6, "id": "ch6_master", "title": "Chapter 6 — Master of the Realms",
		"reward_xp": 2600, "reward_cinders": 200, "reward_title": "Sovereign Breaker",
		"objectives": [
			{"id": "j6_vaelkor", "label": "Defeat Vaelkor, the Ashen Sovereign", "metric": "vaelkor_kills", "goal": 1},
			{"id": "j6_biomes", "label": "Discover 6 Expanded Biomes", "metric": "biomes_discovered", "goal": 6},
			{"id": "j6_events", "label": "Complete 3 World Events", "metric": "events_done", "goal": 3},
		],
	},
	{
		"chapter": 7, "id": "ch7_ascendant", "title": "Chapter 7 — Ashfall Ascendant",
		"reward_xp": 3800, "reward_cinders": 320, "reward_title": "Ashfall Ascendant",
		"objectives": [
			{"id": "j7_lvl", "label": "Reach Hero Level 25", "metric": "level", "goal": 25},
			{"id": "j7_abyss", "label": "Reach Endless Abyss / Nightmare Floor 16+", "metric": "highest_floor", "goal": 16},
			{"id": "j7_vaelkor2", "label": "Defeat Vaelkor twice or on Hard+ Difficulty", "metric": "vaelkor_kills", "goal": 2},
		],
	},
]

# Daily, Weekly & Seasonal rotating objectives
const DAILY_OBJECTIVES: Array = [
	{"id": "d_slayer", "name": "Daily Purge", "desc": "Slay 20 enemies in any biome", "metric": "kills", "goal": 20, "track_xp": 220, "cinders": 20},
	{"id": "d_cursed", "name": "Cinder Cleanse", "desc": "Defeat 5 Cursed monsters", "metric": "cursed_kills", "goal": 5, "track_xp": 260, "cinders": 25},
	{"id": "d_shrine", "name": "Shrine Keeper", "desc": "Activate 2 Ancient Shrines", "metric": "shrines", "goal": 2, "track_xp": 200, "cinders": 18},
]

const WEEKLY_OBJECTIVES: Array = [
	{"id": "w_events", "name": "Weekly Responder", "desc": "Complete 3 Dynamic World Events", "metric": "events_done", "goal": 3, "track_xp": 650, "cinders": 65},
	{"id": "w_bosses", "name": "Weekly Warlord", "desc": "Defeat 3 Regional or Act Bosses", "metric": "bosses_slain", "goal": 3, "track_xp": 720, "cinders": 75},
	{"id": "w_vaelkor", "name": "Sovereign Challenger", "desc": "Defeat Vaelkor, the Ashen Sovereign", "metric": "vaelkor_kills", "goal": 1, "track_xp": 1100, "cinders": 110},
]

const SEASONAL_CHALLENGES: Array = [
	{"id": "sc_explorer", "name": "Atlas Cartographer", "desc": "Discover all 8 Expanded Biomes", "metric": "biomes_discovered", "goal": 8, "track_xp": 1600, "cinders": 140},
	{"id": "sc_relic_master", "name": "Master of Ashes", "desc": "Accumulate 12 Ashen Relic Ranks", "metric": "relic_ranks", "goal": 12, "track_xp": 1800, "cinders": 160},
	{"id": "sc_titan_slayer", "name": "Titan Conqueror", "desc": "Slay 4 World Boss Titans", "metric": "world_boss_kills", "goal": 4, "track_xp": 2000, "cinders": 200},
]

var reward_track: Array = [] # 100 free tiers built deterministically


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_seasons()
	_build_100_tier_track()


func _build_seasons() -> void:
	seasons.clear()
	seasons_by_id.clear()
	var specs: Array = [
		{
			"id": "s1_ashen_curse", "num": 1, "title": "Season 1 — The Ashen Curse",
			"sub": "Active Playable Season · 90-Day Cycle",
			"desc": "A mysterious ash storm corrupts the lands of Ashfall. Ancient shrines awaken, cursed monsters stalk the Badlands, and Vaelkor, the Ashen Sovereign, rises.",
			"start": "2026-12-01T00:00:00Z", "end": "2027-03-01T00:00:00Z",
			"status": "active", "playable": true,
			"biomes": ["ashen_badlands", "forsaken_forest", "rotting_marshlands", "crimson_kingdom"],
			"mechanics": [
				"Ashen Corruption Zones across featured biomes",
				"Cursed enemy variants dropping Ashen Cinders & Scorched Shards",
				"5 Temporary Ashen Relics (upgradable up to Rank 5)",
				"Corrupted Dungeons & Dynamic Ashfall Storms",
				"Vaelkor, the Ashen Sovereign (3-Phase Pinnacle Boss)",
				"7-Chapter Seasonal Journey & 100-Tier Free Cosmetic Track",
			],
			"boss": VAELKOR_BOSS, "col": Color(1.0, 0.44, 0.16),
		},
		{
			"id": "s2_blood_moon", "num": 2, "title": "Season 2 — Blood Moon", "sub": "Upcoming Season",
			"desc": "An eternal crimson eclipse bathes the Crimson Kingdom in vampiric power as ancient blood-lords hunt beneath the scarlet sky.",
			"start": "2027-03-02T00:00:00Z", "end": "2027-05-31T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["crimson_kingdom", "rotting_marshlands", "forsaken_forest"],
			"mechanics": ["Blood Moon Hunts", "Sanguine Pact Boons", "Crimson Sanctum Raids"],
			"boss": {"id": "s2_boss", "name": "Malrik, the Scarlet Archlord", "title": "Season 2 Boss (Planned)"},
			"col": Color(0.95, 0.22, 0.28),
		},
		{
			"id": "s3_eternal_frost", "num": 3, "title": "Season 3 — Eternal Frost", "sub": "Upcoming Season",
			"desc": "Glacial blizzards march south from the Frozen Highlands, entombing settlements in living rime.",
			"start": "2027-06-01T00:00:00Z", "end": "2027-08-30T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["frozen_highlands", "drowned_coast"],
			"mechanics": ["Frostbound Shrines", "Rime Sigils", "Glacial Siege Events"],
			"boss": {"id": "s3_boss", "name": "Borealis, the Winter Colossus", "title": "Season 3 Boss (Planned)"},
			"col": Color(0.48, 0.86, 1.0),
		},
		{
			"id": "s4_infernal_legion", "num": 4, "title": "Season 4 — Infernal Legion", "sub": "Upcoming Season",
			"desc": "Hellfire warbands pour through caldera fissures, laying siege to Sanctuary outposts.",
			"start": "2027-08-31T00:00:00Z", "end": "2027-11-29T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["ashen_badlands", "forgotten_sands"],
			"mechanics": ["Demon Siege Waves", "Hellforged Charms", "Infernal Citadels"],
			"boss": {"id": "s4_boss", "name": "Baelgor, Warlord of the Pit", "title": "Season 4 Boss (Planned)"},
			"col": Color(1.0, 0.34, 0.14),
		},
		{
			"id": "s5_fallen_gods", "num": 5, "title": "Season 5 — Fallen Gods", "sub": "Upcoming Season",
			"desc": "Shattered pantheon shrines descend from the Sky Sanctum, testing mortals with divine trials.",
			"start": "2027-11-30T00:00:00Z", "end": "2028-02-28T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["forgotten_sands", "shattered_void"],
			"mechanics": ["Divine Trial Altars", "Pantheon Blessings", "Relic Sanctums"],
			"boss": {"id": "s5_boss", "name": "Solarius the Forsaken", "title": "Season 5 Boss (Planned)"},
			"col": Color(0.98, 0.82, 0.34),
		},
		{
			"id": "s6_the_void", "num": 6, "title": "Season 6 — The Void", "sub": "Upcoming Season",
			"desc": "Reality tears open across the Shattered Void, pulling cosmic horrors into mortal realms.",
			"start": "2028-02-29T00:00:00Z", "end": "2028-05-29T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["shattered_void", "drowned_coast"],
			"mechanics": ["Astral Tears", "Void Echoes", "Zero-Gravity Rifts"],
			"boss": {"id": "s6_boss", "name": "Nihilus, Eater of Constellations", "title": "Season 6 Boss (Planned)"},
			"col": Color(0.74, 0.44, 1.0),
		},
		{
			"id": "s7_the_plague", "num": 7, "title": "Season 7 — The Plague", "sub": "Upcoming Season",
			"desc": "A virulent miasma erupts from the Rotting Marshlands, mutating beasts and awakening plague-alchemists.",
			"start": "2028-05-30T00:00:00Z", "end": "2028-08-28T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["rotting_marshlands", "forsaken_forest"],
			"mechanics": ["Plague Outbreaks", "Alchemical Antidotes", "Blighted Hives"],
			"boss": {"id": "s7_boss", "name": "Pestilence Matron Orla", "title": "Season 7 Boss (Planned)"},
			"col": Color(0.46, 0.92, 0.34),
		},
		{
			"id": "s8_dragon_lords", "num": 8, "title": "Season 8 — Dragon Lords", "sub": "Upcoming Season",
			"desc": "Ancient wyrms awaken above the Highlands and Coast, guarding hoards of draconic steel.",
			"start": "2028-08-29T00:00:00Z", "end": "2028-11-27T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["frozen_highlands", "ashen_badlands", "drowned_coast"],
			"mechanics": ["Wyrm Lair Hunts", "Dragonscale Forging", "Skyfire Raids"],
			"boss": {"id": "s8_boss", "name": "Vyrakth, the Ash-Winged Wyrm", "title": "Season 8 Boss (Planned)"},
			"col": Color(0.96, 0.52, 0.20),
		},
		{
			"id": "s9_forgotten_kings", "num": 9, "title": "Season 9 — Forgotten Kings", "sub": "Upcoming Season",
			"desc": "Buried dynasties rise across the Forgotten Sands and Crypts to reclaim their ancient crowns.",
			"start": "2028-11-28T00:00:00Z", "end": "2029-02-26T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["forgotten_sands", "crimson_kingdom"],
			"mechanics": ["Royal Crypt Expeditions", "Crown Signets", "Dynasty Tombs"],
			"boss": {"id": "s9_boss", "name": "Emperor Kaelor the Undying", "title": "Season 9 Boss (Planned)"},
			"col": Color(0.92, 0.76, 0.38),
		},
		{
			"id": "s10_the_apocalypse", "num": 10, "title": "Season 10 — The Apocalypse", "sub": "Upcoming Season",
			"desc": "All ten seals shatter at once as the Eclipse descends over every kingdom of Ashfall.",
			"start": "2029-02-27T00:00:00Z", "end": "2029-05-28T00:00:00Z",
			"status": "upcoming", "playable": false,
			"biomes": ["ashen_badlands", "shattered_void", "crimson_kingdom", "frozen_highlands"],
			"mechanics": ["World-Wide Cataclysms", "Multi-Titan Invasions", "Apex Eclipse Trials"],
			"boss": {"id": "s10_boss", "name": "Apocalyptus, End of Ashfall", "title": "Season 10 Boss (Planned)"},
			"col": Color(1.0, 0.28, 0.42),
		},
	]
	for sp in specs:
		var sd := SeasonDef.new()
		sd.season_id = String(sp["id"])
		sd.season_number = int(sp["num"])
		sd.title = String(sp["title"])
		sd.subtitle = String(sp["sub"])
		sd.description = String(sp["desc"])
		sd.start_utc = String(sp["start"])
		sd.end_utc = String(sp["end"])
		sd.duration_days = 90
		sd.status = String(sp["status"])
		sd.playable = bool(sp["playable"])
		sd.content_version = Settings.game_version
		sd.mechanics = sp["mechanics"]
		sd.featured_biomes = sp["biomes"]
		sd.boss_def = sp["boss"]
		sd.relics = ASHEN_RELICS if sd.season_id == ACTIVE_SEASON_ID else []
		sd.accent_color = sp["col"]
		sd.ranking_rules = {"separate_board": true, "verified_requires_online": true}
		seasons.append(sd)
		seasons_by_id[sd.season_id] = sd
		if sd.season_id == ACTIVE_SEASON_ID:
			active_season = sd


func _build_100_tier_track() -> void:
	reward_track.clear()
	# 100% Free Seasonal Reward Track (100 tiers — zero pay-to-win: cosmetics, titles, dyes, mounts, pets, portal/weapon visuals, materials)
	var milestone_titles: Dictionary = {
		1: "Cinder Initiate", 10: "Ash Stalker", 20: "Shrine Awakener", 30: "Badlands Vanguard",
		40: "Curse Breaker", 50: "Ember Herald", 60: "Storm Forged", 70: "Cinder Sovereign",
		80: "Ashen Champion", 90: "Bane of Vaelkor", 100: "Ascendant of the Ashen Curse",
	}
	var milestone_cosmetics: Dictionary = {
		5: {"kind": "banner", "id": "banner_ash_sigil", "name": "Banner: Sigil of Ash"},
		15: {"kind": "weapon_fx", "id": "wfx_ember_edge", "name": "Weapon Glow: Ember Edge"},
		25: {"kind": "portal_fx", "id": "pfx_cinder_rift", "name": "Portal Effect: Cinder Rift"},
		35: {"kind": "armor_look", "id": "costume_hellfire", "name": "Armor Appearance: Infernal Hellfire", "costume_idx": 5},
		45: {"kind": "pet", "id": "ember_fox", "name": "Companion Pet: Ember Fox"},
		55: {"kind": "banner", "id": "banner_sovereign", "name": "Banner: Vaelkor's Standard"},
		65: {"kind": "weapon_fx", "id": "wfx_ashen_flame", "name": "Weapon Glow: Sovereign Pyre"},
		75: {"kind": "mount", "id": "nightmare", "name": "Seasonal Mount: Nightmare Charger"},
		85: {"kind": "portal_fx", "id": "pfx_sovereign_gate", "name": "Portal Effect: Ashen Sovereign Gate"},
		95: {"kind": "pet", "id": "mini_dragon", "name": "Companion Pet: Cinder Wyrmling"},
		100: {"kind": "armor_look", "id": "costume_archangel", "name": "Mythic Appearance: Ascendant Seraph & Title", "costume_idx": 2},
	}
	for tier in range(1, 101):
		var reward: Dictionary = {
			"tier": tier,
			"xp_req": tier * 200,
			"free": true,
		}
		if milestone_cosmetics.has(tier):
			var mc: Dictionary = milestone_cosmetics[tier]
			reward["kind"] = mc["kind"]
			reward["reward_id"] = mc["id"]
			reward["name"] = mc["name"]
			if mc.has("costume_idx"):
				reward["costume_idx"] = mc["costume_idx"]
			reward["rare"] = true
		elif milestone_titles.has(tier):
			reward["kind"] = "title"
			reward["reward_id"] = "title_s1_t%d" % tier
			reward["name"] = "Title: %s" % milestone_titles[tier]
			reward["title_str"] = milestone_titles[tier]
			reward["rare"] = true
		elif tier % 4 == 0:
			reward["kind"] = "cinders"
			reward["amount"] = 15 + int(tier / 4) * 2
			reward["name"] = "%d Ashen Cinders" % reward["amount"]
			reward["rare"] = false
		elif tier % 4 == 2:
			reward["kind"] = "shards"
			reward["amount"] = 2 + int(tier / 20)
			reward["name"] = "%d Scorched Relic Shards" % reward["amount"]
			reward["rare"] = false
		else:
			reward["kind"] = "gold"
			reward["amount"] = 120 + tier * 15
			reward["name"] = "%d Seasonal Gold Cache" % reward["amount"]
			reward["rare"] = false
		reward_track.append(reward)


static func default_seasonal_data(realm_type: String = "eternal", sid: String = "") -> Dictionary:
	return {
		"realm_type": realm_type,
		"season_id": sid if realm_type == "seasonal" else "",
		"ashen_cinders": 0,
		"scorched_shards": 0,
		"sovereign_embers": 0,
		"corruption_level": 0,
		"active_relic": "",
		"relic_ranks": {}, # relic_id -> int (0..5)
		"track_xp": 0,
		"claimed_tiers": [], # Array of int 1..100
		"claimed_chapters": [], # Array of chapter int 1..7
		"claimed_objectives": [], # Array of objective IDs (prefixed with date/week for repeatables)
		"metrics": {
			"kills": 0, "cursed_kills": 0, "elite_kills": 0, "shrines": 0,
			"events_done": 0, "bosses_slain": 0, "vaelkor_kills": 0,
			"crafts_done": 0, "cinders_earned": 0, "visited_badlands": 0,
		},
	}


func get_season(sid: String) -> SeasonDef:
	return seasons_by_id.get(sid, active_season)


func is_player_seasonal() -> bool:
	return game != null and game.realm_type == "seasonal" and game.active_season_id != ""


func is_biome_corrupted(biome_id: String) -> bool:
	if active_season == null or not active_season.playable:
		return false
	if biome_id == "ashen_badlands":
		return true
	# Rotate active corruption zones every 45 minutes deterministically (UTC)
	var bucket: int = int(Time.get_unix_time_from_system() / 2700.0)
	var fb: Array = active_season.featured_biomes
	if fb.is_empty():
		return false
	var primary: String = String(fb[posmod(bucket, fb.size())])
	var secondary: String = String(fb[posmod(bucket + 1, fb.size())])
	return biome_id == primary or biome_id == secondary


func days_remaining_in_season() -> int:
	if active_season == null:
		return 0
	var now_u: int = int(Time.get_unix_time_from_system())
	var end_u: int = int(Time.get_unix_time_from_datetime_string(active_season.end_utc))
	return maxi(0, int(ceil(float(end_u - now_u) / 86400.0)))


func countdown_text() -> String:
	if active_season == null:
		return "No Active Season"
	var now_u: int = int(Time.get_unix_time_from_system())
	var end_u: int = int(Time.get_unix_time_from_datetime_string(active_season.end_utc))
	var rem: int = maxi(0, end_u - now_u)
	var d: int = rem / 86400
	var h: int = (rem % 86400) / 3600
	var m: int = (rem % 3600) / 60
	return "%dd %02dh %02dm" % [d, h, m]


func current_track_tier(sdata: Dictionary) -> int:
	var txp: int = int(sdata.get("track_xp", 0))
	return clampi(int(txp / 200), 0, 100)


func record_metric(metric: String, delta_val: int = 1) -> void:
	if game == null:
		return
	var sd: Dictionary = game.seasonal_data
	if not sd.has("metrics") or not (sd["metrics"] is Dictionary):
		sd["metrics"] = {}
	sd["metrics"][metric] = int(sd["metrics"].get(metric, 0)) + delta_val
	# Grant Seasonal Reward Track XP for seasonal heroes on real gameplay progress
	if is_player_seasonal():
		var xp_gain: int = 0
		match metric:
			"kills": xp_gain = 4 * delta_val
			"cursed_kills": xp_gain = 14 * delta_val
			"elite_kills": xp_gain = 22 * delta_val
			"shrines": xp_gain = 35 * delta_val
			"events_done": xp_gain = 180 * delta_val
			"bosses_slain": xp_gain = 140 * delta_val
			"vaelkor_kills": xp_gain = 420 * delta_val
			"crafts_done": xp_gain = 30 * delta_val
		if xp_gain > 0:
			var prev_t: int = current_track_tier(sd)
			sd["track_xp"] = int(sd.get("track_xp", 0)) + xp_gain
			var new_t: int = current_track_tier(sd)
			if new_t > prev_t and game.hud != null:
				game.hud.log_msg("Season Track Tier %d Reached! Open Season Hub to claim." % new_t, Color(1.0, 0.72, 0.28))


func add_seasonal_currency(kind: String, amt: int) -> void:
	if game == null or amt <= 0:
		return
	var sd: Dictionary = game.seasonal_data
	sd[kind] = int(sd.get(kind, 0)) + amt
	if kind == "ashen_cinders":
		sd["corruption_level"] = int(sd.get("corruption_level", 0)) + amt
		record_metric("cinders_earned", amt)
	if game.materials is Dictionary:
		if kind == "ashen_cinders":
			game.materials["ashen_cinder"] = int(game.materials.get("ashen_cinder", 0)) + amt
		elif kind == "scorched_shards":
			game.materials["scorched_shard"] = int(game.materials.get("scorched_shard", 0)) + amt
		elif kind == "sovereign_embers":
			game.materials["sovereign_ember"] = int(game.materials.get("sovereign_ember", 0)) + amt


func get_metric_value(metric: String) -> int:
	if game == null:
		return 0
	var sd: Dictionary = game.seasonal_data
	var m: Dictionary = sd.get("metrics", {})
	match metric:
		"level":
			return game.player.level if game.player != null else 1
		"highest_floor":
			return game.highest_floor
		"world_boss_kills":
			return game.world_boss_kills
		"biomes_discovered":
			var cnt: int = 0
			for bid in game.discovered_biomes:
				var b: BiomeDef = Biomes.get_by_id(String(bid))
				if b != null and b.is_expanded:
					cnt += 1
			return cnt
		"relic_ranks":
			var sum_r: int = 0
			var rr: Dictionary = sd.get("relic_ranks", {})
			for k in rr.keys():
				sum_r += int(rr[k])
			return sum_r
		_:
			return int(m.get(metric, 0))


func is_chapter_complete(ch: Dictionary) -> bool:
	for obj in ch.get("objectives", []):
		if get_metric_value(String(obj["metric"])) < int(obj["goal"]):
			return false
	return true


func claim_journey_chapter(ch_num: int) -> Dictionary:
	if game == null or not is_player_seasonal():
		return {"ok": false, "msg": "Only Seasonal characters can claim Journey Chapters."}
	var sd: Dictionary = game.seasonal_data
	var claimed: Array = sd.get("claimed_chapters", [])
	if claimed.has(ch_num):
		return {"ok": false, "msg": "Chapter %d already claimed." % ch_num}
	for ch in JOURNEY_CHAPTERS:
		if int(ch["chapter"]) == ch_num:
			if not is_chapter_complete(ch):
				return {"ok": false, "msg": "Complete all Chapter %d objectives first." % ch_num}
			claimed.append(ch_num)
			sd["claimed_chapters"] = claimed
			sd["track_xp"] = int(sd.get("track_xp", 0)) + int(ch["reward_xp"])
			add_seasonal_currency("ashen_cinders", int(ch["reward_cinders"]))
			var t_str: String = String(ch.get("reward_title", ""))
			if t_str != "" and not game.unlocked_titles.has(t_str):
				game.unlocked_titles.append(t_str)
				_grant_account_unlock("titles", t_str)
			game.save_all(false)
			return {"ok": true, "msg": "Claimed %s (+%d Track XP, +%d Cinders, Title '%s')!" % [ch["title"], ch["reward_xp"], ch["reward_cinders"], t_str]}
	return {"ok": false, "msg": "Unknown chapter."}


func objective_claim_key(prefix: String, obj_id: String) -> String:
	var dt: Dictionary = Time.get_date_dict_from_system(true)
	if prefix == "daily":
		return "d_%04d%02d%02d_%s" % [int(dt["year"]), int(dt["month"]), int(dt["day"]), obj_id]
	if prefix == "weekly":
		var wk: int = int(Time.get_unix_time_from_system() / 604800.0)
		return "w_%d_%s" % [wk, obj_id]
	return "s_%s_%s" % [ACTIVE_SEASON_ID, obj_id]


func claim_objective(prefix: String, obj: Dictionary) -> Dictionary:
	if game == null or not is_player_seasonal():
		return {"ok": false, "msg": "Switch to a Seasonal Hero to claim Seasonal Objectives."}
	var key: String = objective_claim_key(prefix, String(obj["id"]))
	var sd: Dictionary = game.seasonal_data
	var claimed: Array = sd.get("claimed_objectives", [])
	if claimed.has(key):
		return {"ok": false, "msg": "Objective already claimed."}
	if get_metric_value(String(obj["metric"])) < int(obj["goal"]):
		return {"ok": false, "msg": "Objective not yet completed."}
	claimed.append(key)
	sd["claimed_objectives"] = claimed
	sd["track_xp"] = int(sd.get("track_xp", 0)) + int(obj["track_xp"])
	add_seasonal_currency("ashen_cinders", int(obj["cinders"]))
	game.save_all(false)
	return {"ok": true, "msg": "Claimed %s (+%d Track XP, +%d Cinders)!" % [obj["name"], obj["track_xp"], obj["cinders"]]}


func claim_track_tier(tier: int) -> Dictionary:
	if game == null or not is_player_seasonal():
		return {"ok": false, "msg": "Seasonal Hero required to claim Reward Track."}
	if tier < 1 or tier > reward_track.size():
		return {"ok": false, "msg": "Invalid tier."}
	var sd: Dictionary = game.seasonal_data
	if current_track_tier(sd) < tier:
		return {"ok": false, "msg": "Reach Tier %d first." % tier}
	var claimed: Array = sd.get("claimed_tiers", [])
	if claimed.has(tier):
		return {"ok": false, "msg": "Tier %d already claimed." % tier}
	claimed.append(tier)
	sd["claimed_tiers"] = claimed
	var rw: Dictionary = reward_track[tier - 1]
	match String(rw["kind"]):
		"gold":
			if game.player != null:
				game.player.gold += int(rw["amount"])
		"cinders":
			add_seasonal_currency("ashen_cinders", int(rw["amount"]))
		"shards":
			add_seasonal_currency("scorched_shards", int(rw["amount"]))
		"title":
			var ts: String = String(rw["title_str"])
			if not game.unlocked_titles.has(ts):
				game.unlocked_titles.append(ts)
			_grant_account_unlock("titles", ts)
		"mount":
			var mid: String = String(rw["reward_id"])
			if game.player != null and not game.player.owned_mounts.has(mid):
				game.player.owned_mounts.append(mid)
			_grant_account_unlock("mounts", mid)
		"pet":
			var pid: String = String(rw["reward_id"])
			if game.player != null and not game.player.owned_pets.has(pid):
				game.player.owned_pets.append(pid)
			_grant_account_unlock("pets", pid)
		_:
			var cid: String = String(rw["reward_id"])
			if not game.unlocked_cosmetics.has(cid):
				game.unlocked_cosmetics.append(cid)
			_grant_account_unlock("cosmetics", cid)
			if rw.has("costume_idx") and game.player != null:
				game.player.appearance["costume"] = int(rw["costume_idx"])
				game.player.apply_appearance(game.player.appearance)
	game.save_all(false)
	return {"ok": true, "msg": "Claimed Tier %d: %s!" % [tier, rw["name"]]}


func upgrade_relic(relic_id: String) -> Dictionary:
	if game == null or not is_player_seasonal():
		return {"ok": false, "msg": "Ashen Relics are exclusive to active Seasonal Heroes."}
	var rdef: Dictionary = {}
	for r in ASHEN_RELICS:
		if String(r["id"]) == relic_id:
			rdef = r
			break
	if rdef.is_empty():
		return {"ok": false, "msg": "Unknown relic."}
	var sd: Dictionary = game.seasonal_data
	var ranks: Dictionary = sd.get("relic_ranks", {})
	var cur_r: int = int(ranks.get(relic_id, 0))
	if cur_r >= int(rdef["max_rank"]):
		return {"ok": false, "msg": "%s is already Max Rank!" % rdef["name"]}
	var need_c: int = int(rdef["cost_cinders"]) * (cur_r + 1)
	var need_s: int = int(rdef["cost_shards"]) * (cur_r + 1)
	if int(sd.get("ashen_cinders", 0)) < need_c or int(sd.get("scorched_shards", 0)) < need_s:
		return {"ok": false, "msg": "Need %d Cinders & %d Scorched Shards." % [need_c, need_s]}
	sd["ashen_cinders"] = int(sd.get("ashen_cinders", 0)) - need_c
	sd["scorched_shards"] = int(sd.get("scorched_shards", 0)) - need_s
	ranks[relic_id] = cur_r + 1
	sd["relic_ranks"] = ranks
	sd["active_relic"] = relic_id
	if game.player != null:
		game.player.recalc()
	game.save_all(false)
	return {"ok": true, "msg": "%s upgraded to Rank %d & Equipped!" % [rdef["name"], cur_r + 1]}


func equip_relic(relic_id: String) -> Dictionary:
	if game == null or not is_player_seasonal():
		return {"ok": false, "msg": "Ashen Relics require an active Seasonal Hero."}
	var sd: Dictionary = game.seasonal_data
	var ranks: Dictionary = sd.get("relic_ranks", {})
	if int(ranks.get(relic_id, 0)) <= 0:
		return {"ok": false, "msg": "Upgrade this relic to Rank 1 first."}
	sd["active_relic"] = relic_id
	if game.player != null:
		game.player.recalc()
	game.save_all(false)
	return {"ok": true, "msg": "Equipped active Ashen Relic."}


func active_relic_stat_bonus(key: String) -> float:
	if game == null or not is_player_seasonal():
		return 0.0
	var sd: Dictionary = game.seasonal_data
	var aid: String = String(sd.get("active_relic", ""))
	if aid == "":
		return 0.0
	var rank: int = int(sd.get("relic_ranks", {}).get(aid, 0))
	if rank <= 0:
		return 0.0
	for r in ASHEN_RELICS:
		if String(r["id"]) == aid:
			return float(r.get("bonus", {}).get(key, 0.0)) * float(rank)
	return 0.0


# ---- Account-Wide Permanent Metadata, Campaign Skip & Season Rollover ----

static func load_account_meta() -> Dictionary:
	var p: String = _meta_path()
	if FileAccess.file_exists(p):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary:
			return parsed
	return {
		"campaign_completed": false,
		"titles": [],
		"cosmetics": [],
		"mounts": [],
		"pets": [],
		"rollover_completed": [],
	}


static func save_account_meta(meta: Dictionary) -> void:
	Settings.write_json_atomic(_meta_path(), JSON.stringify(meta, "\t"))


static func _meta_path() -> String:
	return "user://autotest_account_meta.json" if Settings.test_mode else ACCOUNT_META_PATH


static func _history_path() -> String:
	return "user://autotest_season_history.json" if Settings.test_mode else SEASON_HISTORY_PATH


static func _archive_path() -> String:
	return "user://autotest_archived_heroes.json" if Settings.test_mode else ARCHIVED_HEROES_PATH


static func _grant_account_unlock(bucket: String, val: String) -> void:
	var meta: Dictionary = load_account_meta()
	var arr: Array = meta.get(bucket, [])
	if not arr.has(val):
		arr.append(val)
		meta[bucket] = arr
		save_account_meta(meta)


static func is_campaign_skip_unlocked() -> bool:
	var meta: Dictionary = load_account_meta()
	if bool(meta.get("campaign_completed", false)):
		return true
	# Also check if any existing roster hero cleared all 14 acts
	for sl in Settings.list_hero_slots():
		if not bool(sl["empty"]):
			var ca: Array = sl["data"].get("completed_acts", [])
			if ca.size() >= Story.ACTS.size():
				meta["campaign_completed"] = true
				save_account_meta(meta)
				return true
	return false


static func mark_campaign_completed() -> void:
	var meta: Dictionary = load_account_meta()
	if not bool(meta.get("campaign_completed", false)):
		meta["campaign_completed"] = true
		save_account_meta(meta)


static func load_season_history() -> Array:
	var p: String = _history_path()
	if FileAccess.file_exists(p):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Array:
			return parsed
	return []


static func load_archived_heroes() -> Array:
	var p: String = _archive_path()
	if FileAccess.file_exists(p):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Array:
			return parsed
	return []


static func save_archived_heroes(arr: Array) -> void:
	Settings.write_json_atomic(_archive_path(), JSON.stringify(arr, "\t"))


func execute_season_rollover(season_id_to_end: String = ACTIVE_SEASON_ID, force: bool = false) -> Dictionary:
	## Idempotent, backed-up, recoverable rollover of seasonal heroes into the Eternal Realm.
	## Never resets or deletes Eternal characters; archives overflow safely if roster is full.
	var meta: Dictionary = load_account_meta()
	var done_list: Array = meta.get("rollover_completed", [])
	if not force and done_list.has(season_id_to_end):
		return {"ok": true, "already_rolled": true, "transferred": 0, "archived": 0, "msg": "Season %s was already rolled over safely." % season_id_to_end}

	# 1. Pre-rollover full roster backup
	var backup_path: String = ("user://autotest_rollover_backup_%s_%d.json" if Settings.test_mode else "user://rollover_backup_%s_%d.json") % [season_id_to_end, int(Time.get_unix_time_from_system())]
	var snap_slots: Array = []
	for sl in Settings.list_hero_slots():
		if not bool(sl["empty"]):
			snap_slots.append(sl["data"])
	Settings.write_json_atomic(backup_path, JSON.stringify({"season_id": season_id_to_end, "slots": snap_slots}, "\t"))

	var transferred: int = 0
	var archived_overflow: int = 0
	var summary_heroes: Array = []
	var archived_list: Array = load_archived_heroes()

	# 2. Convert every hero in season_id_to_end -> Eternal Realm safely
	for si in Settings.MAX_HERO_SLOTS:
		var raw: Dictionary = Settings.peek_slot(si)
		if raw.is_empty():
			continue
		if String(raw.get("realm_type", "eternal")) != "seasonal":
			continue
		if String(raw.get("season_id", "")) != season_id_to_end:
			continue

		var sd: Dictionary = raw.get("seasonal_data", {})
		var cinders: int = int(sd.get("ashen_cinders", 0))
		var shards: int = int(sd.get("scorched_shards", 0))
		var gold_bonus: int = cinders * 8 + shards * 25
		raw["gold"] = int(raw.get("gold", 0)) + gold_bonus

		# Preserve permanent cosmetics, mounts, pets & titles at account level
		for t in raw.get("unlocked_titles", []):
			_grant_account_unlock("titles", String(t))
		for c in raw.get("unlocked_cosmetics", []):
			_grant_account_unlock("cosmetics", String(c))
		for m in raw.get("owned_mounts", []):
			_grant_account_unlock("mounts", String(m))
		for p in raw.get("owned_pets", []):
			_grant_account_unlock("pets", String(p))

		# Strip temporary seasonal powers & expired currencies cleanly
		raw["realm_type"] = "eternal"
		raw["season_id"] = ""
		raw["former_season_id"] = season_id_to_end
		raw["seasonal_data"] = default_seasonal_data("eternal", "")
		if raw.has("materials") and raw["materials"] is Dictionary:
			raw["materials"].erase("scorched_shard")

		# Save in-place in roster slot (never overwrites existing Eternal heroes!)
		Settings.write_json_atomic(Settings._slot_path(si), JSON.stringify(raw, "\t"))
		if si == Settings.active_slot:
			Settings.write_json_atomic(Settings._save_path(), JSON.stringify(raw, "\t"))
		transferred += 1
		summary_heroes.append({
			"hero_id": String(raw.get("hero_id", "")),
			"hero_name": String(raw.get("hero_name", "Hero")),
			"cls_id": String(raw.get("cls_id", "sorcerer")),
			"level": int(raw.get("level", 1)),
			"highest_floor": int(raw.get("highest_floor", 1)),
			"gold_converted": gold_bonus,
		})

	# 3. Archive seasonal rankings snapshot into season_history.json
	var seasonal_ranks: Array = []
	if game != null and game.rankings != null and game.rankings.has_method("get_seasonal_board"):
		seasonal_ranks = game.rankings.get_seasonal_board(season_id_to_end)
	var hist: Array = load_season_history()
	var sdef: SeasonDef = get_season(season_id_to_end)
	hist.insert(0, {
		"season_id": season_id_to_end,
		"title": sdef.title if sdef != null else season_id_to_end,
		"rolled_over_utc": Time.get_datetime_string_from_system(true) + "Z",
		"transferred_heroes": summary_heroes,
		"top_rankings": seasonal_ranks.slice(0, 20),
		"backup_path": backup_path,
	})
	Settings.write_json_atomic(_history_path(), JSON.stringify(hist, "\t"))
	save_archived_heroes(archived_list)

	# 4. Mark rollover idempotently complete & update live active hero if currently loaded
	if not done_list.has(season_id_to_end):
		done_list.append(season_id_to_end)
		meta["rollover_completed"] = done_list
		save_account_meta(meta)
	if game != null and game.realm_type == "seasonal" and game.active_season_id == season_id_to_end:
		game.realm_type = "eternal"
		game.active_season_id = ""
		game.seasonal_data = default_seasonal_data("eternal", "")
		if game.player != null:
			game.player.recalc()

	return {
		"ok": true,
		"already_rolled": false,
		"transferred": transferred,
		"archived": archived_overflow,
		"backup_path": backup_path,
		"msg": "Season Rollover complete: %d hero(es) transferred safely to Eternal Realm (backup saved)." % transferred,
	}


static func archive_hero_slot_safely(slot_idx: int) -> Dictionary:
	## Moves a hero from the 10-slot roster into the safe Archive Vault without deleting it.
	var raw: Dictionary = Settings.peek_slot(slot_idx)
	if raw.is_empty():
		return {"ok": false, "msg": "Slot is empty."}
	var arch: Array = load_archived_heroes()
	raw["archived_utc"] = Time.get_datetime_string_from_system(true) + "Z"
	arch.append(raw)
	save_archived_heroes(arch)
	Settings.delete_slot(slot_idx)
	return {"ok": true, "msg": "Moved %s to Safe Hero Archive Vault." % String(raw.get("hero_name", "Hero"))}


static func restore_archived_hero(arch_idx: int) -> Dictionary:
	var arch: Array = load_archived_heroes()
	if arch_idx < 0 or arch_idx >= arch.size():
		return {"ok": false, "msg": "Invalid archive index."}
	var empty_slot: int = Settings.first_empty_slot()
	if empty_slot < 0:
		return {"ok": false, "msg": "All 10 roster slots are full. Archive or free a slot first."}
	var hero: Dictionary = arch[arch_idx]
	hero["slot_idx"] = empty_slot
	Settings.write_json_atomic(Settings._slot_path(empty_slot), JSON.stringify(hero, "\t"))
	arch.remove_at(arch_idx)
	save_archived_heroes(arch)
	return {"ok": true, "slot": empty_slot, "msg": "Restored %s to Roster Slot #%d." % [String(hero.get("hero_name", "Hero")), empty_slot + 1]}
