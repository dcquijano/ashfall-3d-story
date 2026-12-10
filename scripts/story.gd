class_name Story
extends RefCounted
## 10-Act Dark-Fantasy World Campaign: Crypt, Jungle Ruins, Desert Oasis,
## Blighted Catacombs, Frostpeak Citadel, Hellfire Depths, Abyssal Reef,
## Astral Void Spire, Crimson Blood Citadel, Golden Sky Sanctum & Endless Randomized Realms.

const ACTS: Array = [
	{
		"act": "ACT I",
		"title": "Ashes of the Abbey",
		"zone": "The Sunken Crypt",
		"biome_idx": 0,
		"intro_speaker": "Elder Rowan",
		"intro_text": "The bells of Ashfall tolled at midnight, and the dead tore open their vaults. Beneath this walled town, Malgrath the Bone Lord gathers an army using two Cursed Reliquaries. Shatter both Reliquaries to weaken his hold, then put the Bone Lord to rest.",
		"shrine_name": "Cursed Reliquary",
		"shrine_verb": "Shattered",
		"shrine_count": 2,
		"shrine_color": Color(0.45, 0.85, 1.0),
		"boss_goal": "Slay Malgrath, the Bone Lord",
		"outro_speaker": "Elder Rowan",
		"outro_text": "Malgrath's crown lies broken! Yet his ledger reveals a second Black Star shard fell deep within the Emerald Ruin Jungle to the south. Step through the waypoint rift — ancient vines now choke the temple where Xolthar awakens.",
		"lore": [
			"Chronicle I: When the Black Star split the spires of Ashfall, the dead did not sleep. First came the whispering from the ossuary; by dawn, the abbey doors burst inward.",
			"Chronicle II: Malgrath was once High Warden of the Crypt. Sworn to guard the tomb, he drank from the Ashen Chalice and bound every fallen knight to his will.",
		],
	},
	{
		"act": "ACT II",
		"title": "Canopy of the Forgotten",
		"zone": "Emerald Ruin Jungle",
		"biome_idx": 1,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Welcome to the Emerald Ruin Jungle — a sunken ziggurat swallowed by ancient canopy and venomous roots. Xolthar, the Verdant Maw, feeds upon two Overgrown Sun Idols hidden among the mossy pillars. Purify both Idols before confronting the Jungle Tyrant.",
		"shrine_name": "Overgrown Sun Idol",
		"shrine_verb": "Purified",
		"shrine_count": 2,
		"shrine_color": Color(0.32, 1.0, 0.56),
		"boss_goal": "Slay Xolthar, the Verdant Maw",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The jungle canopy breathes free once more! Beneath Xolthar's roots lay a gilded tablet pointing westward across the scorching dunes — toward the Sunscorch Desert Oasis and the tomb of Pharaoh Serek.",
		"lore": [
			"Chronicle III: The Emerald Druids carved Sun Idols from living jade to keep the jungle's primal beasts in harmony. Black Star ash twisted the vines into hungry serpents.",
			"Chronicle IV: Explorers from Ashfall vanished beneath these giant banyans, leaving only mossy lanterns and half-buried relic chests.",
		],
	},
	{
		"act": "ACT III",
		"title": "Sands of the Sunken Dynasty",
		"zone": "Sunscorch Desert Oasis",
		"biome_idx": 2,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Heat shimmers across the golden flagstones of the Sunscorch Desert Oasis. Serek, the Sand Pharaoh, has raised his sandstone legions around two buried Solar Obelisks. Unseal both Obelisks to strip away his desert mirage and bring down the Pharaoh.",
		"shrine_name": "Solar Obelisk",
		"shrine_verb": "Unsealed",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.82, 0.28),
		"boss_goal": "Slay Serek, the Sand Pharaoh",
		"outro_speaker": "Elder Rowan",
		"outro_text": "Pharaoh Serek returns to dust! His funerary map uncovers a forgotten plague tunnel running straight beneath Ashfall's foundations — into the Bonewood Catacombs where Vorkha brews her rot.",
		"lore": [
			"Chronicle V: Five centuries ago, the Oasis Dynasty traded gold and spices with Ashfall's founders until a single night of crimson sand buried their palaces.",
			"Chronicle VI: Serek swore an oath to the Black Star in exchange for eternal reign — leaving his oasis guarded by sun-bleached skeletons and gilded monoliths.",
		],
	},
	{
		"act": "ACT IV",
		"title": "The Blighted Choir",
		"zone": "Bonewood Catacombs",
		"biome_idx": 3,
		"intro_speaker": "Elder Rowan",
		"intro_text": "The air here reeks of venom and rot. Vorkha the Plaguebringer feeds two Blighted Altars hidden inside these Bonewood Catacombs. Cleanse both altars and cut down Vorkha before her corruption poisons Ashfall's wells.",
		"shrine_name": "Blighted Altar",
		"shrine_verb": "Cleansed",
		"shrine_count": 2,
		"shrine_color": Color(0.45, 1.0, 0.35),
		"boss_goal": "Slay Vorkha, the Plaguebringer",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The plague recedes, revealing a frozen warp-gate carved in northern glacier stone. Skorvath, the Glacier King, guards the penultimate seal atop Frostpeak Citadel.",
		"lore": [
			"Chronicle VII: The Abbey apothecaries tried to burn the blight with sacred oil, yet Vorkha turned their very herbs into living venom.",
			"Chronicle VIII: Only a true champion armed with tempered steel and town blessings can break the Blighted Choir's hold.",
		],
	},
	{
		"act": "ACT V",
		"title": "Crown of Eternal Winter",
		"zone": "Frostpeak Citadel",
		"biome_idx": 4,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Bitter glacial winds howl through Frostpeak Citadel. Skorvath, the Glacier King, freezes time itself using two crystalline Glacier Shards embedded in these halls. Shatter both Shards and topple the Frozen Throne.",
		"shrine_name": "Glacier Shard",
		"shrine_verb": "Shattered",
		"shrine_count": 2,
		"shrine_color": Color(0.45, 0.92, 1.0),
		"boss_goal": "Slay Skorvath, the Glacier King",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The Glacier King cracks like winter ice! The final barrier melts away, exposing the molten rift beneath the world: the Hellfire Depths of Azmodrak, the Cinder Tyrant.",
		"lore": [
			"Chronicle IX: Frostpeak Citadel was built by northern wardens to seal away the Black Star's icy twin. When the mountain cracked, the fortress froze solid overnight.",
			"Chronicle X: Blue aurora flame burns inside Skorvath's ice spires — cold enough to shatter ordinary steel.",
		],
	},
	{
		"act": "ACT VI",
		"title": "Heart of the Ashfall",
		"zone": "Hellfire Depths",
		"biome_idx": 5,
		"intro_speaker": "Elder Rowan",
		"intro_text": "At last — the crucible of the Ashfall. Azmodrak draws infernal fury from two Abyssal Anchors forged into this volcanic cavern. Destroy the Anchors and strike down the Cinder Tyrant to seal the rift forever!",
		"shrine_name": "Abyssal Anchor",
		"shrine_verb": "Destroyed",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.42, 0.15),
		"boss_goal": "Slay Azmodrak, the Cinder Tyrant",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The Cinder Tyrant falls! Yet from the molten crater rises an abyssal tide — an ancient sea-rift leading to the Sunken Abyssal Reef where Thalassor the Tide Leviathan stirs!",
		"lore": [
			"Chronicle XI: Azmodrak forged the Ashfall from a dying star's ember, swearing to reduce every realm to cinders and bone.",
			"Chronicle XII: Beneath Hellfire's obsidian floor lies a drowned ocean trench older than Sanctuary itself.",
		],
	},
	{
		"act": "ACT VII",
		"title": "Tides of the Drowned Temple",
		"zone": "Sunken Abyssal Reef",
		"biome_idx": 6,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Bioluminescent coral lights the flooded halls of the Sunken Abyssal Reef. Thalassor, the Tide Leviathan, commands sunken sea-legions from two glowing Tide Beacons. Extinguish both Beacons and slay the Leviathan before the reef swallows Ashfall's coast!",
		"shrine_name": "Tide Beacon",
		"shrine_verb": "Extinguished",
		"shrine_count": 2,
		"shrine_color": Color(0.24, 0.96, 0.92),
		"boss_goal": "Slay Thalassor, the Tide Leviathan",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The abyssal currents grow calm! Within Thalassor's pearl vault floats a fractured star-compass pointing skyward — into the Astral Void Spire where Xal'korath weaves shattered constellations.",
		"lore": [
			"Chronicle XIII: Before Ashfall's walls were raised, the Coral Kingdoms traded starlight pearls until a great tidal rift dragged their temples beneath the waves.",
			"Chronicle XIV: Arcane Crystals glow brightest inside the Sunken Reef, crystallized from drowned star-shards.",
		],
	},
	{
		"act": "ACT VIII",
		"title": "Shattered Constellation",
		"zone": "Astral Void Spire",
		"biome_idx": 7,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Gravity bends across the obsidian walkways of the Astral Void Spire. Xal'korath, the Void Weaver, tears open rifts between worlds using two pulsing Star Anchors. Unbind both Star Anchors and silence the Void Weaver!",
		"shrine_name": "Star Anchor",
		"shrine_verb": "Unbound",
		"shrine_count": 2,
		"shrine_color": Color(0.78, 0.44, 1.0),
		"boss_goal": "Slay Xal'korath, the Void Weaver",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The astral rifts collapse! Through the clearing cosmos shines a blood-red lunar eclipse over the Crimson Blood Citadel — fortress of Lord Valerius, the Blood Sovereign.",
		"lore": [
			"Chronicle XV: Ancient star-seers built the Void Spire to chart the heavens, never guessing the Black Star would gaze back through their lenses.",
			"Chronicle XVI: Xal'korath binds echoes of fallen warriors from ten timelines to guard its amethyst obelisks.",
		],
	},
	{
		"act": "ACT IX",
		"title": "Court of the Scarlet Moon",
		"zone": "Crimson Blood Citadel",
		"biome_idx": 8,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Scarlet moonlight spills across the gothic halls of the Crimson Blood Citadel. Lord Valerius, the Blood Sovereign, feasts upon immortal power drawn from two Ruby Blood Chalices. Shatter both Chalices and end his crimson reign!",
		"shrine_name": "Blood Chalice",
		"shrine_verb": "Shattered",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.22, 0.28),
		"boss_goal": "Slay Lord Valerius, Blood Sovereign",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The Scarlet Moon fades! From the cathedral spire opens a blinding golden stairway ascending above the mountain clouds — to the Golden Sky Sanctum and the final reckoning with Aurelion, the Fallen Archon!",
		"lore": [
			"Chronicle XVII: Valerius was once Ashfall's grandest protector before trading his humanity for crimson immortality during the First Siege.",
			"Chronicle XVIII: Blood Marauders and Dread Knights swear eternal fealty beneath the ruby banners of his citadel.",
		],
	},
	{
		"act": "ACT X",
		"title": "Throne of the Fallen Archon",
		"zone": "Golden Sky Sanctum",
		"biome_idx": 9,
		"intro_speaker": "Elder Rowan",
		"intro_text": "At the summit of all ten realms rises the Golden Sky Sanctum. Aurelion, the Fallen Archon who cast the Black Star upon Sanctuary, shields his throne with two Radiant Sun Altars. Reclaim both Altars and defeat the Archon to forge a new age!",
		"shrine_name": "Sun Altar",
		"shrine_verb": "Reclaimed",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.88, 0.38),
		"boss_goal": "Slay Aurelion, the Fallen Archon",
		"outro_speaker": "Elder Rowan",
		"outro_text": "Aurelion's golden helm shatters! Yet beyond the clouds, a scorched obsidian rift tears open toward the Obsidian Ash Wastes — where Ignis-Vael the Ember Sovereign has awakened ancient World Boss Titans!",
		"lore": [
			"Chronicle XIX: Aurelion judged Sanctuary unworthy of dawn and shattered the heavens — until a mortal champion climbed ten realms to answer him.",
			"Chronicle XX: Beyond the Sky Sanctum lie the Four Forbidden Realms — Obsidian Wastes, Witchwood Bog, Clockwork Bastion, and the Eclipse Throne!",
		],
	},
	{
		"act": "ACT XI",
		"title": "The Shattered Caldera",
		"zone": "Obsidian Ash Wastes",
		"biome_idx": 10,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Molten fissures split the charred glass of the Obsidian Ash Wastes. Ignis-Vael, the Ember Sovereign, fuels an army of ash-forged titans using two Magma Crucibles. Quench both Crucibles and topple Ignis-Vael before his magma consumes Sanctuary!",
		"shrine_name": "Magma Crucible",
		"shrine_verb": "Quenched",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.52, 0.16),
		"boss_goal": "Slay Ignis-Vael, Ember Sovereign",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The Obsidian Caldera cools to silence! Through the steam-veiled valley lies the cursed Emerald Witchwood Bog, where Morvanna the Mire Matriarch weaves plague from ancient roots.",
		"lore": [
			"Chronicle XXI: When the first volcano split Sanctuary, Ignis-Vael forged obsidian pillars to bind the World Boss Valkorath beneath the ash.",
			"Chronicle XXII: Only tempered steel and steady discipline survive the heat of the Eleventh Realm.",
		],
	},
	{
		"act": "ACT XII",
		"title": "Hollow of the Pale Roots",
		"zone": "Emerald Witchwood Bog",
		"biome_idx": 11,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Luminous emerald fog blankets the sunken stones of the Witchwood Bog. Morvanna, the Mire Matriarch, draws immortal venom from two Blighted Root Shrines. Purify both Shrines and break her covenant!",
		"shrine_name": "Witchwood Root",
		"shrine_verb": "Purified",
		"shrine_count": 2,
		"shrine_color": Color(0.32, 1.0, 0.64),
		"boss_goal": "Slay Morvanna, Mire Matriarch",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The poisoned mists lift! Beneath the ancient bog roots gleams a colossal bronze hatch — the entrance to the forgotten Clockwork Brass Bastion of Chronos-IX!",
		"lore": [
			"Chronicle XXIII: Ashava the Pestilent Titan once slumbered beneath these emerald stones until Morvanna's rituals cracked its seal.",
			"Chronicle XXIV: Wise adventurers watch the bog's glowing runes to outmaneuver its swift ambushes.",
		],
	},
	{
		"act": "ACT XIII",
		"title": "Citadel of the Iron Gears",
		"zone": "Clockwork Brass Bastion",
		"biome_idx": 12,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Thunderous bronze pistons echo through the Clockwork Brass Bastion. Chronos-IX, the Automaton Warden built by the First Architects, locks time itself using two Chrono Pylons. Disable both Pylons and dismantle the Warden!",
		"shrine_name": "Chrono Pylon",
		"shrine_verb": "Disabled",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.78, 0.28),
		"boss_goal": "Slay Chronos-IX, Automaton Warden",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The great bronze gears grind to a halt! Above the citadel spire opens the final onyx gate: the Eclipse Throne of Eternity — domain of Nyxarion, the Eclipse God!",
		"lore": [
			"Chronicle XXV: The First Architects engineered the Brass Bastion to trap the Gold-Cursed Behemoth Avarice inside an endless vault.",
			"Chronicle XXVI: Every cog inside the Thirteenth Realm beats in rhythm with the Eclipse above.",
		],
	},
	{
		"act": "ACT XIV",
		"title": "The Final Sundering",
		"zone": "Eclipse Throne of Eternity",
		"biome_idx": 13,
		"intro_speaker": "Elder Rowan",
		"intro_text": "Twin suns hang eclipsed above the onyx monoliths of the Eclipse Throne. Nyxarion, the Eclipse God who orchestrated the Ashfall across all fourteen realms, shields eternity behind two Eclipse Relics. Shatter both Relics and claim legend forever!",
		"shrine_name": "Eclipse Relic",
		"shrine_verb": "Shattered",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.82, 0.30),
		"boss_goal": "Slay Nyxarion, the Eclipse God",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The Eclipse breaks and dawn returns across all FOURTEEN realms of Ashfall! Challenge Endless Nightmare Expeditions and 4 Colossal World Boss Raids solo or in 4-Player Co-Op!",
		"lore": [
			"Chronicle XXVII: Fourteen realms stood between Ashfall and annihilation — and your blade carved hope through every single one.",
			"Chronicle XXVIII: Even with Nyxarion vanquished, the Four World Boss Titans stir across the Colosseum Arena for eternal glory!",
		],
	},
]


static func get_act(floor_n: int, biome_idx: int = -1) -> Dictionary:
	if floor_n >= 1 and floor_n <= ACTS.size():
		var act_d: Dictionary = ACTS[floor_n - 1]
		if biome_idx < 0 or biome_idx == int(act_d["biome_idx"]):
			return act_d
	var ti: int = biome_idx if (biome_idx >= 0 and biome_idx < Data.THEMES.size()) else ((floor_n - 1) % Data.THEMES.size())
	var th: Dictionary = Data.THEMES[ti]
	var tier_n: int = maxi(1, floor_n - ACTS.size())
	var label: String = "EXPEDITION · %s" % th.get("biome", "Dungeon").to_upper() if floor_n <= ACTS.size() else "NIGHTMARE %d" % tier_n
	return {
		"act": label,
		"title": "Uncharted %s" % th.get("biome", "Realm"),
		"zone": th["name"],
		"biome_idx": ti,
		"intro_speaker": "Elder Rowan",
		"intro_text": "You enter a randomized %s expedition in %s. Unseal both Ancient Seals to weaken %s and claim rare treasure from the depths." % [th.get("biome", "dungeon"), th["name"], th["boss"]],
		"shrine_name": "Realm Seal",
		"shrine_verb": "Broken",
		"shrine_count": 2,
		"shrine_color": th["torch"],
		"boss_goal": "Slay %s" % th["boss"],
		"outro_speaker": "Elder Rowan",
		"outro_text": "The guardian of %s has fallen! Step through the rift or use your Waypoint to chart another random realm." % th["name"],
		"lore": ["Ancient whispers echo across the stone walls of %s." % th["name"]],
	}


const NPC_STORY: Dictionary = {
	"mayor": [
		{"title": "Mayor Aldric · Act I (The Sunken Crypt)", "text": "Three winters ago, Ashfall housed four hundred souls. When the Black Star tore the sky, Malgrath barred the crypt gates from within. Help us rebuild our walled town, shatter his Reliquaries, and give Ashfall a tomorrow."},
		{"title": "Mayor Aldric · Act II (Emerald Ruin Jungle)", "text": "Our scouts traced the southern trade road straight into the Emerald Ruin Jungle! Giant vines have swallowed the old temple bridges where Xolthar lurks. Stock up in town before plunging under the canopy."},
		{"title": "Mayor Aldric · Act III (Sunscorch Desert Oasis)", "text": "Caravans from the Sunscorch Desert Oasis stopped arriving months ago. Serek the Sand Pharaoh has raised his sandstone legions around the Solar Obelisks — reopen the desert routes, champion!"},
		{"title": "Mayor Aldric · Act IV (Bonewood Catacombs)", "text": "Our town wells taste of green rot from the Bonewood Catacombs below. Vorkha's blight threatens every family sheltering behind these walls. Cleanse her altars and bring peace back to our square."},
		{"title": "Mayor Aldric · Act V (Frostpeak Citadel)", "text": "Frost creeps down from the northern ridge even at noon! Skorvath's glacial storm will freeze our granaries solid unless you shatter the Glacier Shards atop Frostpeak Citadel."},
		{"title": "Mayor Aldric · Act VI (Hellfire Depths)", "text": "The floorboards of my Town Hall tremble from the molten furnace beneath us. Destroy Azmodrak's Abyssal Anchors and end the Cinder Tyrant!"},
		{"title": "Mayor Aldric · Act VII (Sunken Abyssal Reef)", "text": "Saltwater seeps from our eastern aqueducts! Thalassor has awakened the Sunken Abyssal Reef — extinguish his Tide Beacons before our valleys flood."},
		{"title": "Mayor Aldric · Act VIII (Astral Void Spire)", "text": "Look up past the watchtowers — violet constellations are tearing open above Ashfall! Ascend the Astral Void Spire and unbind Xal'korath's Star Anchors."},
		{"title": "Mayor Aldric · Act IX (Crimson Blood Citadel)", "text": "A blood-red moon hangs over the mountain peaks! Lord Valerius marches his Dread Knights from the Crimson Citadel — break his Blood Chalices, hero!"},
		{"title": "Mayor Aldric · Act X (Golden Sky Sanctum)", "text": "The golden bridge above the clouds has opened! Defeat Aurelion atop the Golden Sky Sanctum and unlock the Forbidden Outer Realms!"},
		{"title": "Mayor Aldric · Act XI (Obsidian Ash Wastes)", "text": "Ash rains down from the Shattered Caldera! Ignis-Vael has awakened obsidian titans beyond the Sky Sanctum — quench his Magma Crucibles!"},
		{"title": "Mayor Aldric · Act XII (Emerald Witchwood Bog)", "text": "The Witchwood Bog spreads green mist toward our farms! Purify Morvanna's Root Shrines and push back the swamp coven."},
		{"title": "Mayor Aldric · Act XIII (Clockwork Brass Bastion)", "text": "Ancient bronze clockwork towers rose overnight in the canyon! Disable Chronos-IX's Chrono Pylons before time freezes over Ashfall."},
		{"title": "Mayor Aldric · Act XIV (Eclipse Throne of Eternity)", "text": "The Fourteenth and Final Realm awaits! Bring your finest allies — Solo or 4-Player Co-Op — and cast down Nyxarion, the Eclipse God!"},
	],
	"varek": [
		{"title": "Blacksmith Varek · Crypt Steel", "text": "I forged High Warden Malgrath's greatsword twenty winters ago. Normal iron chips against his cursed ribs — check my weapon rack, temper your blade, or spend an Arcane Crystal to reforge its random affixes!"},
		{"title": "Blacksmith Varek · Jungle Machetes", "text": "Thick jungle vines and emerald chitin dull an untempered edge in minutes. Bring me your weapon — I'll hone a keen bevel that slices clean through Xolthar's canopy beasts."},
		{"title": "Blacksmith Varek · Desert Temper", "text": "Fine desert sand grinds into every plate joint! Let me oil your gauntlets and fold oasis brass into your steel before you cross swords with Pharaoh Serek."},
		{"title": "Blacksmith Varek · Abbey Silver", "text": "The Bonewood blight eats straight through untreated iron. I'll fold cold-quenched abbey silver into your blade so Vorkha's venom slides harmlessly off."},
		{"title": "Blacksmith Varek · Frost-Proof Forge", "text": "Glacial cold makes brittle steel snap like glass! I heat-treat every blade in dragon-coal so your weapon won't shatter against Skorvath's ice armor."},
		{"title": "Blacksmith Varek · Crucible of Ashfall", "text": "Smell that sulfur? We're standing above Azmodrak's own furnace. There's no finer heat in the world to forge a tyrant-slaying legend!"},
	],
	"lyra": [
		{"title": "Mystic Lyra · Reliquary Echoes", "text": "The two Cursed Reliquaries below are necromantic resonators anchoring Malgrath's soul. Shatter them, gather Arcane Crystals from fallen foes or my shop, and roll permanent random Crystal Stats to surpass mortal limits."},
		{"title": "Mystic Lyra · Emerald Idols", "text": "I feel ancient solar magic humming beneath the jungle canopy. Purify both Overgrown Sun Idols and my mystic relics will surge with primal light."},
		{"title": "Mystic Lyra · Desert Mirages", "text": "Pharaoh Serek hides his true power behind sandstone illusions bound to twin Solar Obelisks. Unseal them and reveal his gilded heart."},
		{"title": "Mystic Lyra · Blighted Hymns", "text": "Vorkha was once an Abbey cantor whose hymns turned septic. Her Blighted Altars pulse to that broken melody — silence them both."},
		{"title": "Mystic Lyra · Aurora Crystals", "text": "Frostpeak's Glacier Shards trap starlight inside solid ice. Shatter them and let the northern aurora empower your strikes."},
		{"title": "Mystic Lyra · Heart of the Black Star", "text": "Azmodrak bound the Black Star's dying core with two Abyssal Anchors. Break them, and step into randomized Nightmare realms whenever you crave greater relics."},
	],
	"seraphina": [
		{"title": "Alchemist Seraphina · Crypt Antidote", "text": "Crypt dust carries bone-fever. Drink my Ironblood or Savagery elixirs before stepping into Malgrath's vaults."},
		{"title": "Alchemist Seraphina · Jungle Anti-Venom", "text": "The Emerald Jungle teems with spore-mist and viper sap! I've brewed fresh emerald tonics to keep your blood clean under the canopy."},
		{"title": "Alchemist Seraphina · Oasis Cooling Draught", "text": "The Sunscorch Desert dries a warrior's throat in minutes. Fill your crimson flasks at my cauldron before marching into the golden ruins."},
		{"title": "Alchemist Seraphina · Blight Counter-Tincture", "text": "Vorkha stole the Abbey's herbarium for her plague! My cauldron holds the counter-tincture — keep your flasks topped up."},
		{"title": "Alchemist Seraphina · Frostfire Brew", "text": "One sip of my spiced ember-tonic keeps Frostpeak's chill out of your bones while you climb Skorvath's icy halls."},
		{"title": "Alchemist Seraphina · Brimstone Elixir", "text": "Brimstone ash boils ordinary potions dry. I've infused these flasks with Frostpeak moss so they endure Azmodrak's inferno."},
	],
	"torin": [
		{"title": "Quartermaster Torin · Stables & Bounties", "text": "Twelve watchmen marched into the crypt when the midnight bell rang. Claim gold bounties for every monster slain, adopt a loyal 3D Companion Pet, or saddle a Warhorse, Direwolf, or Celestial Steed from my Royal Stables — press [R] to ride anytime!"},
		{"title": "Quartermaster Torin · Jungle Expedition", "text": "My rangers cleared a perimeter through the Emerald Jungle ruins — hire a Sanctuary Sellsword to guard your flank among the vines."},
		{"title": "Quartermaster Torin · Desert Campaign", "text": "Sandstorms hide ambushes behind every sandstone obelisk! Claim your kill bounties and keep a sellsword shield beside you."},
		{"title": "Quartermaster Torin · Catacomb Watch", "text": "Bonewood tunnels are tight and unforgiving. Gear up at my weapon rack and claim every coin on the bounty board."},
		{"title": "Quartermaster Torin · Frostpeak Siege", "text": "Skorvath's ice-bound brutes hit like avalanches. Let my hardened sellswords take the first charge while you shatter his shards."},
		{"title": "Quartermaster Torin · Final Assault", "text": "This is the final push, champion! Azmodrak's cultists guard the Abyssal Anchors in force — end the Ashfall once and for all!"},
	],
	"garrick": [
		{"title": "Captain Garrick · Town Walls & Waypoint", "text": "Our four stone watchtowers and patrolling guards hold Ashfall safe! Click any guard to switch them between Roving Patrol and Gate Standby, and use the Waypoint Plaza to warp to Jungle, Desert, Frostpeak, or any random realm."},
		{"title": "Captain Garrick · Southern Jungle Gate", "text": "Our Waypoint stone just locked onto the Emerald Ruin Jungle! My sentinels watch the gate while you clear Xolthar's canopy temple."},
		{"title": "Captain Garrick · Western Desert Route", "text": "Warm desert wind blows straight through the west portcullis now. Use [H] Town Portal anytime you need to retreat from Pharaoh Serek's sands."},
		{"title": "Captain Garrick · Catacomb Perimeter", "text": "My guards doubled patrol loops along the curtain walls to keep Bonewood crawlers out of the plaza. Sound my horn before descending!"},
		{"title": "Captain Garrick · Northern Frost Watch", "text": "We lit extra braziers atop all four watchtowers to melt Frostpeak's sleet. Jump back to town anytime via your blue portal."},
		{"title": "Captain Garrick · Eternal Garrison", "text": "Whether you battle Azmodrak or roll a random Jungle, Desert, or Frost expedition at the Waypoint, Ashfall's watch stands with you!"},
	],
	"isolde": [
		{"title": "Sister Isolde · Sanctuary Blessing", "text": "Before the fall, this hearth was the Abbey's blessing font. Kneel here anytime for free healing and light before facing Malgrath."},
		{"title": "Sister Isolde · Light Under the Canopy", "text": "Even beneath the thickest jungle boughs, golden sunbeams pierce the shade. Take my Blessing of the Light into the Emerald Ruins."},
		{"title": "Sister Isolde · Oasis Grace", "text": "Water and light are twin mercies in the Sunscorch Desert. Rest at my font before unsealing the Solar Obelisks."},
		{"title": "Sister Isolde · Purifying Flame", "text": "When you cleanse Vorkha's Blighted Altars, warmth returns to these stones. May the Light shield your spirit."},
		{"title": "Sister Isolde · Warmth in Winter", "text": "Frostpeak's ice cannot extinguish a faithful flame. Receive my blessing before confronting the Glacier King."},
		{"title": "Sister Isolde · Dawn Over Ashfall", "text": "Even at the threshold of Hellfire Depths, a single candle refuses to go out. Let me sanctify your soul before the final battle."},
	],
}


static func npc_lore(role: String, floor_n: int, biome_idx: int = -1) -> Dictionary:
	var act_idx: int = clampi((biome_idx if biome_idx >= 0 else (floor_n - 1)) % ACTS.size(), 0, ACTS.size() - 1)
	if role == "rowan":
		var act: Dictionary = get_act(floor_n, biome_idx)
		return {"speaker": "Elder Rowan", "title": "%s — %s" % [act["act"], act["title"]], "text": act["intro_text"]}
	var arr: Array = NPC_STORY.get(role, [])
	if arr.is_empty():
		return {}
	var entry: Dictionary = arr[act_idx % arr.size()]
	var names: Dictionary = {
		"mayor": "Mayor Aldric", "varek": "Blacksmith Varek", "lyra": "Mystic Lyra",
		"seraphina": "Alchemist Seraphina", "torin": "Quartermaster Torin", "isolde": "Sister Isolde",
		"garrick": "Captain Garrick",
	}
	return {"speaker": names.get(role, "Sanctuary"), "title": entry["title"], "text": entry["text"]}


const CODEX_CHARACTERS: Array = [
	{"id": "npc_rowan", "name": "Elder Rowan", "role": "Chronicler of Sanctuary", "bio": "Keeper of the Abbey ledgers who traced the fourteen shards of the Black Star across the sundered realms."},
	{"id": "npc_aldric", "name": "Mayor Aldric", "role": "Magistrate of Ashfall", "bio": "Steadfast steward who rallied the survivors behind Ashfall's walls and oversees civic reconstruction."},
	{"id": "npc_varek", "name": "Blacksmith Varek", "role": "Master Forgesmith", "bio": "Veteran armorer whose tempered steel and highland reinforcements keep Sanctuary's heroes standing."},
	{"id": "npc_lyra", "name": "Mystic Lyra", "role": "Arcane Seer", "bio": "Scholar of the Astral Spire who deciphers relics, builds, and the resonance of the Ashen Curse."},
	{"id": "npc_seraphina", "name": "Alchemist Seraphina", "role": "Apothecary & Herbalist", "bio": "Brewmaster of Crimson Flasks, Ironblood Elixirs, and mire antidotes distilled from dangerous biomes."},
	{"id": "npc_torin", "name": "Quartermaster Torin", "role": "Garrison Commander", "bio": "Commands the Sanctuary Sellswords, manages monster slayer bounties, and maintains the war stables."},
	{"id": "npc_isolde", "name": "Sister Isolde", "role": "Keeper of the Abbey Light", "bio": "Tends the sacred healing font and grants the Blessing of the Light to those venturing into darkness."},
	{"id": "npc_garrick", "name": "Captain Garrick", "role": "Gate Captain & Scout", "bio": "Guards Ashfall's outer perimeter and coordinates rapid responses to roaming world events."},
]

const CODEX_LORE: Array = [
	{"id": "lore_black_star", "title": "The Fall of the Black Star", "text": "When the Black Star fractured above Ashfall Abbey, fourteen shards rained across the known realms — awakening ancient vaults, drowning coastal harbors, and twisting guardians into dread lords."},
	{"id": "lore_sanctuary", "title": "The Walled Town of Sanctuary", "text": "Built around the ancient Waypoint Dais, Sanctuary stands as the final fortified bastion where heroes regroup, forge weapons, and launch expeditions across all fourteen acts and eight outer regions."},
	{"id": "lore_ashen_curse", "title": "Season 1: The Ashen Curse", "text": "Long after the initial sundering, a storm of living volcanic ash swept over the Ashen Badlands. Ancient caldera shrines ignited, cursing wandering beasts and awakening Vaelkor, the Ashen Sovereign."},
	{"id": "lore_titans", "title": "The Four Colossal Titans", "text": "Ashava, Valkorath, Avarice, and Malakor are primordial manifestations of plague, magma, greed, and eclipse — bound to no single king, emerging across the Raid Arena whenever the realms weaken."},
]

const SEASON1_STORY: Array = [
	{"chapter": "I", "title": "The Ashfall Storm", "text": "Black embers darken the skies over Sanctuary. Elder Rowan warns that the ash is neither natural nor from Azmodrak's caldera — it carries an older sovereign's seal."},
	{"chapter": "II", "title": "Awakened Shrines", "text": "Across the Ashen Badlands and neighboring regions, dormant shrines flare with cinder fire, mutating ordinary foes into Cursed Champions who drop Smoldering Cinders."},
	{"chapter": "III", "title": "Relics of the Curse", "text": "Mystic Lyra discovers how to channel Scorched Relic Shards into temporary Ashen Relics — granting fleeting supernatural power without permanently tainting the bearer's soul."},
	{"chapter": "IV", "title": "Vaelkor, the Ashen Sovereign", "text": "At the storm's eye waits Vaelkor, ancient lord of the cinder throne. Only by shattering his three escalating phases can the realms withstand the Ashen Curse."},
]

