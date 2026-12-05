class_name MultiplayerUI
extends Control
## Solo & Co-Op Multiplayer Lobby (Up to 4 Players · LAN & Online IP via ENetMultiplayerPeer).
## Lets players switch seamlessly between Offline Solo, Host Co-Op Room, and Join Friend's Co-Op Party,
## copy their LAN IP:Port, inspect connected party members, and send live Party Chat messages.

var game
var ip_edit: LineEdit
var port_edit: LineEdit
var chat_edit: LineEdit
var copy_flash: float = 0.0

const PANEL := Vector2(880, 584)
const IRON_DARK := Color(0.045, 0.040, 0.058, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.92, 0.78, 0.44, 0.98)
const CYAN_MP := Color(0.38, 0.92, 1.0, 0.98)
const EMERALD := Color(0.36, 1.0, 0.62, 0.98)
const CRIMSON := Color(1.0, 0.36, 0.32, 0.98)


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	ip_edit = _make_edit("127.0.0.1", "Host IP (e.g. 192.168.1.50)", Rect2(598, 214, 170, 30))
	port_edit = _make_edit("24565", "Port", Rect2(776, 214, 72, 30))
	chat_edit = _make_edit("", "Type Co-Op party chat and press Enter...", Rect2(452, 478, 316, 30))
	chat_edit.text_submitted.connect(_on_chat_submit)


func _make_edit(def_txt: String, ph: String, r: Rect2) -> LineEdit:
	var le := LineEdit.new()
	le.text = def_txt
	le.placeholder_text = ph
	le.position = r.position
	le.size = r.size
	le.max_length = 96
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.075, 0.11, 0.98)
	sb.border_color = GOLD_DIM
	sb.set_border_width_all(1)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	le.add_theme_stylebox_override("normal", sb)
	var sbf := sb.duplicate()
	sbf.border_color = CYAN_MP
	le.add_theme_stylebox_override("focus", sbf)
	le.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	le.add_theme_font_size_override("font_size", 12)
	add_child(le)
	return le


func open() -> void:
	visible = true
	_center()
	if game != null and game.net != null:
		ip_edit.text = game.net.join_ip
		port_edit.text = str(game.net.port)
	if game != null:
		if game.inv != null: game.inv.visible = false
		if game.shop != null: game.shop.visible = false
		if game.waypoint_ui != null: game.waypoint_ui.visible = false
		if game.world_map_ui != null: game.world_map_ui.visible = false
		if game.stats_ui != null: game.stats_ui.visible = false
		if game.skills_ui != null: game.skills_ui.visible = false
		if game.roster_ui != null: game.roster_ui.visible = false
		if game.has_method("stop_player_move"):
			game.stop_player_move()
		if game.sfx != null:
			game.sfx.play("click")
	queue_redraw()


func close() -> void:
	visible = false
	if ip_edit != null: ip_edit.release_focus()
	if port_edit != null: port_edit.release_focus()
	if chat_edit != null: chat_edit.release_focus()
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _card_rect(i: int) -> Rect2:
	var gap: float = 14.0
	var cw: float = (PANEL.x - 48.0 - gap * 2.0) / 3.0
	return Rect2(24.0 + i * (cw + gap), 102.0, cw, 206.0)


func _solo_btn_rect() -> Rect2:
	var r: Rect2 = _card_rect(0)
	return Rect2(r.position.x + 14.0, r.end.y - 46.0, r.size.x - 28.0, 34.0)


func _host_btn_rect() -> Rect2:
	var r: Rect2 = _card_rect(1)
	return Rect2(r.position.x + 14.0, r.end.y - 84.0, r.size.x - 28.0, 34.0)


func _copy_btn_rect() -> Rect2:
	var r: Rect2 = _card_rect(1)
	return Rect2(r.position.x + 14.0, r.end.y - 44.0, r.size.x - 28.0, 30.0)


func _join_btn_rect() -> Rect2:
	var r: Rect2 = _card_rect(2)
	return Rect2(r.position.x + 14.0, r.end.y - 46.0, r.size.x - 28.0, 34.0)


func _chat_send_rect() -> Rect2:
	return Rect2(776.0, 478.0, 74.0, 30.0)


func _footer_btn_rect(i: int) -> Rect2:
	match i:
		0: return Rect2(24.0, PANEL.y - 48.0, 154.0, 34.0)
		1: return Rect2(186.0, PANEL.y - 48.0, 162.0, 34.0)
		2: return Rect2(356.0, PANEL.y - 48.0, 154.0, 34.0)
		3: return Rect2(518.0, PANEL.y - 48.0, 166.0, 34.0)
		_: return Rect2(PANEL.x - 188.0, PANEL.y - 48.0, 164.0, 34.0)


func _member_row_rect(mi: int) -> Rect2:
	return Rect2(34.0, 354.0 + mi * 38.0, 392.0, 32.0)


func _member_duel_rect(mi: int) -> Rect2:
	var mr: Rect2 = _member_row_rect(mi)
	return Rect2(mr.end.x - 122.0, mr.position.y + 4.0, 56.0, 24.0)


func _member_trade_rect(mi: int) -> Rect2:
	var mr: Rect2 = _member_row_rect(mi)
	return Rect2(mr.end.x - 62.0, mr.position.y + 4.0, 56.0, 24.0)


func _party_members() -> Array:
	if game == null or game.net == null:
		return []
	var net = game.net
	var members: Array = [{"pid": 0, "prof": net.local_hero_profile(), "role": "HOST (YOU)" if net.is_host() else ("CLIENT (YOU)" if net.is_client() else "SOLO (YOU)"), "col": GOLD_HI}]
	for pid in net.peer_profiles.keys():
		members.append({"pid": int(pid), "prof": net.peer_profiles[pid], "role": "HOST" if int(pid) == 1 else "ALLY", "col": EMERALD})
	return members


func _on_chat_submit(txt: String) -> void:
	if game != null and game.net != null and txt.strip_edges() != "":
		game.net.send_chat(txt)
		chat_edit.text = ""
		queue_redraw()


func _process(delta: float) -> void:
	if copy_flash > 0.0:
		copy_flash = maxf(0.0, copy_flash - delta)
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible or game == null or game.net == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if _solo_btn_rect().has_point(pos):
			game.net.disconnect_to_solo(true)
			close()
			if game.state == "title":
				if Settings.has_save():
					game.continue_saved_hero()
				else:
					game.select_class(game.selected_cls)
			accept_event()
			return
		if _host_btn_rect().has_point(pos):
			var p_num: int = int(port_edit.text.strip_edges()) if port_edit.text.strip_edges().is_valid_int() else NetCoop.DEFAULT_PORT
			if game.net.is_host():
				game.net.disconnect_to_solo(true)
			else:
				if game.state != "playing":
					if Settings.has_save():
						game.continue_saved_hero()
					else:
						game.start_game(game.selected_cls, 0)
				if game.net.host_game(p_num):
					game.sfx.play("levelup", -5.0)
			queue_redraw()
			accept_event()
			return
		if _copy_btn_rect().has_point(pos):
			var addr: String = "%s:%d" % [game.net.local_lan_ip(), game.net.port]
			DisplayServer.clipboard_set(addr)
			copy_flash = 1.6
			game.sfx.play("click")
			queue_redraw()
			accept_event()
			return
		if _join_btn_rect().has_point(pos):
			var p_num2: int = int(port_edit.text.strip_edges()) if port_edit.text.strip_edges().is_valid_int() else NetCoop.DEFAULT_PORT
			game.net.join_game(ip_edit.text.strip_edges(), p_num2)
			game.sfx.play("click")
			queue_redraw()
			accept_event()
			return
		if _chat_send_rect().has_point(pos):
			_on_chat_submit(chat_edit.text)
			accept_event()
			return
		# Per-player Duel & Trade action buttons on connected party members
		var members: Array = _party_members()
		for mi in mini(4, members.size()):
			var pid_m: int = int(members[mi]["pid"])
			if pid_m <= 0:
				continue
			if _member_duel_rect(mi).has_point(pos):
				game.net.send_duel_invite(pid_m, 3)
				game.sfx.play("roar", -6.0, 1.15)
				close()
				accept_event()
				return
			if _member_trade_rect(mi).has_point(pos):
				game.net.send_trade_invite(pid_m)
				game.sfx.play("coin", -6.0)
				close()
				accept_event()
				return
		if _footer_btn_rect(0).has_point(pos):
			close()
			if game.roster_ui != null:
				game.roster_ui.open()
			accept_event()
			return
		if _footer_btn_rect(1).has_point(pos):
			close()
			if game.state != "playing":
				if Settings.has_save():
					game.continue_saved_hero()
				else:
					game.start_game(game.selected_cls, 0)
			if game.duel_arena_mode:
				game.leave_duel_arena()
			else:
				game.enter_duel_arena(777001, true)
			accept_event()
			return
		if _footer_btn_rect(2).has_point(pos):
			close()
			if game.rankings_ui != null:
				game.rankings_ui.open(1)
			accept_event()
			return
		if _footer_btn_rect(3).has_point(pos):
			game.net.disconnect_to_solo(true)
			game.sfx.play("click")
			queue_redraw()
			accept_event()
			return
		if _footer_btn_rect(4).has_point(pos):
			close()
			accept_event()
			return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw() -> void:
	if not visible or game == null or game.net == null:
		return
	var mp: Vector2 = get_local_mouse_position()
	var net = game.net
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 88), Color(0.065, 0.08, 0.115, 0.96))
	draw_rect(Rect2(0, 0, PANEL.x, 3), EMERALD if net.is_multiplayer() else CYAN_MP)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(CYAN_MP.r, CYAN_MP.g, CYAN_MP.b, 0.20), false, 1.0)
	draw_line(Vector2(18, 88), Vector2(PANEL.x - 18, 88), GOLD_DIM, 1.4)

	_t(Vector2(0, 36), "SOLO  &  CO-OP MULTIPLAYER LOBBY", 25, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 60), "Status: %s" % net.status_text, 13, net.status_col, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
	_t(Vector2(0, 78), "Up to 4 Players Co-Op · Deathmatch PvP Duels · Safe Item Trading · Live In-Game Chat ([Enter]) · Solo Offline", 11, Color(0.80, 0.82, 0.86), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	# 3 Mode Cards: SOLO | HOST CO-OP | JOIN CO-OP
	var cards: Array = [
		["1. SOLO MODE", "Offline Single-Player", CYAN_MP, net.mode == "solo"],
		["2. HOST CO-OP", "Create 4-Player Room", EMERALD, net.is_host()],
		["3. JOIN CO-OP", "Join Friend's Party", Color(0.95, 0.72, 1.0), net.is_client()],
	]
	for ci in 3:
		var cr: Rect2 = _card_rect(ci)
		var cc: Color = cards[ci][2]
		var active: bool = bool(cards[ci][3])
		draw_rect(cr, Color(cc.r * 0.14, cc.g * 0.16, cc.b * 0.18, 0.96) if active else Color(0.068, 0.065, 0.092, 0.94))
		draw_rect(Rect2(cr.position, Vector2(cr.size.x, 3.0)), cc)
		draw_rect(cr, cc if active else GOLD_DIM, false, 2.0 if active else 1.2)
		_t(cr.position + Vector2(14, 28), cards[ci][0], 16, cc.lightened(0.18), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false, true)
		_t(cr.position + Vector2(14, 46), cards[ci][1], 11, Color(0.82, 0.84, 0.88), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		if active:
			var ab := Rect2(cr.end.x - 68.0, cr.position.y + 12.0, 56.0, 18.0)
			draw_rect(ab, Color(0.05, 0.12, 0.08, 0.95))
			draw_rect(ab, cc, false, 1.2)
			_t(ab.position + Vector2(0, 13), "ACTIVE", 9, cc, HORIZONTAL_ALIGNMENT_CENTER, ab.size.x, true)

	# Card 1: Solo content
	var r0: Rect2 = _card_rect(0)
	draw_multiline_string(Art.font_ui, r0.position + Vector2(14, 70), "Play completely offline with instant pause, full 10-Act Story, 5 Story Difficulties, 12 Hero Classes & 10 Save Slots.", HORIZONTAL_ALIGNMENT_LEFT, r0.size.x - 28, 11, 4, Color(0.84, 0.84, 0.86))
	var sb: Rect2 = _solo_btn_rect()
	var sh: bool = sb.has_point(mp)
	draw_rect(sb, Color(0.10, 0.24, 0.30, 0.98) if sh else Color(0.06, 0.14, 0.18, 0.95))
	draw_rect(sb, CYAN_MP, false, 1.5)
	_t(sb.position + Vector2(0, 22), "Play Solo (Offline)" if net.mode == "solo" else "Switch Back to Solo", 12, Color(0.75, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, sb.size.x, true)

	# Card 2: Host Co-Op content
	var r1: Rect2 = _card_rect(1)
	var lan_s: String = "%s:%d" % [net.local_lan_ip(), net.port]
	_t(r1.position + Vector2(14, 70), "Your LAN Address:", 11, Color(0.78, 0.82, 0.86))
	_t(r1.position + Vector2(14, 88), lan_s, 14, EMERALD, HORIZONTAL_ALIGNMENT_LEFT, r1.size.x - 28, true)
	_t(r1.position + Vector2(14, 108), "Same PC test: 127.0.0.1:%d" % net.port, 10, Color(0.72, 0.76, 0.82))
	var hb: Rect2 = _host_btn_rect()
	var hh: bool = hb.has_point(mp)
	draw_rect(hb, Color(0.32, 0.10, 0.10, 0.98) if (net.is_host() and hh) else (Color(0.22, 0.08, 0.08, 0.94) if net.is_host() else (Color(0.10, 0.28, 0.16, 0.98) if hh else Color(0.06, 0.18, 0.11, 0.95))))
	draw_rect(hb, Color(1.0, 0.42, 0.35) if net.is_host() else EMERALD, false, 1.5)
	_t(hb.position + Vector2(0, 22), "Stop Hosting (Go Solo)" if net.is_host() else "Host Co-Op Server", 12, Color(1.0, 0.82, 0.78) if net.is_host() else Color(0.72, 1.0, 0.82), HORIZONTAL_ALIGNMENT_CENTER, hb.size.x, true)
	var cb: Rect2 = _copy_btn_rect()
	var ch_b: bool = cb.has_point(mp)
	draw_rect(cb, Color(0.16, 0.18, 0.22, 0.96) if ch_b else Color(0.08, 0.08, 0.11, 0.92))
	draw_rect(cb, GOLD_HI if (ch_b or copy_flash > 0.0) else GOLD_DIM, false, 1.3)
	_t(cb.position + Vector2(0, 20), "✓ Copied %s!" % lan_s if copy_flash > 0.0 else "Copy Host IP:Port", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, cb.size.x, true)

	# Card 3: Join Co-Op content
	var r2: Rect2 = _card_rect(2)
	_t(r2.position + Vector2(14, 70), "Enter Host IP & Port:", 11, Color(0.84, 0.82, 0.88), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_t(r2.position + Vector2(14, 96), "Host IP:", 10, Color(0.75, 0.75, 0.82))
	_t(r2.position + Vector2(190, 96), "Port:", 10, Color(0.75, 0.75, 0.82))
	ip_edit.position = Vector2(r2.position.x + 14.0, r2.position.y + 104.0)
	ip_edit.size = Vector2(168.0, 30.0)
	port_edit.position = Vector2(r2.position.x + 190.0, r2.position.y + 104.0)
	port_edit.size = Vector2(r2.size.x - 204.0, 30.0)
	var jb: Rect2 = _join_btn_rect()
	var jh: bool = jb.has_point(mp)
	draw_rect(jb, Color(0.24, 0.12, 0.34, 0.98) if jh else Color(0.14, 0.08, 0.22, 0.95))
	draw_rect(jb, Color(0.86, 0.56, 1.0), false, 1.5)
	_t(jb.position + Vector2(0, 22), "Connecting..." if net.connecting else "Join Co-Op Party", 12, Color(0.95, 0.82, 1.0), HORIZONTAL_ALIGNMENT_CENTER, jb.size.x, true)

	# Bottom-Left: Connected Party List (up to 4 Heroes + Duel & Trade buttons!)
	var pr_box := Rect2(24.0, 322.0, 412.0, 194.0)
	draw_rect(pr_box, Color(0.055, 0.052, 0.075, 0.94))
	draw_rect(pr_box, GOLD_DIM, false, 1.2)
	_t(pr_box.position + Vector2(12, 22), "PARTY HEROES  (%d / %d)  ·  DUEL & TRADE" % [net.party_count(), NetCoop.MAX_PLAYERS], 12, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var members: Array = _party_members()
	for mi in mini(4, members.size()):
		var mem: Dictionary = members[mi]
		var pid_m: int = int(mem["pid"])
		var prof: Dictionary = mem["prof"]
		var cid_m: String = String(prof.get("cls_id", "sorcerer"))
		var cname_m: String = Data.CLASSES.get(cid_m, {}).get("name", "Hero")
		var mr: Rect2 = _member_row_rect(mi)
		draw_rect(mr, Color(0.085, 0.08, 0.115, 0.94))
		draw_rect(Rect2(mr.position, Vector2(4.0, mr.size.y)), mem["col"])
		var port_t: Texture2D = Art.portraits.get(cid_m, null)
		if port_t != null:
			draw_texture_rect(port_t, Rect2(mr.position + Vector2(8, 3), Vector2(26, 26)), false)
		var name_w: float = 216.0 if pid_m > 0 else 248.0
		_t(mr.position + Vector2(42, 20), "%s · Lv%d %s" % [String(prof.get("hero_name", "Hero")), int(prof.get("level", 1)), cname_m], 11, Color(0.95, 0.93, 0.88), HORIZONTAL_ALIGNMENT_LEFT, name_w, true)
		if pid_m > 0:
			var dr: Rect2 = _member_duel_rect(mi)
			var dh: bool = dr.has_point(mp)
			draw_rect(dr, Color(0.36, 0.08, 0.08, 0.98) if dh else Color(0.18, 0.06, 0.07, 0.95))
			draw_rect(dr, CRIMSON, false, 1.3)
			_t(dr.position + Vector2(0, 16), "Duel", 10, Color(1.0, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x, true)
			var tr: Rect2 = _member_trade_rect(mi)
			var th_b: bool = tr.has_point(mp)
			draw_rect(tr, Color(0.26, 0.20, 0.08, 0.98) if th_b else Color(0.14, 0.11, 0.06, 0.95))
			draw_rect(tr, GOLD_HI, false, 1.3)
			_t(tr.position + Vector2(0, 16), "Trade", 10, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)
		else:
			_t(mr.position + Vector2(0, 20), String(mem["role"]), 10, mem["col"], HORIZONTAL_ALIGNMENT_RIGHT, mr.size.x - 10.0, true)

	# Bottom-Right: Live Party Chat & Co-Op Guide
	var ch_box := Rect2(448.0, 322.0, 408.0, 194.0)
	draw_rect(ch_box, Color(0.055, 0.052, 0.075, 0.94))
	draw_rect(ch_box, GOLD_DIM, false, 1.2)
	_t(ch_box.position + Vector2(12, 22), "CO-OP PARTY CHAT  &  GUIDE", 12, CYAN_MP, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var chat_lines: Array = net.chat_history
	if chat_lines.is_empty():
		draw_multiline_string(Art.font_ui, ch_box.position + Vector2(12, 46), "• Host clicks 'Host Co-Op Server' & shares LAN/Online IP.\n• Friends enter IP + Port 24565 and click 'Join Co-Op Party'.\n• All players share the exact 3D Dungeon, Bosses & Shrines!\n• Bring any of your 10 Saved Characters — zero save resets.", HORIZONTAL_ALIGNMENT_LEFT, ch_box.size.x - 24, 11, 5, Color(0.78, 0.80, 0.84))
	else:
		var start_c: int = maxi(0, chat_lines.size() - 6)
		for ci2 in range(start_c, chat_lines.size()):
			var cl: Dictionary = chat_lines[ci2]
			var row_y: float = ch_box.position.y + 44.0 + (ci2 - start_c) * 18.0
			_t(Vector2(ch_box.position.x + 12, row_y), "[%s] %s" % [cl["sender"], cl["text"]], 10, cl["col"], HORIZONTAL_ALIGNMENT_LEFT, ch_box.size.x - 24)
	chat_edit.position = Vector2(ch_box.position.x + 10.0, ch_box.end.y - 38.0)
	chat_edit.size = Vector2(ch_box.size.x - 96.0, 30.0)
	var sbr: Rect2 = _chat_send_rect()
	sbr.position = Vector2(ch_box.end.x - 80.0, ch_box.end.y - 38.0)
	var sbh: bool = sbr.has_point(mp)
	draw_rect(sbr, Color(0.12, 0.24, 0.30, 0.98) if sbh else Color(0.07, 0.14, 0.18, 0.94))
	draw_rect(sbr, CYAN_MP, false, 1.3)
	_t(sbr.position + Vector2(0, 20), "Send", 11, CYAN_MP, HORIZONTAL_ALIGNMENT_CENTER, sbr.size.x, true)

	# Footer buttons
	var f0: Rect2 = _footer_btn_rect(0)
	var f0h: bool = f0.has_point(mp)
	draw_rect(f0, Color(0.16, 0.14, 0.20, 0.96) if f0h else Color(0.08, 0.07, 0.11, 0.92))
	draw_rect(f0, GOLD_HI if f0h else GOLD_DIM, false, 1.4)
	_t(f0.position + Vector2(0, 22), "Heroes (%d/10)" % Settings.saved_hero_count(), 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, f0.size.x, true)

	var f1: Rect2 = _footer_btn_rect(1)
	var f1h: bool = f1.has_point(mp)
	var in_da: bool = bool(game.duel_arena_mode)
	draw_rect(f1, Color(0.30, 0.08, 0.08, 0.98) if f1h else Color(0.16, 0.05, 0.06, 0.94))
	draw_rect(f1, CRIMSON, false, 1.5)
	_t(f1.position + Vector2(0, 22), "Exit Duel Arena" if in_da else "Enter Duel Arena", 11, Color(1.0, 0.84, 0.78), HORIZONTAL_ALIGNMENT_CENTER, f1.size.x, true)

	var f2: Rect2 = _footer_btn_rect(2)
	var f2h: bool = f2.has_point(mp)
	draw_rect(f2, Color(0.24, 0.16, 0.08, 0.96) if f2h else Color(0.11, 0.08, 0.06, 0.92))
	draw_rect(f2, GOLD_HI if f2h else GOLD_DIM, false, 1.4)
	_t(f2.position + Vector2(0, 22), "[L] Rankings", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, f2.size.x, true)

	var f3: Rect2 = _footer_btn_rect(3)
	var f3h: bool = f3.has_point(mp)
	draw_rect(f3, Color(0.22, 0.10, 0.10, 0.96) if (net.is_multiplayer() and f3h) else Color(0.08, 0.07, 0.10, 0.90))
	draw_rect(f3, Color(1.0, 0.45, 0.36) if net.is_multiplayer() else GOLD_DIM, false, 1.4)
	_t(f3.position + Vector2(0, 22), "Leave Co-Op → Solo" if net.is_multiplayer() else "In Solo Mode", 11, Color(1.0, 0.78, 0.74) if net.is_multiplayer() else Color(0.65, 0.68, 0.72), HORIZONTAL_ALIGNMENT_CENTER, f3.size.x, true)

	var f4: Rect2 = _footer_btn_rect(4)
	var f4h: bool = f4.has_point(mp)
	draw_rect(f4, Color(0.18, 0.14, 0.20, 0.96) if f4h else Color(0.08, 0.07, 0.10, 0.92))
	draw_rect(f4, GOLD_HI if f4h else GOLD_DIM, false, 1.5)
	_t(f4.position + Vector2(0, 22), "Close [ESC / N]", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, f4.size.x, true)
