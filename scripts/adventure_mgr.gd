class_name AdventureMgr
extends RefCounted
## Unified Adventure Mode & Replayable Endgame Catalog for Ashfall 3D.
## Connects World Events, Dungeons (Normal/Nightmare/Corrupted/Regional), Bounties,
## Elite Hunts, World Bosses (4 Titans + Vaelkor), Adventure Maps, Endless Abyss, and Ascension Trials.

const ACTIVITIES: Array = [
	# Dungeons
	{
		"id": "adv_dungeon_nightmare", "tab": "dungeons", "name": "Seasonal Nightmare Dungeon",
		"biome_id": "ashen_badlands", "rec_level": 12, "difficulty_min": "hard", "realm": "any",
		"repeat": "repeatable", "mode": "nightmare_dungeon",
		"desc": "High-intensity Nightmare Dungeon with deadly affixes, bonus XP, Arcane Crystals, and strict 1% Legendary loot.",
		"rewards": "Nightmare Tier +1 · High-iLvl Gear · Arcane Crystals",
	},
	{
		"id": "adv_dungeon_corrupted", "tab": "dungeons", "name": "Ashen Corrupted Dungeon (Season 1)",
		"biome_id": "ashen_badlands", "rec_level": 8, "difficulty_min": "normal", "realm": "seasonal",
		"repeat": "repeatable", "mode": "corrupted_dungeon",
		"desc": "Storm-drenched cursed dungeon packed with Cursed enemies dropping Ashen Cinders and Scorched Relic Shards.",
		"rewards": "Ashen Cinders · Scorched Shards · Season Track XP",
	},
	{
		"id": "adv_dungeon_abyss", "tab": "dungeons", "name": "Endless Abyss Descent",
		"biome_id": "shattered_void", "rec_level": 16, "difficulty_min": "normal", "realm": "any",
		"repeat": "repeatable", "mode": "endless_abyss",
		"desc": "Push deeper past Floor 15 into endlessly scaling Abyssal Chambers for leaderboard glory and Void Dust.",
		"rewards": "Abyss Floor Rank · Void Dust · Leaderboard Score",
	},
	{
		"id": "adv_dungeon_ascension", "tab": "dungeons", "name": "Ascension Trial Gauntlet",
		"biome_id": "crimson_kingdom", "rec_level": 18, "difficulty_min": "hell", "realm": "any",
		"repeat": "weekly", "mode": "ascension_trial",
		"desc": "Survive a high-density elite gauntlet in the Crimson Kingdom to raise your Ascension Rank.",
		"rewards": "Ascension Rank +1 · Crimson Hematite · Gold Cache",
	},
	# Bounties
	{
		"id": "adv_bounty_forest", "tab": "bounties", "name": "Contract: Briarwatch Raiders",
		"biome_id": "forsaken_forest", "rec_level": 1, "difficulty_min": "easy", "realm": "any",
		"repeat": "daily", "mode": "bounty", "quest_id": "bounty_sanctuary_patrol",
		"desc": "Clear raiders threatening the Forsaken Forest road for Quartermaster Torin.",
		"rewards": "220 Gold · 260 XP · Sanctuary Iron",
	},
	{
		"id": "adv_bounty_crisis", "tab": "bounties", "name": "Contract: World Event Crisis",
		"biome_id": "ashen_badlands", "rec_level": 5, "difficulty_min": "easy", "realm": "any",
		"repeat": "daily", "mode": "bounty", "quest_id": "bounty_world_event",
		"desc": "Answer Captain Garrick's call by completing any active Dynamic World Event.",
		"rewards": "320 Gold · 420 XP · 25 Ashen Cinders",
	},
	# Elite Hunts
	{
		"id": "adv_hunt_hollow_stag", "tab": "hunts", "name": "Elite Hunt: Galdreth, Hollow Stag",
		"biome_id": "forsaken_forest", "rec_level": 3, "difficulty_min": "easy", "realm": "any",
		"repeat": "repeatable", "mode": "regional_boss",
		"desc": "Track spectral hoofprints through the Forsaken Forest and bring down the Hollow Stag.",
		"rewards": "Forsaken Heartwood · Rare Gear Cache",
	},
	{
		"id": "adv_hunt_frost_jarl", "tab": "hunts", "name": "Elite Hunt: Hrothgar, Frostbound Jarl",
		"biome_id": "frozen_highlands", "rec_level": 8, "difficulty_min": "normal", "realm": "any",
		"repeat": "repeatable", "mode": "regional_boss",
		"desc": "Ascend the Frozen Highlands watchtowers to duel the frostbound warlord.",
		"rewards": "Glacial Rime Shards · Rare Gear Cache",
	},
	{
		"id": "adv_hunt_pyre_lord", "tab": "hunts", "name": "Elite Hunt: Pyre-Lord Malvok",
		"biome_id": "ashen_badlands", "rec_level": 10, "difficulty_min": "normal", "realm": "any",
		"repeat": "repeatable", "mode": "regional_boss",
		"desc": "Hunt Vaelkor's vanguard commander inside the smoking caldera of the Ashen Badlands.",
		"rewards": "Ashen Cinders · Scorched Shards",
	},
	{
		"id": "adv_hunt_drowned_admiral", "tab": "hunts", "name": "Elite Hunt: Captain Vaelen",
		"biome_id": "drowned_coast", "rec_level": 14, "difficulty_min": "normal", "realm": "any",
		"repeat": "repeatable", "mode": "regional_boss",
		"desc": "Ambush the phantom admiral along the storm-battered shipwrecks of the Drowned Coast.",
		"rewards": "Drowned Salt Pearls · Rare Gear Cache",
	},
	# World Bosses (4 Canonical Titans + Season 1 Boss Vaelkor)
	{
		"id": "adv_wb_vaelkor", "tab": "bosses", "name": "Vaelkor, the Ashen Sovereign (Season 1)",
		"biome_id": "ashen_badlands", "rec_level": 10, "difficulty_min": "easy", "realm": "seasonal",
		"repeat": "repeatable", "mode": "vaelkor_boss",
		"desc": "Confront the 3-phase Season 1 Pinnacle Boss in the Caldera Arena for Sovereign's Embers & Cosmetics.",
		"rewards": "Sovereign's Ember · Season Track XP · High-Tier Loot",
	},
	{
		"id": "adv_wb_ashava", "tab": "bosses", "name": "World Boss: Ashava, Pestilent Titan",
		"biome_id": "witchwood", "rec_level": 8, "difficulty_min": "easy", "realm": "any",
		"repeat": "repeatable", "mode": "world_boss", "wb_idx": 0,
		"desc": "Colossal venom titan unleashing toxic novas & blight rings across the bog.",
		"rewards": "Arcane Crystals · World Slayer Buff · High-Tier Gear",
	},
	{
		"id": "adv_wb_valkorath", "tab": "bosses", "name": "World Boss: Valkorath, Obsidian Colossal",
		"biome_id": "obsidian", "rec_level": 10, "difficulty_min": "easy", "realm": "any",
		"repeat": "repeatable", "mode": "world_boss", "wb_idx": 1,
		"desc": "Volcanic colossus forging molten tremors and magma rings.",
		"rewards": "Arcane Crystals · World Slayer Buff · High-Tier Gear",
	},
	{
		"id": "adv_wb_avarice", "tab": "bosses", "name": "World Boss: Avarice, Gold-Cursed Behemoth",
		"biome_id": "clockwork", "rec_level": 12, "difficulty_min": "easy", "realm": "any",
		"repeat": "repeatable", "mode": "world_boss", "wb_idx": 2,
		"desc": "Cursed treasure behemoth guarding gilded vaults and brass storm arcs.",
		"rewards": "Arcane Crystals · Bonus Gold · High-Tier Gear",
	},
	{
		"id": "adv_wb_malakor", "tab": "bosses", "name": "World Boss: Malakor, Eclipse Devourer",
		"biome_id": "eclipse", "rec_level": 14, "difficulty_min": "easy", "realm": "any",
		"repeat": "repeatable", "mode": "world_boss", "wb_idx": 3,
		"desc": "Apex cosmic titan tearing eclipse rifts across the throne of eternity.",
		"rewards": "Arcane Crystals · World Slayer Buff · High-Tier Gear",
	},
]


static func list_tab(tab_name: String) -> Array:
	var out: Array = []
	for a in ACTIVITIES:
		if String(a["tab"]) == tab_name:
			out.append(a)
	return out


static func check_eligibility(act: Dictionary, game) -> Dictionary:
	if game == null or game.player == null:
		return {"ok": false, "reason": "No active hero."}
	var rreq: String = String(act.get("realm", "any"))
	if rreq == "seasonal" and game.realm_type != "seasonal":
		return {"ok": false, "reason": "Requires Seasonal Realm hero."}
	var min_lv: int = int(act.get("rec_level", 1))
	if game.player.level < maxi(1, min_lv - 4) and not game.campaign_skipped:
		return {"ok": false, "reason": "Recommended Level %d+ (currently Lv %d)." % [min_lv, game.player.level]}
	return {"ok": true, "reason": "Ready"}


static func launch_activity(act: Dictionary, game) -> Dictionary:
	var chk: Dictionary = check_eligibility(act, game)
	if not bool(chk["ok"]):
		return {"ok": false, "msg": String(chk["reason"])}
	var mode: String = String(act.get("mode", ""))
	var bid: String = String(act.get("biome_id", "forsaken_forest"))
	match mode:
		"world_boss":
			game.enter_world_boss_raid(int(act.get("wb_idx", 0)))
			return {"ok": true, "msg": "Entering World Boss Raid: %s" % act["name"]}
		"vaelkor_boss":
			game.enter_vaelkor_arena()
			return {"ok": true, "msg": "Entering Vaelkor's Ashen Caldera!"}
		"nightmare_dungeon":
			var nm_tier: int = maxi(1, int(game.endgame_data.get("nightmare_tier", 1)))
			game.warp_to_biome(bid, 14 + nm_tier, "blood_moon", "nightmare_dungeon")
			return {"ok": true, "msg": "Entered Nightmare Dungeon Tier %d!" % nm_tier}
		"corrupted_dungeon":
			game.warp_to_biome("ashen_badlands", maxi(game.floor_n, 6), "ashfall_storm", "corrupted_dungeon")
			return {"ok": true, "msg": "Entered Season 1 Corrupted Dungeon!"}
		"endless_abyss":
			var ab_fl: int = maxi(15, 14 + int(game.endgame_data.get("abyss_floor", 1)))
			game.warp_to_biome(bid, ab_fl, "cosmic_storm", "endless_abyss")
			return {"ok": true, "msg": "Descended into Endless Abyss Floor %d!" % ab_fl}
		"ascension_trial":
			game.warp_to_biome(bid, maxi(15, game.floor_n + 2), "blood_moon", "ascension_trial")
			return {"ok": true, "msg": "Ascension Trial initiated!"}
		"bounty":
			var qid: String = String(act.get("quest_id", ""))
			if qid != "" and game.quest_mgr != null:
				game.quest_mgr.accept_quest(qid, true)
			game.warp_to_biome(bid, maxi(1, int(act["rec_level"]) / 2 + 1))
			return {"ok": true, "msg": "Accepted Bounty & traveled to %s!" % Biomes.get_by_id(bid).name}
		"regional_boss":
			game.warp_to_biome(bid, maxi(game.floor_n, int(act["rec_level"]) / 2 + 1), "", "regional_boss")
			return {"ok": true, "msg": "Tracking Regional Boss in %s!" % Biomes.get_by_id(bid).name}
		_:
			game.warp_to_biome(bid, maxi(1, game.floor_n))
			return {"ok": true, "msg": "Traveling to %s..." % bid}
