class_name WaypointUI
extends Control
## Diablo-style Ashfall Waypoint Fast-Travel & Act Teleportation Network.
## Lets players teleport to Ashfall Walled Town, their active Return Portal, floor Shrines,
## Boss Chamber threshold, or jump directly between Acts I, II, III, and Nightmare Tiers.

var game
var hover_row: int = -1
var entries: Array = []

const PANEL := Vector2(640, 520)
const IRON_DARK := Color(0.048, 0.044, 0.062, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.88, 0.74, 0.44, 0.98)
const CYAN_WP := Color(0.35, 0.88, 1.0, 0.98)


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
	entries.clear()
	if game == null or game.dungeon == null:
		return
	var wp_pos: Vector3 = game.town_waypoint_pos()
	entries.append({
		"title": "Ashfall Walled Town · Central Waypoint",
		"sub": "Safe Hub · 8 NPCs, Watchtowers, Mayor, Forge & Healer",
		"tag": "TOWN",
		"col": CYAN_WP,
		"kind": "pos",
		"pos": wp_pos + Vector3(0, 0, 1.8),
	})
	if game.dungeon_portal != null and is_instance_valid(game.dungeon_portal):
		entries.append({
			"title": "Return Portal · Active Dungeon Location",
			"sub": "Warp straight back to where you opened your Town Portal",
			"tag": "RETURN",
			"col": Color(0.45, 0.96, 0.82),
			"kind": "pos",
			"pos": game.dungeon_portal.position,
		})
	for i in game.shrines.size():
		var sh = game.shrines[i]
		if is_instance_valid(sh):
			var st: String = "Completed" if sh.activated else "Active Objective"
			entries.append({
				"title": "%s #%d (%s)" % [sh.shrine_name, i + 1, st],
				"sub": "Fast-travel near %s in %s" % [sh.shrine_name, game.cur_act.get("zone", "Dungeon")],
				"tag": "SHRINE",
				"col": sh.color,
				"kind": "pos",
				"pos": game.dungeon.ray_clip(sh.position, sh.position + Vector3(0, 0, 2.2), 0.7),
			})
	if game.dungeon.rooms.size() > game.dungeon.boss_room:
		var bc: Vector3 = game.dungeon.room_center_3d(game.dungeon.boss_room)
		var b_near: Vector3 = game.dungeon.ray_clip(bc, bc + Vector3(0, 0, 4.2), 0.7)
		entries.append({
			"title": "Boss Lair · %s" % game.dungeon.theme.get("boss", "Floor Boss"),
			"sub": "Teleport directly to the Act Boss chamber",
			"tag": "BOSS",
			"col": Color(1.0, 0.42, 0.24),
			"kind": "pos",
			"pos": b_near,
		})
	# Fast-Travel between Campaign Acts
	var act_list: Array = [
		[1, "Act I · The Sunken Crypt", "Malgrath, the Bone Lord · Area Lv 1", Color(0.76, 0.84, 1.0)],
		[2, "Act II · Bonewood Catacombs", "Vorkha, the Plaguebringer · Area Lv 3", Color(0.48, 0.95, 0.48)],
		[3, "Act III · Hellfire Depths", "Azmodrak, the Cinder Tyrant · Area Lv 5", Color(1.0, 0.48, 0.24)],
		[4, "Nightmare Rift · Floor IV", "Endless Torment · High-Level Loot", Color(0.88, 0.45, 1.0)],
	]
	for a in act_list:
		var fn: int = int(a[0])
		var cur_tag: String = "CURRENT" if game.floor_n == fn else "ACT %d" % fn
		entries.append({
			"title": a[1],
			"sub": a[2],
			"tag": cur_tag,
			"col": a[3],
			"kind": "floor",
			"floor_n": fn,
		})


func _row_rect(i: int) -> Rect2:
	return Rect2(26.0, 108.0 + i * 40.0, PANEL.x - 52.0, 35.0)


func _close_rect() -> Rect2:
	return Rect2(PANEL.x * 0.5 - 110.0, PANEL.y - 48.0, 220.0, 34.0)


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		hover_row = -1
		for i in mini(9, entries.size()):
			if _row_rect(i).has_point(event.position):
				hover_row = i
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _close_rect().has_point(event.position):
			close()
			accept_event()
			return
		for i in mini(9, entries.size()):
			if _row_rect(i).has_point(event.position):
				var e: Dictionary = entries[i]
				close()
				if e["kind"] == "pos":
					game.teleport_player_to(e["pos"], e["title"])
				elif e["kind"] == "floor":
					game.warp_to_floor(int(e["floor_n"]))
				accept_event()
				return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw() -> void:
	if not visible:
		return
	var mp: Vector2 = get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 96), Color(0.06, 0.08, 0.11, 0.94))
	draw_rect(Rect2(0, 0, PANEL.x, 3), CYAN_WP)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.4)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(CYAN_WP.r, CYAN_WP.g, CYAN_WP.b, 0.25), false, 1.0)
	draw_line(Vector2(18, 96), Vector2(PANEL.x - 18, 96), GOLD_DIM, 1.4)

	_t(Vector2(0, 38), "ASHFALL WAYPOINT TELEPORT", 26, CYAN_WP, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 62), "Select any destination to warp instantly  ·  Press [H] in the dungeon for Town Portal", 12, Color(0.84, 0.86, 0.9), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)
	_t(Vector2(0, 82), "Current Location: Floor %d · %s" % [game.floor_n, game.cur_act.get("zone", "Sanctuary")], 12, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	for i in mini(9, entries.size()):
		var e: Dictionary = entries[i]
		var r: Rect2 = _row_rect(i)
		var hov: bool = hover_row == i
		var col: Color = e["col"]
		draw_rect(r, Color(0.14, 0.17, 0.22, 0.96) if hov else Color(0.07, 0.075, 0.1, 0.92))
		draw_rect(Rect2(r.position, Vector2(5.0, r.size.y)), col)
		draw_rect(r, col if hov else Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.65), false, 1.6 if hov else 1.2)
		_t(r.position + Vector2(14, 15), e["title"], 13, Color(1, 0.98, 0.92) if hov else col.lightened(0.18), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_t(r.position + Vector2(14, 29), e["sub"], 10, Color(0.76, 0.78, 0.8))
		var tr := Rect2(r.end.x - 76.0, r.position.y + 7.0, 66.0, 20.0)
		draw_rect(tr, Color(0.04, 0.05, 0.07, 0.92))
		draw_rect(tr, col, false, 1.1)
		_t(tr.position + Vector2(0, 14), e["tag"], 10, col, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)

	var cr: Rect2 = _close_rect()
	var ch: bool = cr.has_point(mp)
	draw_rect(cr, Color(0.18, 0.14, 0.2, 0.96) if ch else Color(0.08, 0.07, 0.1, 0.92))
	draw_rect(cr, GOLD_HI if ch else GOLD_DIM, false, 1.5)
	_t(cr.position + Vector2(0, 22), "Close Waypoint Map [ESC]", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)
