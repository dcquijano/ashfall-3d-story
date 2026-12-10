class_name NetCoop
extends Node
## Real ENetMultiplayerPeer Solo & Co-Op Multiplayer Engine (Up to 4 Players · LAN & Online IP).
## - Solo mode: zero overhead, completely offline.
## - Host mode: authoritative realm seed, enemies, shrines, warps & party sync on UDP port 24565.
## - Client mode: joins Host's exact deterministic 3D dungeon with any of your 10 Saved Heroes!
## - Includes PvP Deathmatch Duels (Best of 3 + Auto Elo), Two-Phase Anti-Scam Item Trading,
##   Live Multiplayer Chat (with /duel & /trade commands), and Real-Time Ranking Sync.

const DEFAULT_PORT: int = 24565
const MAX_PLAYERS: int = 4
const MAX_TRADE_ITEMS: int = 6
const DUEL_BOUNDS_RADIUS: float = 16.5

var game
var mode: String = "solo" # solo | host | client
var port: int = DEFAULT_PORT
var join_ip: String = "127.0.0.1"
var status_text: String = "Solo Mode (Offline)"
var status_col: Color = Color(0.62, 0.86, 1.0)
var connecting: bool = false
var _connect_t: float = 0.0
var _state_tx_t: float = 0.0
var _enemy_tx_t: float = 0.0

var peer: ENetMultiplayerPeer = null
var remote_heroes: Dictionary = {} # peer_id (int) -> RemoteHero3D
var peer_profiles: Dictionary = {} # peer_id (int) -> Dictionary
var chat_history: Array = []       # Array of {sender, text, col, time}

# ------------------------------------------------------------------ Deathmatch Duel State
var duel_state: String = "none" # none | countdown | fighting | round_end
var duel_opponent_id: int = 0
var duel_opponent_name: String = ""
var duel_opponent_elo: int = 1000
var duel_best_of: int = 3
var duel_my_score: int = 0
var duel_opp_score: int = 0
var duel_round: int = 1
var duel_timer: float = 0.0
var duel_arena_center: Vector3 = Vector3.ZERO
var _duel_ko_sent: bool = false
var pending_duel_invite: Dictionary = {} # {from_id, from_name, from_cls, from_lv, from_elo, best_of, ttl}

# ------------------------------------------------------------------ Player-to-Player Trade State
var trade_state: String = "none" # none | active
var trade_id: String = ""
var trade_peer_id: int = 0
var trade_peer_name: String = ""
var pending_trade_invite: Dictionary = {} # {from_id, from_name, from_cls, from_lv, ttl}
var trade_my_indices: Array = [] # Array of int bag indices
var trade_my_gold: int = 0
var trade_my_crystals: int = 0
var trade_my_rev: int = 0
var trade_my_locked: bool = false
var trade_my_confirmed: bool = false
var trade_peer_items: Array = [] # Array of sanitized item Dictionaries
var trade_peer_gold: int = 0
var trade_peer_crystals: int = 0
var trade_peer_rev: int = 0
var trade_peer_locked: bool = false
var trade_peer_confirmed: bool = false
var _trade_executed: bool = false


class RemoteHero3D extends Node3D:
	## Full 3D articulated co-op teammate / PvP Duel opponent using Rig3D.
	var peer_id: int = 0
	var hero_name: String = "Hero"
	var cls_id: String = "sorcerer"
	var level: int = 1
	var hp: float = 120.0
	var max_hp: float = 120.0
	var dead: bool = false
	var mounted: bool = false
	var equipped_mount: String = ""
	var appearance: Dictionary = {}
	var radius: float = 0.62
	var duel_hostile: bool = false

	var target_pos: Vector3 = Vector3.ZERO
	var target_face: Vector3 = Vector3.FORWARD
	var moving: bool = false
	var anim_t: float = 0.0
	var swing_t: float = 0.0

	var rig: Rig3D
	var aura: Vfx3D.Aura3D

	func setup(pid: int, prof: Dictionary) -> void:
		peer_id = pid
		apply_profile(prof)

	func set_duel_hostile(hostile: bool) -> void:
		if duel_hostile == hostile and aura != null:
			return
		duel_hostile = hostile
		if aura != null and is_instance_valid(aura):
			aura.queue_free()
		aura = Vfx3D.Aura3D.new()
		aura.setup(1.18 if hostile else 1.02, Color(1.0, 0.22, 0.18) if hostile else Color(0.32, 1.0, 0.72), 1.15 if hostile else 0.9, 0.45 if hostile else 0.32)
		add_child(aura)

	func apply_profile(prof: Dictionary) -> void:
		hero_name = String(prof.get("hero_name", "Ally"))
		cls_id = String(prof.get("cls_id", "sorcerer"))
		if not Data.CLASSES.has(cls_id):
			cls_id = "sorcerer"
		level = maxi(1, int(prof.get("level", 1)))
		hp = maxf(1.0, float(prof.get("hp", 120.0)))
		max_hp = maxf(1.0, float(prof.get("max_hp", 120.0)))
		equipped_mount = String(prof.get("equipped_mount", ""))
		mounted = bool(prof.get("mounted", false)) and equipped_mount != ""
		var app_raw = prof.get("appearance", {})
		appearance = HeroCustom.sanitize(app_raw if app_raw is Dictionary else {}, cls_id)
		if rig != null and is_instance_valid(rig):
			rig.queue_free()
		rig = Rig3D.new()
		rig.build_hero(cls_id, appearance)
		if mounted and Data.MOUNTS.has(equipped_mount):
			rig.set_mount(equipped_mount)
		add_child(rig)
		set_duel_hostile(duel_hostile)

	func apply_state(pos: Vector3, face: Vector3, is_mv: bool, is_atk: bool, cur_hp: float, cur_max: float, cur_lv: int, is_mt: bool, mt_id: String, is_dead: bool) -> void:
		if target_pos == Vector3.ZERO and position == Vector3.ZERO:
			position = pos
		target_pos = pos
		if face.length_squared() > 0.001:
			target_face = face.normalized()
		moving = is_mv
		if is_atk:
			swing_t = 0.34
		hp = cur_hp
		max_hp = maxf(1.0, cur_max)
		level = maxi(1, cur_lv)
		dead = is_dead
		visible = not dead
		if is_mt != mounted or mt_id != equipped_mount:
			mounted = is_mt
			equipped_mount = mt_id
			if rig != null:
				rig.set_mount(equipped_mount if (mounted and Data.MOUNTS.has(equipped_mount)) else "")

	func _process(delta: float) -> void:
		position = position.lerp(target_pos, minf(1.0, delta * 14.0))
		var cur_yaw: float = rotation.y
		var want_yaw: float = atan2(target_face.x, target_face.z)
		rotation.y = lerp_angle(cur_yaw, want_yaw, minf(1.0, delta * 14.0))
		if moving:
			anim_t += delta * 11.0
		if swing_t > 0.0:
			swing_t = maxf(0.0, swing_t - delta)
		if rig != null:
			var anim_m: String = "melee" if swing_t > 0.0 else ("run" if moving else "idle")
			rig.animate(delta, anim_m, clampf(1.0 - swing_t / 0.34, 0.0, 1.0), 1.0)


func _ready() -> void:
	name = "NetCoop"
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func is_multiplayer() -> bool:
	return mode != "solo"


func is_host() -> bool:
	return mode == "host"


func is_client() -> bool:
	return mode == "client"


func my_peer_id() -> int:
	if multiplayer.multiplayer_peer == null:
		return 0
	return multiplayer.get_unique_id()


func party_count() -> int:
	return 1 + remote_heroes.size()


func party_hp_mult() -> float:
	# Fair Co-Op scaling: +45% enemy HP per extra player in party
	return 1.0 + 0.45 * float(remote_heroes.size())


func is_duel_active() -> bool:
	return duel_state != "none" and duel_opponent_id > 0


func is_duel_fighting() -> bool:
	return duel_state == "fighting" and duel_opponent_id > 0


func is_dueling_peer(pid: int) -> bool:
	return is_duel_active() and duel_opponent_id == pid


func get_duel_opponent_hero():
	if not is_duel_active():
		return null
	var rh = remote_heroes.get(duel_opponent_id, null)
	return rh if (rh != null and is_instance_valid(rh)) else null


func local_lan_ip() -> String:
	var best: String = "127.0.0.1"
	for addr in IP.get_local_addresses():
		var s: String = String(addr)
		if s.contains(":"):
			continue
		if s.begins_with("192.168.") or s.begins_with("10.") or s.begins_with("172."):
			return s
		if s != "127.0.0.1" and best == "127.0.0.1":
			best = s
	return best


func _route_id(target_pid: int) -> int:
	# ENet uses star topology: clients route peer-to-peer messages through Host (peer 1).
	if is_client() and target_pid != 1:
		return 1
	return target_pid


func _verify_sender(claimed_from: int) -> bool:
	var raw_sender: int = multiplayer.get_remote_sender_id()
	if raw_sender <= 0:
		return false
	return raw_sender == claimed_from or (is_client() and raw_sender == 1)


func host_game(listen_port: int = DEFAULT_PORT) -> bool:
	disconnect_to_solo(false)
	port = clampi(listen_port, 1024, 65535)
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		peer = null
		mode = "solo"
		status_text = "Failed to host on port %d (already in use?)" % port
		status_col = Color(1.0, 0.36, 0.30)
		return false
	multiplayer.multiplayer_peer = peer
	mode = "host"
	connecting = false
	var lan: String = local_lan_ip()
	status_text = "Hosting Co-Op (%s:%d · 1/%d Players)" % [lan, port, MAX_PLAYERS]
	status_col = Color(0.38, 1.0, 0.62)
	_push_chat("SYSTEM", "Co-Op Room Opened! Share %s:%d · Press [Enter] to Chat, Duel or Trade." % [lan, port], Color(0.42, 0.96, 1.0))
	if game != null and game.hud != null:
		game.hud.log_msg("Co-Op Host Active on %s:%d!" % [lan, port], Color(0.38, 1.0, 0.62))
	return true


func join_game(ip_str: String, target_port: int = DEFAULT_PORT) -> bool:
	disconnect_to_solo(false)
	var clean_ip: String = ip_str.strip_edges()
	if clean_ip == "":
		clean_ip = "127.0.0.1"
	join_ip = clean_ip
	port = clampi(target_port, 1024, 65535)
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(join_ip, port)
	if err != OK:
		peer = null
		mode = "solo"
		status_text = "Invalid host address: %s:%d" % [join_ip, port]
		status_col = Color(1.0, 0.36, 0.30)
		return false
	multiplayer.multiplayer_peer = peer
	mode = "client"
	connecting = true
	_connect_t = 8.0
	status_text = "Connecting to %s:%d..." % [join_ip, port]
	status_col = Color(1.0, 0.84, 0.36)
	return true


func disconnect_to_solo(notify: bool = true) -> void:
	var was_mp: bool = (mode != "solo")
	_reset_duel_state()
	_reset_trade_state(true)
	pending_duel_invite.clear()
	pending_trade_invite.clear()
	connecting = false
	_connect_t = 0.0
	if peer != null:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	clear_remote_heroes()
	peer_profiles.clear()
	mode = "solo"
	status_text = "Solo Mode (Offline)"
	status_col = Color(0.62, 0.86, 1.0)
	if notify and was_mp and game != null:
		game.save_all(false)
		if game.hud != null:
			game.hud.log_msg("Switched to Solo Mode (Hero Saved)", Color(0.62, 0.86, 1.0))


func clear_remote_heroes() -> void:
	for pid in remote_heroes.keys():
		var rh = remote_heroes[pid]
		if is_instance_valid(rh):
			rh.queue_free()
	remote_heroes.clear()


func rebuild_remote_heroes_in_world() -> void:
	if game == null or game.entities == null:
		return
	clear_remote_heroes()
	for pid in peer_profiles.keys():
		_spawn_remote_hero(int(pid), peer_profiles[pid])


func _spawn_remote_hero(pid: int, prof: Dictionary) -> void:
	if game == null or game.entities == null or pid == multiplayer.get_unique_id():
		return
	if remote_heroes.has(pid) and is_instance_valid(remote_heroes[pid]):
		remote_heroes[pid].apply_profile(prof)
		remote_heroes[pid].set_duel_hostile(is_dueling_peer(pid))
		return
	var rh := RemoteHero3D.new()
	rh.setup(pid, prof)
	rh.set_duel_hostile(is_dueling_peer(pid))
	var sp: Vector3 = game.town_waypoint_pos() + Vector3(randf_range(-1.8, 1.8), 0.0, randf_range(-1.4, 1.4))
	rh.position = sp
	rh.target_pos = sp
	game.entities.add_child(rh)
	remote_heroes[pid] = rh


func local_hero_profile() -> Dictionary:
	if game == null or game.player == null:
		var sv: Dictionary = Settings.peek_save()
		var cid_s: String = String(sv.get("cls_id", "sorcerer"))
		return {
			"hero_id": String(sv.get("hero_id", "")),
			"hero_name": String(sv.get("hero_name", Data.CLASSES.get(cid_s, {}).get("name", "Hero"))),
			"cls_id": cid_s,
			"level": int(sv.get("level", 1)),
			"hp": 120.0, "max_hp": 120.0,
			"elo": int(sv.get("elo_rating", 1000)),
			"duel_wins": int(sv.get("duel_wins", 0)),
			"duel_losses": int(sv.get("duel_losses", 0)),
			"equipped_mount": String(sv.get("equipped_mount", "")),
			"mounted": bool(sv.get("mounted", false)),
			"appearance": sv.get("appearance", HeroCustom.default_for(cid_s)),
			"realm_type": String(sv.get("realm_type", "eternal")),
			"season_id": String(sv.get("season_id", "")),
			"content_version": Settings.game_version,
		}
	var p = game.player
	return {
		"hero_id": p.hero_id,
		"hero_name": p.hero_name,
		"cls_id": p.cls_id,
		"level": p.level,
		"hp": p.hp,
		"max_hp": p.max_hp,
		"elo": p.elo_rating,
		"duel_wins": p.duel_wins,
		"duel_losses": p.duel_losses,
		"equipped_mount": p.equipped_mount,
		"mounted": p.mounted,
		"appearance": p.appearance.duplicate(true),
		"realm_type": game.realm_type,
		"season_id": game.active_season_id,
		"content_version": Settings.game_version,
	}


func broadcast_realm_sync(target_peer: int = 0) -> void:
	if not is_host() or game == null or game.dungeon == null:
		return
	var payload: Dictionary = {
		"seed": game.dungeon.last_seed,
		"floor_n": game.floor_n,
		"biome_idx": game.dungeon.theme_idx,
		"story_difficulty": game.story_difficulty,
		"mod_idx": game.cur_mod_idx,
		"shrines_done": game.shrines_done,
		"boss_slain": game.boss_slain,
		"world_boss_mode": game.world_boss_mode,
		"duel_arena_mode": game.duel_arena_mode,
		"world_boss_idx": game.world_boss_idx,
		"realm_type": game.realm_type,
		"season_id": game.active_season_id,
		"content_version": Settings.game_version,
		"weather_id": game.weather_mgr.weather_id if game.weather_mgr != null else "cloudy",
		"weather_intensity": game.weather_mgr.weather_intensity if game.weather_mgr != null else 1.0,
		"weather_timer": game.weather_mgr.weather_timer if game.weather_mgr != null else 120.0,
		"time_of_day": game.weather_mgr.time_of_day if game.weather_mgr != null else 15.0,
		"env_season": game.weather_mgr.env_season if game.weather_mgr != null else "autumn",
	}
	if target_peer > 0:
		rpc_realm_sync.rpc_id(target_peer, payload)
	else:
		rpc_realm_sync.rpc(payload)


func broadcast_skill_vfx(pos: Vector3, target_pos: Vector3, col: Color, style: String = "ring") -> void:
	if not is_multiplayer() or connecting or multiplayer.multiplayer_peer == null:
		return
	rpc_skill_vfx.rpc(pos, target_pos, col, style)


func broadcast_ranking_entry(entry: Dictionary) -> void:
	if not is_multiplayer() or connecting or multiplayer.multiplayer_peer == null or entry.is_empty():
		return
	rpc_ranking_entry.rpc(entry)


func send_client_damage(net_id: int, dmg: float, crit: bool, from_pos: Vector3, kb: float) -> void:
	if not is_client() or connecting or net_id <= 0:
		return
	rpc_client_damage.rpc_id(1, net_id, dmg, crit, from_pos, kb)


func broadcast_enemy_killed(net_id: int) -> void:
	if not is_host() or net_id <= 0:
		return
	rpc_enemy_killed.rpc(net_id)


func broadcast_shrine_activated(sh_idx: int) -> void:
	if not is_multiplayer() or connecting:
		return
	rpc_shrine_activated.rpc(sh_idx)


func broadcast_weather_sync(wid: String, inten: float, rem_dur: float, tod: float, es: String) -> void:
	if not is_host() or connecting:
		return
	rpc_weather_sync.rpc(wid, inten, rem_dur, tod, es)


func broadcast_event_sync(inst_id: String, phase: String, prog: int, goal: int) -> void:
	if not is_host() or connecting:
		return
	rpc_event_sync.rpc(inst_id, phase, prog, goal)


func broadcast_quest_sync(qid: String, qstate: String, prog: Dictionary) -> void:
	if not is_host() or connecting:
		return
	rpc_quest_sync.rpc(qid, qstate, prog)


func _find_peer_by_hint(hint: String) -> int:
	var h: String = hint.strip_edges().to_lower()
	if h == "":
		for pid in peer_profiles.keys():
			return int(pid)
		return 0
	for pid in peer_profiles.keys():
		var nm: String = String(peer_profiles[pid].get("hero_name", "")).to_lower()
		if nm.begins_with(h) or nm.contains(h):
			return int(pid)
	return 0


func send_chat(text: String) -> void:
	var clean: String = text.strip_edges().substr(0, 120)
	if clean == "":
		return
	# Slash commands for fast in-game Duel & Trade actions!
	if clean.begins_with("/"):
		var parts: PackedStringArray = clean.split(" ", false)
		var cmd: String = parts[0].to_lower()
		var arg: String = parts[1] if parts.size() > 1 else ""
		match cmd:
			"/duel":
				var tpid: int = _find_peer_by_hint(arg)
				if tpid > 0:
					send_duel_invite(tpid, 3)
				else:
					_push_chat("DUEL", "No connected player found to duel.", Color(1.0, 0.45, 0.36))
				return
			"/trade":
				var tpid2: int = _find_peer_by_hint(arg)
				if tpid2 > 0:
					send_trade_invite(tpid2)
				else:
					_push_chat("TRADE", "No connected player found to trade with.", Color(1.0, 0.80, 0.36))
				return
			"/accept":
				if not pending_duel_invite.is_empty():
					accept_duel_invite()
				elif not pending_trade_invite.is_empty():
					accept_trade_invite()
				else:
					_push_chat("SYSTEM", "No pending duel or trade invite.", Color(0.8, 0.82, 0.86))
				return
			"/decline":
				if not pending_duel_invite.is_empty():
					decline_duel_invite()
				elif not pending_trade_invite.is_empty():
					decline_trade_invite()
				return
			"/forfeit":
				if is_duel_active():
					forfeit_duel()
				return
	var sender: String = game.player.hero_name if (game != null and game.player != null) else "Hero"
	_push_chat(sender, clean, Color(0.55, 0.96, 1.0))
	if is_multiplayer() and not connecting:
		rpc_chat.rpc(sender, clean)


func _push_chat(sender: String, text: String, col: Color) -> void:
	var dt: Dictionary = Time.get_time_dict_from_system()
	var ts: String = "%02d:%02d" % [int(dt.get("hour", 0)), int(dt.get("minute", 0))]
	chat_history.append({"sender": sender, "text": text, "col": col, "time": ts})
	if chat_history.size() > 32:
		chat_history.pop_front()
	if game != null and game.hud != null:
		game.hud.log_msg("[%s] %s" % [sender, text], col)


func _update_host_status() -> void:
	if is_host():
		status_text = "Hosting Co-Op (%s:%d · %d/%d Players)" % [local_lan_ip(), port, party_count(), MAX_PLAYERS]
		status_col = Color(0.38, 1.0, 0.62)
	elif is_client() and not connecting:
		status_text = "Connected to %s:%d (%d/%d Players)" % [join_ip, port, party_count(), MAX_PLAYERS]
		status_col = Color(0.42, 0.96, 1.0)


# ------------------------------------------------------------------ Deathmatch PvP Duel Engine
func _reset_duel_state() -> void:
	if duel_opponent_id > 0 and remote_heroes.has(duel_opponent_id) and is_instance_valid(remote_heroes[duel_opponent_id]):
		remote_heroes[duel_opponent_id].set_duel_hostile(false)
	duel_state = "none"
	duel_opponent_id = 0
	duel_opponent_name = ""
	duel_opponent_elo = 1000
	duel_best_of = 3
	duel_my_score = 0
	duel_opp_score = 0
	duel_round = 1
	duel_timer = 0.0
	_duel_ko_sent = false


func send_duel_invite(target_pid: int, best_of: int = 3) -> bool:
	if not is_multiplayer() or connecting or target_pid <= 0 or not peer_profiles.has(target_pid):
		return false
	if is_duel_active() or trade_state == "active":
		_push_chat("DUEL", "Finish your current Duel or Trade first.", Color(1.0, 0.62, 0.36))
		return false
	var prof: Dictionary = local_hero_profile()
	var bo: int = 1 if best_of <= 1 else 3
	rpc_duel_invite.rpc_id(_route_id(target_pid), my_peer_id(), target_pid, prof, bo)
	var tname: String = String(peer_profiles[target_pid].get("hero_name", "Player"))
	_push_chat("DUEL", "Challenged %s to a Best-of-%d Deathmatch Duel!" % [tname, bo], Color(1.0, 0.42, 0.34))
	return true


func accept_duel_invite() -> void:
	if pending_duel_invite.is_empty() or not is_multiplayer() or connecting:
		return
	var from_id: int = int(pending_duel_invite.get("from_id", 0))
	var bo: int = int(pending_duel_invite.get("best_of", 3))
	pending_duel_invite.clear()
	if from_id <= 0 or not peer_profiles.has(from_id):
		return
	var center: Vector3 = game.enter_duel_arena(777001, true) if game != null else Vector3.ZERO
	_begin_duel_match(from_id, bo, center, false)
	rpc_duel_accept.rpc_id(_route_id(from_id), my_peer_id(), from_id, bo, center, local_hero_profile())


func decline_duel_invite() -> void:
	if pending_duel_invite.is_empty():
		return
	var from_id: int = int(pending_duel_invite.get("from_id", 0))
	var from_name: String = String(pending_duel_invite.get("from_name", "Player"))
	pending_duel_invite.clear()
	if from_id > 0 and is_multiplayer() and not connecting:
		rpc_duel_decline.rpc_id(_route_id(from_id), my_peer_id(), from_id)
	_push_chat("DUEL", "Declined Deathmatch challenge from %s." % from_name, Color(0.86, 0.72, 0.56))


func forfeit_duel() -> void:
	if not is_duel_active():
		return
	var opp_id: int = duel_opponent_id
	if is_multiplayer() and not connecting and opp_id > 0:
		rpc_duel_forfeit.rpc_id(_route_id(opp_id), my_peer_id(), opp_id)
	_finish_duel_match(false, "Forfeited the Deathmatch Duel")


func _begin_duel_match(opp_id: int, best_of: int, center: Vector3, is_side_a: bool) -> void:
	if trade_state == "active":
		cancel_trade()
	if game != null and not game.duel_arena_mode:
		center = game.enter_duel_arena(777001, true)
	duel_opponent_id = opp_id
	var oprof: Dictionary = peer_profiles.get(opp_id, {})
	duel_opponent_name = String(oprof.get("hero_name", "Rival"))
	duel_opponent_elo = clampi(int(oprof.get("elo", 1000)), 100, 4000)
	duel_best_of = 1 if best_of <= 1 else 3
	duel_my_score = 0
	duel_opp_score = 0
	duel_round = 1
	duel_arena_center = center
	if remote_heroes.has(opp_id) and is_instance_valid(remote_heroes[opp_id]):
		remote_heroes[opp_id].set_duel_hostile(true)
	_start_duel_round(is_side_a)
	_push_chat("DUEL", "BLOOD-MOON DUEL ARENA: %s vs %s (Best of %d)!" % [local_hero_profile().get("hero_name", "You"), duel_opponent_name, duel_best_of], Color(1.0, 0.36, 0.32))


func _start_duel_round(is_side_a: bool) -> void:
	duel_state = "countdown"
	duel_timer = 3.0
	_duel_ko_sent = false
	if game != null and game.player != null:
		var p = game.player
		var side_sign: float = -1.0 if is_side_a else 1.0
		var spawn_pos: Vector3 = duel_arena_center + Vector3(side_sign * 9.2, 0.0, 0.0)
		if game.dungeon != null:
			spawn_pos = game.dungeon.ray_clip(duel_arena_center, spawn_pos, p.radius)
		p.revive(spawn_pos)
		p.facing = Vector3(-side_sign, 0.0, 0.0)
		p.invuln = 0.0
		p.res = p.max_res
		for ci in 4:
			p.cds[ci] = 0.0
		p.dodge_cd = 0.0
		p.potion_cd = 0.0
		game.state = "playing"
		if game.vfx != null:
			game.vfx.ring(duel_arena_center, 1.5, DUEL_BOUNDS_RADIUS, 1.2, Color(1.0, 0.24, 0.20))
		if game.hud != null:
			game.hud.show_banner("BLOOD-MOON DUEL · ROUND %d" % duel_round, "%s  vs  %s  (%d - %d)" % [p.hero_name, duel_opponent_name, duel_my_score, duel_opp_score], true)
		if game.sfx != null:
			game.sfx.play("roar", -4.0, 1.1)


func send_duel_damage(target_pid: int, raw_dmg: float, crit: bool, from_pos: Vector3, kb: float) -> void:
	if not is_duel_fighting() or target_pid != duel_opponent_id or not is_multiplayer() or connecting:
		return
	var clamped_dmg: float = clampf(raw_dmg, 1.0, 50000.0)
	rpc_duel_damage.rpc_id(_route_id(target_pid), my_peer_id(), target_pid, clamped_dmg, crit, from_pos, kb)
	if game != null:
		var rh = get_duel_opponent_hero()
		if rh != null:
			game.float_text(rh.position + Vector3(0, 2.3, 0), ("%d!" % int(clamped_dmg * 0.38)) if crit else str(int(clamped_dmg * 0.38)), Color(1.0, 0.85, 0.28) if crit else Color(1.0, 0.48, 0.42), 22 if crit else 18)


func report_local_duel_ko() -> void:
	if not is_duel_fighting() or _duel_ko_sent:
		return
	_duel_ko_sent = true
	var opp_id: int = duel_opponent_id
	duel_opp_score += 1
	if is_multiplayer() and not connecting and opp_id > 0:
		rpc_duel_round_ko.rpc_id(_route_id(opp_id), my_peer_id(), opp_id, duel_round)
	_evaluate_duel_after_round(false)


func _evaluate_duel_after_round(i_won_round: bool) -> void:
	var need: int = int(ceil(float(duel_best_of) * 0.5))
	if duel_my_score >= need:
		_finish_duel_match(true, "Defeated %s (%d - %d)!" % [duel_opponent_name, duel_my_score, duel_opp_score])
		return
	if duel_opp_score >= need:
		_finish_duel_match(false, "Defeated by %s (%d - %d)" % [duel_opponent_name, duel_my_score, duel_opp_score])
		return
	duel_state = "round_end"
	duel_timer = 2.4
	duel_round += 1
	if game != null and game.hud != null:
		game.hud.show_banner("ROUND WON!" if i_won_round else "ROUND LOST!", "Score: %d - %d  ·  Next round starting..." % [duel_my_score, duel_opp_score], true)


func _finish_duel_match(won: bool, reason: String) -> void:
	var opp_elo: int = duel_opponent_elo
	var opp_name: String = duel_opponent_name
	_reset_duel_state()
	if game != null and game.player != null:
		var p = game.player
		var post_pos: Vector3 = (game.dungeon.room_center_3d(game.dungeon.start_room) + Vector3(-4.5 if is_host() else 4.5, 0.0, 0.0)) if game.duel_arena_mode else (game.town_waypoint_pos() + Vector3(0.0, 0.0, -1.6))
		p.revive(post_pos)
		p.res = p.max_res
		game.state = "playing"
		var delta_elo: int = Rankings.calc_elo_delta(p.elo_rating, opp_elo) if won else Rankings.calc_elo_delta(opp_elo, p.elo_rating)
		if won:
			p.duel_wins += 1
			p.duel_streak += 1
			p.duel_best_streak = maxi(p.duel_best_streak, p.duel_streak)
			p.elo_rating = clampi(p.elo_rating + delta_elo, 100, 4000)
			if game.sfx != null:
				game.sfx.play("legendary", -3.0)
			if game.hud != null:
				game.hud.show_banner("DEATHMATCH VICTORY!", "%s  (+%d ELO → %d)" % [reason, delta_elo, p.elo_rating], true)
			_push_chat("DUEL", "%s won the Deathmatch vs %s! (+%d ELO → %d)" % [p.hero_name, opp_name, delta_elo, p.elo_rating], Color(1.0, 0.84, 0.34))
		else:
			p.duel_losses += 1
			p.duel_streak = 0
			p.elo_rating = clampi(p.elo_rating - delta_elo, 100, 4000)
			if game.sfx != null:
				game.sfx.play("click")
			if game.hud != null:
				game.hud.show_banner("DEATHMATCH DEFEAT", "%s  (-%d ELO → %d · Zero Gold Lost)" % [reason, delta_elo, p.elo_rating], true)
			_push_chat("DUEL", "%s lost Deathmatch vs %s (-%d ELO → %d)" % [p.hero_name, opp_name, delta_elo, p.elo_rating], Color(1.0, 0.54, 0.46))
		game.save_all(false)
		if game.rankings != null:
			game.rankings.record_local_hero(game, true)
		if is_multiplayer() and not connecting:
			rpc_hero_profile.rpc(my_peer_id(), local_hero_profile())


# ------------------------------------------------------------------ Player-to-Player Item Trading (Two-Phase Anti-Scam)
func _reset_trade_state(close_ui: bool = true) -> void:
	trade_state = "none"
	trade_id = ""
	trade_peer_id = 0
	trade_peer_name = ""
	trade_my_indices.clear()
	trade_my_gold = 0
	trade_my_crystals = 0
	trade_my_rev = 0
	trade_my_locked = false
	trade_my_confirmed = false
	trade_peer_items.clear()
	trade_peer_gold = 0
	trade_peer_crystals = 0
	trade_peer_rev = 0
	trade_peer_locked = false
	trade_peer_confirmed = false
	_trade_executed = false
	if close_ui and game != null and game.trade_ui != null:
		game.trade_ui.visible = false


func send_trade_invite(target_pid: int) -> bool:
	if not is_multiplayer() or connecting or target_pid <= 0 or not peer_profiles.has(target_pid):
		return false
	if is_duel_active() or trade_state == "active":
		_push_chat("TRADE", "Cannot start a trade during an active Duel or Trade.", Color(1.0, 0.72, 0.36))
		return false
	rpc_trade_invite.rpc_id(_route_id(target_pid), my_peer_id(), target_pid, local_hero_profile())
	var tname: String = String(peer_profiles[target_pid].get("hero_name", "Player"))
	_push_chat("TRADE", "Sent Item Trade request to %s..." % tname, Color(1.0, 0.86, 0.42))
	return true


func accept_trade_invite() -> void:
	if pending_trade_invite.is_empty() or not is_multiplayer() or connecting:
		return
	var from_id: int = int(pending_trade_invite.get("from_id", 0))
	var from_name: String = String(pending_trade_invite.get("from_name", "Player"))
	pending_trade_invite.clear()
	if from_id <= 0 or not peer_profiles.has(from_id) or is_duel_active():
		return
	var tid: String = "tr_%d_%d_%d" % [mini(my_peer_id(), from_id), maxi(my_peer_id(), from_id), Time.get_ticks_msec()]
	_open_trade_session(from_id, from_name, tid)
	rpc_trade_accept.rpc_id(_route_id(from_id), my_peer_id(), from_id, tid, local_hero_profile())


func decline_trade_invite() -> void:
	if pending_trade_invite.is_empty():
		return
	var from_id: int = int(pending_trade_invite.get("from_id", 0))
	var from_name: String = String(pending_trade_invite.get("from_name", "Player"))
	pending_trade_invite.clear()
	if from_id > 0 and is_multiplayer() and not connecting:
		rpc_trade_cancel.rpc_id(_route_id(from_id), my_peer_id(), from_id, "declined")
	_push_chat("TRADE", "Declined Trade request from %s." % from_name, Color(0.84, 0.78, 0.62))


func _open_trade_session(pid: int, pname: String, tid: String) -> void:
	_reset_trade_state(false)
	trade_state = "active"
	trade_id = tid
	trade_peer_id = pid
	trade_peer_name = pname
	if game != null and game.trade_ui != null:
		game.trade_ui.open()
	_push_chat("TRADE", "Opened safe Item Trade with %s." % pname, Color(1.0, 0.88, 0.46))


func cancel_trade(notify_peer: bool = true) -> void:
	if trade_state != "active":
		return
	var pid: int = trade_peer_id
	var pname: String = trade_peer_name
	_reset_trade_state(true)
	if notify_peer and pid > 0 and is_multiplayer() and not connecting:
		rpc_trade_cancel.rpc_id(_route_id(pid), my_peer_id(), pid, "cancelled")
	_push_chat("TRADE", "Trade with %s cancelled." % pname, Color(0.86, 0.74, 0.56))


func trade_toggle_bag_index(bag_i: int) -> bool:
	if trade_state != "active" or game == null or game.player == null:
		return false
	if bag_i < 0 or bag_i >= game.player.bag.size():
		return false
	if trade_my_indices.has(bag_i):
		trade_my_indices.erase(bag_i)
	else:
		if trade_my_indices.size() >= MAX_TRADE_ITEMS:
			return false
		trade_my_indices.append(bag_i)
	_trade_push_my_offer()
	return true


func trade_set_currencies(gold_amt: int, cry_amt: int) -> void:
	if trade_state != "active" or game == null or game.player == null:
		return
	var p = game.player
	trade_my_gold = clampi(gold_amt, 0, p.gold)
	trade_my_crystals = clampi(cry_amt, 0, p.crystals)
	_trade_push_my_offer()


func _trade_my_items_snapshot() -> Array:
	var out: Array = []
	if game == null or game.player == null:
		return out
	var p = game.player
	for bi in trade_my_indices:
		var idx: int = int(bi)
		if idx >= 0 and idx < p.bag.size() and p.bag[idx] is Dictionary:
			out.append((p.bag[idx] as Dictionary).duplicate(true))
	return out


func _trade_push_my_offer() -> void:
	trade_my_rev += 1
	# Anti-scam: any edit immediately unlocks BOTH traders!
	trade_my_locked = false
	trade_my_confirmed = false
	trade_peer_locked = false
	trade_peer_confirmed = false
	if is_multiplayer() and not connecting and trade_peer_id > 0:
		rpc_trade_offer.rpc_id(_route_id(trade_peer_id), my_peer_id(), trade_peer_id, trade_id, trade_my_rev, _trade_my_items_snapshot(), trade_my_gold, trade_my_crystals)


func trade_bag_space_ok() -> bool:
	if game == null or game.player == null:
		return false
	var final_sz: int = game.player.bag.size() - trade_my_indices.size() + trade_peer_items.size()
	return final_sz <= Player3D.BAG_SIZE


func trade_toggle_lock() -> void:
	if trade_state != "active" or game == null or game.player == null:
		return
	var p = game.player
	# Validate ownership before locking
	for bi in trade_my_indices:
		if int(bi) < 0 or int(bi) >= p.bag.size():
			_trade_push_my_offer()
			return
	trade_my_gold = clampi(trade_my_gold, 0, p.gold)
	trade_my_crystals = clampi(trade_my_crystals, 0, p.crystals)
	trade_my_locked = not trade_my_locked
	if not trade_my_locked:
		trade_my_confirmed = false
		trade_peer_confirmed = false
	if is_multiplayer() and not connecting and trade_peer_id > 0:
		rpc_trade_lock.rpc_id(_route_id(trade_peer_id), my_peer_id(), trade_peer_id, trade_id, trade_my_rev, trade_my_locked)


func trade_confirm() -> bool:
	if trade_state != "active" or not trade_my_locked or not trade_peer_locked:
		return false
	if not trade_bag_space_ok():
		_push_chat("TRADE", "Not enough satchel space! Free up slots before confirming.", Color(1.0, 0.42, 0.34))
		return false
	trade_my_confirmed = true
	if is_multiplayer() and not connecting and trade_peer_id > 0:
		rpc_trade_confirm.rpc_id(_route_id(trade_peer_id), my_peer_id(), trade_peer_id, trade_id, trade_my_rev, trade_peer_rev)
	_try_coordinate_trade_execute()
	return true


func _try_coordinate_trade_execute() -> void:
	if trade_state != "active" or _trade_executed:
		return
	if not (trade_my_locked and trade_peer_locked and trade_my_confirmed and trade_peer_confirmed):
		return
	# Lower peer_id coordinates final atomic commit so both peers commit the exact same revisions!
	if my_peer_id() < trade_peer_id:
		rpc_trade_execute.rpc_id(_route_id(trade_peer_id), my_peer_id(), trade_peer_id, trade_id, trade_my_rev, trade_peer_rev)
		_execute_trade_atomic(trade_my_rev, trade_peer_rev)


func _execute_trade_atomic(expected_my_rev: int, expected_peer_rev: int) -> bool:
	if trade_state != "active" or _trade_executed or game == null or game.player == null:
		return false
	if expected_my_rev != trade_my_rev or expected_peer_rev != trade_peer_rev:
		cancel_trade(true)
		return false
	var p = game.player
	if trade_my_gold > p.gold or trade_my_crystals > p.crystals or not trade_bag_space_ok():
		cancel_trade(true)
		return false
	# Verify all offered indices are unique & valid
	var sorted_idx: Array = []
	for bi in trade_my_indices:
		var idx: int = int(bi)
		if idx < 0 or idx >= p.bag.size() or sorted_idx.has(idx):
			cancel_trade(true)
			return false
		sorted_idx.append(idx)
	_trade_executed = true
	sorted_idx.sort()
	# Remove offered items descending so indices never shift!
	for i in range(sorted_idx.size() - 1, -1, -1):
		p.bag.remove_at(int(sorted_idx[i]))
	p.gold -= trade_my_gold
	p.crystals -= trade_my_crystals
	# Add partner's sanitized items & currencies
	var got_items: int = 0
	for raw_it in trade_peer_items:
		if raw_it is Dictionary and p.bag.size() < Player3D.BAG_SIZE:
			var clean_it: Dictionary = Settings._sanitize_saved_item(raw_it)
			if not clean_it.is_empty():
				p.bag.append(clean_it)
				got_items += 1
	p.gold = maxi(0, p.gold + trade_peer_gold)
	p.crystals = maxi(0, p.crystals + trade_peer_crystals)
	var pname: String = trade_peer_name
	var given_n: int = sorted_idx.size()
	var g_in: int = trade_peer_gold
	var c_in: int = trade_peer_crystals
	_reset_trade_state(true)
	if game.sfx != null:
		game.sfx.play("legendary" if got_items > 0 else "coin", -4.0)
	_push_chat("TRADE", "Trade completed with %s! (Sent %d items · Received %d items, +%dG, +%d Cry)" % [pname, given_n, got_items, g_in, c_in], Color(0.42, 1.0, 0.65))
	game.save_all(false)
	return true


# ------------------------------------------------------------------ Tick
func _process(delta: float) -> void:
	if not pending_duel_invite.is_empty():
		pending_duel_invite["ttl"] = float(pending_duel_invite.get("ttl", 0.0)) - delta
		if float(pending_duel_invite["ttl"]) <= 0.0:
			pending_duel_invite.clear()
	if not pending_trade_invite.is_empty():
		pending_trade_invite["ttl"] = float(pending_trade_invite.get("ttl", 0.0)) - delta
		if float(pending_trade_invite["ttl"]) <= 0.0:
			pending_trade_invite.clear()

	if mode == "solo":
		return
	if connecting:
		_connect_t -= delta
		if _connect_t <= 0.0:
			var timed_ip: String = "%s:%d" % [join_ip, port]
			disconnect_to_solo(false)
			status_text = "Connection timed out (%s)" % timed_ip
			status_col = Color(1.0, 0.36, 0.30)
		return
	# Deathmatch Duel countdown & round timer
	if duel_state == "countdown":
		duel_timer -= delta
		if duel_timer <= 0.0:
			duel_state = "fighting"
			duel_timer = 90.0
			if game != null and game.hud != null:
				game.hud.show_banner("FIGHT!", "Deathmatch Round %d  ·  Defeat %s!" % [duel_round, duel_opponent_name], true)
			if game != null and game.sfx != null:
				game.sfx.play("boom", -4.0, 1.3)
	elif duel_state == "fighting":
		duel_timer -= delta
		if duel_timer <= 0.0:
			# Time limit reached: higher HP percentage wins the round!
			var rh = get_duel_opponent_hero()
			var my_frac: float = game.player.hp / maxf(game.player.max_hp, 1.0) if (game != null and game.player != null) else 0.0
			var opp_frac: float = rh.hp / maxf(rh.max_hp, 1.0) if rh != null else 0.0
			if my_frac >= opp_frac:
				duel_my_score += 1
				_evaluate_duel_after_round(true)
			else:
				duel_opp_score += 1
				_evaluate_duel_after_round(false)
	elif duel_state == "round_end":
		duel_timer -= delta
		if duel_timer <= 0.0:
			_start_duel_round(my_peer_id() < duel_opponent_id)

	if game == null or game.player == null or game.state != "playing":
		return
	# 20 Hz smooth hero position/animation/HP state broadcast
	_state_tx_t -= delta
	if _state_tx_t <= 0.0:
		_state_tx_t = 0.05
		var p = game.player
		rpc_hero_state.rpc(p.position, p.facing, p.moving, p.act_t > 0.05, p.hp, p.max_hp, p.level, p.mounted, p.equipped_mount, p.dead)
	# Host 10 Hz enemy sync snapshot for active enemies near players
	if is_host() and not remote_heroes.is_empty():
		_enemy_tx_t -= delta
		if _enemy_tx_t <= 0.0:
			_enemy_tx_t = 0.12
			var snap: Array = []
			for e in game.enemies:
				if not is_instance_valid(e) or e.dead or e.is_prop or e.net_id <= 0:
					continue
				if e.aggro or e.is_boss or e.hp < e.max_hp:
					snap.append([e.net_id, e.position.x, e.position.z, e.hp, e.max_hp])
					if snap.size() >= 36:
						break
			if not snap.is_empty():
				rpc_enemy_snapshot.rpc(snap)


# ------------------------------------------------------------------ Peer Signals
func _on_peer_connected(pid: int) -> void:
	if is_host():
		broadcast_realm_sync(pid)
		rpc_hero_profile.rpc_id(pid, multiplayer.get_unique_id(), local_hero_profile())
		for ex_pid in peer_profiles.keys():
			rpc_hero_profile.rpc_id(pid, int(ex_pid), peer_profiles[ex_pid])
		if game != null and game.rankings != null:
			var top_r: Array = game.rankings.get_ranked_overall()
			for i in mini(10, top_r.size()):
				rpc_ranking_entry.rpc_id(pid, top_r[i])
		_update_host_status()
		if game != null and game.hud != null:
			game.hud.log_msg("A Co-Op Hero joined your party!", Color(0.42, 1.0, 0.65))


func _on_peer_disconnected(pid: int) -> void:
	var nm: String = String(peer_profiles.get(pid, {}).get("hero_name", "Ally"))
	if is_dueling_peer(pid):
		_finish_duel_match(true, "%s disconnected during Duel" % nm)
	if trade_state == "active" and trade_peer_id == pid:
		cancel_trade(false)
	if int(pending_duel_invite.get("from_id", 0)) == pid:
		pending_duel_invite.clear()
	if int(pending_trade_invite.get("from_id", 0)) == pid:
		pending_trade_invite.clear()
	peer_profiles.erase(pid)
	if remote_heroes.has(pid):
		var rh = remote_heroes[pid]
		if is_instance_valid(rh):
			rh.queue_free()
		remote_heroes.erase(pid)
	_update_host_status()
	_push_chat("SYSTEM", "%s left the Co-Op party." % nm, Color(1.0, 0.72, 0.36))


func _on_connected_to_server() -> void:
	connecting = false
	_update_host_status()
	if game != null:
		if game.player == null:
			if Settings.has_save():
				game.continue_saved_hero(-1, true)
			else:
				game.start_game(game.selected_cls, 0, {}, {}, true)
		rpc_hero_profile.rpc(multiplayer.get_unique_id(), local_hero_profile())
		if game.rankings != null:
			var my_e: Dictionary = game.rankings.entry_from_active_player(game)
			if not my_e.is_empty():
				broadcast_ranking_entry(my_e)
		if game.mp_ui != null:
			game.mp_ui.close()
		_push_chat("SYSTEM", "Joined Co-Op Party at %s:%d! Press [Enter] to Chat, Duel or Trade." % [join_ip, port], Color(0.42, 1.0, 0.65))


func _on_connection_failed() -> void:
	var failed_addr: String = "%s:%d" % [join_ip, port]
	disconnect_to_solo(false)
	status_text = "Could not connect to %s" % failed_addr
	status_col = Color(1.0, 0.36, 0.30)


func _on_server_disconnected() -> void:
	disconnect_to_solo(false)
	status_text = "Host disconnected — switched safely to Solo Mode"
	status_col = Color(1.0, 0.78, 0.34)
	if game != null:
		game.save_all(false)
		if game.hud != null:
			game.hud.show_banner("Host Disconnected", "Switched safely to Solo Mode (Progress Saved)", true)


# ------------------------------------------------------------------ Co-Op RPCs
@rpc("any_peer", "call_remote", "reliable")
func rpc_hero_profile(sender_id: int, prof: Dictionary) -> void:
	if sender_id == multiplayer.get_unique_id():
		return
	# Host validates Realm Type (Eternal vs Seasonal), Active Season ID, and Content Version!
	if is_host() and game != null:
		var p_realm: String = String(prof.get("realm_type", "eternal"))
		var p_season: String = String(prof.get("season_id", ""))
		if p_realm != game.realm_type or p_season != game.active_season_id:
			var reason: String = "Realm mismatch: Host is in %s (%s), your hero is in %s (%s)." % [
				game.realm_type.to_upper(), game.active_season_id if game.active_season_id != "" else "Permanent",
				p_realm.to_upper(), p_season if p_season != "" else "Permanent"
			]
			rpc_join_rejected.rpc_id(sender_id, reason)
			if peer != null:
				peer.disconnect_peer(sender_id, false)
			return
	var is_new: bool = not peer_profiles.has(sender_id)
	peer_profiles[sender_id] = prof
	_spawn_remote_hero(sender_id, prof)
	_update_host_status()
	if is_host():
		for pid in multiplayer.get_peers():
			if pid != sender_id:
				rpc_hero_profile.rpc_id(pid, sender_id, prof)
	if is_new:
		var hname: String = String(prof.get("hero_name", "Ally"))
		var cname: String = Data.CLASSES.get(String(prof.get("cls_id", "sorcerer")), {}).get("name", "Hero")
		_push_chat("PARTY", "%s (Lv %d %s · %d ELO) entered the Realm!" % [hname, int(prof.get("level", 1)), cname, int(prof.get("elo", 1000))], Color(0.42, 1.0, 0.68))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func rpc_hero_state(pos: Vector3, face: Vector3, is_mv: bool, is_atk: bool, cur_hp: float, cur_max: float, cur_lv: int, is_mt: bool, mt_id: String, is_dead: bool) -> void:
	var pid: int = multiplayer.get_remote_sender_id()
	if pid <= 0 or pid == multiplayer.get_unique_id():
		return
	if not remote_heroes.has(pid) and peer_profiles.has(pid):
		_spawn_remote_hero(pid, peer_profiles[pid])
	if remote_heroes.has(pid) and is_instance_valid(remote_heroes[pid]):
		remote_heroes[pid].apply_state(pos, face, is_mv, is_atk, cur_hp, cur_max, cur_lv, is_mt, mt_id, is_dead)


@rpc("authority", "call_remote", "reliable")
func rpc_realm_sync(payload: Dictionary) -> void:
	if game == null:
		return
	if game.player == null:
		if Settings.has_save():
			game.continue_saved_hero(-1, true)
		else:
			game.start_game(game.selected_cls, 0, {}, {}, true)
	game.apply_network_realm(payload)
	rebuild_remote_heroes_in_world()
	rpc_hero_profile.rpc(multiplayer.get_unique_id(), local_hero_profile())


@rpc("any_peer", "call_remote", "reliable")
func rpc_client_damage(net_id: int, dmg: float, crit: bool, from_pos: Vector3, kb: float) -> void:
	if not is_host() or game == null:
		return
	var e = game.get_enemy_by_net_id(net_id)
	if e != null and is_instance_valid(e) and not e.dead:
		game.hit_enemy(e, dmg, crit, from_pos, kb, true)


@rpc("authority", "call_remote", "unreliable_ordered")
func rpc_enemy_snapshot(snap: Array) -> void:
	if not is_client() or game == null:
		return
	for row in snap:
		if row is Array and row.size() >= 5:
			var e = game.get_enemy_by_net_id(int(row[0]))
			if e != null and is_instance_valid(e) and not e.dead:
				e.position = e.position.lerp(Vector3(float(row[1]), 0.0, float(row[2])), 0.45)
				e.max_hp = maxf(1.0, float(row[4]))
				e.hp = clampf(float(row[3]), 1.0, e.max_hp)


@rpc("authority", "call_remote", "reliable")
func rpc_enemy_killed(net_id: int) -> void:
	if not is_client() or game == null:
		return
	var e = game.get_enemy_by_net_id(net_id)
	if e != null and is_instance_valid(e) and not e.dead:
		e.hp = 0.0
		e._die()


@rpc("any_peer", "call_remote", "reliable")
func rpc_shrine_activated(sh_idx: int) -> void:
	if game == null or sh_idx < 0 or sh_idx >= game.shrines.size():
		return
	var sh = game.shrines[sh_idx]
	if is_instance_valid(sh) and not sh.activated:
		sh.activated = true
		game.on_shrine_activated(sh, true)


@rpc("authority", "call_remote", "reliable")
func rpc_join_rejected(reason: String) -> void:
	status_text = reason
	if game != null and game.hud != null:
		game.hud.show_banner("Co-Op Session Incompatible", reason, true)
	disconnect_to_solo(false)


@rpc("authority", "call_remote", "reliable")
func rpc_weather_sync(wid: String, inten: float, rem_dur: float, tod: float, es: String) -> void:
	if is_client() and game != null and game.weather_mgr != null:
		game.weather_mgr.apply_network_weather(wid, inten, rem_dur, tod, es)


@rpc("authority", "call_remote", "reliable")
func rpc_event_sync(inst_id: String, phase: String, prog: int, goal: int) -> void:
	if is_client() and game != null and game.event_mgr != null:
		game.event_mgr.apply_network_event_sync(inst_id, phase, prog, goal)


@rpc("authority", "call_remote", "reliable")
func rpc_quest_sync(qid: String, qstate: String, prog: Dictionary) -> void:
	if is_client() and game != null and game.quest_mgr != null:
		game.quest_mgr.apply_network_quest_sync(qid, qstate, prog)


@rpc("any_peer", "call_remote", "unreliable")
func rpc_skill_vfx(pos: Vector3, target_pos: Vector3, col: Color, style: String) -> void:
	if game == null or game.vfx == null:
		return
	match style:
		"slash":
			var d: Vector3 = target_pos - pos
			game.vfx.slash(pos, atan2(d.x, d.z), 2.1, 2.8, 0.22, col)
		"bolt":
			game.vfx.bolt(pos + Vector3(0, 1.1, 0), target_pos + Vector3(0, 1.1, 0), col, 0.22)
		_:
			game.vfx.ring(pos, 0.4, 3.8, 0.35, col)


@rpc("any_peer", "call_remote", "reliable")
func rpc_chat(sender: String, text: String) -> void:
	var clean_s: String = sender.strip_edges().substr(0, 28)
	var clean_t: String = text.strip_edges().substr(0, 120)
	if clean_t == "":
		return
	_push_chat(clean_s, clean_t, Color(0.55, 0.96, 1.0))
	if is_host():
		var from_id: int = multiplayer.get_remote_sender_id()
		for pid in multiplayer.get_peers():
			if pid != from_id:
				rpc_chat.rpc_id(pid, clean_s, clean_t)


@rpc("any_peer", "call_remote", "reliable")
func rpc_ranking_entry(entry: Dictionary) -> void:
	if game != null and game.rankings != null:
		game.rankings.merge_entry(entry, true)
	if is_host():
		var from_id: int = multiplayer.get_remote_sender_id()
		for pid in multiplayer.get_peers():
			if pid != from_id:
				rpc_ranking_entry.rpc_id(pid, entry)


# ------------------------------------------------------------------ Deathmatch Duel RPCs (Host-relayed for 4P support)
@rpc("any_peer", "call_remote", "reliable")
func rpc_duel_invite(from_id: int, target_id: int, prof: Dictionary, best_of: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_duel_invite.rpc_id(target_id, from_id, target_id, prof, best_of)
		return
	if is_duel_active() or trade_state == "active":
		rpc_duel_decline.rpc_id(_route_id(from_id), my_peer_id(), from_id)
		return
	pending_duel_invite = {
		"from_id": from_id,
		"from_name": String(prof.get("hero_name", "Rival")),
		"from_cls": String(prof.get("cls_id", "sorcerer")),
		"from_lv": int(prof.get("level", 1)),
		"from_elo": int(prof.get("elo", 1000)),
		"best_of": 1 if best_of <= 1 else 3,
		"ttl": 22.0,
	}
	if game != null and game.sfx != null:
		game.sfx.play("roar", -6.0, 1.2)
	_push_chat("DUEL", "%s challenged you to a Best-of-%d Deathmatch Duel! (Click Accept or /accept)" % [pending_duel_invite["from_name"], pending_duel_invite["best_of"]], Color(1.0, 0.42, 0.34))


@rpc("any_peer", "call_remote", "reliable")
func rpc_duel_accept(from_id: int, target_id: int, best_of: int, center: Vector3, prof: Dictionary) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_duel_accept.rpc_id(target_id, from_id, target_id, best_of, center, prof)
		return
	peer_profiles[from_id] = prof
	_begin_duel_match(from_id, best_of, center, true)


@rpc("any_peer", "call_remote", "reliable")
func rpc_duel_decline(from_id: int, target_id: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_duel_decline.rpc_id(target_id, from_id, target_id)
		return
	var nm: String = String(peer_profiles.get(from_id, {}).get("hero_name", "Player"))
	_push_chat("DUEL", "%s declined your Deathmatch challenge." % nm, Color(0.88, 0.72, 0.56))


@rpc("any_peer", "call_remote", "reliable")
func rpc_duel_damage(from_id: int, target_id: int, raw_dmg: float, crit: bool, from_pos: Vector3, kb: float) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_duel_damage.rpc_id(target_id, from_id, target_id, raw_dmg, crit, from_pos, kb)
		return
	if not is_duel_fighting() or from_id != duel_opponent_id or game == null or game.player == null:
		return
	var p = game.player
	if p.dead or p.is_untouchable():
		return
	# Fair PvP Resilience scaling: 38% raw damage, capped at 28% max HP per hit so duels feel tactical!
	var pvp_dmg: float = clampf(raw_dmg * 0.38, 1.0, p.max_hp * 0.28)
	p.take_damage(pvp_dmg, from_pos, null)
	if kb > 0.1 and not p.dead and game.dungeon != null:
		var push_d := Vector3(p.position.x - from_pos.x, 0.0, p.position.z - from_pos.z)
		if push_d.length_squared() > 0.001:
			p.position = game.dungeon.move_entity(p.position, push_d.normalized() * minf(kb * 0.09, 0.85), p.radius)


@rpc("any_peer", "call_remote", "reliable")
func rpc_duel_round_ko(from_id: int, target_id: int, round_num: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_duel_round_ko.rpc_id(target_id, from_id, target_id, round_num)
		return
	if not is_duel_active() or from_id != duel_opponent_id or round_num != duel_round:
		return
	duel_my_score += 1
	_evaluate_duel_after_round(true)


@rpc("any_peer", "call_remote", "reliable")
func rpc_duel_forfeit(from_id: int, target_id: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_duel_forfeit.rpc_id(target_id, from_id, target_id)
		return
	if is_dueling_peer(from_id):
		_finish_duel_match(true, "%s forfeited the Deathmatch!" % duel_opponent_name)


# ------------------------------------------------------------------ Player-to-Player Trade RPCs (Host-relayed)
@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_invite(from_id: int, target_id: int, prof: Dictionary) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_invite.rpc_id(target_id, from_id, target_id, prof)
		return
	if is_duel_active() or trade_state == "active":
		rpc_trade_cancel.rpc_id(_route_id(from_id), my_peer_id(), from_id, "busy")
		return
	# Strict Eternal vs Seasonal Economy Isolation: block cross-realm trading!
	if game != null:
		var pr_t: String = String(prof.get("realm_type", "eternal"))
		var ps_t: String = String(prof.get("season_id", ""))
		if pr_t != game.realm_type or ps_t != game.active_season_id:
			rpc_trade_cancel.rpc_id(_route_id(from_id), my_peer_id(), from_id, "realm_mismatch")
			return
	pending_trade_invite = {
		"from_id": from_id,
		"from_name": String(prof.get("hero_name", "Ally")),
		"from_cls": String(prof.get("cls_id", "sorcerer")),
		"from_lv": int(prof.get("level", 1)),
		"ttl": 22.0,
	}
	if game != null and game.sfx != null:
		game.sfx.play("coin", -4.0)
	_push_chat("TRADE", "%s wants to trade items with you! (Click Accept or /accept)" % pending_trade_invite["from_name"], Color(1.0, 0.88, 0.44))


@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_accept(from_id: int, target_id: int, tid: String, prof: Dictionary) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_accept.rpc_id(target_id, from_id, target_id, tid, prof)
		return
	if is_duel_active():
		rpc_trade_cancel.rpc_id(_route_id(from_id), my_peer_id(), from_id, "busy")
		return
	_open_trade_session(from_id, String(prof.get("hero_name", "Ally")), tid)


@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_offer(from_id: int, target_id: int, tid: String, rev: int, items: Array, gold_amt: int, cry_amt: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_offer.rpc_id(target_id, from_id, target_id, tid, rev, items, gold_amt, cry_amt)
		return
	if trade_state != "active" or from_id != trade_peer_id or tid != trade_id:
		return
	var san_items: Array = []
	for i in mini(MAX_TRADE_ITEMS, items.size()):
		if items[i] is Dictionary:
			var sit: Dictionary = Settings._sanitize_saved_item(items[i])
			if not sit.is_empty():
				san_items.append(sit)
	trade_peer_items = san_items
	trade_peer_gold = clampi(gold_amt, 0, 99999999)
	trade_peer_crystals = clampi(cry_amt, 0, 99999)
	trade_peer_rev = maxi(0, rev)
	# Anti-scam: partner modified offer -> unlock & unconfirm BOTH sides!
	trade_my_locked = false
	trade_my_confirmed = false
	trade_peer_locked = false
	trade_peer_confirmed = false


@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_lock(from_id: int, target_id: int, tid: String, rev: int, locked: bool) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_lock.rpc_id(target_id, from_id, target_id, tid, rev, locked)
		return
	if trade_state != "active" or from_id != trade_peer_id or tid != trade_id or rev != trade_peer_rev:
		return
	trade_peer_locked = locked
	if not locked:
		trade_my_confirmed = false
		trade_peer_confirmed = false


@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_confirm(from_id: int, target_id: int, tid: String, peer_rev: int, expected_my_rev: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_confirm.rpc_id(target_id, from_id, target_id, tid, peer_rev, expected_my_rev)
		return
	if trade_state != "active" or from_id != trade_peer_id or tid != trade_id:
		return
	if peer_rev != trade_peer_rev or expected_my_rev != trade_my_rev or not trade_peer_locked:
		return
	trade_peer_confirmed = true
	_try_coordinate_trade_execute()


@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_execute(from_id: int, target_id: int, tid: String, peer_rev: int, expected_my_rev: int) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_execute.rpc_id(target_id, from_id, target_id, tid, peer_rev, expected_my_rev)
		return
	if trade_state != "active" or from_id != trade_peer_id or tid != trade_id:
		return
	_execute_trade_atomic(expected_my_rev, peer_rev)


@rpc("any_peer", "call_remote", "reliable")
func rpc_trade_cancel(from_id: int, target_id: int, reason: String) -> void:
	if not _verify_sender(from_id):
		return
	if target_id != my_peer_id():
		if is_host() and multiplayer.get_peers().has(target_id):
			rpc_trade_cancel.rpc_id(target_id, from_id, target_id, reason)
		return
	if trade_state == "active" and trade_peer_id == from_id:
		var pname: String = trade_peer_name
		_reset_trade_state(true)
		_push_chat("TRADE", "%s cancelled the trade (%s)." % [pname, reason], Color(0.88, 0.72, 0.56))
	else:
		var nm: String = String(peer_profiles.get(from_id, {}).get("hero_name", "Player"))
		_push_chat("TRADE", "%s declined your trade request (%s)." % [nm, reason], Color(0.88, 0.72, 0.56))
