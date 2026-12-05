class_name Dungeon3D
extends Node3D
## True 3D PBR normal-mapped procedural dungeon: seamless flagstone floors,
## chiseled stone masonry walls & pillars, flickering 3D fire braziers, Sanctuary campfire,
## collision, A* pathfinding, and explored minimap texture.

const W: int = 56
const H: int = 56
const TILE: float = 2.0 # meters per tile
const MM_PAD: int = 24

var grid: PackedByteArray = PackedByteArray()
var rooms: Array = [] # Rect2i
var start_room: int = 0
var boss_room: int = 1
var shrine_rooms: Array = []
var astar: AStarGrid2D
var explored: PackedByteArray = PackedByteArray()
var minimap_img: Image
var minimap_tex: ImageTexture
var minimap_dirty: bool = false
var floor_num: int = 1
var theme: Dictionary = {}
var theme_idx: int = 0
var _braziers: Array = []


class Brazier3D extends Node3D:
	var light: OmniLight3D
	var is_important: bool = false
	var t: float = 0.0
	var phase: float = 0.0
	var base_e: float = 2.8

	func setup(col: Color, cast_sh: bool = false, is_campfire: bool = false) -> void:
		phase = randf() * 10.0
		is_important = cast_sh or is_campfire
		base_e = 4.2 if is_campfire else 2.8
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.14, 0.13, 0.15)
		iron.metallic = 0.8
		iron.roughness = 0.4
		var coal := StandardMaterial3D.new()
		coal.albedo_color = Color(0.18, 0.06, 0.03)
		coal.emission_enabled = true
		coal.emission = col
		coal.emission_energy_multiplier = 2.2
		if is_campfire:
			# stone fire-ring + charred crossed logs + glowing ember bed
			var stone := StandardMaterial3D.new()
			stone.albedo_color = Color(0.28, 0.25, 0.24)
			stone.roughness = 0.92
			for i in 10:
				var a: float = TAU * i / 10.0
				var st := MeshInstance3D.new()
				st.mesh = SphereMesh.new()
				st.scale = Vector3(0.26, 0.15, 0.24)
				st.position = Vector3(cos(a) * 0.72, 0.07, sin(a) * 0.72)
				st.material_override = stone
				add_child(st)
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.16, 0.1, 0.06)
			wood.roughness = 0.95
			for i in 4:
				var lg := MeshInstance3D.new()
				var lc := CylinderMesh.new()
				lc.top_radius = 0.08
				lc.bottom_radius = 0.1
				lc.height = 1.15
				lg.mesh = lc
				lg.position = Vector3(0, 0.16, 0)
				lg.rotation = Vector3(0.32, TAU * i / 4.0 + 0.3, PI * 0.5 - 0.22)
				lg.material_override = wood
				add_child(lg)
			var bed := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.56
			bc.bottom_radius = 0.62
			bc.height = 0.1
			bed.mesh = bc
			bed.position = Vector3(0, 0.05, 0)
			bed.material_override = coal
			add_child(bed)
		else:
			# wrought-iron pedestal + ornate fluted bowl + glowing coal bed
			var stand := MeshInstance3D.new()
			var c1 := CylinderMesh.new()
			c1.top_radius = 0.11
			c1.bottom_radius = 0.28
			c1.height = 0.95
			stand.mesh = c1
			stand.position = Vector3(0, 0.48, 0)
			stand.material_override = iron
			add_child(stand)
			var bowl := MeshInstance3D.new()
			var c2 := CylinderMesh.new()
			c2.top_radius = 0.44
			c2.bottom_radius = 0.16
			c2.height = 0.34
			bowl.mesh = c2
			bowl.position = Vector3(0, 1.0, 0)
			bowl.material_override = iron
			add_child(bowl)
			var embers := MeshInstance3D.new()
			var ec := CylinderMesh.new()
			ec.top_radius = 0.36
			ec.bottom_radius = 0.3
			ec.height = 0.08
			embers.mesh = ec
			embers.position = Vector3(0, 1.14, 0)
			embers.material_override = coal
			add_child(embers)

		# Realistic shader-driven turbulent 3D crossed flame quads (no traffic-cone shapes!)
		var fy: float = 0.18 if is_campfire else 1.12
		var fsh: Shader = load("res://scripts/fire3d.gdshader")
		var fmat := ShaderMaterial.new()
		fmat.shader = fsh
		fmat.set_shader_parameter("flame_core", Color(1.0, 0.95, 0.72))
		fmat.set_shader_parameter("flame_mid", col)
		fmat.set_shader_parameter("flame_tip", col.darkened(0.55))
		fmat.set_shader_parameter("speed", randf_range(2.8, 3.8))
		var fw: float = 1.25 if is_campfire else 0.85
		var fh: float = 1.55 if is_campfire else 1.15
		var qm := QuadMesh.new()
		qm.size = Vector2(fw, fh)
		for rot_y in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
			var fp := MeshInstance3D.new()
			fp.mesh = qm
			fp.material_override = fmat
			fp.position = Vector3(0, fy + fh * 0.46, 0)
			fp.rotation.y = rot_y
			fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(fp)

		light = OmniLight3D.new()
		light.light_color = col
		light.light_energy = base_e
		light.omni_range = 14.5 if is_campfire else 11.5
		light.omni_attenuation = 1.45
		light.shadow_enabled = is_important and int(Settings.data["shadows"]) >= 2
		light.position = Vector3(0, fy + 1.05, 0)
		add_child(light)

	func _process(delta: float) -> void:
		if not light.visible:
			return
		t += delta
		var fl: float = sin(t * 10.5 + phase) * 0.12 + sin(t * 23.0 + phase) * 0.07
		light.light_energy = base_e * (1.0 + fl)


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


func is_wall_pos(p: Vector3) -> bool:
	return is_wall(floori(p.x / TILE), floori(p.z / TILE))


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
	shrine_rooms.clear()
	_braziers.clear()
	var attempts: int = 0
	var target: int = 9 + mini(floor_n, 3)
	while rooms.size() < target and attempts < 800:
		attempts += 1
		var is_camp: bool = rooms.is_empty()
		var rw: int = 16 if is_camp else randi_range(7, 12)
		var rh: int = 13 if is_camp else randi_range(6, 10)
		var rx: int = randi_range(2, W - rw - 3)
		var ry: int = randi_range(2, H - rh - 3)
		var r := Rect2i(rx, ry, rw, rh)
		var ok: bool = true
		for o in rooms:
			if r.grow(3).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
			_carve_rect(r)
	# stone pillars in larger rooms (skip room 0 so campfire stays clear)
	for i in range(1, rooms.size()):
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
	for _k in 2:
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
	# Pick 2 distinct shrine rooms for the Act story objectives
	var cands: Array = []
	for i in range(1, rooms.size()):
		if i != boss_room:
			cands.append(i)
	cands.shuffle()
	for i in mini(2, cands.size()):
		shrine_rooms.append(cands[i])
	_build_astar()
	_build_3d_geometry()
	explored.resize(W * H)
	explored.fill(0)
	minimap_img = Image.create(W + MM_PAD * 2, H + MM_PAD * 2, false, Image.FORMAT_RGBA8)
	minimap_img.fill(Color(0, 0, 0, 0))
	minimap_tex = ImageTexture.create_from_image(minimap_img)
	minimap_dirty = false


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(TILE, TILE)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in H:
		for x in W:
			if grid[y * W + x] == 0:
				astar.set_point_solid(Vector2i(x, y), true)


func _build_3d_geometry() -> void:
	# 1. Seamless Normal-Mapped PBR Stone Floor Plane (single draw call!)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W * TILE, H * TILE)
	floor_mi.mesh = pm
	floor_mi.position = Vector3(W * TILE * 0.5, 0.0, H * TILE * 0.5)
	var fmat := StandardMaterial3D.new()
	var ftex: CanvasTexture = Art.floors[theme_idx] if Art.floors.size() > theme_idx else null
	if ftex != null and ftex.diffuse_texture != null:
		fmat.albedo_texture = ftex.diffuse_texture
		if ftex.normal_texture != null:
			fmat.normal_enabled = true
			fmat.normal_texture = ftex.normal_texture
			fmat.normal_scale = 1.75
		fmat.uv1_scale = Vector3(float(W) / 3.5, float(H) / 3.5, 1.0)
	else:
		fmat.albedo_color = theme["floor1"]
	fmat.roughness = 0.78
	fmat.metallic = 0.08
	floor_mi.material_override = fmat
	add_child(floor_mi)

	# 2. Towering 3D Stone Masonry Walls via MultiMeshInstance3D (single draw call!)
	var wall_cells: Array = []
	for y in H:
		for x in W:
			if is_wall(x, y) and _near_floor(x, y):
				wall_cells.append(Vector2i(x, y))
	var wmat := StandardMaterial3D.new()
	if Art.wall_tex != null and Art.wall_tex.diffuse_texture != null:
		wmat.albedo_texture = Art.wall_tex.diffuse_texture
		if Art.wall_tex.normal_texture != null:
			wmat.normal_enabled = true
			wmat.normal_texture = Art.wall_tex.normal_texture
			wmat.normal_scale = 1.9
		wmat.uv1_triplanar = true
		wmat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	var tint: Color = Color(0.88, 0.86, 0.85) if theme_idx == 0 else (Color(0.72, 0.84, 0.68) if theme_idx == 1 else Color(0.95, 0.64, 0.54))
	wmat.albedo_color = tint
	wmat.roughness = 0.82
	wmat.metallic = 0.06

	var mm_walls := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var wbox := BoxMesh.new()
	wbox.size = Vector3(TILE, 2.5, TILE)
	mm.mesh = wbox
	mm.instance_count = wall_cells.size()
	for i in wall_cells.size():
		var c: Vector2i = wall_cells[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((c.x + 0.5) * TILE, 1.25, (c.y + 0.5) * TILE)))
	mm_walls.multimesh = mm
	mm_walls.material_override = wmat
	mm_walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mm_walls)

	# Dark gothic stone cornice trim along tops of walls
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.08, 0.075, 0.09)
	cap_mat.roughness = 0.9
	var mm_caps := MultiMeshInstance3D.new()
	var mmc := MultiMesh.new()
	mmc.transform_format = MultiMesh.TRANSFORM_3D
	var cbox := BoxMesh.new()
	cbox.size = Vector3(TILE + 0.08, 0.22, TILE + 0.08)
	mmc.mesh = cbox
	mmc.instance_count = wall_cells.size()
	for i in wall_cells.size():
		var c: Vector2i = wall_cells[i]
		mmc.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((c.x + 0.5) * TILE, 2.58, (c.y + 0.5) * TILE)))
	mm_caps.multimesh = mmc
	mm_caps.material_override = cap_mat
	add_child(mm_caps)

	# 3. 3D Braziers & Sanctuary Campfire
	var tc: Color = theme["torch"]
	var camp := Brazier3D.new()
	camp.setup(Color(1.0, 0.58, 0.22), true, true)
	camp.position = room_center_3d(start_room) + Vector3(0.0, 0.0, -1.6)
	add_child(camp)
	_braziers.append(camp)
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		var spots: Array = [
			Vector3((r.position.x + 1.0) * TILE, 0.0, (r.position.y + 1.0) * TILE),
			Vector3((r.end.x - 1.0) * TILE, 0.0, (r.position.y + 1.0) * TILE),
			Vector3((r.position.x + 1.0) * TILE, 0.0, (r.end.y - 1.0) * TILE),
			Vector3((r.end.x - 1.0) * TILE, 0.0, (r.end.y - 1.0) * TILE),
		]
		spots.shuffle()
		var n: int = 3 if i == boss_room else 2
		for k in n:
			var b := Brazier3D.new()
			b.setup(tc, i == boss_room and k == 0, false)
			b.position = spots[k]
			add_child(b)
			_braziers.append(b)


func apply_shadow_quality(mode: int) -> void:
	for b in _braziers:
		if is_instance_valid(b) and b.light != null:
			b.light.shadow_enabled = b.is_important and mode >= 2


func update_light_culling(focus_pos: Vector3) -> void:
	# Distance-cull far OmniLight3D braziers for crisp frame rates on GTX and Dell integrated GPUs
	var max_d2: float = 24.0 * 24.0
	for b in _braziers:
		if not is_instance_valid(b) or b.light == null:
			continue
		var dx: float = b.position.x - focus_pos.x
		var dz: float = b.position.z - focus_pos.z
		b.light.visible = (dx * dx + dz * dz) < max_d2


func room_center_3d(i: int) -> Vector3:
	var r: Rect2i = rooms[i]
	return Vector3((r.position.x + r.size.x * 0.5) * TILE, 0.0, (r.position.y + r.size.y * 0.5) * TILE)


func random_pos_in_room(i: int, margin: int = 1, radius: float = 0.7) -> Vector3:
	var r: Rect2i = rooms[i]
	for _k in 30:
		var p := Vector3(randf_range(r.position.x + margin, r.end.x - margin) * TILE, 0.0, randf_range(r.position.y + margin, r.end.y - margin) * TILE)
		if can_stand(p, radius):
			return p
	return room_center_3d(i)


# ---------- 3D XZ collision ----------
func can_stand(p: Vector3, r: float) -> bool:
	var x0: int = floori((p.x - r) / TILE)
	var x1: int = floori((p.x + r) / TILE)
	var y0: int = floori((p.z - r) / TILE)
	var y1: int = floori((p.z + r) / TILE)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if is_wall(tx, ty):
				var cx: float = clampf(p.x, tx * TILE, (tx + 1) * TILE)
				var cz: float = clampf(p.z, ty * TILE, (ty + 1) * TILE)
				var dx: float = cx - p.x
				var dz: float = cz - p.z
				if dx * dx + dz * dz < r * r:
					return false
	return true


func move_entity(pos: Vector3, delta: Vector3, r: float) -> Vector3:
	var flat := Vector3(delta.x, 0.0, delta.z)
	var steps: int = maxi(1, ceili(flat.length() / 0.45))
	var d: Vector3 = flat / float(steps)
	var cur := Vector3(pos.x, 0.0, pos.z)
	for _i in steps:
		var np: Vector3 = cur + d
		if can_stand(np, r):
			cur = np
			continue
		var nx := Vector3(cur.x + d.x, 0.0, cur.z)
		if can_stand(nx, r):
			cur = nx
			continue
		var nz := Vector3(cur.x, 0.0, cur.z + d.z)
		if can_stand(nz, r):
			cur = nz
			continue
		break
	return cur


func has_los(a: Vector3, b: Vector3, r: float = 0.22) -> bool:
	var a0 := Vector3(a.x, 0.0, a.z)
	var b0 := Vector3(b.x, 0.0, b.z)
	var dist: float = a0.distance_to(b0)
	var steps: int = maxi(1, ceili(dist / 0.45))
	for i in range(1, steps + 1):
		if not can_stand(a0.lerp(b0, float(i) / steps), r):
			return false
	return true


func ray_clip(from: Vector3, to: Vector3, r: float) -> Vector3:
	var a0 := Vector3(from.x, 0.0, from.z)
	var b0 := Vector3(to.x, 0.0, to.z)
	var dist: float = a0.distance_to(b0)
	var steps: int = maxi(1, ceili(dist / 0.35))
	var last: Vector3 = a0
	for i in range(1, steps + 1):
		var p: Vector3 = a0.lerp(b0, float(i) / steps)
		if not can_stand(p, r):
			break
		last = p
	return last


# ---------- pathfinding ----------
func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori(p.x / TILE), 0, W - 1), clampi(floori(p.z / TILE), 0, H - 1))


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


func find_path(from: Vector3, to: Vector3, radius: float = 0.48) -> Array:
	var a: Vector2i = world_to_cell(from)
	var b: Vector2i = world_to_cell(to)
	if is_wall(a.x, a.y):
		a = _nearest_floor_cell(a)
	if is_wall(b.x, b.y):
		b = _nearest_floor_cell(b)
	var ids = astar.get_id_path(a, b)
	var pts: Array = []
	for id in ids:
		pts.append(Vector3((id.x + 0.5) * TILE, 0.0, (id.y + 0.5) * TILE))
	if pts.size() == 0:
		return pts
	if can_stand(to, radius):
		pts[pts.size() - 1] = Vector3(to.x, 0.0, to.z)
	var out: Array = []
	var cur := Vector3(from.x, 0.0, from.z)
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
func reveal(pos: Vector3, r: int) -> void:
	var cx: int = floori(pos.x / TILE)
	var cy: int = floori(pos.z / TILE)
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
				minimap_img.set_pixel(x + MM_PAD, y + MM_PAD, Color(0.54, 0.48, 0.41, 0.86))
				minimap_dirty = true
			elif _near_floor(x, y):
				minimap_img.set_pixel(x + MM_PAD, y + MM_PAD, Color(0.24, 0.21, 0.19, 0.92))
				minimap_dirty = true


func flush_minimap() -> void:
	if minimap_dirty:
		minimap_tex.update(minimap_img)
		minimap_dirty = false
