class_name StatsUI
extends Control
## Interactive Custom Hero Stats & Live Combat Breakdown modal (toggle with [U] or HUD button).
## Lets players freely invest, refund, preset, or respec 6 core RPG attributes at any time.

var game
var crystal_msg: String = ""
var crystal_msg_col: Color = Color(0.52, 0.92, 1.0)
const PANEL := Vector2(840, 608)
const IRON_DARK := Color(0.05, 0.044, 0.06, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.88, 0.74, 0.44, 0.98)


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


func _stat_row_rect(i: int) -> Rect2:
	return Rect2(24.0, 114.0 + i * 56.0, 446.0, 48.0)


func _stat_btn_rect(i: int, which: int) -> Rect2:
	# which: 0 = [-], 1 = [+1], 2 = [+5]
	var r: Rect2 = _stat_row_rect(i)
	match which:
		0: return Rect2(r.end.x - 122.0, r.position.y + 9.0, 32.0, 30.0)
		1: return Rect2(r.end.x - 84.0, r.position.y + 9.0, 36.0, 30.0)
		_: return Rect2(r.end.x - 42.0, r.position.y + 9.0, 36.0, 30.0)


func _preset_rect(i: int) -> Rect2:
	var w: float = (446.0 - 24.0) / 5.0
	return Rect2(24.0 + i * (w + 6.0), 462.0, w, 30.0)


func _crystal_btn_rect(i: int) -> Rect2:
	# 0 = Buy 1 Crystal (60g), 1 = Roll Random Crystal Stat (1 Crystal)
	if i == 0:
		return Rect2(486.0, 500.0, 158.0, 36.0)
	return Rect2(650.0, 500.0, 166.0, 36.0)


func _footer_rect(i: int) -> Rect2:
	match i:
		0: return Rect2(24.0, PANEL.y - 52.0, 214.0, 36.0) # Respec All (Free)
		1: return Rect2(252.0, PANEL.y - 52.0, 218.0, 36.0) # Save Hero Stats
		_: return Rect2(PANEL.x - 244.0, PANEL.y - 52.0, 220.0, 36.0) # Close [ESC/U]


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
		for i in HeroCustom.STAT_ORDER.size():
			var k: String = HeroCustom.STAT_ORDER[i]
			if _stat_btn_rect(i, 0).has_point(pos):
				if p.refund_stat(k, 1):
					game.sfx.play("click")
				accept_event(); queue_redraw(); return
			if _stat_btn_rect(i, 1).has_point(pos):
				if p.spend_stat(k, 1):
					game.sfx.play("buff", -8.0)
				accept_event(); queue_redraw(); return
			if _stat_btn_rect(i, 2).has_point(pos):
				if p.spend_stat(k, 5):
					game.sfx.play("buff", -6.0)
				accept_event(); queue_redraw(); return
		for pi in HeroCustom.STAT_PRESETS.size():
			if _preset_rect(pi).has_point(pos):
				p.apply_stat_preset(pi)
				game.sfx.play("buff", -5.0)
				accept_event(); queue_redraw(); return
		if _crystal_btn_rect(0).has_point(pos):
			if p.gold < Data.CRYSTAL_PRICE_SINGLE:
				crystal_msg = "Need %d Gold to buy 1 Arcane Crystal!" % Data.CRYSTAL_PRICE_SINGLE
				crystal_msg_col = Color(1.0, 0.42, 0.36)
			else:
				p.gold -= Data.CRYSTAL_PRICE_SINGLE
				p.crystals += 1
				game.sfx.play("pickup")
				game.save_all(false)
				crystal_msg = "Bought +1 Crystal! (Now: %d)" % p.crystals
				crystal_msg_col = Color(0.52, 0.92, 1.0)
			accept_event(); queue_redraw(); return
		if _crystal_btn_rect(1).has_point(pos):
			if p.crystals <= 0:
				crystal_msg = "No Crystals! Click 'Buy Crystal (60g)' or loot foes!"
				crystal_msg_col = Color(1.0, 0.42, 0.36)
			else:
				var res: Dictionary = p.roll_crystal_stat()
				if not res.is_empty():
					crystal_msg = "[%s] Permanent %s!" % [res["tier"], res["text"]]
					crystal_msg_col = res["color"]
			accept_event(); queue_redraw(); return
		if _footer_rect(0).has_point(pos):
			p.respec_stats()
			game.sfx.play("click")
			accept_event(); queue_redraw(); return
		if _footer_rect(1).has_point(pos):
			game.save_all(true)
			accept_event(); queue_redraw(); return
		if _footer_rect(2).has_point(pos):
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
	draw_rect(Rect2(0, 0, PANEL.x, 98), Color(0.085, 0.07, 0.1, 0.94))
	draw_rect(Rect2(0, 0, PANEL.x, 3), GOLD_HI)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.22), false, 1.0)
	draw_line(Vector2(18, 98), Vector2(PANEL.x - 18, 98), GOLD_DIM, 1.5)

	_t(Vector2(0, 38), "CUSTOM HERO STATS", 26, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 62), "%s  ·  Lv %d %s (%s)  ·  Earn +%d Pts every Level Up" % [p.hero_name, p.level, p.cls["name"], p.build["name"], HeroCustom.LEVEL_STAT_POINTS], 12, Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)
	var pt_col: Color = Color(0.45, 1.0, 0.58) if p.stat_points > 0 else Color(0.76, 0.74, 0.74)
	_t(Vector2(0, 86), "Stat Pts: %d   ·   Invested: %d   ·   Arcane Crystals: %d   ·   Crystal Rolls: %d   ·   Gold: %d" % [p.stat_points, HeroCustom.total_spent(p.custom_stats), p.crystals, p.crystal_rolls, p.gold], 12, pt_col, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	# Left Column: 6 Customizable RPG Attributes
	for i in HeroCustom.STAT_ORDER.size():
		var k: String = HeroCustom.STAT_ORDER[i]
		var sd: Dictionary = HeroCustom.STAT_DEFS[k]
		var val: int = int(p.custom_stats.get(k, 0))
		var r: Rect2 = _stat_row_rect(i)
		var col: Color = sd["col"]
		draw_rect(r, Color(0.075, 0.068, 0.095, 0.92))
		draw_rect(Rect2(r.position, Vector2(5.0, r.size.y)), col)
		draw_rect(r, Color(col.r, col.g, col.b, 0.55), false, 1.3)
		_t(r.position + Vector2(14, 21), "%s  (%s)" % [sd["name"], sd["tag"]], 14, col.lightened(0.16), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_t(r.position + Vector2(14, 39), sd["desc"], 10, Color(0.78, 0.78, 0.8))
		# Current value badge
		var vr := Rect2(r.end.x - 166.0, r.position.y + 9.0, 38.0, 30.0)
		draw_rect(vr, Color(0.04, 0.035, 0.055, 0.96))
		draw_rect(vr, col, false, 1.2)
		_t(vr.position + Vector2(0, 21), "%d" % val, 15, Color(1, 0.97, 0.9), HORIZONTAL_ALIGNMENT_CENTER, vr.size.x, true)
		# [-] [+1] [+5] buttons
		var blbls: Array = ["-", "+1", "+5"]
		for bi in 3:
			var br: Rect2 = _stat_btn_rect(i, bi)
			var enabled: bool = (val > 0) if bi == 0 else (p.stat_points > 0)
			var bh: bool = enabled and br.has_point(mp)
			draw_rect(br, Color(0.22, 0.16, 0.12, 0.96) if bh else (Color(0.11, 0.095, 0.13, 0.92) if enabled else Color(0.05, 0.045, 0.06, 0.7)))
			draw_rect(br, GOLD_HI if bh else (GOLD_DIM if enabled else Color(0.25, 0.23, 0.26, 0.5)), false, 1.3)
			_t(br.position + Vector2(0, 20), blbls[bi], 12, GOLD_HI if enabled else Color(0.42, 0.4, 0.44), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true)

	# 5 Quick Stat Presets
	_t(Vector2(24, 456), "QUICK STAT PRESETS:", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	for pi in HeroCustom.STAT_PRESETS.size():
		var pr: Rect2 = _preset_rect(pi)
		var ph: bool = pr.has_point(mp)
		draw_rect(pr, Color(0.18, 0.14, 0.22, 0.96) if ph else Color(0.08, 0.07, 0.1, 0.92))
		draw_rect(pr, GOLD_HI if ph else GOLD_DIM, false, 1.2)
		_t(pr.position + Vector2(0, 20), HeroCustom.STAT_PRESETS[pi]["name"], 10, GOLD_HI if ph else Color(0.88, 0.86, 0.82), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, true)

	# Right Column: Live Calculated Combat Stats Sheet + Mount/Pet/Crystal Random Stat Roller!
	var sr := Rect2(486.0, 114.0, PANEL.x - 510.0, 378.0)
	draw_rect(sr, Color(0.06, 0.055, 0.078, 0.94))
	draw_rect(sr, GOLD_DIM, false, 1.5)
	_t(sr.position + Vector2(0, 24), "LIVE COMBAT STATS", 14, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, true)
	draw_line(sr.position + Vector2(14, 34), Vector2(sr.end.x - 14, sr.position.y + 34), GOLD_DIM, 1.0)
	var arm: float = p.armor()
	var dmg_red: float = (arm / (arm + 60.0 + p.level * 12.0)) * 100.0
	var cdr_pct: float = (1.0 - p.cd_mult()) * 100.0
	var m_lbl: String = String(Data.MOUNTS[p.equipped_mount]["name"]) if (p.equipped_mount != "" and Data.MOUNTS.has(p.equipped_mount)) else "None (Shop)"
	var pet_lbl: String = String(Data.PETS[p.equipped_pet]["name"]) if (p.equipped_pet != "" and Data.PETS.has(p.equipped_pet)) else "None (Shop)"
	var lines: Array = [
		["Avg Hit Power", "%.0f" % p.avg_damage(), Color(1.0, 0.78, 0.42)],
		["Total Damage Bonus", "+%d%%" % int(roundf((p.dmg_mult() - 1.0) * 100.0)), Color(1.0, 0.56, 0.36)],
		["Critical Strike Chance", "%.1f%%" % p.crit_chance(), Color(1.0, 0.88, 0.35)],
		["Critical Strike Damage", "%d%%" % int(roundf(p.crit_mult() * 100.0)), Color(1.0, 0.74, 0.28)],
		["Attack Speed", "%d%%" % int(roundf(p.aspd_mult() * 100.0)), Color(0.45, 0.96, 0.62)],
		["Movement Speed", "%.1f m/s" % p.move_speed(), Color(0.55, 0.94, 0.78)],
		["Cooldown Reduction", "%.1f%%" % cdr_pct, Color(0.84, 0.58, 1.0)],
		["Maximum Life", "%d" % int(roundf(p.max_hp)), Color(0.98, 0.34, 0.34)],
		["Armor (Dmg Reduction)", "%d  (%.0f%%)" % [int(arm), dmg_red], Color(0.75, 0.84, 0.96)],
		["Gold & XP Find Bonus", "+%d%%" % int(roundf((p.gold_xp_mult() - 1.0) * 100.0)), Color(1.0, 0.86, 0.38)],
		["Active Mount [R]", m_lbl, Color(1.0, 0.82, 0.42)],
		["Active 3D Pet", pet_lbl, Color(0.42, 0.96, 0.62)],
		["Crystal Random Rolls", "%d Infusions" % p.crystal_rolls, Color(0.52, 0.92, 1.0)],
	]
	for li in lines.size():
		var ly: float = sr.position.y + 54.0 + li * 25.0
		if li % 2 == 0:
			draw_rect(Rect2(sr.position.x + 8, ly - 15, sr.size.x - 16, 22), Color(1, 1, 1, 0.03))
		_t(Vector2(sr.position.x + 14, ly), lines[li][0], 11, Color(0.82, 0.8, 0.78))
		_t(Vector2(sr.position.x, ly), lines[li][1], 11, lines[li][2], HORIZONTAL_ALIGNMENT_RIGHT, sr.size.x - 14, true)

	# Crystal Buy & Random Stat Roll Controls right beneath Live Stats!
	var cbtns: Array = [
		["Buy Crystal (%dg)" % Data.CRYSTAL_PRICE_SINGLE, Color(1.0, 0.84, 0.36)],
		["Roll Random Stat (1 Cry)", Color(0.45, 0.92, 1.0)],
	]
	for ci in 2:
		var cr: Rect2 = _crystal_btn_rect(ci)
		var ch: bool = cr.has_point(mp)
		draw_rect(cr, Color(0.14, 0.22, 0.28, 0.96) if ch else Color(0.06, 0.09, 0.13, 0.94))
		draw_rect(cr, cbtns[ci][1] if ch else Color(cbtns[ci][1].r, cbtns[ci][1].g, cbtns[ci][1].b, 0.7), false, 1.5)
		_t(cr.position + Vector2(0, 23), cbtns[ci][0], 11, cbtns[ci][1].lightened(0.15) if ch else cbtns[ci][1], HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)
	if crystal_msg != "":
		_t(Vector2(24, 526), crystal_msg, 12, crystal_msg_col, HORIZONTAL_ALIGNMENT_LEFT, 446.0, true)

	# Footer Buttons
	var fbtns: Array = [["Reset / Respec All", GOLD_DIM], ["Save Stats Now", Color(0.45, 0.96, 0.58)], ["Close [ESC / U]", GOLD_HI]]
	for fi in 3:
		var fr: Rect2 = _footer_rect(fi)
		var fh: bool = fr.has_point(mp)
		draw_rect(fr, Color(0.18, 0.14, 0.2, 0.96) if fh else Color(0.08, 0.07, 0.1, 0.92))
		draw_rect(fr, GOLD_HI if fh else fbtns[fi][1], false, 1.5)
		_t(fr.position + Vector2(0, 23), fbtns[fi][0], 13, GOLD_HI if fh else Color(0.92, 0.9, 0.85), HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, true)
