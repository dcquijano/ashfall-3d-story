class_name InventoryUI
extends Control
## Diablo-style gothic Character Sheet & Inventory panel (toggle with I).
## Features the hero's painted portrait, painted gear slot art, bevel frames, and comparison tooltips.

var game
var hover_bag: int = -1
var hover_eq: String = ""
const PANEL: Vector2 = Vector2(840, 560)
const SLOT: float = 68.0
const BAG_COLS: int = 6

const IRON_DARK := Color(0.05, 0.045, 0.055, 0.97)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.92)
const GOLD_HI := Color(0.84, 0.69, 0.40, 0.95)


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		_center()
	game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


# Left-side paperdoll framing the hero portrait:
# 0:weapon (mid-left), 1:helm (top-left), 2:chest (mid-right), 3:boots (bot-left), 4:ring (top-right), 5:amulet (bot-right)
func eq_rect(i: int) -> Rect2:
	var positions: Array = [
		Vector2(26, 178), # weapon
		Vector2(26, 98),  # helm
		Vector2(268, 178), # chest
		Vector2(26, 258), # boots
		Vector2(268, 98), # ring
		Vector2(268, 258), # amulet
	]
	return Rect2(positions[i], Vector2(SLOT, SLOT))


func bag_rect(i: int) -> Rect2:
	return Rect2(372 + (i % BAG_COLS) * (SLOT + 6), 102 + (i / BAG_COLS) * (SLOT + 6), SLOT, SLOT)


func _gui_input(event: InputEvent) -> void:
	var p = game.player
	if event is InputEventMouseMotion:
		_update_hover(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		_update_hover(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if hover_bag >= 0:
				p.equip_from_bag(hover_bag)
			elif hover_eq != "":
				p.unequip(hover_eq)
		elif event.button_index == MOUSE_BUTTON_RIGHT and hover_bag >= 0:
			p.salvage(hover_bag)
		_update_hover(event.position)
		accept_event()
		queue_redraw()


func _update_hover(mp: Vector2) -> void:
	var p = game.player
	hover_bag = -1
	hover_eq = ""
	for i in Player3D.BAG_SIZE:
		if bag_rect(i).has_point(mp) and i < p.bag.size():
			hover_bag = i
	for i in Items.SLOTS.size():
		if eq_rect(i).has_point(mp) and p.equipment[Items.SLOTS[i]] != null:
			hover_eq = Items.SLOTS[i]


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_bag = -1
		hover_eq = ""
		queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.9))
	draw_string(f, pos, s, align, w, sz, col)


func _draw_item_slot(r: Rect2, item, label_slot: String = "", hovered: bool = false) -> void:
	draw_rect(r, Color(0.04, 0.035, 0.048, 0.96))
	if item == null:
		var gtex: Texture2D = Art.gear_icons.get(label_slot, null)
		if gtex != null:
			draw_texture_rect(gtex, r.grow(-6.0), false, Color(0.35, 0.32, 0.3, 0.24))
		draw_rect(r, Color(0.32, 0.26, 0.2, 0.85), false, 1.5)
		draw_rect(r.grow(-2.5), Color(0, 0, 0, 0.6), false, 1.0)
		if label_slot != "":
			var short_lbl: String = "Armor" if label_slot == "chest" else String(Items.SLOT_LABEL[label_slot])
			_t(r.position + Vector2(0, SLOT - 6), short_lbl, 10, Color(0.5, 0.44, 0.38), HORIZONTAL_ALIGNMENT_CENTER, SLOT)
		return
	var c: Color = Items.RARITY_COLORS[item["rarity"]]
	var ir: Rect2 = r.grow(-3.0)
	draw_rect(ir, Color(c.r * 0.2, c.g * 0.18, c.b * 0.18, 0.55))
	var itex: Texture2D = Art.gear_icons.get(item["slot"], null)
	if itex != null:
		draw_texture_rect(itex, ir.grow(-2.0), false)
	draw_rect(Rect2(ir.position, Vector2(ir.size.x, ir.size.y * 0.22)), Color(1, 1, 1, 0.08))
	draw_rect(r, c.lightened(0.25) if hovered else c, false, 2.5 if hovered else 2.0)
	draw_rect(r.grow(-2.5), Color(0, 0, 0, 0.55), false, 1.0)
	_t(r.position + Vector2(5, 15), "%d" % item["ilvl"], 11, Color(0.92, 0.9, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	if item["aspect"] != "":
		draw_circle(r.position + Vector2(SLOT - 10, 10), 4.5, Color(1.0, 0.55, 0.12))
		draw_circle(r.position + Vector2(SLOT - 10, 10), 2.0, Color(1.0, 0.9, 0.5))


func _draw() -> void:
	var p = game.player
	if p == null:
		return
	# Gothic dark-iron panel frame
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 76), Color(0.08, 0.068, 0.082, 0.85))
	draw_rect(Rect2(Vector2.ZERO, PANEL).grow(2.0), Color(0, 0, 0, 0.9), false, 3.0)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_DIM, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.25), false, 1.0)
	draw_line(Vector2(16, 76), Vector2(PANEL.x - 16, 76), GOLD_DIM, 1.4)
	draw_line(Vector2(354, 86), Vector2(354, PANEL.y - 24), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.4), 1.2)

	_t(Vector2(0, 38), "CHARACTER & INVENTORY  ·  %s (%s)" % [p.cls["name"], p.build["name"]], 24, Color(0.96, 0.86, 0.58), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 62), "Passive: " + p.build["passive"] + "   ·   Press [T] to swap Season 16 build", 13, Color(0.78, 0.8, 0.84), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	# Hero portrait flanked by 6 equipment slots
	var port_r := Rect2(106, 114, 150, 196)
	var port: Texture2D = Art.portraits.get(p.cls_id, null)
	if port != null:
		draw_texture_rect(port, port_r, false)
	draw_rect(port_r, GOLD_HI, false, 2.0)
	draw_rect(port_r.grow(-3.0), Color(0, 0, 0, 0.7), false, 1.2)
	_t(Vector2(port_r.position.x, port_r.end.y + 18), "Level %d %s" % [p.level, p.cls["name"]], 14, Color(0.96, 0.88, 0.7), HORIZONTAL_ALIGNMENT_CENTER, port_r.size.x, true)

	for i in Items.SLOTS.size():
		var s: String = Items.SLOTS[i]
		_draw_item_slot(eq_rect(i), p.equipment[s], s, hover_eq == s)

	_t(Vector2(372, 94), "Satchel  (%d / %d)" % [p.bag.size(), Player3D.BAG_SIZE], 15, Color(0.86, 0.8, 0.68), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	for i in Player3D.BAG_SIZE:
		_draw_item_slot(bag_rect(i), p.bag[i] if i < p.bag.size() else null, "", hover_bag == i)

	# Stats ledger underneath paperdoll
	draw_line(Vector2(24, 344), Vector2(338, 344), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.45), 1.0)
	var sy: float = 368.0
	var lines: Array = [
		["Weapon Damage", "%.0f avg" % p.avg_damage()],
		["Maximum Life", "%d" % int(p.max_hp)],
		["Armor Rating", "%d" % int(p.armor())],
		["Critical Strike", "%.1f%%  (x%.2f)" % [p.crit_chance(), p.crit_mult()]],
		["Thorns Reflection", "%d" % int(p.thorns())],
		["Minion Power", "%d%%  (%d active)" % [int(p.minion_dmg_mult() * 100.0), game.minions.size()]],
		["Movement Speed", "+%.0f%%" % ((p.move_speed() / (float(p.cls["speed"]) * Player3D.S * 1.08) - 1.0) * 100.0)],
	]
	for i in lines.size():
		_t(Vector2(28, sy + i * 24), lines[i][0], 13, Color(0.75, 0.73, 0.72))
		_t(Vector2(28, sy + i * 24), lines[i][1], 13, Color(0.98, 0.95, 0.88), HORIZONTAL_ALIGNMENT_RIGHT, 306.0, true)

	# Footer bar + Clear Uncommon/Rare/1.0% Legendary Drop Rates Legend
	var fy: float = 102 + 4 * (SLOT + 6) + 22
	_t(Vector2(372, fy), "Left Click: Equip / Unequip    ·    Right Click: Salvage    ·    [I] Close", 12, Color(0.75, 0.72, 0.68))
	_t(Vector2(372, fy + 24), "Gold: %d   ·   Crystals: %d   ·   Potions: %d/9" % [p.gold, p.crystals, p.potions], 15, Color(0.96, 0.86, 0.46), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_t(Vector2(372, fy + 45), Items.drop_rates_summary(), 11, Items.RARITY_COLORS[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

	# Rich item tooltips
	var mp: Vector2 = get_local_mouse_position()
	if hover_bag >= 0 and hover_bag < p.bag.size():
		var it: Dictionary = p.bag[hover_bag]
		var cur = p.equipment[it["slot"]]
		var main_lines: Array = Items.tooltip_lines(it)
		var w1: float = _tip_width(main_lines)
		var pos: Vector2 = mp + Vector2(18, 18)
		_draw_tip(main_lines, pos, Items.RARITY_COLORS[it["rarity"]])
		if cur != null:
			_draw_tip(Items.tooltip_lines(cur, "CURRENTLY EQUIPPED"), pos + Vector2(w1 + 10, 0), Items.RARITY_COLORS[cur["rarity"]])
	elif hover_eq != "":
		var eq_it = p.equipment[hover_eq]
		_draw_tip(Items.tooltip_lines(eq_it), mp + Vector2(18, 18), Items.RARITY_COLORS[eq_it["rarity"]])


func _tip_width(lines: Array) -> float:
	var f: Font = Art.font_ui if Art.font_ui != null else ThemeDB.fallback_font
	var w: float = 210.0
	for l in lines:
		w = maxf(w, f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2]).x + 28.0)
	return minf(w, 340.0)


func _draw_tip(lines: Array, pos: Vector2, accent: Color) -> void:
	var f_ui: Font = Art.font_ui if Art.font_ui != null else ThemeDB.fallback_font
	var f_ti: Font = Art.font_title if Art.font_title != null else f_ui
	var w: float = _tip_width(lines)
	var h: float = 18.0
	for l in lines:
		h += l[2] + 5
	var vp: Vector2 = get_viewport_rect().size
	var gp: Vector2 = global_position + pos
	if gp.x + w > vp.x - 4.0:
		pos.x -= (gp.x + w) - (vp.x - 4.0)
	if gp.y + h > vp.y - 4.0:
		pos.y -= (gp.y + h) - (vp.y - 4.0)
	var r := Rect2(pos, Vector2(w, h))
	draw_rect(r, Color(0.035, 0.03, 0.045, 0.98))
	draw_rect(Rect2(pos, Vector2(w, 4.0)), accent)
	draw_rect(r, accent.darkened(0.15), false, 2.0)
	draw_rect(r.grow(-3.0), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.2), false, 1.0)
	var y: float = pos.y + 10.0
	for i in lines.size():
		var l: Array = lines[i]
		y += l[2] + 5
		if String(l[0]) != "":
			var use_f: Font = f_ti if int(l[2]) >= 18 else f_ui
			draw_string(use_f, Vector2(pos.x + 14, y - 5), l[0], HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, l[2], l[1])
