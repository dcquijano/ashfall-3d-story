class_name RankingsUI
extends Control
## Gothic Auto-Rankings & Deathmatch PvP Leaderboard Panel (toggle with [L]).
## Displays Overall Hero Power Rankings & PvP Deathmatch Elo Rankings, synced live with GitHub.

var game
var tab: int = 0 # 0: Eternal Power | 1: Season 1 (Ashen Curse) | 2: PvP Deathmatch Elo
var scroll_idx: int = 0

const PANEL := Vector2(940, 620)
const IRON_DARK := Color(0.045, 0.040, 0.058, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.92, 0.78, 0.44, 0.98)
const CYAN_HI := Color(0.42, 0.92, 1.0, 0.96)
const EMERALD := Color(0.38, 1.0, 0.62, 0.98)
const CRIMSON := Color(1.0, 0.34, 0.30, 0.98)
const VISIBLE_ROWS: int = 10


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(initial_tab: int = -1) -> void:
	if initial_tab >= 0:
		tab = clampi(initial_tab, 0, 2)
	scroll_idx = 0
	visible = true
	_center()
	if game != null:
		if game.inv != null: game.inv.visible = false
		if game.shop != null: game.shop.visible = false
		if game.settings_ui != null and game.settings_ui.visible: game.settings_ui.toggle()
		if game.mp_ui != null: game.mp_ui.close()
		if game.rankings != null:
			game.rankings.record_all_local_roster(game)
			game.rankings.fetch_github_rankings()
		if game.has_method("stop_player_move"):
			game.stop_player_move()
		if game.sfx != null:
			game.sfx.play("click")
	queue_redraw()


func close() -> void:
	visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _tab_rect(i: int) -> Rect2:
	var w: float = (PANEL.x - 72.0) / 3.0
	return Rect2(24.0 + i * (w + 12.0), 96.0, w, 32.0)


func _footer_btn(i: int) -> Rect2:
	match i:
		0: return Rect2(24.0, PANEL.y - 46.0, 204.0, 34.0)
		1: return Rect2(240.0, PANEL.y - 46.0, 204.0, 34.0)
		2: return Rect2(456.0, PANEL.y - 46.0, 224.0, 34.0)
		_: return Rect2(PANEL.x - 216.0, PANEL.y - 46.0, 192.0, 34.0)


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible or game == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_idx = maxi(0, scroll_idx - 1)
			accept_event()
			queue_redraw()
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var list_n: int = _active_list().size()
			scroll_idx = mini(maxi(0, list_n - VISIBLE_ROWS), scroll_idx + 1)
			accept_event()
			queue_redraw()
			return
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var pos: Vector2 = event.position
			for ti in 3:
				if _tab_rect(ti).has_point(pos):
					tab = ti
					scroll_idx = 0
					game.sfx.play("click")
					queue_redraw()
					accept_event()
					return
			if _footer_btn(0).has_point(pos):
				if game.rankings != null:
					game.rankings.record_all_local_roster(game)
					game.rankings.sync_github_now(true)
				game.sfx.play("buff")
				queue_redraw()
				accept_event()
				return
			if _footer_btn(1).has_point(pos):
				var repo: String = String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story"))
				if Rankings.is_valid_github_repo(repo):
					OS.shell_open("https://github.com/%s/blob/main/RANKINGS.md" % repo)
				game.sfx.play("click")
				accept_event()
				return
			if _footer_btn(2).has_point(pos):
				close()
				if game.settings_ui != null:
					game.settings_ui.toggle(1)
				accept_event()
				return
			if _footer_btn(3).has_point(pos):
				close()
				accept_event()
				return


func _active_list() -> Array:
	if game == null or game.rankings == null:
		return []
	if tab == 2:
		return game.rankings.get_ranked_pvp()
	if tab == 1:
		return game.rankings.get_seasonal_board(SeasonMgr.ACTIVE_SEASON_ID)
	return game.rankings.get_eternal_board()


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw() -> void:
	if not visible or game == null or game.rankings == null:
		return
	var mp: Vector2 = get_local_mouse_position()
	var rk = game.rankings
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 86), Color(0.075, 0.068, 0.11, 0.96))
	draw_rect(Rect2(0, 0, PANEL.x, 3), CRIMSON if tab == 1 else GOLD_HI)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.22), false, 1.0)
	draw_line(Vector2(18, 86), Vector2(PANEL.x - 18, 86), GOLD_DIM, 1.4)

	_t(Vector2(0, 36), "ASHFALL AUTO-RANKINGS  &  DEATHMATCH LEADERBOARD", 24, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 60), String(rk.sync_status), 12, rk.sync_color, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
	var repo: String = String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story"))
	_t(Vector2(0, 77), "GitHub Live Board: github.com/%s  ·  Auto-Updates on Level-Up, Boss Kills & PvP Deathmatch Duels" % repo, 10, Color(0.78, 0.80, 0.86), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	# 3 Separate Leaderboard Tabs (Eternal vs Season 1 vs PvP Elo)
	var t_info: Array = [
		["ETERNAL REALM RANKINGS", GOLD_HI],
		["SEASON 1 · ASHEN CURSE", Color(1.0, 0.44, 0.16)],
		["DEATHMATCH PvP (ELO)", CRIMSON],
	]
	for ti in 3:
		var tr: Rect2 = _tab_rect(ti)
		var act: bool = (tab == ti)
		var hov: bool = tr.has_point(mp)
		var tc: Color = t_info[ti][1]
		draw_rect(tr, Color(tc.r * 0.20, tc.g * 0.14, tc.b * 0.14, 0.96) if act else (Color(0.14, 0.12, 0.17, 0.94) if hov else Color(0.07, 0.065, 0.09, 0.92)))
		draw_rect(Rect2(tr.position, Vector2(tr.size.x, 3.0)), tc if act else Color(tc.r, tc.g, tc.b, 0.35))
		draw_rect(tr, tc if (act or hov) else GOLD_DIM, false, 1.8 if act else 1.2)
		_t(tr.position + Vector2(0, 21), t_info[ti][0], 13, Color.WHITE if act else (tc if hov else Color(0.84, 0.82, 0.78)), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)

	# Table Header
	var th_r := Rect2(24.0, 138.0, PANEL.x - 48.0, 28.0)
	draw_rect(th_r, Color(0.085, 0.078, 0.12, 0.96))
	draw_rect(th_r, GOLD_DIM, false, 1.2)
	if tab != 2:
		_t(th_r.position + Vector2(12, 19), "RANK", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, 54.0, true)
		_t(th_r.position + Vector2(72, 19), "HERO & CLASS", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, 240.0, true)
		_t(th_r.position + Vector2(328, 19), "TIER", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 110.0, true)
		_t(th_r.position + Vector2(446, 19), "LV / FLOOR", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 96.0, true)
		_t(th_r.position + Vector2(548, 19), "ACTS / WB", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 92.0, true)
		_t(th_r.position + Vector2(646, 19), "PVP W-L", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 96.0, true)
		_t(th_r.position + Vector2(752, 19), "POWER SCORE", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_RIGHT, 126.0, true)
	else:
		_t(th_r.position + Vector2(12, 19), "RANK", 11, CRIMSON, HORIZONTAL_ALIGNMENT_LEFT, 54.0, true)
		_t(th_r.position + Vector2(72, 19), "DUELIST & CLASS", 11, CRIMSON, HORIZONTAL_ALIGNMENT_LEFT, 240.0, true)
		_t(th_r.position + Vector2(328, 19), "PVP TIER", 11, CRIMSON, HORIZONTAL_ALIGNMENT_CENTER, 110.0, true)
		_t(th_r.position + Vector2(446, 19), "WINS - LOSSES", 11, CRIMSON, HORIZONTAL_ALIGNMENT_CENTER, 112.0, true)
		_t(th_r.position + Vector2(564, 19), "WIN RATE", 11, CRIMSON, HORIZONTAL_ALIGNMENT_CENTER, 88.0, true)
		_t(th_r.position + Vector2(658, 19), "BEST STREAK", 11, CRIMSON, HORIZONTAL_ALIGNMENT_CENTER, 96.0, true)
		_t(th_r.position + Vector2(760, 19), "ELO RATING", 11, CRIMSON, HORIZONTAL_ALIGNMENT_RIGHT, 118.0, true)

	# Rows
	var arr: Array = _active_list()
	var my_hid: String = game.player.hero_id if game.player != null else String(Settings.peek_save().get("hero_id", ""))
	if arr.is_empty():
		_t(Vector2(0, 320), "No ranked heroes yet — play Solo or Deathmatch Duel to appear automatically!", 15, Color(0.75, 0.78, 0.84), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
	else:
		var end_i: int = mini(arr.size(), scroll_idx + VISIBLE_ROWS)
		for row_k in range(scroll_idx, end_i):
			var idx_vis: int = row_k - scroll_idx
			var e: Dictionary = arr[row_k]
			var rank_n: int = row_k + 1
			var is_me: bool = (my_hid != "" and String(e.get("hero_id", "")) == my_hid)
			var rr := Rect2(24.0, 172.0 + idx_vis * 37.5, PANEL.x - 48.0, 34.0)
			var r_col: Color = Color(1.0, 0.84, 0.32) if rank_n == 1 else (Color(0.84, 0.88, 0.94) if rank_n == 2 else (Color(0.88, 0.58, 0.34) if rank_n == 3 else Color(0.76, 0.78, 0.82)))
			draw_rect(rr, Color(0.16, 0.13, 0.08, 0.95) if is_me else (Color(0.075, 0.072, 0.105, 0.92) if idx_vis % 2 == 0 else Color(0.058, 0.055, 0.082, 0.90)))
			draw_rect(Rect2(rr.position, Vector2(4.0, rr.size.y)), GOLD_HI if is_me else r_col)
			draw_rect(rr, GOLD_HI if is_me else Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.42), false, 1.4 if is_me else 1.0)
			_t(rr.position + Vector2(12, 22), "#%d" % rank_n, 14, r_col, HORIZONTAL_ALIGNMENT_LEFT, 52.0, true)
			var cid: String = String(e.get("cls_id", "sorcerer"))
			var ptex: Texture2D = Art.portraits.get(cid, null)
			if ptex != null:
				draw_texture_rect(ptex, Rect2(rr.position + Vector2(66, 4), Vector2(26, 26)), false)
			var cname: String = String(Data.CLASSES.get(cid, {}).get("name", "Hero"))
			var hlbl: String = "%s%s  (%s)" % [String(e.get("hero_name", "Hero")), " ★" if is_me else "", cname]
			_t(rr.position + Vector2(100, 22), hlbl, 12, GOLD_HI if is_me else Color(0.96, 0.94, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 222.0, true)
			var tinfo: Dictionary = Rankings.rank_tier(int(e.get("score", 0)), int(e.get("elo", 1000)))
			var tcol: Color = tinfo["color"]
			var tpill := Rect2(rr.position.x + 332.0, rr.position.y + 7.0, 102.0, 20.0)
			draw_rect(tpill, Color(tcol.r * 0.18, tcol.g * 0.16, tcol.b * 0.18, 0.94))
			draw_rect(tpill, tcol, false, 1.2)
			_t(tpill.position + Vector2(0, 14), String(tinfo["short"]), 10, tcol, HORIZONTAL_ALIGNMENT_CENTER, tpill.size.x, true)
			if tab != 2:
				_t(rr.position + Vector2(446, 22), "Lv %d · Fl %d" % [int(e.get("level", 1)), int(e.get("highest_floor", 1))], 11, Color(0.88, 0.88, 0.86), HORIZONTAL_ALIGNMENT_CENTER, 96.0)
				_t(rr.position + Vector2(548, 22), "%d/14 · %d" % [int(e.get("acts_cleared", 0)), int(e.get("world_boss_kills", 0))], 11, Color(0.84, 0.90, 0.86), HORIZONTAL_ALIGNMENT_CENTER, 92.0)
				var vtag: String = String(e.get("verified_status", "unverified")).to_upper()
				_t(rr.position + Vector2(646, 22), vtag, 10, EMERALD if vtag == "VERIFIED" else Color(0.78, 0.76, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 96.0, true)
				_t(rr.position + Vector2(752, 22), "%d" % int(e.get("score", 0)), 14, GOLD_HI, HORIZONTAL_ALIGNMENT_RIGHT, 126.0, true)
			else:
				var dw: int = int(e.get("duel_wins", 0))
				var dl: int = int(e.get("duel_losses", 0))
				var tot: int = dw + dl
				var wr: String = "%d%%" % int(roundf(float(dw) * 100.0 / float(tot))) if tot > 0 else "--"
				_t(rr.position + Vector2(446, 22), "%dW  -  %dL" % [dw, dl], 12, Color(0.95, 0.92, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 112.0, true)
				_t(rr.position + Vector2(564, 22), wr, 12, EMERALD if (tot > 0 and dw >= dl) else Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, 88.0, true)
				_t(rr.position + Vector2(658, 22), "%d Streak" % int(e.get("duel_best_streak", 0)), 11, Color(1.0, 0.82, 0.36), HORIZONTAL_ALIGNMENT_CENTER, 96.0)
				_t(rr.position + Vector2(760, 22), "%d ELO" % int(e.get("elo", 1000)), 14, CRIMSON.lightened(0.18), HORIZONTAL_ALIGNMENT_RIGHT, 118.0, true)

	# Scroll hint & personal rank summary
	var my_r: int = rk.get_hero_rank(my_hid, tab == 2) if my_hid != "" else -1
	var sum_s: String = ("Your Current Rank: #%d of %d Heroes   ·   Scroll wheel to browse" % [my_r, arr.size()]) if my_r > 0 else ("Total Ranked Heroes: %d   ·   Scroll wheel to browse" % arr.size())
	_t(Vector2(24, PANEL.y - 56), sum_s, 11, Color(0.84, 0.86, 0.90), HORIZONTAL_ALIGNMENT_LEFT, PANEL.x - 48.0, true)

	var f_defs: Array = [
		["Sync & Refresh GitHub", CYAN_HI],
		["View on GitHub Web", EMERALD],
		["GitHub Sync Config [O]", GOLD_HI],
		["Close [ESC / L]", GOLD_HI],
	]
	for fi in 4:
		var fr: Rect2 = _footer_btn(fi)
		var fh: bool = fr.has_point(mp)
		var fc: Color = f_defs[fi][1]
		draw_rect(fr, Color(fc.r * 0.22, fc.g * 0.20, fc.b * 0.22, 0.96) if fh else Color(0.08, 0.075, 0.11, 0.94))
		draw_rect(fr, fc if fh else GOLD_DIM, false, 1.5)
		_t(fr.position + Vector2(0, 22), f_defs[fi][0], 12, fc if fh else Color(0.92, 0.90, 0.86), HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, true)
