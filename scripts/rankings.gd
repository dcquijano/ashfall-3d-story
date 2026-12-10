class_name Rankings
extends Node
## Real-Time Auto-Ranking Engine & GitHub Live Leaderboard Synchronizer.
## - Automatically computes Power Score, PvP Deathmatch Elo, and Rank Tiers for all heroes.
## - Persists merged rankings locally in user://rankings_cache.json (patch-safe).
## - Syncs live with connected Multiplayer peers AND pulls/pushes real-time rankings to GitHub!

const CACHE_PATH: String = "user://rankings_cache.json"
const SEED_PATH: String = "res://rankings/leaderboard.json"
## Public Cloudflare Worker Relay URL (contains NO secrets — holds GITHUB_TOKEN server-side).
## After running `npx wrangler deploy` inside relay/cloudflare-worker, paste your
## `https://ashfall-rankings-relay.<subdomain>.workers.dev` URL here so all players sync automatically.
const BUILTIN_RELAY_URL: String = "https://ashfall-rankings-relay.ashfall-3d.workers.dev"
const MAX_ENTRIES: int = 100
const MIN_PUSH_INTERVAL: float = 15.0
const AUTO_FETCH_INTERVAL: float = 30.0
const HTTP_TIMEOUT: float = 10.0

var game
var entries: Dictionary = {} # hero_id -> Dictionary
var sync_status: String = "Local Auto-Rankings Active"
var sync_color: Color = Color(0.62, 0.88, 1.0)
var last_sync_utc: String = ""

var _fetch_http: HTTPRequest
var _push_http: HTTPRequest
var _fetch_busy: bool = false
var _push_busy: bool = false
var _push_dirty: bool = false
var _pending_push_entry: Dictionary = {}
var _pending_push_batch: Array = []
var _push_cd: float = 0.0
var _auto_fetch_t: float = 4.0


func _ready() -> void:
	name = "Rankings"
	_fetch_http = HTTPRequest.new()
	_fetch_http.timeout = HTTP_TIMEOUT
	_fetch_http.use_threads = true
	_fetch_http.request_completed.connect(_on_fetch_completed)
	add_child(_fetch_http)

	_push_http = HTTPRequest.new()
	_push_http.timeout = HTTP_TIMEOUT
	_push_http.use_threads = true
	_push_http.request_completed.connect(_on_push_completed)
	add_child(_push_http)

	_load_cache()
	record_all_local_roster(null)


static func _cache_path() -> String:
	return "user://autotest_rankings.json" if Settings.test_mode else CACHE_PATH


static func normalize_github_repo(repo_raw: String) -> String:
	var r: String = repo_raw.strip_edges()
	for pfx in ["https://github.com/", "http://github.com/", "github.com/"]:
		if r.to_lower().begins_with(pfx):
			r = r.substr(pfx.length())
	if r.to_lower().ends_with(".git"):
		r = r.substr(0, r.length() - 4)
	r = r.trim_suffix("/")
	var parts: PackedStringArray = r.split("/", false)
	if parts.size() >= 2:
		return parts[0] + "/" + parts[1]
	return r


static func is_valid_github_repo(repo: String) -> bool:
	var r: String = normalize_github_repo(repo)
	var parts: PackedStringArray = r.split("/")
	if parts.size() != 2:
		return false
	var rx := RegEx.new()
	rx.compile("^[A-Za-z0-9_.-]{1,100}$")
	return rx.search(parts[0]) != null and rx.search(parts[1]) != null


static func is_valid_relay_url(url_s: String) -> bool:
	var u: String = url_s.strip_edges()
	if not u.begins_with("https://") or u.length() > 300:
		return false
	var low: String = u.to_lower()
	if low.contains("://github.com") or low.contains("://raw.githubusercontent.com") or low.ends_with(".git"):
		return false
	if low.contains("169.254.") or low.contains("127.0.0.1") or low.contains("localhost") or low.contains("0.0.0.0") or low.contains("[::1]"):
		return false
	return true


static func _diff_mult(diff_id: String) -> float:
	match diff_id:
		"easy": return 0.85
		"hard": return 1.18
		"hell": return 1.40
		"nightmare": return 1.70
		_: return 1.0


static func compute_score(e: Dictionary) -> int:
	var lv: int = clampi(int(e.get("level", 1)), 1, 200)
	var fl: int = clampi(int(e.get("highest_floor", 1)), 1, 999)
	var acts: int = clampi(int(e.get("acts_cleared", 0)), 0, 50)
	var wb: int = clampi(int(e.get("world_boss_kills", 0)), 0, 99999)
	var kls: int = clampi(int(e.get("kills", 0)), 0, 50000)
	var dw: int = clampi(int(e.get("duel_wins", 0)), 0, 99999)
	var elo: int = clampi(int(e.get("elo", 1000)), 100, 4000)
	var streak: int = clampi(int(e.get("duel_best_streak", 0)), 0, 999)
	var d_mult: float = _diff_mult(String(e.get("difficulty", "normal")))
	var pve_base: float = float(lv * 120 + fl * 95 + acts * 260 + wb * 420 + kls * 2)
	var pvp_bonus: int = dw * 180 + maxi(0, elo - 1000) * 3 + streak * 45
	return maxi(0, int(roundf(pve_base * d_mult)) + pvp_bonus)


static func rank_tier(score: int, elo: int = 1000) -> Dictionary:
	if score >= 18000 or elo >= 1650:
		return {"name": "Ashfall Legend", "short": "LEGEND", "color": Color(1.0, 0.56, 0.14)}
	if score >= 11000 or elo >= 1450:
		return {"name": "Immortal", "short": "IMMORTAL", "color": Color(1.0, 0.28, 0.32)}
	if score >= 6500 or elo >= 1300:
		return {"name": "Diamond", "short": "DIAMOND", "color": Color(0.42, 0.94, 1.0)}
	if score >= 3600 or elo >= 1180:
		return {"name": "Platinum", "short": "PLATINUM", "color": Color(0.38, 1.0, 0.68)}
	if score >= 1800 or elo >= 1080:
		return {"name": "Gold", "short": "GOLD", "color": Color(0.98, 0.84, 0.36)}
	if score >= 800:
		return {"name": "Silver", "short": "SILVER", "color": Color(0.80, 0.84, 0.90)}
	if score >= 300:
		return {"name": "Bronze", "short": "BRONZE", "color": Color(0.84, 0.56, 0.34)}
	return {"name": "Iron", "short": "IRON", "color": Color(0.64, 0.66, 0.72)}


static func calc_elo_delta(winner_elo: int, loser_elo: int) -> int:
	var expected: float = 1.0 / (1.0 + pow(10.0, float(loser_elo - winner_elo) / 400.0))
	return clampi(int(roundf(32.0 * (1.0 - expected))), 8, 48)


static func sanitize_entry(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return {}
	var cid: String = String(raw.get("cls_id", "sorcerer")).strip_edges()
	if not Data.CLASSES.has(cid):
		cid = "sorcerer"
	var hname: String = String(raw.get("hero_name", Data.CLASSES[cid]["name"])).strip_edges()
	hname = hname.replace("\n", " ").replace("\r", " ").replace("|", "").substr(0, 28)
	if hname == "":
		hname = String(Data.CLASSES[cid]["name"])
	var hid: String = String(raw.get("hero_id", "")).strip_edges().substr(0, 32)
	if hid == "":
		hid = "hero_" + ("%s|%s" % [cid, hname]).sha256_text().substr(0, 16)
	var diff_s: String = String(raw.get("difficulty", "normal")).strip_edges().to_lower()
	if not Data.DIFFICULTIES.has(diff_s):
		diff_s = "normal"
	var rtype: String = String(raw.get("realm_type", "eternal")).strip_edges().to_lower()
	if rtype != "seasonal":
		rtype = "eternal"
	var sid_r: String = String(raw.get("season_id", "")).strip_edges().substr(0, 24) if rtype == "seasonal" else ""
	var vstat: String = String(raw.get("verified_status", "unverified")).strip_edges().to_lower()
	if not (vstat in ["offline", "unverified", "verified"]):
		vstat = "unverified"
	var e: Dictionary = {
		"hero_id": hid,
		"hero_name": hname,
		"cls_id": cid,
		"realm_type": rtype,
		"season_id": sid_r,
		"verified_status": vstat,
		"level": clampi(int(raw.get("level", 1)), 1, 200),
		"highest_floor": clampi(int(raw.get("highest_floor", 1)), 1, 999),
		"acts_cleared": clampi(int(raw.get("acts_cleared", 0)), 0, 50),
		"kills": clampi(int(raw.get("kills", 0)), 0, 99999999),
		"world_boss_kills": clampi(int(raw.get("world_boss_kills", 0)), 0, 999999),
		"difficulty": diff_s,
		"duel_wins": clampi(int(raw.get("duel_wins", 0)), 0, 99999),
		"duel_losses": clampi(int(raw.get("duel_losses", 0)), 0, 99999),
		"duel_streak": clampi(int(raw.get("duel_streak", 0)), 0, 999),
		"duel_best_streak": clampi(int(raw.get("duel_best_streak", 0)), 0, 999),
		"elo": clampi(int(raw.get("elo", 1000)), 100, 4000),
		"updated_at": String(raw.get("updated_at", Time.get_datetime_string_from_system(true))),
		"updated_unix": maxi(0, int(raw.get("updated_unix", Time.get_unix_time_from_system()))),
	}
	e["duel_best_streak"] = maxi(int(e["duel_streak"]), int(e["duel_best_streak"]))
	e["score"] = compute_score(e)
	e["tier"] = String(rank_tier(int(e["score"]), int(e["elo"]))["name"])
	return e


static func entry_from_save_dict(sv: Dictionary) -> Dictionary:
	if sv.is_empty():
		return {}
	var acts_n: int = (sv.get("completed_acts", []) as Array).size() if sv.get("completed_acts") is Array else 0
	return sanitize_entry({
		"hero_id": String(sv.get("hero_id", "")),
		"hero_name": String(sv.get("hero_name", "Hero")),
		"cls_id": String(sv.get("cls_id", "sorcerer")),
		"realm_type": String(sv.get("realm_type", "eternal")),
		"season_id": String(sv.get("season_id", "")),
		"verified_status": "offline",
		"level": int(sv.get("level", 1)),
		"highest_floor": maxi(int(sv.get("floor_n", 1)), int(sv.get("highest_floor", 1))),
		"acts_cleared": acts_n,
		"kills": int(sv.get("kills", 0)),
		"world_boss_kills": int(sv.get("world_boss_kills", 0)),
		"difficulty": String(sv.get("story_difficulty", "normal")),
		"duel_wins": int(sv.get("duel_wins", 0)),
		"duel_losses": int(sv.get("duel_losses", 0)),
		"duel_streak": int(sv.get("duel_streak", 0)),
		"duel_best_streak": int(sv.get("duel_best_streak", 0)),
		"elo": int(sv.get("elo_rating", 1000)),
		"updated_at": Time.get_datetime_string_from_system(true),
		"updated_unix": Time.get_unix_time_from_system(),
	})


func entry_from_active_player(g) -> Dictionary:
	if g == null or g.player == null:
		return {}
	var p = g.player
	if p.hero_id.strip_edges() == "":
		p.hero_id = Settings.generate_hero_id(p.cls_id, p.hero_name)
	return sanitize_entry({
		"hero_id": p.hero_id,
		"hero_name": p.hero_name,
		"cls_id": p.cls_id,
		"realm_type": g.realm_type,
		"season_id": g.active_season_id,
		"verified_status": "unverified" if bool(Settings.data.get("github_auto_sync", true)) else "offline",
		"level": p.level,
		"highest_floor": maxi(g.floor_n, g.highest_floor),
		"acts_cleared": g.completed_acts.size(),
		"kills": g.kills,
		"world_boss_kills": g.world_boss_kills,
		"difficulty": g.story_difficulty,
		"duel_wins": p.duel_wins,
		"duel_losses": p.duel_losses,
		"duel_streak": p.duel_streak,
		"duel_best_streak": p.duel_best_streak,
		"elo": p.elo_rating,
		"updated_at": Time.get_datetime_string_from_system(true),
		"updated_unix": Time.get_unix_time_from_system(),
	})


func get_seasonal_board(sid: String = SeasonMgr.ACTIVE_SEASON_ID) -> Array:
	var out: Array = []
	for e in get_ranked_overall():
		if String(e.get("realm_type", "eternal")) == "seasonal" and String(e.get("season_id", "")) == sid:
			out.append(e)
	return out


func get_eternal_board() -> Array:
	var out: Array = []
	for e in get_ranked_overall():
		if String(e.get("realm_type", "eternal")) != "seasonal":
			out.append(e)
	return out


func merge_entry(raw: Dictionary, prefer_newer: bool = true) -> bool:
	var e: Dictionary = sanitize_entry(raw)
	if e.is_empty():
		return false
	var hid: String = String(e["hero_id"])
	if entries.has(hid) and prefer_newer:
		var old: Dictionary = entries[hid]
		var old_u: int = int(old.get("updated_unix", 0))
		var new_u: int = int(e.get("updated_unix", 0))
		if new_u < old_u and int(e["score"]) <= int(old.get("score", 0)):
			return false
	entries[hid] = e
	_trim_entries()
	return true


func _trim_entries() -> void:
	if entries.size() <= MAX_ENTRIES:
		return
	var arr: Array = get_ranked_overall()
	var keep: Dictionary = {}
	for i in mini(MAX_ENTRIES, arr.size()):
		var it: Dictionary = arr[i]
		keep[String(it["hero_id"])] = it
	entries = keep


func get_ranked_overall() -> Array:
	var arr: Array = []
	for e in entries.values():
		arr.append(e)
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("score", 0))
		var sb: int = int(b.get("score", 0))
		if sa != sb:
			return sa > sb
		var ea: int = int(a.get("elo", 1000))
		var eb: int = int(b.get("elo", 1000))
		if ea != eb:
			return ea > eb
		return int(a.get("level", 1)) > int(b.get("level", 1))
	)
	return arr


func get_ranked_pvp() -> Array:
	var arr: Array = []
	for e in entries.values():
		arr.append(e)
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ea: int = int(a.get("elo", 1000))
		var eb: int = int(b.get("elo", 1000))
		if ea != eb:
			return ea > eb
		var wa: int = int(a.get("duel_wins", 0))
		var wb: int = int(b.get("duel_wins", 0))
		if wa != wb:
			return wa > wb
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	return arr


func get_hero_rank(hero_id: String, pvp: bool = false) -> int:
	var arr: Array = get_ranked_pvp() if pvp else get_ranked_overall()
	for i in arr.size():
		if String(arr[i].get("hero_id", "")) == hero_id:
			return i + 1
	return -1


static func effective_relay_url() -> String:
	var custom: String = String(Settings.data.get("rankings_relay_url", "")).strip_edges()
	if is_valid_relay_url(custom):
		return custom
	if is_valid_relay_url(BUILTIN_RELAY_URL):
		return BUILTIN_RELAY_URL.strip_edges()
	return ""


func can_push_github() -> bool:
	return effective_relay_url() != "" or Settings.get_github_token() != ""


func local_roster_entries(g) -> Array:
	var out: Array = []
	var by_id: Dictionary = {}
	for s in Settings.list_hero_slots():
		if not bool(s["empty"]):
			var ent: Dictionary = entry_from_save_dict(s["data"])
			if not ent.is_empty():
				by_id[String(ent["hero_id"])] = ent
	if g != null and g.player != null:
		var act: Dictionary = entry_from_active_player(g)
		if not act.is_empty():
			by_id[String(act["hero_id"])] = act
	for v in by_id.values():
		out.append(v)
	return out


func record_all_local_roster(g) -> void:
	for ent in local_roster_entries(g):
		merge_entry(ent, false)
	_save_cache()


func record_local_hero(g, push_now: bool = false) -> Dictionary:
	var e: Dictionary = entry_from_active_player(g)
	if e.is_empty():
		return {}
	merge_entry(e, false)
	_save_cache()
	if g != null and g.net != null and g.net.is_multiplayer() and not g.net.connecting:
		g.net.broadcast_ranking_entry(e)
	if bool(Settings.data.get("github_auto_sync", true)):
		_pending_push_entry = e
		_push_dirty = true
		if push_now:
			sync_github_now(false)
	return e


func _load_cache() -> void:
	entries.clear()
	# 1. Load bundled seed rankings from res://rankings/leaderboard.json if present
	if FileAccess.file_exists(SEED_PATH):
		var stxt: String = FileAccess.get_file_as_string(SEED_PATH)
		var sp = JSON.parse_string(stxt)
		if sp is Dictionary and sp.get("entries") is Array:
			for row in sp["entries"]:
				if row is Dictionary:
					merge_entry(row, false)
	# 2. Merge local cached rankings
	var cp: String = _cache_path()
	if FileAccess.file_exists(cp):
		var ctxt: String = FileAccess.get_file_as_string(cp)
		var cparsed = JSON.parse_string(ctxt)
		if cparsed is Dictionary and cparsed.get("entries") is Array:
			for row2 in cparsed["entries"]:
				if row2 is Dictionary:
					merge_entry(row2, true)


func _save_cache() -> void:
	var payload: Dictionary = {
		"schema_version": 1,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
		"entries": get_ranked_overall(),
	}
	var f := FileAccess.open(_cache_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


# ------------------------------------------------------------------ Real-Time GitHub Sync
func _process(delta: float) -> void:
	if Settings.test_mode:
		return
	if _push_cd > 0.0:
		_push_cd = maxf(0.0, _push_cd - delta)
	if _push_dirty and not _push_busy and _push_cd <= 0.0 and (not _pending_push_entry.is_empty() or not _pending_push_batch.is_empty()):
		_push_dirty = false
		var batch: Array = _pending_push_batch.duplicate()
		_pending_push_batch.clear()
		_dispatch_github_push(_pending_push_entry, batch)
	# Periodic background refresh from GitHub when Rankings panel is open (or initial boot fetch)
	var ui_open: bool = (game != null and game.rankings_ui != null and game.rankings_ui.visible)
	if _auto_fetch_t > 0.0:
		_auto_fetch_t -= delta
		if _auto_fetch_t <= 0.0:
			if last_sync_utc == "" or ui_open:
				fetch_github_rankings()
			_auto_fetch_t = AUTO_FETCH_INTERVAL


func sync_github_now(also_fetch: bool = true) -> Dictionary:
	if Settings.test_mode:
		sync_status = "Local Test Mode (Offline)"
		sync_color = Color(0.62, 0.88, 1.0)
		return {"pushed": false, "fetched": false, "reason": "test_mode", "count": 0}
	var batch: Array = local_roster_entries(game)
	for ent in batch:
		merge_entry(ent, false)
	if not batch.is_empty():
		_save_cache()
	var primary: Dictionary = entry_from_active_player(game) if (game != null and game.player != null) else (batch[0] if not batch.is_empty() else {})
	var pushed_ok: bool = false
	var reason: String = "no_heroes"
	if not can_push_github():
		reason = "missing_token"
		sync_status = "Read-Only Mode · Set Cloudflare Relay URL in [O] Settings to Push"
		sync_color = Color(1.0, 0.72, 0.28)
	elif not primary.is_empty() or not batch.is_empty():
		_pending_push_entry = primary
		_pending_push_batch = batch
		if not _push_busy and _push_cd <= 0.5:
			_push_dirty = false
			_pending_push_batch.clear()
			pushed_ok = _dispatch_github_push(primary, batch)
			reason = "pushed" if pushed_ok else "push_error"
		else:
			_push_dirty = true
			reason = "queued_cooldown"
	if also_fetch:
		fetch_github_rankings()
	return {"pushed": pushed_ok, "fetched": also_fetch, "reason": reason, "count": batch.size()}


func fetch_github_rankings() -> void:
	if Settings.test_mode or _fetch_busy:
		return
	var repo: String = normalize_github_repo(String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story")))
	var branch: String = String(Settings.data.get("github_branch", "main")).strip_edges()
	if not is_valid_github_repo(repo):
		sync_status = "Invalid GitHub repo format (use owner/repo)"
		sync_color = Color(1.0, 0.42, 0.34)
		return
	var url: String = "https://raw.githubusercontent.com/%s/%s/rankings/leaderboard.json?t=%d" % [repo, branch, Time.get_unix_time_from_system()]
	var headers := PackedStringArray(["Accept: application/json", "User-Agent: Ashfall3D-Rankings"])
	_fetch_busy = true
	sync_status = "Fetching live rankings from github.com/%s..." % repo
	sync_color = Color(1.0, 0.86, 0.42)
	var err: Error = _fetch_http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_fetch_busy = false
		sync_status = "Offline — using local auto-rankings"
		sync_color = Color(0.75, 0.78, 0.82)


func _on_fetch_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_fetch_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		sync_status = "GitHub Read Offline (HTTP %d) · Local Rankings Active" % response_code
		sync_color = Color(0.84, 0.76, 0.56)
		return
	var txt: String = body.get_string_from_utf8()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary and parsed.get("entries") is Array:
		for row in parsed["entries"]:
			if row is Dictionary:
				merge_entry(row, true)
		_save_cache()
		last_sync_utc = Time.get_time_string_from_system()
		var repo: String = normalize_github_repo(String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story")))
		var has_push: bool = can_push_github()
		sync_status = "Live Synced with github.com/%s (%s)%s" % [repo, last_sync_utc, " · Auto-Push ON" if has_push else " · Read-Only (Set Relay in [O])"]
		sync_color = Color(0.42, 1.0, 0.65) if has_push else Color(0.55, 0.90, 1.0)
	else:
		sync_status = "GitHub Leaderboard JSON empty — local rankings active"
		sync_color = Color(0.84, 0.78, 0.58)


func _dispatch_github_push(entry: Dictionary, batch: Array = []) -> bool:
	if Settings.test_mode or _push_busy:
		return false
	var custom_relay: String = String(Settings.data.get("rankings_relay_url", "")).strip_edges()
	if custom_relay != "" and not is_valid_relay_url(custom_relay):
		# Auto-heal invalid custom URLs (e.g. github.com/*.git) so built-in relay / local fallback works.
		Settings.data["rankings_relay_url"] = ""
		Settings.save_settings()
	var relay_url: String = effective_relay_url()
	var repo: String = normalize_github_repo(String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story")))
	var token: String = Settings.get_github_token()

	var cp: Dictionary = {"game_version": Settings.game_version}
	if not entry.is_empty():
		cp["entry"] = entry
	if not batch.is_empty():
		cp["entries"] = batch.slice(0, 10)
	var payload_dict: Dictionary = {
		"event_type": "ashfall-ranking-update",
		"client_payload": cp,
	}
	var body_str: String = JSON.stringify(payload_dict)

	if relay_url != "":
		var r_headers := PackedStringArray(["Content-Type: application/json", "User-Agent: Ashfall3D-Rankings"])
		_push_busy = true
		_push_cd = MIN_PUSH_INTERVAL
		sync_status = "Pushing %d hero(es) via Cloudflare Relay..." % maxi(1, batch.size())
		sync_color = Color(1.0, 0.86, 0.42)
		if _push_http.request(relay_url, r_headers, HTTPClient.METHOD_POST, body_str) != OK:
			_push_busy = false
			sync_status = "Cloudflare Relay request failed to start (offline?)"
			sync_color = Color(1.0, 0.56, 0.36)
			return false
		return true

	if token == "":
		sync_status = "Set Cloudflare Relay URL in [O] Settings (see relay/cloudflare-worker)"
		sync_color = Color(1.0, 0.72, 0.28)
		return false

	if not is_valid_github_repo(repo):
		sync_status = "Invalid GitHub repo (use owner/repo)"
		sync_color = Color(1.0, 0.42, 0.34)
		return false

	var api_url: String = "https://api.github.com/repos/%s/dispatches" % repo
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"Authorization: Bearer " + token,
		"X-GitHub-Api-Version: 2022-11-28",
		"Content-Type: application/json",
		"User-Agent: Ashfall3D-Rankings",
	])
	_push_busy = true
	_push_cd = MIN_PUSH_INTERVAL
	sync_status = "Pushing %d hero(es) to GitHub..." % maxi(1, batch.size())
	sync_color = Color(1.0, 0.86, 0.42)
	var err: Error = _push_http.request(api_url, headers, HTTPClient.METHOD_POST, body_str)
	if err != OK:
		_push_busy = false
		sync_status = "GitHub Push failed to start (offline?)"
		sync_color = Color(1.0, 0.56, 0.36)
		return false
	return true


func _on_push_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_push_busy = false
	if result == HTTPRequest.RESULT_SUCCESS and (response_code == 204 or (response_code >= 200 and response_code < 300)):
		last_sync_utc = Time.get_time_string_from_system()
		sync_status = "✓ Pushed to GitHub (%s)! Actions updating RANKINGS.md (~20s)" % last_sync_utc
		sync_color = Color(0.38, 1.0, 0.62)
		# Schedule a follow-up fetch so updated global table reflects back in-game!
		_auto_fetch_t = 18.0
	elif response_code >= 400:
		var api_msg: String = ""
		var parsed_err = JSON.parse_string(body.get_string_from_utf8())
		if parsed_err is Dictionary and parsed_err.has("message"):
			api_msg = " (" + String(parsed_err["message"]).substr(0, 60) + ")"
		if response_code == 401 or response_code == 403 or response_code == 404:
			sync_status = "Sync rejected HTTP %d%s" % [response_code, api_msg]
			sync_color = Color(1.0, 0.40, 0.34)
		else:
			sync_status = "GitHub Sync failed HTTP %d%s — saved locally" % [response_code, api_msg]
			sync_color = Color(1.0, 0.56, 0.36)
	else:
		sync_status = "GitHub Push deferred (HTTP %d) — saved locally" % response_code
		sync_color = Color(1.0, 0.76, 0.38)
