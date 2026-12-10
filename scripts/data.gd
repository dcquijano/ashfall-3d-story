class_name Data
extends RefCounted
## Static game data: Season 16 classes, meta builds, skills, enemies, minions, dungeon themes.

const T: int = 48 # tile size in pixels

const CLASS_ORDER: Array = [
	"sorcerer", "rogue", "druid", "warlock",
	"paladin", "spiritborn", "necromancer", "barbarian",
	"monk", "demon_hunter", "blood_knight", "ronin",
]

const TIER_COLORS: Dictionary = {
	"S": Color(1.0, 0.72, 0.18),
	"A+": Color(0.85, 0.45, 1.0),
	"A": Color(0.38, 0.72, 1.0),
	"B+": Color(0.35, 0.85, 0.65),
}

const DIFFICULTY_ORDER: Array = ["easy", "normal", "hard", "hell", "nightmare"]

const DIFFICULTIES: Dictionary = {
	"easy": {
		"name": "Easy", "short": "EASY", "color": Color(0.42, 0.94, 0.56),
		"desc": "Story Mode · Mobs 0.65x HP & 0.60x Dmg · Relaxed Exploration",
		"hp": 0.65, "dmg": 0.60, "speed": 0.92, "extra_mobs": -1, "elite_bonus": -0.15, "xp": 0.85, "gold": 0.85,
	},
	"normal": {
		"name": "Normal", "short": "NORMAL", "color": Color(0.55, 0.86, 1.0),
		"desc": "Classic Campaign · Mobs 1.0x HP & 1.0x Dmg · Balanced Challenge",
		"hp": 1.0, "dmg": 1.0, "speed": 1.0, "extra_mobs": 0, "elite_bonus": 0.0, "xp": 1.0, "gold": 1.0,
	},
	"hard": {
		"name": "Hard", "short": "HARD", "color": Color(1.0, 0.78, 0.28),
		"desc": "Veteran · Mobs 1.55x HP, 1.45x Dmg, +1 Mob/Room & +25% XP",
		"hp": 1.55, "dmg": 1.45, "speed": 1.08, "extra_mobs": 1, "elite_bonus": 0.14, "xp": 1.25, "gold": 1.15,
	},
	"hell": {
		"name": "Hell", "short": "HELL", "color": Color(1.0, 0.36, 0.22),
		"desc": "Torment · Mobs 2.35x HP, 2.05x Dmg, +2 Mobs, 3-Affix Elites & +55% XP",
		"hp": 2.35, "dmg": 2.05, "speed": 1.16, "extra_mobs": 2, "elite_bonus": 0.26, "xp": 1.55, "gold": 1.30,
	},
	"nightmare": {
		"name": "Nightmare", "short": "NIGHTMARE", "color": Color(0.86, 0.34, 1.0),
		"desc": "Ruthless · Mobs 3.40x HP, 2.85x Dmg, +3 Mobs, Brutal Bosses & +90% XP",
		"hp": 3.40, "dmg": 2.85, "speed": 1.24, "extra_mobs": 3, "elite_bonus": 0.38, "xp": 1.90, "gold": 1.45,
	},
}


static func get_difficulty(id: String) -> Dictionary:
	return DIFFICULTIES.get(id, DIFFICULTIES["normal"])

const CLASSES: Dictionary = {
	"sorcerer": {
		"name": "Sorcerer", "tier": "S", "tag": "Mana  |  Elemental Caster",
		"desc": "Dominates the Season 16 meta with orbiting Ball Lightning and explosive pyromancy.",
		"hp": 105.0, "res": 120.0, "res_name": "Mana", "regen": 8.0, "speed": 230.0,
		"color": Color(0.24, 0.36, 0.85), "skin": Color(0.9, 0.76, 0.64),
		"dmin": 4.0, "dmax": 6.0, "res_color": Color(0.2, 0.48, 1.0),
		"builds": [
			{
				"id": "ball_lightning", "name": "Ball Lightning", "tier": "S",
				"passive": "+25% Mana Regen, +15% Attack Speed",
				"bonus": {"rregen": 2.5, "aspd": 15.0, "dmg": 12.0},
				"skills": ["spark", "ball_lightning", "frost_nova", "teleport"],
				"desc": "Surround yourself with orbiting lightning spheres that shred packs as you blink through rooms.",
			},
			{
				"id": "pyromancer", "name": "Inferno Fireball", "tier": "A",
				"passive": "+25% Spell & Burn Damage",
				"bonus": {"dmg": 25.0, "crit": 5.0},
				"skills": ["spark", "fireball", "frost_nova", "teleport"],
				"desc": "Hurl high-impact fireballs that detonate and ignite entire corridors.",
			},
		],
	},
	"rogue": {
		"name": "Rogue", "tier": "S", "tag": "Energy  |  Speed Striker",
		"desc": "Blistering speed-farmer spinning lethal daggers on the move or loosing piercing volleys.",
		"hp": 118.0, "res": 100.0, "res_name": "Energy", "regen": 10.0, "speed": 252.0,
		"color": Color(0.18, 0.54, 0.34), "skin": Color(0.86, 0.7, 0.56),
		"dmin": 4.0, "dmax": 6.0, "res_color": Color(0.95, 0.85, 0.2),
		"builds": [
			{
				"id": "dance_knives", "name": "Dance of Knives", "tier": "S",
				"passive": "+15% Move Speed, +12% Crit Chance",
				"bonus": {"mspd": 15.0, "crit": 12.0, "dmg": 10.0},
				"skills": ["heartseeker", "dance_knives", "shadow_step", "haste"],
				"desc": "Channel a whirling storm of daggers while sprinting through packs at peak velocity.",
			},
			{
				"id": "heartseeker_volley", "name": "Heartseeker Volley", "tier": "A",
				"passive": "+20% Attack Speed, +25% Crit Damage",
				"bonus": {"aspd": 20.0, "critdmg": 25.0},
				"skills": ["heartseeker", "rapid_fire", "volley", "haste"],
				"desc": "Precision archer melting bosses with rapid fans and 360-degree arrow volleys.",
			},
		],
	},
	"druid": {
		"name": "Druid", "tier": "S", "tag": "Spirit  |  Shapeshifter & Storm",
		"desc": "Reworked Season 16 powerhouse: crush packs with Trample or call down relentless storms.",
		"hp": 155.0, "res": 100.0, "res_name": "Spirit", "regen": 6.5, "speed": 238.0,
		"color": Color(0.54, 0.38, 0.2), "skin": Color(0.84, 0.68, 0.52),
		"dmin": 4.5, "dmax": 6.5, "res_color": Color(0.32, 0.86, 0.58),
		"builds": [
			{
				"id": "trample_earth", "name": "Trample Earth", "tier": "S",
				"passive": "+35 Max Life, +20% Damage, +20 Armor",
				"bonus": {"life": 35.0, "dmg": 20.0, "armor": 20.0},
				"skills": ["claw", "trample", "boulder_toss", "earthen_bulwark"],
				"desc": "Unstoppable bear charge that triggers seismic landslides and rolls crushing boulders.",
			},
			{
				"id": "lightning_storm", "name": "Lightning Storm", "tier": "A",
				"passive": "+15% Spirit Regen, +35% Crit Damage",
				"bonus": {"rregen": 2.0, "critdmg": 35.0, "dmg": 10.0},
				"skills": ["storm_strike", "lightning_storm", "trample", "earthen_bulwark"],
				"desc": "Strike targets from afar with cascading thunderbolts while fortified in stone.",
			},
		],
	},
	"warlock": {
		"name": "Warlock", "tier": "A+", "tag": "Wrath  |  Abyssal Summoner",
		"desc": "Channels forbidden Abyssal wrath to cleave souls with Dread Claws and summon demons.",
		"hp": 122.0, "res": 110.0, "res_name": "Wrath", "regen": 7.5, "speed": 232.0,
		"color": Color(0.55, 0.16, 0.68), "skin": Color(0.82, 0.74, 0.78),
		"dmin": 4.2, "dmax": 6.4, "res_color": Color(0.78, 0.25, 0.95),
		"builds": [
			{
				"id": "dread_claws", "name": "Dread Claws", "tier": "S",
				"passive": "+18% Damage, +3 Life on Kill, Life Drain",
				"bonus": {"dmg": 18.0, "lifekill": 4.0, "crit": 6.0},
				"skills": ["abyss_bolt", "dread_claws", "apocalypse", "summon_imp"],
				"desc": "Rip through dense hordes with triple abyssal claw waves and apocalyptic detonations.",
			},
			{
				"id": "abyssal_colossus", "name": "Abyssal Colossus", "tier": "A",
				"passive": "+45% Minion Damage, +1 Max Demon",
				"bonus": {"minion": 45.0, "max_minions": 1, "life": 20.0},
				"skills": ["abyss_bolt", "summon_colossus", "apocalypse", "dread_claws"],
				"desc": "Command a towering Abyssal Colossus and imp swarm while raining dark fire.",
			},
		],
	},
	"paladin": {
		"name": "Paladin", "tier": "A", "tag": "Faith  |  Holy Bastion",
		"desc": "Armored crusader who breaks foes on Thorns retribution or pierces ranks with Holy Light.",
		"hp": 175.0, "res": 100.0, "res_name": "Faith", "regen": 6.0, "speed": 222.0,
		"color": Color(0.85, 0.72, 0.26), "skin": Color(0.88, 0.72, 0.58),
		"dmin": 4.0, "dmax": 6.0, "res_color": Color(1.0, 0.92, 0.45),
		"builds": [
			{
				"id": "thorns_retribution", "name": "Shield of Retribution", "tier": "A",
				"passive": "+45 Armor, +95 Thorns Reflection",
				"bonus": {"armor": 45.0, "thorns": 95.0, "life": 30.0},
				"skills": ["holy_strike", "retribution", "consecration", "aegis_charge"],
				"desc": "An immovable fortress whose Retribution Aura punishes every enemy blow with holy fire.",
			},
			{
				"id": "divine_lance", "name": "Divine Lance Zealot", "tier": "A",
				"passive": "+15% Attack Speed, +15% Damage",
				"bonus": {"aspd": 15.0, "dmg": 15.0, "mspd": 8.0},
				"skills": ["holy_strike", "divine_lance", "consecration", "zeal"],
				"desc": "Fast-paced crusader skewering entire corridors with piercing golden lances.",
			},
		],
	},
	"spiritborn": {
		"name": "Spiritborn", "tier": "A", "tag": "Vigor  |  Spirit Martialist",
		"desc": "Agile jungle guardian weaving Eagle feather volleys, Gorilla might, and Centipede venom.",
		"hp": 132.0, "res": 100.0, "res_name": "Vigor", "regen": 9.5, "speed": 250.0,
		"color": Color(0.14, 0.65, 0.62), "skin": Color(0.76, 0.56, 0.42),
		"dmin": 3.8, "dmax": 5.8, "res_color": Color(0.2, 0.95, 0.85),
		"builds": [
			{
				"id": "quill_volley", "name": "Quill Volley", "tier": "A",
				"passive": "+15% Attack Speed, +12% Move Speed",
				"bonus": {"aspd": 15.0, "mspd": 12.0, "crit": 8.0},
				"skills": ["thrash", "quill_volley", "evade_storm", "gorilla_guard"],
				"desc": "Dash relentlessly with Eagle feathers and unleash shotgun fans of piercing quills.",
			},
			{
				"id": "pestilent_payback", "name": "Pestilent Payback", "tier": "B+",
				"passive": "+30 Armor, +60 Thorns, Venomous Swarm",
				"bonus": {"armor": 30.0, "thorns": 60.0, "dmg": 12.0},
				"skills": ["thrash", "pestilent_swarm", "payback", "gorilla_guard"],
				"desc": "Wrap yourself in orbiting venom clouds and crush attackers with retaliatory Payback.",
			},
		],
	},
	"necromancer": {
		"name": "Necromancer", "tier": "B+", "tag": "Essence  |  Death Commander",
		"desc": "Raises an undead legion from the crypt, detonates corpses, or shatters foes with Bone Spears.",
		"hp": 115.0, "res": 110.0, "res_name": "Essence", "regen": 7.0, "speed": 225.0,
		"color": Color(0.32, 0.42, 0.46), "skin": Color(0.84, 0.84, 0.88),
		"dmin": 3.8, "dmax": 5.8, "res_color": Color(0.45, 0.95, 0.78),
		"builds": [
			{
				"id": "corpse_zoo", "name": "Corpse Zoo", "tier": "A",
				"passive": "+40% Minion Damage, +2 Max Skeletons",
				"bonus": {"minion": 40.0, "max_minions": 2},
				"skills": ["reap", "raise_skeleton", "corpse_explosion", "blood_mist"],
				"desc": "Overwhelm dungeons with Skeleton Warriors, a Bone Golem, and chain Corpse Explosions.",
			},
			{
				"id": "bone_spear", "name": "Bone Spear", "tier": "B+",
				"passive": "+14% Crit Chance, +45% Crit Damage",
				"bonus": {"crit": 14.0, "critdmg": 45.0, "dmg": 10.0},
				"skills": ["bone_splinters", "bone_spear", "corpse_explosion", "blood_mist"],
				"desc": "Fire high-crit piercing bone spears that shatter into lethal splinters.",
			},
		],
	},
	"barbarian": {
		"name": "Barbarian", "tier": "B+", "tag": "Fury  |  Heavy Bruiser",
		"desc": "Classic juggernaut shaking dungeons with Leapquakes and sustained Whirlwind cleaves.",
		"hp": 180.0, "res": 100.0, "res_name": "Fury", "regen": 2.5, "speed": 236.0,
		"color": Color(0.75, 0.22, 0.18), "skin": Color(0.86, 0.66, 0.5),
		"dmin": 4.2, "dmax": 6.4, "res_color": Color(0.92, 0.32, 0.12),
		"builds": [
			{
				"id": "leapquake", "name": "Leapquake", "tier": "A",
				"passive": "+20% Damage, +25 Max Life",
				"bonus": {"dmg": 20.0, "life": 25.0},
				"skills": ["bash", "cleave", "leap_quake", "warcry"],
				"desc": "Chain seismic leaps that erupt into secondary earthquakes and cleave survivors.",
			},
			{
				"id": "whirlwind", "name": "Whirlwind", "tier": "B+",
				"passive": "+20 Armor, +10% Move Speed, +2 Fury/s",
				"bonus": {"armor": 20.0, "mspd": 10.0, "rregen": 2.0},
				"skills": ["bash", "whirlwind", "leap", "warcry"],
				"desc": "Spin into a relentless steel cyclone, carving through crowds while moving.",
			},
		],
	},
	"monk": {
		"name": "Monk", "tier": "S", "tag": "Chi  |  Martial Mystic",
		"desc": "Blazing martial artist unleashing Seven-Sided Strikes and sacred Wave of Light slams.",
		"hp": 146.0, "res": 110.0, "res_name": "Chi", "regen": 9.0, "speed": 256.0,
		"color": Color(0.86, 0.56, 0.16), "skin": Color(0.84, 0.68, 0.54),
		"dmin": 4.2, "dmax": 6.4, "res_color": Color(1.0, 0.84, 0.28),
		"builds": [
			{
				"id": "seven_sided", "name": "Seven-Sided Strike", "tier": "S",
				"passive": "+18% Attack Speed, +15% Move Speed",
				"bonus": {"aspd": 18.0, "mspd": 15.0, "dmg": 12.0},
				"skills": ["crippling_wave", "seven_sided", "dashing_strike", "mantra_light"],
				"desc": "Flash across packs with blinding Dashing Strikes and unleash 7 sacred chi impacts.",
			},
			{
				"id": "wave_of_light", "name": "Wave of Light", "tier": "A",
				"passive": "+24% Skill Damage, +20 Max Chi",
				"bonus": {"dmg": 24.0, "res": 20.0},
				"skills": ["crippling_wave", "wave_of_light", "cyclone_strike", "mantra_light"],
				"desc": "Shatter the earth with radiant golden temple bells and healing wind bursts.",
			},
		],
	},
	"demon_hunter": {
		"name": "Demon Hunter", "tier": "S", "tag": "Hatred  |  Crossbow Slayer",
		"desc": "Relentless dark-fantasy marksman sweeping rooms with Multishot fans and Rain of Vengeance.",
		"hp": 116.0, "res": 120.0, "res_name": "Hatred", "regen": 10.0, "speed": 250.0,
		"color": Color(0.46, 0.12, 0.16), "skin": Color(0.86, 0.74, 0.64),
		"dmin": 4.3, "dmax": 6.5, "res_color": Color(1.0, 0.28, 0.22),
		"builds": [
			{
				"id": "multishot_strafe", "name": "Multishot Strafe", "tier": "S",
				"passive": "+22% Attack Speed, +14% Crit Chance",
				"bonus": {"aspd": 22.0, "crit": 14.0, "dmg": 10.0},
				"skills": ["hungering_bolt", "multishot", "vault_dash", "vengeance_mode"],
				"desc": "Blanket entire corridors in 7-bolt crimson Multishot volleys while Vaulting past danger.",
			},
			{
				"id": "vengeance_rain", "name": "Vengeance Rain", "tier": "A+",
				"passive": "+25% Crit Damage, +18% Damage",
				"bonus": {"critdmg": 25.0, "dmg": 18.0},
				"skills": ["hungering_bolt", "cluster_arrow", "rain_vengeance", "vengeance_mode"],
				"desc": "Rain apocalyptic shadow barrages and explosive Cluster Arrows onto bosses.",
			},
		],
	},
	"blood_knight": {
		"name": "Blood Knight", "tier": "A+", "tag": "Sanguine  |  Crimson Lancer",
		"desc": "Gothic vampire-slayer impaling foes with a Blood Halberd while draining life to stay immortal.",
		"hp": 170.0, "res": 105.0, "res_name": "Sanguine", "regen": 7.5, "speed": 238.0,
		"color": Color(0.56, 0.08, 0.12), "skin": Color(0.84, 0.78, 0.78),
		"dmin": 4.4, "dmax": 6.6, "res_color": Color(0.98, 0.16, 0.24),
		"builds": [
			{
				"id": "crimson_halberd", "name": "Crimson Halberd", "tier": "A+",
				"passive": "+20% Damage, +35 Armor, Life Siphon",
				"bonus": {"dmg": 20.0, "armor": 35.0, "lifekill": 8.0},
				"skills": ["shadow_edge", "skewer_lance", "whirling_strike", "siphon_blood"],
				"desc": "Vault onto packs with Skewer slams, spin your halberd, and siphon blood from every victim.",
			},
			{
				"id": "abomination_drain", "name": "Swarm of Bats", "tier": "A",
				"passive": "+40 Max Life, +12% Crit Chance",
				"bonus": {"life": 40.0, "crit": 12.0, "dmg": 10.0},
				"skills": ["shadow_edge", "blood_tendrils", "swarm_of_bats", "siphon_blood"],
				"desc": "Surround yourself with orbiting shadow bats and lance enemies with life-draining blood tendrils.",
			},
		],
	},
	"ronin": {
		"name": "Ronin", "tier": "A+", "tag": "Focus  |  Shadow Blade",
		"desc": "Master swordsman cleaving demons with lightning Iaido slashes and phantom spirit katanas.",
		"hp": 142.0, "res": 100.0, "res_name": "Focus", "regen": 9.5, "speed": 254.0,
		"color": Color(0.22, 0.26, 0.42), "skin": Color(0.86, 0.72, 0.58),
		"dmin": 4.5, "dmax": 6.8, "res_color": Color(0.38, 0.86, 1.0),
		"builds": [
			{
				"id": "iaido_shadow", "name": "Iaido Shadow Slash", "tier": "S",
				"passive": "+16% Crit Chance, +45% Crit Damage",
				"bonus": {"crit": 16.0, "critdmg": 45.0, "dmg": 10.0},
				"skills": ["katana_draw", "moonlight_slash", "flash_step", "blade_focus"],
				"desc": "Dash through packs in a flash of steel and carve crescent moonlight shockwaves.",
			},
			{
				"id": "tempest_katana", "name": "Tempest Katana", "tier": "A",
				"passive": "+22% Attack Speed, +15% Move Speed",
				"bonus": {"aspd": 22.0, "mspd": 15.0, "dmg": 12.0},
				"skills": ["katana_draw", "dragon_fang", "blossom_storm", "blade_focus"],
				"desc": "Unleash Dragon Fang cyclones and call down 7 falling phantom blade strikes.",
			},
		],
	},
}

# type: melee | proj | nova | leap | teleport | buff | orbit | charge | aura | storm | summon | corpse_boom
const SKILLS: Dictionary = {
	# --- Barbarian ---
	"bash": {"icon": "B", "name": "Bash", "type": "melee", "range": 76.0, "arc": 1.9, "mult": 1.05, "cost": 0.0, "gain": 9.0,
		"cd": 0.0, "time": 0.46, "color": Color(1.0, 0.85, 0.7), "desc": "Smash enemies in front. Generates Fury."},
	"cleave": {"icon": "C", "name": "Cleave", "type": "melee", "range": 108.0, "arc": 6.4, "mult": 1.95, "cost": 25.0, "gain": 0.0,
		"cd": 0.0, "time": 0.5, "color": Color(1.0, 0.45, 0.25), "desc": "Sweep a wide strike hitting everything around you."},
	"whirlwind": {"icon": "W", "name": "Whirlwind", "type": "aura", "aura": "whirlwind", "dur": 2.8, "range": 104.0, "mult": 0.75,
		"cost": 28.0, "cd": 3.5, "time": 0.15, "color": Color(1.0, 0.55, 0.3), "desc": "Spin rapidly for 2.8s, slashing nearby foes while moving."},
	"leap": {"icon": "L", "name": "Leap", "type": "leap", "range": 350.0, "radius": 120.0, "mult": 1.95, "cost": 0.0,
		"cd": 7.0, "time": 0.34, "color": Color(0.95, 0.78, 0.45), "desc": "Leap to target location and slam the ground."},
	"leap_quake": {"icon": "Q", "name": "Leapquake", "type": "leap", "range": 360.0, "radius": 140.0, "mult": 2.1, "quake": true,
		"cost": 0.0, "cd": 5.8, "time": 0.34, "color": Color(1.0, 0.55, 0.18), "desc": "Leap and trigger an erupting earthquake shockwave."},
	"warcry": {"icon": "R", "name": "War Cry", "type": "buff", "buff": "warcry", "dur": 8.0, "cost": 0.0,
		"cd": 14.0, "time": 0.22, "color": Color(1.0, 0.7, 0.2), "desc": "+22% damage and +30 armor for 8s."},

	# --- Sorcerer ---
	"spark": {"icon": "S", "name": "Spark", "type": "proj", "speed": 660.0, "mult": 1.0, "cost": 0.0, "gain": 8.0, "cd": 0.0,
		"time": 0.36, "kind": "orb", "color": Color(0.5, 0.78, 1.0), "pierce": 0, "desc": "Fire a bolt of lightning. Generates Mana."},
	"ball_lightning": {"icon": "O", "name": "Ball Lightning", "type": "orbit", "count": 2, "orbit_r": 96.0, "orbit_spd": 4.8,
		"dur": 6.5, "mult": 0.72, "cost": 26.0, "cd": 1.2, "time": 0.25, "kind": "ball_lightning",
		"color": Color(0.4, 0.82, 1.0), "desc": "Conjure orbiting lightning spheres that rapidly zap enemies."},
	"fireball": {"icon": "F", "name": "Fireball", "type": "proj", "speed": 450.0, "mult": 2.0, "cost": 28.0, "cd": 0.6,
		"time": 0.5, "kind": "fire", "color": Color(1.0, 0.5, 0.15), "explode": 110.0, "burn_dps": 7.0,
		"desc": "Hurl an exploding fireball that ignites enemies."},
	"frost_nova": {"icon": "N", "name": "Frost Nova", "type": "nova", "radius": 195.0, "mult": 1.35, "cost": 26.0, "cd": 5.5,
		"time": 0.35, "slow": 0.6, "slow_dur": 3.5, "color": Color(0.5, 0.88, 1.0), "desc": "Blast nearby enemies and chill them."},
	"teleport": {"icon": "T", "name": "Teleport", "type": "teleport", "range": 350.0, "cost": 0.0, "cd": 4.5,
		"time": 0.18, "color": Color(0.7, 0.5, 1.0), "desc": "Blink to target location with brief invulnerability."},

	# --- Rogue ---
	"heartseeker": {"icon": "H", "name": "Heartseeker", "type": "proj", "speed": 800.0, "mult": 1.05, "cost": 0.0, "gain": 8.0, "cd": 0.0,
		"time": 0.3, "kind": "arrow", "color": Color(0.92, 0.86, 0.6), "pierce": 0, "desc": "Loose a crisp arrow. Generates Energy."},
	"dance_knives": {"icon": "K", "name": "Dance of Knives", "type": "aura", "aura": "dance_knives", "dur": 3.6, "range": 240.0,
		"mult": 0.85, "cost": 26.0, "cd": 4.0, "time": 0.15, "color": Color(0.45, 1.0, 0.72),
		"desc": "Spin lethal daggers at nearby foes while sprinting at +35% speed."},
	"shadow_step": {"icon": "D", "name": "Shadow Step", "type": "charge", "range": 310.0, "width": 70.0, "mult": 2.2, "cost": 0.0,
		"cd": 5.0, "time": 0.2, "color": Color(0.65, 0.35, 1.0), "desc": "Shadow-dash through enemies, striking everyone in your path."},
	"rapid_fire": {"icon": "R", "name": "Rapid Fire", "type": "proj", "speed": 780.0, "mult": 0.9, "cost": 24.0, "cd": 0.0, "count": 3,
		"spread": 0.16, "time": 0.4, "kind": "arrow", "color": Color(1.0, 0.8, 0.4), "pierce": 0, "desc": "Fire a tight fan of three arrows."},
	"volley": {"icon": "V", "name": "Arrow Volley", "type": "proj", "speed": 580.0, "mult": 1.15, "cost": 35.0, "cd": 5.5, "count": 16,
		"ring": true, "time": 0.45, "kind": "arrow", "color": Color(0.95, 0.9, 0.5), "pierce": 1, "desc": "Fire piercing arrows in every direction."},
	"haste": {"icon": "Z", "name": "Haste", "type": "buff", "buff": "haste", "dur": 6.5, "cost": 0.0,
		"cd": 13.5, "time": 0.18, "color": Color(0.5, 1.0, 0.6), "desc": "+25% attack and +22% move speed for 6.5s."},

	# --- Druid ---
	"claw": {"icon": "C", "name": "Shred Claw", "type": "melee", "range": 78.0, "arc": 2.1, "mult": 1.1, "cost": 0.0, "gain": 10.0,
		"cd": 0.0, "time": 0.4, "color": Color(0.75, 0.9, 0.55), "desc": "Savage werewolf slash. Generates Spirit."},
	"storm_strike": {"icon": "S", "name": "Storm Strike", "type": "proj", "speed": 620.0, "mult": 1.0, "cost": 0.0, "gain": 10.0,
		"cd": 0.0, "time": 0.38, "kind": "orb", "color": Color(0.55, 0.9, 1.0), "pierce": 0, "desc": "Arc lightning bolt. Generates Spirit."},
	"trample": {"icon": "T", "name": "Trample", "type": "charge", "range": 350.0, "width": 90.0, "mult": 2.05, "landslide": true,
		"cost": 24.0, "cd": 4.8, "time": 0.28, "color": Color(0.88, 0.65, 0.3),
		"desc": "Transform into a bear and smash through packs, triggering landslides."},
	"boulder_toss": {"icon": "B", "name": "Boulder", "type": "proj", "speed": 330.0, "mult": 1.65, "cost": 28.0, "cd": 2.8,
		"time": 0.45, "kind": "boulder", "color": Color(0.68, 0.58, 0.44), "pierce": 6, "radius": 18.0, "kb": 300.0,
		"desc": "Roll a massive boulder that bowls through every enemy in its path."},
	"lightning_storm": {"icon": "L", "name": "Lightning Storm", "type": "storm", "radius": 185.0, "strikes": 5, "mult": 1.15,
		"cost": 28.0, "cd": 2.6, "time": 0.42, "color": Color(0.55, 0.88, 1.0),
		"desc": "Call down a cascade of 5 lightning bolts onto enemies near the cursor."},
	"earthen_bulwark": {"icon": "E", "name": "Earthen Bulwark", "type": "buff", "buff": "bulwark", "dur": 7.0, "heal_pct": 0.13,
		"cost": 0.0, "cd": 12.0, "time": 0.2, "color": Color(0.75, 0.65, 0.42),
		"desc": "Stone barrier: +42 armor, heal 13% life, and +14% damage for 7s."},

	# --- Warlock ---
	"abyss_bolt": {"icon": "A", "name": "Abyss Bolt", "type": "proj", "speed": 640.0, "mult": 1.05, "cost": 0.0, "gain": 9.0, "cd": 0.0,
		"time": 0.36, "kind": "shadow", "color": Color(0.82, 0.35, 1.0), "pierce": 0, "desc": "Hurl an Abyssal shard. Generates Wrath."},
	"dread_claws": {"icon": "D", "name": "Dread Claws", "type": "proj", "speed": 560.0, "mult": 1.35, "cost": 24.0, "cd": 0.0,
		"count": 3, "spread": 0.24, "time": 0.42, "kind": "claw", "color": Color(0.95, 0.25, 0.72), "pierce": 2, "lifesteal": 0.015,
		"desc": "Unleash three piercing abyssal claw waves that siphon life."},
	"apocalypse": {"icon": "X", "name": "Apocalypse", "type": "nova", "radius": 210.0, "mult": 2.05, "cost": 36.0, "cd": 6.8,
		"time": 0.45, "burn_dps": 8.0, "color": Color(1.0, 0.28, 0.42), "desc": "Detonate abyssal hellfire in a wide ring around you."},
	"summon_imp": {"icon": "I", "name": "Abyssal Imps", "type": "summon", "minion": "imp", "count": 2, "cap": 3, "cost": 20.0,
		"cd": 5.0, "time": 0.3, "color": Color(0.85, 0.35, 1.0), "desc": "Summon Abyssal Imps that fire dark bolts at nearby foes."},
	"summon_colossus": {"icon": "G", "name": "Abyssal Colossus", "type": "summon", "minion": "colossus", "count": 1, "cap": 1,
		"also": "imp", "cost": 30.0, "cd": 7.0, "time": 0.35, "color": Color(0.95, 0.25, 0.55),
		"desc": "Summon a towering Abyssal Colossus to taunt and crush enemies."},

	# --- Paladin ---
	"holy_strike": {"icon": "H", "name": "Holy Strike", "type": "melee", "range": 80.0, "arc": 2.0, "mult": 1.05, "cost": 0.0, "gain": 9.0,
		"cd": 0.0, "time": 0.44, "color": Color(1.0, 0.92, 0.55), "desc": "Radiant blade strike. Generates Faith."},
	"retribution": {"icon": "R", "name": "Retribution Aura", "type": "aura", "aura": "retribution", "dur": 8.0, "range": 135.0,
		"mult": 0.9, "cost": 24.0, "cd": 9.0, "time": 0.22, "color": Color(1.0, 0.85, 0.3),
		"desc": "Holy shield aura: +60 armor, massive Thorns reflection, and radiant pulses."},
	"divine_lance": {"icon": "L", "name": "Divine Lance", "type": "proj", "speed": 820.0, "mult": 2.1, "cost": 24.0, "cd": 0.0,
		"time": 0.42, "kind": "lance", "color": Color(1.0, 0.92, 0.45), "pierce": 5, "radius": 10.0,
		"desc": "Hurl a blazing golden lance that pierces straight through enemy ranks."},
	"consecration": {"icon": "C", "name": "Consecration", "type": "nova", "radius": 185.0, "mult": 1.65, "heal_pct": 0.2,
		"cost": 28.0, "cd": 7.5, "time": 0.35, "color": Color(1.0, 0.95, 0.65),
		"desc": "Sanctify the ground around you, burning enemies and healing 20% life."},
	"aegis_charge": {"icon": "A", "name": "Aegis Charge", "type": "charge", "range": 300.0, "width": 84.0, "mult": 2.1,
		"cost": 0.0, "cd": 5.5, "time": 0.25, "color": Color(1.0, 0.85, 0.4), "desc": "Charge forward behind your shield, slamming enemies aside."},
	"zeal": {"icon": "Z", "name": "Zeal", "type": "buff", "buff": "haste", "dur": 6.5, "cost": 0.0, "cd": 13.5, "time": 0.2,
		"color": Color(1.0, 0.9, 0.4), "desc": "Righteous fervor: +25% attack speed and +22% move speed for 6.5s."},

	# --- Spiritborn ---
	"thrash": {"icon": "T", "name": "Thrash", "type": "melee", "range": 82.0, "arc": 2.2, "mult": 1.0, "cost": 0.0, "gain": 9.0,
		"cd": 0.0, "time": 0.34, "color": Color(0.35, 0.95, 0.82), "desc": "Rapid glaive strike. Generates Vigor."},
	"quill_volley": {"icon": "Q", "name": "Quill Volley", "type": "proj", "speed": 760.0, "mult": 0.82, "cost": 22.0, "cd": 0.0,
		"count": 5, "spread": 0.14, "time": 0.38, "kind": "feather", "color": Color(0.3, 1.0, 0.88), "pierce": 1,
		"desc": "Unleash a 5-feather Eagle fan that pierces enemies."},
	"evade_storm": {"icon": "E", "name": "Eagle Evade", "type": "charge", "range": 290.0, "width": 72.0, "mult": 1.6, "feathers": true,
		"cost": 0.0, "cd": 4.0, "time": 0.2, "color": Color(0.45, 0.95, 1.0),
		"desc": "Swoop forward, firing seeking spirit feathers in every direction."},
	"pestilent_swarm": {"icon": "P", "name": "Pestilent Swarm", "type": "orbit", "count": 3, "orbit_r": 102.0, "orbit_spd": 3.8,
		"dur": 7.0, "mult": 0.6, "poison_dps": 11.0, "cost": 25.0, "cd": 2.0, "time": 0.28, "kind": "swarm",
		"color": Color(0.45, 0.95, 0.25), "desc": "Orbiting Centipede swarms that poison everything they touch."},
	"payback": {"icon": "Y", "name": "Payback", "type": "nova", "radius": 175.0, "mult": 1.95, "cost": 26.0, "cd": 5.4,
		"time": 0.38, "color": Color(0.95, 0.72, 0.25), "desc": "Crush nearby foes with Gorilla force, scaling with your Thorns."},
	"gorilla_guard": {"icon": "G", "name": "Armored Hide", "type": "buff", "buff": "gorilla", "dur": 7.0, "cost": 0.0,
		"cd": 12.5, "time": 0.2, "color": Color(0.85, 0.65, 0.3), "desc": "+50 Armor and +80 Thorns for 7s."},

	# --- Necromancer ---
	"reap": {"icon": "R", "name": "Reap", "type": "melee", "range": 86.0, "arc": 2.5, "mult": 1.0, "cost": 0.0, "gain": 10.0,
		"spawn_corpse": true, "cd": 0.0, "time": 0.44, "color": Color(0.55, 0.95, 0.8),
		"desc": "Sweep a spectral scythe, generating Essence and carving a corpse."},
	"bone_splinters": {"icon": "S", "name": "Bone Splinters", "type": "proj", "speed": 700.0, "mult": 0.55, "cost": 0.0, "gain": 9.0,
		"count": 2, "spread": 0.14, "cd": 0.0, "time": 0.36, "kind": "bone", "color": Color(0.9, 0.88, 0.78), "pierce": 0,
		"desc": "Fire twin bone shards. Generates Essence."},
	"raise_skeleton": {"icon": "Z", "name": "Raise Dead", "type": "summon", "minion": "skeleton", "count": 2, "cap": 4,
		"golem": true, "cost": 22.0, "cd": 4.0, "time": 0.32, "color": Color(0.45, 0.95, 0.75),
		"desc": "Raise Skeleton Warriors and a Bone Golem to fight beside you."},
	"bone_spear": {"icon": "B", "name": "Bone Spear", "type": "proj", "speed": 840.0, "mult": 1.95, "cost": 25.0, "cd": 0.4,
		"time": 0.42, "kind": "lance", "color": Color(0.92, 0.92, 0.84), "pierce": 5, "shatter": true, "radius": 9.0,
		"desc": "Pierce enemies with a Bone Spear that shatters into radial splinters."},
	"corpse_explosion": {"icon": "E", "name": "Corpse Explosion", "type": "corpse_boom", "radius": 150.0, "mult": 1.95,
		"cost": 0.0, "cd": 2.2, "time": 0.25, "color": Color(0.9, 0.25, 0.32),
		"desc": "Detonate up to 3 nearby corpses in violent shadow-blood blasts."},
	"blood_mist": {"icon": "M", "name": "Blood Mist", "type": "aura", "aura": "blood_mist", "dur": 2.2, "range": 90.0, "mult": 0.7,
		"cost": 0.0, "cd": 9.0, "time": 0.15, "color": Color(0.88, 0.14, 0.18),
		"desc": "Become untouchable crimson mist for 2.2s, draining foes and leaving corpses."},

	# --- New Unlockable / Selectable Class Skills (2 Extra Skills per Class!) ---
	"meteor_shower": {"icon": "M", "name": "Meteor Cataclysm", "type": "storm", "radius": 200.0, "strikes": 5, "mult": 1.25,
		"cost": 36.0, "cd": 6.4, "time": 0.44, "burn_dps": 9.0, "color": Color(1.0, 0.36, 0.12),
		"desc": "Call down 5 blazing meteors that scorch enemies with molten fire."},
	"chain_lightning": {"icon": "C", "name": "Arcane Chain", "type": "proj", "speed": 780.0, "mult": 1.18, "count": 3, "spread": 0.22,
		"cost": 24.0, "cd": 1.8, "time": 0.36, "kind": "orb", "pierce": 3, "color": Color(0.45, 0.85, 1.0),
		"desc": "Unleash 3 piercing arc-lightning bolts that rip through enemy ranks."},

	"shadow_trap": {"icon": "T", "name": "Venom Shadow Trap", "type": "nova", "radius": 185.0, "mult": 1.8, "poison_dps": 10.0,
		"cost": 24.0, "cd": 5.8, "time": 0.32, "color": Color(0.38, 0.96, 0.42),
		"desc": "Detonate a shadow-venom shockwave poisoning every nearby foe."},
	"rain_of_arrows": {"icon": "R", "name": "Rain of Arrows", "type": "storm", "radius": 205.0, "strikes": 5, "mult": 1.18,
		"cost": 32.0, "cd": 6.2, "time": 0.42, "color": Color(0.95, 0.86, 0.32),
		"desc": "Call down a deadly hail of 5 piercing volleys from above."},

	"cataclysm": {"icon": "C", "name": "Tempest Cataclysm", "type": "storm", "radius": 215.0, "strikes": 5, "mult": 1.25,
		"cost": 34.0, "cd": 6.8, "time": 0.44, "color": Color(0.42, 0.96, 0.68),
		"desc": "Summon 5 emerald-gold thunderbolts tearing across the battlefield."},
	"hurricane": {"icon": "H", "name": "Feral Hurricane", "type": "nova", "radius": 200.0, "mult": 1.65, "slow": 0.50, "slow_dur": 3.2,
		"cost": 26.0, "cd": 5.6, "time": 0.36, "color": Color(0.55, 0.9, 1.0),
		"desc": "Unleash a howling gale that shreds and chills surrounding enemies."},

	"hellfire_rain": {"icon": "H", "name": "Abyssal Hellfire", "type": "storm", "radius": 205.0, "strikes": 5, "mult": 1.24,
		"cost": 34.0, "cd": 6.6, "time": 0.44, "burn_dps": 10.0, "color": Color(0.98, 0.22, 0.55),
		"desc": "Rain 5 abyssal meteors igniting foes in violet-crimson hellfire."},
	"soul_nova": {"icon": "S", "name": "Soul Harvest", "type": "nova", "radius": 185.0, "mult": 1.6, "heal_pct": 0.16,
		"cost": 26.0, "cd": 7.0, "time": 0.36, "color": Color(0.84, 0.32, 1.0),
		"desc": "Rip soul essence from surrounding foes, healing 16% of your Life."},

	"heavens_fury": {"icon": "F", "name": "Heaven's Fury", "type": "storm", "radius": 205.0, "strikes": 5, "mult": 1.25,
		"cost": 32.0, "cd": 6.5, "time": 0.42, "color": Color(1.0, 0.94, 0.48),
		"desc": "Call down 5 blinding pillars of golden light to smite the wicked."},
	"blessed_hammer": {"icon": "B", "name": "Blessed Hammers", "type": "orbit", "count": 3, "orbit_r": 108.0, "orbit_spd": 4.2,
		"dur": 6.8, "mult": 0.62, "cost": 26.0, "cd": 3.2, "time": 0.28, "kind": "lance", "color": Color(1.0, 0.88, 0.38),
		"desc": "Conjure 3 orbiting golden warhammers that crush everything near you."},

	"jaguar_rush": {"icon": "J", "name": "Jaguar Flame Rush", "type": "charge", "range": 325.0, "width": 80.0, "mult": 1.85,
		"cost": 22.0, "cd": 4.8, "time": 0.26, "color": Color(1.0, 0.48, 0.2),
		"desc": "Blazing jaguar lunge scorching through packs with ferocious momentum."},
	"vortex_strike": {"icon": "V", "name": "Spirit Vortex", "type": "nova", "radius": 190.0, "mult": 1.65, "heal_pct": 0.14,
		"cost": 26.0, "cd": 6.2, "time": 0.35, "color": Color(0.28, 1.0, 0.86),
		"desc": "Detonate a swirling spirit tempest that wounds foes and heals 14% Life."},

	"blight_storm": {"icon": "B", "name": "Blighted Storm", "type": "storm", "radius": 205.0, "strikes": 5, "mult": 1.2,
		"cost": 30.0, "cd": 6.2, "time": 0.42, "poison_dps": 10.0, "color": Color(0.45, 0.96, 0.42),
		"desc": "Drop 5 necrotic blight eruptions poisoning every enemy caught inside."},
	"blood_wave": {"icon": "W", "name": "Crimson Blood Wave", "type": "proj", "speed": 580.0, "mult": 1.2, "count": 4, "spread": 0.2,
		"cost": 28.0, "cd": 4.0, "time": 0.42, "kind": "claw", "pierce": 3, "lifesteal": 0.018, "color": Color(0.95, 0.14, 0.18),
		"desc": "Unleash a 4-wave crimson blood surge that pierces foes and siphons Life."},

	"hammer_ancients": {"icon": "H", "name": "Hammer of Ancients", "type": "nova", "radius": 175.0, "mult": 2.05,
		"cost": 30.0, "cd": 4.8, "time": 0.42, "color": Color(1.0, 0.52, 0.18),
		"desc": "Shatter the stone beneath you in a brutal ancestral shockwave."},
	"iron_maelstrom": {"icon": "M", "name": "Iron Maelstrom", "type": "orbit", "count": 3, "orbit_r": 108.0, "orbit_spd": 4.2,
		"dur": 6.5, "mult": 0.62, "cost": 28.0, "cd": 4.2, "time": 0.28, "kind": "axe", "color": Color(0.92, 0.72, 0.42),
		"desc": "Spin 3 chained steel warblades around yourself shredding nearby foes."},

	# --- Monk ---
	"crippling_wave": {"icon": "W", "name": "Crippling Wave", "type": "melee", "range": 82.0, "arc": 2.3, "mult": 0.95, "cost": 0.0, "gain": 10.0,
		"cd": 0.0, "time": 0.36, "color": Color(1.0, 0.86, 0.34), "desc": "Sweeping martial palm strike. Generates Chi."},
	"seven_sided": {"icon": "7", "name": "Seven-Sided Strike", "type": "storm", "radius": 195.0, "strikes": 5, "mult": 1.15,
		"cost": 32.0, "cd": 5.5, "time": 0.40, "color": Color(1.0, 0.82, 0.24),
		"desc": "Unleash 5 blinding golden chi strikes across nearby enemies."},
	"wave_of_light": {"icon": "L", "name": "Wave of Light", "type": "nova", "radius": 195.0, "mult": 1.95,
		"cost": 30.0, "cd": 4.4, "time": 0.42, "color": Color(1.0, 0.92, 0.48),
		"desc": "Drop a radiant temple bell crushing surrounding foes in golden shockwaves."},
	"dashing_strike": {"icon": "D", "name": "Dashing Strike", "type": "charge", "range": 330.0, "width": 76.0, "mult": 1.65,
		"cost": 0.0, "cd": 4.8, "time": 0.22, "color": Color(1.0, 0.78, 0.28),
		"desc": "Flash forward at lightning speed, smashing every enemy in your path."},
	"cyclone_strike": {"icon": "C", "name": "Cyclone Strike", "type": "nova", "radius": 185.0, "mult": 1.45, "heal_pct": 0.12,
		"cost": 24.0, "cd": 5.6, "time": 0.34, "color": Color(0.55, 0.94, 1.0),
		"desc": "Vortex of sacred wind that damages foes and restores 12% Life."},
	"mantra_light": {"icon": "M", "name": "Mantra of Salvation", "type": "buff", "buff": "warcry", "dur": 7.5, "heal_pct": 0.12,
		"cost": 0.0, "cd": 14.0, "time": 0.20, "color": Color(1.0, 0.92, 0.56),
		"desc": "Sacred chant: +22% Damage, +30 Armor, and heals 12% Life."},
	"sweeping_wind": {"icon": "S", "name": "Sweeping Wind", "type": "orbit", "count": 3, "orbit_r": 104.0, "orbit_spd": 4.4,
		"dur": 6.5, "mult": 0.56, "cost": 26.0, "cd": 3.5, "time": 0.24, "kind": "lance", "color": Color(1.0, 0.84, 0.32),
		"desc": "Surround yourself with 3 spinning golden chi cyclones."},

	# --- Demon Hunter ---
	"hungering_bolt": {"icon": "H", "name": "Hungering Bolt", "type": "proj", "speed": 820.0, "mult": 0.95, "cost": 0.0, "gain": 8.0,
		"cd": 0.0, "time": 0.30, "kind": "arrow", "pierce": 1, "color": Color(1.0, 0.42, 0.28),
		"desc": "Fire a piercing shadow crossbow bolt. Generates Hatred."},
	"multishot": {"icon": "M", "name": "Multishot", "type": "proj", "speed": 760.0, "mult": 0.68, "cost": 26.0, "cd": 0.6,
		"count": 5, "spread": 0.13, "time": 0.40, "kind": "arrow", "pierce": 1, "color": Color(1.0, 0.34, 0.20),
		"desc": "Unleash a sweeping 5-bolt crimson fan across the battlefield."},
	"cluster_arrow": {"icon": "C", "name": "Cluster Arrow", "type": "proj", "speed": 520.0, "mult": 1.95, "cost": 32.0, "cd": 2.2,
		"time": 0.44, "kind": "fire", "explode": 120.0, "burn_dps": 9.0, "color": Color(1.0, 0.30, 0.16),
		"desc": "Launch an explosive hellfire grenade-arrow igniting crowds."},
	"vault_dash": {"icon": "V", "name": "Shadow Vault", "type": "charge", "range": 320.0, "width": 68.0, "mult": 1.55,
		"cost": 0.0, "cd": 4.6, "time": 0.20, "color": Color(0.95, 0.22, 0.34),
		"desc": "Acrobatic roll through enemies leaving burning bolts behind."},
	"rain_vengeance": {"icon": "R", "name": "Rain of Vengeance", "type": "storm", "radius": 210.0, "strikes": 5, "mult": 1.15,
		"cost": 34.0, "cd": 6.5, "time": 0.42, "burn_dps": 8.0, "color": Color(1.0, 0.24, 0.26),
		"desc": "Call down 5 fiery shadow-bolt barrages decimating an entire zone."},
	"vengeance_mode": {"icon": "X", "name": "Vengeance", "type": "buff", "buff": "haste", "dur": 6.5,
		"cost": 0.0, "cd": 14.0, "time": 0.18, "color": Color(1.0, 0.22, 0.24),
		"desc": "Dark transformation: +25% Attack Speed and +22% Move Speed for 6.5s."},
	"strafe_storm": {"icon": "S", "name": "Strafe Cyclone", "type": "aura", "aura": "dance_knives", "dur": 3.4, "range": 235.0,
		"mult": 0.64, "cost": 28.0, "cd": 4.8, "time": 0.15, "color": Color(1.0, 0.36, 0.26),
		"desc": "Spin rapidly firing twin crossbows at nearby foes while moving fast."},

	# --- Blood Knight ---
	"shadow_edge": {"icon": "E", "name": "Shadow's Edge", "type": "melee", "range": 86.0, "arc": 2.2, "mult": 0.98, "cost": 0.0, "gain": 9.0,
		"cd": 0.0, "time": 0.42, "color": Color(0.98, 0.22, 0.28), "desc": "Sweeping crimson halberd slash. Generates Sanguine."},
	"skewer_lance": {"icon": "K", "name": "Skewer", "type": "leap", "range": 340.0, "radius": 135.0, "mult": 2.05, "quake": true,
		"cost": 26.0, "cd": 5.4, "time": 0.34, "color": Color(0.98, 0.16, 0.22),
		"desc": "Vault onto enemies and impale the earth in a crimson shockwave."},
	"whirling_strike": {"icon": "W", "name": "Whirling Strike", "type": "aura", "aura": "whirlwind", "dur": 2.8, "range": 108.0,
		"mult": 0.62, "cost": 28.0, "cd": 4.4, "time": 0.15, "color": Color(0.96, 0.18, 0.26),
		"desc": "Sweep your Blood Halberd in a wide crimson vortex while moving."},
	"siphon_blood": {"icon": "S", "name": "Siphon Blood", "type": "nova", "radius": 185.0, "mult": 1.55, "heal_pct": 0.14,
		"cost": 24.0, "cd": 6.5, "time": 0.36, "color": Color(0.96, 0.12, 0.20),
		"desc": "Drain blood from all nearby enemies, restoring 14% of your Life."},
	"blood_tendrils": {"icon": "T", "name": "Blood Tendrils", "type": "proj", "speed": 720.0, "mult": 1.15, "count": 3, "spread": 0.20,
		"cost": 26.0, "cd": 2.2, "time": 0.40, "kind": "lance", "pierce": 3, "lifesteal": 0.015, "color": Color(1.0, 0.14, 0.22),
		"desc": "Hurl 3 piercing blood lances that siphon health on impact."},
	"swarm_of_bats": {"icon": "B", "name": "Swarm of Bats", "type": "orbit", "count": 3, "orbit_r": 108.0, "orbit_spd": 4.0,
		"dur": 6.5, "mult": 0.54, "poison_dps": 8.0, "cost": 28.0, "cd": 3.4, "time": 0.26, "kind": "swarm",
		"color": Color(0.86, 0.14, 0.34), "desc": "Command 3 orbiting crimson shadow bats tearing through nearby foes."},
	"transfusion": {"icon": "F", "name": "Transfusion", "type": "buff", "buff": "bulwark", "dur": 7.0, "heal_pct": 0.13,
		"cost": 0.0, "cd": 13.0, "time": 0.20, "color": Color(0.98, 0.22, 0.34),
		"desc": "Blood shroud: +40 Armor, +14% Damage, and heals 13% Life."},

	# --- Ronin ---
	"katana_draw": {"icon": "K", "name": "Iaido Draw", "type": "melee", "range": 84.0, "arc": 2.2, "mult": 0.98, "cost": 0.0, "gain": 9.0,
		"cd": 0.0, "time": 0.34, "color": Color(0.45, 0.88, 1.0), "desc": "Razor-fast katana slash. Generates Focus."},
	"moonlight_slash": {"icon": "M", "name": "Moonlight Slash", "type": "proj", "speed": 700.0, "mult": 1.18, "count": 3, "spread": 0.20,
		"cost": 24.0, "cd": 0.8, "time": 0.38, "kind": "claw", "pierce": 2, "color": Color(0.38, 0.86, 1.0),
		"desc": "Release 3 piercing azure crescent sword waves that cleave ranks."},
	"flash_step": {"icon": "F", "name": "Shadow Flash Step", "type": "charge", "range": 340.0, "width": 74.0, "mult": 1.85,
		"cost": 0.0, "cd": 5.0, "time": 0.20, "color": Color(0.45, 0.92, 1.0),
		"desc": "Blink through enemies in a blur of steel, delivering a lethal cut."},
	"blade_focus": {"icon": "Z", "name": "Blade Focus", "type": "buff", "buff": "haste", "dur": 6.5,
		"cost": 0.0, "cd": 13.5, "time": 0.18, "color": Color(0.55, 0.95, 1.0),
		"desc": "Enter zen sword mastery: +25% Attack Speed & +22% Move Speed for 6.5s."},
	"dragon_fang": {"icon": "D", "name": "Dragon Fang Slash", "type": "nova", "radius": 185.0, "mult": 1.95,
		"cost": 28.0, "cd": 4.8, "time": 0.36, "color": Color(0.35, 0.78, 1.0),
		"desc": "360-degree steel tempest severing every monster around you."},
	"blossom_storm": {"icon": "B", "name": "Phantom Blade Storm", "type": "storm", "radius": 205.0, "strikes": 5, "mult": 1.18,
		"cost": 34.0, "cd": 6.4, "time": 0.42, "color": Color(0.95, 0.42, 0.62),
		"desc": "Summon 5 falling phantom katana strikes across the battlefield."},
	"phantom_blades": {"icon": "P", "name": "Spirit Katanas", "type": "orbit", "count": 3, "orbit_r": 106.0, "orbit_spd": 4.4,
		"dur": 6.5, "mult": 0.60, "cost": 26.0, "cd": 3.6, "time": 0.24, "kind": "lance", "color": Color(0.42, 0.88, 1.0),
		"desc": "Orbit 3 spectral azure blades that slice foes around you."},
}

const CLASS_SKILL_POOLS: Dictionary = {
	"sorcerer": ["spark", "ball_lightning", "fireball", "frost_nova", "teleport", "chain_lightning", "meteor_shower"],
	"rogue": ["heartseeker", "dance_knives", "rapid_fire", "volley", "shadow_step", "haste", "shadow_trap", "rain_of_arrows"],
	"druid": ["claw", "storm_strike", "trample", "boulder_toss", "lightning_storm", "earthen_bulwark", "hurricane", "cataclysm"],
	"warlock": ["abyss_bolt", "dread_claws", "apocalypse", "summon_imp", "summon_colossus", "soul_nova", "hellfire_rain"],
	"paladin": ["holy_strike", "retribution", "divine_lance", "consecration", "aegis_charge", "zeal", "blessed_hammer", "heavens_fury"],
	"spiritborn": ["thrash", "quill_volley", "evade_storm", "pestilent_swarm", "payback", "gorilla_guard", "jaguar_rush", "vortex_strike"],
	"necromancer": ["reap", "bone_splinters", "raise_skeleton", "bone_spear", "corpse_explosion", "blood_mist", "blood_wave", "blight_storm"],
	"barbarian": ["bash", "cleave", "whirlwind", "leap_quake", "leap", "warcry", "hammer_ancients", "iron_maelstrom"],
	"monk": ["crippling_wave", "seven_sided", "wave_of_light", "dashing_strike", "cyclone_strike", "mantra_light", "sweeping_wind"],
	"demon_hunter": ["hungering_bolt", "multishot", "cluster_arrow", "vault_dash", "rain_vengeance", "vengeance_mode", "strafe_storm"],
	"blood_knight": ["shadow_edge", "skewer_lance", "whirling_strike", "siphon_blood", "blood_tendrils", "swarm_of_bats", "transfusion"],
	"ronin": ["katana_draw", "moonlight_slash", "flash_step", "blade_focus", "dragon_fang", "blossom_storm", "phantom_blades"],
}

const MINIONS: Dictionary = {
	"skeleton": {"name": "Skeleton Warrior", "hp": 85.0, "dmg_mult": 0.65, "speed": 185.0, "radius": 11.0,
		"range": 34.0, "cd": 0.95, "ranged": false, "taunt": false, "color": Color(0.75, 0.95, 0.85)},
	"golem": {"name": "Bone Golem", "hp": 260.0, "dmg_mult": 1.15, "speed": 145.0, "radius": 19.0,
		"range": 48.0, "cd": 1.35, "ranged": false, "taunt": true, "color": Color(0.86, 0.88, 0.78)},
	"imp": {"name": "Abyssal Imp", "hp": 65.0, "dmg_mult": 0.6, "speed": 195.0, "radius": 10.0,
		"range": 260.0, "cd": 1.15, "ranged": true, "taunt": false, "color": Color(0.82, 0.32, 0.98)},
	"colossus": {"name": "Abyssal Colossus", "hp": 310.0, "dmg_mult": 1.35, "speed": 135.0, "radius": 21.0,
		"range": 54.0, "cd": 1.4, "ranged": false, "taunt": true, "color": Color(0.92, 0.25, 0.48)},
	"guard": {"name": "Sanctuary Sellsword", "hp": 240.0, "dmg_mult": 1.1, "speed": 175.0, "radius": 15.0,
		"range": 42.0, "cd": 1.0, "ranged": false, "taunt": true, "color": Color(0.45, 0.78, 1.0)},
}

# ai: melee | slam | ranged | prop | boss
const ENEMIES: Dictionary = {
	"skeleton": {"name": "Skeleton", "hp": 36.0, "dmg": 7.0, "speed": 92.0, "radius": 13.0, "xp": 9.0, "ai": "melee",
		"range": 30.0, "cd": 1.3, "windup": 0.4, "color": Color(0.84, 0.82, 0.72)},
	"ghoul": {"name": "Ghoul", "hp": 24.0, "dmg": 6.0, "speed": 150.0, "radius": 12.0, "xp": 8.0, "ai": "melee",
		"range": 28.0, "cd": 0.95, "windup": 0.25, "color": Color(0.45, 0.62, 0.35)},
	"brute": {"name": "Flesh Brute", "hp": 130.0, "dmg": 18.0, "speed": 58.0, "radius": 21.0, "xp": 28.0, "ai": "slam",
		"range": 52.0, "cd": 2.2, "windup": 0.85, "slam": 88.0, "color": Color(0.58, 0.3, 0.27)},
	"archer": {"name": "Bone Archer", "hp": 26.0, "dmg": 8.0, "speed": 82.0, "radius": 12.0, "xp": 12.0, "ai": "ranged",
		"range": 400.0, "keep": 230.0, "cd": 2.0, "windup": 0.45, "pspeed": 380.0, "shots": 1, "spread": 0.0,
		"pkind": "arrow", "color": Color(0.72, 0.72, 0.64), "pcolor": Color(0.9, 0.85, 0.6)},
	"cultist": {"name": "Cultist", "hp": 34.0, "dmg": 12.0, "speed": 72.0, "radius": 13.0, "xp": 16.0, "ai": "ranged",
		"range": 430.0, "keep": 280.0, "cd": 2.6, "windup": 0.6, "pspeed": 250.0, "shots": 3, "spread": 0.22,
		"pkind": "fire", "color": Color(0.52, 0.22, 0.62), "pcolor": Color(0.75, 0.3, 1.0)},
	"marauder": {"name": "Blood Marauder", "hp": 54.0, "dmg": 11.0, "speed": 124.0, "radius": 15.0, "xp": 16.0, "ai": "melee",
		"range": 34.0, "cd": 1.05, "windup": 0.32, "color": Color(0.68, 0.22, 0.18)},
	"knight": {"name": "Dread Knight", "hp": 112.0, "dmg": 16.0, "speed": 76.0, "radius": 18.0, "xp": 26.0, "ai": "slam",
		"range": 46.0, "cd": 1.9, "windup": 0.68, "slam": 76.0, "color": Color(0.28, 0.26, 0.36)},
	"shaman": {"name": "Blight Shaman", "hp": 42.0, "dmg": 13.0, "speed": 78.0, "radius": 14.0, "xp": 18.0, "ai": "ranged",
		"range": 410.0, "keep": 255.0, "cd": 2.3, "windup": 0.52, "pspeed": 290.0, "shots": 2, "spread": 0.18,
		"pkind": "fire", "color": Color(0.22, 0.56, 0.32), "pcolor": Color(0.36, 0.96, 0.45)},
	"boss": {"name": "Boss", "hp": 850.0, "dmg": 20.0, "speed": 88.0, "radius": 30.0, "xp": 220.0, "ai": "boss",
		"range": 70.0, "cd": 1.4, "windup": 0.6, "color": Color(0.85, 0.85, 0.75)},
	"barrel": {"name": "Barrel", "hp": 8.0, "dmg": 0.0, "speed": 0.0, "radius": 14.0, "xp": 0.0, "ai": "prop",
		"color": Color(0.45, 0.3, 0.16)},
	"chest": {"name": "Chest", "hp": 18.0, "dmg": 0.0, "speed": 0.0, "radius": 18.0, "xp": 0.0, "ai": "prop",
		"color": Color(0.55, 0.38, 0.14)},
}

# [kind, min_floor, weight]
const SPAWN_TABLE: Array = [
	["skeleton", 1, 9.0], ["ghoul", 1, 5.0], ["marauder", 1, 6.0], ["archer", 1, 4.0],
	["brute", 2, 3.0], ["knight", 2, 4.0], ["shaman", 2, 4.0], ["cultist", 3, 5.0],
	["knight", 4, 4.0], ["marauder", 3, 4.0],
]

# Rideable 3D Mounts (Shop -> Quartermaster Torin's Royal Stables · Toggle Riding with [R]!)
# Fairly rebalanced stats + prestige endgame pricing (already-owned Mounts are ALWAYS preserved!).
const MOUNT_ORDER: Array = ["warhorse", "desert_steed", "frost_wolf", "jungle_panther", "nightmare", "celestial_pegasus"]
const MOUNTS: Dictionary = {
	"warhorse": {
		"name": "Ashfall Warhorse", "rarity": 1, "gold": 1200, "crystals": 0, "shape": "horse",
		"coat": Color(0.42, 0.26, 0.15), "mane": Color(0.14, 0.10, 0.08), "armor": Color(0.55, 0.56, 0.62), "glow": Color(0.95, 0.78, 0.32),
		"stats": {"mspd": 18.0, "life": 14.0, "armor": 6.0},
		"desc": "+18% Ride Speed · +14 Life · +6 Armor",
	},
	"desert_steed": {
		"name": "Sunscorch Strider", "rarity": 1, "gold": 2400, "crystals": 0, "shape": "horse",
		"coat": Color(0.76, 0.60, 0.36), "mane": Color(0.52, 0.36, 0.18), "armor": Color(0.86, 0.68, 0.24), "glow": Color(1.0, 0.78, 0.26),
		"stats": {"mspd": 21.0, "armor": 10.0, "goldfind": 6.0},
		"desc": "+21% Ride Speed · +10 Armor · +6% Gold Find",
	},
	"frost_wolf": {
		"name": "Frostfang Direwolf", "rarity": 2, "gold": 4500, "crystals": 2, "shape": "wolf",
		"coat": Color(0.68, 0.76, 0.84), "mane": Color(0.88, 0.94, 1.0), "armor": Color(0.32, 0.52, 0.72), "glow": Color(0.38, 0.88, 1.0),
		"stats": {"mspd": 24.0, "dmg": 5.0, "crit": 2.0},
		"desc": "+24% Ride Speed · +5% Damage · +2% Crit",
	},
	"jungle_panther": {
		"name": "Emerald Stalker", "rarity": 2, "gold": 7500, "crystals": 4, "shape": "panther",
		"coat": Color(0.10, 0.18, 0.14), "mane": Color(0.18, 0.44, 0.26), "armor": Color(0.28, 0.76, 0.44), "glow": Color(0.34, 1.0, 0.56),
		"stats": {"mspd": 26.0, "aspd": 6.0, "crit": 2.5},
		"desc": "+26% Ride Speed · +6% Atk Spd · +2.5% Crit",
	},
	"nightmare": {
		"name": "Obsidian Nightmare", "rarity": 2, "gold": 14000, "crystals": 8, "shape": "horse",
		"coat": Color(0.11, 0.09, 0.12), "mane": Color(1.0, 0.38, 0.10), "armor": Color(0.28, 0.12, 0.12), "glow": Color(1.0, 0.36, 0.08),
		"stats": {"mspd": 28.0, "dmg": 7.0, "life": 22.0, "critdmg": 8.0},
		"desc": "+28% Ride Speed · +7% Dmg · +22 Life · +8% Crit Dmg",
	},
	"celestial_pegasus": {
		"name": "Celestial Winged Steed", "rarity": 3, "gold": 25000, "crystals": 15, "shape": "pegasus",
		"coat": Color(0.92, 0.90, 0.85), "mane": Color(0.98, 0.82, 0.34), "armor": Color(0.94, 0.76, 0.28), "glow": Color(1.0, 0.92, 0.52),
		"stats": {"mspd": 32.0, "dmg": 9.0, "crit": 3.5, "life": 30.0, "goldfind": 8.0},
		"desc": "+32% Ride Speed · +9% Dmg · +3.5% Crit · +30 Life · +8% Gold",
	},
}

# Collectible 3D Companion Pets (Shop -> Torin / Seraphina / Lyra · Fair stats + prestige pricing!)
const PET_ORDER: Array = ["hound", "ember_fox", "frost_owl", "shadow_raven", "jungle_cub", "gold_scarab", "abyss_imp", "mini_dragon"]
const PETS: Dictionary = {
	"hound": {
		"name": "Sanctuary Hound", "rarity": 1, "gold": 900, "crystals": 0, "shape": "quad", "fly": false,
		"col": Color(0.54, 0.38, 0.24), "accent": Color(0.88, 0.70, 0.28), "glow": Color(1.0, 0.84, 0.38),
		"stats": {"goldfind": 5.0, "life": 12.0},
		"desc": "+5% Gold & XP · +12 Max Life · Auto-Magnet Gold",
	},
	"ember_fox": {
		"name": "Cinder Fox", "rarity": 1, "gold": 1800, "crystals": 0, "shape": "quad", "fly": false,
		"col": Color(0.86, 0.34, 0.14), "accent": Color(1.0, 0.74, 0.30), "glow": Color(1.0, 0.48, 0.14),
		"stats": {"dmg": 4.0, "mspd": 4.0},
		"desc": "+4% Damage · +4% Move Speed",
	},
	"frost_owl": {
		"name": "Glacier Owl", "rarity": 2, "gold": 3200, "crystals": 1, "shape": "bird", "fly": true,
		"col": Color(0.82, 0.90, 0.96), "accent": Color(0.42, 0.76, 0.96), "glow": Color(0.38, 0.88, 1.0),
		"stats": {"crit": 2.5, "rregen": 1.0},
		"desc": "+2.5% Crit Chance · +1.0 Resource/s",
	},
	"shadow_raven": {
		"name": "Shadow Raven", "rarity": 2, "gold": 4800, "crystals": 2, "shape": "bird", "fly": true,
		"col": Color(0.12, 0.12, 0.18), "accent": Color(0.55, 0.24, 0.82), "glow": Color(0.82, 0.38, 1.0),
		"stats": {"critdmg": 9.0, "aspd": 4.5},
		"desc": "+9% Crit Damage · +4.5% Attack Speed",
	},
	"jungle_cub": {
		"name": "Emerald Panther Cub", "rarity": 2, "gold": 6500, "crystals": 3, "shape": "quad", "fly": false,
		"col": Color(0.14, 0.34, 0.22), "accent": Color(0.36, 0.92, 0.52), "glow": Color(0.32, 1.0, 0.56),
		"stats": {"dmg": 5.0, "lifekill": 2.0},
		"desc": "+5% Damage · +2 Life on Kill",
	},
	"gold_scarab": {
		"name": "Pharaoh's Scarab", "rarity": 2, "gold": 9000, "crystals": 5, "shape": "scarab", "fly": true,
		"col": Color(0.92, 0.74, 0.24), "accent": Color(0.22, 0.84, 0.92), "glow": Color(1.0, 0.86, 0.32),
		"stats": {"goldfind": 10.0, "armor": 10.0},
		"desc": "+10% Gold & XP · +10 Armor",
	},
	"abyss_imp": {
		"name": "Abyssal Familiar", "rarity": 2, "gold": 13000, "crystals": 8, "shape": "imp", "fly": true,
		"col": Color(0.46, 0.14, 0.54), "accent": Color(0.95, 0.32, 0.62), "glow": Color(0.98, 0.28, 0.74),
		"stats": {"dmg": 6.0, "crit": 3.0, "minion": 8.0},
		"desc": "+6% Damage · +3% Crit · +8% Minion Dmg",
	},
	"mini_dragon": {
		"name": "Ember Wyrmling", "rarity": 3, "gold": 20000, "crystals": 12, "shape": "dragon", "fly": true,
		"col": Color(0.76, 0.16, 0.14), "accent": Color(1.0, 0.72, 0.24), "glow": Color(1.0, 0.45, 0.12),
		"stats": {"dmg": 8.0, "crit": 3.5, "life": 24.0, "goldfind": 8.0},
		"desc": "+8% Dmg · +3.5% Crit · +24 Life · +8% Gold & XP",
	},
}

const CRYSTAL_PRICE_SINGLE: int = 350
const CRYSTAL_PRICE_PACK5: int = 1500
const CRYSTAL_STAT_POOL: Array = [
	{"id": "dmg", "label": "Damage", "fmt": "+{v}% Damage", "lo": 2.0, "hi": 4.0, "dec": false},
	{"id": "life", "label": "Max Life", "fmt": "+{v} Max Life", "lo": 8.0, "hi": 16.0, "dec": false},
	{"id": "armor", "label": "Armor", "fmt": "+{v} Armor", "lo": 4.0, "hi": 9.0, "dec": false},
	{"id": "crit", "label": "Crit Chance", "fmt": "+{v}% Crit Chance", "lo": 0.5, "hi": 1.2, "dec": true},
	{"id": "critdmg", "label": "Crit Damage", "fmt": "+{v}% Crit Damage", "lo": 4.0, "hi": 8.0, "dec": false},
	{"id": "aspd", "label": "Attack Speed", "fmt": "+{v}% Attack Speed", "lo": 1.0, "hi": 2.5, "dec": true},
	{"id": "mspd", "label": "Move Speed", "fmt": "+{v}% Move Speed", "lo": 1.0, "hi": 2.5, "dec": true},
	{"id": "goldfind", "label": "Gold & XP Find", "fmt": "+{v}% Gold & XP", "lo": 2.0, "hi": 5.0, "dec": false},
]

const ELITE_AFFIXES: Array = ["Fast", "Vampiric", "Explosive", "Frenzied", "Tough"]

const THEMES: Array = [
	{"id": "crypt", "biome": "Crypt Dungeon", "name": "The Sunken Crypt",
		"floor1": Color(0.29, 0.29, 0.34), "floor2": Color(0.38, 0.37, 0.43),
		"edge": Color(0.13, 0.13, 0.17), "wall": Color(0.11, 0.11, 0.15), "face": Color(0.30, 0.30, 0.38),
		"face2": Color(0.20, 0.20, 0.27), "wall_tint": Color(0.86, 0.85, 0.88),
		"ambient": Color(0.24, 0.24, 0.33), "dir_col": Color(0.66, 0.72, 0.92), "dir_e": 0.45,
		"torch": Color(1.0, 0.62, 0.28),
		"boss": "Malgrath, the Bone Lord", "boss_col": Color(0.86, 0.86, 0.76), "eye": Color(1.0, 0.25, 0.15)},
	{"id": "jungle", "biome": "Jungle Ruins", "name": "Emerald Ruin Jungle",
		"floor1": Color(0.18, 0.32, 0.19), "floor2": Color(0.25, 0.42, 0.23),
		"edge": Color(0.08, 0.16, 0.09), "wall": Color(0.10, 0.18, 0.11), "face": Color(0.22, 0.36, 0.22),
		"face2": Color(0.15, 0.25, 0.15), "wall_tint": Color(0.58, 0.78, 0.56),
		"ambient": Color(0.20, 0.36, 0.24), "dir_col": Color(0.76, 0.95, 0.68), "dir_e": 0.62,
		"torch": Color(0.45, 1.0, 0.58),
		"boss": "Xolthar, the Verdant Maw", "boss_col": Color(0.28, 0.74, 0.36), "eye": Color(0.95, 0.88, 0.18)},
	{"id": "desert", "biome": "Desert Oasis", "name": "Sunscorch Desert Oasis",
		"floor1": Color(0.54, 0.42, 0.25), "floor2": Color(0.68, 0.54, 0.32),
		"edge": Color(0.26, 0.18, 0.10), "wall": Color(0.32, 0.22, 0.12), "face": Color(0.62, 0.48, 0.28),
		"face2": Color(0.45, 0.33, 0.18), "wall_tint": Color(0.92, 0.76, 0.52),
		"ambient": Color(0.30, 0.23, 0.15), "dir_col": Color(0.98, 0.84, 0.62), "dir_e": 0.54,
		"torch": Color(1.0, 0.76, 0.28),
		"boss": "Serek, the Sand Pharaoh", "boss_col": Color(0.92, 0.72, 0.28), "eye": Color(0.25, 0.96, 1.0)},
	{"id": "catacombs", "biome": "Blighted Catacombs", "name": "Bonewood Catacombs",
		"floor1": Color(0.27, 0.31, 0.26), "floor2": Color(0.36, 0.4, 0.33),
		"edge": Color(0.11, 0.14, 0.11), "wall": Color(0.09, 0.12, 0.09), "face": Color(0.28, 0.36, 0.27),
		"face2": Color(0.18, 0.25, 0.18), "wall_tint": Color(0.70, 0.82, 0.66),
		"ambient": Color(0.22, 0.28, 0.23), "dir_col": Color(0.68, 0.86, 0.72), "dir_e": 0.46,
		"torch": Color(0.55, 1.0, 0.5),
		"boss": "Vorkha, the Plaguebringer", "boss_col": Color(0.6, 0.85, 0.4), "eye": Color(0.7, 1.0, 0.2)},
	{"id": "frost", "biome": "Glacier Citadel", "name": "Frostpeak Citadel",
		"floor1": Color(0.26, 0.34, 0.46), "floor2": Color(0.38, 0.48, 0.62),
		"edge": Color(0.10, 0.16, 0.24), "wall": Color(0.12, 0.18, 0.28), "face": Color(0.34, 0.46, 0.60),
		"face2": Color(0.22, 0.32, 0.44), "wall_tint": Color(0.68, 0.84, 1.0),
		"ambient": Color(0.22, 0.32, 0.46), "dir_col": Color(0.72, 0.88, 1.0), "dir_e": 0.58,
		"torch": Color(0.42, 0.88, 1.0),
		"boss": "Skorvath, the Glacier King", "boss_col": Color(0.58, 0.84, 1.0), "eye": Color(0.35, 0.95, 1.0)},
	{"id": "hell", "biome": "Hellfire Caldera", "name": "Hellfire Depths",
		"floor1": Color(0.34, 0.2, 0.18), "floor2": Color(0.44, 0.26, 0.2),
		"edge": Color(0.16, 0.07, 0.07), "wall": Color(0.14, 0.06, 0.06), "face": Color(0.42, 0.2, 0.16),
		"face2": Color(0.28, 0.12, 0.1), "wall_tint": Color(0.95, 0.62, 0.52),
		"ambient": Color(0.32, 0.19, 0.18), "dir_col": Color(1.0, 0.58, 0.42), "dir_e": 0.52,
		"torch": Color(1.0, 0.35, 0.12),
		"boss": "Azmodrak, the Cinder Tyrant", "boss_col": Color(0.9, 0.35, 0.2), "eye": Color(1.0, 0.9, 0.2)},
	{"id": "reef", "biome": "Abyssal Reef", "name": "Sunken Abyssal Reef",
		"floor1": Color(0.14, 0.34, 0.40), "floor2": Color(0.20, 0.46, 0.54),
		"edge": Color(0.06, 0.16, 0.22), "wall": Color(0.08, 0.20, 0.28), "face": Color(0.18, 0.42, 0.48),
		"face2": Color(0.12, 0.30, 0.36), "wall_tint": Color(0.52, 0.84, 0.88),
		"ambient": Color(0.16, 0.34, 0.42), "dir_col": Color(0.48, 0.92, 0.98), "dir_e": 0.56,
		"torch": Color(0.24, 0.96, 0.92),
		"boss": "Thalassor, the Tide Leviathan", "boss_col": Color(0.22, 0.82, 0.86), "eye": Color(0.42, 1.0, 0.88)},
	{"id": "void", "biome": "Astral Void Spire", "name": "Astral Void Spire",
		"floor1": Color(0.18, 0.12, 0.28), "floor2": Color(0.28, 0.18, 0.42),
		"edge": Color(0.08, 0.05, 0.14), "wall": Color(0.10, 0.06, 0.18), "face": Color(0.26, 0.16, 0.38),
		"face2": Color(0.18, 0.10, 0.28), "wall_tint": Color(0.72, 0.56, 0.96),
		"ambient": Color(0.22, 0.16, 0.34), "dir_col": Color(0.78, 0.62, 1.0), "dir_e": 0.54,
		"torch": Color(0.76, 0.42, 1.0),
		"boss": "Xal'korath, the Void Weaver", "boss_col": Color(0.68, 0.36, 0.96), "eye": Color(0.95, 0.48, 1.0)},
	{"id": "crimson", "biome": "Blood Citadel", "name": "Crimson Blood Citadel",
		"floor1": Color(0.32, 0.12, 0.15), "floor2": Color(0.44, 0.18, 0.20),
		"edge": Color(0.14, 0.04, 0.06), "wall": Color(0.16, 0.05, 0.08), "face": Color(0.40, 0.14, 0.18),
		"face2": Color(0.26, 0.08, 0.12), "wall_tint": Color(0.94, 0.54, 0.58),
		"ambient": Color(0.30, 0.14, 0.16), "dir_col": Color(1.0, 0.52, 0.54), "dir_e": 0.50,
		"torch": Color(1.0, 0.22, 0.26),
		"boss": "Lord Valerius, Blood Sovereign", "boss_col": Color(0.86, 0.14, 0.20), "eye": Color(1.0, 0.24, 0.24)},
	{"id": "celestial", "biome": "Sky Sanctum", "name": "Golden Sky Sanctum",
		"floor1": Color(0.62, 0.58, 0.48), "floor2": Color(0.78, 0.72, 0.56),
		"edge": Color(0.32, 0.26, 0.16), "wall": Color(0.44, 0.38, 0.28), "face": Color(0.72, 0.64, 0.46),
		"face2": Color(0.54, 0.46, 0.32), "wall_tint": Color(1.0, 0.94, 0.78),
		"ambient": Color(0.34, 0.30, 0.24), "dir_col": Color(1.0, 0.92, 0.68), "dir_e": 0.64,
		"torch": Color(1.0, 0.86, 0.38),
		"boss": "Aurelion, the Fallen Archon", "boss_col": Color(0.98, 0.84, 0.36), "eye": Color(1.0, 0.96, 0.62)},
	{"id": "obsidian", "biome": "Obsidian Ash Wastes", "name": "Obsidian Ash Wastes",
		"floor1": Color(0.16, 0.14, 0.18), "floor2": Color(0.28, 0.20, 0.22),
		"edge": Color(0.08, 0.05, 0.06), "wall": Color(0.10, 0.08, 0.11), "face": Color(0.24, 0.18, 0.20),
		"face2": Color(0.16, 0.11, 0.14), "wall_tint": Color(0.74, 0.56, 0.52),
		"ambient": Color(0.24, 0.16, 0.16), "dir_col": Color(1.0, 0.62, 0.32), "dir_e": 0.54,
		"torch": Color(1.0, 0.52, 0.16),
		"boss": "Ignis-Vael, Ember Sovereign", "boss_col": Color(0.96, 0.46, 0.14), "eye": Color(1.0, 0.82, 0.22)},
	{"id": "witchwood", "biome": "Witchwood Bog", "name": "Emerald Witchwood Bog",
		"floor1": Color(0.14, 0.26, 0.18), "floor2": Color(0.24, 0.40, 0.26),
		"edge": Color(0.06, 0.12, 0.08), "wall": Color(0.08, 0.16, 0.11), "face": Color(0.20, 0.34, 0.22),
		"face2": Color(0.12, 0.22, 0.14), "wall_tint": Color(0.56, 0.82, 0.62),
		"ambient": Color(0.16, 0.30, 0.22), "dir_col": Color(0.52, 0.96, 0.68), "dir_e": 0.56,
		"torch": Color(0.32, 1.0, 0.64),
		"boss": "Morvanna, Mire Matriarch", "boss_col": Color(0.34, 0.88, 0.52), "eye": Color(0.75, 1.0, 0.36)},
	{"id": "clockwork", "biome": "Clockwork Bastion", "name": "Clockwork Brass Bastion",
		"floor1": Color(0.36, 0.28, 0.18), "floor2": Color(0.54, 0.42, 0.24),
		"edge": Color(0.16, 0.12, 0.08), "wall": Color(0.24, 0.18, 0.12), "face": Color(0.48, 0.36, 0.22),
		"face2": Color(0.32, 0.24, 0.14), "wall_tint": Color(0.92, 0.78, 0.54),
		"ambient": Color(0.28, 0.23, 0.17), "dir_col": Color(1.0, 0.84, 0.54), "dir_e": 0.58,
		"torch": Color(1.0, 0.74, 0.24),
		"boss": "Chronos-IX, Automaton Warden", "boss_col": Color(0.88, 0.68, 0.28), "eye": Color(0.38, 0.92, 1.0)},
	{"id": "eclipse", "biome": "Eclipse Throne", "name": "Eclipse Throne of Eternity",
		"floor1": Color(0.14, 0.12, 0.24), "floor2": Color(0.26, 0.22, 0.38),
		"edge": Color(0.06, 0.05, 0.12), "wall": Color(0.10, 0.08, 0.18), "face": Color(0.24, 0.20, 0.36),
		"face2": Color(0.16, 0.12, 0.26), "wall_tint": Color(0.82, 0.74, 0.96),
		"ambient": Color(0.20, 0.18, 0.32), "dir_col": Color(1.0, 0.84, 0.48), "dir_e": 0.60,
		"torch": Color(1.0, 0.80, 0.28),
		"boss": "Nyxarion, the Eclipse God", "boss_col": Color(0.86, 0.68, 0.98), "eye": Color(1.0, 0.84, 0.24)},
	# 8 Expanded Open-World Regions (indices 14..21)
	{"id": "forsaken_forest", "biome": "Forsaken Forest", "name": "Forsaken Forest",
		"floor1": Color(0.18, 0.23, 0.14), "floor2": Color(0.26, 0.24, 0.16),
		"edge": Color(0.08, 0.11, 0.07), "wall": Color(0.14, 0.16, 0.12), "face": Color(0.24, 0.28, 0.20),
		"face2": Color(0.16, 0.19, 0.14), "wall_tint": Color(0.68, 0.76, 0.64),
		"ambient": Color(0.20, 0.26, 0.20), "dir_col": Color(0.76, 0.86, 0.72), "dir_e": 0.56,
		"torch": Color(0.46, 0.94, 0.50),
		"boss": "Galdreth, the Hollow Stag", "boss_col": Color(0.32, 0.62, 0.36), "eye": Color(0.50, 1.0, 0.58)},
	{"id": "frozen_highlands", "biome": "Frozen Highlands", "name": "Frozen Highlands",
		"floor1": Color(0.54, 0.64, 0.76), "floor2": Color(0.72, 0.82, 0.92),
		"edge": Color(0.20, 0.28, 0.40), "wall": Color(0.24, 0.32, 0.44), "face": Color(0.46, 0.58, 0.72),
		"face2": Color(0.32, 0.44, 0.58), "wall_tint": Color(0.76, 0.88, 1.0),
		"ambient": Color(0.26, 0.34, 0.46), "dir_col": Color(0.84, 0.92, 1.0), "dir_e": 0.68,
		"torch": Color(0.42, 0.88, 1.0),
		"boss": "Hrothgar, the Frostbound Jarl", "boss_col": Color(0.56, 0.80, 0.98), "eye": Color(0.45, 0.96, 1.0)},
	{"id": "forgotten_sands", "biome": "Forgotten Sands", "name": "Forgotten Sands",
		"floor1": Color(0.60, 0.49, 0.32), "floor2": Color(0.72, 0.60, 0.40),
		"edge": Color(0.26, 0.19, 0.12), "wall": Color(0.38, 0.29, 0.18), "face": Color(0.64, 0.50, 0.32),
		"face2": Color(0.48, 0.36, 0.22), "wall_tint": Color(0.96, 0.84, 0.62),
		"ambient": Color(0.34, 0.28, 0.19), "dir_col": Color(1.0, 0.90, 0.66), "dir_e": 0.74,
		"torch": Color(1.0, 0.76, 0.28),
		"boss": "Khepri-Ra, the Dune Sovereign", "boss_col": Color(0.92, 0.74, 0.36), "eye": Color(1.0, 0.82, 0.24)},
	{"id": "ashen_badlands", "biome": "Ashen Badlands", "name": "Ashen Badlands",
		"floor1": Color(0.22, 0.18, 0.17), "floor2": Color(0.32, 0.20, 0.16),
		"edge": Color(0.09, 0.07, 0.07), "wall": Color(0.16, 0.12, 0.12), "face": Color(0.30, 0.20, 0.18),
		"face2": Color(0.20, 0.13, 0.12), "wall_tint": Color(0.62, 0.48, 0.44),
		"ambient": Color(0.26, 0.17, 0.15), "dir_col": Color(1.0, 0.58, 0.32), "dir_e": 0.54,
		"torch": Color(1.0, 0.44, 0.14),
		"boss": "Pyre-Lord Malvok", "boss_col": Color(0.46, 0.22, 0.16), "eye": Color(1.0, 0.44, 0.10)},
	{"id": "rotting_marshlands", "biome": "Rotting Marshlands", "name": "Rotting Marshlands",
		"floor1": Color(0.18, 0.21, 0.14), "floor2": Color(0.24, 0.28, 0.16),
		"edge": Color(0.08, 0.10, 0.06), "wall": Color(0.14, 0.16, 0.11), "face": Color(0.24, 0.28, 0.18),
		"face2": Color(0.16, 0.20, 0.12), "wall_tint": Color(0.66, 0.76, 0.54),
		"ambient": Color(0.18, 0.25, 0.17), "dir_col": Color(0.72, 0.88, 0.62), "dir_e": 0.48,
		"torch": Color(0.46, 0.96, 0.38),
		"boss": "Vespera, the Mire Hag", "boss_col": Color(0.34, 0.62, 0.28), "eye": Color(0.64, 1.0, 0.32)},
	{"id": "crimson_kingdom", "biome": "Crimson Kingdom", "name": "Crimson Kingdom",
		"floor1": Color(0.28, 0.13, 0.15), "floor2": Color(0.40, 0.16, 0.18),
		"edge": Color(0.12, 0.05, 0.06), "wall": Color(0.20, 0.09, 0.11), "face": Color(0.38, 0.15, 0.18),
		"face2": Color(0.26, 0.10, 0.12), "wall_tint": Color(0.86, 0.54, 0.56),
		"ambient": Color(0.28, 0.13, 0.16), "dir_col": Color(1.0, 0.44, 0.42), "dir_e": 0.52,
		"torch": Color(1.0, 0.24, 0.26),
		"boss": "Archduke Cassian", "boss_col": Color(0.76, 0.16, 0.20), "eye": Color(1.0, 0.20, 0.24)},
	{"id": "shattered_void", "biome": "Shattered Void", "name": "Shattered Void",
		"floor1": Color(0.15, 0.12, 0.24), "floor2": Color(0.24, 0.18, 0.38),
		"edge": Color(0.06, 0.05, 0.12), "wall": Color(0.11, 0.09, 0.20), "face": Color(0.24, 0.18, 0.38),
		"face2": Color(0.16, 0.12, 0.28), "wall_tint": Color(0.74, 0.64, 0.98),
		"ambient": Color(0.20, 0.16, 0.34), "dir_col": Color(0.78, 0.62, 1.0), "dir_e": 0.56,
		"torch": Color(0.74, 0.42, 1.0),
		"boss": "Zel'vath, the Rift Sovereign", "boss_col": Color(0.58, 0.34, 0.92), "eye": Color(0.80, 0.48, 1.0)},
	{"id": "drowned_coast", "biome": "Drowned Coast", "name": "Drowned Coast",
		"floor1": Color(0.22, 0.29, 0.32), "floor2": Color(0.32, 0.36, 0.38),
		"edge": Color(0.09, 0.14, 0.17), "wall": Color(0.16, 0.22, 0.26), "face": Color(0.28, 0.36, 0.40),
		"face2": Color(0.20, 0.26, 0.30), "wall_tint": Color(0.68, 0.80, 0.84),
		"ambient": Color(0.19, 0.27, 0.32), "dir_col": Color(0.74, 0.88, 0.94), "dir_e": 0.58,
		"torch": Color(0.30, 0.88, 0.86),
		"boss": "Captain Vaelen the Drowned", "boss_col": Color(0.26, 0.62, 0.66), "eye": Color(0.36, 1.0, 0.94)},
]

const CAMPAIGN_THEME_COUNT: int = 14

# Dynamic Randomized Dungeon Modifiers (8 distinct realm modifiers!)
const DUNGEON_MODS: Array = [
	{"id": "blood_moon", "name": "Blood Moon", "desc": "+20% Gold & XP from all kills", "col": Color(1.0, 0.36, 0.32), "gold_mult": 1.20, "crystal_mult": 1.0, "extra_chests": 0, "extra_mobs": 0},
	{"id": "crystal_surge", "name": "Crystal Surge", "desc": "1.8x Arcane Crystal drop rate", "col": Color(0.45, 0.90, 1.0), "gold_mult": 1.0, "crystal_mult": 1.8, "extra_chests": 0, "extra_mobs": 0},
	{"id": "treasure_vault", "name": "Gilded Vaults", "desc": "+2 Extra Golden Treasure Chests", "col": Color(1.0, 0.84, 0.28), "gold_mult": 1.12, "crystal_mult": 1.0, "extra_chests": 2, "extra_mobs": 0},
	{"id": "horde_ambush", "name": "Warband Ambush", "desc": "+2 Extra Monsters per Room & Bonus Loot", "col": Color(0.36, 0.96, 0.54), "gold_mult": 1.15, "crystal_mult": 1.25, "extra_chests": 1, "extra_mobs": 2},
	{"id": "arcane_winds", "name": "Arcane Tailwind", "desc": "Hidden Crystal Cache & +12% Gold", "col": Color(0.84, 0.54, 1.0), "gold_mult": 1.12, "crystal_mult": 1.4, "extra_chests": 1, "extra_mobs": 0},
	{"id": "titan_rift", "name": "World Boss Rift", "desc": "Colossal Titan Pressure · +1.5x Crystals", "col": Color(1.0, 0.42, 0.18), "gold_mult": 1.15, "crystal_mult": 1.5, "extra_chests": 1, "extra_mobs": 1},
	{"id": "iron_legion", "name": "Ironclad Legion", "desc": "Dense Elite Patrols · Extra Chests", "col": Color(0.72, 0.82, 0.96), "gold_mult": 1.12, "crystal_mult": 1.25, "extra_chests": 2, "extra_mobs": 1},
	{"id": "eclipse_trial", "name": "Eclipse Gauntlet", "desc": "High-Risk Trial · +20% Gold & Crystals", "col": Color(0.98, 0.78, 0.34), "gold_mult": 1.20, "crystal_mult": 1.4, "extra_chests": 1, "extra_mobs": 2},
]

# 4 Colossal Rotating 3D World Boss Titans (Solo or 4-Player Co-Op Raid Events!)
const WORLD_BOSSES: Array = [
	{
		"id": "ashava", "name": "Ashava, the Pestilent Titan", "title": "World Boss · Plague Colossal",
		"biome_idx": 11, "col": Color(0.24, 0.78, 0.44), "eye": Color(0.72, 1.0, 0.24), "aura": Color(0.30, 1.0, 0.52),
		"hp_mult": 2.8, "dmg_mult": 1.35, "desc": "Colossal venom titan unleashing toxic novas & blight rings across the bog.",
	},
	{
		"id": "valkorath", "name": "Valkorath, the Obsidian Colossal", "title": "World Boss · Magma Behemoth",
		"biome_idx": 10, "col": Color(0.22, 0.14, 0.16), "eye": Color(1.0, 0.48, 0.12), "aura": Color(1.0, 0.38, 0.10),
		"hp_mult": 3.0, "dmg_mult": 1.42, "desc": "Volcanic world-breaker shattering obsidian arenas with molten shockwaves.",
	},
	{
		"id": "avarice", "name": "Avarice, the Gold-Cursed Behemoth", "title": "World Boss · Cursed Sovereign",
		"biome_idx": 12, "col": Color(0.86, 0.66, 0.20), "eye": Color(1.0, 0.92, 0.32), "aura": Color(1.0, 0.82, 0.24),
		"hp_mult": 2.9, "dmg_mult": 1.38, "desc": "Gilded brass colossus slamming golden meteors and guarding cursed crystal caches.",
	},
	{
		"id": "malakor", "name": "Malakor, the Eclipse Devourer", "title": "World Boss · Astral God-Slayer",
		"biome_idx": 13, "col": Color(0.32, 0.16, 0.52), "eye": Color(1.0, 0.84, 0.28), "aura": Color(0.86, 0.42, 1.0),
		"hp_mult": 3.25, "dmg_mult": 1.48, "desc": "Cosmic eclipse entity tearing open shadow rifts & blinding solar-void barrages.",
	},
]

static var _light_tex: GradientTexture2D = null

static func light_tex() -> GradientTexture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(0, 0, 0, 1))
		g.add_point(0.35, Color(0.6, 0.6, 0.6, 1))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 256
		t.height = 256
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_light_tex = t
	return _light_tex

static func make_light(color: Color, radius_px: float, energy: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_tex()
	l.color = color
	l.energy = energy
	l.texture_scale = radius_px / 128.0
	return l
