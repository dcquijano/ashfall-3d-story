class_name SettingsUI
extends Control
## Gothic Settings & Hardware Optimization panel (toggle with O or HUD button).
## Adapts automatically to NVIDIA RTX, NVIDIA GTX, AMD, and Dell/Intel laptops, and saves to user://settings.cfg.

var game
var hover_row: int = -1
var hover_btn: int = -1
var saved_flash: float = 0.0

const PANEL := Vector2(760, 628)
const IRON_DARK := Color(0.05, 0.045, 0.058, 0.97)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.86, 0.72, 0.42, 0.96)

const ROWS: Array = [
	{"key": "preset", "label": "Hardware Profile", "type": "preset"},
	{"key": "window_mode", "label": "Display Mode", "opts": ["Windowed", "Borderless", "Fullscreen"]},
	{"key": "render_scale", "label": "3D Render Scale", "vals": [0.75, 0.85, 1.0], "opts": ["75% (Fast)", "85% (Balanced)", "100% (Native)"]},
	{"key": "msaa", "label": "Anti-Aliasing (MSAA)", "opts": ["Off", "2x MSAA", "4x MSAA"]},
	{"key": "shadows", "label": "3D Dynamic Shadows", "opts": ["Off (Fastest)", "Player Only (GTX/Laptop)", "Full (RTX)"]},
	{"key": "bloom", "label": "HDR Glow & Bloom", "type": "bool"},
	{"key": "fog", "label": "Atmospheric Fog", "type": "bool"},
	{"key": "vsync", "label": "V-Sync", "type": "bool"},
	{"key": "fps_cap", "label": "Max Frame Rate", "vals": [30, 60, 120, 144, 0], "opts": ["30 FPS", "60 FPS", "120 FPS", "144 FPS", "Uncapped"]},
	{"key": "blood_level", "label": "Blood & Gore Detail", "opts": ["Low", "Medium", "High"]},
	{"key": "cam_mode", "label": "Camera View Mode [TAB]", "opts": ["Free 3D (Mouse)", "3D Isometric", "2D Top-Down"]},
	{"key": "cam_mouse_sens", "label": "Free-Cam Mouse Speed", "vals": [0.5, 1.0, 1.5], "opts": ["Gentle", "Balanced", "Fast"]},
	{"key": "cam_zoom", "label": "Camera Distance", "opts": ["Close", "Standard", "Far"]},
	{"key": "master_vol", "label": "Master Audio Volume", "type": "vol"},
	{"key": "show_fps", "label": "Show FPS & Version", "type": "bool"},
]


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		_center()
		if game.inv != null:
			game.inv.visible = false
		if game.shop != null:
			game.shop.visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _row_rect(i: int) -> Rect2:
	return Rect2(26, 110 + i * 30, PANEL.x - 52, 26)


func _btn_rect(i: int) -> Rect2:
	var w: float = 216.0
	var gap: float = 18.0
	var x0: float = (PANEL.x - (w * 3.0 + gap * 2.0)) * 0.5
	return Rect2(x0 + i * (w + gap), PANEL.y - 54, w, 36)


func _process(delta: float) -> void:
	if saved_flash > 0.0:
		saved_flash = maxf(0.0, saved_flash - delta)
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		_update_hover(event.position)
		var step_dir: int = -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1
		if hover_row >= 0:
			var rr: Rect2 = _row_rect(hover_row)
			if event.button_index == MOUSE_BUTTON_LEFT and event.position.x < rr.position.x + rr.size.x * 0.68:
				step_dir = -1
			_cycle_row(hover_row, step_dir)
			accept_event()
		elif hover_btn >= 0 and event.button_index == MOUSE_BUTTON_LEFT:
			match hover_btn:
				0:
					Settings.detect_hardware()
					Settings.apply_preset("auto", true)
					Settings.apply_to_engine(game)
					saved_flash = 2.0
					game.sfx.play("buff")
				1:
					Settings.save_settings()
					Settings.apply_to_engine(game)
					saved_flash = 2.0
					game.sfx.play("click")
				2:
					toggle()
			accept_event()
		queue_redraw()


func _update_hover(mp: Vector2) -> void:
	hover_row = -1
	hover_btn = -1
	for i in ROWS.size():
		if _row_rect(i).has_point(mp):
			hover_row = i
	for i in 3:
		if _btn_rect(i).has_point(mp):
			hover_btn = i


func _cycle_row(i: int, delta_dir: int) -> void:
	var row: Dictionary = ROWS[i]
	var k: String = row["key"]
	var tp: String = row.get("type", "list")
	if tp == "preset":
		var pids: Array = ["auto", "rtx_ultra", "gtx_high", "laptop_balanced", "low_perf"]
		var cur: int = pids.find(String(Settings.data["preset"]))
		if cur < 0:
			cur = 0
		var nxt: String = pids[posmod(cur + delta_dir, pids.size())]
		Settings.apply_preset(nxt, false)
	elif tp == "bool":
		Settings.data[k] = not bool(Settings.data[k])
	elif tp == "vol":
		var v: float = snappedf(float(Settings.data[k]) + delta_dir * 0.1, 0.1)
		Settings.data[k] = clampf(v, 0.0, 1.0)
	elif row.has("vals"):
		var vals: Array = row["vals"]
		var cur_i: int = 0
		for vi in vals.size():
			if absf(float(vals[vi]) - float(Settings.data[k])) < 0.01:
				cur_i = vi
		Settings.data[k] = vals[posmod(cur_i + delta_dir, vals.size())]
	else:
		var opts: Array = row["opts"]
		Settings.data[k] = posmod(int(Settings.data[k]) + delta_dir, opts.size())
	Settings.apply_to_engine(game)
	Settings.save_settings()
	game.sfx.play("click")


func _val_text(row: Dictionary) -> String:
	var k: String = row["key"]
	var tp: String = row.get("type", "list")
	if tp == "preset":
		return Settings.preset_label(String(Settings.data[k]))
	elif tp == "bool":
		return "ON" if bool(Settings.data[k]) else "OFF"
	elif tp == "vol":
		return "%d%%" % int(roundf(float(Settings.data[k]) * 100.0))
	elif row.has("vals"):
		var vals: Array = row["vals"]
		var opts: Array = row["opts"]
		for vi in vals.size():
			if absf(float(vals[vi]) - float(Settings.data[k])) < 0.01:
				return opts[vi]
		return str(Settings.data[k])
	else:
		var opts2: Array = row["opts"]
		return opts2[clampi(int(Settings.data[k]), 0, opts2.size() - 1)]


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.9))
	draw_string(f, pos, s, align, w, sz, col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 102), Color(0.08, 0.068, 0.085, 0.9))
	draw_rect(Rect2(Vector2.ZERO, PANEL).grow(2.0), Color(0, 0, 0, 0.9), false, 3.0)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_DIM, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.24), false, 1.0)
	draw_line(Vector2(18, 102), Vector2(PANEL.x - 18, 102), GOLD_DIM, 1.4)

	_t(Vector2(0, 38), "SYSTEM & GRAPHICS SETTINGS", 26, Color(0.96, 0.86, 0.58), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	var hw: String = "Detected GPU: %s  ·  %d CPU Threads" % [Settings.gpu_name, Settings.cpu_cores]
	_t(Vector2(0, 64), hw, 13, Color(0.55, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
	var rec: String = "Recommended Profile: %s  (Auto-saved to user://settings.cfg)" % Settings.preset_label(Settings.detected_tier)
	_t(Vector2(0, 86), rec, 12, Color(0.78, 0.76, 0.72), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	for i in ROWS.size():
		var r: Rect2 = _row_rect(i)
		var hov: bool = hover_row == i
		draw_rect(r, Color(0.14, 0.11, 0.16, 0.9) if hov else Color(0.07, 0.06, 0.08, 0.78))
		draw_rect(r, GOLD_HI if hov else Color(0.32, 0.26, 0.2, 0.55), false, 1.2)
		_t(r.position + Vector2(14, 19), ROWS[i]["label"], 14, Color(0.95, 0.92, 0.86) if hov else Color(0.84, 0.81, 0.76), HORIZONTAL_ALIGNMENT_LEFT, -1.0, hov)
		var val_s: String = "<  %s  >" % _val_text(ROWS[i])
		var vc: Color = GOLD_HI if hov else Color(0.96, 0.88, 0.66)
		_t(r.position + Vector2(0, 19), val_s, 14, vc, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14, true)

	if saved_flash > 0.0:
		_t(Vector2(0, PANEL.y - 62), "Settings Saved & Applied!", 14, Color(0.45, 1.0, 0.55), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	var labels: Array = ["Auto-Detect GPU", "Save & Apply", "Close [ESC]"]
	for i in 3:
		var br: Rect2 = _btn_rect(i)
		var bh: bool = hover_btn == i
		draw_rect(br, Color(0.18, 0.14, 0.1, 0.95) if bh else Color(0.08, 0.07, 0.09, 0.94))
		draw_rect(br, GOLD_HI if bh else GOLD_DIM, false, 2.0)
		_t(br.position + Vector2(0, 24), labels[i], 14, GOLD_HI if bh else Color(0.92, 0.88, 0.8), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true)
