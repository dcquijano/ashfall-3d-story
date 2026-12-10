class_name QuestMgr
extends Node
## Centralized, Data-Driven Quest System for Ashfall 3D.
## Supports Main Campaign (14 Acts), Side, Regional, NPC Bounty, Class, Seasonal, and Endgame quests.
## All objective progress updates strictly from real gameplay events with duplicate-reward protection.

var game

var definitions: Dictionary = {} # quest_id -> Dictionary
var def_order: Array = [] # Stable ordered list of quest IDs
var states: Dictionary = {} # quest_id -> {state, progress: Dictionary, claimed: bool}
var tracked_quest_id: String = "mq_act_1"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_definitions()


func _add_def(d: Dictionary) -> void:
	var qid: String = String(d["id"])
	definitions[qid] = d
	if not def_order.has(qid):
		def_order.append(qid)


func _build_definitions() -> void:
	definitions.clear()
	def_order.clear()
	Biomes.ensure_loaded()

	# 1. All 14 Canonical Main Campaign Act Quests (preserving Story.ACTS canon)
	for i in Story.ACTS.size():
		var act_n: int = i + 1
		var act_d: Dictionary = Story.ACTS[i]
		var th: Dictionary = Data.THEMES[i]
		var qid: String = "mq_act_%d" % act_n
		var prev_q: Array = [] if act_n == 1 else ["mq_act_%d" % (act_n - 1)]
		_add_def({
			"id": qid,
			"category": "main",
			"act_id": act_n,
			"biome_id": String(th["id"]),
			"biome_idx": i,
			"prereq": prev_q,
			"title": "%s: %s" % [act_d["act"], act_d["title"]],
			"giver": String(act_d["intro_speaker"]),
			"giver_role": "rowan",
			"summary": String(act_d["intro_text"]),
			"outro": String(act_d["outro_text"]),
			"rec_level": 1 + i * 2,
			"realm_req": "any", # any | seasonal | eternal
			"season_req": "",
			"repeatable": false,
			"objectives": [
				{"id": "shrines", "type": "interact_shrine", "biome_id": String(th["id"]), "label": "%s %s" % [act_d["shrine_verb"], act_d["shrine_name"]], "goal": int(act_d["shrine_count"])},
				{"id": "boss", "type": "defeat_boss", "biome_id": String(th["id"]), "boss_name": String(th["boss"]), "label": String(act_d["boss_goal"]), "goal": 1},
			],
			"rewards": {"xp": 180 + act_n * 95, "gold": 120 + act_n * 65, "crystals": 1 if act_n % 3 == 0 else 0, "material": Biomes.get_by_theme_idx(i).resources[0], "mat_amt": 3},
		})

	# 2. Season 1: The Ashen Curse Questline (4-part Seasonal Narrative -> Vaelkor)
	_add_def({
		"id": "sq_s1_awakening",
		"category": "seasonal",
		"act_id": 0,
		"biome_id": "ashen_badlands",
		"biome_idx": 17,
		"prereq": [],
		"title": "Season 1: Whispers in the Ash",
		"giver": "Elder Rowan",
		"giver_role": "rowan",
		"summary": "An unnatural ash storm blankets the eastern border. Travel to the Ashen Badlands, investigate the corruption zone, and slay Cursed foes.",
		"outro": "These cinders carry the mark of Vaelkor, a sovereign entombed long before the Abbey fell.",
		"rec_level": 1,
		"realm_req": "seasonal",
		"season_req": SeasonMgr.ACTIVE_SEASON_ID,
		"repeatable": false,
		"objectives": [
			{"id": "enter", "type": "explore_biome", "biome_id": "ashen_badlands", "label": "Enter the Ashen Badlands", "goal": 1},
			{"id": "cursed", "type": "defeat_cursed", "biome_id": "", "label": "Slay Cursed Monsters", "goal": 6},
		],
		"rewards": {"xp": 320, "gold": 180, "cinders": 35, "shards": 3, "material": "ashen_cinder", "mat_amt": 4},
	})
	_add_def({
		"id": "sq_s1_relics",
		"category": "seasonal",
		"act_id": 0,
		"biome_id": "ashen_badlands",
		"biome_idx": 17,
		"prereq": ["sq_s1_awakening"],
		"title": "Season 1: Relics of the Caldera",
		"giver": "Mystic Lyra",
		"giver_role": "lyra",
		"summary": "Harness the Ashen Curse before it consumes Sanctuary. Activate ancient shrines and empower an Ashen Relic inside the Season Dashboard.",
		"outro": "Your Ashen Relic pulses in resonance with the storm. You are ready to break Vaelkor's vanguard.",
		"rec_level": 5,
		"realm_req": "seasonal",
		"season_req": SeasonMgr.ACTIVE_SEASON_ID,
		"repeatable": false,
		"objectives": [
			{"id": "shrines", "type": "interact_shrine", "biome_id": "", "label": "Activate Ancient Shrines", "goal": 2},
			{"id": "elites", "type": "defeat_elites", "biome_id": "", "label": "Defeat Elite Champions", "goal": 4},
		],
		"rewards": {"xp": 540, "gold": 280, "cinders": 55, "shards": 5, "material": "scorched_shard", "mat_amt": 4},
	})
	_add_def({
		"id": "sq_s1_invasion",
		"category": "seasonal",
		"act_id": 0,
		"biome_id": "ashen_badlands",
		"biome_idx": 17,
		"prereq": ["sq_s1_relics"],
		"title": "Season 1: Breaking the Ashfall",
		"giver": "Quartermaster Torin",
		"giver_role": "torin",
		"summary": "Ashen warbands are assaulting the borderlands. Join a Dynamic World Event and defeat the Herald Pyre-Lord or Event Champion.",
		"outro": "The ash barrier above the caldera has fractured. Vaelkor's throne lies exposed!",
		"rec_level": 10,
		"realm_req": "seasonal",
		"season_req": SeasonMgr.ACTIVE_SEASON_ID,
		"repeatable": false,
		"objectives": [
			{"id": "ev", "type": "complete_event", "biome_id": "", "label": "Complete a Dynamic World Event", "goal": 1},
			{"id": "cursed", "type": "defeat_cursed", "biome_id": "", "label": "Purge Cursed Invaders", "goal": 12},
		],
		"rewards": {"xp": 880, "gold": 420, "cinders": 85, "shards": 8, "material": "ashen_cinder", "mat_amt": 6},
	})
	_add_def({
		"id": "sq_s1_vaelkor",
		"category": "seasonal",
		"act_id": 0,
		"biome_id": "ashen_badlands",
		"biome_idx": 17,
		"prereq": ["sq_s1_invasion"],
		"title": "Season 1 Finale: Vaelkor, the Ashen Sovereign",
		"giver": "Elder Rowan",
		"giver_role": "rowan",
		"summary": "Confront Vaelkor, the Ashen Sovereign, in his caldera arena and extinguish the Ashen Curse threatening all realms.",
		"outro": "Vaelkor's ember crown shatters! The skies of Ashfall clear, and your legend is etched into Season 1 history.",
		"rec_level": 14,
		"realm_req": "seasonal",
		"season_req": SeasonMgr.ACTIVE_SEASON_ID,
		"repeatable": false,
		"objectives": [
			{"id": "vaelkor", "type": "defeat_vaelkor", "biome_id": "ashen_badlands", "label": "Defeat Vaelkor, the Ashen Sovereign", "goal": 1},
		],
		"rewards": {"xp": 1800, "gold": 900, "crystals": 2, "cinders": 150, "title": "Vanquisher of Vaelkor", "material": "sovereign_ember", "mat_amt": 3},
	})

	# 3. 8 Regional Side Quests (one per new expanded biome)
	var side_specs: Array = [
		{"bid": "forsaken_forest", "giver": "Mayor Aldric", "role": "mayor", "title": "Timber of the Forsaken Wood", "kills": 12, "boss": 1, "sum": "Clear hollow stalkers choking the Forsaken Forest bridge and slay Galdreth, the Hollow Stag."},
		{"bid": "forgotten_sands", "giver": "Mystic Lyra", "role": "lyra", "title": "Mirage of the Sunken Oasis", "kills": 14, "boss": 1, "sum": "Recover solar relics buried in the Forgotten Sands and shatter Khepri-Ra's guard."},
		{"bid": "frozen_highlands", "giver": "Blacksmith Varek", "role": "varek", "title": "Rime Steel of Frostgate", "kills": 15, "boss": 1, "sum": "Brave the Frozen Highlands blizzards and claim glacial ore from Hrothgar's keep."},
		{"bid": "rotting_marshlands", "giver": "Alchemist Seraphina", "role": "seraphina", "title": "Antidote of the Mire", "kills": 15, "boss": 1, "sum": "Harvest mire ichor in the Rotting Marshlands and end Vespera's plague ritual."},
		{"bid": "drowned_coast", "giver": "Captain Garrick", "role": "garrick", "title": "Beacon of Saltbreak", "kills": 16, "boss": 1, "sum": "Reclaim the ruined Drowned Coast lighthouse from Captain Vaelen's phantom fleet."},
		{"bid": "ashen_badlands", "giver": "Quartermaster Torin", "role": "torin", "title": "Holding Cinderfall Watch", "kills": 16, "boss": 1, "sum": "Drive back the ember warbands across the Ashen Badlands and defeat Pyre-Lord Malvok."},
		{"bid": "crimson_kingdom", "giver": "Sister Isolde", "role": "isolde", "title": "Vespers of the Scarlet Keep", "kills": 18, "boss": 1, "sum": "Purify the blood-lit courtyards of the Crimson Kingdom and cast down Archduke Cassian."},
		{"bid": "shattered_void", "giver": "Mystic Lyra", "role": "lyra", "title": "Anchoring the Fractured Sky", "kills": 20, "boss": 1, "sum": "Stabilize the Shattered Void monoliths and defeat Zel'vath, the Rift Sovereign."},
	]
	for sp in side_specs:
		var b: BiomeDef = Biomes.get_by_id(String(sp["bid"]))
		if b == null:
			continue
		_add_def({
			"id": "reg_%s" % b.id,
			"category": "regional",
			"act_id": 0,
			"biome_id": b.id,
			"biome_idx": b.theme_idx,
			"prereq": [],
			"title": String(sp["title"]),
			"giver": String(sp["giver"]),
			"giver_role": String(sp["role"]),
			"summary": String(sp["sum"]),
			"outro": "The region of %s stands safer thanks to your courage." % b.name,
			"rec_level": b.min_level,
			"realm_req": "any",
			"season_req": "",
			"repeatable": false,
			"objectives": [
				{"id": "visit", "type": "explore_biome", "biome_id": b.id, "label": "Explore %s" % b.name, "goal": 1},
				{"id": "kills", "type": "defeat_enemies", "biome_id": b.id, "label": "Defeat Monsters in %s" % b.name, "goal": int(sp["kills"])},
				{"id": "boss", "type": "defeat_boss", "biome_id": b.id, "label": "Defeat %s" % String(b.regional_boss.get("name", "Regional Boss")), "goal": int(sp["boss"])},
			],
			"rewards": {"xp": 280 + b.min_level * 35, "gold": 180 + b.min_level * 22, "material": b.resources[0], "mat_amt": 5},
		})

	# 4. 12 Class Mastery Quests (one for every playable class)
	for cid in Data.CLASS_ORDER:
		var cd: Dictionary = Data.CLASSES[cid]
		_add_def({
			"id": "cls_%s" % cid,
			"category": "class",
			"act_id": 0,
			"biome_id": "forsaken_forest",
			"biome_idx": 14,
			"prereq": [],
			"cls_req": cid,
			"title": "Path of the %s" % cd["name"],
			"giver": "Quartermaster Torin",
			"giver_role": "torin",
			"summary": "Prove your mastery of %s (%s). Slay foes, conquer Elites, and temper your battle craft." % [cd["name"], cd["res_name"]],
			"outro": "You have mastered the ancient discipline of the %s!" % cd["name"],
			"rec_level": 4,
			"realm_req": "any",
			"season_req": "",
			"repeatable": false,
			"objectives": [
				{"id": "kills", "type": "defeat_enemies", "biome_id": "", "label": "Defeat Enemies as %s" % cd["name"], "goal": 25},
				{"id": "elites", "type": "defeat_elites", "biome_id": "", "label": "Slay Elite Champions", "goal": 3},
				{"id": "craft", "type": "craft", "biome_id": "", "label": "Craft or Upgrade Equipment", "goal": 1},
			],
			"rewards": {"xp": 460, "gold": 300, "crystals": 1, "title": "Master %s" % cd["name"]},
		})

	# 5. Repeatable NPC Bounty & Endgame Quests
	_add_def({
		"id": "bounty_sanctuary_patrol",
		"category": "bounty",
		"act_id": 0,
		"biome_id": "forsaken_forest",
		"biome_idx": 14,
		"prereq": [],
		"title": "Bounty: Sanctuary Border Purge",
		"giver": "Quartermaster Torin",
		"giver_role": "torin",
		"summary": "Cull roaming monsters and elites across any explored realm to secure Sanctuary's trade caravans.",
		"outro": "Sanctuary's roads are clear — collect your bounty coin.",
		"rec_level": 2,
		"realm_req": "any",
		"season_req": "",
		"repeatable": true,
		"objectives": [
			{"id": "kills", "type": "defeat_enemies", "biome_id": "", "label": "Slay Monsters", "goal": 18},
			{"id": "elites", "type": "defeat_elites", "biome_id": "", "label": "Defeat Elites", "goal": 2},
		],
		"rewards": {"xp": 260, "gold": 220, "material": "iron_ore", "mat_amt": 3},
	})
	_add_def({
		"id": "bounty_world_event",
		"category": "bounty",
		"act_id": 0,
		"biome_id": "ashen_badlands",
		"biome_idx": 17,
		"prereq": [],
		"title": "Bounty: Crisis Responder",
		"giver": "Captain Garrick",
		"giver_role": "garrick",
		"summary": "Respond to an active Dynamic World Event anywhere on the Atlas and survive to victory.",
		"outro": "Your swift intervention saved an entire outpost!",
		"rec_level": 5,
		"realm_req": "any",
		"season_req": "",
		"repeatable": true,
		"objectives": [
			{"id": "ev", "type": "complete_event", "biome_id": "", "label": "Complete Dynamic World Event", "goal": 1},
		],
		"rewards": {"xp": 420, "gold": 320, "cinders": 25},
	})
	_add_def({
		"id": "endgame_titans",
		"category": "endgame",
		"act_id": 0,
		"biome_id": "obsidian",
		"biome_idx": 10,
		"prereq": [],
		"title": "Endgame: Bane of the Colossal Titans",
		"giver": "Elder Rowan",
		"giver_role": "rowan",
		"summary": "Enter the Colossal World Boss Arena ([W]) and vanquish the roaming Titans threatening Ashfall.",
		"outro": "The colossal Titans tremble at your approach!",
		"rec_level": 12,
		"realm_req": "any",
		"season_req": "",
		"repeatable": true,
		"objectives": [
			{"id": "wb", "type": "defeat_world_boss", "biome_id": "", "label": "Defeat a World Boss Titan", "goal": 1},
		],
		"rewards": {"xp": 950, "gold": 580, "crystals": 1},
	})
	_add_def({
		"id": "endgame_abyss",
		"category": "endgame",
		"act_id": 0,
		"biome_id": "shattered_void",
		"biome_idx": 20,
		"prereq": [],
		"title": "Endgame: Into the Endless Abyss",
		"giver": "Mystic Lyra",
		"giver_role": "lyra",
		"summary": "Descend into Nightmare & Endless Abyss floors (Floor 15+) and shatter high-tier bosses.",
		"outro": "You have proven yourself against the deepest horrors of the Abyss.",
		"rec_level": 18,
		"realm_req": "any",
		"season_req": "",
		"repeatable": true,
		"objectives": [
			{"id": "boss", "type": "defeat_boss", "biome_id": "", "label": "Slay a Boss in Endless Abyss / Nightmare", "goal": 1},
			{"id": "elites", "type": "defeat_elites", "biome_id": "", "label": "Slay High-Tier Elites", "goal": 5},
		],
		"rewards": {"xp": 1200, "gold": 720, "crystals": 1, "material": "void_dust", "mat_amt": 4},
	})


func reset_for_new_hero(realm_type: String, season_id: String, completed_acts: Array = [], cls_id: String = "") -> void:
	states.clear()
	_sync_unlocks(completed_acts, realm_type, season_id, cls_id)
	# Auto-accept Act I (or Season 1 opener if seasonal + campaign skipped)
	if realm_type == "seasonal" and game != null and game.campaign_skipped:
		accept_quest("sq_s1_awakening", false)
		tracked_quest_id = "sq_s1_awakening"
	else:
		var next_act_q: String = _first_uncompleted_main_quest(completed_acts)
		if next_act_q != "":
			accept_quest(next_act_q, false)
			tracked_quest_id = next_act_q
		if realm_type == "seasonal":
			accept_quest("sq_s1_awakening", false)


func load_state(saved: Dictionary, completed_acts: Array, realm_type: String, season_id: String) -> void:
	states.clear()
	var saved_entries: Dictionary = saved.get("entries", {}) if saved.get("entries") is Dictionary else {}
	for qid in saved_entries.keys():
		if definitions.has(qid) and saved_entries[qid] is Dictionary:
			states[qid] = saved_entries[qid].duplicate(true)
	tracked_quest_id = String(saved.get("tracked", ""))
	var cls_id: String = game.player.cls_id if (game != null and game.player != null) else ""
	_sync_unlocks(completed_acts, realm_type, season_id, cls_id)
	if tracked_quest_id == "" or not definitions.has(tracked_quest_id):
		tracked_quest_id = _first_active_quest()
	if tracked_quest_id == "":
		var fq: String = _first_uncompleted_main_quest(completed_acts)
		if fq != "":
			accept_quest(fq, false)
			tracked_quest_id = fq


func serialize_state() -> Dictionary:
	return {
		"tracked": tracked_quest_id,
		"entries": states.duplicate(true),
	}


func _sync_unlocks(completed_acts: Array, realm_type: String, season_id: String, cls_id: String = "") -> void:
	# Migrate already-completed campaign acts from v2.1.0 saves cleanly to "rewarded" so no duplicate rewards!
	for act_n in completed_acts:
		var mq: String = "mq_act_%d" % int(act_n)
		if definitions.has(mq):
			var cur: Dictionary = states.get(mq, {})
			if String(cur.get("state", "")) != "rewarded":
				var prog: Dictionary = {}
				for ob in definitions[mq]["objectives"]:
					prog[String(ob["id"])] = int(ob["goal"])
				states[mq] = {"state": "rewarded", "progress": prog, "claimed": true}

	# Unlock eligible quests whose prerequisites and realm/class rules match
	for qid in def_order:
		var d: Dictionary = definitions[qid]
		var st: Dictionary = states.get(qid, {"state": "locked", "progress": {}, "claimed": false})
		var cur_s: String = String(st.get("state", "locked"))
		if cur_s in ["accepted", "in_progress", "completed", "rewarded"]:
			states[qid] = st
			continue
		if not _is_eligible(d, realm_type, season_id, cls_id):
			st["state"] = "locked"
			states[qid] = st
			continue
		var prereqs_ok: bool = true
		for pq in d.get("prereq", []):
			var pst: String = String(states.get(pq, {}).get("state", "locked"))
			if pst != "rewarded" and pst != "completed":
				prereqs_ok = false
				break
		st["state"] = "available" if prereqs_ok else "locked"
		states[qid] = st


func _is_eligible(d: Dictionary, realm_type: String, season_id: String, cls_id: String) -> bool:
	var rreq: String = String(d.get("realm_req", "any"))
	if rreq == "seasonal" and realm_type != "seasonal":
		return false
	if rreq == "eternal" and realm_type != "eternal":
		return false
	var sreq: String = String(d.get("season_req", ""))
	if sreq != "" and season_id != sreq:
		return false
	var creq: String = String(d.get("cls_req", ""))
	if creq != "" and cls_id != "" and creq != cls_id:
		return false
	return true


func _first_uncompleted_main_quest(completed_acts: Array) -> String:
	for i in range(1, Story.ACTS.size() + 1):
		if not completed_acts.has(i):
			return "mq_act_%d" % i
	return ""


func _first_active_quest() -> String:
	for qid in def_order:
		var s: String = get_state(qid)
		if s in ["accepted", "in_progress", "completed"]:
			return qid
	return ""


func get_state(qid: String) -> String:
	return String(states.get(qid, {}).get("state", "locked"))


func get_progress(qid: String, obj_id: String) -> int:
	return int(states.get(qid, {}).get("progress", {}).get(obj_id, 0))


func get_tracked_def() -> Dictionary:
	if tracked_quest_id != "" and definitions.has(tracked_quest_id):
		return definitions[tracked_quest_id]
	var fa: String = _first_active_quest()
	if fa != "":
		tracked_quest_id = fa
		return definitions[fa]
	return definitions.get("mq_act_1", {})


func list_by_category(cat: String = "all") -> Array:
	var out: Array = []
	for qid in def_order:
		var d: Dictionary = definitions[qid]
		if cat != "all" and String(d["category"]) != cat:
			continue
		if cat == "class" and game != null and game.player != null:
			if String(d.get("cls_req", "")) != game.player.cls_id:
				continue
		out.append(d)
	return out


func accept_quest(qid: String, notify: bool = true) -> bool:
	if not definitions.has(qid):
		return false
	var d: Dictionary = definitions[qid]
	var st: Dictionary = states.get(qid, {"state": "available", "progress": {}, "claimed": false})
	var cur: String = String(st.get("state", "locked"))
	if cur in ["accepted", "in_progress", "completed"]:
		tracked_quest_id = qid
		return true
	if cur == "rewarded" and not bool(d.get("repeatable", false)):
		return false
	if cur == "locked":
		return false
	var prog: Dictionary = {}
	for ob in d["objectives"]:
		prog[String(ob["id"])] = 0
	st["state"] = "accepted"
	st["progress"] = prog
	st["claimed"] = false
	states[qid] = st
	tracked_quest_id = qid
	if notify and game != null and game.hud != null:
		game.hud.log_msg("Quest Accepted: %s" % d["title"], Color(0.96, 0.84, 0.44))
		game.request_autosave()
	return true


func abandon_quest(qid: String) -> bool:
	if not definitions.has(qid):
		return false
	var d: Dictionary = definitions[qid]
	if String(d["category"]) == "main":
		return false # Main campaign quests cannot be abandoned to prevent softlocks
	var st: Dictionary = states.get(qid, {})
	if String(st.get("state", "")) in ["accepted", "in_progress"]:
		st["state"] = "available"
		st["progress"] = {}
		states[qid] = st
		if tracked_quest_id == qid:
			tracked_quest_id = _first_active_quest()
		if game != null:
			game.request_autosave()
		return true
	return false


func claim_reward(qid: String) -> Dictionary:
	if game == null or game.player == null or not definitions.has(qid):
		return {"ok": false, "msg": "Cannot claim quest."}
	var d: Dictionary = definitions[qid]
	var st: Dictionary = states.get(qid, {})
	if String(st.get("state", "")) != "completed" or bool(st.get("claimed", false)):
		return {"ok": false, "msg": "Quest is not ready to claim or already rewarded."}
	st["claimed"] = true
	st["state"] = "rewarded"
	states[qid] = st

	var rw: Dictionary = d.get("rewards", {})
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
	var mat_id: String = String(rw.get("material", ""))
	if mat_id != "" and int(rw.get("mat_amt", 0)) > 0:
		game.materials[mat_id] = int(game.materials.get(mat_id, 0)) + int(rw["mat_amt"])
	var t_str: String = String(rw.get("title", ""))
	if t_str != "" and not game.unlocked_titles.has(t_str):
		game.unlocked_titles.append(t_str)

	# Unlock dependent next quest / Act cleanly
	_sync_unlocks(game.completed_acts, game.realm_type, game.active_season_id, game.player.cls_id)
	# Auto-advance tracked quest to next main/seasonal chapter if available
	if String(d["category"]) == "main":
		var next_q: String = "mq_act_%d" % (int(d["act_id"]) + 1)
		if definitions.has(next_q) and get_state(next_q) == "available":
			accept_quest(next_q, false)
	elif String(d["category"]) == "seasonal":
		for nqid in def_order:
			var nd: Dictionary = definitions[nqid]
			if String(nd["category"]) == "seasonal" and get_state(nqid) == "available":
				accept_quest(nqid, false)
				break
	elif bool(d.get("repeatable", false)):
		st["state"] = "available"
		st["claimed"] = false
		st["progress"] = {}
		states[qid] = st

	if game.hud != null:
		game.hud.show_banner("Quest Completed!", String(d["title"]))
	if game.sfx != null:
		game.sfx.play("levelup")
	game.save_all(false)
	return {"ok": true, "msg": "Claimed rewards for %s!" % d["title"]}


# ---- Live Gameplay Event Hooks (Zero Dummy Counters) ----

func on_biome_entered(biome_id: String) -> void:
	_advance_objectives("explore_biome", biome_id, 1)


func on_npc_talked(role: String) -> void:
	_advance_objectives("talk_npc", role, 1)


func on_shrine_activated(biome_id: String) -> void:
	_advance_objectives("interact_shrine", biome_id, 1)


func on_item_crafted() -> void:
	_advance_objectives("craft", "", 1)


func on_event_completed(biome_id: String) -> void:
	_advance_objectives("complete_event", biome_id, 1)


func on_enemy_killed(e, biome_id: String) -> void:
	if e == null or e.is_prop:
		return
	_advance_objectives("defeat_enemies", biome_id, 1)
	if e.is_elite:
		_advance_objectives("defeat_elites", biome_id, 1)
	if e.get("is_cursed") == true:
		_advance_objectives("defeat_cursed", biome_id, 1)
	if e.get("is_vaelkor") == true:
		_advance_objectives("defeat_vaelkor", biome_id, 1)
	if e.is_world_boss:
		_advance_objectives("defeat_world_boss", biome_id, 1)
	if e.is_boss and not e.is_world_boss:
		_advance_objectives("defeat_boss", biome_id, 1)


func _advance_objectives(obj_type: String, context_id: String, amt: int) -> void:
	var changed: bool = false
	for qid in def_order:
		var st: Dictionary = states.get(qid, {})
		var sname: String = String(st.get("state", "locked"))
		if sname != "accepted" and sname != "in_progress":
			continue
		var d: Dictionary = definitions[qid]
		var prog: Dictionary = st.get("progress", {})
		var all_done: bool = true
		var hit_this: bool = false
		for ob in d["objectives"]:
			var oid: String = String(ob["id"])
			var goal: int = int(ob["goal"])
			var cur_v: int = int(prog.get(oid, 0))
			if String(ob["type"]) == obj_type and cur_v < goal:
				var req_b: String = String(ob.get("biome_id", ""))
				if req_b == "" or req_b == context_id:
					cur_v = mini(goal, cur_v + amt)
					prog[oid] = cur_v
					hit_this = true
					changed = true
			if cur_v < goal:
				all_done = false
		if hit_this:
			st["progress"] = prog
			st["state"] = "completed" if all_done else "in_progress"
			states[qid] = st
			if all_done and game != null and game.hud != null:
				game.hud.log_msg("Quest Ready to Claim: %s" % d["title"], Color(0.42, 1.0, 0.64))
			if game != null and game.net != null and game.net.is_host() and game.net.has_method("broadcast_quest_sync"):
				game.net.broadcast_quest_sync(qid, String(st["state"]), prog)
	if changed and game != null:
		game.request_autosave()


func apply_network_quest_sync(qid: String, qstate: String, prog: Dictionary) -> void:
	if not definitions.has(qid):
		return
	var st: Dictionary = states.get(qid, {})
	if String(st.get("state", "")) in ["accepted", "in_progress"]:
		st["progress"] = prog.duplicate(true)
		if qstate in ["in_progress", "completed"]:
			st["state"] = qstate
		states[qid] = st
