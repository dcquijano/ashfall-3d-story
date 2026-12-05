class_name NetCoop
extends Node
## Real ENetMultiplayerPeer Solo & Co-Op Multiplayer Engine (Up to 4 Players · LAN & Online IP).
## - Solo mode: zero overhead, completely offline.
## - Host mode: authoritative realm seed, enemies, shrines, warps & party sync on UDP port 24565.
## - Client mode: joins Host's exact deterministic 3D dungeon with any of your 10 Saved Heroes!

const DEFAULT_PORT: int = 24565
const MAX_PLAYERS: int = 4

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
var chat_history: Array = []       # Array of {sender, text, col}


class RemoteHero3D extends Node3D:
	## Full 3D articulated co-op teammate using Rig3D (exact class, custom body/hair/costume/mount!).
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
		if aura == null:
			aura = Vfx3D.Aura3D.new()
			aura.setup(1.02, Color(0.32, 1.0, 0.72), 0.9, 0.32)
			add_child(aura)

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


func party_count() -> int:
	return 1 + remote_heroes.size()


func party_hp_mult() -> float:
	# Fair Co-Op scaling: +45% enemy HP per extra player in party
	return 1.0 + 0.45 * float(remote_heroes.size())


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
	_push_chat("SYSTEM", "Co-Op Room Opened! Share %s:%d with friends." % [lan, port], Color(0.42, 0.96, 1.0))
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
		return
	var rh := RemoteHero3D.new()
	rh.setup(pid, prof)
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
			"hero_name": String(sv.get("hero_name", Data.CLASSES.get(cid_s, {}).get("name", "Hero"))),
			"cls_id": cid_s,
			"level": int(sv.get("level", 1)),
			"hp": 120.0, "max_hp": 120.0,
			"equipped_mount": String(sv.get("equipped_mount", "")),
			"mounted": bool(sv.get("mounted", false)),
			"appearance": sv.get("appearance", HeroCustom.default_for(cid_s)),
		}
	var p = game.player
	return {
		"hero_name": p.hero_name,
		"cls_id": p.cls_id,
		"level": p.level,
		"hp": p.hp,
		"max_hp": p.max_hp,
		"equipped_mount": p.equipped_mount,
		"mounted": p.mounted,
		"appearance": p.appearance.duplicate(true),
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
		"world_boss_idx": game.world_boss_idx,
	}
	if target_peer > 0:
		rpc_realm_sync.rpc_id(target_peer, payload)
	else:
		rpc_realm_sync.rpc(payload)


func broadcast_skill_vfx(pos: Vector3, target_pos: Vector3, col: Color, style: String = "ring") -> void:
	if not is_multiplayer() or connecting or multiplayer.multiplayer_peer == null:
		return
	rpc_skill_vfx.rpc(pos, target_pos, col, style)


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


func send_chat(text: String) -> void:
	var clean: String = text.strip_edges().substr(0, 110)
	if clean == "":
		return
	var sender: String = game.player.hero_name if (game != null and game.player != null) else "Hero"
	_push_chat(sender, clean, Color(0.55, 0.96, 1.0))
	if is_multiplayer() and not connecting:
		rpc_chat.rpc(sender, clean)


func _push_chat(sender: String, text: String, col: Color) -> void:
	chat_history.append({"sender": sender, "text": text, "col": col})
	if chat_history.size() > 14:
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


func _process(delta: float) -> void:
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
		# Send current Host Realm & existing Party Profiles to newcomer!
		broadcast_realm_sync(pid)
		rpc_hero_profile.rpc_id(pid, multiplayer.get_unique_id(), local_hero_profile())
		for ex_pid in peer_profiles.keys():
			rpc_hero_profile.rpc_id(pid, int(ex_pid), peer_profiles[ex_pid])
		_update_host_status()
		if game != null and game.hud != null:
			game.hud.log_msg("A Co-Op Hero joined your party!", Color(0.42, 1.0, 0.65))


func _on_peer_disconnected(pid: int) -> void:
	var nm: String = String(peer_profiles.get(pid, {}).get("hero_name", "Ally"))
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
		# Ensure client has an active hero loaded before receiving realm sync
		if game.player == null:
			if Settings.has_save():
				game.continue_saved_hero(-1, true)
			else:
				game.start_game(game.selected_cls, 0, {}, {}, true)
		rpc_hero_profile.rpc(multiplayer.get_unique_id(), local_hero_profile())
		if game.mp_ui != null:
			game.mp_ui.close()
		_push_chat("SYSTEM", "Joined Co-Op Party at %s:%d!" % [join_ip, port], Color(0.42, 1.0, 0.65))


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


# ------------------------------------------------------------------ RPCs
@rpc("any_peer", "call_remote", "reliable")
func rpc_hero_profile(sender_id: int, prof: Dictionary) -> void:
	if sender_id == multiplayer.get_unique_id():
		return
	var is_new: bool = not peer_profiles.has(sender_id)
	peer_profiles[sender_id] = prof
	_spawn_remote_hero(sender_id, prof)
	_update_host_status()
	if is_host():
		# Relay newcomer profile to all other connected peers
		for pid in multiplayer.get_peers():
			if pid != sender_id:
				rpc_hero_profile.rpc_id(pid, sender_id, prof)
	if is_new:
		var hname: String = String(prof.get("hero_name", "Ally"))
		var cname: String = Data.CLASSES.get(String(prof.get("cls_id", "sorcerer")), {}).get("name", "Hero")
		_push_chat("PARTY", "%s (Lv %d %s) entered the Realm!" % [hname, int(prof.get("level", 1)), cname], Color(0.42, 1.0, 0.68))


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
	_push_chat(sender, text, Color(0.55, 0.96, 1.0))
	if is_host():
		var from_id: int = multiplayer.get_remote_sender_id()
		for pid in multiplayer.get_peers():
			if pid != from_id:
				rpc_chat.rpc_id(pid, sender, text)
