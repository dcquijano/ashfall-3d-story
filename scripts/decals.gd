class_name Decals
extends Node2D
## Persistent realistic ground decals: directional wet arterial blood splatters,
## scorch craters with fading embers, stone fissures, shattered debris, bloody footprints,
## and eerie necromantic corpse soul-wisps.

var decals: Array = []
var corpses: Array = [] # Array of Vector2
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	# redraw periodically when corpses or hot embers are present
	if corpses.size() > 0:
		queue_redraw()


func add_blood(pos: Vector2, dir: Vector2, scale: float = 1.0, col: Color = Color(0.24, 0.012, 0.016, 0.76)) -> void:
	var ang: float = dir.angle() if dir.length_squared() > 0.01 else randf() * TAU
	var blobs: Array = []
	# main irregular dark oxblood puddle + subtle wet sheen
	blobs.append([Vector2.ZERO, randf_range(5.5, 9.5) * scale, randf_range(0.62, 0.82)])
	for _i in randi_range(2, 4):
		var spread: float = randf_range(-0.6, 0.6)
		var dist: float = randf_range(4.0, 17.0) * scale
		var off := Vector2.from_angle(ang + spread) * dist
		blobs.append([off, randf_range(1.8, 4.8) * scale, randf_range(0.55, 0.85)])
	# fine arterial spray droplets fanning forward
	for _j in randi_range(3, 6):
		var spread2: float = randf_range(-0.45, 0.45)
		var dist2: float = randf_range(12.0, 34.0) * scale
		var off2 := Vector2.from_angle(ang + spread2) * dist2
		blobs.append([off2, randf_range(0.9, 2.2) * scale, 1.0])
	decals.append({"p": pos, "c": col, "k": "blood", "r": ang, "blobs": blobs, "s": 9.0 * scale})
	_trim()
	queue_redraw()


func add_footprint(pos: Vector2, dir: Vector2, left_foot: bool) -> void:
	var ang: float = dir.angle()
	var side: Vector2 = dir.orthogonal() * (4.0 if left_foot else -4.0)
	decals.append({"p": pos + side, "c": Color(0.42, 0.02, 0.025, 0.55), "k": "foot", "r": ang, "s": 3.5})
	_trim()
	queue_redraw()


func add_scorch(pos: Vector2, radius: float, ember_col: Color = Color(1.0, 0.35, 0.08)) -> void:
	var cracks: Array = []
	for i in randi_range(5, 8):
		var a: float = TAU * i / 6.0 + randf_range(-0.35, 0.35)
		var pts := PackedVector2Array([Vector2.ZERO])
		var cur := Vector2.ZERO
		for seg in 3:
			cur += Vector2.from_angle(a + randf_range(-0.4, 0.4)) * (radius * randf_range(0.22, 0.38))
			pts.append(cur)
		cracks.append(pts)
	decals.append({"p": pos, "c": ember_col, "k": "scorch", "s": radius, "cracks": cracks, "born": _t})
	_trim()
	queue_redraw()


func add_cracks(pos: Vector2, radius: float) -> void:
	var cracks: Array = []
	for i in randi_range(6, 9):
		var a: float = TAU * i / 7.0 + randf_range(-0.3, 0.3)
		var pts := PackedVector2Array([Vector2.ZERO])
		var cur := Vector2.ZERO
		for _seg in 3:
			cur += Vector2.from_angle(a + randf_range(-0.45, 0.45)) * (radius * randf_range(0.24, 0.36))
			pts.append(cur)
		cracks.append(pts)
	decals.append({"p": pos, "c": Color(0.04, 0.035, 0.04, 0.72), "k": "cracks", "s": radius, "cracks": cracks})
	_trim()
	queue_redraw()


func add(pos: Vector2, color: Color, size: float, kind: String = "blob") -> void:
	if kind == "bones":
		var shards: Array = []
		for _i in randi_range(4, 7):
			shards.append([Vector2(randf_range(-size, size), randf_range(-size * 0.7, size * 0.7)), randf() * TAU, randf_range(4.0, 9.0)])
		decals.append({"p": pos, "c": color, "s": size, "k": "debris", "shards": shards})
	else:
		add_blood(pos, Vector2.from_angle(randf() * TAU), clampf(size / 11.0, 0.5, 1.8), color)
		return
	_trim()
	queue_redraw()


func has_fresh_blood_near(pos: Vector2, max_d: float = 22.0) -> bool:
	var start_i: int = maxi(0, decals.size() - 45)
	for i in range(decals.size() - 1, start_i - 1, -1):
		var d: Dictionary = decals[i]
		if d["k"] == "blood" and (d["p"] as Vector2).distance_squared_to(pos) < max_d * max_d:
			return true
	return false


func _trim() -> void:
	if decals.size() > 340:
		decals.pop_front()


func add_corpse(pos: Vector2) -> void:
	corpses.append(pos)
	if corpses.size() > 24:
		corpses.pop_front()
	queue_redraw()


func consume_corpses_near(pos: Vector2, max_dist: float, count: int) -> Array:
	var out: Array = []
	for _k in count:
		var bi: int = -1
		var bd: float = max_dist
		for i in corpses.size():
			var d: float = (corpses[i] as Vector2).distance_to(pos)
			if d < bd:
				bd = d
				bi = i
		if bi >= 0:
			out.append(corpses[bi])
			corpses.remove_at(bi)
		else:
			break
	if out.size() > 0:
		queue_redraw()
	return out


func clear_all() -> void:
	decals.clear()
	corpses.clear()
	for c in get_children():
		c.queue_free()
	queue_redraw()


func _draw() -> void:
	for d in decals:
		var pos: Vector2 = d["p"]
		var k: String = d["k"]
		if k == "blood":
			var c: Color = d["c"]
			var dark := Color(c.r * 0.42, c.g * 0.25, c.b * 0.25, c.a)
			var gloss := Color(minf(c.r * 1.5, 0.68), 0.08, 0.08, c.a * 0.28)
			var blobs: Array = d["blobs"]
			for bi in blobs.size():
				var b: Array = blobs[bi]
				var bp: Vector2 = pos + b[0]
				var br: float = b[1]
				draw_set_transform(bp, d["r"], Vector2(1.0, b[2]))
				draw_circle(Vector2.ZERO, br, c)
				if bi == 0:
					draw_circle(Vector2(br * 0.1, br * 0.08), br * 0.62, dark)
					draw_circle(Vector2(-br * 0.25, -br * 0.25), br * 0.28, gloss)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif k == "foot":
			draw_set_transform(pos, d["r"], Vector2(1.3, 0.7))
			draw_circle(Vector2.ZERO, d["s"], d["c"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif k == "scorch":
			var sr: float = d["s"]
			draw_set_transform(pos, 0.0, Vector2(1.0, 0.68))
			draw_circle(Vector2.ZERO, sr * 0.72, Color(0.02, 0.015, 0.015, 0.56))
			draw_circle(Vector2.ZERO, sr * 0.42, Color(0.01, 0.008, 0.008, 0.72))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var age: float = _t - float(d.get("born", 0.0))
			var hot: float = clampf(1.0 - age / 8.0, 0.0, 1.0)
			var ec: Color = d["c"]
			for pts in d["cracks"]:
				draw_set_transform(pos, 0.0, Vector2(1.0, 0.7))
				draw_polyline(pts, Color(0.02, 0.015, 0.015, 0.8), 2.5)
				if hot > 0.05:
					draw_polyline(pts, Color(ec.r, ec.g, ec.b, hot * 0.65), 1.3)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif k == "cracks":
			draw_set_transform(pos, 0.0, Vector2(1.0, 0.7))
			for pts in d["cracks"]:
				draw_polyline(pts, Color(0.02, 0.02, 0.025, 0.78), 2.4)
				draw_polyline(pts, Color(0.55, 0.5, 0.45, 0.16), 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif k == "debris":
			var dc: Color = d["c"]
			for sh in d["shards"]:
				var sp: Vector2 = pos + sh[0]
				var v := Vector2.from_angle(sh[1]) * float(sh[2])
				draw_line(sp - v * 0.5, sp + v * 0.5, Color(0, 0, 0, 0.5), 3.2)
				draw_line(sp - v * 0.5, sp + v * 0.5, dc, 2.0)
	# Eerie necromantic corpse pools with pulsing crimson-teal soul wisps
	for i in corpses.size():
		var p: Vector2 = corpses[i]
		var pulse: float = 0.6 + 0.4 * sin(_t * 3.8 + float(i))
		draw_set_transform(p, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, 14.0, Color(0.32, 0.03, 0.06, 0.52))
		draw_arc(Vector2.ZERO, 12.0 + pulse * 2.5, 0, TAU, 20, Color(0.85, 0.18, 0.25, 0.55 * pulse), 1.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var wy: float = fposmod(_t * 18.0 + float(i) * 7.0, 22.0)
		draw_circle(p + Vector2(sin(wy * 0.35 + float(i)) * 4.0, -wy - 2.0), 2.2, Color(0.95, 0.3, 0.38, (1.0 - wy / 22.0) * 0.75))
