class_name SkillsUI
extends Control
## Interactive Diablo-style Skill Book, Skill Points (Rank 1-5) & Custom 4-Slot Skill Loadout ([J]).
## Lets players spend/refund Skill Points on any of their class's 7-8 skills and freely assign
## any skill to LMB, RMB, [1], or [2].

var game
const PANEL := Vector2(940, 616)
const IRON_DARK := Color(0.05, 0.044, 0.06, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.88, 0.74, 0.44, 0.98)
const SLOT_KEYS: Array = ["LMB", "RMB", "1", "2"]


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		_center()
		if game.inv != null: game.inv.visible = false
		if game.stats_ui != null: game.stats_ui.visible = false
		if game.shop != null: game.shop.visible = false
		if game.settings_ui != null: game.settings_ui.visible = false
		if game.waypoint_ui != null: game.waypoint_ui.visible = false
		if game.creator_ui != null: game.creator_ui.visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")
	queue_redraw()


func close() -> void:
	visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _pool() -> Array:
	if game == null or game.player == null:
		return []
	return Data.CLASS_SKILL_POOLS.get(game.player.cls_id, [])


func _card_rect(i: int) -> Rect2:
	var col: int = i % 2
	var row: int = i / 2
	var w: float = (PANEL.x - 60.0) * 0.5
	return Rect2(24.0 + col * (w + 12.0), 152.0 + row * 102.0, w, 94.0)


func _rank_btn_rect(i: int, plus: bool) -> Rect2:
	var r: Rect2 = _card_rect(i)
	return Rect2(r.end.x - (34.0 if plus else 108.0), r.position.y + 8.0, 26.0, 24.0)


func _assign_btn_rect(i: int, slot: int) -> Rect2:
	var r: Rect2 = _card_rect(i)
	var bw: float = 48.0
	return Rect2(r.end.x - 10.0 - (4 - slot) * (bw + 4.0), r.end.y - 28.0, bw, 22.0)


func _footer_rect(i: int) -> Rect2:
	var gap: float = 12.0
	var bw: float = (PANEL.x - 48.0 - gap * 3.0) / 4.0
	return Rect2(24.0 + i * (bw + gap), PANEL.y - 48.0, bw, 34.0)


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible or game == null or game.player == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		var p = game.player
		var pool: Array = _pool()
		for i in pool.size():
			var sid: String = pool[i]
			if _rank_btn_rect(i, false).has_point(pos):
				if p.downgrade_skill(sid):
					game.sfx.play("click")
				accept_event(); queue_redraw(); return
			if _rank_btn_rect(i, true).has_point(pos):
				if p.upgrade_skill(sid):
					game.sfx.play("buff", -6.0)
				accept_event(); queue_redraw(); return
			for s in 4:
				if _assign_btn_rect(i, s).has_point(pos):
					if p.assign_skill(s, sid):
						game.sfx.play("pickup", -5.0)
						game.hud.log_msg("Assigned %s → [%s]" % [Data.SKILLS[sid]["name"], SLOT_KEYS[s]], Data.SKILLS[sid]["color"])
					accept_event(); queue_redraw(); return
		if _footer_rect(0).has_point(pos):
			p.respec_skills()
			game.sfx.play("click")
			game.hud.log_msg("All Skill Points Refunded!", GOLD_HI)
			accept_event(); queue_redraw(); return
		if _footer_rect(1).has_point(pos):
			if p.skill_points <= 0:
				game.sfx.play("click")
				game.hud.log_msg("No Skill Points left — level up to earn more!", Color(0.84, 0.82, 0.78))
			else:
				var res: Dictionary = p.auto_spend_random_skills()
				var spent: int = int(res.get("spent", 0))
				var upg: Dictionary = res.get("upgraded", {})
				if spent > 0:
					game.sfx.play("levelup", -4.0)
					game.vfx.ring(p.position, 0.4, 3.8, 0.4, Color(0.32, 0.96, 0.78))
					game.hud.log_msg("Auto-Added +%d Random Skill Pts across %d skills!" % [spent, upg.size()], Color(0.38, 1.0, 0.82))
				else:
					game.sfx.play("click")
					game.hud.log_msg("All class skills are already Max Rank (5/5)!", Color(1.0, 0.88, 0.42))
			accept_event(); queue_redraw(); return
		if _footer_rect(2).has_point(pos):
			game.save_all(true)
			accept_event(); queue_redraw(); return
		if _footer_rect(3).has_point(pos):
			game.save_all(false)
			close()
			accept_event(); return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw() -> void:
	if not visible or game == null or game.player == null:
		return
	var p = game.player
	var mp: Vector2 = get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 96), Color(0.085, 0.068, 0.11, 0.95))
	draw_rect(Rect2(0, 0, PANEL.x, 3), Color(0.95, 0.72, 0.28))
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.22), false, 1.0)
	draw_line(Vector2(18, 96), Vector2(PANEL.x - 18, 96), GOLD_DIM, 1.5)

	_t(Vector2(0, 36), "SKILL BOOK  &  SKILL POINTS", 26, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 58), "%s  ·  %s  ·  Each Rank adds +10%% Skill Damage, -3%% Cooldown & -3%% Cost" % [p.hero_name, p.cls["name"]], 12, Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)
	var sp_col: Color = Color(1.0, 0.86, 0.32) if p.skill_points > 0 else Color(0.75, 0.74, 0.76)
	_t(Vector2(0, 82), "Available Skill Points: %d     ·     Earn +1 Skill Point every Level Up" % p.skill_points, 14, sp_col, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	# Current 4-Slot Active Loadout Ribbon
	var slot_w: float = (PANEL.x - 72.0) / 4.0
	for s in 4:
		var sid_eq: String = p.skill_ids[s]
		var sk_eq: Dictionary = Data.SKILLS[sid_eq]
		var sr := Rect2(24.0 + s * (slot_w + 8.0), 104.0, slot_w, 38.0)
		draw_rect(sr, Color(0.08, 0.072, 0.105, 0.94))
		draw_rect(sr, sk_eq["color"], false, 1.4)
		var itex: Texture2D = Art.skill_icons.get(sid_eq, null)
		if itex != null:
			draw_texture_rect(itex, Rect2(sr.position + Vector2(5, 5), Vector2(28, 28)), false)
		_t(sr.position + Vector2(40, 17), "[%s]  %s" % [SLOT_KEYS[s], sk_eq["name"]], 11, sk_eq["color"].lightened(0.18), HORIZONTAL_ALIGNMENT_LEFT, slot_w - 46, true)
		_t(sr.position + Vector2(40, 31), "Rank %d/5  ·  +%d%% Dmg" % [p.skill_rank(sid_eq), (p.skill_rank(sid_eq) - 1) * 10], 10, Color(0.84, 0.82, 0.78))

	# All 7-8 Selectable Class Skills
	var pool: Array = _pool()
	for i in pool.size():
		var sid: String = pool[i]
		var sk: Dictionary = Data.SKILLS[sid]
		var r: Rect2 = _card_rect(i)
		var rk: int = p.skill_rank(sid)
		var eq_slot: int = p.skill_ids.find(sid)
		var col: Color = sk["color"]
		draw_rect(r, Color(0.11, 0.095, 0.14, 0.96) if eq_slot >= 0 else Color(0.068, 0.062, 0.088, 0.92))
		draw_rect(Rect2(r.position, Vector2(5.0, r.size.y)), col if eq_slot >= 0 else col.darkened(0.3))
		draw_rect(r, col if eq_slot >= 0 else GOLD_DIM, false, 1.8 if eq_slot >= 0 else 1.1)

		var icon_r := Rect2(r.position + Vector2(12, 12), Vector2(44, 44))
		var tex: Texture2D = Art.skill_icons.get(sid, null)
		if tex != null:
			draw_texture_rect(tex, icon_r, false)
		else:
			draw_rect(icon_r, col.darkened(0.35))
		draw_rect(icon_r, GOLD_HI if eq_slot >= 0 else GOLD_DIM, false, 1.4)

		_t(r.position + Vector2(64, 24), sk["name"], 14, col.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		var cost_v: int = int(roundf(float(sk.get("cost", 0.0)) * p.skill_cost_mult(sid)))
		var cd_v: float = float(sk.get("cd", 0.0)) * p.cd_mult() * p.skill_cd_mult(sid)
		var meta_s: String = "Cost %d  ·  CD %.1fs  ·  +%d%% Dmg" % [cost_v, cd_v, (rk - 1) * 10]
		_t(r.position + Vector2(64, 40), meta_s, 10, Color(0.9, 0.85, 0.72), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		draw_multiline_string(Art.font_ui, r.position + Vector2(64, 55), sk["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 74, 10, 2, Color(0.8, 0.8, 0.82))

		# Rank [-] Rk/5 [+] controls (top-right of card)
		var bm: Rect2 = _rank_btn_rect(i, false)
		var bp: Rect2 = _rank_btn_rect(i, true)
		var can_m: bool = rk > 1
		var can_p: bool = p.skill_points > 0 and rk < 5
		draw_rect(bm, Color(0.2, 0.14, 0.14, 0.96) if (can_m and bm.has_point(mp)) else Color(0.08, 0.07, 0.1, 0.85))
		draw_rect(bm, GOLD_HI if (can_m and bm.has_point(mp)) else (GOLD_DIM if can_m else Color(0.25, 0.24, 0.28, 0.5)), false, 1.2)
		_t(bm.position + Vector2(0, 17), "-", 13, GOLD_HI if can_m else Color(0.4, 0.4, 0.44), HORIZONTAL_ALIGNMENT_CENTER, bm.size.x, true)
		_t(Vector2(bm.end.x, bm.position.y + 17), "R%d/5" % rk, 11, Color(1.0, 0.88, 0.4) if rk > 1 else Color(0.88, 0.86, 0.82), HORIZONTAL_ALIGNMENT_CENTER, bp.position.x - bm.end.x, true)
		draw_rect(bp, Color(0.14, 0.24, 0.14, 0.96) if (can_p and bp.has_point(mp)) else Color(0.08, 0.07, 0.1, 0.85))
		draw_rect(bp, Color(0.45, 1.0, 0.58) if can_p else Color(0.25, 0.24, 0.28, 0.5), false, 1.2)
		_t(bp.position + Vector2(0, 17), "+", 13, Color(0.55, 1.0, 0.65) if can_p else Color(0.4, 0.4, 0.44), HORIZONTAL_ALIGNMENT_CENTER, bp.size.x, true)

		# Assign to [LMB] [RMB] [1] [2] buttons
		_t(r.position + Vector2(12, r.size.y - 12), "ASSIGN:", 10, GOLD_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		for s in 4:
			var ar: Rect2 = _assign_btn_rect(i, s)
			var is_cur: bool = (eq_slot == s)
			var ah: bool = ar.has_point(mp)
			draw_rect(ar, Color(0.22, 0.16, 0.08, 0.98) if is_cur else (Color(0.16, 0.14, 0.22, 0.96) if ah else Color(0.07, 0.065, 0.09, 0.9)))
			draw_rect(ar, GOLD_HI if (is_cur or ah) else GOLD_DIM, false, 1.4 if is_cur else 1.0)
			_t(ar.position + Vector2(0, 15), SLOT_KEYS[s], 10, GOLD_HI if (is_cur or ah) else Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, true)

	# Footer Buttons (4 evenly spaced buttons including Auto Add Random Skills!)
	var has_sp: bool = p.skill_points > 0
	var auto_lbl: String = ("Auto Random Skills (+%d)" % p.skill_points) if has_sp else "Auto Random Skills"
	var auto_col: Color = Color(0.32, 0.96, 0.78) if has_sp else Color(0.45, 0.50, 0.56)
	var fbtns: Array = [
		["Reset Skill Points", GOLD_DIM, false],
		[auto_lbl, auto_col, has_sp],
		["Save Skill Loadout", Color(0.45, 0.96, 0.58), false],
		["Close [ESC / J]", GOLD_HI, false],
	]
	for fi in 4:
		var fr: Rect2 = _footer_rect(fi)
		var fh: bool = fr.has_point(mp)
		var glow_bg: bool = bool(fbtns[fi][2])
		var bg_c: Color = Color(0.10, 0.24, 0.20, 0.96) if (glow_bg and not fh) else (Color(0.18, 0.14, 0.2, 0.96) if fh else Color(0.08, 0.07, 0.1, 0.92))
		draw_rect(fr, bg_c)
		draw_rect(fr, GOLD_HI if fh else fbtns[fi][1], false, 1.8 if (glow_bg or fh) else 1.4)
		var txt_c: Color = Color(0.68, 1.0, 0.92) if glow_bg else (GOLD_HI if fh else Color(0.92, 0.9, 0.85))
		_t(fr.position + Vector2(0, 22), fbtns[fi][0], 12, txt_c, HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, true)
