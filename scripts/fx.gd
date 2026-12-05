class_name Fx
extends Node2D
## Dual-layer combat VFX:
## - Base layer: directional 3D arterial blood droplets (that splatter on the floor),
##   smoke/dust puffs, ghost afterimages, and weighted floating damage numbers.
## - Additive Glow layer: luminescent tapered blade slashes, branching lightning,
##   expanding shockwaves, glowing spell sparks, and click-to-move reticles.
## - Dynamic Spell PointLight2Ds: real-time 3D normal-map illumination on explosions/casts.

var game
var parts: Array = []        # normal particles (dust, smoke, debris)
var glow_parts: Array = []   # additive luminescent sparks/embers
var blood_drops: Array = []  # 3D arcing blood droplets that splatter onto decals
var afterimages: Array = []  # motion-blur ghost sprites
var texts: Array = []
var rings: Array = []
var slashes: Array = []
var bolts: Array = []
var pings: Array = []        # click-to-move ground reticles
var flash_lights: Array = [] # {light: PointLight2D, t, dur, e0}
var font: Font
var glow_node: GlowLayer


class GlowLayer extends Node2D:
	var fx
	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
	func _draw() -> void:
		if fx != null:
			fx._draw_glow(self)


func _ready() -> void:
	Art.ensure_loaded()
	font = Art.font_bold if Art.font_bold != null else ThemeDB.fallback_font
	glow_node = GlowLayer.new()
	glow_node.fx = self
	add_child(glow_node)


func flash_light(pos: Vector2, color: Color, radius_px: float = 240.0, energy: float = 1.8, dur: float = 0.28) -> void:
	if game == null or game.world == null or flash_lights.size() > 14:
		return
	var l: PointLight2D = Data.make_light(color, radius_px, energy)
	l.position = pos
	l.height = 42.0
	game.world.add_child(l)
	flash_lights.append({"l": l, "t": 0.0, "dur": dur, "e0": energy})


func blood_spray(pos: Vector2, dir: Vector2, n: int = 12, speed: float = 210.0, col: Color = Color(0.62, 0.03, 0.04, 0.96), splat_chance: float = 0.4) -> void:
	if blood_drops.size() > 260:
		return
	var base_a: float = dir.angle() if dir.length_squared() > 0.01 else randf() * TAU
	for _i in n:
		var a: float = base_a + randf_range(-0.75, 0.75)
		var spd: float = speed * randf_range(0.35, 1.25)
		blood_drops.append({
			"p": pos + Vector2(randf_range(-5, 5), randf_range(-16, -4)),
			"v": Vector2(cos(a), sin(a)) * spd,
			"z": randf_range(8.0, 22.0),
			"vz": randf_range(75.0, 210.0),
			"size": randf_range(2.0, 4.4),
			"c": col.lightened(randf_range(-0.1, 0.14)),
			"splat": randf() < splat_chance,
		})


func dust(pos: Vector2, dir: Vector2 = Vector2.ZERO, n: int = 4) -> void:
	if parts.size() > 450:
		return
	for _i in n:
		var a: float = (-dir).angle() + randf_range(-0.9, 0.9) if dir.length_squared() > 0.01 else randf() * TAU
		parts.append({
			"p": pos + Vector2(randf_range(-5, 5), randf_range(-2, 4)),
			"v": Vector2(cos(a), sin(a)) * randf_range(16.0, 52.0),
			"t": 0.0, "life": randf_range(0.35, 0.65),
			"size": randf_range(3.5, 7.5), "c": Color(0.45, 0.42, 0.38, 0.28), "drag": 2.4, "grow": true,
		})


func afterimage(tex: Texture2D, pos: Vector2, sp_sz: float, flip_x: float, col: Color, dur: float = 0.24) -> void:
	if tex == null or afterimages.size() > 40:
		return
	afterimages.append({"tex": tex, "p": pos, "sz": sp_sz, "fx": flip_x, "c": col, "t": 0.0, "dur": dur})


func move_ping(pos: Vector2) -> void:
	pings.append({"p": pos, "t": 0.0, "dur": 0.38})
	if pings.size() > 4:
		pings.pop_front()


func burst(pos: Vector2, color: Color, n: int = 10, speed: float = 120.0, size: float = 3.0, life: float = 0.5, drag: float = 3.0) -> void:
	# Bright magical/fire/lightning bursts go to additive glow layer; dark smoke/wood/blood go to base layer
	var is_bright: bool = color.get_luminance() > 0.32 and not (color.r > 0.5 and color.g < 0.15 and color.b < 0.15)
	var arr: Array = glow_parts if is_bright else parts
	if arr.size() > 500:
		return
	for _i in n:
		var a: float = randf() * TAU
		var s: float = speed * randf_range(0.3, 1.05)
		arr.append({
			"p": pos, "v": Vector2(cos(a), sin(a)) * s, "t": 0.0,
			"life": life * randf_range(0.6, 1.2), "size": size * randf_range(0.6, 1.35),
			"c": color, "drag": drag, "grow": false,
		})


func spark_dir(pos: Vector2, dir: Vector2, color: Color, n: int = 6, speed: float = 175.0, size: float = 2.6, life: float = 0.36) -> void:
	if glow_parts.size() > 500:
		return
	for _i in n:
		var a: float = dir.angle() + randf_range(-0.68, 0.68)
		glow_parts.append({
			"p": pos, "v": Vector2(cos(a), sin(a)) * speed * randf_range(0.45, 1.15), "t": 0.0,
			"life": life * randf_range(0.6, 1.2), "size": size, "c": color, "drag": 4.2, "grow": false,
		})


func text(pos: Vector2, s: String, color: Color = Color.WHITE, size: int = 18) -> void:
	var is_big: bool = size >= 24
	texts.append({
		"p": pos + Vector2(randf_range(-10, 10), 0),
		"vx": randf_range(-28.0, 28.0) if not is_big else randf_range(-16.0, 16.0),
		"vy": -68.0 if is_big else -52.0,
		"s": s, "c": color, "size": size, "t": 0.0,
		"life": 0.92 if not is_big else 1.28,
	})


func ring(pos: Vector2, r0: float, r1: float, dur: float, color: Color, width: float = 4.0) -> void:
	rings.append({"p": pos, "r0": r0, "r1": r1, "t": 0.0, "dur": dur, "c": color, "w": width})
	if r1 >= 75.0:
		flash_light(pos, color, r1 * 1.9, 1.4, minf(dur, 0.32))


func slash(pos: Vector2, angle: float, arc: float, radius: float, dur: float, color: Color) -> void:
	slashes.append({"p": pos, "a": angle, "arc": arc, "r": radius, "t": 0.0, "dur": dur, "c": color})
	flash_light(pos + Vector2.from_angle(angle) * (radius * 0.5), color, radius * 1.8, 0.95, dur * 0.85)


func bolt(a: Vector2, b: Vector2, color: Color, dur: float = 0.2) -> void:
	var pts := PackedVector2Array([a])
	var dist: float = a.distance_to(b)
	var segs: int = maxi(4, int(dist / 24.0))
	var perp: Vector2 = (b - a).orthogonal().normalized()
	var branches: Array = []
	for i in range(1, segs):
		var pt: Vector2 = a.lerp(b, float(i) / segs) + perp * randf_range(-12.0, 12.0)
		pts.append(pt)
		if randf() < 0.32 and branches.size() < 2:
			var bdir: Vector2 = (b - a).normalized().rotated(randf_range(-0.75, 0.75))
			var bmid: Vector2 = pt + bdir * randf_range(16.0, 32.0)
			var bend: Vector2 = bmid + bdir.rotated(randf_range(-0.4, 0.4)) * randf_range(12.0, 24.0)
			branches.append(PackedVector2Array([pt, bmid, bend]))
	pts.append(b)
	bolts.append({"pts": pts, "branches": branches, "t": 0.0, "dur": dur, "c": color})
	flash_light(a.lerp(b, 0.5), color, 210.0, 1.5, dur)


func _process(delta: float) -> void:
	for arr in [parts, glow_parts]:
		for i in range(arr.size() - 1, -1, -1):
			var p: Dictionary = arr[i]
			p["t"] += delta
			if p["t"] >= p["life"]:
				arr.remove_at(i)
				continue
			p["p"] += p["v"] * delta
			p["v"] *= maxf(0.0, 1.0 - p["drag"] * delta)
	# 3D blood droplets falling onto the dungeon floor
	for i in range(blood_drops.size() - 1, -1, -1):
		var b: Dictionary = blood_drops[i]
		b["p"] += b["v"] * delta
		b["v"] *= maxf(0.0, 1.0 - 1.6 * delta)
		b["z"] += b["vz"] * delta
		b["vz"] -= 640.0 * delta
		if b["z"] <= 0.0:
			if b["splat"] and game != null and game.decals != null:
				var dc: Color = b["c"]
				game.decals.add_blood(b["p"], b["v"], clampf(float(b["size"]) / 4.8, 0.35, 0.75), Color(dc.r * 0.62, dc.g * 0.5, dc.b * 0.5, 0.72))
			blood_drops.remove_at(i)
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["t"] += delta
		if afterimages[i]["t"] >= afterimages[i]["dur"]:
			afterimages.remove_at(i)
	for i in range(texts.size() - 1, -1, -1):
		var t: Dictionary = texts[i]
		t["t"] += delta
		t["p"] += Vector2(t["vx"], t["vy"]) * delta
		t["vy"] += 75.0 * delta
		t["vx"] *= maxf(0.0, 1.0 - 3.0 * delta)
		if t["t"] >= t["life"]:
			texts.remove_at(i)
	for arr2 in [rings, slashes, bolts, pings]:
		for i in range(arr2.size() - 1, -1, -1):
			arr2[i]["t"] += delta
			if arr2[i]["t"] >= arr2[i]["dur"]:
				arr2.remove_at(i)
	for i in range(flash_lights.size() - 1, -1, -1):
		var fl: Dictionary = flash_lights[i]
		fl["t"] += delta
		var l: PointLight2D = fl["l"]
		if fl["t"] >= fl["dur"] or not is_instance_valid(l):
			if is_instance_valid(l):
				l.queue_free()
			flash_lights.remove_at(i)
		else:
			var k: float = 1.0 - fl["t"] / fl["dur"]
			l.energy = fl["e0"] * k * k
	queue_redraw()
	glow_node.queue_redraw()


func _draw() -> void:
	# Ghost motion afterimages
	for a in afterimages:
		var k: float = 1.0 - a["t"] / a["dur"]
		var c: Color = a["c"]
		c.a = k * 0.48
		var sp_sz: float = a["sz"]
		draw_set_transform(a["p"] + Vector2(0, 8), 0.0, Vector2(a["fx"], 1.0))
		draw_texture_rect(a["tex"], Rect2(-sp_sz * 0.5, -sp_sz + 4.0, sp_sz, sp_sz), false, c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Base smoke/dust/debris particles
	for p in parts:
		var k: float = p["t"] / p["life"]
		var c: Color = p["c"]
		c.a *= (1.0 - k)
		var r: float = p["size"] * (1.0 + k * 0.85 if p["grow"] else (1.0 - k * 0.45))
		draw_circle(p["p"], r, c)
	# Directional 3D arterial blood droplets (velocity-stretched crimson streaks!)
	for b in blood_drops:
		var pos: Vector2 = b["p"] + Vector2(0, -b["z"])
		var vel: Vector2 = b["v"]
		var tail: Vector2 = vel.normalized() * clampf(vel.length() * 0.045, 3.0, 14.0)
		var sz: float = b["size"]
		var c: Color = b["c"]
		draw_line(pos - tail, pos, Color(c.r * 0.55, 0.01, 0.015, c.a * 0.7), sz * 0.9)
		draw_circle(pos, sz * 0.72, c)
		draw_circle(pos + Vector2(-sz * 0.2, -sz * 0.2), sz * 0.28, Color(1.0, 0.35, 0.32, 0.55))
	# Floating damage & status numbers
	for t in texts:
		var k: float = t["t"] / t["life"]
		var c: Color = t["c"]
		c.a = 1.0 - maxf(0.0, (k - 0.62) / 0.38)
		var pop: float = 1.0 + sin(minf(k * 4.5, 1.0) * PI) * 0.35
		var sz: int = int(t["size"] * pop)
		var pos: Vector2 = t["p"] - Vector2(100, 0)
		draw_string_outline(font, pos, t["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, sz, maxi(4, sz / 4), Color(0, 0, 0, c.a * 0.95))
		draw_string(font, pos, t["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, sz, c)


func _draw_glow(ci: CanvasItem) -> void:
	# Click-to-move golden floor reticle
	for pg in pings:
		var k: float = pg["t"] / pg["dur"]
		var a: float = (1.0 - k) * 0.85
		var r: float = lerpf(24.0, 6.0, k)
		ci.draw_set_transform(pg["p"], 0.0, Vector2(1.0, 0.55))
		ci.draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(0.98, 0.82, 0.38, a), 2.2)
		ci.draw_circle(Vector2.ZERO, 3.0 * (1.0 - k), Color(1.0, 0.92, 0.6, a))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Expanding shockwaves (perspective-flattened + soft halo + bright rim)
	for r in rings:
		var k: float = r["t"] / r["dur"]
		var ease_k: float = 1.0 - pow(1.0 - k, 2.2)
		var rad: float = lerpf(r["r0"], r["r1"], ease_k)
		var fade: float = (1.0 - k) * (1.0 - k * 0.3)
		var c: Color = r["c"]
		ci.draw_set_transform(r["p"], 0.0, Vector2(1.0, 0.68))
		ci.draw_arc(Vector2.ZERO, rad, 0, TAU, 48, Color(c.r, c.g, c.b, fade * 0.38), r["w"] * 2.4 * (1.0 - k * 0.5))
		ci.draw_arc(Vector2.ZERO, rad, 0, TAU, 48, Color(c.r, c.g, c.b, fade * 0.9), r["w"] * (1.0 - k * 0.55))
		ci.draw_arc(Vector2.ZERO, rad * 0.96, 0, TAU, 48, Color(1.0, 0.96, 0.9, fade * 0.55), 1.8)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Realistic tapered crescent blade slashes!
	for s in slashes:
		_draw_tapered_slash(ci, s)
	# Branching glowing lightning bolts
	for b in bolts:
		var fade: float = 1.0 - b["t"] / b["dur"]
		var c: Color = b["c"]
		ci.draw_polyline(b["pts"], Color(c.r, c.g, c.b, fade * 0.38), 11.0)
		ci.draw_polyline(b["pts"], Color(c.r, c.g, c.b, fade * 0.92), 4.2)
		ci.draw_polyline(b["pts"], Color(1.0, 1.0, 1.0, fade), 1.6)
		for br in b["branches"]:
			ci.draw_polyline(br, Color(c.r, c.g, c.b, fade * 0.65), 2.4)
			ci.draw_polyline(br, Color(1.0, 1.0, 1.0, fade * 0.8), 1.0)
	# Luminescent additive sparks & spell motes (velocity-stretched!)
	for p in glow_parts:
		var k: float = p["t"] / p["life"]
		var c: Color = p["c"]
		var a: float = (1.0 - k)
		var pos: Vector2 = p["p"]
		var vel: Vector2 = p["v"]
		var r: float = p["size"] * (1.0 - k * 0.45)
		ci.draw_circle(pos, r * 2.1, Color(c.r, c.g, c.b, a * 0.25))
		if vel.length_squared() > 900.0:
			var tail: Vector2 = vel.normalized() * minf(vel.length() * 0.04, 15.0)
			ci.draw_line(pos - tail, pos, Color(c.r, c.g, c.b, a * 0.85), maxf(1.4, r * 0.95))
		ci.draw_circle(pos, r, Color(minf(c.r + 0.3, 1.0), minf(c.g + 0.3, 1.0), minf(c.b + 0.3, 1.0), a))


func _draw_tapered_slash(ci: CanvasItem, s: Dictionary) -> void:
	var k: float = s["t"] / s["dur"]
	var fade: float = pow(1.0 - k, 1.35)
	var arc: float = s["arc"]
	var head_k: float = clampf(k * 2.4, 0.0, 1.0)
	var tail_k: float = clampf((k - 0.18) * 1.45, 0.0, 0.88)
	var a_start: float = s["a"] - arc * 0.5 + arc * tail_k
	var a_end: float = s["a"] - arc * 0.5 + arc * head_k
	if a_end <= a_start + 0.04:
		return
	var rr: float = s["r"]
	var c: Color = s["c"]
	var segs: int = 18
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var core_o := PackedVector2Array()
	var core_i := PackedVector2Array()
	var thickness: float = clampf(rr * 0.28, 14.0, 30.0) * (0.45 + 0.55 * fade)
	for i in range(segs + 1):
		var u: float = float(i) / float(segs)
		var ang: float = lerpf(a_start, a_end, u)
		# Taper razor-sharp at tail and tip, widest near leading cutting edge
		var width_k: float = maxf(0.12, pow(sin(u * PI), 0.72) * (0.55 + 0.55 * u))
		var dir := Vector2.from_angle(ang)
		var w_out: float = maxf(3.0, thickness * width_k)
		var w_core: float = maxf(1.5, w_out * 0.36)
		outer.append(s["p"] + dir * rr)
		inner.append(s["p"] + dir * maxf(4.0, rr - w_out))
		core_o.append(s["p"] + dir * (rr - 1.0))
		core_i.append(s["p"] + dir * maxf(2.0, rr - 1.0 - w_core))
	var fill_c := Color(c.r, c.g, c.b, fade * 0.68)
	var core_c := Color(1.0, 0.96, 0.9, fade * 0.85)
	for i in segs:
		ci.draw_colored_polygon(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1]]), fill_c)
		ci.draw_colored_polygon(PackedVector2Array([outer[i], inner[i + 1], inner[i]]), fill_c)
		ci.draw_colored_polygon(PackedVector2Array([core_o[i], core_o[i + 1], core_i[i + 1]]), core_c)
		ci.draw_colored_polygon(PackedVector2Array([core_o[i], core_i[i + 1], core_i[i]]), core_c)
	ci.draw_polyline(outer, Color(1.0, 1.0, 1.0, fade * 0.9), 2.2)
