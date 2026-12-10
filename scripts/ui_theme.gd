class_name UITheme
extends RefCounted
## Shared Dark-Fantasy Gothic UI Theme & Drawing Helpers for Ashfall 3D.
## Supports 720p, 1080p, 1440p, 4K & ultrawide displays plus high-contrast accessibility mode.

const BG_VOID := Color(0.032, 0.028, 0.042, 0.98)
const BG_PANEL := Color(0.055, 0.048, 0.068, 0.96)
const BG_CARD := Color(0.085, 0.074, 0.102, 0.95)
const BG_CARD_HI := Color(0.125, 0.102, 0.135, 0.98)
const BORDER_IRON := Color(0.28, 0.24, 0.22, 0.92)
const GOLD_DIM := Color(0.52, 0.40, 0.22, 0.95)
const GOLD_HI := Color(0.94, 0.80, 0.46, 0.98)
const EMBER_RED := Color(0.92, 0.28, 0.16, 0.98)
const EMBER_DARK := Color(0.26, 0.08, 0.06, 0.96)
const CYAN_HI := Color(0.42, 0.90, 1.0, 0.96)
const EMERALD := Color(0.38, 0.96, 0.58, 0.98)
const TEXT_MAIN := Color(0.94, 0.91, 0.86, 0.98)
const TEXT_MUTED := Color(0.68, 0.65, 0.60, 0.95)


static func hc() -> bool:
	return bool(Settings.data.get("high_contrast_ui", false))


static func font_for(title: bool = false, bold: bool = false) -> Font:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	return f if f != null else ThemeDB.fallback_font


static func text(ci: CanvasItem, pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = font_for(title, bold)
	var c: Color = col.lightened(0.14) if hc() else col
	ci.draw_string_outline(f, pos, s, align, w, sz, 3 if hc() else 2, Color(0.0, 0.0, 0.0, 0.94))
	ci.draw_string(f, pos, s, align, w, sz, c)


static func multiline(ci: CanvasItem, pos: Vector2, s: String, sz: int, col: Color, w: float, max_lines: int = 4, bold: bool = false) -> void:
	var f: Font = font_for(false, bold)
	var c: Color = col.lightened(0.12) if hc() else col
	ci.draw_multiline_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, max_lines, c)


static func panel(ci: CanvasItem, r: Rect2, bg: Color = BG_PANEL, border: Color = GOLD_DIM, hi: Color = GOLD_HI) -> void:
	# Drop shadow
	ci.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0.0, 0.0, 0.0, 0.52))
	# Main charcoal surface + subtle top sheen
	ci.draw_rect(r, bg)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(28.0, r.size.y * 0.25))), Color(1.0, 0.92, 0.78, 0.035))
	# Double metallic border
	var b_col: Color = hi if hc() else border
	ci.draw_rect(r, b_col, false, 2.0)
	ci.draw_rect(r.grow(-2.5), Color(0.02, 0.015, 0.03, 0.85), false, 1.0)
	# Corner filigree ticks
	var cl: float = minf(12.0, minf(r.size.x, r.size.y) * 0.2)
	var pts: Array = [
		[r.position, Vector2(cl, 0), Vector2(0, cl)],
		[Vector2(r.end.x, r.position.y), Vector2(-cl, 0), Vector2(0, cl)],
		[Vector2(r.position.x, r.end.y), Vector2(cl, 0), Vector2(0, -cl)],
		[r.end, Vector2(-cl, 0), Vector2(0, -cl)],
	]
	for p in pts:
		ci.draw_line(p[0], p[0] + p[1], hi, 2.0)
		ci.draw_line(p[0], p[0] + p[2], hi, 2.0)


static func button(ci: CanvasItem, r: Rect2, label: String, active: bool = false, hovered: bool = false, accent: Color = GOLD_HI, disabled: bool = false, sz: int = 13) -> void:
	var bg: Color = Color(0.07, 0.065, 0.08, 0.82) if disabled else (
		EMBER_DARK.lerp(accent.darkened(0.68), 0.45) if active else (
			BG_CARD_HI if hovered else BG_CARD
		)
	)
	var bd: Color = Color(0.24, 0.22, 0.22, 0.6) if disabled else (accent if (active or hovered) else GOLD_DIM)
	var tc: Color = Color(0.46, 0.44, 0.44, 0.78) if disabled else (Color(1.0, 0.96, 0.88) if (active or hovered) else TEXT_MAIN)
	ci.draw_rect(r, bg)
	ci.draw_rect(r, bd, false, 2.0 if active else 1.3)
	if active and not disabled:
		ci.draw_rect(Rect2(r.position.x + 2, r.end.y - 3, r.size.x - 4, 2.5), accent)
	text(ci, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + sz * 0.36), label, sz, tc, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, active or hovered)


static func pill(ci: CanvasItem, r: Rect2, label: String, col: Color, sz: int = 11) -> void:
	ci.draw_rect(r, Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.92))
	ci.draw_rect(r, col, false, 1.2)
	text(ci, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + sz * 0.35), label, sz, col.lightened(0.28), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)


static func bar(ci: CanvasItem, r: Rect2, ratio: float, fill_col: Color, label: String = "", sz: int = 11) -> void:
	var k: float = clampf(ratio, 0.0, 1.0)
	ci.draw_rect(r, Color(0.04, 0.035, 0.05, 0.95))
	if k > 0.001:
		ci.draw_rect(Rect2(r.position.x + 1, r.position.y + 1, (r.size.x - 2) * k, r.size.y - 2), fill_col)
		ci.draw_rect(Rect2(r.position.x + 1, r.position.y + 1, (r.size.x - 2) * k, (r.size.y - 2) * 0.4), Color(1, 1, 1, 0.14))
	ci.draw_rect(r, GOLD_DIM, false, 1.0)
	if label != "":
		text(ci, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + sz * 0.36), label, sz, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
