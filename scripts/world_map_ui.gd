class_name WorldMapUI
extends Control
## Full-Screen Interactive Story World Map & Complete Floor Blueprint ([M] or HUD button).
## Tab 0: Full Floor Map ("See All Map") — displays every room, corridor, Town NPC, Shrine, Boss,
##        surrounding Mountain Range border, one-click Reveal Fog, and direct click-to-warp!
## Tab 1: 6-Realm Story Atlas — dark-fantasy illustrated continental map of all 6 Biomes & Mountain Regions.

var game
var tab: int = 0 # 0 = Full Floor Map, 1 = 22-Biome Story & Expanded World Atlas
var atlas_filter: int = 0 # 0 All, 1 Campaign (14), 2 Expanded (8), 3 Active Events, 4 Corrupted
var hover_pin: int = -1
var hover_realm: int = -1
var _pins: Array = []

const PANEL := Vector2(960, 620)
const IRON_DARK := Color(0.045, 0.040, 0.055, 0.98)
const GOLD_DIM := Color(0.50, 0.40, 0.24, 0.94)
const GOLD_HI := Color(0.92, 0.78, 0.46, 0.98)
const CYAN_WP := Color(0.38, 0.90, 1.0, 0.98)

const REALM_NODES: Array = [
	{"act": 1, "b": 0, "nx": 0.10, "ny": 0.19, "name": "Sunken Crypt", "sub": "Act I", "boss": "Malgrath", "col": Color(0.76, 0.84, 1.0)},
	{"act": 2, "b": 1, "nx": 0.29, "ny": 0.17, "name": "Emerald Jungle", "sub": "Act II", "boss": "Xolthar", "col": Color(0.35, 0.95, 0.54)},
	{"act": 3, "b": 2, "nx": 0.49, "ny": 0.19, "name": "Sunscorch Desert", "sub": "Act III", "boss": "Serek", "col": Color(1.0, 0.80, 0.32)},
	{"act": 4, "b": 3, "nx": 0.69, "ny": 0.17, "name": "Bonewood Vaults", "sub": "Act IV", "boss": "Vorkha", "col": Color(0.52, 0.96, 0.42)},
	{"act": 5, "b": 4, "nx": 0.89, "ny": 0.19, "name": "Frostpeak Peaks", "sub": "Act V", "boss": "Skorvath", "col": Color(0.48, 0.90, 1.0)},
	{"act": 6, "b": 5, "nx": 0.89, "ny": 0.50, "name": "Hellfire Depths", "sub": "Act VI", "boss": "Azmodrak", "col": Color(1.0, 0.44, 0.22)},
	{"act": 7, "b": 6, "nx": 0.69, "ny": 0.51, "name": "Abyssal Reef", "sub": "Act VII", "boss": "Thalassor", "col": Color(0.24, 0.96, 0.92)},
	{"act": 8, "b": 7, "nx": 0.49, "ny": 0.49, "name": "Astral Void", "sub": "Act VIII", "boss": "Xal'korath", "col": Color(0.78, 0.44, 1.0)},
	{"act": 9, "b": 8, "nx": 0.29, "ny": 0.51, "name": "Blood Citadel", "sub": "Act IX", "boss": "Valerius", "col": Color(1.0, 0.28, 0.32)},
	{"act": 10, "b": 9, "nx": 0.10, "ny": 0.50, "name": "Sky Sanctum", "sub": "Act X", "boss": "Aurelion", "col": Color(1.0, 0.88, 0.38)},
	{"act": 11, "b": 10, "nx": 0.17, "ny": 0.81, "name": "Obsidian Wastes", "sub": "Act XI", "boss": "Ignis-Vael", "col": Color(1.0, 0.52, 0.18)},
	{"act": 12, "b": 11, "nx": 0.40, "ny": 0.82, "name": "Witchwood Bog", "sub": "Act XII", "boss": "Morvanna", "col": Color(0.32, 1.0, 0.62)},
	{"act": 13, "b": 12, "nx": 0.64, "ny": 0.81, "name": "Clockwork Bastion", "sub": "Act XIII", "boss": "Chronos-IX", "col": Color(0.98, 0.78, 0.32)},
	{"act": 14, "b": 13, "nx": 0.87, "ny": 0.81, "name": "Eclipse Throne", "sub": "Act XIV", "boss": "Nyxarion", "col": Color(0.86, 0.62, 1.0)},
]


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open(start_tab: int = 0) -> void:
	tab = start_tab
	visible = true
	_center()
	if game != null:
		for m in [game.inv, game.shop, game.settings_ui, game.creator_ui, game.waypoint_ui, game.stats_ui, game.skills_ui]:
			if m != null:
				m.visible = false
		if game.has_method("stop_player_move"):
			game.stop_player_move()
		if game.sfx != null:
			game.sfx.play("click")
	_rebuild_pins()
	queue_redraw()


func close() -> void:
	visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _map_rect() -> Rect2:
	return Rect2(26.0, 118.0, PANEL.x - 52.0, PANEL.y - 182.0)


func _tab_rect(i: int) -> Rect2:
	return Rect2(26.0 + i * 246.0, 76.0, 236.0, 32.0)


func _reveal_btn_rect() -> Rect2:
	return Rect2(PANEL.x - 246.0, 76.0, 220.0, 32.0)


func _rand_btn_rect() -> Rect2:
	return Rect2(26.0, PANEL.y - 48.0, 224.0, 34.0)


func _wb_btn_rect() -> Rect2:
	return Rect2(262.0, PANEL.y - 48.0, 246.0, 34.0)


func _close_rect() -> Rect2:
	return Rect2(PANEL.x - 246.0, PANEL.y - 48.0, 220.0, 34.0)


func _cell_to_ui(cx: float, cy: float) -> Vector2:
	var mr: Rect2 = _map_rect().grow(-18.0)
	var sx: float = mr.size.x / float(Dungeon3D.W)
	var sy: float = mr.size.y / float(Dungeon3D.H)
	var sc: float = minf(sx, sy)
	var ox: float = mr.position.x + (mr.size.x - float(Dungeon3D.W) * sc) * 0.5
	var oy: float = mr.position.y + (mr.size.y - float(Dungeon3D.H) * sc) * 0.5
	return Vector2(ox + cx * sc, oy + cy * sc)


func _world_to_ui(wp: Vector3) -> Vector2:
	return _cell_to_ui(wp.x / Dungeon3D.TILE, wp.z / Dungeon3D.TILE)


func _rebuild_pins() -> void:
	_pins.clear()
	if game == null or game.dungeon == null:
		return
	var wp_pos: Vector3 = game.town_waypoint_pos()
	_pins.append({"label": "Ashfall Walled Town", "col": CYAN_WP, "pos": wp_pos + Vector3(0, 0, 1.8), "ui": _world_to_ui(wp_pos), "r": 11.0})
	for i in game.shrines.size():
		var sh = game.shrines[i]
		if is_instance_valid(sh):
			var st: String = "Done" if sh.activated else "Objective"
			var dest: Vector3 = game.dungeon.ray_clip(sh.position, sh.position + Vector3(0, 0, 2.2), 0.7)
			_pins.append({"label": "%s #%d (%s)" % [sh.shrine_name, i + 1, st], "col": sh.color, "pos": dest, "ui": _world_to_ui(sh.position), "r": 9.0})
	if game.dungeon.treasure_room >= 0 and game.dungeon.rooms.size() > game.dungeon.treasure_room:
		var tc: Vector3 = game.dungeon.room_center_3d(game.dungeon.treasure_room)
		var t_near: Vector3 = game.dungeon.ray_clip(tc, tc + Vector3(0, 0, 2.2), 0.7)
		_pins.append({"label": "Treasure Vault", "col": Color(1.0, 0.86, 0.28), "pos": t_near, "ui": _world_to_ui(tc), "r": 9.5})
	if game.dungeon.rooms.size() > game.dungeon.boss_room:
		var bc: Vector3 = game.dungeon.room_center_3d(game.dungeon.boss_room)
		var b_near: Vector3 = game.dungeon.ray_clip(bc, bc + Vector3(0, 0, 4.2), 0.7)
		var b_name: String = String(game.dungeon.theme.get("boss", "Boss"))
		var boss_done: bool = game.boss_slain or (game.floor_n <= Story.ACTS.size() and game.completed_acts.has(game.floor_n))
		_pins.append({
			"label": ("Boss: %s (DONE ✓)" % b_name) if boss_done else ("Boss: %s" % b_name),
			"col": Color(0.32, 1.0, 0.56) if boss_done else Color(1.0, 0.36, 0.22),
			"pos": b_near,
			"ui": _world_to_ui(bc),
			"r": 11.0,
		})


func _process(_delta: float) -> void:
	if visible:
		_center()
		_rebuild_pins()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var mr: Rect2 = _map_rect()
	if event is InputEventMouseMotion:
		hover_pin = -1
		hover_realm = -1
		if tab == 0:
			for i in _pins.size():
				if event.position.distance_to(_pins[i]["ui"]) <= 18.0:
					hover_pin = i
		else:
			for i in REALM_NODES.size():
				var rn: Dictionary = REALM_NODES[i]
				var rp := Vector2(mr.position.x + mr.size.x * float(rn["nx"]), mr.position.y + mr.size.y * float(rn["ny"]))
				if event.position.distance_to(rp) <= 28.0:
					hover_realm = i
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _close_rect().has_point(event.position):
			close()
			accept_event()
			return
		for ti in 2:
			if _tab_rect(ti).has_point(event.position):
				tab = ti
				game.sfx.play("click")
				queue_redraw()
				accept_event()
				return
		if _reveal_btn_rect().has_point(event.position) and game.dungeon != null:
			game.dungeon.reveal_all()
			game.sfx.play("buff", -6.0)
			game.hud.log_msg("Full Map Revealed across %s!" % game.dungeon.theme.get("name", "Realm"), CYAN_WP)
			queue_redraw()
			accept_event()
			return
		if _rand_btn_rect().has_point(event.position):
			close()
			game.warp_random_biome()
			accept_event()
			return
		if _wb_btn_rect().has_point(event.position):
			close()
			game.enter_world_boss_raid()
			accept_event()
			return
		if tab == 0:
			for i in _pins.size():
				if event.position.distance_to(_pins[i]["ui"]) <= 18.0:
					var pin: Dictionary = _pins[i]
					close()
					game.teleport_player_to(pin["pos"], pin["label"])
					accept_event()
					return
		else:
			# Biome Filter Pills along top of Atlas
			for fi in 5:
				var fr := Rect2(mr.position.x + 12.0 + fi * 124.0, mr.position.y + 8.0, 118.0, 22.0)
				if fr.has_point(event.position):
					atlas_filter = fi
					game.sfx.play("click")
					queue_redraw()
					accept_event()
					return
			var b_list: Array = _filtered_atlas_biomes()
			for i in b_list.size():
				var b: BiomeDef = b_list[i]
				var rp := Vector2(mr.position.x + mr.size.x * b.map_pos.x, mr.position.y + 34.0 + (mr.size.y - 44.0) * b.map_pos.y)
				if event.position.distance_to(rp) <= 26.0:
					if not Biomes.is_unlocked(b, game.completed_acts, game.campaign_skipped, game.player.level if game.player != null else 1):
						game.hud.log_msg("Locked: %s" % b.discovery_req, Color(1.0, 0.42, 0.30))
						accept_event()
						return
					close()
					if b.is_expanded:
						game.warp_to_biome(b.id, maxi(game.floor_n, b.min_level / 2 + 1))
					else:
						game.warp_to_floor(b.theme_idx + 1, b.theme_idx)
					accept_event()
					return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw_mountain_glyph(c: Vector2, sc: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(-24.0 * sc, 12.0 * sc),
		c + Vector2(-8.0 * sc, -14.0 * sc),
		c + Vector2(2.0 * sc, -2.0 * sc),
		c + Vector2(12.0 * sc, -20.0 * sc),
		c + Vector2(26.0 * sc, 12.0 * sc),
	])
	draw_colored_polygon(pts, col.darkened(0.35))
	draw_polyline(pts, col.lightened(0.25), 1.4)
	# Snow/highlight ridge peak
	var cap := PackedVector2Array([c + Vector2(6.0 * sc, -11.0 * sc), c + Vector2(12.0 * sc, -20.0 * sc), c + Vector2(17.5 * sc, -10.0 * sc)])
	draw_colored_polygon(cap, Color(col.r, col.g, col.b, 0.65).lightened(0.45))


func _draw() -> void:
	if not visible or game == null:
		return
	var mp: Vector2 = get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 68), Color(0.075, 0.064, 0.092, 0.96))
	draw_rect(Rect2(0, 0, PANEL.x, 3), GOLD_HI)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.22), false, 1.0)

	var th: Dictionary = game.dungeon.theme if game.dungeon != null else {}
	var lay_s: String = game.dungeon.layout_name if game.dungeon != null else "Labyrinth"
	var mod_s: String = String(game.cur_mod.get("name", "")) if game != null else ""
	_t(Vector2(0, 34), "ASHFALL 14-REALM STORY ATLAS  &  FULL WORLD MAP", 23, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 56), "%s (%s)  ·  Layout: %s  ·  Modifier: %s  ·  Click any pin to Warp!" % [th.get("name", "Sanctuary"), th.get("biome", "Realm"), lay_s, mod_s], 11, Color(0.86, 0.84, 0.8), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	# Tabs + Reveal All button
	var t_names: Array = ["1. Full Floor Map (See All)", "2. Story World Atlas (14 Realms)"]
	for ti in 2:
		var tr: Rect2 = _tab_rect(ti)
		var active: bool = tab == ti
		draw_rect(tr, Color(0.18, 0.14, 0.09, 0.98) if active else Color(0.07, 0.065, 0.09, 0.92))
		draw_rect(tr, GOLD_HI if active else GOLD_DIM, false, 1.8 if active else 1.2)
		_t(tr.position + Vector2(0, 21), t_names[ti], 12, GOLD_HI if active else Color(0.8, 0.78, 0.74), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)

	var rbr: Rect2 = _reveal_btn_rect()
	var rbh: bool = rbr.has_point(mp)
	draw_rect(rbr, Color(0.10, 0.22, 0.28, 0.96) if rbh else Color(0.05, 0.10, 0.14, 0.92))
	draw_rect(rbr, CYAN_WP if rbh else Color(0.32, 0.7, 0.86), false, 1.5)
	_t(rbr.position + Vector2(0, 21), "Reveal Full Minimap Fog", 12, CYAN_WP, HORIZONTAL_ALIGNMENT_CENTER, rbr.size.x, true)

	var mr: Rect2 = _map_rect()
	draw_rect(mr, Color(0.032, 0.028, 0.042, 0.98))
	draw_rect(mr, GOLD_DIM, false, 1.8)

	if tab == 0:
		_draw_full_floor_map(mr, th)
	else:
		_draw_world_atlas(mr)

	# Footer buttons
	var rnr: Rect2 = _rand_btn_rect()
	var rnh: bool = rnr.has_point(mp)
	draw_rect(rnr, Color(0.22, 0.16, 0.06, 0.96) if rnh else Color(0.10, 0.08, 0.04, 0.94))
	draw_rect(rnr, Color(1.0, 0.82, 0.34), false, 1.6)
	_t(rnr.position + Vector2(0, 22), "Roll Random Realm!", 12, Color(1.0, 0.88, 0.44), HORIZONTAL_ALIGNMENT_CENTER, rnr.size.x, true)

	var wbr: Rect2 = _wb_btn_rect()
	var wbh: bool = wbr.has_point(mp)
	draw_rect(wbr, Color(0.32, 0.09, 0.06, 0.96) if wbh else Color(0.16, 0.05, 0.04, 0.94))
	draw_rect(wbr, Color(1.0, 0.40, 0.20), false, 1.6)
	_t(wbr.position + Vector2(0, 22), "[W] World Boss Raid Arena", 12, Color(1.0, 0.68, 0.42), HORIZONTAL_ALIGNMENT_CENTER, wbr.size.x, true)

	_t(Vector2(520, PANEL.y - 26), "Click any glowing node to Warp", 11, Color(0.76, 0.74, 0.72), HORIZONTAL_ALIGNMENT_LEFT)

	var cr: Rect2 = _close_rect()
	var ch: bool = cr.has_point(mp)
	draw_rect(cr, Color(0.18, 0.14, 0.20, 0.96) if ch else Color(0.08, 0.07, 0.10, 0.92))
	draw_rect(cr, GOLD_HI if ch else GOLD_DIM, false, 1.5)
	_t(cr.position + Vector2(0, 22), "Close Map [M / ESC]", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)


func _draw_full_floor_map(mr: Rect2, th: Dictionary) -> void:
	var dg: Dungeon3D = game.dungeon
	if dg == null:
		return
	var acc: Color = th.get("torch", GOLD_HI)
	# Decorative surrounding mountain peaks frame inside the map canvas
	for mx in [0.07, 0.18, 0.82, 0.93]:
		_draw_mountain_glyph(Vector2(mr.position.x + mr.size.x * mx, mr.position.y + 34), 0.95, acc.lerp(Color(0.55, 0.58, 0.68), 0.55))
		_draw_mountain_glyph(Vector2(mr.position.x + mr.size.x * mx, mr.end.y - 24), 0.95, acc.lerp(Color(0.55, 0.58, 0.68), 0.55))

	# Draw EVERY floor & wall tile so the user can see the ENTIRE map clearly!
	var inner: Rect2 = mr.grow(-18.0)
	var sc: float = minf(inner.size.x / float(Dungeon3D.W), inner.size.y / float(Dungeon3D.H))
	var ox: float = inner.position.x + (inner.size.x - float(Dungeon3D.W) * sc) * 0.5
	var oy: float = inner.position.y + (inner.size.y - float(Dungeon3D.H) * sc) * 0.5
	var floor_exp: Color = th.get("floor2", Color(0.45, 0.42, 0.38)).lightened(0.18)
	var floor_unexp: Color = th.get("floor1", Color(0.3, 0.28, 0.26)).darkened(0.25)
	var wall_col: Color = th.get("face", Color(0.26, 0.25, 0.30)).darkened(0.35)
	for y in Dungeon3D.H:
		for x in Dungeon3D.W:
			var idx: int = y * Dungeon3D.W + x
			var r := Rect2(ox + x * sc, oy + y * sc, ceilf(sc), ceilf(sc))
			if dg.grid[idx] == 1:
				draw_rect(r, floor_exp if dg.explored[idx] == 1 else floor_unexp)
			elif dg._near_floor(x, y):
				draw_rect(r, wall_col)

	# NPCs, Guards & Enemies dots
	for npc in game.npcs:
		if is_instance_valid(npc):
			draw_circle(_world_to_ui(npc.position), 3.6, npc.accent)
	for e in game.enemies:
		if is_instance_valid(e) and not e.dead and not e.is_prop:
			draw_circle(_world_to_ui(e.position), 4.5 if e.is_boss else (3.2 if e.is_elite else 2.2), Color(1.0, 0.85, 0.28) if e.is_boss else (Color(1.0, 0.55, 0.2) if e.is_elite else Color(0.88, 0.2, 0.16, 0.85)))

	# Clickable Town, Shrine & Boss Pins
	for i in _pins.size():
		var pin: Dictionary = _pins[i]
		var pt: Vector2 = pin["ui"]
		var col: Color = pin["col"]
		var hov: bool = hover_pin == i
		draw_circle(pt, float(pin["r"]) + (3.5 if hov else 1.5), Color(col.r, col.g, col.b, 0.35 if hov else 0.18))
		draw_circle(pt, float(pin["r"]) * 0.68, col)
		draw_arc(pt, float(pin["r"]), 0, TAU, 24, Color.WHITE if hov else col, 2.0 if hov else 1.4)
		_t(pt + Vector2(-95, -14), pin["label"], 11, Color.WHITE if hov else col.lightened(0.22), HORIZONTAL_ALIGNMENT_CENTER, 190.0, true)

	# Connected Co-Op Teammate Markers!
	if game.net != null and game.net.is_multiplayer():
		for rh in game.net.remote_heroes.values():
			if is_instance_valid(rh) and not rh.dead:
				var rp_ally: Vector2 = _world_to_ui(rh.position)
				draw_circle(rp_ally, 6.5, Color(0.32, 1.0, 0.72, 0.35))
				draw_circle(rp_ally, 4.0, Color(0.38, 1.0, 0.76))
				draw_arc(rp_ally, 5.8, 0, TAU, 16, Color.WHITE, 1.4)
				_t(rp_ally + Vector2(-60, -14), rh.hero_name, 10, Color(0.55, 1.0, 0.82), HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
	# Live Hero Marker
	if game.player != null:
		var hp: Vector2 = _world_to_ui(game.player.position)
		draw_circle(hp, 7.5, Color(1.0, 0.96, 0.72, 0.35))
		draw_circle(hp, 4.5, Color(1.0, 0.98, 0.82))
		draw_arc(hp, 6.5, 0, TAU, 18, GOLD_HI, 1.8)
		_t(hp + Vector2(-60, 18), "YOU (%s)" % game.player.hero_name, 10, Color(1.0, 0.95, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)


func _filtered_atlas_biomes() -> Array:
	var all_b: Array = Biomes.all()
	var out: Array = []
	for b in all_b:
		match atlas_filter:
			1:
				if not b.is_expanded: out.append(b)
			2:
				if b.is_expanded: out.append(b)
			3:
				if game.event_mgr != null and not game.event_mgr.get_events_for_biome(b.id).is_empty(): out.append(b)
			4:
				if game.season_mgr != null and game.season_mgr.is_biome_corrupted(b.id): out.append(b)
			_:
				out.append(b)
	return out


func _draw_world_atlas(mr: Rect2) -> void:
	# Illustrated dark-fantasy parchment backdrop + 22 Interactive Biomes (14 Campaign + 8 Expanded Regions) + Live Events!
	draw_rect(mr.grow(-6.0), Color(0.068, 0.056, 0.048, 0.98))
	draw_rect(mr.grow(-10.0), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.45), false, 1.2)
	var flabels: Array = ["All (22)", "Campaign (14)", "Expanded (8)", "Active Events", "Corrupted"]
	for fi in flabels.size():
		var fr := Rect2(mr.position.x + 12.0 + fi * 124.0, mr.position.y + 8.0, 118.0, 22.0)
		UITheme.button(self, fr, flabels[fi], atlas_filter == fi, false, UITheme.EMBER_RED if fi >= 3 else GOLD_HI, false, 10)
	for m in [
		[0.18, 0.26, 1.2, Color(0.52, 0.56, 0.68)], [0.46, 0.22, 1.4, Color(0.58, 0.86, 1.0)],
		[0.24, 0.56, 1.1, Color(0.32, 0.68, 0.38)], [0.62, 0.54, 1.15, Color(0.86, 0.64, 0.34)],
		[0.76, 0.74, 1.25, Color(0.92, 0.36, 0.20)],
	]:
		_draw_mountain_glyph(Vector2(mr.position.x + mr.size.x * float(m[0]), mr.position.y + 34.0 + (mr.size.y - 44.0) * float(m[1])), float(m[2]), m[3])

	var b_list: Array = _filtered_atlas_biomes()
	var camp_b: Array = Biomes.campaign_only()
	if atlas_filter in [0, 1]:
		for i in range(camp_b.size() - 1):
			var ba: BiomeDef = camp_b[i]
			var bb: BiomeDef = camp_b[i + 1]
			var pa := Vector2(mr.position.x + mr.size.x * ba.map_pos.x, mr.position.y + 34.0 + (mr.size.y - 44.0) * ba.map_pos.y)
			var pb := Vector2(mr.position.x + mr.size.x * bb.map_pos.x, mr.position.y + 34.0 + (mr.size.y - 44.0) * bb.map_pos.y)
			draw_line(pa, pb, Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.55), 1.8)

	for i in b_list.size():
		var b: BiomeDef = b_list[i]
		var rp := Vector2(mr.position.x + mr.size.x * b.map_pos.x, mr.position.y + 34.0 + (mr.size.y - 44.0) * b.map_pos.y)
		var is_cur: bool = (game.dungeon != null and game.dungeon.theme_idx == b.theme_idx)
		var is_done: bool = (not b.is_expanded) and game.completed_acts.has(b.theme_idx + 1)
		var unl: bool = Biomes.is_unlocked(b, game.completed_acts, game.campaign_skipped, game.player.level if game.player != null else 1)
		var corr: bool = game.season_mgr != null and game.season_mgr.is_biome_corrupted(b.id)
		var evs: Array = game.event_mgr.get_events_for_biome(b.id) if game.event_mgr != null else []
		var node_col: Color = Color(0.32, 1.0, 0.56) if is_done else (UITheme.EMBER_RED if corr else (b.map_color if unl else Color(0.42, 0.40, 0.44)))
		draw_circle(rp, 16.0 if (is_cur or not evs.is_empty()) else 12.0, Color(node_col.r, node_col.g, node_col.b, 0.28 if (is_cur or not evs.is_empty()) else 0.14))
		draw_circle(rp, 9.5, Color(0.06, 0.05, 0.07, 0.96))
		draw_arc(rp, 10.5, 0, TAU, 20, GOLD_HI if is_cur else node_col, 2.2 if is_cur else 1.5)
		var glyph: String = "✓" if is_done else ("★" if b.is_expanded else ("%d" % (b.theme_idx + 1)))
		_t(rp + Vector2(-10, 4), glyph, 10, node_col, HORIZONTAL_ALIGNMENT_CENTER, 20.0, true)
		_t(rp + Vector2(-72, -15), b.name, 10, Color.WHITE if is_cur else node_col.lightened(0.22), HORIZONTAL_ALIGNMENT_CENTER, 144.0, true)
		if not evs.is_empty():
			var ev0: Dictionary = evs[0]
			_t(rp + Vector2(-72, 20), "EVENT: %s (%s)" % [ev0["name"], game.event_mgr.format_countdown(ev0)], 9, ev0["col"], HORIZONTAL_ALIGNMENT_CENTER, 144.0, true)
		elif corr:
			_t(rp + Vector2(-72, 20), "ASHEN CORRUPTION", 8, UITheme.EMBER_RED, HORIZONTAL_ALIGNMENT_CENTER, 144.0, true)
