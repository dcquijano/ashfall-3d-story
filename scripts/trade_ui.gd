class_name TradeUI
extends Control
## Gothic Dual-Pane Player-to-Player Item Trading Window (Two-Phase Anti-Scam Lock & Confirm).
## Players select up to 6 Satchel items + Gold + Arcane Crystals, hover full tooltips,
## Lock Offer (auto-unlocks on any edit), and Confirm for atomic save-backed swap!

var game
var hover_bag: int = -1
var hover_my_offer: int = -1
var hover_peer_offer: int = -1

const PANEL := Vector2(890, 600)
const SLOT := 58.0
const IRON_DARK := Color(0.045, 0.040, 0.058, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.92, 0.78, 0.44, 0.98)
const EMERALD := Color(0.38, 1.0, 0.62, 0.98)
const CYAN_HI := Color(0.42, 0.92, 1.0, 0.96)
const CRIMSON := Color(1.0, 0.38, 0.32, 0.98)


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open() -> void:
	visible = true
	_center()
	if game != null:
		if game.inv != null: game.inv.visible = false
		if game.shop != null: game.shop.visible = false
		if game.mp_ui != null: game.mp_ui.close()
		if game.has_method("stop_player_move"):
			game.stop_player_move()
		if game.sfx != null:
			game.sfx.play("coin", -6.0)
	queue_redraw()


func close_cancel() -> void:
	visible = false
	if game != null and game.net != null and game.net.trade_state == "active":
		game.net.cancel_trade(true)


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _bag_rect(i: int) -> Rect2:
	var col: int = i % 6
	var row: int = i / 6
	return Rect2(24.0 + col * (SLOT + 6.0), 120.0 + row * (SLOT + 6.0), SLOT, SLOT)


func _my_offer_rect(i: int) -> Rect2:
	var col: int = i % 3
	var row: int = i / 3
	return Rect2(442.0 + col * (SLOT + 8.0), 132.0 + row * (SLOT + 8.0), SLOT, SLOT)


func _peer_offer_rect(i: int) -> Rect2:
	var col: int = i % 3
	var row: int = i / 3
	return Rect2(666.0 + col * (SLOT + 8.0), 132.0 + row * (SLOT + 8.0), SLOT, SLOT)


func _gold_btn(i: int) -> Rect2:
	return Rect2(24.0 + i * 76.0, 412.0, 70.0, 28.0)


func _cry_btn(i: int) -> Rect2:
	return Rect2(24.0 + i * 76.0, 466.0, 70.0, 28.0)


func _lock_btn() -> Rect2:
	return Rect2(442.0, 486.0, 206.0, 40.0)


func _confirm_btn() -> Rect2:
	return Rect2(662.0, 486.0, 204.0, 40.0)


func _cancel_btn() -> Rect2:
	return Rect2(PANEL.x - 224.0, PANEL.y - 46.0, 200.0, 34.0)


func _process(_delta: float) -> void:
	if visible:
		if game == null or game.net == null or game.net.trade_state != "active":
			visible = false
			return
		_center()
		queue_redraw()


func _update_hover(mp: Vector2) -> void:
	hover_bag = -1
	hover_my_offer = -1
	hover_peer_offer = -1
	if game == null or game.player == null or game.net == null:
		return
	var p = game.player
	for i in Player3D.BAG_SIZE:
		if i < p.bag.size() and _bag_rect(i).has_point(mp):
			hover_bag = i
	for i in game.net.trade_my_indices.size():
		if _my_offer_rect(i).has_point(mp):
			hover_my_offer = i
	for i in game.net.trade_peer_items.size():
		if _peer_offer_rect(i).has_point(mp):
			hover_peer_offer = i


func _gui_input(event: InputEvent) -> void:
	if not visible or game == null or game.player == null or game.net == null:
		return
	var net = game.net
	if event is InputEventMouseMotion:
		_update_hover(event.position)
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		_update_hover(pos)
		if hover_bag >= 0:
			net.trade_toggle_bag_index(hover_bag)
			game.sfx.play("click")
			accept_event()
			queue_redraw()
			return
		if hover_my_offer >= 0 and hover_my_offer < net.trade_my_indices.size():
			net.trade_toggle_bag_index(int(net.trade_my_indices[hover_my_offer]))
			game.sfx.play("click")
			accept_event()
			queue_redraw()
			return
		# Gold quick add buttons: +10, +100, +500, +2500, Clear
		var g_deltas: Array = [10, 100, 500, 2500, -99999999]
		for gi in g_deltas.size():
			if _gold_btn(gi).has_point(pos):
				var nv: int = 0 if gi == 4 else (net.trade_my_gold + int(g_deltas[gi]))
				net.trade_set_currencies(nv, net.trade_my_crystals)
				game.sfx.play("coin", -6.0)
				accept_event()
				queue_redraw()
				return
		# Crystal quick buttons: +1, +5, -1, Clear
		var c_deltas: Array = [1, 5, -1, -99999]
		for ci in c_deltas.size():
			if _cry_btn(ci).has_point(pos):
				var nc: int = 0 if ci == 3 else (net.trade_my_crystals + int(c_deltas[ci]))
				net.trade_set_currencies(net.trade_my_gold, nc)
				game.sfx.play("click")
				accept_event()
				queue_redraw()
				return
		if _lock_btn().has_point(pos):
			net.trade_toggle_lock()
			game.sfx.play("buff" if net.trade_my_locked else "click")
			accept_event()
			queue_redraw()
			return
		if _confirm_btn().has_point(pos):
			if net.trade_my_locked and net.trade_peer_locked:
				net.trade_confirm()
				game.sfx.play("levelup", -5.0)
			accept_event()
			queue_redraw()
			return
		if _cancel_btn().has_point(pos):
			close_cancel()
			accept_event()
			return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw_slot(r: Rect2, item, selected: bool = false, hovered: bool = false) -> void:
	draw_rect(r, Color(0.08, 0.16, 0.11, 0.96) if selected else Color(0.04, 0.036, 0.052, 0.96))
	if item == null:
		draw_rect(r, Color(0.32, 0.26, 0.20, 0.72), false, 1.2)
		return
	var r_lv: int = clampi(int(item.get("rarity", 0)), 0, 3)
	var c: Color = Items.RARITY_COLORS[r_lv]
	var ir: Rect2 = r.grow(-3.0)
	draw_rect(ir, Color(c.r * 0.22, c.g * 0.18, c.b * 0.18, 0.55))
	var itex: Texture2D = Art.gear_icons.get(String(item.get("slot", "weapon")), null)
	if itex != null:
		draw_texture_rect(itex, ir.grow(-2.0), false)
	draw_rect(r, EMERALD if selected else (c.lightened(0.25) if hovered else c), false, 2.4 if (selected or hovered) else 1.8)
	_t(r.position + Vector2(4, 14), "%d" % int(item.get("ilvl", 1)), 10, Color(0.95, 0.93, 0.88), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	if selected:
		_t(r.position + Vector2(0, SLOT - 4), "OFFER", 9, EMERALD, HORIZONTAL_ALIGNMENT_CENTER, SLOT, true)


func _draw() -> void:
	if not visible or game == null or game.player == null or game.net == null:
		return
	var p = game.player
	var net = game.net
	var mp: Vector2 = get_local_mouse_position()

	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 82), Color(0.08, 0.068, 0.095, 0.96))
	draw_rect(Rect2(0, 0, PANEL.x, 3), GOLD_HI)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_line(Vector2(18, 82), Vector2(PANEL.x - 18, 82), GOLD_DIM, 1.4)
	draw_line(Vector2(420, 92), Vector2(420, PANEL.y - 58), Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.45), 1.2)

	_t(Vector2(0, 36), "SAFE PLAYER ITEM TRADE  ·  %s  ⇄  %s" % [p.hero_name, net.trade_peer_name], 22, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 62), "Two-Phase Anti-Scam Protection: Any change unlocks both sides · Atomic Save-Backed Swap", 11, Color(0.80, 0.86, 0.84), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	# Left: Your Satchel
	_t(Vector2(24, 108), "YOUR SATCHEL (%d/%d) — Click items to offer (max 6)" % [p.bag.size(), Player3D.BAG_SIZE], 12, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, 390.0, true)
	for i in Player3D.BAG_SIZE:
		var it = p.bag[i] if i < p.bag.size() else null
		_draw_slot(_bag_rect(i), it, net.trade_my_indices.has(i), hover_bag == i)

	# Gold & Crystal Offer Controls
	_t(Vector2(24, 402), "Offer Gold: %d / %d G" % [net.trade_my_gold, p.gold], 12, Color(1.0, 0.86, 0.40), HORIZONTAL_ALIGNMENT_LEFT, 380.0, true)
	var g_lbls: Array = ["+10G", "+100G", "+500G", "+2500G", "Clear"]
	for gi in g_lbls.size():
		var gr: Rect2 = _gold_btn(gi)
		var gh: bool = gr.has_point(mp)
		draw_rect(gr, Color(0.20, 0.16, 0.08, 0.96) if gh else Color(0.08, 0.075, 0.10, 0.92))
		draw_rect(gr, GOLD_HI if gh else GOLD_DIM, false, 1.2)
		_t(gr.position + Vector2(0, 18), g_lbls[gi], 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, gr.size.x, true)

	_t(Vector2(24, 456), "Offer Arcane Crystals: %d / %d Cry" % [net.trade_my_crystals, p.crystals], 12, CYAN_HI, HORIZONTAL_ALIGNMENT_LEFT, 380.0, true)
	var c_lbls: Array = ["+1 Cry", "+5 Cry", "-1 Cry", "Clear"]
	for ci in c_lbls.size():
		var cr: Rect2 = _cry_btn(ci)
		var ch: bool = cr.has_point(mp)
		draw_rect(cr, Color(0.10, 0.22, 0.30, 0.96) if ch else Color(0.07, 0.10, 0.14, 0.92))
		draw_rect(cr, CYAN_HI if ch else GOLD_DIM, false, 1.2)
		_t(cr.position + Vector2(0, 18), c_lbls[ci], 11, CYAN_HI, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)

	# Right-Left: Your Offer Box
	var my_box := Rect2(434.0, 96.0, 212.0, 366.0)
	draw_rect(my_box, Color(0.06, 0.08, 0.07, 0.94) if net.trade_my_locked else Color(0.055, 0.052, 0.078, 0.92))
	draw_rect(my_box, EMERALD if net.trade_my_locked else GOLD_DIM, false, 1.8 if net.trade_my_locked else 1.2)
	_t(my_box.position + Vector2(10, 22), "YOUR OFFER", 13, EMERALD if net.trade_my_locked else GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, 120.0, true)
	_t(my_box.position + Vector2(0, 22), "LOCKED ✓" if net.trade_my_locked else "EDITING", 10, EMERALD if net.trade_my_locked else Color(0.84, 0.80, 0.72), HORIZONTAL_ALIGNMENT_RIGHT, my_box.size.x - 10.0, true)
	for i in NetCoop.MAX_TRADE_ITEMS:
		var it_m = null
		if i < net.trade_my_indices.size():
			var idx: int = int(net.trade_my_indices[i])
			if idx >= 0 and idx < p.bag.size():
				it_m = p.bag[idx]
		_draw_slot(_my_offer_rect(i), it_m, false, hover_my_offer == i)
	_t(my_box.position + Vector2(12, 294), "Gold:  %d G" % net.trade_my_gold, 13, Color(1.0, 0.86, 0.40), HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)
	_t(my_box.position + Vector2(12, 318), "Crystals:  %d Cry" % net.trade_my_crystals, 13, CYAN_HI, HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)
	_t(my_box.position + Vector2(12, 348), "Status: %s" % ("CONFIRMED ✓" if net.trade_my_confirmed else ("LOCKED" if net.trade_my_locked else "Open")), 11, EMERALD if net.trade_my_confirmed else Color(0.84, 0.84, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)

	# Right-Right: Partner's Offer Box
	var pr_box := Rect2(658.0, 96.0, 212.0, 366.0)
	draw_rect(pr_box, Color(0.06, 0.08, 0.07, 0.94) if net.trade_peer_locked else Color(0.055, 0.052, 0.078, 0.92))
	draw_rect(pr_box, EMERALD if net.trade_peer_locked else GOLD_DIM, false, 1.8 if net.trade_peer_locked else 1.2)
	_t(pr_box.position + Vector2(10, 22), net.trade_peer_name.substr(0, 12).to_upper(), 13, EMERALD if net.trade_peer_locked else CYAN_HI, HORIZONTAL_ALIGNMENT_LEFT, 130.0, true)
	_t(pr_box.position + Vector2(0, 22), "LOCKED ✓" if net.trade_peer_locked else "EDITING", 10, EMERALD if net.trade_peer_locked else Color(0.84, 0.80, 0.72), HORIZONTAL_ALIGNMENT_RIGHT, pr_box.size.x - 10.0, true)
	for i in NetCoop.MAX_TRADE_ITEMS:
		var it_p = net.trade_peer_items[i] if i < net.trade_peer_items.size() else null
		_draw_slot(_peer_offer_rect(i), it_p, false, hover_peer_offer == i)
	_t(pr_box.position + Vector2(12, 294), "Gold:  %d G" % net.trade_peer_gold, 13, Color(1.0, 0.86, 0.40), HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)
	_t(pr_box.position + Vector2(12, 318), "Crystals:  %d Cry" % net.trade_peer_crystals, 13, CYAN_HI, HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)
	_t(pr_box.position + Vector2(12, 348), "Status: %s" % ("CONFIRMED ✓" if net.trade_peer_confirmed else ("LOCKED" if net.trade_peer_locked else "Open")), 11, EMERALD if net.trade_peer_confirmed else Color(0.84, 0.84, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)

	# Lock & Confirm Buttons
	var lb: Rect2 = _lock_btn()
	var lh: bool = lb.has_point(mp)
	draw_rect(lb, Color(0.10, 0.26, 0.16, 0.98) if net.trade_my_locked else (Color(0.20, 0.16, 0.10, 0.98) if lh else Color(0.10, 0.08, 0.12, 0.95)))
	draw_rect(lb, EMERALD if net.trade_my_locked else GOLD_HI, false, 1.8)
	_t(lb.position + Vector2(0, 25), "Unlock Offer" if net.trade_my_locked else "1. Lock My Offer", 13, EMERALD if net.trade_my_locked else GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, lb.size.x, true)

	var cb: Rect2 = _confirm_btn()
	var both_locked: bool = net.trade_my_locked and net.trade_peer_locked
	var space_ok: bool = net.trade_bag_space_ok()
	var can_cfm: bool = both_locked and space_ok and not net.trade_my_confirmed
	var ch_b: bool = cb.has_point(mp) and can_cfm
	draw_rect(cb, Color(0.12, 0.34, 0.20, 0.98) if ch_b else (Color(0.08, 0.22, 0.14, 0.96) if can_cfm else Color(0.06, 0.06, 0.08, 0.88)))
	draw_rect(cb, EMERALD if can_cfm else Color(0.36, 0.34, 0.38), false, 1.8 if can_cfm else 1.2)
	var c_lbl: String = "Waiting on Partner..." if net.trade_my_confirmed else ("Bag Full!" if not space_ok else ("2. Confirm Trade!" if both_locked else "Lock Both First"))
	_t(cb.position + Vector2(0, 25), c_lbl, 13, Color(0.76, 1.0, 0.84) if can_cfm else Color(0.62, 0.62, 0.66), HORIZONTAL_ALIGNMENT_CENTER, cb.size.x, true)

	var xbr: Rect2 = _cancel_btn()
	var xbh: bool = xbr.has_point(mp)
	draw_rect(xbr, Color(0.28, 0.08, 0.08, 0.98) if xbh else Color(0.14, 0.05, 0.06, 0.94))
	draw_rect(xbr, CRIMSON if xbh else GOLD_DIM, false, 1.5)
	_t(xbr.position + Vector2(0, 22), "Cancel Trade [ESC]", 12, Color(1.0, 0.78, 0.74), HORIZONTAL_ALIGNMENT_CENTER, xbr.size.x, true)

	# Hover Item Tooltip
	var tip_item = null
	if hover_bag >= 0 and hover_bag < p.bag.size():
		tip_item = p.bag[hover_bag]
	elif hover_my_offer >= 0 and hover_my_offer < net.trade_my_indices.size():
		var idx2: int = int(net.trade_my_indices[hover_my_offer])
		if idx2 >= 0 and idx2 < p.bag.size():
			tip_item = p.bag[idx2]
	elif hover_peer_offer >= 0 and hover_peer_offer < net.trade_peer_items.size():
		tip_item = net.trade_peer_items[hover_peer_offer]
	if tip_item != null and tip_item is Dictionary:
		var lines: Array = Items.tooltip_lines(tip_item)
		_draw_tip(lines, mp + Vector2(18, 18), Items.RARITY_COLORS[clampi(int(tip_item.get("rarity", 0)), 0, 3)])


func _draw_tip(lines: Array, pos: Vector2, accent: Color) -> void:
	var f_ui: Font = Art.font_ui if Art.font_ui != null else ThemeDB.fallback_font
	var f_ti: Font = Art.font_title if Art.font_title != null else f_ui
	var w: float = 220.0
	var h: float = 18.0
	for l in lines:
		w = maxf(w, f_ui.get_string_size(String(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(l[2])).x + 28.0)
		h += int(l[2]) + 5
	w = minf(w, 330.0)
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
	var y: float = pos.y + 10.0
	for l in lines:
		y += int(l[2]) + 5
		if String(l[0]) != "":
			var use_f: Font = f_ti if int(l[2]) >= 18 else f_ui
			draw_string(use_f, Vector2(pos.x + 14, y - 5), String(l[0]), HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, int(l[2]), l[1])
