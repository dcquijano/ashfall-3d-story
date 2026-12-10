class_name EventMgr
extends Node
## Dynamic World Event Manager for Ashfall 3D.
## Supports 12 World Event types with deterministic UTC schedules, live countdowns,
## active map locations, participation validation, and idempotent reward claims.

var game

const EVENT_TYPES: Array = [
	{
		"id": "ashfall_invasion", "name": "Ashen Invasion", "biome_id": "ashen_badlands",
		"min_level": 1, "seasonal_only": false, "featured_priority": 100,
		"duration_sec": 1800, "goal_kind": "kills", "goal_count": 14, "spawn_boss": true,
		"col": Color(1.0, 0.42, 0.14), "weather": "ashfall_storm",
		"desc": "Ashen warbands and Cursed champions pour through awakened caldera shrines. Repel the invasion and slay the Herald!",
		"rewards": {"xp": 480, "gold": 320, "cinders": 45, "shards": 3, "material": "ashen_cinder", "mat_amt": 4},
	},
	{
		"id": "blood_moon_hunt", "name": "Blood Moon Hunt", "biome_id": "crimson_kingdom",
		"min_level": 8, "seasonal_only": false, "featured_priority": 85,
		"duration_sec": 1800, "goal_kind": "elites", "goal_count": 4, "spawn_boss": true,
		"col": Color(0.96, 0.22, 0.28), "weather": "blood_moon",
		"desc": "Beneath the scarlet eclipse, elite vampires and blood knights roam the Crimson Kingdom ramparts.",
		"rewards": {"xp": 560, "gold": 380, "cinders": 35, "material": "crimson_hematite", "mat_amt": 4},
	},
	{
		"id": "demon_invasion", "name": "Demon Invasion", "biome_id": "hell",
		"min_level": 6, "seasonal_only": false, "featured_priority": 80,
		"duration_sec": 1800, "goal_kind": "kills", "goal_count": 16, "spawn_boss": true,
		"col": Color(1.0, 0.34, 0.16), "weather": "ashfall_storm",
		"desc": "Abyssal portals fracture the Hellfire Caldera. Close the breach by purging the demonic vanguard.",
		"rewards": {"xp": 520, "gold": 340, "cinders": 30, "material": "ashen_cinder", "mat_amt": 3},
	},
	{
		"id": "corruption_outbreak", "name": "Corruption Outbreak", "biome_id": "rotting_marshlands",
		"min_level": 6, "seasonal_only": false, "featured_priority": 78,
		"duration_sec": 1800, "goal_kind": "shrines", "goal_count": 2, "spawn_boss": false,
		"col": Color(0.46, 0.94, 0.36), "weather": "heavy_fog",
		"desc": "Toxic spores erupt from sunken shrines across the Rotting Marshlands. Cleanse the shrines before the blight spreads.",
		"rewards": {"xp": 460, "gold": 300, "cinders": 30, "material": "bog_ichor", "mat_amt": 4},
	},
	{
		"id": "treasure_hunt", "name": "Gilded Treasure Hunt", "biome_id": "forgotten_sands",
		"min_level": 3, "seasonal_only": false, "featured_priority": 72,
		"duration_sec": 1800, "goal_kind": "kills", "goal_count": 12, "spawn_boss": false,
		"col": Color(1.0, 0.84, 0.30), "weather": "sandstorm",
		"desc": "Shifting desert winds unearth gilded vaults across the Forgotten Sands. Claim the raiders' hoard!",
		"rewards": {"xp": 380, "gold": 540, "cinders": 25, "material": "sun_glass", "mat_amt": 4},
	},
	{
		"id": "elite_hunt", "name": "Apex Elite Hunt", "biome_id": "frozen_highlands",
		"min_level": 6, "seasonal_only": false, "featured_priority": 75,
		"duration_sec": 1800, "goal_kind": "elites", "goal_count": 4, "spawn_boss": false,
		"col": Color(0.50, 0.88, 1.0), "weather": "blizzard",
		"desc": "Track and eliminate notorious Frostbound Champions stalking the Frozen Highlands passes.",
		"rewards": {"xp": 540, "gold": 360, "cinders": 30, "material": "glacial_shard", "mat_amt": 4},
	},
	{
		"id": "caravan_defense", "name": "Caravan Defense", "biome_id": "forsaken_forest",
		"min_level": 1, "seasonal_only": false, "featured_priority": 70,
		"duration_sec": 1800, "goal_kind": "kills", "goal_count": 12, "spawn_boss": false,
		"col": Color(0.44, 0.86, 0.48), "weather": "rain_storm",
		"desc": "Sanctuary's supply caravan is ambushed near Briarwatch Crossing. Repel the forest raiders!",
		"rewards": {"xp": 340, "gold": 260, "cinders": 20, "material": "whisper_wood", "mat_amt": 4},
	},
	{
		"id": "town_defense", "name": "Sanctuary Town Defense", "biome_id": "crypt",
		"min_level": 1, "seasonal_only": false, "featured_priority": 74,
		"duration_sec": 1800, "goal_kind": "kills", "goal_count": 14, "spawn_boss": false,
		"col": Color(0.92, 0.78, 0.44), "weather": "cloudy",
		"desc": "Undead siege waves press against the outer gates of Sanctuary. Hold the perimeter!",
		"rewards": {"xp": 360, "gold": 280, "cinders": 22, "material": "iron_ore", "mat_amt": 5},
	},
	{
		"id": "shrine_ritual", "name": "Ancient Shrine Ritual", "biome_id": "drowned_coast",
		"min_level": 8, "seasonal_only": false, "featured_priority": 76,
		"duration_sec": 1800, "goal_kind": "shrines", "goal_count": 2, "spawn_boss": false,
		"col": Color(0.32, 0.88, 0.86), "weather": "rain_storm",
		"desc": "Storm-callers awaken drowned tide-shrines along the Saltbreak cliffs. Interrupt their ritual!",
		"rewards": {"xp": 500, "gold": 340, "cinders": 32, "material": "abyssal_pearl", "mat_amt": 4},
	},
	{
		"id": "regional_boss", "name": "Regional Boss Convergence", "biome_id": "forsaken_forest",
		"min_level": 4, "seasonal_only": false, "featured_priority": 82,
		"duration_sec": 1800, "goal_kind": "boss", "goal_count": 1, "spawn_boss": true,
		"col": Color(0.98, 0.64, 0.28), "weather": "heavy_fog",
		"desc": "A powerful regional overlord stirs inside the wildlands. Hunt and vanquish the region's boss.",
		"rewards": {"xp": 620, "gold": 420, "cinders": 40, "material": "whisper_wood", "mat_amt": 5},
	},
	{
		"id": "world_boss_raid", "name": "Colossal World Boss Raid", "biome_id": "obsidian",
		"min_level": 10, "seasonal_only": false, "featured_priority": 90,
		"duration_sec": 1800, "goal_kind": "world_boss", "goal_count": 1, "spawn_boss": true,
		"col": Color(1.0, 0.36, 0.22), "weather": "ashfall_storm",
		"desc": "One of the four Colossal Titans emerges in the Raid Arena. Unite solo or in 4-player Co-Op to topple it!",
		"rewards": {"xp": 980, "gold": 620, "crystals": 1, "cinders": 60},
	},
	{
		"id": "seasonal_rift", "name": "Ashen Curse Rift", "biome_id": "shattered_void",
		"min_level": 10, "seasonal_only": true, "featured_priority": 92,
		"duration_sec": 1800, "goal_kind": "elites", "goal_count": 5, "spawn_boss": true,
		"col": Color(0.82, 0.44, 1.0), "weather": "cosmic_storm",
		"desc": "A Season 1 rift tears into the Shattered Void. Close the rift for Scorched Relic Shards and Cinders.",
		"rewards": {"xp": 740, "gold": 460, "cinders": 65, "shards": 5, "material": "void_dust", "mat_amt": 4},
	},
]

var active_events: Array = [] # Array of active event instance dicts
var joined_event_id: String = "" # Currently joined event instance_id
var joined_progress: int = 0
var joined_goal: int = 0
var joined_completed: bool = false
var _refresh_t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	refresh_schedule()


func _process(delta: float) -> void:
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 5.0
		refresh_schedule()


func refresh_schedule() -> void:
	var now_u: int = int(Time.get_unix_time_from_system())
	var slot_len: int = 1800 # 30-minute deterministic UTC event windows
	var window_id: int = int(now_u / slot_len)
	var window_end: int = (window_id + 1) * slot_len

	active_events.clear()
	# Always guarantee Ashen Invasion is active during Season 1 so Featured Adventure is real & playable!
	var chosen_indices: Array = [0]
	for offset in [1, 2, 3]:
		var idx: int = 1 + posmod(window_id * 3 + offset * 4, EVENT_TYPES.size() - 1)
		if not chosen_indices.has(idx):
			chosen_indices.append(idx)

	for ci in chosen_indices:
		var et: Dictionary = EVENT_TYPES[ci]
		var inst_id: String = "%s_%d" % [et["id"], window_id]
		var b: BiomeDef = Biomes.get_by_id(String(et["biome_id"]))
		active_events.append({
			"instance_id": inst_id,
			"type_id": String(et["id"]),
			"name": String(et["name"]),
			"biome_id": String(et["biome_id"]),
			"biome_idx": b.theme_idx if b != null else 0,
			"biome_name": b.name if b != null else "Unknown",
			"min_level": int(et["min_level"]),
			"seasonal_only": bool(et["seasonal_only"]),
			"featured_priority": int(et["featured_priority"]),
			"goal_kind": String(et["goal_kind"]),
			"goal_count": int(et["goal_count"]),
			"weather": String(et["weather"]),
			"col": et["col"],
			"desc": String(et["desc"]),
			"rewards": et["rewards"],
			"end_unix": window_end,
			"remaining_sec": maxi(0, window_end - now_u),
		})


func get_featured_event() -> Dictionary:
	if active_events.is_empty():
		refresh_schedule()
	var best: Dictionary = active_events[0] if not active_events.is_empty() else {}
	var best_p: int = -1
	for ev in active_events:
		var p: int = int(ev.get("featured_priority", 0))
		if p > best_p:
			best_p = p
			best = ev
	return best


func get_events_for_biome(biome_id: String) -> Array:
	var out: Array = []
	for ev in active_events:
		if String(ev["biome_id"]) == biome_id:
			out.append(ev)
	return out


func format_countdown(ev: Dictionary) -> String:
	var now_u: int = int(Time.get_unix_time_from_system())
	var rem: int = maxi(0, int(ev.get("end_unix", now_u)) - now_u)
	var m: int = rem / 60
	var s: int = rem % 60
	return "%02d:%02d" % [m, s]


func is_event_claimed(instance_id: String) -> bool:
	if game == null:
		return false
	var claimed: Array = game.adventure_state.get("claimed_events", [])
	return claimed.has(instance_id)


func can_join_event(ev: Dictionary) -> Dictionary:
	if game == null or game.player == null:
		return {"ok": false, "reason": "Load a hero first."}
	if bool(ev.get("seasonal_only", false)) and game.realm_type != "seasonal":
		return {"ok": false, "reason": "Requires an active Seasonal Hero."}
	if game.player.level < int(ev.get("min_level", 1)):
		return {"ok": false, "reason": "Requires Hero Level %d+." % int(ev["min_level"])}
	return {"ok": true, "reason": "Eligible"}


func join_event(instance_id: String) -> Dictionary:
	var target: Dictionary = {}
	for ev in active_events:
		if String(ev["instance_id"]) == instance_id:
			target = ev
			break
	if target.is_empty():
		return {"ok": false, "msg": "World event has already ended."}
	var check: Dictionary = can_join_event(target)
	if not bool(check["ok"]):
		return {"ok": false, "msg": String(check["reason"])}

	joined_event_id = instance_id
	joined_progress = 0
	joined_goal = int(target["goal_count"])
	joined_completed = false

	# Launch into the event's real biome (or World Boss Raid Arena)
	if String(target["type_id"]) == "world_boss_raid":
		game.enter_world_boss_raid()
	else:
		var target_floor: int = maxi(game.floor_n, int(target["min_level"]) / 2 + 1)
		game.warp_to_biome(String(target["biome_id"]), target_floor, String(target["weather"]))
	if game.hud != null:
		game.hud.show_banner("WORLD EVENT: %s" % target["name"], String(target["desc"]))
	if game.net != null and game.net.is_host() and game.net.has_method("broadcast_event_sync"):
		game.net.broadcast_event_sync(joined_event_id, "active", joined_progress, joined_goal)
	return {"ok": true, "msg": "Joined %s in %s!" % [target["name"], target["biome_name"]]}


func get_joined_event() -> Dictionary:
	if joined_event_id == "":
		return {}
	for ev in active_events:
		if String(ev["instance_id"]) == joined_event_id:
			return ev
	return {}


func on_gameplay_progress(kind: String, amt: int = 1) -> void:
	if joined_event_id == "" or joined_completed:
		return
	var ev: Dictionary = get_joined_event()
	if ev.is_empty():
		return
	if String(ev["goal_kind"]) != kind:
		return
	joined_progress = mini(joined_goal, joined_progress + amt)
	if game != null and game.net != null and game.net.is_host() and game.net.has_method("broadcast_event_sync"):
		game.net.broadcast_event_sync(joined_event_id, "completed" if joined_progress >= joined_goal else "active", joined_progress, joined_goal)
	if joined_progress >= joined_goal:
		_complete_joined_event(ev)


func _complete_joined_event(ev: Dictionary) -> void:
	joined_completed = true
	var inst_id: String = String(ev["instance_id"])
	if game == null or game.player == null:
		return
	# Idempotent claim ledger prevents double-claiming on reconnect/restart!
	var claimed: Array = game.adventure_state.get("claimed_events", [])
	if claimed.has(inst_id):
		if game.hud != null:
			game.hud.log_msg("Event %s completed (reward already claimed this window)." % ev["name"], Color(0.82, 0.80, 0.72))
		return
	claimed.append(inst_id)
	if claimed.size() > 80:
		claimed = claimed.slice(claimed.size() - 80)
	game.adventure_state["claimed_events"] = claimed

	var rw: Dictionary = ev.get("rewards", {})
	if int(rw.get("xp", 0)) > 0:
		game.player.add_xp(float(rw["xp"]))
	if int(rw.get("gold", 0)) > 0:
		game.player.gold += int(rw["gold"])
	if int(rw.get("crystals", 0)) > 0:
		game.player.crystals += int(rw["crystals"])
	if int(rw.get("cinders", 0)) > 0 and game.season_mgr != null:
		game.season_mgr.add_seasonal_currency("ashen_cinders", int(rw["cinders"]))
	if int(rw.get("shards", 0)) > 0 and game.season_mgr != null:
		game.season_mgr.add_seasonal_currency("scorched_shards", int(rw["shards"]))
	var mid: String = String(rw.get("material", ""))
	if mid != "" and int(rw.get("mat_amt", 0)) > 0:
		game.materials[mid] = int(game.materials.get(mid, 0)) + int(rw["mat_amt"])
	# Also drop a real randomized loot cache respecting strict 1.0% Legendary rate!
	var loot_it: Dictionary = Items.generate(game.area_level + 1, 0.8)
	game.player.add_item(loot_it)

	if game.season_mgr != null:
		game.season_mgr.record_metric("events_done", 1)
	if game.quest_mgr != null:
		game.quest_mgr.on_event_completed(String(ev["biome_id"]))
	if game.hud != null:
		game.hud.show_banner("WORLD EVENT VICTORY!", "%s cleared! Rewards & %s claimed." % [ev["name"], loot_it["name"]])
	if game.sfx != null:
		game.sfx.play("levelup")
	game.save_all(false)


func apply_network_event_sync(inst_id: String, phase: String, prog: int, goal: int) -> void:
	joined_event_id = inst_id
	joined_progress = prog
	joined_goal = maxi(1, goal)
	if phase == "completed" and not joined_completed:
		var ev: Dictionary = get_joined_event()
		if not ev.is_empty():
			_complete_joined_event(ev)
