class_name Atmosphere
extends Control
## Screen-space dark-fantasy vignette, drifting gothic mist, and floating dungeon ash/embers.

var game
var vig_rect: ColorRect
var vig_mat: ShaderMaterial
var motes: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_rect = ColorRect.new()
	vig_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = load("res://scripts/vignette.gdshader")
	if sh != null:
		vig_mat = ShaderMaterial.new()
		vig_mat.shader = sh
		vig_rect.material = vig_mat
	add_child(vig_rect)
	for i in 38:
		motes.append({
			"p": Vector2(randf() * 1280.0, randf() * 720.0),
			"v": Vector2(randf_range(-14.0, 14.0), randf_range(-26.0, -7.0)),
			"s": randf_range(1.1, 2.8),
			"ph": randf() * TAU,
			"ember": randf() < 0.35,
		})


func _process(delta: float) -> void:
	var sz: Vector2 = size
	if sz.x < 10.0:
		sz = Vector2(1280, 720)
	for m in motes:
		m["ph"] += delta * 2.2
		m["p"] += (m["v"] + Vector2(sin(m["ph"]) * 9.0, 0.0)) * delta
		if m["p"].y < -10.0:
			m["p"].y = sz.y + 10.0
			m["p"].x = randf() * sz.x
		if m["p"].x < -10.0:
			m["p"].x = sz.x + 10.0
		elif m["p"].x > sz.x + 10.0:
			m["p"].x = -10.0
	if vig_mat != null and game != null:
		var hurt_v: float = game.hud.hurt if game.hud != null else 0.0
		var low_v: float = 0.0
		if game.player != null and not game.player.dead and game.player.hp < game.player.max_hp * 0.32:
			low_v = clampf(1.0 - game.player.hp / (game.player.max_hp * 0.32), 0.0, 1.0)
		vig_mat.set_shader_parameter("hurt_amt", hurt_v)
		vig_mat.set_shader_parameter("low_hp", low_v)
		var tc: Color = game.dungeon.theme.get("torch", Color(1.0, 0.55, 0.25)) if game.dungeon != null else Color(1.0, 0.55, 0.25)
		vig_mat.set_shader_parameter("fog_tint", Color(tc.r * 0.14, tc.g * 0.11, tc.b * 0.16, 1.0))
	queue_redraw()


func _draw() -> void:
	var tc: Color = Color(1.0, 0.58, 0.24)
	if game != null and game.dungeon != null and game.dungeon.theme.has("torch"):
		tc = game.dungeon.theme["torch"]
	for m in motes:
		var a: float = 0.22 + 0.22 * sin(m["ph"] * 1.4)
		var c: Color = Color(tc.r, tc.g, tc.b, a * 1.35) if m["ember"] else Color(0.75, 0.72, 0.68, a * 0.55)
		draw_circle(m["p"], m["s"], c)
		if m["ember"]:
			draw_circle(m["p"], m["s"] * 2.4, Color(tc.r, tc.g * 0.7, tc.b * 0.4, a * 0.25))
