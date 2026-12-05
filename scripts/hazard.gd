class_name Hazard
extends Node2D
## Telegraphed ground attack: a warning that grows, then bursts and damages the player.

var game
var kind: String = "circle" # circle | line
var radius: float = 100.0
var delay: float = 1.0
var dmg: float = 10.0
var color: Color = Color(1.0, 0.2, 0.1)
var line_to: Vector2 = Vector2.ZERO
var width: float = 60.0
var t: float = 0.0
var fired: bool = false
var silent: bool = false # no damage (pure telegraph)


func _process(delta: float) -> void:
	t += delta
	if not fired and t >= delay:
		fired = true
		_fire()
	if t >= delay + 0.35:
		queue_free()
	queue_redraw()


func _fire() -> void:
	if silent:
		return
	var p: Player = game.player
	var hit: bool = false
	if kind == "circle":
		hit = position.distance_to(p.position) <= radius + p.radius * 0.5
		game.fx.ring(global_position, radius * 0.3, radius, 0.35, color, 6.0)
		game.fx.burst(global_position, color, 16, 220.0, 4.0, 0.5)
		game.sfx.play("boom", -2.0, 1.0)
		game.shake(5.0)
	else:
		var a: Vector2 = global_position
		var b: Vector2 = line_to
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(p.position, a, b)
		hit = closest.distance_to(p.position) <= width * 0.5 + p.radius * 0.5
	if hit and not p.dead:
		p.take_damage(dmg, global_position)


func _draw() -> void:
	var k: float = clampf(t / delay, 0.0, 1.0)
	if kind == "circle":
		if not fired:
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.10 + 0.12 * k))
			draw_circle(Vector2.ZERO, radius * k, Color(color.r, color.g, color.b, 0.35))
			draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(color.r, color.g, color.b, 0.8), 3.0)
		else:
			var f: float = 1.0 - (t - delay) / 0.35
			draw_circle(Vector2.ZERO, radius, Color(1.0, 0.8, 0.5, 0.5 * f))
	else:
		var b: Vector2 = line_to - global_position
		if not fired:
			draw_line(Vector2.ZERO, b, Color(color.r, color.g, color.b, 0.12 + 0.1 * k), width)
			draw_line(Vector2.ZERO, b * k, Color(color.r, color.g, color.b, 0.35), width)
			draw_line(Vector2.ZERO, b, Color(color.r, color.g, color.b, 0.8), 2.0)
