class_name WaypointUI
extends Control
## Diablo-style Ashfall Waypoint Fast-Travel & 6-Biome World Expedition Network.
## Lets players teleport inside the current map, jump to any of the 6 Campaign Biomes
## (Crypt, Jungle Ruins, Desert Oasis, Catacombs, Frostpeak Citadel, Hellfire Depths),
## or roll a Random Biome Expedition on demand.

var game
var hover_left: int = -1
var hover_right: int = -1
var left_entries: Array = []
var right_entries: Array = []

const PANEL := Vector2(920, 624)
const IRON_DARK := Color(0.045, 0.042, 0.058, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.90, 0.76, 0.44, 0.98)
const CYAN_WP := Color(0.35, 0.90, 1.0, 0.98)


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open() -> void:
	_rebuild_entries()
	visible = true
	_center()
	if game.inv != null:
		game.inv.visible = false
	if game.shop != null:
		game.shop.visible = false
	if game.settings_ui != null:
		game.settings_ui.visible = false
	if game.creator_ui != null:
		game.creator_ui.visible = false
	if game.stats_ui != null:
		game.stats_ui.visible = false
	if game.skills_ui != null:
		game.skills_ui.visible = false
	if game.has_method("stop_player_move"):
		game.stop_player_move()
	game.sfx.play("click")
	queue_redraw()


func close() -> void:
	visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _rebuild_entries() -> void:
	left_entries.clear()
	right_entries.clear()
	if game == null or game.dungeon == null:
		return
	var wp_pos: Vector3 = game.town_waypoint_pos()
	left_entries.append({
		"title": "Ashfall Walled Town · Waypoint",
		"sub": "Safe Hub · 8 NPCs, Guards, Mayor, Forge & Healer",
		"tag": "TOWN",
		"col": CYAN_WP,
		"kind": "pos",
		"pos": wp_pos + Vector3(0, 0, 1.8),
	})
	if game.dungeon_portal != null and is_instance_valid(game.dungeon_portal):
		left_entries.append({
			"title": "Return Portal · Dungeon Spot",
			"sub": "Warp straight back to your open Town Portal",
			"tag": "RETURN",
			"col": Color(0.45, 0.96, 0.82),
			"kind": "pos",
			"pos": game.dungeon_portal.position,
		})
	for i in game.shrines.size():
		var sh = game.shrines[i]
		if is_instance_valid(sh):
			var st: String = "Done" if sh.activated else "Active"
			left_entries.append({
				"title": "%s #%d (%s)" % [sh.shrine_name, i + 1, st],
				"sub": "Warp near objective in %s" % game.cur_act.get("zone", "Dungeon"),
				"tag": "SHRINE",
				"col": sh.color,
				"kind": "pos",
				"pos": game.dungeon.ray_clip(sh.position, sh.position + Vector3(0, 0, 2.2), 0.7),
			})
	if game.dungeon.rooms.size() > game.dungeon.boss_room:
		var bc: Vector3 = game.dungeon.room_center_3d(game.dungeon.boss_room)
		var b_near: Vector3 = game.dungeon.ray_clip(bc, bc + Vector3(0, 0, 4.2), 0.7)
		var b_name: String = String(game.dungeon.theme.get("boss", "Boss"))
		var boss_done: bool = game.boss_slain or (game.floor_n <= Story.ACTS.size() and game.completed_acts.has(game.floor_n))
		left_entries.append({
			"title": ("Boss Lair · %s (Done ✓)" % b_name) if boss_done else ("Boss Lair · %s" % b_name),
			"sub": "Boss Defeated · Chapter Complete ✓" if boss_done else "Teleport directly to the Act Boss chamber",
			"tag": "DONE ✓" if boss_done else "BOSS",
			"col": Color(0.32, 1.0, 0.56) if boss_done else Color(1.0, 0.42, 0.24),
			"kind": "pos",
			"pos": b_near,
		})
	if game.dungeon.treasure_room >= 0 and game.dungeon.rooms.size() > game.dungeon.treasure_room:
		var tc: Vector3 = game.dungeon.room_center_3d(game.dungeon.treasure_room)
		left_entries.append({
			"title": "Hidden Golden Treasure Vault",
			"sub": "Bonus Golden Chests & Arcane Crystal Cache!",
			"tag": "VAULT",
			"col": Color(1.0, 0.86, 0.28),
			"kind": "pos",
			"pos": game.dungeon.ray_clip(tc, tc + Vector3(0, 0, 2.4), 0.7),
		})
	left_entries.append({
		"title": "Roll Random Realm & Dungeon!",
		"sub": "Randomize from all 10 Biomes + 4 Layouts + Modifiers!",
		"tag": "RANDOM",
		"col": Color(0.98, 0.78, 0.28),
		"kind": "random_biome",
	})

	# Right Column: All 10 Campaign Story Realms + Endless Nightmare Rift
	var act_list: Array = [
		[1, 0, "Act I · The Sunken Crypt", "Malgrath, the Bone Lord", Color(0.76, 0.84, 1.0)],
		[2, 1, "Act II · Emerald Ruin Jungle", "Xolthar, the Verdant Maw", Color(0.36, 0.96, 0.56)],
		[3, 2, "Act III · Sunscorch Desert Oasis", "Serek, the Sand Pharaoh", Color(1.0, 0.82, 0.34)],
		[4, 3, "Act IV · Bonewood Catacombs", "Vorkha, the Plaguebringer", Color(0.54, 0.96, 0.44)],
		[5, 4, "Act V · Frostpeak Citadel", "Skorvath, Glacier King", Color(0.46, 0.90, 1.0)],
		[6, 5, "Act VI · Hellfire Depths", "Azmodrak, Cinder Tyrant", Color(1.0, 0.46, 0.24)],
		[7, 6, "Act VII · Sunken Abyssal Reef", "Thalassor, Tide Leviathan", Color(0.24, 0.96, 0.92)],
		[8, 7, "Act VIII · Astral Void Spire", "Xal'korath, Void Weaver", Color(0.78, 0.44, 1.0)],
		[9, 8, "Act IX · Crimson Blood Citadel", "Lord Valerius, Blood Sovereign", Color(1.0, 0.28, 0.32)],
		[10, 9, "Act X · Golden Sky Sanctum", "Aurelion, Fallen Archon", Color(1.0, 0.88, 0.38)],
		[11, -1, "Endless Nightmare Rift · Random", "High-Loot Randomized 10-Biome Rift", Color(0.88, 0.52, 1.0)],
	]
	for a in act_list:
		var fn: int = int(a[0])
		var bi: int = int(a[1])
		var is_cur: bool = (game.floor_n == fn and (bi < 0 or game.dungeon.theme_idx == bi))
		var is_done: bool = fn <= 10 and (game.completed_acts.has(fn) or (is_cur and game.boss_slain))
		var tag_s: String = "DONE ✓" if is_done else ("HERE" if is_cur else ("ACT %d" % fn if fn <= 10 else "RIFT"))
		var row_title: String = ("%s  ✓" % a[2]) if is_done else String(a[2])
		var row_sub: String = ("%s · Boss Defeated ✓ (Here)" % a[3]) if (is_done and is_cur) else (("%s · Boss Defeated ✓" % a[3]) if is_done else String(a[3]))
		var row_col: Color = Color(0.32, 1.0, 0.56) if is_done else a[4]
		right_entries.append({
			"title": row_title,
			"sub": row_sub,
			"tag": tag_s,
			"col": row_col,
			"kind": "floor",
			"floor_n": fn,
			"biome_idx": bi,
		})


func _left_rect(i: int) -> Rect2:
	return Rect2(24.0, 128.0 + i * 54.0, 420.0, 46.0)


func _right_rect(i: int) -> Rect2:
	return Rect2(464.0, 126.0 + i * 39.5, 432.0, 35.0)


func _close_rect() -> Rect2:
	return Rect2(PANEL.x * 0.5 - 115.0, PANEL.y - 46.0, 230.0, 34.0)


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		hover_left = -1
		hover_right = -1
		for i in mini(8, left_entries.size()):
			if _left_rect(i).has_point(event.position):
				hover_left = i
		for i in mini(11, right_entries.size()):
			if _right_rect(i).has_point(event.position):
				hover_right = i
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _close_rect().has_point(event.position):
			close()
			accept_event()
			return
		for i in mini(8, left_entries.size()):
			if _left_rect(i).has_point(event.position):
				var e: Dictionary = left_entries[i]
				close()
				if e["kind"] == "pos":
					game.teleport_player_to(e["pos"], e["title"])
				elif e["kind"] == "random_biome":
					game.warp_random_biome()
				accept_event()
				return
		for i in mini(11, right_entries.size()):
			if _right_rect(i).has_point(event.position):
				var e2: Dictionary = right_entries[i]
				close()
				game.warp_to_floor(int(e2["floor_n"]), int(e2["biome_idx"]))
				accept_event()
				return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw_row(r: Rect2, e: Dictionary, hov: bool, compact: bool = false) -> void:
	var col: Color = e["col"]
	draw_rect(r, Color(0.14, 0.17, 0.22, 0.96) if hov else Color(0.07, 0.072, 0.098, 0.94))
	draw_rect(Rect2(r.position, Vector2(5.0, r.size.y)), col)
	draw_rect(r, col if hov else Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.65), false, 1.8 if hov else 1.2)
	_t(r.position + Vector2(12, 14 if compact else 18), e["title"], 11 if compact else 13, Color(1, 0.98, 0.92) if hov else col.lightened(0.18), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 90, true)
	_t(r.position + Vector2(12, 28 if compact else 35), e["sub"], 9 if compact else 10, Color(0.76, 0.78, 0.82), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 90)
	var th_b: float = 20.0 if compact else 22.0
	var tr := Rect2(r.end.x - 74.0, r.position.y + (r.size.y - th_b) * 0.5, 66.0, th_b)
	draw_rect(tr, Color(0.04, 0.05, 0.07, 0.94))
	draw_rect(tr, col, false, 1.1)
	_t(tr.position + Vector2(0, 14 if compact else 15), e["tag"], 9 if compact else 10, col, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)


func _draw() -> void:
	if not visible:
		return
	var mp: Vector2 = get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 96), Color(0.06, 0.08, 0.11, 0.96))
	draw_rect(Rect2(0, 0, PANEL.x, 3), CYAN_WP)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.4)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(CYAN_WP.r, CYAN_WP.g, CYAN_WP.b, 0.24), false, 1.0)
	draw_line(Vector2(18, 96), Vector2(PANEL.x - 18, 96), GOLD_DIM, 1.4)

	_t(Vector2(0, 36), "ASHFALL 10-REALM WAYPOINT & EXPEDITION MAP", 24, CYAN_WP, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 59), "Warp across all 10 Story Realms (Crypt, Jungle, Desert, Frost, Hellfire, Abyssal Reef, Void Spire, Blood Citadel & Sky Sanctum)!", 11, Color(0.84, 0.86, 0.9), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)
	var mod_lbl: String = String(game.cur_mod.get("name", "")) if game != null else ""
	var diff_lbl: String = String(Data.get_difficulty(game.story_difficulty)["short"]) if game != null else "NORMAL"
	_t(Vector2(0, 80), "Floor %d · %s · %s · Cleared: %d/10 Acts · Mod: %s" % [game.floor_n, game.cur_act.get("zone", "Sanctuary"), diff_lbl, game.completed_acts.size(), mod_lbl], 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	_t(Vector2(26, 118), "LOCAL FAST-TRAVEL, VAULT & RANDOMIZER", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_t(Vector2(466, 118), "10 CAMPAIGN STORY REALMS & ENDLESS RIFTS", 11, CYAN_WP, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

	for i in mini(8, left_entries.size()):
		_draw_row(_left_rect(i), left_entries[i], hover_left == i, false)
	for i in mini(11, right_entries.size()):
		_draw_row(_right_rect(i), right_entries[i], hover_right == i, true)

	var cr: Rect2 = _close_rect()
	var ch: bool = cr.has_point(mp)
	draw_rect(cr, Color(0.18, 0.14, 0.2, 0.96) if ch else Color(0.08, 0.07, 0.1, 0.92))
	draw_rect(cr, GOLD_HI if ch else GOLD_DIM, false, 1.6)
	_t(cr.position + Vector2(0, 22), "Close Waypoint Map [ESC]", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)
