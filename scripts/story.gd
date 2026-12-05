class_name Story
extends RefCounted
## 3-Act Dark-Fantasy Story Campaign: quests, NPC dialogue, interactive shrines, and lore tomes.

const ACTS: Array = [
	{
		"act": "ACT I",
		"title": "Ashes of the Abbey",
		"zone": "The Sunken Crypt",
		"intro_speaker": "Elder Rowan",
		"intro_text": "The bells of Ashfall tolled at midnight, and the dead tore open their vaults. Beneath this sanctuary, Malgrath the Bone Lord gathers an army using two cursed Reliquaries. Shatter the Reliquaries to weaken his hold, then put the Bone Lord to rest.",
		"shrine_name": "Cursed Reliquary",
		"shrine_verb": "Shattered",
		"shrine_count": 2,
		"shrine_color": Color(0.45, 0.85, 1.0),
		"boss_goal": "Slay Malgrath, the Bone Lord",
		"outro_speaker": "Elder Rowan",
		"outro_text": "Malgrath's crown lies broken, yet the ash still falls. A rot bleeds upward from the Bonewood Catacombs below. Step through the rift — the plague's true architect awaits.",
		"lore": [
			"Chronicle I: When the Black Star split the spires of Ashfall, the dead did not sleep. First came the whispering from the ossuary; by dawn, the abbey doors burst inward.",
			"Chronicle II: Malgrath was once High Warden of the Crypt. Sworn to guard the tomb, he drank from the Ashen Chalice and bound every fallen knight to his will.",
		],
	},
	{
		"act": "ACT II",
		"title": "The Blighted Choir",
		"zone": "Bonewood Catacombs",
		"intro_speaker": "Elder Rowan",
		"intro_text": "The air here reeks of venom and rot. Vorkha the Plaguebringer feeds two Blighted Altars hidden in these catacombs. Cleanse both altars and cut down Vorkha before her corruption reaches the surface.",
		"shrine_name": "Blighted Altar",
		"shrine_verb": "Cleansed",
		"shrine_count": 2,
		"shrine_color": Color(0.45, 1.0, 0.35),
		"boss_goal": "Slay Vorkha, the Plaguebringer",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The plague recedes, revealing the molten rift beneath the abbey foundations. Azmodrak, the Cinder Tyrant, stirs in the Hellfire Depths. Finish this descent, hero.",
		"lore": [
			"Chronicle III: The Abbey apothecaries tried to burn the blight with sacred oil, yet Vorkha turned their very herbs into living venom.",
			"Chronicle IV: Deep below the roots, iron chains anchor a gateway of fire. Whoever breaks those anchors will strip the Cinder Tyrant of his shield.",
		],
	},
	{
		"act": "ACT III",
		"title": "Heart of the Ashfall",
		"zone": "Hellfire Depths",
		"intro_speaker": "Elder Rowan",
		"intro_text": "At last — the crucible of the Ashfall. Azmodrak draws infernal fury from two Abyssal Anchors forged into this cavern. Destroy the Anchors and strike down the Cinder Tyrant to seal the rift forever!",
		"shrine_name": "Abyssal Anchor",
		"shrine_verb": "Destroyed",
		"shrine_count": 2,
		"shrine_color": Color(1.0, 0.42, 0.15),
		"boss_goal": "Slay Azmodrak, the Cinder Tyrant",
		"outro_speaker": "Elder Rowan",
		"outro_text": "The Cinder Tyrant falls! The sky above Ashfall clears for the first time in an age. Your legend is carved in stone — though deeper Nightmare Rift floors still beckon those who seek greater glory.",
		"lore": [
			"Chronicle V: Azmodrak forged the Ashfall from a dying star's ember, swearing to reduce Sanctuary to cinders and bone.",
			"Chronicle VI: Even should the Tyrant perish, echoes of hell endure in the endless Nightmare Depths beyond Floor III.",
		],
	},
]


static func get_act(floor_n: int) -> Dictionary:
	if floor_n <= ACTS.size():
		return ACTS[floor_n - 1]
	return {
		"act": "NIGHTMARE %d" % (floor_n - 3),
		"title": "Endless Torment",
		"zone": Data.THEMES[(floor_n - 1) % Data.THEMES.size()]["name"],
		"intro_speaker": "Elder Rowan",
		"intro_text": "You step into Nightmare Tier %d. The darkness grows hungrier, the elites fiercer, and the relics far deadlier. Survive the floor and claim its spoils." % (floor_n - 3),
		"shrine_name": "Torment Seal",
		"shrine_verb": "Broken",
		"shrine_count": 2,
		"shrine_color": Color(0.95, 0.35, 0.95),
		"boss_goal": "Slay %s" % Data.THEMES[(floor_n - 1) % Data.THEMES.size()]["boss"],
		"outro_speaker": "Elder Rowan",
		"outro_text": "Another Nightmare Warden crushed. The rift opens deeper still.",
		"lore": ["Echoes of the Ashfall linger in every stone."],
	}


const NPC_STORY: Dictionary = {
	"mayor": [
		{"title": "Mayor Aldric's Charter · Act I", "text": "Three winters ago, Ashfall housed four hundred souls — masons, smiths, and pilgrims bound for the Abbey. When the Black Star tore the sky, the roads south collapsed in ash and Malgrath barred the crypt gates from within. Only these seven hearths still stand. Help us fund the town rebuild, shatter the Reliquaries, and give Ashfall a tomorrow."},
		{"title": "Mayor Aldric's Charter · Act II", "text": "Your victory over Malgrath reopened the upper granaries, yet our wells now taste of green rot from the Bonewood Catacombs. Vorkha's blight threatens every child sheltering behind these timber walls. Take the town's decree, keep your blades sharp at Varek's smithy, and cleanse her altars."},
		{"title": "Mayor Aldric's Charter · Act III", "text": "The floorboards of my Town Hall tremble every hour from the furnace beneath us. Azmodrak intends to drag the entire valley into his Hellfire Depths. Break his Abyssal Anchors and end the Cinder Tyrant — when dawn breaks, our scouts will finally march east toward the Sunken Cathedral and the Crown of the Black Star."},
		{"title": "Mayor Aldric's Charter · Nightmare", "text": "Ashfall stands proud once more, rebuilt stone by stone by your coin and blood. Yet rumors reach my desk of darker realms beyond the rift — future expeditions await when you are ready, champion. Until then, may our town's prosperity fortify your blade."},
	],
	"varek": [
		{"title": "Varek's Forge · Act I", "text": "I forged High Warden Malgrath's greatsword twenty winters ago, before he drank from the Ashen Chalice. Normal steel chips against his cursed ribs — let me temper your blade and reinforce your plate before you face him."},
		{"title": "Varek's Forge · Act II", "text": "The Bonewood blight eats straight through untreated iron. Bring me your weapons and chestplate — I'll fold cold-quenched abbey silver into the edge so Vorkha's rot can't dull your strike."},
		{"title": "Varek's Forge · Act III", "text": "Smell that sulfur? We're standing above Azmodrak's own crucible. Every dent in my anvil sings with hellfire heat — there's no finer furnace to temper a tyrant-slaying blade."},
		{"title": "Varek's Forge · Nightmare", "text": "Beyond the Cinder Tyrant lies only hardened torment steel. Keep salvaging the scraps you pull from the rift, and I'll hammer your gear strong enough to break eternity."},
	],
	"lyra": [
		{"title": "Lyra's Visions · Act I", "text": "The two Cursed Reliquaries below are not mere chests — they are necromantic resonators anchoring Malgrath's soul to the Abbey. Shatter them and feel the threads snap in the dark."},
		{"title": "Lyra's Visions · Act II", "text": "I read the venom in the mortar: Vorkha was once an Abbey cantor who sang prayers over the plague dead until her voice turned septic. Her Blighted Altars pulse to that same broken hymn."},
		{"title": "Lyra's Visions · Act III", "text": "The Black Star that cracked the sky fell here first. Azmodrak bound its dying core with two Abyssal Anchors. Unmake them, and my relics will burn twice as bright against his hide."},
		{"title": "Lyra's Visions · Nightmare", "text": "Time folds upon itself inside Nightmare Rifts. Swap your Season 16 build whenever the monsters adapt, and let me conjure forgotten legendaries from the ashes."},
	],
	"seraphina": [
		{"title": "Seraphina's Apothecary · Act I", "text": "The crypt dust carries bone-fever that rots a warrior's lungs in hours. Drink my Ironblood or Savagery elixirs before you push into the ossuary — they'll keep your heart beating through Malgrath's chill."},
		{"title": "Seraphina's Apothecary · Act II", "text": "Vorkha stole the Abbey's own herbarium to brew her green plague! I've distilled a counter-tincture in this cauldron. Keep your crimson flasks full — her catacombs show no mercy."},
		{"title": "Seraphina's Apothecary · Act III", "text": "Brimstone ash blisters flesh and boils potions dry. I've thickened these elixirs with frost-moss from the upper abbey so your blood stays cool even in Azmodrak's furnace."},
		{"title": "Seraphina's Apothecary · Nightmare", "text": "The deeper you descend, the deadlier the toxins. Return to my cauldron anytime your flasks run dry or your strength flags."},
	],
	"torin": [
		{"title": "Torin's War Log · Act I", "text": "Twelve Abbey watchmen marched down these stairs when the midnight bell rang. Only I dragged myself back to the fire. Every skeleton you put down earns a bounty from our war chest — and my sellswords still hunger for vengeance."},
		{"title": "Torin's War Log · Act II", "text": "My scouts mapped the Bonewood tunnels before the blight swallowed them. Flanking packs wait behind every pillar — hire a Sanctuary Sellsword to hold the line while you cleave through."},
		{"title": "Torin's War Log · Act III", "text": "This is the final push, champion. Azmodrak's cultists guard the Abyssal Anchors in force. Claim every gold piece on the bounty board, gear up at my rack, and end the Ashfall!"},
		{"title": "Torin's War Log · Nightmare", "text": "The garrison sings your name back in the surface camps. Keep stacking kills in the Nightmare Depths — the war chest never runs dry for a proven slayer."},
	],
	"garrick": [
		{"title": "Captain Garrick · Town Walls & Watchtowers", "text": "Look up at those four stone watchtowers and the iron portcullis gates — they're the only reason Ashfall wasn't wiped off the map the night Malgrath rose. My signal beacons still burn across the courtyard, and our cyan Town Waypoint can pull you straight home from the darkest crypt with a single word ([H])."},
		{"title": "Captain Garrick · Bonewood Defense", "text": "Vorkha's plague crawlers tried climbing the west curtain wall at dawn. We poured burning pitch from the battlements and held the gatehouse. Use the Waypoint Plaza whenever you need to resupply or warp straight back to your dungeon portal."},
		{"title": "Captain Garrick · Siege of Ashfall", "text": "The mortar in our watchtowers cracks every time Azmodrak's hammer strikes below, yet not a single sentinel has abandoned the wall. Sound my horn before you enter the Hellfire Depths — the whole garrison stands behind you!"},
		{"title": "Captain Garrick · Eternal Watch", "text": "The Nightmare Rift tests every wall and watchman we have. Our Waypoint stone is tuned to every Act floor — jump wherever the fighting is fiercest, champion."},
	],
	"isolde": [
		{"title": "Sister Isolde · Act I", "text": "Before the fall, this hearth was the Abbey's blessing font. Though darkness presses at the archway, the Light still answers here. Kneel at my font to mend your wounds for free before facing Malgrath."},
		{"title": "Sister Isolde · Act II", "text": "Vorkha's Blighted Altars were once shrines of healing. When you cleanse them, the Light returns a sliver of warmth to these stones. Accept my Blessing of the Light to grow stronger with every foe vanquished."},
		{"title": "Sister Isolde · Act III", "text": "Even at the threshold of Hellfire Depths, a single candle refuses to go out. Let me sanctify your soul and record your journey before you confront the Cinder Tyrant."},
		{"title": "Sister Isolde · Nightmare", "text": "May the Light walk beside you through the endless Nightmare. Whenever you bleed or grow weary, this hearth will always restore you."},
	],
}


static func npc_lore(role: String, floor_n: int) -> Dictionary:
	var act_idx: int = clampi(floor_n - 1, 0, 3)
	if role == "rowan":
		var act: Dictionary = get_act(floor_n)
		return {"speaker": "Elder Rowan", "title": "%s — %s" % [act["act"], act["title"]], "text": act["intro_text"]}
	var arr: Array = NPC_STORY.get(role, [])
	if arr.is_empty():
		return {}
	var entry: Dictionary = arr[mini(act_idx, arr.size() - 1)]
	var names: Dictionary = {
		"mayor": "Mayor Aldric", "varek": "Blacksmith Varek", "lyra": "Mystic Lyra",
		"seraphina": "Alchemist Seraphina", "torin": "Quartermaster Torin", "isolde": "Sister Isolde",
		"garrick": "Captain Garrick",
	}
	return {"speaker": names.get(role, "Sanctuary"), "title": entry["title"], "text": entry["text"]}
