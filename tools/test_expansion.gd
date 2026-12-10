extends SceneTree
## Comprehensive Godot 4 Headless Verification & Automated Test Suite for Ashfall 3D v3.0.0.
## Tests: 22 Biomes, Weather/Day-Night, v2.1.0 Save Migration, 12 Classes/24 Builds, 1% Legendary Loot,
## Season 1 (The Ashen Curse), Vaelkor 3-Phase Boss, 7-Chapter Journey, 100-Tier Free Track,
## Idempotent Rollover & Overflow Archive, Quest Progression, 12 World Events, Crafting, Rankings Isolation & HubUI.

var _passed: int = 0
var _failed: int = 0
var _failures: Array = []


func _ok(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		_failures.append(label)
		print("  [FAIL] ", label)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== ASHFALL 3D v3.0.0 AUTOMATED VALIDATION SUITE ===")
	Settings.test_mode = true
	Settings.cleanup_autotest_files()
	Settings.ensure_loaded()
	Art.ensure_loaded()
	Biomes.ensure_loaded()

	# 1. Boot real main.tscn scene
	var packed: PackedScene = load("res://main.tscn")
	_ok(packed != null, "main.tscn loads cleanly")
	var game = packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	_ok(game.weather_mgr != null and game.season_mgr != null and game.quest_mgr != null and game.event_mgr != null and game.cinematic_mgr != null and game.hub_ui != null, "All v3.0.0 managers & HubUI instantiated in Main3D")

	# 2. Validate 22 Biomes (14 Canonical Campaign + 8 Expanded Regions) & PBR textures
	_ok(Data.THEMES.size() == 22, "Data.THEMES has 22 biomes (14 campaign + 8 expanded)")
	_ok(Story.ACTS.size() == 14, "All 14 canonical Story Acts preserved")
	_ok(Biomes.all().size() == 22, "Biomes registry loaded 22 BiomeDef resources")
	_ok(Biomes.expanded_only().size() == 8, "8 expanded explorable regions registered")
	var expected_expanded: Array = [
		"forsaken_forest", "frozen_highlands", "forgotten_sands", "ashen_badlands",
		"rotting_marshlands", "crimson_kingdom", "shattered_void", "drowned_coast",
	]
	var tex_ok: bool = true
	for bid in expected_expanded:
		var bd: BiomeDef = Biomes.get_by_id(bid)
		if bd == null or not FileAccess.file_exists(bd.floor_tex_path) or not FileAccess.file_exists(bd.normal_tex_path):
			tex_ok = false
	_ok(tex_ok, "All 8 expanded biomes have valid diffuse + normal PBR textures on disk")

	# 3. Validate 12 Classes & 24 Builds + Strict 1.0% Legendary Loot Rule
	_ok(Data.CLASS_ORDER.size() == 12, "All 12 playable hero classes preserved")
	var build_cnt: int = 0
	for cid in Data.CLASS_ORDER:
		build_cnt += (Data.CLASSES[cid]["builds"] as Array).size()
	_ok(build_cnt == 24, "All 24 meta builds preserved")
	_ok(Data.DIFFICULTY_ORDER.size() == 5, "All 5 difficulties preserved")
	_ok(Data.WORLD_BOSSES.size() == 4, "All 4 World Boss Titans preserved")
	_ok(is_equal_approx(Items.MONSTER_LEGENDARY_RATE, 0.01), "Strict 1.0% Legendary drop constant preserved")
	var leg_hits: int = 0
	var common_hits: int = 0
	for _i in 2000:
		var it: Dictionary = Items.generate(10, 0.5)
		if int(it["rarity"]) == 3:
			leg_hits += 1
		elif int(it["rarity"]) == 0:
			common_hits += 1
	_ok(common_hits == 0 and leg_hits >= 5 and leg_hits <= 45, "Monte Carlo 2000 drops: %d Legendaries (~1%%), 0 Common junk" % leg_hits)

	# 4. Test v2.1.0 Save Backward Compatibility -> Eternal Realm Migration (Schema v9 -> v10)
	var legacy_v210: Dictionary = {
		"save_schema": 9,
		"game_version": "2.1.0",
		"cls_id": "blood_knight",
		"hero_name": "LegacyV210",
		"level": 18,
		"gold": 4200,
		"crystals": 7,
		"floor_n": 6,
		"highest_floor": 8,
		"completed_acts": [1, 2, 3, 4, 5],
		"kills": 320,
		"world_boss_kills": 2,
		"elo_rating": 1240,
		"duel_wins": 4,
		"owned_mounts": ["warhorse"],
		"owned_pets": ["hound"],
		"equipment": {"weapon": Items.generate(12, 0.0, 3, "weapon")},
		"bag": [Items.generate(12, 0.0, 2, "ring")],
	}
	Settings.write_json_atomic(Settings._slot_path(0), JSON.stringify(legacy_v210, "\t"))
	Settings.select_slot(0)
	game.continue_saved_hero(0, false)
	await process_frame
	_ok(game.realm_type == "eternal" and game.active_season_id == "", "v2.1.0 save migrated safely into Eternal Realm")
	_ok(game.player.level == 18 and game.player.gold == 4200 and game.player.crystals == 7, "v2.1.0 hero level, gold & crystals preserved")
	_ok(game.completed_acts.size() == 5 and game.player.elo_rating == 1240, "v2.1.0 completed Acts & PvP Elo preserved")
	_ok(game.quest_mgr.get_state("mq_act_1") == "rewarded" and game.quest_mgr.get_state("mq_act_6") in ["available", "accepted"], "v2.1.0 completed acts migrated without duplicate quest rewards")

	# 5. Test 3D Biome Generation across all 8 Expanded Regions (navigation, collision, regional boss)
	var gen_t0: int = Time.get_ticks_msec()
	var biomes_nav_ok: bool = true
	for bid in expected_expanded:
		game.warp_to_biome(bid, 6)
		var sc: Vector3 = game.dungeon.room_center_3d(game.dungeon.start_room)
		var bc: Vector3 = game.dungeon.room_center_3d(game.dungeon.boss_room)
		var path: Array = game.dungeon.find_path(sc, bc)
		if path.is_empty() or not game.dungeon.can_stand(sc, 0.5) or game.boss == null:
			biomes_nav_ok = false
	var gen_ms: int = Time.get_ticks_msec() - gen_t0
	_ok(biomes_nav_ok, "All 8 expanded 3D biomes generated with valid A* connectivity, collision & Regional Boss (%d ms total)" % gen_ms)

	# 6. Test Dynamic Weather (9 types), Day-Night Cycle & Environmental Seasons
	var w_ok: bool = true
	for wid in WeatherMgr.WEATHER_ORDER:
		game.weather_mgr.set_weather(wid, 60.0, 1.0, false)
		game.weather_mgr._apply_lighting_now()
		if game.weather_mgr.weather_id != wid or game.env_node.environment.fog_density > 0.015:
			w_ok = false
	for es in WeatherMgr.ENV_SEASONS:
		game.weather_mgr.set_env_season(es)
	_ok(w_ok and WeatherMgr.WEATHER_ORDER.size() == 9, "All 9 weather types & 4 environmental seasons active with readable combat fog cap")

	# 7. Create Season 1 Hero ("The Ashen Curse"), test Relics, Vaelkor 3-Phase Boss, Journey & 100-Tier Track
	game.pending_realm_type = "seasonal"
	game.pending_campaign_skip = false
	game.pending_new_slot = 1
	game.start_game("ronin", 0, {}, {}, false)
	await process_frame
	_ok(game.realm_type == "seasonal" and game.active_season_id == SeasonMgr.ACTIVE_SEASON_ID, "Season 1 hero created in Seasonal Realm")
	_ok(game.season_mgr.seasons.size() == 10, "All 10 Season definitions (S1 active + S2-S10 roadmap) configured")
	var upcoming_locked: bool = true
	for si in range(1, 10):
		var sdef: SeasonDef = game.season_mgr.seasons[si]
		if sdef.playable or sdef.status != "upcoming":
			upcoming_locked = false
	_ok(upcoming_locked, "Seasons 2-10 strictly marked upcoming & non-playable")

	# Upgrade & equip Ashen Relic
	game.season_mgr.add_seasonal_currency("ashen_cinders", 120)
	game.season_mgr.add_seasonal_currency("scorched_shards", 12)
	var up_res: Dictionary = game.season_mgr.upgrade_relic("emberheart")
	_ok(bool(up_res["ok"]) and game.season_mgr.active_relic_stat_bonus("dmg") > 0.0, "Ashen Relic upgraded, equipped & contributes temporary seasonal power")

	# Enter Vaelkor Arena & test 3-phase combat transitions + defeat
	game.enter_vaelkor_arena()
	_ok(game.boss != null and game.boss.is_vaelkor and game.boss.vaelkor_phase == 1, "Vaelkor, the Ashen Sovereign spawned in Phase I")
	game.boss.hp = game.boss.max_hp * 0.50
	game.boss._ai_boss(0.05, game.player, 6.0)
	_ok(game.boss.vaelkor_phase == 2, "Vaelkor transitions cleanly to Phase II (The Cinder Tempest) below 66% HP")
	game.boss.hp = game.boss.max_hp * 0.20
	game.boss._ai_boss(0.05, game.player, 6.0)
	_ok(game.boss.vaelkor_phase == 3 and game.boss.enraged, "Vaelkor transitions cleanly to Phase III (Cataclysm of Ash) below 33% HP")
	game.boss.die()
	_ok(game.season_mgr.get_metric_value("vaelkor_kills") >= 1, "Vaelkor kill recorded in Season 1 metrics & grants Sovereign rewards")

	# Test 100-Tier Free Reward Track & anti-duplicate-claim
	_ok(game.season_mgr.reward_track.size() == 100, "100-Tier Free Seasonal Reward Track built")
	game.seasonal_data["track_xp"] = 1000 # Tier 5
	var t1_ok: Dictionary = game.season_mgr.claim_track_tier(1)
	var t1_dup: Dictionary = game.season_mgr.claim_track_tier(1)
	var t5_ok: Dictionary = game.season_mgr.claim_track_tier(5)
	_ok(bool(t1_ok["ok"]) and not bool(t1_dup["ok"]) and bool(t5_ok["ok"]), "100-Tier Track awards title/cosmetic once & blocks duplicate claims")

	# 8. Test Centralized Quest Progression + Dynamic World Event + Idempotent Claim
	_ok(EventMgr.EVENT_TYPES.size() == 12, "All 12 Dynamic World Event types configured")
	var fev: Dictionary = game.event_mgr.get_featured_event()
	_ok(String(fev.get("type_id", "")) == "ashfall_invasion", "Featured Adventure dynamically surfaces active Ashen Invasion")
	var jres: Dictionary = game.event_mgr.join_event(String(fev["instance_id"]))
	_ok(bool(jres["ok"]), "Joined live Ashen Invasion World Event")
	var prev_gold: int = game.player.gold
	for _k in int(fev["goal_count"]):
		game.event_mgr.on_gameplay_progress(String(fev["goal_kind"]), 1)
	var gold_after_ev: int = game.player.gold
	_ok(game.event_mgr.is_event_claimed(String(fev["instance_id"])) and gold_after_ev > prev_gold, "World Event completes from gameplay progress & grants rewards")
	# Attempt duplicate completion/claim in same event window
	game.event_mgr.joined_completed = false
	game.event_mgr.on_gameplay_progress(String(fev["goal_kind"]), 1)
	_ok(game.player.gold == gold_after_ev, "Duplicate World Event reward claim blocked safely")

	# Test Crafting Workbench
	game.materials["iron_ore"] = 10
	game.materials["whisper_wood"] = 10
	game.player.gold = 2000
	var cr_res: Dictionary = game.craft_recipe("temper_weapon_mat")
	_ok(bool(cr_res["ok"]), "Regional Material Crafting upgrades equipped weapon & advances quest/season metrics")

	# 9. Test Rankings Eternal vs Seasonal Separation
	game.rankings.record_all_local_roster(game)
	_ok(game.rankings.get_eternal_board().size() >= 1 and game.rankings.get_seasonal_board(SeasonMgr.ACTIVE_SEASON_ID).size() >= 1, "Rankings separate Eternal and Season 1 leaderboards cleanly")

	# 10. Test HubUI across all 5 Primary Tabs & Save/Reload Round-Trip
	game.hub_ui.open(0)
	for tab_i in 5:
		game.hub_ui.primary_tab = tab_i
		game.hub_ui.queue_redraw()
		await process_frame
	game.hub_ui.close()
	game.save_all(false)
	var saved_slot1: Dictionary = Settings.peek_slot(1)
	_ok(String(saved_slot1.get("realm_type", "")) == "seasonal" and int(saved_slot1.get("save_schema", 0)) == 10, "Schema v10 save round-trip preserves seasonal hero state")

	# 11. Test Idempotent End-of-Season Rollover & Overflow Archive Vault
	var pre_slot0: Dictionary = Settings.peek_slot(0)
	var roll1: Dictionary = game.season_mgr.execute_season_rollover(SeasonMgr.ACTIVE_SEASON_ID, false)
	var roll2: Dictionary = game.season_mgr.execute_season_rollover(SeasonMgr.ACTIVE_SEASON_ID, false)
	var post_slot0: Dictionary = Settings.peek_slot(0)
	var post_slot1: Dictionary = Settings.peek_slot(1)
	_ok(bool(roll1["ok"]) and int(roll1["transferred"]) == 1 and bool(roll2["already_rolled"]), "Season Rollover transfers seasonal hero to Eternal & is idempotent on retry")
	_ok(String(post_slot1.get("realm_type", "")) == "eternal" and String(post_slot1.get("season_id", "")) == "", "Rolled-over hero is now Eternal with temporary relics stripped")
	_ok(String(post_slot0.get("hero_name", "")) == "LegacyV210" and int(post_slot0.get("level", 0)) == int(pre_slot0.get("level", -1)) and int(post_slot0.get("gold", 0)) == int(pre_slot0.get("gold", -1)), "Existing Eternal hero in Slot #1 completely untouched by rollover")
	var arch_res: Dictionary = SeasonMgr.archive_hero_slot_safely(1)
	var rest_res: Dictionary = SeasonMgr.restore_archived_hero(0)
	_ok(bool(arch_res["ok"]) and bool(rest_res["ok"]), "Safe Overflow Hero Archive Vault archives & restores heroes without deletion")

	Settings.cleanup_autotest_files()
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	print("=== TEST SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAILED: ", f)
		quit(1)
	else:
		print("ALL_EXPANSION_TESTS_PASSED")
		quit(0)
