class_name Hud
extends Control
## Realistic dark-fantasy gothic HUD: shader-driven glass Health & Resource globes,
## sculpted wrought-iron action console, painted skill icons, circular compass minimap,
## ornate boss bar, and painted portrait class/build pickers.

var game
var hurt: float = 0.0
var banners: Array = []
var logs: Array = []
var help_t: float = 30.0
var target_ghost_id: int = 0
var target_ghost_frac: float = 1.0
var ui_time: float = 0.0
const KEY_LABELS: Array = ["LMB", "RMB", "1", "2"]

var hp_orb: ColorRect
var hp_mat: ShaderMaterial
var res_orb: ColorRect
var res_mat: ShaderMaterial
var mm_rect: TextureRect
var mm_mat: ShaderMaterial
var mm_view_tex: ImageTexture = null
var _mm_last_tile := Vector2i(-999, -999)
var _mm_last_rev: int = -1

const IRON_DARK := Color(0.055, 0.05, 0.058, 0.96)
const IRON_MID := Color(0.14, 0.125, 0.135, 0.98)
const IRON_EDGE := Color(0.36, 0.30, 0.23, 0.95)
const GOLD_HI := Color(0.84, 0.69, 0.40, 0.95)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.92)


func _ready() -> void:
	Art.ensure_loaded()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Glass liquid shader orbs (drawn beneath HUD overlays so bezel rings & text sit on top)
	var globe_sh: Shader = load("res://scripts/globe.gdshader")
	hp_orb = ColorRect.new()
	hp_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_orb.show_behind_parent = true
	if globe_sh != null:
		hp_mat = ShaderMaterial.new()
		hp_mat.shader = globe_sh
		hp_orb.material = hp_mat
	add_child(hp_orb)

	res_orb = ColorRect.new()
	res_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_orb.show_behind_parent = true
	if globe_sh != null:
		res_mat = ShaderMaterial.new()
		res_mat.shader = globe_sh
		res_orb.material = res_mat
	add_child(res_orb)

	# Circular compass minimap TextureRect (drawn beneath HUD overlays so compass ring & dots sit on top)
	mm_rect = TextureRect.new()
	mm_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_rect.show_behind_parent = true
	mm_rect.stretch_mode = TextureRect.STRETCH_SCALE
	var mm_sh: Shader = load("res://scripts/minimap_mask.gdshader")
	if mm_sh != null:
		mm_mat = ShaderMaterial.new()
		mm_mat.shader = mm_sh
		mm_rect.material = mm_mat
	add_child(mm_rect)


func show_banner(title: String, sub: String = "", replace_all: bool = false) -> void:
	if replace_all:
		banners.clear()
	banners.append({"t": title, "s": sub, "age": 0.0, "life": 3.2})
	if banners.size() > 2:
		banners.pop_front()


func log_msg(s: String, c: Color = Color.WHITE) -> void:
	logs.append({"s": s, "c": c, "age": 0.0})
	if logs.size() > 6:
		logs.pop_front()


func title_diff_rect(i: int) -> Rect2:
	var n: int = Data.DIFFICULTY_ORDER.size()
	var w: float = 192.0
	var h: float = 30.0
	var gap: float = 12.0
	var total_w: float = n * w + (n - 1) * gap
	var x0: float = size.x * 0.5 - total_w * 0.5
	return Rect2(x0 + i * (w + gap), 108.0, w, h)


func class_card_rect(i: int) -> Rect2:
	var cols: int = 4
	var w: float = 284.0
	var h: float = 162.0
	var gx: float = 16.0
	var gy: float = 10.0
	var total_w: float = cols * w + (cols - 1) * gx
	var x0: float = size.x * 0.5 - total_w * 0.5
	var y0: float = 162.0
	var c: int = i % cols
	var r: int = i / cols
	return Rect2(x0 + c * (w + gx), y0 + r * (h + gy), w, h)


func build_card_rect(i: int) -> Rect2:
	var w: float = 474.0
	var h: float = 386.0
	var gap: float = 34.0
	var total_w: float = w * 2.0 + gap
	return Rect2(size.x * 0.5 - total_w * 0.5 + i * (w + gap), 198.0, w, h)


func back_button_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 125.0, 610.0, 250.0, 42.0)


func title_mp_rect() -> Rect2:
	return Rect2(size.x - 404.0, 14.0, 150.0, 44.0)


func title_settings_rect() -> Rect2:
	return Rect2(size.x - 246.0, 14.0, 134.0, 44.0)


func title_exit_rect() -> Rect2:
	return Rect2(size.x - 104.0, 14.0, 88.0, 44.0)


func title_rankings_rect() -> Rect2:
	return Rect2(size.x - 246.0, 64.0, 230.0, 28.0)


func title_continue_rect() -> Rect2:
	return Rect2(16.0, 14.0, 232.0, 44.0)


func title_roster_rect() -> Rect2:
	if Settings.has_save():
		return Rect2(254.0, 14.0, 144.0, 44.0)
	return Rect2(16.0, 14.0, 214.0, 44.0)


func title_credits_rect() -> Rect2:
	return Rect2(size.x - 248.0, size.y - 34.0, 234.0, 28.0)


func _quest_tracker_visible() -> bool:
	if game == null or game.cur_act.is_empty():
		return false
	if game.duel_arena_mode:
		return false
	if game.world_boss_mode:
		return not game.boss_slain
	# Once this Chapter/Act's boss is defeated or Act is completed, hide the quest box cleanly
	if game.boss_slain or (game.floor_n <= Story.ACTS.size() and game.completed_acts.has(game.floor_n)):
		return false
	return true


func _right_dock_y0() -> float:
	return 324.0 if _quest_tracker_visible() else 202.0


func hud_tp_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0(), 242.0, 28.0)


func hud_skills_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 34.0, 242.0, 28.0)


func hud_cam_left_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 68.0, 48.0, 24.0)


func hud_cam_reset_rect() -> Rect2:
	return Rect2(size.x - 204.0, _right_dock_y0() + 68.0, 138.0, 24.0)


func hud_cam_right_rect() -> Rect2:
	return Rect2(size.x - 62.0, _right_dock_y0() + 68.0, 48.0, 24.0)


func hud_cam_mode_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 96.0, 242.0, 24.0)


func hud_map_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 124.0, 242.0, 26.0)


func hud_mount_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 154.0, 242.0, 26.0)


func hud_coop_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 184.0, 242.0, 26.0)


func hud_wb_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 214.0, 242.0, 26.0)


func hud_rankings_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 244.0, 242.0, 26.0)


func hud_hub_rect() -> Rect2:
	return Rect2(size.x - 256.0, _right_dock_y0() + 274.0, 242.0, 28.0)


func party_duel_rect(row_i: int) -> Rect2:
	var ry: float = 164.0 + row_i * 42.0
	return Rect2(14.0 + 248.0 - 96.0, ry + 3.0, 44.0, 16.0)


func party_trade_rect(row_i: int) -> Rect2:
	var ry: float = 164.0 + row_i * 42.0
	return Rect2(14.0 + 248.0 - 48.0, ry + 3.0, 44.0, 16.0)


func invite_panel_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 230.0, 84.0, 460.0, 74.0)


func invite_accept_rect() -> Rect2:
	var pr: Rect2 = invite_panel_rect()
	return Rect2(pr.end.x - 178.0, pr.end.y - 34.0, 82.0, 26.0)


func invite_decline_rect() -> Rect2:
	var pr: Rect2 = invite_panel_rect()
	return Rect2(pr.end.x - 90.0, pr.end.y - 34.0, 80.0, 26.0)


func duel_forfeit_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 48.0, 66.0, 96.0, 20.0)


func hud_btn_rect(i: int) -> Rect2:
	return Rect2(14.0 + i * 50.0, 104.0, 48.0, 26.0)


func bottom_console_rect() -> Rect2:
	var cx: float = size.x * 0.5
	var slot: float = 54.0
	var gap: float = 8.0
	var bar_w: float = slot * 6.0 + gap * 5.0
	var x0: float = cx - bar_w * 0.5
	var y0: float = size.y - slot - 28.0
	return Rect2(x0 - 44.0, y0 - 26.0, bar_w + 88.0, slot + 54.0)


func skill_slot_rect(i: int) -> Rect2:
	var cx: float = size.x * 0.5
	var slot: float = 54.0
	var gap: float = 8.0
	var bar_w: float = slot * 6.0 + gap * 5.0
	var x0: float = cx - bar_w * 0.5
	var y0: float = size.y - slot - 28.0
	return Rect2(x0 + i * (slot + gap), y0, slot, slot)


func pause_panel_rect() -> Rect2:
	var w: float = 448.0
	var h: float = 456.0
	return Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)


func pause_btn_rect(i: int) -> Rect2:
	var pr: Rect2 = pause_panel_rect()
	return Rect2(pr.position.x + 36.0, pr.position.y + 136.0 + i * 56.0, pr.size.x - 72.0, 44.0)


func death_btn_rect(i: int) -> Rect2:
	var bw: float = 216.0
	var gap: float = 18.0
	var total: float = bw * 3.0 + gap * 2.0
	return Rect2(size.x * 0.5 - total * 0.5 + i * (bw + gap), size.y * 0.38 + 86.0, bw, 46.0)


func _mm_center() -> Vector2:
	return Vector2(size.x - 104.0, 102.0)


func _mm_radius() -> float:
	return 82.0


func _process(delta: float) -> void:
	ui_time += delta
	hurt = maxf(0.0, hurt - delta * 1.5)
	if game != null and game.state == "playing" and not get_tree().paused:
		help_t -= delta
	# Smooth ghost HP trail for active boss/target bar
	if game != null:
		var shown = null
		if game.boss != null and is_instance_valid(game.boss) and not game.boss.dead and game.boss.aggro:
			shown = game.boss
		elif game.last_target != null and is_instance_valid(game.last_target) and not game.last_target.dead and game.last_target_t > 0.0 and not game.last_target.is_prop:
			shown = game.last_target
		if shown != null:
			var sid: int = shown.get_instance_id()
			var frac: float = clampf(shown.hp / maxf(shown.max_hp, 1.0), 0.0, 1.0)
			if sid != target_ghost_id:
				target_ghost_id = sid
				target_ghost_frac = frac
			elif target_ghost_frac > frac:
				target_ghost_frac = maxf(frac, target_ghost_frac - delta * 0.42)
			else:
				target_ghost_frac = frac
	for b in banners:
		b["age"] += delta
	for i in range(banners.size() - 1, -1, -1):
		if banners[i]["age"] > banners[i]["life"]:
			banners.remove_at(i)
	for l in logs:
		l["age"] += delta
	for i in range(logs.size() - 1, -1, -1):
		if logs[i]["age"] > 5.0:
			logs.remove_at(i)
	_sync_shader_widgets()
	queue_redraw()


func _sync_shader_widgets() -> void:
	var in_game: bool = game != null and game.player != null and game.state != "splash" and game.state != "title" and game.state != "build_select" and game.state != "hero_create"
	hp_orb.visible = in_game
	res_orb.visible = in_game
	mm_rect.visible = in_game
	if not in_game:
		return
	var p = game.player
	var cx: float = size.x * 0.5
	var by: float = size.y - 76.0
	var r: float = 61.0
	hp_orb.position = Vector2(cx - 294.0 - r, by - r)
	hp_orb.size = Vector2(r * 2.0, r * 2.0)
	res_orb.position = Vector2(cx + 294.0 - r, by - r)
	res_orb.size = Vector2(r * 2.0, r * 2.0)
	if hp_mat != null:
		hp_mat.set_shader_parameter("fill_level", clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0))
		hp_mat.set_shader_parameter("liquid_dark", Color(0.24, 0.015, 0.02, 1.0))
		hp_mat.set_shader_parameter("liquid_bright", Color(0.84, 0.08, 0.07, 1.0))
		hp_mat.set_shader_parameter("liquid_glow", Color(1.0, 0.36, 0.22, 1.0))
	if res_mat != null:
		var rc: Color = p.cls["res_color"]
		res_mat.set_shader_parameter("fill_level", clampf(p.res / maxf(p.max_res, 1.0), 0.0, 1.0))
		res_mat.set_shader_parameter("liquid_dark", rc.darkened(0.68))
		res_mat.set_shader_parameter("liquid_bright", rc)
		res_mat.set_shader_parameter("liquid_glow", rc.lightened(0.45))
	# Circular minimap 40x40 cropped ImageTexture — ONLY upload to GPU when tile or fog changes!
	var dg = game.dungeon
	if dg != null and dg.minimap_img != null:
		var mc: Vector2 = _mm_center()
		var mr: float = _mm_radius()
		mm_rect.position = mc - Vector2(mr, mr)
		mm_rect.size = Vector2(mr * 2.0, mr * 2.0)
		mm_rect.pivot_offset = Vector2(mr, mr)
		mm_rect.rotation = game.cam_yaw_cur
		var win: int = 40
		var tile := Vector2i(floori(p.position.x / Dungeon3D.TILE), floori(p.position.z / Dungeon3D.TILE))
		if mm_view_tex == null or tile != _mm_last_tile or dg.minimap_rev != _mm_last_rev:
			_mm_last_tile = tile
			_mm_last_rev = dg.minimap_rev
			var reg := Rect2i(tile.x + Dungeon3D.MM_PAD - win / 2, tile.y + Dungeon3D.MM_PAD - win / 2, win, win)
			var sub: Image = dg.minimap_img.get_region(reg)
			if mm_view_tex == null:
				mm_view_tex = ImageTexture.create_from_image(sub)
				mm_rect.texture = mm_view_tex
			else:
				mm_view_tex.update(sub)


# ------------------------------------------------------------------ drawing helpers
func _text(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, width, sz, maxi(2, sz / 5), Color(0, 0, 0, col.a * 0.92))
	draw_string(f, pos, s, align, width, sz, col)


func _bevel_panel(r: Rect2, bg: Color = IRON_DARK, border: Color = GOLD_DIM, hi: Color = GOLD_HI) -> void:
	# Soft drop shadow
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.48))
	draw_rect(r, bg)
	# Layered metallic top sheen + bottom inner depth
	draw_rect(Rect2(r.position, Vector2(r.size.x, minf(26.0, r.size.y * 0.28))), Color(1, 0.94, 0.82, 0.055))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), Color(hi.r, hi.g, hi.b, 0.16))
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 14.0), Vector2(r.size.x, 14.0)), Color(0, 0, 0, 0.42))
	# Outer wrought-iron + gilded bronze double trim
	draw_rect(r.grow(1.8), Color(0, 0, 0, 0.92), false, 2.2)
	draw_rect(r, border, false, 2.0)
	draw_rect(r.grow(-3.5), Color(hi.r, hi.g, hi.b, 0.26), false, 1.0)
	# Corner filigree brackets & rivets
	var cl: float = minf(12.0, minf(r.size.x, r.size.y) * 0.22)
	for corner in [
		[r.position, Vector2(1, 0), Vector2(0, 1)],
		[Vector2(r.end.x, r.position.y), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, -1)],
		[r.end, Vector2(-1, 0), Vector2(0, -1)],
	]:
		var p0: Vector2 = corner[0]
		var dx: Vector2 = corner[1]
		var dy: Vector2 = corner[2]
		draw_line(p0, p0 + dx * cl, hi, 2.0)
		draw_line(p0, p0 + dy * cl, hi, 2.0)
	for pt in [r.position + Vector2(6, 6), Vector2(r.end.x - 6, r.position.y + 6), Vector2(r.position.x + 6, r.end.y - 6), r.end - Vector2(6, 6)]:
		draw_circle(pt, 2.4, border)
		draw_circle(pt + Vector2(-0.6, -0.6), 1.0, hi)


func _ornate_btn(r: Rect2, label: String, key_hint: String, accent: Color, hovered: bool, danger: bool = false) -> void:
	var bg: Color
	if danger:
		bg = Color(0.24, 0.06, 0.06, 0.97) if hovered else Color(0.12, 0.035, 0.04, 0.94)
	else:
		bg = Color(0.16, 0.13, 0.17, 0.98) if hovered else Color(0.075, 0.065, 0.082, 0.94)
	var bcol: Color = accent if hovered else (Color(0.65, 0.22, 0.18, 0.9) if danger else GOLD_DIM)
	draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.45))
	draw_rect(r, bg)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.42)), Color(1.0, 0.94, 0.84, 0.08 if hovered else 0.035))
	draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), accent if hovered else bcol)
	draw_rect(r, bcol, false, 2.0 if hovered else 1.5)
	draw_rect(r.grow(-3.0), Color(accent.r, accent.g, accent.b, 0.35 if hovered else 0.12), false, 1.0)
	var tcol: Color = Color(1.0, 0.96, 0.86) if hovered else (Color(0.98, 0.72, 0.68) if danger else Color(0.9, 0.87, 0.81))
	_text(r.position + Vector2(18, r.size.y * 0.5 + 6), label, 15, tcol, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 90.0, true)
	if key_hint != "":
		var kr := Rect2(r.end.x - 62.0, r.position.y + r.size.y * 0.5 - 11.0, 48.0, 22.0)
		draw_rect(kr, Color(0.04, 0.035, 0.05, 0.92))
		draw_rect(kr, accent if hovered else GOLD_DIM, false, 1.2)
		_text(kr.position + Vector2(0, 15), key_hint, 11, accent if hovered else GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, true)


func _tier_pill(pos: Vector2, tier: String, w: float = 70.0, h: float = 21.0) -> void:
	var tc: Color = Data.TIER_COLORS.get(tier, Color.WHITE)
	var r := Rect2(pos, Vector2(w, h))
	draw_rect(r, Color(tc.r * 0.22, tc.g * 0.2, tc.b * 0.2, 0.94))
	draw_rect(r, tc, false, 1.6)
	draw_rect(r.grow(-2.0), Color(tc.r, tc.g, tc.b, 0.28), false, 1.0)
	_text(pos + Vector2(0, h - 5), "%s-TIER" % tier, 11, tc, HORIZONTAL_ALIGNMENT_CENTER, w, true)


func _draw() -> void:
	if game == null:
		return
	if game.state == "splash":
		_draw_splash()
	elif game.state == "title":
		_draw_title()
		if game.credits_open:
			_draw_credits_modal()
	elif game.state == "build_select":
		_draw_build_select()
	elif game.state == "hero_create":
		pass
	else:
		_draw_game()
	if game.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, game.fade))


func _draw_splash() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.028, 1.0))
	var t: float = game.splash_t
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	if t < 2.0:
		# Phase 1: Official DCQuijano Studios Phoenix-Crown Crest
		var a: float = clampf(minf(t * 1.9, (2.0 - t) * 2.2), 0.0, 1.0)
		var lsz: float = 250.0 + t * 8.0
		if Art.studio_logo != null:
			draw_texture_rect(Art.studio_logo, Rect2(cx - lsz * 0.5, cy - lsz * 0.5 - 56.0, lsz, lsz), false, Color(1, 1, 1, a))
		draw_line(Vector2(cx - 190, cy + 106), Vector2(cx + 190, cy + 106), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, a * 0.8), 1.6)
		draw_circle(Vector2(cx, cy + 106), 3.6, Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, a))
		_text(Vector2(0, cy + 148), "DCQUIJANO STUDIOS", 36, Color(0.98, 0.88, 0.62, a), HORIZONTAL_ALIGNMENT_CENTER, size.x, false, true)
		_text(Vector2(0, cy + 178), "P R E S E N T S", 14, Color(0.84, 0.78, 0.66, a * 0.9), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
	else:
		# Phase 2: Official Ashfall 3D Shield Emblem & Game Title
		var t2: float = t - 2.0
		var a2: float = clampf(minf(t2 * 2.0, (2.2 - t2) * 2.2), 0.0, 1.0)
		var esz: float = 264.0 + t2 * 10.0
		if Art.game_logo != null:
			draw_texture_rect(Art.game_logo, Rect2(cx - esz * 0.5, cy - esz * 0.5 - 64.0, esz, esz), false, Color(1, 1, 1, a2))
		_text(Vector2(0, cy + 132), "ASHFALL", 64, Color(0.95, 0.24, 0.14, a2), HORIZONTAL_ALIGNMENT_CENTER, size.x, false, true)
		draw_line(Vector2(cx - 220, cy + 146), Vector2(cx + 220, cy + 146), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, a2 * 0.85), 1.6)
		_text(Vector2(0, cy + 174), "v%s %s  ·  3D & 2D DARK-FANTASY EDITION  ·  CREATED BY DCQUIJANO" % [Settings.game_version, Settings.BUILD_CHANNEL.to_upper()], 15, Color(0.94, 0.86, 0.66, a2), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
	_text(Vector2(0, size.y - 22), "Click or press SPACE to skip", 12, Color(0.62, 0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _draw_credits_modal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.008, 0.015, 0.78))
	var w: float = 680.0
	var h: float = 474.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
	_bevel_panel(r, Color(0.05, 0.042, 0.06, 0.98), GOLD_HI, GOLD_HI)
	# Twin Official Emblems flanking header
	if Art.studio_logo != null:
		draw_texture_rect(Art.studio_logo, Rect2(r.position.x + 28, r.position.y + 22, 92, 92), false)
	if Art.game_logo != null:
		draw_texture_rect(Art.game_logo, Rect2(r.end.x - 120, r.position.y + 22, 92, 92), false)
	_text(Vector2(r.position.x, r.position.y + 56), "ASHFALL 3D", 36, Color(0.95, 0.26, 0.16), HORIZONTAL_ALIGNMENT_CENTER, w, false, true)
	_text(Vector2(r.position.x, r.position.y + 84), "OFFICIAL CREDITS  ·  DCQUIJANO STUDIOS", 14, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, w, true)
	draw_line(Vector2(r.position.x + 34, r.position.y + 124), Vector2(r.end.x - 34, r.position.y + 124), GOLD_DIM, 1.5)
	var rows: Array = [
		["Creator & Lead Developer", "DCQuijano  (Darius Cumpio Quijano)"],
		["Studio & Publisher", "DCQuijano Studios"],
		["Edition & Version", "Ashfall 3D v%s (%s · Patch-Safe Hero Saves)" % [Settings.game_version, Settings.BUILD_CHANNEL]],
		["Engine & 3D Graphics", "Godot 4.7  ·  PBR Normal Maps  ·  ACES Bloom & Shaders"],
		["Hardware Optimization", "Auto-Adaptive NVIDIA RTX, GTX & Dell / Laptop Profiles"],
		["Campaign & Systems", "12 Heroes · 14 Realms · 4 World Bosses · 7 Layouts · Solo & 4P Co-Op"],
		["Official Repository", "github.com/dcquijano/ashfall-3d-story"],
	]
	for i in rows.size():
		var ry: float = r.position.y + 154.0 + i * 38.0
		draw_rect(Rect2(r.position.x + 30, ry - 18, w - 60, 30), Color(0.08, 0.07, 0.1, 0.72))
		_text(Vector2(r.position.x + 42, ry + 2), rows[i][0], 13, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_text(Vector2(r.position.x, ry + 2), rows[i][1], 13, Color(0.93, 0.91, 0.87), HORIZONTAL_ALIGNMENT_RIGHT, w - 42, true)
	_text(Vector2(r.position.x, r.end.y - 20), "Click anywhere or press [ESC] to close", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, w, true)


# ------------------------------------------------------------------ title (8 painted portraits)
func _draw_title() -> void:
	if Art.title_bg != null:
		draw_texture_rect(Art.title_bg, Rect2(Vector2.ZERO, size), false, Color(0.68, 0.64, 0.62, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.025, 0.58))
	# Top ornate title banner flanked by Official Ashfall Shield & Studio Emblems
	if Art.game_logo != null:
		draw_texture_rect(Art.game_logo, Rect2(size.x * 0.5 - 224.0, 6.0, 62.0, 62.0), false)
	if Art.studio_logo != null:
		draw_texture_rect(Art.studio_logo, Rect2(size.x * 0.5 + 162.0, 8.0, 58.0, 58.0), false)
	_text(Vector2(0, 58), "ASHFALL", 56, Color(0.92, 0.22, 0.14), HORIZONTAL_ALIGNMENT_CENTER, size.x, false, true)
	draw_line(Vector2(size.x * 0.5 - 220, 70), Vector2(size.x * 0.5 + 220, 70), GOLD_DIM, 1.4)
	draw_circle(Vector2(size.x * 0.5, 70), 3.6, GOLD_HI)
	_text(Vector2(0, 87), "v%s %s  ·  SEASON 1: THE ASHEN CURSE  ·  22 BIOMES  ·  12 CLASSES  ·  DCQUIJANO STUDIOS" % [Settings.game_version, Settings.BUILD_CHANNEL.to_upper()], 12, Color(0.96, 0.82, 0.56), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
	var mp: Vector2 = get_local_mouse_position()
	# Step 1: Story Difficulty Selector (Easy, Normal, Hard, Hell, Nightmare) BEFORE choosing Heroes!
	_text(Vector2(0, 102), "STEP 1: SELECT STORY DIFFICULTY (MOBS & BOSSES SCALE BY TIER)", 10, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
	var cur_diff_id: String = game.story_difficulty if game != null else "normal"
	var cur_diff: Dictionary = Data.get_difficulty(cur_diff_id)
	for di in Data.DIFFICULTY_ORDER.size():
		var did: String = Data.DIFFICULTY_ORDER[di]
		var dd: Dictionary = Data.DIFFICULTIES[did]
		var dr: Rect2 = title_diff_rect(di)
		var dsel: bool = (did == cur_diff_id)
		var dhov: bool = dr.has_point(mp)
		var dc: Color = dd["color"]
		var dbg: Color = Color(dc.r * 0.22, dc.g * 0.20, dc.b * 0.24, 0.96) if dsel else (Color(0.14, 0.12, 0.17, 0.96) if dhov else Color(0.06, 0.055, 0.078, 0.92))
		_bevel_panel(dr, dbg, dc if (dsel or dhov) else GOLD_DIM, dc if dsel else GOLD_HI)
		if dsel:
			draw_rect(Rect2(dr.position, Vector2(dr.size.x, 2.8)), dc)
		var dlbl: String = ("◆ %s" % dd["short"]) if dsel else dd["short"]
		_text(dr.position + Vector2(10, 20), dlbl, 11, Color.WHITE if dsel else (dc.lightened(0.15) if dhov else dc), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_text(dr.position + Vector2(0, 20), "%sx HP" % String.num(float(dd["hp"]), 2), 10, Color(0.95, 0.92, 0.86) if dsel else Color(0.75, 0.74, 0.78), HORIZONTAL_ALIGNMENT_RIGHT, dr.size.x - 10, true)
	var slot_hint: String = "STEP 2: PICK FROM 12 HEROES (Saves to Slot #%d)" % (game.pending_new_slot + 1) if game.pending_new_slot >= 0 else "STEP 2: CHOOSE FROM 12 HERO CLASSES"
	_text(Vector2(0, 154), "%s: %s   ·   %s" % [cur_diff["name"].to_upper(), cur_diff["desc"], slot_hint], 11, (cur_diff["color"] as Color).lightened(0.22), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
	# Top-right Solo/Co-Op Multiplayer, Settings & Exit buttons on Title Screen
	var mpr: Rect2 = title_mp_rect()
	var mphov: bool = mpr.has_point(mp)
	var mp_on: bool = (game != null and game.net != null and game.net.is_multiplayer())
	var mp_col: Color = Color(0.38, 1.0, 0.62) if mp_on else Color(0.45, 0.90, 1.0)
	_bevel_panel(mpr, Color(0.08, 0.24, 0.16, 0.96) if mp_on else (Color(0.10, 0.20, 0.28, 0.96) if mphov else Color(0.055, 0.095, 0.14, 0.94)), mp_col, mp_col)
	var mp_hdr: String = ("[N] CO-OP (%d/4)" % game.net.party_count()) if mp_on else "[N] Solo / Co-Op"
	var mp_sub: String = "Hosting / Party" if mp_on else "Solo & 4P Multi"
	_text(mpr.position + Vector2(0, 18), mp_hdr, 12, mp_col.lightened(0.18), HORIZONTAL_ALIGNMENT_CENTER, mpr.size.x, true)
	_text(mpr.position + Vector2(0, 34), mp_sub, 10, Color(0.84, 0.90, 0.94), HORIZONTAL_ALIGNMENT_CENTER, mpr.size.x)
	var sr: Rect2 = title_settings_rect()
	_bevel_panel(sr, Color(0.15, 0.12, 0.18, 0.96) if sr.has_point(mp) else IRON_DARK, GOLD_HI if sr.has_point(mp) else GOLD_DIM, GOLD_HI)
	_text(sr.position + Vector2(0, 27), "[O] Settings", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, true)
	var er: Rect2 = title_exit_rect()
	var ehov: bool = er.has_point(mp)
	_bevel_panel(er, Color(0.24, 0.06, 0.06, 0.96) if ehov else Color(0.11, 0.035, 0.04, 0.94), Color(0.95, 0.35, 0.28) if ehov else Color(0.65, 0.24, 0.2), Color(1.0, 0.55, 0.45))
	_text(er.position + Vector2(0, 27), "Exit", 13, Color(1.0, 0.82, 0.78) if ehov else Color(0.92, 0.65, 0.6), HORIZONTAL_ALIGNMENT_CENTER, er.size.x, true)
	var rkr: Rect2 = title_rankings_rect()
	var rkh: bool = rkr.has_point(mp)
	_bevel_panel(rkr, Color(0.22, 0.16, 0.08, 0.96) if rkh else Color(0.08, 0.068, 0.09, 0.94), GOLD_HI if rkh else GOLD_DIM, GOLD_HI)
	_text(rkr.position + Vector2(0, 19), "[L] Auto-Rankings (GitHub Live)", 11, Color(1.0, 0.92, 0.58) if rkh else GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, rkr.size.x, true)
	# Top-left Continue Saved Hero + Multi-Character Roster (Up to 10 Saved Characters!)
	if Settings.has_save():
		var sv: Dictionary = Settings.peek_save()
		if not sv.is_empty():
			var cr: Rect2 = title_continue_rect()
			_bevel_panel(cr, Color(0.16, 0.12, 0.08, 0.96) if cr.has_point(mp) else Color(0.09, 0.07, 0.05, 0.94), GOLD_HI, GOLD_HI)
			var cname: String = Data.CLASSES.get(sv.get("cls_id", "sorcerer"), {}).get("name", "Hero")
			var hname: String = String(sv.get("hero_name", cname))
			var acts_n: int = (sv.get("completed_acts", []) as Array).size() if sv.get("completed_acts") is Array else 0
			var sv_diff: String = String(Data.get_difficulty(String(sv.get("story_difficulty", "normal")))["short"])
			_text(cr.position + Vector2(10, 18), "[C] %s (%s)" % [hname, sv_diff], 12, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 16, true)
			_text(cr.position + Vector2(10, 34), "Lv %d %s · Fl %d · %d/14 Acts" % [int(sv.get("level", 1)), cname, int(sv.get("floor_n", 1)), acts_n], 10, Color(0.88, 0.85, 0.78), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 16)
	var rr: Rect2 = title_roster_rect()
	var rhov: bool = rr.has_point(mp)
	var saved_n: int = Settings.saved_hero_count()
	_bevel_panel(rr, Color(0.10, 0.22, 0.26, 0.96) if rhov else Color(0.05, 0.10, 0.14, 0.94), Color(0.42, 0.96, 1.0) if rhov else Color(0.32, 0.78, 0.92), Color(0.55, 0.96, 1.0))
	_text(rr.position + Vector2(0, 18), "[H] Heroes (%d/%d)" % [saved_n, Settings.MAX_HERO_SLOTS], 12, Color(0.65, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, true)
	_text(rr.position + Vector2(0, 34), "Switch / Add Slot", 10, Color(0.84, 0.90, 0.94), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
	for i in Data.CLASS_ORDER.size():
		var cid: String = Data.CLASS_ORDER[i]
		var cls: Dictionary = Data.CLASSES[cid]
		var r: Rect2 = class_card_rect(i)
		var hov: bool = r.has_point(mp)
		var bc: Color = cls["color"]
		_bevel_panel(r, Color(0.07, 0.06, 0.08, 0.93) if not hov else Color(0.11, 0.09, 0.12, 0.97), bc.lightened(0.28) if hov else GOLD_DIM, GOLD_HI)
		# Portrait framed in beveled bronze
		var pr := Rect2(r.position + Vector2(10, 10), Vector2(66, 66))
		var port: Texture2D = Art.portraits.get(cid, null)
		if port != null:
			draw_texture_rect(port, pr, false)
		else:
			draw_rect(pr, bc.darkened(0.3))
		draw_rect(pr, GOLD_HI if hov else GOLD_DIM, false, 1.8)
		draw_rect(pr.grow(-2.0), Color(0, 0, 0, 0.65), false, 1.0)
		# Class number badge on portrait corner (1..12)
		draw_rect(Rect2(pr.position, Vector2(22, 16)), Color(0.05, 0.04, 0.05, 0.92))
		_text(pr.position + Vector2(0, 12), "%d" % (i + 1), 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 22.0, true)
		# Tier pill & class name
		_tier_pill(r.position + Vector2(r.size.x - 74, 10), cls["tier"], 64.0, 18.0)
		_text(r.position + Vector2(84, 46), cls["name"], 19, Color(0.98, 0.91, 0.75), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 94, false, true)
		_text(r.position + Vector2(84, 63), cls["tag"], 11, Color(0.75, 0.74, 0.76), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 94)
		# Description (clean 2 lines)
		draw_multiline_string(Art.font_ui, r.position + Vector2(10, 90), cls["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 11, 2, Color(0.83, 0.81, 0.79))
		# 2 Meta builds footer
		var builds: Array = cls["builds"]
		var by: float = r.position.y + r.size.y - 36.0
		draw_line(Vector2(r.position.x + 10, by - 9), Vector2(r.end.x - 10, by - 9), Color(0.7, 0.58, 0.36, 0.28), 1.0)
		for bi in builds.size():
			var bd: Dictionary = builds[bi]
			var btc: Color = Data.TIER_COLORS.get(bd["tier"], Color.WHITE)
			draw_circle(Vector2(r.position.x + 18, by + bi * 18 + 2), 3.2, btc)
			_text(Vector2(r.position.x + 28, by + bi * 18 + 6), bd["name"], 12, Color(0.95, 0.92, 0.86), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			_text(Vector2(r.position.x, by + bi * 18 + 6), "[%s]" % bd["tier"], 11, btc, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, true)

	draw_rect(Rect2(0, size.y - 38, size.x, 38), Color(0.03, 0.025, 0.035, 0.86))
	draw_line(Vector2(0, size.y - 38), Vector2(size.x, size.y - 38), Color(0.55, 0.44, 0.28, 0.35), 1.0)
	_text(Vector2(18, size.y - 14), "LMB Move/Attack · Mouse Free-Cam · [TAB] 3D/2D · [M] Full Story Map · H Portal · J Skills · U Stats · K Wardrobe", 12, Color(0.80, 0.77, 0.72), HORIZONTAL_ALIGNMENT_LEFT)
	# Official Creator Credits Button (bottom-right)
	var crr: Rect2 = title_credits_rect()
	var crh: bool = crr.has_point(mp)
	draw_rect(crr, Color(0.18, 0.14, 0.1, 0.96) if crh else Color(0.08, 0.068, 0.09, 0.92))
	draw_rect(crr, GOLD_HI if crh else GOLD_DIM, false, 1.4)
	if Art.studio_logo != null:
		draw_texture_rect(Art.studio_logo, Rect2(crr.position.x + 6, crr.position.y + 3, 22, 22), false)
	_text(crr.position + Vector2(34, 19), "Created by DCQuijano · Credits", 11, GOLD_HI if crh else Color(0.92, 0.86, 0.72), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)


# ------------------------------------------------------------------ build picker
func _draw_build_select() -> void:
	if Art.title_bg != null:
		draw_texture_rect(Art.title_bg, Rect2(Vector2.ZERO, size), false, Color(0.55, 0.52, 0.52, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.025, 0.68))
	var cls: Dictionary = Data.CLASSES[game.selected_cls]
	var bc: Color = cls["color"]
	# Class portrait medallion + header
	var pr := Rect2(size.x * 0.5 - 190, 32, 92, 92)
	var port: Texture2D = Art.portraits.get(game.selected_cls, null)
	if port != null:
		draw_texture_rect(port, pr, false)
	draw_rect(pr, GOLD_HI, false, 2.5)
	_text(Vector2(size.x * 0.5 - 82, 74), cls["name"].to_upper(), 44, Color(0.98, 0.9, 0.72), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false, true)
	_tier_pill(Vector2(size.x * 0.5 - 82, 86), cls["tier"], 82.0, 22.0)
	_text(Vector2(size.x * 0.5 + 12, 102), cls["tag"], 14, Color(0.8, 0.78, 0.76))
	var bdiff: Dictionary = Data.get_difficulty(game.story_difficulty if game != null else "normal")
	_text(Vector2(0, 162), "Story Difficulty: %s   ·   Choose your Season 16 Meta Build  (press T anytime in-game to swap)" % bdiff["name"].to_upper(), 15, (bdiff["color"] as Color).lightened(0.22), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)

	var builds: Array = cls["builds"]
	var mp: Vector2 = get_local_mouse_position()
	for i in builds.size():
		var bd: Dictionary = builds[i]
		var r: Rect2 = build_card_rect(i)
		var hov: bool = r.has_point(mp)
		var tc: Color = Data.TIER_COLORS.get(bd["tier"], Color.WHITE)
		_bevel_panel(r, Color(0.07, 0.06, 0.08, 0.95) if not hov else Color(0.11, 0.09, 0.13, 0.98), tc if hov else GOLD_DIM, GOLD_HI)
		_text(r.position + Vector2(20, 40), bd["name"], 26, Color(0.98, 0.9, 0.72), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false, true)
		_tier_pill(r.position + Vector2(r.size.x - 94, 16), bd["tier"], 76.0, 23.0)
		_text(r.position + Vector2(20, 66), "Passive: " + bd["passive"], 13, Color(0.96, 0.8, 0.36), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		draw_multiline_string(Art.font_ui, r.position + Vector2(20, 92), bd["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 13, 3, Color(0.83, 0.82, 0.8))
		draw_line(r.position + Vector2(20, 134), r.position + Vector2(r.size.x - 20, 134), Color(0.7, 0.58, 0.36, 0.3), 1.0)
		var sy: float = 150.0
		var sks: Array = bd["skills"]
		for si in sks.size():
			var sid: String = sks[si]
			var sk: Dictionary = Data.SKILLS[sid]
			var ir := Rect2(r.position + Vector2(20, sy), Vector2(38, 38))
			var itex: Texture2D = Art.skill_icons.get(sid, null)
			if itex != null:
				draw_texture_rect(itex, ir, false)
			else:
				draw_rect(ir, sk["color"].darkened(0.3))
			draw_rect(ir, GOLD_DIM, false, 1.8)
			_text(r.position + Vector2(68, sy + 14), "%s  (%s)" % [sk["name"], KEY_LABELS[si]], 15, Color(0.97, 0.94, 0.88), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			draw_multiline_string(Art.font_ui, r.position + Vector2(68, sy + 30), sk["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 88, 12, 2, Color(0.76, 0.76, 0.78))
			sy += 50.0
		_text(r.position + Vector2(0, r.size.y - 16), "[ %d ]  Customize Hero & Costume" % (i + 1), 16, tc, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)

	var br: Rect2 = back_button_rect()
	var bhov: bool = br.has_point(mp)
	_bevel_panel(br, Color(0.14, 0.11, 0.15, 0.96) if bhov else IRON_DARK, GOLD_HI if bhov else GOLD_DIM, GOLD_HI)
	_text(br.position + Vector2(0, 27), "[ESC] Back to Classes", 15, Color(0.92, 0.86, 0.76), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true)


# ------------------------------------------------------------------ in-game gothic HUD
func _draw_orb_bezel(c: Vector2, r: float, label: String, sub: String, accent: Color, left_side: bool = true) -> void:
	# Ornate sculpted cast-iron & bronze dragon-wing cradle hugging the globe
	var dir: float = -1.0 if left_side else 1.0
	var wing_col := Color(0.07, 0.058, 0.065, 0.96)
	var wing_pts := PackedVector2Array([
		c + Vector2(dir * (r + 2.0), -r * 0.68),
		c + Vector2(dir * (r + 24.0), -r * 0.36),
		c + Vector2(dir * (r + 18.0), r * 0.18),
		c + Vector2(dir * (r + 28.0), r * 0.68),
		c + Vector2(dir * (r + 2.0), r * 0.82),
	])
	draw_colored_polygon(wing_pts, wing_col)
	draw_polyline(wing_pts, GOLD_DIM, 2.0)
	draw_line(c + Vector2(dir * (r + 6.0), -r * 0.52), c + Vector2(dir * (r + 18.0), -r * 0.28), GOLD_HI, 1.4)
	# Heavy cast-iron outer pedestal ring + gilded bronze filigree
	draw_arc(c, r + 7.5, 0, TAU, 56, Color(0.02, 0.018, 0.024, 0.98), 9.0)
	draw_arc(c, r + 6.0, 0, TAU, 56, Color(0.32, 0.25, 0.18, 0.96), 4.5)
	draw_arc(c, r + 3.0, 0, TAU, 56, GOLD_DIM, 2.4)
	draw_arc(c, r + 1.0, PI * 1.12, PI * 1.88, 28, Color(0.98, 0.89, 0.72, 0.65), 1.6)
	# Subtle colored inner rim reflection
	draw_arc(c, r - 1.5, PI * 0.15, PI * 0.85, 24, Color(accent.r, accent.g, accent.b, 0.35), 2.0)
	# Ornate compass rivets at N/S/E/W + diagonal studs
	for i in 8:
		var a: float = TAU * i / 8.0
		var pt: Vector2 = c + Vector2(cos(a), sin(a)) * (r + 5.2)
		var major: bool = (i % 2 == 0)
		draw_circle(pt, 4.6 if major else 2.6, Color(0.14, 0.11, 0.09))
		draw_circle(pt, 3.1 if major else 1.7, GOLD_DIM)
		if major:
			draw_circle(pt + Vector2(-0.8, -0.8), 1.3, GOLD_HI)
	# Value & resource label
	_text(c + Vector2(-r, 8), label, 22, Color(1, 0.98, 0.93, 0.98), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, true)
	_text(c + Vector2(-r, 27), sub, 10, Color(accent.r, accent.g, accent.b, 0.92).lightened(0.38), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, true)


func _draw_game() -> void:
	var p = game.player
	if p == null:
		return
	var cx: float = size.x * 0.5
	var by: float = size.y - 76.0
	var slot: float = 54.0
	var gap: float = 8.0
	var bar_w: float = slot * 6.0 + gap * 5.0
	var x0: float = cx - bar_w * 0.5
	var y0: float = size.y - slot - 28.0

	# Sculpted dark-iron gothic console pedestal between the two orbs
	var console := Rect2(x0 - 44.0, y0 - 26.0, bar_w + 88.0, slot + 54.0)
	# Decorative iron bridge wings connecting into the globes
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 245, y0 - 8), Vector2(console.position.x + 8, console.position.y),
		Vector2(console.position.x + 8, console.end.y), Vector2(cx - 245, size.y),
	]), Color(0.06, 0.052, 0.06, 0.94))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 245, y0 - 8), Vector2(console.end.x - 8, console.position.y),
		Vector2(console.end.x - 8, console.end.y), Vector2(cx + 245, size.y),
	]), Color(0.06, 0.052, 0.06, 0.94))
	draw_line(Vector2(cx - 242, y0 - 8), Vector2(console.position.x + 6, console.position.y), GOLD_DIM, 2.0)
	draw_line(Vector2(cx + 242, y0 - 8), Vector2(console.end.x - 6, console.position.y), GOLD_DIM, 2.0)
	_bevel_panel(console, Color(0.055, 0.048, 0.058, 0.96), GOLD_DIM, GOLD_HI)

	# Orb bezels + readouts (liquid shader sits behind via show_behind_parent)
	_draw_orb_bezel(Vector2(cx - 294.0, by), 61.0, "%d" % int(ceil(p.hp)), "LIFE", Color(0.95, 0.3, 0.25), true)
	_draw_orb_bezel(Vector2(cx + 294.0, by), 61.0, "%d" % int(p.res), String(p.cls["res_name"]).to_upper(), p.cls["res_color"], false)

	# Painted skill bar slots
	var mp: Vector2 = get_local_mouse_position()
	var hov_slot: int = -1
	for i in 6:
		var r := Rect2(x0 + i * (slot + gap), y0, slot, slot)
		if r.has_point(mp) and not game.inv.visible:
			hov_slot = i
		draw_rect(r, Color(0.04, 0.035, 0.045, 0.98))
		var frac: float = 0.0
		var tex: Texture2D = null
		var col: Color = Color(0.6, 0.6, 0.6)
		var key: String = ""
		var affordable: bool = true
		if i < 4:
			var sid: String = p.skill_ids[i]
			var sk: Dictionary = Data.SKILLS[sid]
			tex = Art.skill_icons.get(sid, null)
			col = sk["color"]
			key = KEY_LABELS[i]
			frac = p.cds[i] / p.cd_max[i] if p.cds[i] > 0.0 else 0.0
			affordable = p.res >= float(sk.get("cost", 0.0))
		elif i == 4:
			tex = Art.ui_icons.get("dodge", null)
			col = Color(0.7, 0.8, 1.0)
			key = "SPC"
			frac = p.dodge_cd / (2.5 * p.cd_mult())
		else:
			tex = Art.ui_icons.get("potion", null)
			col = Color(0.9, 0.18, 0.18)
			key = "Q"
			frac = p.potion_cd / 8.0
			affordable = p.potions > 0
		var ir: Rect2 = r.grow(-3.0)
		var tint: Color = Color(1, 1, 1, 1.0) if affordable else Color(0.42, 0.4, 0.45, 0.9)
		if tex != null:
			draw_texture_rect(tex, ir, false, tint)
		else:
			draw_circle(r.get_center(), 17.0, col if affordable else col.darkened(0.6))
		# subtle glass highlight on top half of icon
		draw_rect(Rect2(ir.position, Vector2(ir.size.x, ir.size.y * 0.22)), Color(1, 1, 1, 0.07))
		# cooldown curtain
		if frac > 0.0:
			var ch: float = ir.size.y * clampf(frac, 0.0, 1.0)
			draw_rect(Rect2(ir.position, Vector2(ir.size.x, ch)), Color(0.02, 0.015, 0.03, 0.72))
			draw_line(Vector2(ir.position.x, ir.position.y + ch), Vector2(ir.end.x, ir.position.y + ch), Color(1, 0.9, 0.65, 0.6), 1.5)
		# beveled dark-iron + bronze frame
		draw_rect(r, GOLD_HI if hov_slot == i else GOLD_DIM, false, 2.2)
		draw_rect(r.grow(-2.5), Color(0, 0, 0, 0.7), false, 1.2)
		# keycap pill
		var kr := Rect2(r.position.x + 2, r.end.y - 15, 28, 13)
		draw_rect(kr, Color(0.04, 0.035, 0.04, 0.9))
		draw_rect(kr, GOLD_DIM, false, 1.0)
		_text(kr.position + Vector2(0, 11), key, 10, Color(0.95, 0.9, 0.78), HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, true)
		if i < 4:
			var rk_s: int = p.skill_rank(p.skill_ids[i])
			if rk_s > 1:
				_text(r.position + Vector2(0, 14), "R%d" % rk_s, 11, Color(1.0, 0.88, 0.36), HORIZONTAL_ALIGNMENT_RIGHT, slot - 4, true)
		if i == 5:
			_text(r.position + Vector2(0, 15), "x%d" % p.potions, 13, Color(1, 0.88, 0.84), HORIZONTAL_ALIGNMENT_RIGHT, slot - 5, true)
		if i < 4 and frac > 0.0:
			_text(r.position + Vector2(0, slot * 0.5 + 6), "%.1f" % p.cds[i], 16, Color(1, 0.96, 0.88), HORIZONTAL_ALIGNMENT_CENTER, slot, true)

	# Engraved XP bar with metallic segments + hover tooltip
	var xr := Rect2(x0, size.y - 17.0, bar_w, 9.0)
	draw_rect(xr, Color(0.03, 0.025, 0.04, 0.98))
	var xp_frac: float = clampf(p.xp / maxf(p.xp_next, 1.0), 0.0, 1.0)
	var xfill: float = bar_w * xp_frac
	if xfill > 0.0:
		draw_rect(Rect2(xr.position, Vector2(xfill, xr.size.y)), Color(0.56, 0.36, 0.88))
		draw_rect(Rect2(xr.position, Vector2(xfill, 3.0)), Color(0.86, 0.72, 1.0, 0.72))
	for seg in range(1, 10):
		var sx: float = xr.position.x + bar_w * float(seg) / 10.0
		draw_line(Vector2(sx, xr.position.y), Vector2(sx, xr.end.y), Color(0, 0, 0, 0.7), 1.3)
	draw_rect(xr, GOLD_HI if xr.grow(3.0).has_point(mp) else GOLD_DIM, false, 1.4)

	# Character level, build tier & gold header inside console
	var btier: String = p.build["tier"]
	var btc: Color = Data.TIER_COLORS.get(btier, GOLD_HI)
	_text(Vector2(x0, y0 - 8), "%s  ·  Lv %d %s [%s]" % [p.hero_name, p.level, p.cls["name"], btier], 13, btc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# Gold & Crystal readout inside console
	var gc := Vector2(x0 + bar_w - 132.0, y0 - 13.0)
	draw_circle(gc, 4.5, Color(0.95, 0.78, 0.25))
	draw_arc(gc, 4.5, 0, TAU, 14, Color(0.55, 0.38, 0.1), 1.2)
	_text(Vector2(x0, y0 - 8), "%d Gold  ·  %d Cry" % [p.gold, p.crystals], 12, Color(0.98, 0.86, 0.48), HORIZONTAL_ALIGNMENT_RIGHT, bar_w, true)

	# Structured Active Buff & Minion Plaques above console
	var badges: Array = []
	for k in p.buffs.keys():
		badges.append({"lbl": String(k).replace("_", " ").capitalize(), "val": "%.1fs" % p.buffs[k], "col": Color(0.96, 0.82, 0.38)})
	if game.minions.size() > 0:
		badges.append({"lbl": "Minions", "val": "%d" % game.minions.size(), "col": Color(0.45, 0.96, 0.85)})
	if badges.size() > 0:
		var bw: float = 118.0
		var bgap: float = 8.0
		var total_bw: float = badges.size() * bw + (badges.size() - 1) * bgap
		var bx0: float = cx - total_bw * 0.5
		var by_b: float = console.position.y - 30.0
		for bi in badges.size():
			var bd: Dictionary = badges[bi]
			var br_b := Rect2(bx0 + bi * (bw + bgap), by_b, bw, 24.0)
			var bcol: Color = bd["col"]
			draw_rect(br_b, Color(0.045, 0.04, 0.055, 0.9))
			draw_rect(Rect2(br_b.position, Vector2(3.5, br_b.size.y)), bcol)
			draw_rect(br_b, Color(bcol.r, bcol.g, bcol.b, 0.7), false, 1.2)
			_text(br_b.position + Vector2(8, 16), bd["lbl"], 11, Color(0.92, 0.9, 0.86), HORIZONTAL_ALIGNMENT_LEFT, bw - 42, true)
			_text(br_b.position + Vector2(0, 16), bd["val"], 11, bcol, HORIZONTAL_ALIGNMENT_RIGHT, bw - 6, true)

	# Diegetic bottom-center [E] Proximity Interaction Ribbon (NPC / Shrine / Portal)
	var inter: Dictionary = game.nearest_interactable()
	if not inter.is_empty() and not get_tree().paused and not game.modal_open() and not game.dialogue_active():
		var iw: float = 340.0
		var ih: float = 36.0
		var iy: float = console.position.y - (74.0 if badges.size() > 0 else 48.0)
		var ir_p := Rect2(cx - iw * 0.5, iy, iw, ih)
		var ic: Color = inter["color"]
		var pulse: float = 0.78 + 0.22 * sin(ui_time * 4.5)
		_bevel_panel(ir_p, Color(0.05, 0.042, 0.06, 0.92), Color(ic.r, ic.g, ic.b, pulse), GOLD_HI)
		var ek := Rect2(ir_p.position + Vector2(10, 7), Vector2(24, 22))
		draw_rect(ek, Color(0.16, 0.13, 0.08, 0.96))
		draw_rect(ek, GOLD_HI, false, 1.4)
		_text(ek.position + Vector2(0, 16), "E", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, ek.size.x, true)
		_text(ir_p.position + Vector2(44, 16), inter["label"], 13, ic.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_text(ir_p.position + Vector2(44, 30), inter["sub"] + "  (Click or press E)", 11, Color(0.82, 0.8, 0.76))

	# Full Diablo-style Hover Tooltips for all 6 slots & XP bar
	if not get_tree().paused and not game.modal_open():
		if hov_slot >= 0:
			var t_title: String = ""
			var t_meta: String = ""
			var t_desc: String = ""
			var t_col: Color = GOLD_HI
			if hov_slot < 4:
				var sid_h: String = p.skill_ids[hov_slot]
				var hsk: Dictionary = Data.SKILLS[sid_h]
				var hrk: int = p.skill_rank(sid_h)
				t_title = "%s  (Rank %d/5)" % [hsk["name"], hrk]
				t_col = hsk["color"]
				if float(hsk.get("cost", 0.0)) > 0.0:
					t_meta += "Cost: %d %s  ·  " % [int(roundf(float(hsk["cost"]) * p.skill_cost_mult(sid_h))), p.cls["res_name"]]
				if float(hsk.get("cd", 0.0)) > 0.0:
					t_meta += "CD: %.1fs  ·  " % (float(hsk["cd"]) * p.cd_mult() * p.skill_cd_mult(sid_h))
				t_meta += "+%d%% Dmg" % ((hrk - 1) * 10)
				t_desc = hsk["desc"]
			elif hov_slot == 4:
				t_title = "Evade Dash  [SPACE]"
				t_col = Color(0.7, 0.85, 1.0)
				t_meta = "Cooldown: %.1fs  ·  Grants brief invulnerability" % (2.5 * p.cd_mult())
				t_desc = "Tumble rapidly toward the cursor, dodging through incoming attacks."
			else:
				t_title = "Crimson Healing Flask  [Q]"
				t_col = Color(0.95, 0.28, 0.25)
				t_meta = "Charges: %d  ·  Cooldown: 8.0s" % p.potions
				t_desc = "Restores 55% of maximum Life instantly. Refill at Blacksmith Varek or from fallen foes."
			var tw: float = 316.0
			var th_tip: float = 96.0
			var tx: float = clampf(x0 + hov_slot * (slot + gap) - tw * 0.5 + slot * 0.5, 16.0, size.x - tw - 16.0)
			var ty: float = console.position.y - th_tip - 38.0
			_bevel_panel(Rect2(tx, ty, tw, th_tip), Color(0.04, 0.035, 0.05, 0.97), t_col, GOLD_HI)
			_text(Vector2(tx + 14, ty + 24), t_title, 17, t_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false, true)
			if t_meta != "":
				_text(Vector2(tx + 14, ty + 43), t_meta, 11, Color(0.9, 0.84, 0.68), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			draw_multiline_string(Art.font_ui, Vector2(tx + 14, ty + 61), t_desc, HORIZONTAL_ALIGNMENT_LEFT, tw - 28, 12, 2, Color(0.88, 0.87, 0.85))
		elif xr.grow(3.0).has_point(mp):
			var xtp := Rect2(cx - 140.0, console.position.y - 40.0, 280.0, 28.0)
			_bevel_panel(xtp, Color(0.04, 0.035, 0.05, 0.96), Color(0.68, 0.48, 0.96), GOLD_HI)
			_text(xtp.position + Vector2(0, 19), "XP: %d / %d (%d%%)  ·  Lv %d → %d" % [int(p.xp), int(p.xp_next), int(xp_frac * 100.0), p.level, p.level + 1], 12, Color(0.9, 0.84, 1.0), HORIZONTAL_ALIGNMENT_CENTER, xtp.size.x, true)

	# Top-left Ornate Hero Unit Crest + Live Mini HP/Res Bars + 5 Quick Action Buttons
	var th: Dictionary = game.dungeon.theme
	var tl_r := Rect2(14, 14, 348, 84)
	_bevel_panel(tl_r, Color(0.045, 0.038, 0.052, 0.9), GOLD_DIM, GOLD_HI)
	var hpr := Rect2(tl_r.position + Vector2(10, 10), Vector2(64, 64))
	var hport: Texture2D = Art.portraits.get(p.cls_id, null)
	if hport != null:
		draw_texture_rect(hport, hpr, false)
	draw_rect(hpr, GOLD_HI, false, 2.0)
	draw_rect(hpr.grow(-2.0), Color(0, 0, 0, 0.6), false, 1.0)
	# Level medallion on portrait bottom-right
	var lv_c := hpr.end - Vector2(6, 6)
	draw_circle(lv_c, 12.0, Color(0.06, 0.04, 0.05, 0.98))
	draw_arc(lv_c, 12.0, 0, TAU, 18, GOLD_HI, 1.8)
	_text(lv_c + Vector2(-12, 4), "%d" % p.level, 12, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 24.0, true)
	var loc_hdr: String = ("%s  ·  Duel Arena" % p.hero_name) if game.duel_arena_mode else ("%s  ·  Floor %d" % [p.hero_name, game.floor_n])
	_text(tl_r.position + Vector2(84, 27), loc_hdr, 15, Color(0.98, 0.89, 0.66), HORIZONTAL_ALIGNMENT_LEFT, 178.0, false, true)
	var hdiff: Dictionary = Data.get_difficulty(game.story_difficulty)
	var hdc: Color = hdiff["color"]
	var dpill := Rect2(tl_r.end.x - 80.0, tl_r.position.y + 11.0, 70.0, 18.0)
	draw_rect(dpill, Color(hdc.r * 0.22, hdc.g * 0.20, hdc.b * 0.24, 0.94))
	draw_rect(dpill, hdc, false, 1.2)
	_text(dpill.position + Vector2(0, 13), hdiff["short"], 9, hdc.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, dpill.size.x, true)
	_text(tl_r.position + Vector2(84, 44), "%s  (%s)" % [p.cls["name"], p.build["name"]], 12, Data.TIER_COLORS.get(p.build["tier"], GOLD_HI), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# Live mini Life & Resource gauges inside the Hero Unit Frame
	var mh_r := Rect2(tl_r.position + Vector2(84, 52), Vector2(250, 7))
	draw_rect(mh_r, Color(0.08, 0.02, 0.02, 0.95))
	draw_rect(Rect2(mh_r.position, Vector2(mh_r.size.x * clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0), mh_r.size.y)), Color(0.84, 0.14, 0.12))
	draw_rect(mh_r, Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.7), false, 1.0)
	var mr_r := Rect2(tl_r.position + Vector2(84, 62), Vector2(250, 5))
	var res_c: Color = p.cls["res_color"]
	draw_rect(mr_r, Color(0.03, 0.04, 0.06, 0.95))
	draw_rect(Rect2(mr_r.position, Vector2(mr_r.size.x * clampf(p.res / maxf(p.max_res, 1.0), 0.0, 1.0), mr_r.size.y)), res_c)
	_text(tl_r.position + Vector2(84, 79), "%s  ·  %d Gold  ·  %d Cry" % [th["name"], p.gold, p.crystals], 10, Color(0.84, 0.84, 0.80))
	# 7 High-Contrast Clickable Gothic HUD Quick Buttons (including [U] Stat with live unspent points glow!)
	var qbtns: Array = ["[I] Bag", "[U] Stat", "[T] Bld", "[K] Look", "[F5] Sv", "[O] Opt", "[ESC]"]
	for bi in 7:
		var br: Rect2 = hud_btn_rect(bi)
		var bh: bool = br.has_point(mp) and not get_tree().paused
		var is_stat_hl: bool = (bi == 1 and p.stat_points > 0)
		var is_look: bool = (bi == 3)
		var is_menu: bool = (bi == 6)
		var qbg: Color = Color(0.1, 0.22, 0.12, 0.95) if is_stat_hl else (Color(0.22, 0.14, 0.14, 0.95) if (is_menu and bh) else (Color(0.18, 0.15, 0.21, 0.95) if bh else Color(0.07, 0.06, 0.085, 0.9)))
		draw_rect(br, qbg)
		draw_rect(Rect2(br.position, Vector2(br.size.x, br.size.y * 0.4)), Color(1, 0.95, 0.85, 0.07 if bh else 0.03))
		var bcol_q: Color = Color(0.45, 1.0, 0.58) if is_stat_hl else (GOLD_HI if bh else (Color(0.75, 0.42, 0.32, 0.85) if is_menu else (Color(0.72, 0.56, 0.92, 0.85) if is_look else GOLD_DIM)))
		draw_rect(br, bcol_q, false, 1.6 if (bh or is_stat_hl) else 1.4)
		var qlbl: String = "+%d St" % p.stat_points if is_stat_hl else qbtns[bi]
		_text(br.position + Vector2(0, 17), qlbl, 9, Color(0.55, 1.0, 0.65) if is_stat_hl else (GOLD_HI if bh else Color(0.92, 0.89, 0.83)), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true)

	# Clickable Cyan [H] Town Portal / Waypoint Button docked neatly under Quest Tracker
	var tpr: Rect2 = hud_tp_rect()
	var tph: bool = tpr.has_point(mp) and not get_tree().paused
	var has_ret: bool = game.dungeon_portal != null and is_instance_valid(game.dungeon_portal)
	var tp_lbl: String = "[H] Exit Duel Arena → Town" if game.duel_arena_mode else ("[H] Return to Dungeon" if (has_ret and Vector2(p.position.x - game.town_waypoint_pos().x, p.position.z - game.town_waypoint_pos().z).length() < 12.5) else "[H] Town Portal · Waypoint")
	draw_rect(tpr, Color(0.1, 0.2, 0.28, 0.94) if tph else Color(0.045, 0.07, 0.1, 0.88))
	draw_rect(Rect2(tpr.position, Vector2(4.0, tpr.size.y)), Color(0.35, 0.9, 1.0))
	draw_rect(tpr, Color(0.42, 0.94, 1.0) if tph else Color(0.28, 0.64, 0.78, 0.8), false, 1.5)
	_text(tpr.position + Vector2(0, 19), tp_lbl, 11, Color(0.75, 0.98, 1.0) if tph else Color(0.55, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, tpr.size.x, true)

	# Clickable [J] Skill Book & Skill Points Button docked right beneath Town Portal
	var skr: Rect2 = hud_skills_rect()
	var skh: bool = skr.has_point(mp) and not get_tree().paused
	var has_sp: bool = p.skill_points > 0
	var sk_lbl: String = "[J] Skill Book  (+%d Skill Pts!)" % p.skill_points if has_sp else "[J] Skill Book · Choose Skills"
	draw_rect(skr, Color(0.22, 0.16, 0.06, 0.95) if (has_sp or skh) else Color(0.06, 0.052, 0.078, 0.88))
	draw_rect(Rect2(skr.position, Vector2(4.0, skr.size.y)), GOLD_HI if has_sp else GOLD_DIM)
	draw_rect(skr, GOLD_HI if (has_sp or skh) else GOLD_DIM, false, 1.6 if has_sp else 1.3)
	_text(skr.position + Vector2(0, 19), sk_lbl, 11, Color(1.0, 0.92, 0.48) if has_sp else Color(0.92, 0.88, 0.8), HORIZONTAL_ALIGNMENT_CENTER, skr.size.x, true)

	# Clickable 360° Camera Orbit & Reset Control Bar beneath Skill Book
	var cl_r: Rect2 = hud_cam_left_rect()
	var cr_m: Rect2 = hud_cam_reset_rect()
	var cr_r: Rect2 = hud_cam_right_rect()
	var deg: int = posmod(int(roundf(rad_to_deg(game.cam_yaw_cur))), 360)
	for cb in [[cl_r, "◄ [Z]"], [cr_m, "CAM %d° · [V] Reset" % deg], [cr_r, "[C] ►"]]:
		var br_c: Rect2 = cb[0]
		var ch_c: bool = br_c.has_point(mp) and not get_tree().paused
		draw_rect(br_c, Color(0.16, 0.14, 0.20, 0.94) if ch_c else Color(0.05, 0.048, 0.068, 0.86))
		draw_rect(br_c, GOLD_HI if ch_c else GOLD_DIM, false, 1.3)
		_text(br_c.position + Vector2(0, 16), cb[1], 10, GOLD_HI if ch_c else Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, br_c.size.x, true)

	# Clickable View Mode Switcher Pill ([TAB] Free 3D Mouse / 3D Isometric / 2D Top-Down)
	var cmr: Rect2 = hud_cam_mode_rect()
	var cmh: bool = cmr.has_point(mp) and not get_tree().paused
	var cmode_i: int = int(Settings.data.get("cam_mode", 0))
	var cm_col: Color = Color(0.42, 0.96, 0.72) if cmode_i == 0 else (Color(0.55, 0.86, 1.0) if cmode_i == 1 else Color(0.98, 0.78, 0.36))
	draw_rect(cmr, Color(0.14, 0.17, 0.22, 0.94) if cmh else Color(0.05, 0.052, 0.072, 0.88))
	draw_rect(Rect2(cmr.position, Vector2(4.0, cmr.size.y)), cm_col)
	draw_rect(cmr, cm_col if cmh else Color(cm_col.r, cm_col.g, cm_col.b, 0.65), false, 1.3)
	_text(cmr.position + Vector2(0, 16), "[TAB] View: %s" % Settings.cam_mode_label(cmode_i), 10, cm_col.lightened(0.18) if cmh else cm_col, HORIZONTAL_ALIGNMENT_CENTER, cmr.size.x, true)

	# Clickable [M] Full Story World Map Button (See All Map & 6-Realm Atlas!)
	var wmr: Rect2 = hud_map_rect()
	var wmh: bool = wmr.has_point(mp) and not get_tree().paused
	draw_rect(wmr, Color(0.16, 0.13, 0.08, 0.95) if wmh else Color(0.06, 0.052, 0.044, 0.90))
	draw_rect(Rect2(wmr.position, Vector2(4.0, wmr.size.y)), GOLD_HI)
	draw_rect(wmr, GOLD_HI if wmh else GOLD_DIM, false, 1.4)
	_text(wmr.position + Vector2(0, 17), "[M] Full Map & Story Atlas", 11, Color(1.0, 0.92, 0.62) if wmh else GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, wmr.size.x, true)

	# Clickable [R] Mount Toggle / Royal Stables Shortcut Button!
	var mtr: Rect2 = hud_mount_rect()
	var mth: bool = mtr.has_point(mp) and not get_tree().paused
	var has_mt: bool = (p.equipped_mount != "" and Data.MOUNTS.has(p.equipped_mount))
	var mt_col: Color = Color(0.42, 1.0, 0.58) if (has_mt and p.mounted) else (Color(1.0, 0.82, 0.38) if has_mt else Color(0.68, 0.76, 0.86))
	var mt_lbl: String = ("[R] Riding: %s" % Data.MOUNTS[p.equipped_mount]["name"]) if (has_mt and p.mounted) else (("[R] Mount: %s" % Data.MOUNTS[p.equipped_mount]["name"]) if has_mt else "[R] Mount Stables & Pets")
	draw_rect(mtr, Color(0.10, 0.20, 0.14, 0.95) if (has_mt and p.mounted) else (Color(0.16, 0.14, 0.10, 0.94) if mth else Color(0.055, 0.05, 0.068, 0.88)))
	draw_rect(Rect2(mtr.position, Vector2(4.0, mtr.size.y)), mt_col)
	draw_rect(mtr, mt_col if (mth or p.mounted) else Color(mt_col.r, mt_col.g, mt_col.b, 0.6), false, 1.4)
	_text(mtr.position + Vector2(0, 17), mt_lbl, 10, mt_col.lightened(0.14), HORIZONTAL_ALIGNMENT_CENTER, mtr.size.x, true)

	# Clickable [N] Solo / Co-Op Multiplayer Lobby Button right beneath Mount button!
	var cor: Rect2 = hud_coop_rect()
	var coh: bool = cor.has_point(mp) and not get_tree().paused
	var in_mp: bool = (game.net != null and game.net.is_multiplayer())
	var co_col: Color = Color(0.36, 1.0, 0.64) if in_mp else Color(0.45, 0.88, 1.0)
	var co_lbl: String = ("[N] CO-OP %s (%d/4)" % ["HOST" if game.net.is_host() else "PARTY", game.net.party_count()]) if in_mp else "[N] Mode: SOLO · Host Co-Op"
	draw_rect(cor, Color(0.08, 0.22, 0.15, 0.95) if in_mp else (Color(0.12, 0.18, 0.24, 0.94) if coh else Color(0.045, 0.068, 0.095, 0.88)))
	draw_rect(Rect2(cor.position, Vector2(4.0, cor.size.y)), co_col)
	draw_rect(cor, co_col if (coh or in_mp) else Color(co_col.r, co_col.g, co_col.b, 0.65), false, 1.4)
	_text(cor.position + Vector2(0, 17), co_lbl, 10, co_col.lightened(0.18), HORIZONTAL_ALIGNMENT_CENTER, cor.size.x, true)

	# Clickable [W] Colossal World Boss Raid Button!
	var wbr_h: Rect2 = hud_wb_rect()
	var wbh_h: bool = wbr_h.has_point(mp) and not get_tree().paused
	var wb_def: Dictionary = game.active_world_boss()
	var wb_short: String = String(wb_def["name"]).split(",")[0]
	var wb_col: Color = Color(1.0, 0.42, 0.18) if not game.world_boss_mode else Color(1.0, 0.78, 0.24)
	var wb_lbl: String = ("[W] RAID ACTIVE · %s" % wb_short) if game.world_boss_mode else ("[W] World Boss: %s" % wb_short)
	draw_rect(wbr_h, Color(0.26, 0.07, 0.05, 0.96) if (game.world_boss_mode or wbh_h) else Color(0.11, 0.04, 0.04, 0.90))
	draw_rect(Rect2(wbr_h.position, Vector2(4.0, wbr_h.size.y)), wb_col)
	draw_rect(wbr_h, wb_col if (wbh_h or game.world_boss_mode) else Color(wb_col.r, wb_col.g, wb_col.b, 0.72), false, 1.4)
	_text(wbr_h.position + Vector2(0, 17), wb_lbl, 10, Color(1.0, 0.86, 0.54) if (wbh_h or game.world_boss_mode) else Color(1.0, 0.64, 0.42), HORIZONTAL_ALIGNMENT_CENTER, wbr_h.size.x, true)

	# Clickable [L] Live Auto-Rankings & Deathmatch Leaderboard Button!
	var rkh_r: Rect2 = hud_rankings_rect()
	var rkh_h: bool = rkh_r.has_point(mp) and not get_tree().paused
	var my_rk_n: int = game.rankings.get_hero_rank(p.hero_id, false) if (game.rankings != null and p.hero_id != "") else -1
	var rk_lbl: String = ("[L] Rankings (#%d · %d ELO)" % [my_rk_n, p.elo_rating]) if my_rk_n > 0 else ("[L] Live Rankings (%d ELO)" % p.elo_rating)
	draw_rect(rkh_r, Color(0.20, 0.16, 0.08, 0.95) if rkh_h else Color(0.075, 0.062, 0.088, 0.90))
	draw_rect(Rect2(rkh_r.position, Vector2(4.0, rkh_r.size.y)), GOLD_HI)
	draw_rect(rkh_r, GOLD_HI if rkh_h else GOLD_DIM, false, 1.4)
	_text(rkh_r.position + Vector2(0, 17), rk_lbl, 10, Color(1.0, 0.94, 0.62) if rkh_h else GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, rkh_r.size.x, true)

	# Clickable [G] AAA Game Hub & Season Dashboard Button!
	var hub_r: Rect2 = hud_hub_rect()
	var hub_h: bool = hub_r.has_point(mp) and not get_tree().paused
	var is_s_hud: bool = (game.realm_type == "seasonal")
	var hub_c: Color = Color(1.0, 0.42, 0.16) if is_s_hud else GOLD_HI
	var hub_lbl: String = "[G] HUB · SEASON 1 & QUESTS" if is_s_hud else "[G] HUB · RPG · ADVENTURES"
	draw_rect(hub_r, Color(0.24, 0.08, 0.06, 0.96) if (hub_h or is_s_hud) else Color(0.10, 0.075, 0.09, 0.92))
	draw_rect(Rect2(hub_r.position, Vector2(4.0, hub_r.size.y)), hub_c)
	draw_rect(hub_r, hub_c if hub_h else Color(hub_c.r, hub_c.g, hub_c.b, 0.78), false, 1.5)
	_text(hub_r.position + Vector2(0, 18), hub_lbl, 10, Color(1.0, 0.94, 0.78), HORIZONTAL_ALIGNMENT_CENTER, hub_r.size.x, true)

	# Live Weather, Time-of-Day & Environmental Season Pill under Compass Minimap
	if game.weather_mgr != null:
		var wd_h: Dictionary = game.weather_mgr.get_weather_def()
		var w_str: String = "%s · %s %s" % [wd_h["short"], game.weather_mgr.time_of_day_string(), WeatherMgr.ENV_SEASON_NAMES.get(game.weather_mgr.env_season, "Autumn")]
		var wr_p := Rect2(size.x - 256.0, 182.0, 242.0, 16.0)
		draw_rect(wr_p, Color(0.04, 0.036, 0.055, 0.86))
		_text(wr_p.position + Vector2(0, 12), w_str, 10, wd_h["col"], HORIZONTAL_ALIGNMENT_CENTER, wr_p.size.x, true)

	# Active Co-Op Party Frames on Top-Left (below Quick Buttons) when in Multiplayer!
	if in_mp:
		var p_cnt: int = game.net.remote_heroes.size()
		var py0: float = 138.0
		var phdr := Rect2(14.0, py0, 248.0, 22.0)
		draw_rect(phdr, Color(0.05, 0.14, 0.10, 0.92))
		draw_rect(Rect2(phdr.position, Vector2(4.0, phdr.size.y)), Color(0.36, 1.0, 0.64))
		draw_rect(phdr, Color(0.36, 1.0, 0.64, 0.7), false, 1.1)
		var pt_s: String = ("CO-OP HOST · %s:%d" % [game.net.local_lan_ip(), game.net.port]) if game.net.is_host() else ("CO-OP PARTY · %d/4 HEROES" % game.net.party_count())
		_text(phdr.position + Vector2(10, 15), pt_s, 10, Color(0.55, 1.0, 0.78), HORIZONTAL_ALIGNMENT_LEFT, 232.0, true)
		var ri_p: int = 0
		for pid_k in game.net.remote_heroes.keys():
			var rh = game.net.remote_heroes[pid_k]
			if not is_instance_valid(rh):
				continue
			var is_rival: bool = game.net.is_dueling_peer(int(pid_k))
			var rcard := Rect2(14.0, py0 + 26.0 + ri_p * 42.0, 248.0, 38.0)
			draw_rect(rcard, Color(0.14, 0.04, 0.04, 0.92) if is_rival else Color(0.045, 0.055, 0.068, 0.90))
			draw_rect(Rect2(rcard.position, Vector2(3.5, rcard.size.y)), Color(1.0, 0.28, 0.24) if is_rival else Color(0.36, 1.0, 0.64))
			draw_rect(rcard, Color(1.0, 0.34, 0.28, 0.85) if is_rival else Color(0.36, 1.0, 0.64, 0.55), false, 1.0)
			var rp_tex: Texture2D = Art.portraits.get(rh.cls_id, null)
			if rp_tex != null:
				draw_texture_rect(rp_tex, Rect2(rcard.position + Vector2(7, 4), Vector2(30, 30)), false)
			_text(rcard.position + Vector2(44, 15), "%s L%d" % [rh.hero_name.substr(0, 11), rh.level], 10, Color(1.0, 0.74, 0.70) if is_rival else Color(0.95, 0.96, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 108.0, true)
			# Quick [Duel] & [Trade] buttons right on the Party Frame!
			var pdr: Rect2 = party_duel_rect(ri_p)
			var pdh: bool = pdr.has_point(mp) and not get_tree().paused
			draw_rect(pdr, Color(0.38, 0.08, 0.08, 0.96) if pdh else Color(0.20, 0.06, 0.06, 0.92))
			draw_rect(pdr, Color(1.0, 0.36, 0.32), false, 1.0)
			_text(pdr.position + Vector2(0, 12), "Duel", 9, Color(1.0, 0.84, 0.80), HORIZONTAL_ALIGNMENT_CENTER, pdr.size.x, true)
			var ptr: Rect2 = party_trade_rect(ri_p)
			var pth: bool = ptr.has_point(mp) and not get_tree().paused
			draw_rect(ptr, Color(0.28, 0.22, 0.08, 0.96) if pth else Color(0.14, 0.11, 0.06, 0.92))
			draw_rect(ptr, GOLD_HI, false, 1.0)
			_text(ptr.position + Vector2(0, 12), "Trade", 9, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, ptr.size.x, true)
			var rhp := Rect2(rcard.position + Vector2(44, 24), Vector2(194.0, 8.0))
			draw_rect(rhp, Color(0.08, 0.02, 0.02, 0.95))
			draw_rect(Rect2(rhp.position, Vector2(rhp.size.x * clampf(rh.hp / maxf(rh.max_hp, 1.0), 0.0, 1.0), rhp.size.y)), Color(0.92, 0.24, 0.20) if is_rival else Color(0.28, 0.92, 0.52))
			draw_rect(rhp, Color(1.0, 0.36, 0.30, 0.7) if is_rival else Color(0.36, 1.0, 0.64, 0.6), false, 1.0)
			ri_p += 1
		if p_cnt == 0 and game.net.is_host():
			var wcard := Rect2(14.0, py0 + 26.0, 248.0, 24.0)
			draw_rect(wcard, Color(0.045, 0.045, 0.06, 0.85))
			_text(wcard.position + Vector2(10, 16), "Waiting for friends to join ([N] Copy IP)...", 10, Color(0.80, 0.84, 0.86))

	# Kill Streak / Massacre Counter Plaque (right side below Rankings button)
	if game.kill_streak >= 3 and game.kill_streak_t > 0.0:
		var kw: float = 212.0
		var kh: float = 48.0
		var kr_m := Rect2(size.x - kw - 14.0, hud_rankings_rect().end.y + 8.0, kw, kh)
		var ka: float = clampf(game.kill_streak_t / 4.6, 0.0, 1.0)
		_bevel_panel(kr_m, Color(0.14, 0.03, 0.025, 0.9), Color(1.0, 0.45, 0.15, 0.9), Color(1.0, 0.82, 0.35))
		var tier_lbl: String = "CARNAGE!" if game.kill_streak >= 20 else ("SLAUGHTER!" if game.kill_streak >= 10 else "MASSACRE!")
		_text(kr_m.position + Vector2(12, 22), "%dx  %s" % [game.kill_streak, tier_lbl], 16, Color(1.0, 0.82, 0.34), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false, true)
		var bar_m := Rect2(kr_m.position + Vector2(12, 34), Vector2(kw - 24.0, 5.0))
		draw_rect(bar_m, Color(0.05, 0.02, 0.02, 0.9))
		draw_rect(Rect2(bar_m.position, Vector2(bar_m.size.x * ka, bar_m.size.y)), Color(1.0, 0.42, 0.12))

	# Optional Live Version, FPS & GPU Hardware Telemetry Badge (bottom-right)
	if bool(Settings.data.get("show_fps", true)):
		var fps: int = Engine.get_frames_per_second()
		var short_gpu: String = Settings.gpu_name.replace("NVIDIA GeForce ", "").replace("Intel(R) ", "").substr(0, 18)
		var perf_s: String = "v%s  ·  %d FPS  ·  %s  ·  %s" % [Settings.game_version, fps, short_gpu, Settings.cam_mode_label()]
		var pw: float = 368.0
		var pr_f := Rect2(size.x - pw - 12.0, size.y - 28.0, pw, 22.0)
		draw_rect(pr_f, Color(0.03, 0.025, 0.04, 0.72))
		draw_rect(pr_f, Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.45), false, 1.0)
		var fcol: Color = Color(0.45, 0.95, 0.55) if fps >= 55 else (Color(1.0, 0.8, 0.3) if fps >= 30 else Color(1.0, 0.35, 0.3))
		_text(pr_f.position + Vector2(8, 15), perf_s, 11, fcol, HORIZONTAL_ALIGNMENT_RIGHT, pw - 16.0, true)

	_draw_target_bar(cx)
	_draw_duel_hud(cx, mp)
	_draw_mp_invite_popup(mp)
	_draw_compass_minimap()
	_draw_quest_tracker()

	# Gothic Toast Cards (loot, save confirmations, combat events) — lifted cleanly above live Multiplayer Chat!
	var chat_lift: float = 198.0 if (game.chat_hud != null and game.chat_hud.visible) else 166.0
	for i in logs.size():
		var l: Dictionary = logs[logs.size() - 1 - i]
		var c: Color = l["c"]
		var a: float = clampf(minf(l["age"] * 6.0, 5.0 - l["age"]), 0.0, 1.0)
		var ly: float = size.y - chat_lift - i * 30.0
		var msg_s: String = l["s"]
		var tw_l: float = clampf(float(msg_s.length()) * 7.6 + 26.0, 150.0, 430.0)
		var tr_l := Rect2(16.0, ly - 18.0, tw_l, 25.0)
		draw_rect(tr_l, Color(0.04, 0.035, 0.05, 0.82 * a))
		draw_rect(Rect2(tr_l.position, Vector2(3.5, tr_l.size.y)), Color(c.r, c.g, c.b, a))
		draw_rect(tr_l, Color(c.r, c.g, c.b, 0.38 * a), false, 1.0)
		_text(Vector2(28.0, ly), msg_s, 12, Color(c.r, c.g, c.b, a), HORIZONTAL_ALIGNMENT_LEFT, tw_l - 20.0, true)

	if game.dialogue_active():
		_draw_story_dialogue()

	# Cinematic serif banners
	var yb: float = size.y * 0.22
	for b in banners:
		var age: float = b["age"]
		var a: float = clampf(minf(age * 3.0, (b["life"] - age) * 2.0), 0.0, 1.0)
		var bt: String = b["t"]
		var bsz: int = 34 if bt.length() > 28 else 42
		draw_line(Vector2(cx - 210, yb - 34), Vector2(cx + 210, yb - 34), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, a * 0.65), 1.5)
		_text(Vector2(0, yb), bt, bsz, Color(0.98, 0.86, 0.56, a), HORIZONTAL_ALIGNMENT_CENTER, size.x, false, true)
		if b["s"] != "":
			_text(Vector2(0, yb + 28), b["s"], 18, Color(0.9, 0.85, 0.78, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		draw_line(Vector2(cx - 160, yb + 40), Vector2(cx + 160, yb + 40), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, a * 0.55), 1.2)
		yb += 84.0

	if p.dead:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.01, 0.01, 0.72))
		_text(Vector2(0, size.y * 0.36), "YOU HAVE FALLEN", 68, Color(0.92, 0.16, 0.12), HORIZONTAL_ALIGNMENT_CENTER, size.x, false, true)
		draw_line(Vector2(cx - 240, size.y * 0.36 + 14), Vector2(cx + 240, size.y * 0.36 + 14), Color(0.75, 0.2, 0.15, 0.7), 1.6)
		_text(Vector2(0, size.y * 0.36 + 46), "Floor %d   ·   Level %d   ·   %d Kills   ·   %d Gold" % [game.floor_n, p.level, game.kills, p.gold], 18, Color(0.92, 0.84, 0.72), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		var dbtns: Array = [
			["Rise Again (-10% Gold)", "R", GOLD_HI, false],
			["Save & Title", "C", Color(0.78, 0.84, 0.96), false],
			["Save & Exit", "X", Color(1.0, 0.42, 0.36), true],
		]
		for di in 3:
			var dr_d: Rect2 = death_btn_rect(di)
			_ornate_btn(dr_d, dbtns[di][0], dbtns[di][1], dbtns[di][2], dr_d.has_point(mp), dbtns[di][3])

	if get_tree().paused and not game.modal_open():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.008, 0.015, 0.68))
		var pr_p: Rect2 = pause_panel_rect()
		_bevel_panel(pr_p, Color(0.05, 0.042, 0.06, 0.98), GOLD_HI, GOLD_HI)
		# Ornate header crest
		_text(Vector2(pr_p.position.x, pr_p.position.y + 46), "SANCTUARY MENU", 32, Color(0.98, 0.88, 0.64), HORIZONTAL_ALIGNMENT_CENTER, pr_p.size.x, false, true)
		var div_y: float = pr_p.position.y + 60.0
		draw_line(Vector2(pr_p.position.x + 36, div_y), Vector2(pr_p.end.x - 36, div_y), GOLD_DIM, 1.5)
		draw_circle(Vector2(cx, div_y), 3.6, GOLD_HI)
		# Hero summary & save status badge
		var p_diff: String = String(Data.get_difficulty(game.story_difficulty)["short"])
		_text(Vector2(pr_p.position.x, pr_p.position.y + 84), "%s  ·  Lv %d %s  ·  Floor %d (%s)  ·  %d Gold" % [p.hero_name, p.level, p.cls["name"], game.floor_n, p_diff, p.gold], 13, Color(0.88, 0.85, 0.78), HORIZONTAL_ALIGNMENT_CENTER, pr_p.size.x, true)
		var sv_txt: String = "v%s · ✓ Saved at %s (Patch-Safe · Items & Stats Preserved)" % [Settings.game_version, game.last_saved_time] if game.last_saved_time != "" else "v%s · Patch-Safe Auto-Save (Items & Stats Never Reset)" % Settings.game_version
		var sv_col: Color = Color(0.48, 0.96, 0.58) if game.last_saved_time != "" else Color(0.7, 0.68, 0.66)
		_text(Vector2(pr_p.position.x, pr_p.position.y + 106), sv_txt, 11, sv_col, HORIZONTAL_ALIGNMENT_CENTER, pr_p.size.x)
		# 5 Clickable Gothic Menu Buttons
		var pbtns: Array = [
			["Resume Sanctuary", "ESC", GOLD_HI, false],
			["Save Hero & Settings", "F5", Color(0.45, 0.96, 0.58), false],
			["Settings & Hardware", "O", Color(0.65, 0.84, 1.0), false],
			["Save & Return to Title", "C", Color(0.96, 0.78, 0.42), false],
			["Save & Exit to Desktop", "X", Color(1.0, 0.38, 0.32), true],
		]
		for pi in 5:
			var pb: Rect2 = pause_btn_rect(pi)
			_ornate_btn(pb, pbtns[pi][0], pbtns[pi][1], pbtns[pi][2], pb.has_point(mp), pbtns[pi][3])
		_text(Vector2(pr_p.position.x, pr_p.end.y - 14), "Click any option or press its hotkey  ·  [M] Full Map  ·  [F9] Mute Audio  ·  [F11] Fullscreen", 11, Color(0.65, 0.64, 0.66), HORIZONTAL_ALIGNMENT_CENTER, pr_p.size.x)


func _draw_duel_hud(cx: float, mp: Vector2) -> void:
	if game == null or game.net == null or not game.net.is_duel_active() or game.player == null:
		return
	var net = game.net
	var p = game.player
	var rh = net.get_duel_opponent_hero()
	var sw: float = 520.0
	var sr := Rect2(cx - sw * 0.5, 10.0, sw, 54.0)
	_bevel_panel(sr, Color(0.09, 0.03, 0.04, 0.94), Color(1.0, 0.30, 0.26), GOLD_HI)
	# Center score & state badge
	var mid_txt: String = "%d  -  %d" % [net.duel_my_score, net.duel_opp_score]
	_text(Vector2(cx - 56.0, 32.0), mid_txt, 20, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 112.0, true)
	var sub_st: String = ("START IN %d..." % ceili(net.duel_timer)) if net.duel_state == "countdown" else (("RD %d · %ds" % [net.duel_round, ceili(net.duel_timer)]) if net.duel_state == "fighting" else "NEXT ROUND...")
	_text(Vector2(cx - 64.0, 50.0), sub_st, 10, Color(1.0, 0.78, 0.42), HORIZONTAL_ALIGNMENT_CENTER, 128.0, true)
	# Left (Local Player)
	_text(Vector2(sr.position.x + 12.0, 28.0), "%s (YOU)" % p.hero_name.substr(0, 12), 11, Color(0.55, 1.0, 0.74), HORIZONTAL_ALIGNMENT_LEFT, 178.0, true)
	var lbar := Rect2(sr.position.x + 12.0, 36.0, 178.0, 12.0)
	draw_rect(lbar, Color(0.10, 0.02, 0.02, 0.96))
	draw_rect(Rect2(lbar.position, Vector2(lbar.size.x * clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0), lbar.size.y)), Color(0.30, 0.94, 0.54))
	draw_rect(lbar, GOLD_DIM, false, 1.2)
	# Right (Opponent)
	var opp_hp: float = rh.hp if rh != null else 0.0
	var opp_max: float = rh.max_hp if rh != null else 100.0
	_text(Vector2(sr.end.x - 190.0, 28.0), net.duel_opponent_name.substr(0, 14), 11, Color(1.0, 0.52, 0.46), HORIZONTAL_ALIGNMENT_RIGHT, 178.0, true)
	var rbar := Rect2(sr.end.x - 190.0, 36.0, 178.0, 12.0)
	draw_rect(rbar, Color(0.10, 0.02, 0.02, 0.96))
	var rfrac: float = clampf(opp_hp / maxf(opp_max, 1.0), 0.0, 1.0)
	draw_rect(Rect2(rbar.end.x - rbar.size.x * rfrac, rbar.position.y, rbar.size.x * rfrac, rbar.size.y), Color(0.94, 0.22, 0.18))
	draw_rect(rbar, Color(1.0, 0.36, 0.32), false, 1.2)
	# Forfeit mini-button
	var fr: Rect2 = duel_forfeit_rect()
	var fh: bool = fr.has_point(mp)
	draw_rect(fr, Color(0.32, 0.06, 0.06, 0.96) if fh else Color(0.14, 0.04, 0.05, 0.90))
	draw_rect(fr, Color(1.0, 0.38, 0.32), false, 1.1)
	_text(fr.position + Vector2(0, 14), "Forfeit Duel", 10, Color(1.0, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, true)


func _draw_mp_invite_popup(mp: Vector2) -> void:
	if game == null or game.net == null or get_tree().paused or game.modal_open():
		return
	var is_duel: bool = not game.net.pending_duel_invite.is_empty()
	var is_trade: bool = (not is_duel) and (not game.net.pending_trade_invite.is_empty())
	if not is_duel and not is_trade:
		return
	var inv_d: Dictionary = game.net.pending_duel_invite if is_duel else game.net.pending_trade_invite
	var pr: Rect2 = invite_panel_rect()
	var accent: Color = Color(1.0, 0.34, 0.28) if is_duel else GOLD_HI
	_bevel_panel(pr, Color(0.06, 0.045, 0.075, 0.96), accent, GOLD_HI)
	var title_s: String = ("DEATHMATCH DUEL CHALLENGE (Best of %d)" % int(inv_d.get("best_of", 3))) if is_duel else "INCOMING SAFE ITEM TRADE REQUEST"
	var body_s: String = "%s (Lv %d)  ·  %ds remaining" % [String(inv_d.get("from_name", "Player")), int(inv_d.get("from_lv", 1)), ceili(float(inv_d.get("ttl", 10.0)))]
	_text(pr.position + Vector2(14, 24), title_s, 13, accent, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 28.0, true)
	_text(pr.position + Vector2(14, 48), body_s, 12, Color(0.94, 0.92, 0.88), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 200.0, true)
	var ar: Rect2 = invite_accept_rect()
	var ah: bool = ar.has_point(mp)
	draw_rect(ar, Color(0.12, 0.34, 0.18, 0.98) if ah else Color(0.08, 0.22, 0.13, 0.95))
	draw_rect(ar, Color(0.40, 1.0, 0.62), false, 1.4)
	_text(ar.position + Vector2(0, 17), "Accept", 11, Color(0.75, 1.0, 0.84), HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, true)
	var dr: Rect2 = invite_decline_rect()
	var dh: bool = dr.has_point(mp)
	draw_rect(dr, Color(0.32, 0.08, 0.08, 0.98) if dh else Color(0.16, 0.05, 0.06, 0.95))
	draw_rect(dr, Color(1.0, 0.40, 0.34), false, 1.4)
	_text(dr.position + Vector2(0, 17), "Decline", 11, Color(1.0, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x, true)


func _draw_target_bar(cx: float) -> void:
	if game != null and game.net != null and game.net.is_duel_active():
		return
	var boss = game.boss
	var shown = null
	var is_boss_bar: bool = false
	if boss != null and is_instance_valid(boss) and not boss.dead and boss.aggro:
		shown = boss
		is_boss_bar = true
	elif game.last_target != null and is_instance_valid(game.last_target) and not game.last_target.dead and game.last_target_t > 0.0 and not game.last_target.is_prop:
		shown = game.last_target
	if shown == null:
		return
	var is_wb_bar: bool = is_boss_bar and bool(shown.is_world_boss)
	var w: float = 540.0 if is_wb_bar else (490.0 if is_boss_bar else 310.0)
	var h: float = 20.0 if is_wb_bar else (17.0 if is_boss_bar else 12.0)
	var y: float = 16.0
	var r := Rect2(cx - w * 0.5, y + 28, w, h)
	var nc: Color = Color(1.0, 0.54, 0.22) if is_wb_bar else (Color(1.0, 0.84, 0.46) if (is_boss_bar or shown.is_elite) else Color(0.95, 0.92, 0.88))
	_text(Vector2(cx - w * 0.5, y + 20), shown.display_name, 22 if is_wb_bar else (20 if is_boss_bar else 16), nc, HORIZONTAL_ALIGNMENT_CENTER, w, true, is_boss_bar)
	# Ornate gothic iron bar + trailing ghost damage bar + diamond end-caps
	draw_rect(r.grow(3.5), Color(0.03, 0.025, 0.035, 0.96))
	draw_rect(r, Color(0.08, 0.018, 0.02, 0.98))
	var frac: float = clampf(shown.hp / maxf(shown.max_hp, 1.0), 0.0, 1.0)
	if target_ghost_frac > frac:
		draw_rect(Rect2(r.position, Vector2(w * target_ghost_frac, h)), Color(0.96, 0.82, 0.52, 0.82))
	var fill_c: Color = Color(0.92, 0.24, 0.12) if is_wb_bar else (Color(0.78, 0.1, 0.08) if not shown.is_elite else Color(0.88, 0.62, 0.14))
	draw_rect(Rect2(r.position, Vector2(w * frac, h)), fill_c)
	draw_rect(Rect2(r.position, Vector2(w * frac, h * 0.36)), fill_c.lightened(0.35))
	draw_rect(r.grow(1.0), Color(1.0, 0.54, 0.20) if is_wb_bar else (GOLD_HI if is_boss_bar else GOLD_DIM), false, 2.2 if is_wb_bar else 2.0)
	for side in [-1.0, 1.0]:
		var ep := Vector2(cx + side * (w * 0.5 + 7.5), r.get_center().y)
		draw_colored_polygon(PackedVector2Array([ep + Vector2(-7, 0), ep + Vector2(0, -7), ep + Vector2(7, 0), ep + Vector2(0, 7)]), GOLD_DIM)
		draw_circle(ep, 2.6, GOLD_HI)
	# Rank & active DoT/status pills under target bar
	var sub_parts: Array = []
	var t_diff_s: String = String(Data.get_difficulty(game.story_difficulty)["short"])
	if is_wb_bar:
		sub_parts.append("WORLD BOSS TITAN (%s)  ·  %d / %d HP  ·  Slain: %d" % [t_diff_s, int(ceil(shown.hp)), int(shown.max_hp), game.world_boss_kills])
	elif is_boss_bar:
		sub_parts.append("ACT BOSS (%s)  ·  %d / %d HP" % [t_diff_s, int(ceil(shown.hp)), int(shown.max_hp)])
	elif shown.is_elite:
		sub_parts.append("ELITE (%s)  ·  %d / %d HP" % [t_diff_s, int(ceil(shown.hp)), int(shown.max_hp)])
	else:
		sub_parts.append("%s  ·  %d / %d HP" % [t_diff_s, int(ceil(shown.hp)), int(shown.max_hp)])
	if shown.burn_t > 0.0:
		sub_parts.append("BURNING")
	if shown.poison_t > 0.0:
		sub_parts.append("POISONED")
	if shown.slow_t > 0.0:
		sub_parts.append("CHILLED")
	_text(Vector2(cx - w * 0.5, r.end.y + 15), "   ·   ".join(PackedStringArray(sub_parts)), 11, Color(0.86, 0.82, 0.76), HORIZONTAL_ALIGNMENT_CENTER, w, true)


func _draw_quest_tracker() -> void:
	if not _quest_tracker_visible():
		return
	var qw: float = 242.0
	var qh: float = 118.0
	var qr := Rect2(size.x - qw - 14.0, 200.0, qw, qh)
	if game.world_boss_mode:
		var wb: Dictionary = game.active_world_boss()
		var wbc: Color = wb.get("aura", Color(1.0, 0.42, 0.18))
		_bevel_panel(qr, Color(0.075, 0.030, 0.032, 0.92), wbc, GOLD_HI)
		draw_rect(Rect2(qr.position, Vector2(qr.size.x, 3.0)), wbc)
		_text(qr.position + Vector2(12, 22), "WORLD BOSS RAID EVENT", 12, Color(1.0, 0.82, 0.38), HORIZONTAL_ALIGNMENT_LEFT, qw - 24, true)
		draw_line(qr.position + Vector2(10, 29), Vector2(qr.end.x - 10, qr.position.y + 29), Color(wbc.r, wbc.g, wbc.b, 0.5), 1.0)
		_text(qr.position + Vector2(12, 49), "◇ Slay %s" % String(wb["name"]).split(",")[0], 12, Color(1.0, 0.62, 0.42), HORIZONTAL_ALIGNMENT_LEFT, qw - 20, true)
		var wb_sd: bool = game.shrines_done >= game.shrines_total
		_text(qr.position + Vector2(12, 72), "%s Power Shrines (%d/%d)" % ["◆" if wb_sd else "◇", game.shrines_done, game.shrines_total], 11, Color(0.52, 0.96, 0.58) if wb_sd else Color(0.88, 0.90, 0.84), HORIZONTAL_ALIGNMENT_LEFT, qw - 20, wb_sd)
		_text(qr.position + Vector2(12, 100), "Reward: +12% Dmg Buff & Titan Cache", 10, Color(1.0, 0.86, 0.44))
		return
	var act: Dictionary = game.cur_act
	var biome_lbl: String = String(game.dungeon.theme.get("biome", "Dungeon")) if game.dungeon != null else "Realm"
	var biome_col: Color = game.dungeon.theme.get("torch", GOLD_HI) if game.dungeon != null else GOLD_HI
	_bevel_panel(qr, Color(0.045, 0.038, 0.052, 0.88), GOLD_DIM, GOLD_HI)
	draw_rect(Rect2(qr.position, Vector2(qr.size.x, 3.0)), biome_col)
	var qhdr: String = "%s · %s" % [act["act"], act["title"]]
	if String(act["act"]).contains("·"):
		qhdr = String(act["act"])
	elif qhdr.length() > 28:
		qhdr = "%s · %s" % [act["act"], biome_lbl]
	_text(qr.position + Vector2(12, 22), qhdr, 12, biome_col.lightened(0.22), HORIZONTAL_ALIGNMENT_LEFT, qw - 24, true)
	draw_line(qr.position + Vector2(10, 29), Vector2(qr.end.x - 10, qr.position.y + 29), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.5), 1.0)
	var s_done: bool = game.shrines_done >= game.shrines_total
	var sc: Color = Color(0.52, 0.96, 0.58) if s_done else Color(0.92, 0.88, 0.8)
	_text(qr.position + Vector2(12, 49), "%s %s (%d/%d)" % ["◆" if s_done else "◇", act["shrine_name"], game.shrines_done, game.shrines_total], 12, sc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, s_done)
	var bc: Color = Color(0.52, 0.96, 0.58) if game.boss_slain else Color(1.0, 0.74, 0.54)
	_text(qr.position + Vector2(12, 72), "%s %s" % ["◆" if game.boss_slain else "◇", act["boss_goal"]], 12, bc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, game.boss_slain)
	if game.boss_slain:
		_text(qr.position + Vector2(12, 100), "» Enter the Descent Portal", 12, Color(0.86, 0.7, 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	elif game.event_mgr != null and not game.event_mgr.get_joined_event().is_empty():
		var jev: Dictionary = game.event_mgr.get_joined_event()
		_text(qr.position + Vector2(12, 100), "EVENT: %s (%d/%d) · %s" % [jev["name"], game.event_mgr.joined_progress, game.event_mgr.joined_goal, game.event_mgr.format_countdown(jev)], 10, jev["col"], HORIZONTAL_ALIGNMENT_LEFT, qw - 18, true)
	else:
		_text(qr.position + Vector2(12, 100), "[G] Game Hub · [H] Portal · [E] Use", 10, Color(0.45, 0.9, 1.0))


func _draw_story_dialogue() -> void:
	var dlg: Dictionary = game.dialogue
	var dw: float = 700.0
	var dh: float = 178.0
	var dr := Rect2(size.x * 0.5 - dw * 0.5, size.y - dh - 170.0, dw, dh)
	_bevel_panel(dr, Color(0.045, 0.038, 0.052, 0.96), GOLD_HI, GOLD_HI)
	var pr := Rect2(dr.position + Vector2(16, 18), Vector2(104, 140))
	var port: Texture2D = Art.portraits.get(dlg.get("portrait", ""), null)
	if port != null:
		draw_texture_rect(port, pr, false)
	draw_rect(pr, GOLD_HI, false, 2.0)
	_text(dr.position + Vector2(136, 36), dlg.get("title", ""), 18, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false, true)
	_text(dr.position + Vector2(136, 56), dlg.get("speaker", "Elder Rowan"), 13, Color(0.85, 0.78, 0.64), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	draw_multiline_string(Art.font_ui, dr.position + Vector2(136, 80), dlg.get("text", ""), HORIZONTAL_ALIGNMENT_LEFT, dw - 156, 14, 4, Color(0.92, 0.9, 0.86))
	_text(dr.position + Vector2(0, dh - 14), "[ SPACE or Click ]  Continue", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_RIGHT, dw - 18, true)


func _draw_compass_minimap() -> void:
	var p = game.player
	var dg = game.dungeon
	if dg == null or dg.minimap_tex == null:
		return
	var mc: Vector2 = _mm_center()
	var mr: float = _mm_radius()
	var win: int = 40
	var k: float = (mr * 2.0) / float(win)
	var p_tile := Vector2(p.position.x / Dungeon3D.TILE, p.position.z / Dungeon3D.TILE)
	var cyaw: float = game.cam_yaw_cur
	var to_map := func(wp: Vector3) -> Vector2:
		var rel: Vector2 = (Vector2(wp.x / Dungeon3D.TILE, wp.z / Dungeon3D.TILE) - p_tile) * k
		return mc + rel.rotated(cyaw)
	# Story shrine markers (always visible once explored or glowing compass edge)
	for sh in game.shrines:
		if is_instance_valid(sh) and not sh.activated:
			var sm: Vector2 = to_map.call(sh.position)
			var off: Vector2 = sm - mc
			if off.length() > mr - 7.0:
				sm = mc + off.normalized() * (mr - 7.0)
			draw_circle(sm, 4.2, sh.color)
			draw_circle(sm, 1.8, Color.WHITE)
	# Entity dots clipped inside circular compass
	for e in game.enemies:
		if e.is_prop:
			continue
		var mp: Vector2 = to_map.call(e.position)
		if mp.distance_to(mc) < mr - 5.0:
			var ex: int = clampi(floori(e.position.x / Dungeon3D.TILE), 0, Dungeon3D.W - 1)
			var ey: int = clampi(floori(e.position.z / Dungeon3D.TILE), 0, Dungeon3D.H - 1)
			if dg.explored[ey * Dungeon3D.W + ex] == 1:
				draw_circle(mp, 4.0 if e.is_boss else 2.2, Color(1.0, 0.82, 0.25) if e.is_boss else Color(0.92, 0.18, 0.14))
	for m in game.minions:
		if is_instance_valid(m) and not m.dead:
			var mm: Vector2 = to_map.call(m.position)
			if mm.distance_to(mc) < mr - 5.0:
				draw_circle(mm, 2.2, Color(0.4, 0.96, 0.84))
	# Co-Op Party Teammate dots on Compass Minimap!
	if game.net != null and game.net.is_multiplayer():
		for rh in game.net.remote_heroes.values():
			if is_instance_valid(rh) and not rh.dead:
				var rm: Vector2 = to_map.call(rh.position)
				var roff: Vector2 = rm - mc
				if roff.length() > mr - 7.0:
					rm = mc + roff.normalized() * (mr - 7.0)
				draw_circle(rm, 4.4, Color(0.32, 1.0, 0.68))
				draw_circle(rm, 2.0, Color.WHITE)
	if game.portal != null and is_instance_valid(game.portal):
		var pm: Vector2 = to_map.call(game.portal.position)
		if pm.distance_to(mc) < mr - 5.0:
			draw_circle(pm, 4.5, Color(0.75, 0.45, 1.0))
	# Player arrow marker in center (rotated with 360° camera yaw)
	var f2 := Vector2(p.facing.x, p.facing.z)
	f2 = (f2.normalized() if f2.length_squared() > 0.001 else Vector2.UP).rotated(cyaw)
	draw_colored_polygon(PackedVector2Array([mc + f2 * 5.5, mc - f2 * 3.5 + f2.orthogonal() * 3.5, mc - f2 * 3.5 - f2.orthogonal() * 3.5]), Color(0.98, 0.94, 0.72))
	# Subtle inner compass radar ring, Waypoint diamond & Sanctuary NPC markers
	draw_arc(mc, mr * 0.52, 0, TAU, 40, Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.16), 1.0)
	if game.waypoint != null and is_instance_valid(game.waypoint):
		var wm: Vector2 = to_map.call(game.waypoint.position)
		if wm.distance_to(mc) < mr - 5.0:
			draw_colored_polygon(PackedVector2Array([wm + Vector2(0, -5), wm + Vector2(5, 0), wm + Vector2(0, 5), wm + Vector2(-5, 0)]), Color(0.35, 0.9, 1.0))
	for tp in [game.town_portal, game.dungeon_portal]:
		if tp != null and is_instance_valid(tp):
			var tm: Vector2 = to_map.call(tp.position)
			if tm.distance_to(mc) < mr - 5.0:
				draw_circle(tm, 3.6, Color(0.4, 0.95, 1.0))
	for npc in game.npcs:
		if is_instance_valid(npc):
			var nm: Vector2 = to_map.call(npc.position)
			if nm.distance_to(mc) < mr - 5.0:
				draw_circle(nm, 3.0, npc.accent)
	for g in game.guards:
		if is_instance_valid(g):
			var gm: Vector2 = to_map.call(g.position)
			if gm.distance_to(mc) < mr - 5.0:
				draw_circle(gm, 2.3, Color(0.5, 0.85, 1.0))
	# Ornate beveled iron/bronze compass bezel
	draw_arc(mc, mr + 5.0, 0, TAU, 64, Color(0.03, 0.025, 0.03, 0.96), 8.0)
	draw_arc(mc, mr + 3.5, 0, TAU, 64, GOLD_DIM, 3.0)
	draw_arc(mc, mr + 1.0, 0, TAU, 64, Color(0.94, 0.82, 0.58, 0.5), 1.2)
	for i in 8:
		var a: float = TAU * i / 8.0
		var p0: Vector2 = mc + Vector2(cos(a), sin(a)) * (mr - 3.0)
		var p1: Vector2 = mc + Vector2(cos(a), sin(a)) * (mr + 4.5)
		draw_line(p0, p1, GOLD_HI if i % 2 == 0 else GOLD_DIM, 1.8 if i % 2 == 0 else 1.0)
	# Cardinal compass markers rotating smoothly with 360° camera yaw!
	var nc := mc + Vector2(0, -mr - 3.0).rotated(cyaw)
	draw_circle(nc, 10.5, Color(0.06, 0.05, 0.06, 0.98))
	draw_arc(nc, 10.5, 0, TAU, 20, GOLD_HI, 1.8)
	_text(nc + Vector2(-10.5, 4), "N", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 21.0, true)
	for card in [[Vector2(mr + 2.0, 0), "E"], [Vector2(0, mr + 2.0), "S"], [Vector2(-mr - 2.0, 0), "W"]]:
		var cp: Vector2 = mc + (card[0] as Vector2).rotated(cyaw)
		draw_circle(cp, 7.5, Color(0.06, 0.05, 0.06, 0.92))
		draw_arc(cp, 7.5, 0, TAU, 14, GOLD_DIM, 1.2)
		_text(cp + Vector2(-7.5, 3.5), card[1], 9, Color(0.84, 0.76, 0.58), HORIZONTAL_ALIGNMENT_CENTER, 15.0, true)
