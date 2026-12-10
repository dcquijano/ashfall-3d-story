class_name CinematicMgr
extends CanvasLayer
## Real-time 3D Cinematic Director for Ashfall 3D.
## Drives smooth 3D camera orbits/sweeps with letterbox bars, speaker portrait, subtitles,
## skip controls, safe camera/control restoration, and zero-reward replay support.

var game
var active: bool = false
var is_replay: bool = false
var _shots: Array = [] # [{speaker, title, text, portrait, focus_pos, cam_offset, orbit_spd, dur}]
var _shot_idx: int = 0
var _shot_t: float = 0.0
var _saved_cam_yaw: float = 0.0
var _saved_cam_pitch: float = 0.0
var _saved_cam_zoom: float = 1.0
var _overlay: Control = null


class _CinematicOverlay extends Control:
	var dir_ref

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		visible = false

	func _gui_input(event: InputEvent) -> void:
		if dir_ref == null or not dir_ref.active:
			return
		if event is InputEventMouseButton and event.pressed:
			accept_event()
			var vp: Vector2 = size
			var skip_r := Rect2(vp.x - 166, 22, 144, 34)
			if skip_r.has_point(event.position):
				dir_ref.stop_cinematic()
			else:
				dir_ref.advance_shot()

	func _draw() -> void:
		if dir_ref == null or not dir_ref.active:
			return
		var vp: Vector2 = size
		var shot: Dictionary = dir_ref.current_shot()
		if shot.is_empty():
			return
		# Cinematic dark letterbox bars
		var top_h: float = clampf(vp.y * 0.11, 56.0, 96.0)
		var bot_h: float = clampf(vp.y * 0.22, 130.0, 185.0)
		draw_rect(Rect2(0, 0, vp.x, top_h), Color(0.02, 0.015, 0.028, 0.94))
		draw_rect(Rect2(0, vp.y - bot_h, vp.x, bot_h), Color(0.02, 0.015, 0.028, 0.94))
		draw_line(Vector2(0, top_h), Vector2(vp.x, top_h), Color(0.76, 0.60, 0.28, 0.72), 2.0)
		draw_line(Vector2(0, vp.y - bot_h), Vector2(vp.x, vp.y - bot_h), Color(0.76, 0.60, 0.28, 0.72), 2.0)

		var f_t: Font = Art.font_title if Art.font_title != null else ThemeDB.fallback_font
		var f_b: Font = Art.font_bold if Art.font_bold != null else ThemeDB.fallback_font
		var f_u: Font = Art.font_ui if Art.font_ui != null else ThemeDB.fallback_font

		var title_s: String = String(shot.get("title", "ASHFALL CHRONICLE"))
		if dir_ref.is_replay:
			title_s += "  [REPLAY]"
		draw_string(f_t, Vector2(28, top_h * 0.64), title_s, HORIZONTAL_ALIGNMENT_LEFT, vp.x - 220, 22, Color(0.95, 0.80, 0.44))

		# Skip button
		var skip_r := Rect2(vp.x - 166, 20, 144, 34)
		draw_rect(skip_r, Color(0.14, 0.09, 0.09, 0.92))
		draw_rect(skip_r, Color(0.86, 0.68, 0.34, 0.9), false, 1.5)
		draw_string(f_b, Vector2(skip_r.position.x, skip_r.position.y + 23), "SKIP [ESC]", HORIZONTAL_ALIGNMENT_CENTER, skip_r.size.x, 14, Color(0.96, 0.86, 0.66))

		# Speaker + Subtitle block
		var bx: float = 48.0
		var by: float = vp.y - bot_h + 20.0
		var pid: String = String(shot.get("portrait", ""))
		if pid != "" and Art.portraits.has(pid) and Art.portraits[pid] != null:
			var pr := Rect2(bx, by, 86, 86)
			draw_rect(pr.grow(2), Color(0.78, 0.62, 0.30, 0.9))
			draw_texture_rect(Art.portraits[pid], pr, false)
			bx += 104.0
		var spk: String = String(shot.get("speaker", "Narrator"))
		draw_string(f_b, Vector2(bx, by + 18), spk.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, vp.x - bx - 48, 16, Color(1.0, 0.78, 0.36))
		var txt: String = String(shot.get("text", ""))
		draw_multiline_string(f_u, Vector2(bx, by + 46), txt, HORIZONTAL_ALIGNMENT_LEFT, vp.x - bx - 54, 17, 4, Color(0.94, 0.92, 0.88))

		# Progress & Advance prompt
		var step_s: String = "Scene %d / %d  ·  Click or [SPACE] to continue" % [dir_ref._shot_idx + 1, dir_ref._shots.size()]
		draw_string(f_u, Vector2(48, vp.y - 16), step_s, HORIZONTAL_ALIGNMENT_RIGHT, vp.x - 96, 13, Color(0.72, 0.68, 0.60))


func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay = _CinematicOverlay.new()
	_overlay.dir_ref = self
	add_child(_overlay)


func current_shot() -> Dictionary:
	if not active or _shot_idx < 0 or _shot_idx >= _shots.size():
		return {}
	return _shots[_shot_idx]


func play_act_cinematic(act_num: int, kind: String = "intro", replay: bool = false) -> void:
	var idx: int = clampi(act_num - 1, 0, Story.ACTS.size() - 1)
	var act_d: Dictionary = Story.ACTS[idx]
	var focus: Vector3 = Vector3.ZERO
	if game != null and game.player != null:
		focus = game.player.position
	elif game != null and game.dungeon != null and not game.dungeon.rooms.is_empty():
		focus = game.dungeon.room_center_3d(0)
	var boss_pos: Vector3 = focus
	if game != null and game.dungeon != null and game.dungeon.rooms.size() > 1:
		boss_pos = game.dungeon.room_center_3d(game.dungeon.boss_room)

	var seq: Array = []
	if kind == "intro":
		var lore_arr: Array = act_d.get("lore", [])
		seq.append({
			"speaker": "Chronicle of Ashfall",
			"title": "%s — %s (%s)" % [act_d["act"], act_d["title"], act_d["zone"]],
			"text": String(lore_arr[0]) if not lore_arr.is_empty() else String(act_d["intro_text"]),
			"focus_pos": focus,
			"cam_offset": Vector3(0.0, 12.0, 12.0),
			"orbit_spd": 0.28,
			"dur": 5.5,
		})
		seq.append({
			"speaker": String(act_d["intro_speaker"]),
			"title": "%s — Objective Briefing" % act_d["act"],
			"text": String(act_d["intro_text"]),
			"focus_pos": boss_pos,
			"cam_offset": Vector3(8.0, 10.5, 9.0),
			"orbit_spd": -0.32,
			"dur": 6.5,
		})
	else:
		seq.append({
			"speaker": String(act_d["outro_speaker"]),
			"title": "%s Complete — %s" % [act_d["act"], act_d["title"]],
			"text": String(act_d["outro_text"]),
			"focus_pos": focus,
			"cam_offset": Vector3(-7.0, 11.0, 10.0),
			"orbit_spd": 0.30,
			"dur": 6.5,
		})
	play_sequence(seq, replay)


func play_vaelkor_intro(focus_pos: Vector3, replay: bool = false) -> void:
	var seq: Array = []
	var lines: Array = SeasonMgr.VAELKOR_BOSS.get("intro_lines", [])
	for i in lines.size():
		seq.append({
			"speaker": "Vaelkor, the Ashen Sovereign" if i == lines.size() - 1 else "Season 1 — The Ashen Curse",
			"title": "THE ASHEN SOVEREIGN AWAKENS",
			"text": String(lines[i]),
			"focus_pos": focus_pos,
			"cam_offset": Vector3(cos(i * 1.4) * 11.0, 9.2 - i * 1.1, sin(i * 1.4) * 11.0 + 4.0),
			"orbit_spd": 0.42 if i % 2 == 0 else -0.38,
			"dur": 4.8,
		})
	play_sequence(seq, replay)


func play_sequence(shots: Array, replay: bool = false) -> void:
	if shots.is_empty() or game == null:
		return
	if Settings.test_mode:
		return # Never block automated headless runs
	_shots = shots
	_shot_idx = 0
	_shot_t = 0.0
	is_replay = replay
	active = true
	_saved_cam_yaw = game.cam_yaw
	_saved_cam_pitch = game.cam_pitch
	_saved_cam_zoom = game.cam_zoom_mult
	game.stop_player_move()
	if _overlay != null:
		_overlay.visible = true
		_overlay.queue_redraw()


func advance_shot() -> void:
	if not active:
		return
	_shot_idx += 1
	_shot_t = 0.0
	if _shot_idx >= _shots.size():
		stop_cinematic()
	elif _overlay != null:
		_overlay.queue_redraw()


func stop_cinematic() -> void:
	if not active:
		return
	active = false
	_shots.clear()
	if _overlay != null:
		_overlay.visible = false
	if game != null:
		game.cam_yaw = _saved_cam_yaw
		game.cam_pitch = _saved_cam_pitch
		game.cam_zoom_mult = _saved_cam_zoom
		game.stop_player_move()


func _process(delta: float) -> void:
	if not active or game == null or game.camera == null:
		return
	var shot: Dictionary = current_shot()
	if shot.is_empty():
		stop_cinematic()
		return
	_shot_t += delta
	var dur: float = maxf(2.0, float(shot.get("dur", 5.0)))
	if _shot_t >= dur:
		advance_shot()
		return
	var fp: Vector3 = shot.get("focus_pos", Vector3.ZERO)
	var off: Vector3 = shot.get("cam_offset", Vector3(0.0, 11.0, 11.0))
	var ang: float = _shot_t * float(shot.get("orbit_spd", 0.3))
	var rot_off := Vector3(off.x * cos(ang) - off.z * sin(ang), off.y, off.x * sin(ang) + off.z * cos(ang))
	var target_pos: Vector3 = fp + rot_off
	game.camera.position = game.camera.position.lerp(target_pos, clampf(delta * 4.5, 0.0, 1.0))
	game.camera.look_at(fp + Vector3(0.0, 1.4, 0.0), Vector3.UP)
	if _overlay != null:
		_overlay.queue_redraw()
