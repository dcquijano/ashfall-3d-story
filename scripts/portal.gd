class_name Portal
extends Node2D
## Descent portal that appears when the floor boss dies.

var game
var t: float = 0.0
var light: PointLight2D
var font: Font
var used: bool = false


func _ready() -> void:
	font = ThemeDB.fallback_font
	light = Data.make_light(Color(0.6, 0.4, 1.0), 260.0, 1.0)
	add_child(light)


func _process(delta: float) -> void:
	t += delta
	light.energy = 0.9 + sin(t * 4.0) * 0.15
	var p: Player = game.player
	if not used and not p.dead and position.distance_to(p.position) < 46.0 and game.state == "playing":
		used = true
		game.next_floor()
	if randf() < 0.5:
		var a: float = randf() * TAU
		game.fx.burst(global_position + Vector2(cos(a), sin(a) * 0.7) * 36.0, Color(0.7, 0.5, 1.0), 1, 30.0, 3.0, 0.7)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.75))
	for i in 6:
		var r: float = 44.0 - i * 6.0 + sin(t * 3.0 + i) * 2.0
		var c := Color(0.35 + i * 0.1, 0.2 + i * 0.05, 0.8, 0.35 + i * 0.1)
		draw_circle(Vector2.ZERO, r, c)
	draw_arc(Vector2.ZERO, 44.0, t * 2.0, t * 2.0 + TAU * 0.7, 30, Color(0.9, 0.8, 1.0), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string_outline(font, Vector2(-100, -52), "Descend", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, 4, Color(0, 0, 0, 0.9))
	draw_string(font, Vector2(-100, -52), "Descend", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color(0.85, 0.75, 1.0))
