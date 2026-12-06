class_name SettingsUI
extends Control
## Gothic Settings, Hardware Optimization, Portable Save Export/Import & GitHub Live Rankings Sync panel (toggle with O).
## Adapts automatically to NVIDIA RTX, NVIDIA GTX, AMD, and Dell/Intel laptops, and saves to user://settings.cfg.

var game
var tab: int = 0 # 0: Graphics & Audio | 1: Save Backup & GitHub Sync
var hover_row: int = -1
var hover_btn: int = -1
var saved_flash: float = 0.0
var flash_text: String = "Settings Saved & Applied!"
var flash_col: Color = Color(0.45, 1.0, 0.55)

var export_dlg: FileDialog
var import_dlg: FileDialog
var gh_repo_edit: LineEdit
var gh_token_edit: LineEdit
var gh_relay_edit: LineEdit

const PANEL := Vector2(780, 652)
const IRON_DARK := Color(0.05, 0.045, 0.058, 0.97)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.86, 0.72, 0.42, 0.96)
const CYAN_HI := Color(0.42, 0.92, 1.0, 0.96)
const EMERALD := Color(0.38, 1.0, 0.62, 0.98)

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

	gh_repo_edit = _make_edit("dcquijano/ashfall-3d-story", "owner/repo (e.g. dcquijano/ashfall-3d-story)", Rect2(228, 372, 514, 28), false)
	gh_token_edit = _make_edit("", "Paste GitHub Token here (click Get Token -> Paste)", Rect2(228, 412, 342, 28), true)
	gh_relay_edit = _make_edit("", "Leave BLANK for GitHub (advanced custom webhook only)", Rect2(228, 452, 514, 28), false)
	_sync_inputs_visibility()

	export_dlg = FileDialog.new()
	export_dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	export_dlg.access = FileDialog.ACCESS_FILESYSTEM
	export_dlg.use_native_dialog = true
	export_dlg.title = "Export Ashfall 3D Character Save Data Backup"
	export_dlg.filters = PackedStringArray(["*.ashfall.json ; Ashfall Save Backup", "*.json ; JSON Save File"])
	export_dlg.file_selected.connect(_on_export_selected)
	add_child(export_dlg)

	import_dlg = FileDialog.new()
	import_dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	import_dlg.access = FileDialog.ACCESS_FILESYSTEM
	import_dlg.use_native_dialog = true
	import_dlg.title = "Import Ashfall 3D Character Save Data Backup"
	import_dlg.filters = PackedStringArray(["*.ashfall.json,*.json ; Ashfall Save Backup"])
	import_dlg.file_selected.connect(_on_import_selected)
	add_child(import_dlg)


func _make_edit(def_txt: String, ph: String, r: Rect2, is_secret: bool) -> LineEdit:
	var le := LineEdit.new()
	le.text = def_txt
	le.placeholder_text = ph
	le.position = r.position
	le.size = r.size
	le.secret = is_secret
	le.max_length = 240
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.075, 0.11, 0.98)
	sb.border_color = GOLD_DIM
	sb.set_border_width_all(1)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	le.add_theme_stylebox_override("normal", sb)
	var sbf := sb.duplicate()
	sbf.border_color = CYAN_HI
	le.add_theme_stylebox_override("focus", sbf)
	le.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	le.add_theme_font_size_override("font_size", 12)
	add_child(le)
	return le


func _sync_inputs_visibility() -> void:
	var show_gh: bool = visible and tab == 1
	if gh_repo_edit != null:
		gh_repo_edit.visible = show_gh
		if not show_gh: gh_repo_edit.release_focus()
	if gh_token_edit != null:
		gh_token_edit.visible = show_gh
		if not show_gh: gh_token_edit.release_focus()
	if gh_relay_edit != null:
		gh_relay_edit.visible = show_gh
		if not show_gh: gh_relay_edit.release_focus()


func is_typing() -> bool:
	return visible and ((gh_repo_edit != null and gh_repo_edit.has_focus()) or (gh_token_edit != null and gh_token_edit.has_focus()) or (gh_relay_edit != null and gh_relay_edit.has_focus()))


func _load_gh_fields() -> void:
	if gh_repo_edit != null:
		gh_repo_edit.text = String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story"))
	if gh_token_edit != null:
		gh_token_edit.text = Settings.get_github_token()
	if gh_relay_edit != null:
		gh_relay_edit.text = String(Settings.data.get("rankings_relay_url", ""))


func _save_gh_fields() -> void:
	if gh_repo_edit != null:
		var repo_clean: String = Rankings.normalize_github_repo(gh_repo_edit.text)
		if repo_clean == "":
			repo_clean = "dcquijano/ashfall-3d-story"
		gh_repo_edit.text = repo_clean
		Settings.data["github_repo"] = repo_clean
	if gh_relay_edit != null:
		var r_clean: String = gh_relay_edit.text.strip_edges()
		if r_clean != "" and not Rankings.is_valid_relay_url(r_clean):
			# Prevent accidentally placing a github.com repo URL in Custom Relay URL!
			r_clean = ""
			gh_relay_edit.text = ""
			_show_flash("Cleared Custom Relay URL (leave it blank — paste GitHub Token above!)", Color(1.0, 0.72, 0.28), 4.5)
		Settings.data["rankings_relay_url"] = r_clean
	if gh_token_edit != null:
		Settings.set_github_token(gh_token_edit.text.strip_edges())
	Settings.save_settings()


func _show_flash(msg: String, col: Color = Color(0.45, 1.0, 0.55), dur: float = 3.2) -> void:
	flash_text = msg
	flash_col = col
	saved_flash = dur


func toggle(open_tab: int = -1) -> void:
	if open_tab >= 0 and visible and tab != open_tab:
		tab = clampi(open_tab, 0, 1)
		_load_gh_fields()
		_sync_inputs_visibility()
		queue_redraw()
		return
	visible = not visible
	if visible:
		if open_tab >= 0:
			tab = clampi(open_tab, 0, 1)
		_center()
		_load_gh_fields()
		if game.inv != null:
			game.inv.visible = false
		if game.shop != null:
			game.shop.visible = false
	_sync_inputs_visibility()
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _tab_rect(i: int) -> Rect2:
	var w: float = (PANEL.x - 62.0) * 0.5
	return Rect2(26.0 + i * (w + 10.0), 104.0, w, 30.0)


func _row_rect(i: int) -> Rect2:
	return Rect2(26.0, 142.0 + i * 28.5, PANEL.x - 52.0, 25.0)


func _btn_rect(i: int) -> Rect2:
	var w: float = 224.0
	var gap: float = 18.0
	var x0: float = (PANEL.x - (w * 3.0 + gap * 2.0)) * 0.5
	return Rect2(x0 + i * (w + gap), PANEL.y - 50.0, w, 34.0)


func _export_btn_rect() -> Rect2:
	return Rect2(44.0, 248.0, 336.0, 42.0)


func _import_btn_rect() -> Rect2:
	return Rect2(400.0, 248.0, 336.0, 42.0)


func _gh_paste_rect() -> Rect2:
	return Rect2(576.0, 412.0, 74.0, 28.0)


func _gh_get_token_rect() -> Rect2:
	return Rect2(656.0, 412.0, 86.0, 28.0)


func _gh_auto_rect() -> Rect2:
	return Rect2(44.0, 492.0, 232.0, 34.0)


func _gh_save_rect() -> Rect2:
	return Rect2(288.0, 492.0, 218.0, 34.0)


func _gh_sync_rect() -> Rect2:
	return Rect2(518.0, 492.0, 224.0, 34.0)


func _open_export_dialog() -> void:
	var def_p: String = Settings.default_export_path()
	export_dlg.current_dir = def_p.get_base_dir()
	export_dlg.current_file = def_p.get_file()
	export_dlg.popup_centered_ratio(0.6)


func _open_import_dialog() -> void:
	var docs: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs.strip_edges() != "" and DirAccess.dir_exists_absolute(docs):
		import_dlg.current_dir = docs
	import_dlg.popup_centered_ratio(0.6)


func _on_export_selected(path: String) -> void:
	var out_p: String = path
	if not out_p.to_lower().ends_with(".json"):
		out_p += ".ashfall.json"
	var res: Dictionary = Settings.export_save_bundle(out_p, game)
	if bool(res.get("ok", false)):
		_show_flash("Exported %d Hero(es) safely to %s!" % [int(res["heroes"]), out_p.get_file()], EMERALD, 4.5)
		if game != null and game.hud != null:
			game.hud.log_msg("Save Backup Exported (%d heroes): %s" % [int(res["heroes"]), out_p], EMERALD)
		if game != null and game.sfx != null:
			game.sfx.play("levelup", -5.0)
	else:
		_show_flash("Export Failed: %s" % String(res.get("error", "Unknown error")), Color(1.0, 0.36, 0.30), 4.5)
	queue_redraw()


func _on_import_selected(path: String) -> void:
	var res: Dictionary = Settings.import_save_bundle(path)
	if bool(res.get("ok", false)):
		var cnt: int = int(res.get("imported", 0))
		_show_flash("Imported %d Hero(es) safely! (Local pre-import backup saved)" % cnt, EMERALD, 4.5)
		if game != null:
			if game.sfx != null:
				game.sfx.play("levelup", -4.0)
			if game.state == "playing":
				game.continue_saved_hero(int(res.get("active_slot", Settings.active_slot)))
			if game.hud != null:
				game.hud.log_msg("Imported %d Character(s) safely from %s!" % [cnt, path.get_file()], EMERALD)
			if game.has_method("refresh_rankings"):
				game.refresh_rankings(false)
	else:
		_show_flash("Import Rejected: %s" % String(res.get("error", "Invalid file")), Color(1.0, 0.36, 0.30), 5.0)
	queue_redraw()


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
		var pos: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			for ti in 2:
				if _tab_rect(ti).has_point(pos):
					if tab != ti:
						tab = ti
						_load_gh_fields()
						_sync_inputs_visibility()
						if game != null and game.sfx != null:
							game.sfx.play("click")
					queue_redraw()
					accept_event()
					return
		if tab == 0:
			var step_dir: int = -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1
			if hover_row >= 0:
				var rr: Rect2 = _row_rect(hover_row)
				if event.button_index == MOUSE_BUTTON_LEFT and pos.x < rr.position.x + rr.size.x * 0.68:
					step_dir = -1
				_cycle_row(hover_row, step_dir)
				accept_event()
			elif hover_btn >= 0 and event.button_index == MOUSE_BUTTON_LEFT:
				match hover_btn:
					0:
						Settings.detect_hardware()
						Settings.apply_preset("auto", true)
						Settings.apply_to_engine(game)
						_show_flash("Hardware Auto-Detected & Applied!", EMERALD, 2.5)
						game.sfx.play("buff")
					1:
						Settings.save_settings()
						Settings.apply_to_engine(game)
						_show_flash("Settings Saved & Applied!", EMERALD, 2.5)
						game.sfx.play("click")
					2:
						toggle()
				accept_event()
		else:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if _export_btn_rect().has_point(pos):
					_open_export_dialog()
					accept_event()
					return
				if _import_btn_rect().has_point(pos):
					_open_import_dialog()
					accept_event()
					return
				if _gh_paste_rect().has_point(pos):
					var clip: String = DisplayServer.clipboard_get().strip_edges().trim_prefix("\"").trim_suffix("\"")
					if clip == "":
						_show_flash("Clipboard is empty! Copy your GitHub Token first.", Color(1.0, 0.72, 0.28), 3.0)
					else:
						gh_token_edit.text = clip
						_save_gh_fields()
						_show_flash("GitHub Token Pasted & Saved! Now click Sync Rankings Now.", EMERALD, 3.5)
					game.sfx.play("buff")
					accept_event()
					return
				if _gh_get_token_rect().has_point(pos):
					OS.shell_open("https://github.com/settings/tokens/new?description=Ashfall3D-Rankings&scopes=repo")
					_show_flash("Click 'Generate token' (repo checked), copy it, then click Paste!", CYAN_HI, 5.0)
					game.sfx.play("click")
					accept_event()
					return
				if _gh_auto_rect().has_point(pos):
					Settings.data["github_auto_sync"] = not bool(Settings.data.get("github_auto_sync", true))
					Settings.save_settings()
					_show_flash("GitHub Auto-Sync: %s" % ("ON" if bool(Settings.data["github_auto_sync"]) else "OFF"), CYAN_HI, 2.5)
					game.sfx.play("click")
					accept_event()
					return
				if _gh_save_rect().has_point(pos):
					_save_gh_fields()
					_show_flash("GitHub Sync Config Saved Locally!", EMERALD, 2.8)
					game.sfx.play("buff")
					accept_event()
					return
				if _gh_sync_rect().has_point(pos):
					_save_gh_fields()
					if game != null and game.rankings != null:
						game.rankings.record_all_local_roster(game)
						var sres: Dictionary = game.rankings.sync_github_now(true)
						var rsn: String = String(sres.get("reason", ""))
						if rsn == "missing_token":
							_show_flash("Read-Only! Click 'Get Token' -> 'Paste' above to push to GitHub.", Color(1.0, 0.72, 0.28), 4.5)
							if gh_token_edit != null:
								gh_token_edit.grab_focus()
						elif rsn == "queued_cooldown":
							_show_flash("Queued %d hero(es) — pushing to GitHub in a few seconds..." % int(sres.get("count", 1)), CYAN_HI, 3.5)
						elif rsn == "no_heroes":
							_show_flash("No saved hero found yet — create or load a hero first!", Color(1.0, 0.72, 0.28), 3.5)
						elif bool(sres.get("pushed", false)):
							_show_flash("Pushing %d hero(es) to GitHub Actions (~20s to update web)!" % int(sres.get("count", 1)), EMERALD, 4.0)
						else:
							_show_flash("Refreshed live GitHub rankings!", CYAN_HI, 3.0)
					game.sfx.play("click")
					accept_event()
					return
				if hover_btn >= 0:
					match hover_btn:
						0:
							tab = 0
							_sync_inputs_visibility()
							game.sfx.play("click")
						1:
							_save_gh_fields()
							if game != null and game.rankings_ui != null:
								toggle()
								game.rankings_ui.open()
						2:
							toggle()
					accept_event()
		queue_redraw()


func _update_hover(mp: Vector2) -> void:
	hover_row = -1
	hover_btn = -1
	if tab == 0:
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
	var mp: Vector2 = get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 96), Color(0.08, 0.068, 0.085, 0.9))
	draw_rect(Rect2(Vector2.ZERO, PANEL).grow(2.0), Color(0, 0, 0, 0.9), false, 3.0)
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_DIM, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.24), false, 1.0)
	draw_line(Vector2(18, 96), Vector2(PANEL.x - 18, 96), GOLD_DIM, 1.4)

	_t(Vector2(0, 36), "SYSTEM, SAVE BACKUP & GITHUB SETTINGS", 24, Color(0.96, 0.86, 0.58), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	var hw: String = "Detected GPU: %s  ·  %d CPU Threads  ·  %d/10 Heroes Saved" % [Settings.gpu_name, Settings.cpu_cores, Settings.saved_hero_count()]
	_t(Vector2(0, 62), hw, 12, Color(0.55, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
	var rec: String = "Recommended Profile: %s  ·  Cross-PC Save Export/Import & Live GitHub Rankings" % Settings.preset_label(Settings.detected_tier)
	_t(Vector2(0, 82), rec, 11, Color(0.78, 0.76, 0.72), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)

	# 2 Top Tabs
	var t_names: Array = ["1. Graphics, Camera & Audio", "2. Save Data (Import / Export) & GitHub Rankings"]
	for ti in 2:
		var tr: Rect2 = _tab_rect(ti)
		var active: bool = (tab == ti)
		var thov: bool = tr.has_point(mp)
		var tc: Color = EMERALD if ti == 1 else GOLD_HI
		draw_rect(tr, Color(tc.r * 0.18, tc.g * 0.16, tc.b * 0.14, 0.96) if active else (Color(0.14, 0.12, 0.17, 0.94) if thov else Color(0.07, 0.065, 0.09, 0.90)))
		draw_rect(Rect2(tr.position, Vector2(tr.size.x, 3.0)), tc if active else Color(tc.r, tc.g, tc.b, 0.35))
		draw_rect(tr, tc if (active or thov) else GOLD_DIM, false, 1.8 if active else 1.2)
		_t(tr.position + Vector2(0, 20), t_names[ti], 12, Color.WHITE if active else (tc if thov else Color(0.82, 0.80, 0.78)), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)

	if tab == 0:
		for i in ROWS.size():
			var r: Rect2 = _row_rect(i)
			var hov: bool = hover_row == i
			draw_rect(r, Color(0.14, 0.11, 0.16, 0.9) if hov else Color(0.07, 0.06, 0.08, 0.78))
			draw_rect(r, GOLD_HI if hov else Color(0.32, 0.26, 0.2, 0.55), false, 1.2)
			_t(r.position + Vector2(14, 18), ROWS[i]["label"], 13, Color(0.95, 0.92, 0.86) if hov else Color(0.84, 0.81, 0.76), HORIZONTAL_ALIGNMENT_LEFT, -1.0, hov)
			var val_s: String = "<  %s  >" % _val_text(ROWS[i])
			var vc: Color = GOLD_HI if hov else Color(0.96, 0.88, 0.66)
			_t(r.position + Vector2(0, 18), val_s, 13, vc, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14, true)
	else:
		# Card 1: Portable Character Save Data Backup (Export / Import)
		var c1 := Rect2(26.0, 148.0, PANEL.x - 52.0, 160.0)
		draw_rect(c1, Color(0.065, 0.075, 0.095, 0.95))
		draw_rect(Rect2(c1.position, Vector2(c1.size.x, 3.0)), EMERALD)
		draw_rect(c1, EMERALD if (c1.has_point(mp)) else GOLD_DIM, false, 1.5)
		_t(c1.position + Vector2(18, 28), "CHARACTER SAVE DATA BACKUP  (PLAY SAFELY ON ANY COMPUTER)", 15, EMERALD, HORIZONTAL_ALIGNMENT_LEFT, c1.size.x - 36, false, true)
		var sv_info: String = "Currently Saved: %d / %d Character Slots   ·   SHA-256 Integrity Verified   ·   Auto-Backup Before Import" % [Settings.saved_hero_count(), Settings.MAX_HERO_SLOTS]
		_t(c1.position + Vector2(18, 50), sv_info, 11, Color(0.86, 0.92, 0.88), HORIZONTAL_ALIGNMENT_LEFT, c1.size.x - 36, true)
		draw_multiline_string(Art.font_ui, c1.position + Vector2(18, 70), "Export packs all your saved heroes, gear, stats, mounts, pets, gold & Duel Elo into one portable .ashfall.json file.\nCopy it to a USB or cloud drive, then click Import on another PC — existing heroes on that PC are safely backed up first.", HORIZONTAL_ALIGNMENT_LEFT, c1.size.x - 36, 11, 3, Color(0.78, 0.80, 0.84))

		var eb: Rect2 = _export_btn_rect()
		var eh: bool = eb.has_point(mp)
		draw_rect(eb, Color(0.10, 0.28, 0.18, 0.98) if eh else Color(0.06, 0.16, 0.11, 0.95))
		draw_rect(eb, EMERALD, false, 1.8 if eh else 1.4)
		_t(eb.position + Vector2(0, 26), "Export Character Save Data (.ashfall.json)", 13, Color(0.78, 1.0, 0.86), HORIZONTAL_ALIGNMENT_CENTER, eb.size.x, true)

		var ib: Rect2 = _import_btn_rect()
		var ih: bool = ib.has_point(mp)
		draw_rect(ib, Color(0.10, 0.22, 0.34, 0.98) if ih else Color(0.06, 0.13, 0.20, 0.95))
		draw_rect(ib, CYAN_HI, false, 1.8 if ih else 1.4)
		_t(ib.position + Vector2(0, 26), "Import Character Save Data (.ashfall.json)", 13, Color(0.78, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER, ib.size.x, true)

		# Card 2: GitHub Real-Time Rankings Sync
		var c2 := Rect2(26.0, 322.0, PANEL.x - 52.0, 244.0)
		draw_rect(c2, Color(0.065, 0.062, 0.095, 0.95))
		draw_rect(Rect2(c2.position, Vector2(c2.size.x, 3.0)), CYAN_HI)
		draw_rect(c2, GOLD_DIM, false, 1.5)
		_t(c2.position + Vector2(18, 28), "GITHUB REAL-TIME RANKINGS SYNC  (AUTO-UPDATES YOUR REPO)", 15, CYAN_HI, HORIZONTAL_ALIGNMENT_LEFT, c2.size.x - 36, false, true)
		var has_tok: bool = Settings.get_github_token() != "" or Rankings.is_valid_relay_url(String(Settings.data.get("rankings_relay_url", "")))
		_t(c2.position + Vector2(0, 28), "PUSH READY ✓" if has_tok else "READ-ONLY (NEEDS TOKEN)", 11, EMERALD if has_tok else Color(1.0, 0.72, 0.28), HORIZONTAL_ALIGNMENT_RIGHT, c2.size.x - 16, true)
		_t(c2.position + Vector2(18, 66), "GitHub Repo (owner/repo):", 12, Color(0.88, 0.86, 0.82), HORIZONTAL_ALIGNMENT_LEFT, 196.0, true)
		_t(c2.position + Vector2(18, 106), "GitHub Token (Local Only):", 12, Color(0.88, 0.86, 0.82), HORIZONTAL_ALIGNMENT_LEFT, 196.0, true)
		_t(c2.position + Vector2(18, 146), "Custom Relay URL (Opt):", 12, Color(0.88, 0.86, 0.82), HORIZONTAL_ALIGNMENT_LEFT, 196.0, true)

		var pb_tok: Rect2 = _gh_paste_rect()
		var ph_tok: bool = pb_tok.has_point(mp)
		draw_rect(pb_tok, Color(0.12, 0.28, 0.18, 0.98) if ph_tok else Color(0.07, 0.16, 0.11, 0.94))
		draw_rect(pb_tok, EMERALD, false, 1.3)
		_t(pb_tok.position + Vector2(0, 19), "Paste", 11, EMERALD, HORIZONTAL_ALIGNMENT_CENTER, pb_tok.size.x, true)

		var gb_tok: Rect2 = _gh_get_token_rect()
		var gh_tok: bool = gb_tok.has_point(mp)
		draw_rect(gb_tok, Color(0.18, 0.16, 0.10, 0.98) if gh_tok else Color(0.10, 0.08, 0.06, 0.94))
		draw_rect(gb_tok, GOLD_HI, false, 1.3)
		_t(gb_tok.position + Vector2(0, 19), "Get Token", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, gb_tok.size.x, true)

		var ab: Rect2 = _gh_auto_rect()
		var ah: bool = ab.has_point(mp)
		var auto_on: bool = bool(Settings.data.get("github_auto_sync", true))
		draw_rect(ab, Color(0.10, 0.24, 0.16, 0.96) if auto_on else (Color(0.16, 0.14, 0.20, 0.95) if ah else Color(0.08, 0.075, 0.11, 0.94)))
		draw_rect(ab, EMERALD if auto_on else GOLD_DIM, false, 1.4)
		_t(ab.position + Vector2(0, 22), "Auto-Sync GitHub: %s" % ("ON" if auto_on else "OFF"), 12, EMERALD if auto_on else Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, ab.size.x, true)

		var sb_gh: Rect2 = _gh_save_rect()
		var sh_gh: bool = sb_gh.has_point(mp)
		draw_rect(sb_gh, Color(0.18, 0.14, 0.10, 0.96) if sh_gh else Color(0.09, 0.075, 0.09, 0.94))
		draw_rect(sb_gh, GOLD_HI if sh_gh else GOLD_DIM, false, 1.4)
		_t(sb_gh.position + Vector2(0, 22), "Save GitHub Config", 12, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, sb_gh.size.x, true)

		var syb: Rect2 = _gh_sync_rect()
		var syh: bool = syb.has_point(mp)
		draw_rect(syb, Color(0.10, 0.24, 0.32, 0.96) if syh else Color(0.06, 0.14, 0.20, 0.94))
		draw_rect(syb, CYAN_HI, false, 1.4)
		_t(syb.position + Vector2(0, 22), "Sync Rankings Now", 12, Color(0.78, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, syb.size.x, true)

		var sync_st: String = "Status: Ready (Reads live from github.com/%s)" % String(Settings.data.get("github_repo", "dcquijano/ashfall-3d-story"))
		var sync_c: Color = Color(0.82, 0.88, 0.92)
		if game != null and game.rankings != null:
			sync_st = "GitHub Sync: " + String(game.rankings.sync_status)
			sync_c = game.rankings.sync_color
		_t(c2.position + Vector2(18, 226), sync_st, 11, sync_c, HORIZONTAL_ALIGNMENT_LEFT, c2.size.x - 36, true)

	if saved_flash > 0.0:
		_t(Vector2(0, PANEL.y - 60.0), flash_text, 13, flash_col, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	var labels: Array = ["Auto-Detect GPU", "Save & Apply", "Close [ESC]"] if tab == 0 else ["← Graphics Tab", "Open Rankings [L]", "Close [ESC]"]
	for i in 3:
		var br: Rect2 = _btn_rect(i)
		var bh: bool = hover_btn == i
		draw_rect(br, Color(0.18, 0.14, 0.1, 0.95) if bh else Color(0.08, 0.07, 0.09, 0.94))
		draw_rect(br, GOLD_HI if bh else GOLD_DIM, false, 2.0)
		_t(br.position + Vector2(0, 23), labels[i], 13, GOLD_HI if bh else Color(0.92, 0.88, 0.8), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true)
