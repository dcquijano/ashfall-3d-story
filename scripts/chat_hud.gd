class_name ChatHud
extends Control
## Live In-Game Multiplayer Chat Overlay (active automatically whenever in Multiplayer!).
## Press [Enter] while playing in Multiplayer to type & send messages, or run /duel and /trade.

var game
var input_edit: LineEdit
var send_btn_rect := Rect2(204, 134, 50, 24)
var typing_active: bool = false

const BOX := Vector2(262, 166)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.85)
const CYAN_MP := Color(0.38, 0.92, 1.0, 0.95)


func _ready() -> void:
	Art.ensure_loaded()
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

	input_edit = LineEdit.new()
	input_edit.placeholder_text = "[Enter] chat · /duel · /trade"
	input_edit.position = Vector2(8, 134)
	input_edit.size = Vector2(192, 24)
	input_edit.max_length = 120
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.08, 0.86)
	sb.border_color = GOLD_DIM
	sb.set_border_width_all(1)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	input_edit.add_theme_stylebox_override("normal", sb)
	var sbf := sb.duplicate()
	sbf.border_color = CYAN_MP
	sbf.bg_color = Color(0.06, 0.08, 0.12, 0.96)
	input_edit.add_theme_stylebox_override("focus", sbf)
	input_edit.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
	input_edit.add_theme_font_size_override("font_size", 11)
	input_edit.text_submitted.connect(_on_submit)
	input_edit.focus_entered.connect(func() -> void: typing_active = true)
	input_edit.focus_exited.connect(func() -> void: typing_active = false)
	add_child(input_edit)


func is_typing() -> bool:
	return visible and input_edit != null and input_edit.has_focus()


func focus_chat() -> void:
	if not visible or input_edit == null:
		return
	input_edit.grab_focus()
	typing_active = true
	if game != null and game.has_method("stop_player_move"):
		game.stop_player_move()


func unfocus_chat() -> void:
	typing_active = false
	if input_edit != null and input_edit.has_focus():
		input_edit.release_focus()


func _on_submit(txt: String) -> void:
	if game != null and game.net != null and txt.strip_edges() != "":
		game.net.send_chat(txt)
	if input_edit != null:
		input_edit.text = ""
	unfocus_chat()
	queue_redraw()


func _process(_delta: float) -> void:
	var should_show: bool = (
		game != null
		and game.state == "playing"
		and game.net != null
		and game.net.is_multiplayer()
		and not game.modal_open()
		and not get_tree().paused
	)
	visible = should_show
	if not visible:
		unfocus_chat()
		return
	var vp: Vector2 = get_viewport_rect().size
	position = Vector2(14.0, vp.y - BOX.y - 14.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if send_btn_rect.has_point(event.position):
			_on_submit(input_edit.text)
			accept_event()
			return


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false) -> void:
	var f: Font = Art.font_bold if bold else Art.font_ui
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 2, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _draw() -> void:
	if not visible or game == null or game.net == null:
		return
	var mp: Vector2 = get_local_mouse_position()
	var focused: bool = is_typing()
	draw_rect(Rect2(Vector2.ZERO, BOX), Color(0.035, 0.038, 0.055, 0.90 if focused else 0.72))
	draw_rect(Rect2(0, 0, BOX.x, 22), Color(0.055, 0.095, 0.13, 0.92))
	draw_rect(Rect2(Vector2.ZERO, BOX), CYAN_MP if focused else GOLD_DIM, false, 1.5 if focused else 1.1)
	_t(Vector2(8, 15), "MULTIPLAYER CHAT (%d/4)" % game.net.party_count(), 10, CYAN_MP, HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)
	_t(Vector2(0, 15), "[Enter]", 10, Color(0.84, 0.86, 0.90), HORIZONTAL_ALIGNMENT_RIGHT, BOX.x - 8.0, true)

	var hist: Array = game.net.chat_history
	var show_n: int = 6
	var start_i: int = maxi(0, hist.size() - show_n)
	for i in range(start_i, hist.size()):
		var cl: Dictionary = hist[i]
		var ry: float = 38.0 + (i - start_i) * 16.0
		var line_s: String = "[%s] %s: %s" % [String(cl.get("time", "")), String(cl.get("sender", "")), String(cl.get("text", ""))]
		_t(Vector2(8, ry), line_s, 10, cl.get("col", Color.WHITE), HORIZONTAL_ALIGNMENT_LEFT, BOX.x - 16.0)

	var sh: bool = send_btn_rect.has_point(mp)
	draw_rect(send_btn_rect, Color(0.12, 0.28, 0.34, 0.98) if sh else Color(0.07, 0.16, 0.22, 0.92))
	draw_rect(send_btn_rect, CYAN_MP, false, 1.2)
	_t(send_btn_rect.position + Vector2(0, 16), "Send", 10, CYAN_MP, HORIZONTAL_ALIGNMENT_CENTER, send_btn_rect.size.x, true)
