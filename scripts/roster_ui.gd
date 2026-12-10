class_name RosterUI
extends Control
## Multi-Character Save Roster UI (Up to 10 Saved Heroes!).
## Lets players create, view, switch between, or safely delete up to 10 saved characters
## without ever overwriting existing heroes like Darius!

var game
var slots: Array = []
var hover_slot: int = -1
var confirm_delete: int = -1

const PANEL := Vector2(960, 624)
const IRON_DARK := Color(0.045, 0.040, 0.056, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.92, 0.78, 0.44, 0.98)


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open() -> void:
	confirm_delete = -1
	slots = Settings.list_hero_slots()
	visible = true
	_center()
	if game != null and game.sfx != null:
		game.sfx.play("click")
	queue_redraw()


func close() -> void:
	visible = false
	confirm_delete = -1
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _card_rect(i: int) -> Rect2:
	var col: int = i % 2
	var row: int = i / 2
	var w: float = (PANEL.x - 60.0) * 0.5
	var h: float = 84.0
	return Rect2(24.0 + col * (w + 12.0), 104.0 + row * (h + 10.0), w, h)


func _play_btn_rect(i: int) -> Rect2:
	var r: Rect2 = _card_rect(i)
	return Rect2(r.end.x - 144.0, r.position.y + 24.0, 74.0, 34.0)


func _del_btn_rect(i: int) -> Rect2:
	var r: Rect2 = _card_rect(i)
	return Rect2(r.end.x - 64.0, r.position.y + 24.0, 54.0, 34.0)


func _create_btn_rect(i: int) -> Rect2:
	var r: Rect2 = _card_rect(i)
	return Rect2(r.end.x - 166.0, r.position.y + 24.0, 154.0, 34.0)


func _close_rect() -> Rect2:
	return Rect2(PANEL.x - 246.0, PANEL.y - 46.0, 222.0, 34.0)


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible or game == null:
		return
	if event is InputEventMouseMotion:
		hover_slot = -1
		for i in slots.size():
			if _card_rect(i).has_point(event.position):
				hover_slot = i
				break
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if _close_rect().has_point(pos):
			close()
			accept_event()
			return
		for i in slots.size():
			var s: Dictionary = slots[i]
			if bool(s["empty"]):
				if _create_btn_rect(i).has_point(pos) or _card_rect(i).has_point(pos):
					Settings.select_slot(i)
					game.pending_new_slot = i
					close()
					if game.hud != null:
						game.hud.log_msg("Slot #%d Selected — Pick any of the 12 Heroes!" % (i + 1), Color(0.45, 0.96, 0.65))
					accept_event()
					return
			else:
				if _del_btn_rect(i).has_point(pos):
					if confirm_delete == i:
						Settings.delete_slot(i)
						confirm_delete = -1
						slots = Settings.list_hero_slots()
						game.sfx.play("click")
					else:
						confirm_delete = i
						game.sfx.play("click")
					queue_redraw()
					accept_event()
					return
				if _play_btn_rect(i).has_point(pos) or _card_rect(i).has_point(pos):
					confirm_delete = -1
					close()
					game.continue_saved_hero(i)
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
	draw_rect(Rect2(0, 0, PANEL.x, 88), Color(0.08, 0.068, 0.105, 0.96))
	draw_rect(Rect2(0, 0, PANEL.x, 3), GOLD_HI)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.22), false, 1.0)
	draw_line(Vector2(18, 88), Vector2(PANEL.x - 18, 88), GOLD_DIM, 1.4)

	var used_n: int = Settings.saved_hero_count()
	_t(Vector2(0, 36), "HERO CHARACTER ROSTER  (%d / %d SLOTS)" % [used_n, Settings.MAX_HERO_SLOTS], 25, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 62), "Play any saved character or click an Empty Slot to create a new hero from all 12 Classes — existing heroes are never overwritten!", 12, Color(0.86, 0.84, 0.80), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	for i in slots.size():
		var s: Dictionary = slots[i]
		var r: Rect2 = _card_rect(i)
		var is_empty: bool = bool(s["empty"])
		var is_act: bool = bool(s["active"])
		var hov: bool = (hover_slot == i)
		if is_empty:
			draw_rect(r, Color(0.08, 0.09, 0.11, 0.92) if hov else Color(0.055, 0.052, 0.072, 0.85))
			draw_rect(r, Color(0.45, 0.96, 0.65) if hov else Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.45), false, 1.6 if hov else 1.1)
			_t(r.position + Vector2(16, 36), "Character Slot #%d  —  Empty" % (i + 1), 14, Color(0.78, 0.82, 0.86) if hov else Color(0.58, 0.60, 0.66), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 192.0, true)
			_t(r.position + Vector2(16, 56), "Pick from 12 Hero Classes & 5 Difficulties", 11, Color(0.56, 0.58, 0.62), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 192.0)
			var cbr: Rect2 = _create_btn_rect(i)
			var cbh: bool = cbr.has_point(mp)
			draw_rect(cbr, Color(0.12, 0.28, 0.18, 0.96) if cbh else Color(0.07, 0.14, 0.10, 0.92))
			draw_rect(cbr, Color(0.45, 1.0, 0.65), false, 1.4)
			_t(cbr.position + Vector2(0, 22), "+ Create New Hero", 12, Color(0.62, 1.0, 0.74), HORIZONTAL_ALIGNMENT_CENTER, cbr.size.x, true)
		else:
			var d: Dictionary = s["data"]
			var cid: String = String(d.get("cls_id", "sorcerer"))
			var cls: Dictionary = Data.CLASSES.get(cid, Data.CLASSES["sorcerer"])
			var bc: Color = cls["color"]
			var hname: String = String(d.get("hero_name", cls["name"]))
			var lvl: int = int(d.get("level", 1))
			var fl: int = int(d.get("floor_n", 1))
			var gld: int = int(d.get("gold", 0))
			var acts_n: int = (d.get("completed_acts", []) as Array).size() if d.get("completed_acts") is Array else 0
			var diff_d: Dictionary = Data.get_difficulty(String(d.get("story_difficulty", "normal")))
			draw_rect(r, Color(0.13, 0.11, 0.16, 0.97) if hov else Color(0.075, 0.068, 0.095, 0.94))
			draw_rect(Rect2(r.position, Vector2(5.0, r.size.y)), GOLD_HI if is_act else bc)
			draw_rect(r, GOLD_HI if (is_act or hov) else GOLD_DIM, false, 1.8 if (is_act or hov) else 1.2)
			# Portrait
			var pr := Rect2(r.position + Vector2(14, 12), Vector2(60, 60))
			var port: Texture2D = Art.portraits.get(cid, null)
			if port != null:
				draw_texture_rect(port, pr, false)
			else:
				draw_rect(pr, bc.darkened(0.3))
			draw_rect(pr, GOLD_HI if is_act else GOLD_DIM, false, 1.6)
			draw_rect(Rect2(pr.position, Vector2(24, 16)), Color(0.05, 0.04, 0.06, 0.92))
			_t(pr.position + Vector2(0, 12), "L%d" % lvl, 10, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 24.0, true)
			# Hero info + Eternal / Season 1 Realm Badge
			var r_type: String = String(d.get("realm_type", "eternal"))
			var is_s1: bool = (r_type == "seasonal")
			var hdr: String = "#%d  %s%s" % [i + 1, hname, "  ★" if is_act else ""]
			_t(r.position + Vector2(84, 26), hdr, 14, GOLD_HI if is_act else Color(0.98, 0.94, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 165.0, true)
			UITheme.pill(self, Rect2(r.position + Vector2(246, 10), Vector2(78, 18)), "S1 ASHEN" if is_s1 else "ETERNAL", UITheme.EMBER_RED if is_s1 else GOLD_HI, 9)
			_t(r.position + Vector2(84, 46), "%s  ·  %s" % [cls["name"], diff_d["short"]], 11, (diff_d["color"] as Color).lightened(0.18), HORIZONTAL_ALIGNMENT_LEFT, 210.0, true)
			_t(r.position + Vector2(84, 65), "Floor %d  ·  %dG  ·  %d/14 Acts" % [fl, gld, acts_n], 11, Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_LEFT, 210.0)
			# Play & Delete buttons
			var pbr: Rect2 = _play_btn_rect(i)
			var pbh: bool = pbr.has_point(mp)
			draw_rect(pbr, Color(0.16, 0.28, 0.14, 0.98) if pbh else Color(0.09, 0.16, 0.09, 0.94))
			draw_rect(pbr, Color(0.45, 1.0, 0.58), false, 1.5)
			_t(pbr.position + Vector2(0, 22), "Play", 12, Color(0.72, 1.0, 0.78), HORIZONTAL_ALIGNMENT_CENTER, pbr.size.x, true)
			var dbr: Rect2 = _del_btn_rect(i)
			var dbh: bool = dbr.has_point(mp)
			var is_cfm: bool = (confirm_delete == i)
			draw_rect(dbr, Color(0.42, 0.08, 0.08, 0.98) if is_cfm else (Color(0.28, 0.08, 0.08, 0.96) if dbh else Color(0.12, 0.05, 0.06, 0.90)))
			draw_rect(dbr, Color(1.0, 0.36, 0.30) if (is_cfm or dbh) else Color(0.65, 0.24, 0.22), false, 1.4)
			_t(dbr.position + Vector2(0, 22), "Sure?" if is_cfm else "Del", 11, Color(1.0, 0.85, 0.82) if is_cfm else Color(0.95, 0.65, 0.62), HORIZONTAL_ALIGNMENT_CENTER, dbr.size.x, true)

	_t(Vector2(24, PANEL.y - 24), "12 Playable Hero Classes  ·  10 Character Save Slots  ·  Saves Stored Independently (Patch-Safe)", 11, Color(0.82, 0.80, 0.76))
	var cr: Rect2 = _close_rect()
	var ch: bool = cr.has_point(mp)
	draw_rect(cr, Color(0.18, 0.14, 0.20, 0.96) if ch else Color(0.08, 0.07, 0.10, 0.92))
	draw_rect(cr, GOLD_HI if ch else GOLD_DIM, false, 1.5)
	_t(cr.position + Vector2(0, 22), "Close Roster [ESC]", 13, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)
