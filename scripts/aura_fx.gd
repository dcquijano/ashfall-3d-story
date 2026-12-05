class_name AuraFx
extends RefCounted
## Realistic perspective-projected rotating runic ground auras, class sigils,
## elite rings, target lock-on markers, and click-to-move ground indicators.

static func draw_runic_aura(ci: CanvasItem, center: Vector2, radius: float, t: float, col: Color, style: String = "sacred") -> void:
	ci.draw_set_transform(center, 0.0, Vector2(1.0, 0.56))
	# soft inner radiant floor wash
	ci.draw_circle(Vector2.ZERO, radius, Color(col.r, col.g, col.b, 0.10))
	ci.draw_circle(Vector2.ZERO, radius * 0.65, Color(col.r, col.g, col.b, 0.08))
	# outer + inner counter-rotating rings
	ci.draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(col.r, col.g, col.b, 0.78), 2.6)
	ci.draw_arc(Vector2.ZERO, radius * 0.84, 0, TAU, 40, Color(col.r, col.g, col.b, 0.42), 1.5)
	var sides: int = 6
	var rot1: float = t * 1.1
	var rot2: float = -t * 0.85
	match style:
		"sacred":
			sides = 8
			# rotating 8-pointed star / radiant spokes
			for i in 8:
				var a: float = rot1 + TAU * i / 8.0
				var p0 := Vector2.from_angle(a) * (radius * 0.55)
				var p1 := Vector2.from_angle(a) * radius
				ci.draw_line(p0, p1, Color(col.r, col.g, col.b, 0.65), 1.8)
				ci.draw_circle(p1, 2.8, Color(1.0, 0.96, 0.78, 0.85))
			_poly_ring(ci, radius * 0.84, 4, rot1, Color(col.r, col.g, col.b, 0.55), 1.8)
			_poly_ring(ci, radius * 0.84, 4, rot1 + PI * 0.25, Color(col.r, col.g, col.b, 0.55), 1.8)
		"abyss":
			sides = 5
			_star_ring(ci, radius * 0.9, 5, rot1, Color(col.r, col.g, col.b, 0.7), 2.0)
			_poly_ring(ci, radius * 0.65, 5, rot2, Color(col.r, col.g, col.b, 0.45), 1.5)
		"earth":
			_poly_ring(ci, radius * 0.96, 6, rot1 * 0.6, Color(col.r, col.g, col.b, 0.8), 3.0)
			_poly_ring(ci, radius * 0.74, 6, rot2 * 0.6, Color(col.r, col.g, col.b, 0.45), 2.0)
		"blade":
			for i in 6:
				var a: float = rot1 * 2.8 + TAU * i / 6.0
				ci.draw_arc(Vector2.ZERO, radius * (0.7 + 0.14 * (i % 2)), a, a + 0.75, 10, Color(col.r, col.g, col.b, 0.75), 3.2)
		"blood":
			for i in 6:
				var a: float = rot1 * 1.4 + TAU * i / 6.0
				var bp := Vector2.from_angle(a) * (radius * 0.75)
				ci.draw_circle(bp, 7.0 + sin(t * 6.0 + i) * 2.0, Color(col.r, col.g, col.b, 0.35))
			_poly_ring(ci, radius * 0.88, 6, rot2, Color(col.r, col.g, col.b, 0.55), 1.8)
		_:
			_poly_ring(ci, radius * 0.88, sides, rot1, Color(col.r, col.g, col.b, 0.6), 1.8)
	# tick runes around circumference
	for i in 12:
		var a: float = rot2 + TAU * i / 12.0
		ci.draw_line(Vector2.from_angle(a) * (radius * 0.86), Vector2.from_angle(a) * (radius * 0.98), Color(1, 1, 1, 0.45), 1.5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# rising translucent energy motes around the hero
	for i in 5:
		var phase: float = fposmod(t * 1.2 + float(i) * 0.2, 1.0)
		var a: float = t * 1.8 + TAU * i / 5.0
		var mx: float = cos(a) * radius * 0.78
		var my: float = sin(a) * radius * 0.36 - phase * 42.0
		var ma: float = sin(phase * PI) * 0.85
		ci.draw_circle(center + Vector2(mx, my), 2.2, Color(col.r, col.g, col.b, ma))
		ci.draw_circle(center + Vector2(mx, my), 4.8, Color(col.r, col.g, col.b, ma * 0.28))


static func draw_target_ring(ci: CanvasItem, center: Vector2, radius: float, t: float, col: Color) -> void:
	ci.draw_set_transform(center, 0.0, Vector2(1.0, 0.54))
	var pulse: float = 1.0 + sin(t * 7.0) * 0.06
	var r: float = radius * pulse
	ci.draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(col.r, col.g, col.b, 0.72), 2.2)
	for i in 4:
		var a: float = t * 1.6 + i * PI * 0.5
		ci.draw_line(Vector2.from_angle(a) * (r - 5.0), Vector2.from_angle(a) * (r + 4.0), Color(1.0, 0.9, 0.8, 0.85), 2.2)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _poly_ring(ci: CanvasItem, r: float, sides: int, rot: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in range(sides + 1):
		var a: float = rot + TAU * float(i % sides) / float(sides)
		pts.append(Vector2.from_angle(a) * r)
	ci.draw_polyline(pts, col, w)


static func _star_ring(ci: CanvasItem, r: float, pts_n: int, rot: float, col: Color, w: float) -> void:
	for i in pts_n:
		var a0: float = rot + TAU * float(i) / float(pts_n)
		var a1: float = rot + TAU * float((i + 2) % pts_n) / float(pts_n)
		ci.draw_line(Vector2.from_angle(a0) * r, Vector2.from_angle(a1) * r, col, w)
