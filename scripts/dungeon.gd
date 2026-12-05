class_name Dungeon
extends Node2D
## Procedural room-and-corridor dungeon with textured normal-mapped flagstones,
## masonry walls, ambient occlusion, wrought-iron braziers, collision, and A* pathfinding.

const W: int = 64
const H: int = 64
const T: int = Data.T
const MM_PAD: int = 24
const CHUNK: int = 8

var grid: PackedByteArray = PackedByteArray()
var rooms: Array = [] # Rect2i
var start_room: int = 0
var boss_room: int = 1
var astar: AStarGrid2D
var explored: PackedByteArray = PackedByteArray()
var minimap_img: Image
var minimap_tex: ImageTexture
var minimap_dirty: bool = false
var floor_num: int = 1
var theme: Dictionary = {}
var theme_idx: int = 0
var braziers: Array = []


class Chunk extends Node2D:
	var dg
	var x0: int
	var y0: int
	var x1: int
	var y1: int
	func _draw() -> void:
		dg.draw_range(self, x0, y0, x1, y1)


class Brazier extends Node2D:
	var color: Color = Color(1, 0.6, 0.3)
	var t: float = 0.0
	var phase: float = 0.0
	var light: PointLight2D
	func _ready() -> void:
		phase = randf() * 10.0
		light = Data.make_light(color, 340.0, 1.35)
		light.height = 42.0
		add_child(light)
		z_index = 1
	func _process(delta: float) -> void:
		t += delta
		light.energy = 1.2 + sin(t * 11.0 + phase) * 0.1 + sin(t * 27.0 + phase) * 0.07
		queue_redraw()
	func _draw() -> void:
		# soft warm ground pool + shadow
		draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.55))
		draw_circle(Vector2.ZERO, 32.0, Color(color.r, color.g * 0.6, color.b * 0.2, 0.12))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var tex: Texture2D = Art.sprites.get("prop_brazier", null)
		if tex != null:
			draw_texture_rect(tex, Rect2(-22, -32, 44, 44), false)
		else:
			draw_circle(Vector2(0, 4), 12, Color(0.08, 0.07, 0.08))
		# animated fire core & tongues
		var fl: float = 11.0 + sin(t * 17.0 + phase) * 2.8
		var sway: float = sin(t * 9.5 + phase) * 2.5
		var base := Vector2(0, -13)
		draw_circle(base + Vector2(0, -3), 13.0, Color(color.r, color.g * 0.5, color.b * 0.2, 0.25))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-7, 2), base + Vector2(sway, -fl - 8), base + Vector2(7, 2)]), Color(color.r, color.g * 0.72, color.b * 0.35, 0.92))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-4, 2), base + Vector2(sway * 0.6, -fl), base + Vector2(4, 2)]), Color(1.0, 0.94, 0.62, 0.95))
		# tiny rising ember
		var ey: float = fposmod(t * 26.0 + phase * 10.0, 26.0)
		draw_circle(base + Vector2(sin(ey * 0.4 + phase) * 5.0, -ey - 4.0), 1.6, Color(1.0, 0.8, 0.35, 1.0 - ey / 26.0))


func _hash(x: int, y: int) -> float:
	var n: int = ((x * 73856093) ^ (y * 19349663)) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n >> 4) & 0xFFFF) / 65535.0


func is_wall(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= W or y >= H:
		return true
	return grid[y * W + x] == 0


func is_floor(x: int, y: int) -> bool:
	return not is_wall(x, y)


func _near_floor(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if is_floor(x + dx, y + dy):
				return true
	return false


func is_wall_px(p: Vector2) -> bool:
	return is_wall(floori(p.x / T), floori(p.y / T))


func _carve_rect(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			grid[y * W + x] = 1


func _carve_corr(x: int, y: int) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cx: int = x + dx
			var cy: int = y + dy
			if cx >= 1 and cy >= 1 and cx < W - 1 and cy < H - 1:
				grid[cy * W + cx] = 1


func _center(i: int) -> Vector2i:
	var r: Rect2i = rooms[i]
	return r.position + r.size / 2


func _connect(a: int, b: int) -> void:
	var ca: Vector2i = _center(a)
	var cb: Vector2i = _center(b)
	var horiz_first: bool = randf() < 0.5
	var x: int = ca.x
	var y: int = ca.y
	if horiz_first:
		while x != cb.x:
			_carve_corr(x, y)
			x += signi(cb.x - x)
		while y != cb.y:
			_carve_corr(x, y)
			y += signi(cb.y - y)
	else:
		while y != cb.y:
			_carve_corr(x, y)
			y += signi(cb.y - y)
		while x != cb.x:
			_carve_corr(x, y)
			x += signi(cb.x - x)
	_carve_corr(x, y)


func generate(floor_n: int) -> void:
	Art.ensure_loaded()
	floor_num = floor_n
	theme_idx = (floor_n - 1) % Data.THEMES.size()
	theme = Data.THEMES[theme_idx]
	for c in get_children():
		c.queue_free()
	grid.resize(W * H)
	grid.fill(0)
	rooms.clear()
	braziers.clear()
	var attempts: int = 0
	var target: int = 9 + mini(floor_n, 4)
	while rooms.size() < target and attempts < 800:
		attempts += 1
		var w: int = randi_range(7, 14)
		var h: int = randi_range(6, 11)
		var x: int = randi_range(2, W - w - 3)
		var y: int = randi_range(2, H - h - 3)
		var r: Rect2i = Rect2i(x, y, w, h)
		var ok: bool = true
		for o in rooms:
			if r.grow(3).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
			_carve_rect(r)
	# pillars in larger rooms
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		if r.size.x >= 10 and r.size.y >= 8:
			for p in [Vector2i(2, 2), Vector2i(r.size.x - 3, 2), Vector2i(2, r.size.y - 3), Vector2i(r.size.x - 3, r.size.y - 3)]:
				grid[(r.position.y + p.y) * W + r.position.x + p.x] = 0
	var connected: Array = [0]
	var remaining: Array = []
	for i in range(1, rooms.size()):
		remaining.append(i)
	while remaining.size() > 0:
		var best: float = 1.0e12
		var bi: int = 0
		var bj: int = 0
		for ci in connected:
			for rj in remaining:
				var d: float = Vector2(_center(ci)).distance_squared_to(Vector2(_center(rj)))
				if d < best:
					best = d
					bi = ci
					bj = rj
		_connect(bi, bj)
		connected.append(bj)
		remaining.erase(bj)
	for k in 2:
		var a: int = randi() % rooms.size()
		var b: int = randi() % rooms.size()
		if a != b:
			_connect(a, b)
	start_room = 0
	var far: float = -1.0
	for i in range(1, rooms.size()):
		var d2: float = Vector2(_center(0)).distance_squared_to(Vector2(_center(i)))
		if d2 > far:
			far = d2
			boss_room = i
	_build_astar()
	_build_nodes()
	explored.resize(W * H)
	explored.fill(0)
	minimap_img = Image.create(W + MM_PAD * 2, H + MM_PAD * 2, false, Image.FORMAT_RGBA8)
	minimap_img.fill(Color(0, 0, 0, 0))
	minimap_tex = ImageTexture.create_from_image(minimap_img)
	minimap_dirty = false


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(T, T)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in H:
		for x in W:
			if grid[y * W + x] == 0:
				astar.set_point_solid(Vector2i(x, y), true)


func _build_nodes() -> void:
	for cy in range(0, H, CHUNK):
		for cx in range(0, W, CHUNK):
			var any: bool = false
			for y in range(maxi(cy - 1, 0), mini(cy + CHUNK + 1, H)):
				for x in range(maxi(cx - 1, 0), mini(cx + CHUNK + 1, W)):
					if grid[y * W + x] == 1:
						any = true
			if not any:
				continue
			var c := Chunk.new()
			c.dg = self
			c.x0 = cx
			c.y0 = cy
			c.x1 = mini(cx + CHUNK, W)
			c.y1 = mini(cy + CHUNK, H)
			add_child(c)
	var tc: Color = theme["torch"]
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		var spots: Array = [Vector2(r.position.x + 0.6, r.position.y + 0.65), Vector2(r.end.x - 0.6, r.position.y + 0.65),
			Vector2(r.position.x + 0.6, r.end.y - 0.65), Vector2(r.end.x - 0.6, r.end.y - 0.65)]
		spots.shuffle()
		var n: int = 2 if i != start_room else 3
		if i == boss_room:
			n = 4
		for k in n:
			var b := Brazier.new()
			b.color = tc
			b.position = (spots[k] as Vector2) * T
			add_child(b)
			braziers.append(b.position)


func room_center_px(i: int) -> Vector2:
	var r: Rect2i = rooms[i]
	return (Vector2(r.position) + Vector2(r.size) * 0.5) * T


func random_pos_in_room(i: int, margin: int = 1, radius: float = 20.0) -> Vector2:
	var r: Rect2i = rooms[i]
	for k in 30:
		var p := Vector2(randf_range(r.position.x + margin, r.end.x - margin), randf_range(r.position.y + margin, r.end.y - margin)) * T
		if can_stand(p, radius):
			return p
	return room_center_px(i)


func draw_range(ci: CanvasItem, x0: int, y0: int, x1: int, y1: int) -> void:
	var ftex: CanvasTexture = Art.floors[theme_idx] if Art.floors.size() > theme_idx else null
	var wtex: CanvasTexture = Art.wall_tex
	var has_ftex: bool = ftex != null and ftex.diffuse_texture != null
	var has_wtex: bool = wtex != null and wtex.diffuse_texture != null
	var f1: Color = theme["floor1"]
	var f2: Color = theme["floor2"]
	var wc: Color = theme["wall"]
	var tile_span: float = 4.0 # 4x4 tiles per 512px texture = crisp 128px-per-tile detail
	for y in range(y0, y1):
		for x in range(x0, x1):
			var px: float = x * T
			var py: float = y * T
			var h: float = _hash(x, y)
			if is_floor(x, y):
				if has_ftex:
					var u0: float = float(x % 4) / tile_span
					var v0: float = float(y % 4) / tile_span
					var sz_tex: Vector2 = ftex.diffuse_texture.get_size()
					var src := Rect2(u0 * sz_tex.x, v0 * sz_tex.y, sz_tex.x / tile_span, sz_tex.y / tile_span)
					var shade: float = 0.88 + h * 0.18
					ci.draw_texture_rect_region(ftex, Rect2(px, py, T, T), src, Color(shade, shade, shade, 1.0))
				else:
					ci.draw_rect(Rect2(px, py, T, T), f1.lerp(f2, h))
				# subtle organic ambient occlusion along walls (multi-band soft shadow)
				if is_wall(x, y - 1):
					ci.draw_rect(Rect2(px, py, T, 18), Color(0, 0, 0, 0.24))
					ci.draw_rect(Rect2(px, py, T, 8), Color(0, 0, 0, 0.42))
				if is_wall(x, y + 1):
					ci.draw_rect(Rect2(px, py + T - 7, T, 7), Color(0, 0, 0, 0.28))
				if is_wall(x - 1, y):
					ci.draw_rect(Rect2(px, py, 14, T), Color(0, 0, 0, 0.22))
					ci.draw_rect(Rect2(px, py, 5, T), Color(0, 0, 0, 0.36))
				if is_wall(x + 1, y):
					ci.draw_rect(Rect2(px + T - 14, py, 14, T), Color(0, 0, 0, 0.22))
					ci.draw_rect(Rect2(px + T - 5, py, 5, T), Color(0, 0, 0, 0.36))
				# occasional subtle aged bloodstain or dark damp patch
				if h > 0.50 and h < 0.525:
					ci.draw_circle(Vector2(px + 24, py + 24), 10 + h * 6, Color(0.18, 0.02, 0.02, 0.26))
			elif _near_floor(x, y):
				# wall cap + chiseled stone masonry front face
				if is_floor(x, y + 1):
					var cap_h: float = T * 0.24
					if has_wtex:
						var sz_w: Vector2 = wtex.diffuse_texture.get_size()
						var u0w: float = float(x % 4) / 4.0
						var v0w: float = float(y % 4) / 4.0
						var src_w := Rect2(u0w * sz_w.x, v0w * sz_w.y, sz_w.x / 4.0, sz_w.y / 4.0)
						var tint: Color = Color(0.92, 0.90, 0.88) if theme_idx == 0 else (Color(0.76, 0.86, 0.72) if theme_idx == 1 else Color(0.95, 0.68, 0.58))
						ci.draw_texture_rect_region(wtex, Rect2(px, py + cap_h, T, T - cap_h), src_w, tint)
						# chiseled dark roof cap
						ci.draw_texture_rect_region(wtex, Rect2(px, py, T, cap_h), src_w, tint.darkened(0.68))
					else:
						ci.draw_rect(Rect2(px, py, T, T), wc)
					# crisp architectural bevel highlight & base shadow
					ci.draw_line(Vector2(px, py + cap_h), Vector2(px + T, py + cap_h), Color(0.75, 0.7, 0.62, 0.22), 1.5)
					ci.draw_line(Vector2(px, py + cap_h + 1.5), Vector2(px + T, py + cap_h + 1.5), Color(0, 0, 0, 0.55), 2.0)
					ci.draw_rect(Rect2(px, py + T - 5, T, 5), Color(0, 0, 0, 0.45))
				else:
					# top wall parapet edge (deep obsidian stone)
					if has_wtex:
						var sz_w2: Vector2 = wtex.diffuse_texture.get_size()
						var src_w2 := Rect2(float(x % 4) / 4.0 * sz_w2.x, float(y % 4) / 4.0 * sz_w2.y, sz_w2.x / 4.0, sz_w2.y / 4.0)
						ci.draw_texture_rect_region(wtex, Rect2(px, py, T, T), src_w2, Color(0.14, 0.13, 0.15, 1.0))
					else:
						ci.draw_rect(Rect2(px, py, T, T), wc)
					if is_floor(x, y - 1):
						ci.draw_line(Vector2(px, py + 1), Vector2(px + T, py + 1), Color(0.65, 0.6, 0.55, 0.18), 2.0)
					if is_floor(x - 1, y):
						ci.draw_line(Vector2(px + 1, py), Vector2(px + 1, py + T), Color(0.65, 0.6, 0.55, 0.14), 2.0)
					if is_floor(x + 1, y):
						ci.draw_line(Vector2(px + T - 1, py), Vector2(px + T - 1, py + T), Color(0.65, 0.6, 0.55, 0.14), 2.0)


# ---------- collision ----------
func can_stand(p: Vector2, r: float) -> bool:
	var x0: int = floori((p.x - r) / T)
	var x1: int = floori((p.x + r) / T)
	var y0: int = floori((p.y - r) / T)
	var y1: int = floori((p.y + r) / T)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if is_wall(tx, ty):
				var cx: float = clampf(p.x, tx * T, (tx + 1) * T)
				var cy: float = clampf(p.y, ty * T, (ty + 1) * T)
				if Vector2(cx, cy).distance_squared_to(p) < r * r:
					return false
	return true


func move_entity(pos: Vector2, delta: Vector2, r: float) -> Vector2:
	var steps: int = maxi(1, ceili(delta.length() / 12.0))
	var d: Vector2 = delta / steps
	var cur: Vector2 = pos
	for i in steps:
		var np: Vector2 = cur + d
		if can_stand(np, r):
			cur = np
			continue
		var nx := Vector2(cur.x + d.x, cur.y)
		if can_stand(nx, r):
			cur = nx
			continue
		var ny := Vector2(cur.x, cur.y + d.y)
		if can_stand(ny, r):
			cur = ny
			continue
		break
	return cur


func has_los(a: Vector2, b: Vector2, r: float = 4.0) -> bool:
	var dist: float = a.distance_to(b)
	var steps: int = maxi(1, ceili(dist / 12.0))
	for i in range(1, steps + 1):
		if not can_stand(a.lerp(b, float(i) / steps), r):
			return false
	return true


func ray_clip(from: Vector2, to: Vector2, r: float) -> Vector2:
	var dist: float = from.distance_to(to)
	var steps: int = maxi(1, ceili(dist / 10.0))
	var last: Vector2 = from
	for i in range(1, steps + 1):
		var p: Vector2 = from.lerp(to, float(i) / steps)
		if not can_stand(p, r):
			break
		last = p
	return last


# ---------- pathfinding ----------
func world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x / T), 0, W - 1), clampi(floori(p.y / T), 0, H - 1))


func _nearest_floor_cell(c: Vector2i) -> Vector2i:
	for rad in range(0, 8):
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dy)) != rad:
					continue
				var cc := Vector2i(c.x + dx, c.y + dy)
				if is_floor(cc.x, cc.y):
					return cc
	return c


func find_path(from: Vector2, to: Vector2, radius: float = 12.0) -> PackedVector2Array:
	var a: Vector2i = world_to_cell(from)
	var b: Vector2i = world_to_cell(to)
	if is_wall(a.x, a.y):
		a = _nearest_floor_cell(a)
	if is_wall(b.x, b.y):
		b = _nearest_floor_cell(b)
	var ids = astar.get_id_path(a, b)
	var pts: PackedVector2Array = PackedVector2Array()
	for id in ids:
		pts.append((Vector2(id) + Vector2(0.5, 0.5)) * T)
	if pts.size() == 0:
		return pts
	if can_stand(to, radius):
		pts[pts.size() - 1] = to
	var out: PackedVector2Array = PackedVector2Array()
	var cur: Vector2 = from
	var i: int = 0
	while i < pts.size():
		var j: int = pts.size() - 1
		while j > i and not has_los(cur, pts[j], radius * 0.85):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


# ---------- minimap ----------
func reveal(pos: Vector2, r: int) -> void:
	var cx: int = floori(pos.x / T)
	var cy: int = floori(pos.y / T)
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x < 0 or y < 0 or x >= W or y >= H:
				continue
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) > r * r:
				continue
			var i: int = y * W + x
			if explored[i] == 1:
				continue
			explored[i] = 1
			if grid[i] == 1:
				minimap_img.set_pixel(x + MM_PAD, y + MM_PAD, Color(0.52, 0.47, 0.40, 0.85))
				minimap_dirty = true
			elif _near_floor(x, y):
				minimap_img.set_pixel(x + MM_PAD, y + MM_PAD, Color(0.24, 0.21, 0.19, 0.92))
				minimap_dirty = true


func flush_minimap() -> void:
	if minimap_dirty:
		minimap_tex.update(minimap_img)
		minimap_dirty = false
