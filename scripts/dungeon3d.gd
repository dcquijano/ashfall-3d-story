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
var treasure_room: int = -1
var layout_name: String = "Grand Labyrinth"
var shrine_rooms: Array = []
var astar: AStarGrid2D
var explored: PackedByteArray = PackedByteArray()
var minimap_img: Image
var minimap_tex: ImageTexture
var minimap_dirty: bool = false
var minimap_rev: int = 0
var _last_reveal_tile := Vector2i(-999, -999)
var floor_num: int = 1
var last_seed: int = 0
var is_duel_arena: bool = false
var theme: Dictionary = {}
var theme_idx: int = 0
var _braziers: Array = []
var walls_mesh: MultiMeshInstance3D = null
var town_gates: Array = [] # Array of {pos: Vector3, yaw: float, span: float}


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


func generate(floor_n: int, biome_override: int = -1, fixed_seed: int = -1, world_boss_arena: bool = false, duel_arena: bool = false) -> void:
	Art.ensure_loaded()
	is_duel_arena = duel_arena
	last_seed = fixed_seed if fixed_seed >= 0 else int((Time.get_ticks_usec() ^ randi()) & 0x7FFFFFFF)
	seed(last_seed)
	floor_num = floor_n
	if duel_arena:
		# Dedicated Crimson Blood-Moon Colosseum palette (index 8 = Crimson Citadel if available)
		theme_idx = 8 if Data.THEMES.size() > 8 else 0
	elif biome_override >= 0 and biome_override < Data.THEMES.size():
		theme_idx = biome_override
	elif floor_n <= Data.CAMPAIGN_THEME_COUNT:
		theme_idx = (floor_n - 1) % Data.CAMPAIGN_THEME_COUNT
	else:
		# Endless expeditions roll across all 22 Campaign + Expanded Realms!
		theme_idx = randi() % Data.THEMES.size()
	theme = Data.THEMES[theme_idx]
	for c in get_children():
		c.queue_free()
	grid.resize(W * H)
	grid.fill(0)
	rooms.clear()
	shrine_rooms.clear()
	treasure_room = -1
	_braziers.clear()
	walls_mesh = null
	town_gates.clear()
	_last_reveal_tile = Vector2i(-999, -999)
	minimap_rev += 1
	if duel_arena:
		# Dedicated Octagonal 3D Blood-Moon Gladiator Colosseum for PvP Deathmatch Duels!
		layout_name = "Blood-Moon Duel Colosseum"
		var cx_t: int = W / 2
		var cy_t: int = H / 2
		var ar := Rect2i(cx_t - 12, cy_t - 12, 24, 24)
		rooms.append(ar)
		for y in range(ar.position.y, ar.end.y):
			for x in range(ar.position.x, ar.end.x):
				var dx: int = absi(x - cx_t)
				var dy: int = absi(y - cy_t)
				# Octagonal colosseum bevel at the 4 outer corners
				if dx + dy <= 18:
					grid[y * W + x] = 1
		# 4 symmetric 2x2 tactical cover monoliths at the diagonal quadrants
		for po in [Vector2i(-6, -6), Vector2i(4, -6), Vector2i(-6, 4), Vector2i(4, 4)]:
			for py in 2:
				for px in 2:
					grid[(cy_t + po.y + py) * W + (cx_t + po.x + px)] = 0
		start_room = 0
		boss_room = 0
		shrine_rooms = []
		treasure_room = -1
		_build_astar()
		_build_3d_geometry()
		explored.resize(W * H)
		explored.fill(0)
		minimap_img = Image.create(W + MM_PAD * 2, H + MM_PAD * 2, false, Image.FORMAT_RGBA8)
		minimap_img.fill(Color(0, 0, 0, 0))
		minimap_tex = ImageTexture.create_from_image(minimap_img)
		minimap_dirty = false
		randomize()
		return
	if world_boss_arena:
		# Colossal Open World Boss Colosseum linked directly to Ashfall Sanctuary Town!
		layout_name = "World Boss Colosseum"
		var camp_r := Rect2i(4, H / 2 - 7, 18, 14)
		var arena_r := Rect2i(26, H / 2 - 12, 24, 24)
		rooms.append(camp_r); _carve_rect(camp_r)
		rooms.append(arena_r); _carve_rect(arena_r)
		_connect(0, 1)
		# Add 2 side shrine alcoves around the Colosseum
		for alc in [Rect2i(32, 4, 10, 8), Rect2i(32, H - 12, 10, 8)]:
			rooms.append(alc); _carve_rect(alc)
			_connect(1, rooms.size() - 1)
		start_room = 0
		boss_room = 1
		shrine_rooms = [2, 3]
		treasure_room = -1
		_build_astar()
		_build_3d_geometry()
		explored.resize(W * H)
		explored.fill(0)
		minimap_img = Image.create(W + MM_PAD * 2, H + MM_PAD * 2, false, Image.FORMAT_RGBA8)
		minimap_img.fill(Color(0, 0, 0, 0))
		minimap_tex = ImageTexture.create_from_image(minimap_img)
		minimap_dirty = false
		randomize()
		return
	# Roll 1 of 7 distinct procedural dungeon floor layouts every floor/expedition!
	var layout_roll: int = randi() % 7
	var layout_names: Array = [
		"Grand Labyrinth", "Crossroads Fortress", "Twin-Wing Cathedral", "Catacomb Spiral",
		"Colosseum Arena", "Sunken Ruin Citadel", "Obsidian Gauntlet",
	]
	layout_name = layout_names[layout_roll]
	if layout_roll == 1:
		var c0 := Rect2i(W / 2 - 9, H / 2 - 7, 18, 14)
		rooms.append(c0); _carve_rect(c0)
		for sr in [
			Rect2i(W / 2 - 5, 3, 10, 8),
			Rect2i(W / 2 - 5, H - 11, 10, 8),
			Rect2i(3, H / 2 - 4, 9, 8),
			Rect2i(W - 12, H / 2 - 4, 9, 8),
		]:
			if sr.position.x >= 2 and sr.position.y >= 2 and sr.end.x < W - 2 and sr.end.y < H - 2:
				var ok_c: bool = true
				for o in rooms:
					if sr.grow(2).intersects(o): ok_c = false; break
				if ok_c:
					rooms.append(sr); _carve_rect(sr)
	elif layout_roll == 2:
		var c0 := Rect2i(3, H / 2 - 7, 18, 14)
		rooms.append(c0); _carve_rect(c0)
	elif layout_roll == 4:
		# Colosseum Arena: Grand central battle ring flanked by Sanctuary Town & Boss Arena
		var c0 := Rect2i(3, 3, 18, 14)
		var mid := Rect2i(W / 2 - 8, H / 2 - 8, 16, 16)
		rooms.append(c0); _carve_rect(c0)
		rooms.append(mid); _carve_rect(mid)
	elif layout_roll == 5:
		# Sunken Ruin Citadel: 4 corner bastions around a ruined nave
		var c0 := Rect2i(3, H - 17, 18, 14)
		rooms.append(c0); _carve_rect(c0)
		for br in [Rect2i(W - 14, 3, 11, 10), Rect2i(3, 3, 10, 9), Rect2i(W - 13, H - 13, 10, 10)]:
			rooms.append(br); _carve_rect(br)
	elif layout_roll == 6:
		# Obsidian Gauntlet: Linear war-corridor of battle halls leading to Boss Sanctum
		var c0 := Rect2i(3, 3, 18, 14)
		rooms.append(c0); _carve_rect(c0)
		for gx in [25, 40]:
			var gr := Rect2i(gx, 6, 11, 10)
			rooms.append(gr); _carve_rect(gr)
		for gx2 in [38, 22, 6]:
			var gr2 := Rect2i(gx2, 34, 11, 11)
			rooms.append(gr2); _carve_rect(gr2)
	var attempts: int = 0
	var target: int = 10 + mini(floor_n, 4)
	while rooms.size() < target and attempts < 900:
		attempts += 1
		var is_camp: bool = rooms.is_empty()
		var rw: int = 18 if is_camp else randi_range(7, 12)
		var rh: int = 14 if is_camp else randi_range(6, 10)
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
	# Pick 2 distinct shrine rooms + 1 hidden Golden Treasure Vault room!
	var cands: Array = []
	for i in range(1, rooms.size()):
		if i != boss_room:
			cands.append(i)
	cands.shuffle()
	for i in mini(2, cands.size()):
		shrine_rooms.append(cands[i])
	if cands.size() >= 3:
		treasure_room = cands[2]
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
			wmat.normal_scale = 1.4
		wmat.uv1_scale = Vector3(1.4, 1.0, 1.4)
	var tint: Color = theme.get("wall_tint", Color(0.88, 0.86, 0.85))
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
	mm_walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if int(Settings.data.get("shadows", 2)) >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	walls_mesh = mm_walls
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

	# 3. Dedicated Blood-Moon Duel Colosseum vs Standard Sanctuary Town & Dungeon Braziers
	if is_duel_arena:
		_build_duel_arena_structures()
		_build_mountain_horizon()
		return
	var tc: Color = theme["torch"]
	var camp := Brazier3D.new()
	camp.setup(Color(1.0, 0.58, 0.22), true, true)
	camp.position = room_center_3d(start_room) + Vector3(0.0, 0.0, -1.6)
	add_child(camp)
	_braziers.append(camp)
	_build_town_fortifications()
	for i in range(1, rooms.size()):
		var r: Rect2i = rooms[i]
		var spots: Array = [
			Vector3((r.position.x + 1.0) * TILE, 0.0, (r.position.y + 1.0) * TILE),
			Vector3((r.end.x - 1.0) * TILE, 0.0, (r.position.y + 1.0) * TILE),
			Vector3((r.position.x + 1.0) * TILE, 0.0, (r.end.y - 1.0) * TILE),
			Vector3((r.end.x - 1.0) * TILE, 0.0, (r.end.y - 1.0) * TILE),
		]
		spots.shuffle()
		var n: int = 2 if i == boss_room else 1
		for k in n:
			var b := Brazier3D.new()
			b.setup(tc, i == boss_room and k == 0, false)
			b.position = spots[k]
			add_child(b)
			_braziers.append(b)
	_build_biome_scenery()
	_build_mountain_horizon()


func _build_duel_arena_structures() -> void:
	## Grand 3D Blood-Moon Gladiator Colosseum: glowing crimson/gold combat rings,
	## twin Challenger Pedestals & Gateways, 4 fluted tactical cover obelisks,
	## tiered stone spectator grandstands, 12 war banners, and 8 roaring braziers!
	var center: Vector3 = room_center_3d(start_room)
	var root := Node3D.new()
	root.position = center
	add_child(root)

	var stone_dark := _tmat(Color(0.14, 0.12, 0.16), 0.12, 0.86)
	var stone_mid := _tmat(Color(0.24, 0.20, 0.24), 0.10, 0.82)
	var iron_m := _tmat(Color(0.16, 0.15, 0.18), 0.82, 0.34)
	var gold_m := _tmat(Color(0.92, 0.74, 0.30), 0.86, 0.28, Color(0.95, 0.72, 0.22), 0.35)
	var crimson_glow := _tmat(Color(0.86, 0.16, 0.14), 0.18, 0.32, Color(0.95, 0.20, 0.14), 1.05)
	var gold_glow := _tmat(Color(0.88, 0.70, 0.24), 0.35, 0.30, Color(0.95, 0.72, 0.22), 0.95)
	var emerald_glow := _tmat(Color(0.20, 0.82, 0.48), 0.25, 0.30, Color(0.24, 0.88, 0.52), 0.95)
	var banner_red := _tmat(Color(0.62, 0.08, 0.10), 0.05, 0.82)
	var banner_gold := _tmat(Color(0.84, 0.64, 0.20), 0.25, 0.65)

	# 1. Inlaid Glowing Combat Rings & Crossed Arena Floor Runes
	for ring_spec in [[15.0, 48, 0.42, crimson_glow], [5.8, 32, 0.26, gold_glow]]:
		var rad: float = float(ring_spec[0])
		var segs: int = int(ring_spec[1])
		var thick: float = float(ring_spec[2])
		var rmat: Material = ring_spec[3]
		var seg_len: float = (TAU * rad / float(segs)) * 0.92
		var seg_m := BoxMesh.new()
		seg_m.size = Vector3(seg_len, 0.05, thick)
		for i in segs:
			var a: float = TAU * float(i) / float(segs)
			var mi := MeshInstance3D.new()
			mi.mesh = seg_m
			mi.material_override = rmat
			mi.position = Vector3(cos(a) * rad, 0.03, sin(a) * rad)
			mi.rotation.y = -a + PI * 0.5
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)

	# Center crossed-blades arena emblem + outer cardinal battle lines
	for rot_y in [0.0, PI * 0.5, PI * 0.25, -PI * 0.25]:
		var ln := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(11.0 if absf(rot_y) < 0.1 or absf(rot_y - PI * 0.5) < 0.1 else 7.5, 0.04, 0.22)
		ln.mesh = lb
		ln.material_override = gold_glow if absf(rot_y) < 0.1 or absf(rot_y - PI * 0.5) < 0.1 else crimson_glow
		ln.position = Vector3(0, 0.025, 0)
		ln.rotation.y = rot_y
		ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ln)
	var center_med := MeshInstance3D.new()
	var cm_cyl := CylinderMesh.new()
	cm_cyl.top_radius = 1.65
	cm_cyl.bottom_radius = 1.85
	cm_cyl.height = 0.08
	cm_cyl.radial_segments = 20
	center_med.mesh = cm_cyl
	center_med.material_override = stone_dark
	center_med.position = Vector3(0, 0.04, 0)
	center_med.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(center_med)

	# 2. West & East Challenger Starting Pedestals + Gladiator Arch Gateways
	for side_spec in [[-9.2, emerald_glow, -21.5], [9.2, crimson_glow, 21.5]]:
		var px: float = float(side_spec[0])
		var pmat: Material = side_spec[1]
		var gx: float = float(side_spec[2])
		var ped := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 1.95
		pc.bottom_radius = 2.2
		pc.height = 0.09
		pc.radial_segments = 20
		ped.mesh = pc
		ped.material_override = stone_dark
		ped.position = Vector3(px, 0.045, 0.0)
		ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ped)
		# Crisp glowing outer rim segments around the dark stone pedestal
		var rim_m := BoxMesh.new()
		rim_m.size = Vector3(0.68, 0.06, 0.18)
		for ri in 18:
			var ra: float = TAU * float(ri) / 18.0
			var rm := MeshInstance3D.new()
			rm.mesh = rim_m
			rm.material_override = pmat
			rm.position = Vector3(px + cos(ra) * 2.05, 0.06, sin(ra) * 2.05)
			rm.rotation.y = -ra + PI * 0.5
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(rm)
		# Ornate Gladiator Entry Archway on the West & East Colosseum wall
		_tbox(root, Vector3(1.6, 5.4, 1.6), stone_mid, Vector3(gx, 2.7, -3.4))
		_tbox(root, Vector3(1.6, 5.4, 1.6), stone_mid, Vector3(gx, 2.7, 3.4))
		_tbox(root, Vector3(1.9, 1.3, 8.8), stone_dark, Vector3(gx, 5.6, 0.0))
		_tbox(root, Vector3(0.4, 0.4, 7.6), pmat, Vector3(gx - signf(gx) * 0.85, 5.6, 0.0))
		# Iron portcullis grate bars
		for bz in [-2.2, -1.1, 0.0, 1.1, 2.2]:
			_tbox(root, Vector3(0.14, 4.8, 0.14), iron_m, Vector3(gx, 2.4, bz))

	# 3. Tiered Colosseum Spectator Grandstands & Battlements + 12 War Banners!
	for wall_spec in [
		[Vector3(0, 0, -25.2), 0.0, 28.0],
		[Vector3(0, 0, 25.2), PI, 28.0],
		[Vector3(-25.2, 0, 0), PI * 0.5, 28.0],
		[Vector3(25.2, 0, 0), -PI * 0.5, 28.0],
	]:
		var wp: Vector3 = wall_spec[0]
		var wyaw: float = float(wall_spec[1])
		var wlen: float = float(wall_spec[2])
		var stand := Node3D.new()
		stand.position = wp
		stand.rotation.y = wyaw
		root.add_child(stand)
		# 3 stepped stone seating tiers rising behind the arena wall
		_tbox(stand, Vector3(wlen, 1.4, 2.2), stone_mid, Vector3(0, 3.3, -1.2))
		_tbox(stand, Vector3(wlen + 2.5, 1.6, 2.4), stone_dark, Vector3(0, 4.7, -3.2))
		_tbox(stand, Vector3(wlen + 5.0, 2.2, 2.4), stone_mid, Vector3(0, 6.2, -5.2))
		# 3 tall War Banners along each Colosseum wall
		for bi in [-9.0, 0.0, 9.0]:
			_tbox(stand, Vector3(0.16, 5.2, 0.16), iron_m, Vector3(bi, 5.8, -0.2))
			_tbox(stand, Vector3(1.5, 0.16, 0.16), gold_m, Vector3(bi, 8.1, -0.1))
			_tbox(stand, Vector3(1.3, 2.8, 0.08), banner_red, Vector3(bi, 6.6, 0.0))
			_tbox(stand, Vector3(0.32, 2.4, 0.10), banner_gold, Vector3(bi, 6.6, 0.02))

	# 4. Ornate Obelisk Crowns & Gold Trim on the 4 Tactical Cover Monoliths
	for po in [Vector2(-10.0, -10.0), Vector2(10.0, -10.0), Vector2(-10.0, 10.0), Vector2(10.0, 10.0)]:
		var p3 := Vector3(po.x, 0.0, po.y)
		_tbox(root, Vector3(4.3, 0.35, 4.3), gold_m, p3 + Vector3(0, 2.75, 0))
		_tbox(root, Vector3(2.8, 1.4, 2.8), stone_dark, p3 + Vector3(0, 3.6, 0))
		_tbox(root, Vector3(1.4, 0.9, 1.4), crimson_glow, p3 + Vector3(0, 4.75, 0))

	# 5. 8 Roaring 3D Colosseum Fire Braziers symmetrically illuminating the Arena!
	for i in 8:
		var a: float = TAU * float(i) / 8.0 + PI / 8.0
		var b := Brazier3D.new()
		var bcol: Color = Color(1.0, 0.30, 0.16) if i % 2 == 0 else Color(1.0, 0.72, 0.24)
		b.setup(bcol, i < 2, false)
		b.position = center + Vector3(cos(a) * 16.2, 0.0, sin(a) * 16.2)
		add_child(b)
		_braziers.append(b)


func _mountain_h(ang: float, t: float, seed_v: float) -> float:
	# Multi-octave ridged mountain heightfield (0 near inner edge -> dramatic jagged peaks & valleys across horizon)
	var ridge1: float = 1.0 - absf(sin(ang * 5.0 + seed_v))
	var ridge2: float = 1.0 - absf(sin(ang * 11.0 - seed_v * 1.7 + t * 2.4))
	var ridge3: float = 0.5 + 0.5 * cos(ang * 19.0 + seed_v * 0.9 - t * 3.1)
	var base_profile: float = sin(clampf(t, 0.0, 1.0) * PI)
	var shoulder: float = pow(clampf(t, 0.0, 1.0), 0.72) * (1.0 - 0.35 * t)
	var h: float = (ridge1 * 22.0 + ridge2 * 13.0 + ridge3 * 6.5) * (base_profile * 0.85 + shoulder * 0.55)
	return maxf(0.0, h)


func _build_mountain_horizon() -> void:
	## Sculpted 360° realistic procedural 3D Mountain Range encircling the playable map (single GPU draw call!).
	## Vertex-colored by biome elevation strata: valleys, craggy cliff faces, and snow/moss/sandstone/magma peaks.
	var bid: String = String(theme.get("id", "crypt"))
	var cx: float = float(W) * TILE * 0.5
	var cz: float = float(H) * TILE * 0.5
	var inner_rx: float = float(W) * TILE * 0.52
	var inner_rz: float = float(H) * TILE * 0.52

	# Biome-specific realistic mountain elevation palettes: [foothill, mid_cliff, high_peak, cap]
	var c_low: Color
	var c_mid: Color
	var c_hi: Color
	var c_cap: Color
	match bid:
		"jungle":
			c_low = Color(0.08, 0.19, 0.10)
			c_mid = Color(0.14, 0.28, 0.15)
			c_hi = Color(0.24, 0.30, 0.22)
			c_cap = Color(0.46, 0.56, 0.44) # misty emerald jungle ridge peaks
		"desert":
			c_low = Color(0.38, 0.26, 0.15)
			c_mid = Color(0.56, 0.36, 0.20)
			c_hi = Color(0.74, 0.52, 0.30)
			c_cap = Color(0.86, 0.72, 0.48) # sun-baked sandstone canyon mesas & peaks
		"frost":
			c_low = Color(0.14, 0.20, 0.28)
			c_mid = Color(0.26, 0.36, 0.48)
			c_hi = Color(0.62, 0.74, 0.86)
			c_cap = Color(0.92, 0.96, 1.0) # gleaming snow-capped alpine glaciers
		"hell":
			c_low = Color(0.12, 0.08, 0.09)
			c_mid = Color(0.24, 0.12, 0.11)
			c_hi = Color(0.46, 0.16, 0.10)
			c_cap = Color(0.95, 0.38, 0.12) # volcanic obsidian peaks & magma ridges
		"catacombs":
			c_low = Color(0.10, 0.14, 0.11)
			c_mid = Color(0.18, 0.23, 0.19)
			c_hi = Color(0.30, 0.35, 0.30)
			c_cap = Color(0.48, 0.54, 0.48)
		"reef":
			c_low = Color(0.05, 0.16, 0.22)
			c_mid = Color(0.10, 0.30, 0.38)
			c_hi = Color(0.18, 0.52, 0.58)
			c_cap = Color(0.42, 0.88, 0.90) # bioluminescent abyssal coral ridges
		"void":
			c_low = Color(0.08, 0.04, 0.14)
			c_mid = Color(0.18, 0.10, 0.30)
			c_hi = Color(0.42, 0.22, 0.68)
			c_cap = Color(0.76, 0.52, 1.0) # cosmic astral crystal spires
		"crimson":
			c_low = Color(0.14, 0.05, 0.07)
			c_mid = Color(0.28, 0.08, 0.11)
			c_hi = Color(0.54, 0.14, 0.18)
			c_cap = Color(0.86, 0.26, 0.28) # blood-moon jagged gothic peaks
		"celestial":
			c_low = Color(0.38, 0.34, 0.28)
			c_mid = Color(0.58, 0.52, 0.42)
			c_hi = Color(0.84, 0.78, 0.62)
			c_cap = Color(1.0, 0.96, 0.80) # golden sunlit sky-sanctum alpine peaks
		"obsidian":
			c_low = Color(0.08, 0.06, 0.09)
			c_mid = Color(0.18, 0.11, 0.12)
			c_hi = Color(0.42, 0.18, 0.08)
			c_cap = Color(1.0, 0.54, 0.16) # charred obsidian volcanic ridges
		"witchwood":
			c_low = Color(0.05, 0.14, 0.09)
			c_mid = Color(0.10, 0.24, 0.15)
			c_hi = Color(0.18, 0.42, 0.26)
			c_cap = Color(0.36, 0.82, 0.54) # emerald misty witchwood peaks
		"clockwork":
			c_low = Color(0.18, 0.14, 0.10)
			c_mid = Color(0.36, 0.27, 0.16)
			c_hi = Color(0.62, 0.48, 0.26)
			c_cap = Color(0.92, 0.76, 0.36) # gilded bronze foundry spires
		"eclipse":
			c_low = Color(0.07, 0.05, 0.13)
			c_mid = Color(0.16, 0.12, 0.28)
			c_hi = Color(0.42, 0.32, 0.56)
			c_cap = Color(1.0, 0.84, 0.36) # onyx & golden eclipse peaks
		"forsaken_forest":
			c_low = Color(0.06, 0.14, 0.08)
			c_mid = Color(0.11, 0.23, 0.13)
			c_hi = Color(0.20, 0.30, 0.20)
			c_cap = Color(0.46, 0.56, 0.48) # misty blackened pine ridges
		"frozen_highlands":
			c_low = Color(0.14, 0.22, 0.34)
			c_mid = Color(0.32, 0.46, 0.64)
			c_hi = Color(0.68, 0.80, 0.94)
			c_cap = Color(0.95, 0.98, 1.0) # soaring snow peaks
		"forgotten_sands":
			c_low = Color(0.38, 0.27, 0.15)
			c_mid = Color(0.62, 0.47, 0.27)
			c_hi = Color(0.84, 0.68, 0.40)
			c_cap = Color(0.96, 0.84, 0.58) # windswept sunscorch dunes
		"ashen_badlands":
			c_low = Color(0.10, 0.08, 0.08)
			c_mid = Color(0.22, 0.14, 0.12)
			c_hi = Color(0.48, 0.22, 0.12)
			c_cap = Color(1.0, 0.48, 0.14) # smoldering volcanic ash craters
		"rotting_marshlands":
			c_low = Color(0.06, 0.12, 0.07)
			c_mid = Color(0.14, 0.22, 0.12)
			c_hi = Color(0.24, 0.36, 0.18)
			c_cap = Color(0.46, 0.64, 0.32) # plague mire hills
		"crimson_kingdom":
			c_low = Color(0.16, 0.05, 0.07)
			c_mid = Color(0.32, 0.10, 0.13)
			c_hi = Color(0.56, 0.18, 0.20)
			c_cap = Color(0.88, 0.36, 0.34) # blood-lit gothic crags
		"shattered_void":
			c_low = Color(0.05, 0.04, 0.12)
			c_mid = Color(0.16, 0.10, 0.32)
			c_hi = Color(0.42, 0.22, 0.70)
			c_cap = Color(0.76, 0.52, 1.0) # fractured astral peaks
		"drowned_coast":
			c_low = Color(0.06, 0.16, 0.20)
			c_mid = Color(0.14, 0.28, 0.34)
			c_hi = Color(0.28, 0.44, 0.48)
			c_cap = Color(0.62, 0.78, 0.82) # storm-battered coastal sea cliffs
		_:
			c_low = Color(0.13, 0.14, 0.18)
			c_mid = Color(0.24, 0.25, 0.31)
			c_hi = Color(0.42, 0.44, 0.52)
			c_cap = Color(0.76, 0.80, 0.88) # gothic alpine snow-dusted granite range

	var segs_a: int = 96
	var rings_r: int = 10
	var seed_v: float = float(floor_num) * 1.37 + float(theme_idx) * 2.13
	var pts: Array = []
	var cols: Array = []

	for ri in range(rings_r + 1):
		var t: float = float(ri) / float(rings_r)
		var ring_pts: Array = []
		var ring_cols: Array = []
		var spread: float = 78.0 * pow(t, 1.12)
		for ai in range(segs_a + 1):
			var ang: float = TAU * float(ai) / float(segs_a)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			# Wrap around rectangular dungeon footprint smoothly using superellipse distance
			var rect_r: float = 1.0 / maxf(absf(ca) / inner_rx, absf(sa) / inner_rz)
			var rad: float = rect_r - 3.5 + spread
			var px: float = cx + ca * rad
			var pz: float = cz + sa * rad
			var py: float = -0.25 if ri == 0 else _mountain_h(ang, t, seed_v)
			if ri == 1:
				py = minf(py, 5.5) + 1.8 # rugged rocky cliff rim just outside outer wall
			elif ri == rings_r:
				py = maxf(4.0, py * 0.55)
			ring_pts.append(Vector3(px, py, pz))
			var col: Color
			if py < 6.0:
				col = c_low.lerp(c_mid, clampf(py / 6.0, 0.0, 1.0))
			elif py < 18.0:
				col = c_mid.lerp(c_hi, clampf((py - 6.0) / 12.0, 0.0, 1.0))
			else:
				col = c_hi.lerp(c_cap, clampf((py - 18.0) / 14.0, 0.0, 1.0))
			ring_cols.append(col)
		pts.append(ring_pts)
		cols.append(ring_cols)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in rings_r:
		for ai in segs_a:
			var p00: Vector3 = pts[ri][ai]
			var p10: Vector3 = pts[ri + 1][ai]
			var p11: Vector3 = pts[ri + 1][ai + 1]
			var p01: Vector3 = pts[ri][ai + 1]
			var c00: Color = cols[ri][ai]
			var c10: Color = cols[ri + 1][ai]
			var c11: Color = cols[ri + 1][ai + 1]
			var c01: Color = cols[ri][ai + 1]
			st.set_color(c00); st.add_vertex(p00)
			st.set_color(c10); st.add_vertex(p10)
			st.set_color(c11); st.add_vertex(p11)
			st.set_color(c00); st.add_vertex(p00)
			st.set_color(c11); st.add_vertex(p11)
			st.set_color(c01); st.add_vertex(p01)
	st.generate_normals()

	var mmat := StandardMaterial3D.new()
	mmat.vertex_color_use_as_albedo = true
	mmat.roughness = 0.88 if bid != "frost" else 0.52
	mmat.metallic = 0.05
	mmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if bid == "hell":
		mmat.emission_enabled = true
		mmat.emission = Color(0.45, 0.12, 0.04)
		mmat.emission_energy_multiplier = 0.35

	var m_mi := MeshInstance3D.new()
	m_mi.mesh = st.commit()
	m_mi.material_override = mmat
	m_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m_mi)


func _build_biome_scenery() -> void:
	## Populates dungeon rooms (excluding Room 0 Town) with authentic 3D biome landmarks:
	## Jungle Canopy Trees & Moss Monoliths, Desert Obelisks & Date Palms, Frostpeak Ice Crystals,
	## Hellfire Molten Spires, Catacomb Roots, and Crypt Gothic Columns.
	var bid: String = String(theme.get("id", "crypt"))
	var sc_root := Node3D.new()
	add_child(sc_root)

	# Optional external GLB/glTF biome environment scene hook (if artist drops res://assets/models/biomes/<id>.glb)
	var bdef: BiomeDef = Biomes.get_by_id(bid)
	if bdef != null and bdef.terrain_asset_path != "" and ResourceLoader.exists(bdef.terrain_asset_path):
		var ext_res = load(bdef.terrain_asset_path)
		if ext_res is PackedScene:
			var ext_inst: Node = ext_res.instantiate()
			sc_root.add_child(ext_inst)

	var water_m := _tmat(Color(0.10, 0.36, 0.46, 0.82), 0.18, 0.12, Color(0.08, 0.28, 0.38), 0.35)
	water_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var marsh_bog_m := _tmat(Color(0.16, 0.34, 0.14, 0.84), 0.08, 0.22, Color(0.22, 0.56, 0.16), 0.45)
	marsh_bog_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var snow_m := _tmat(Color(0.88, 0.94, 1.0), 0.04, 0.72)
	var red_st := _tmat(Color(0.36, 0.14, 0.16), 0.12, 0.82)
	var void_gl := _tmat(Color(0.68, 0.38, 1.0), 0.24, 0.22, Color(0.72, 0.40, 1.0), 2.1)

	var bark_m := _tmat(Color(0.24, 0.16, 0.10), 0.04, 0.92)
	var leaf_m := _tmat(Color(0.11, 0.36, 0.14), 0.04, 0.82)
	var leaf_hi := _tmat(Color(0.18, 0.48, 0.18), 0.04, 0.78)
	var sand_m := _tmat(Color(0.76, 0.60, 0.34), 0.06, 0.84)
	var gold_m := _tmat(Color(0.92, 0.74, 0.28), 0.86, 0.28)
	var ice_m := _tmat(Color(0.45, 0.84, 1.0, 0.88), 0.22, 0.14, Color(0.28, 0.76, 1.0), 1.45)
	ice_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var lava_m := _tmat(Color(0.18, 0.12, 0.12), 0.18, 0.86, Color(1.0, 0.32, 0.08), 1.35)
	var moss_st := _tmat(Color(0.24, 0.34, 0.24), 0.06, 0.88)
	var crypt_st := _tmat(Color(0.28, 0.28, 0.33), 0.08, 0.86)

	var _cyl_s := func(rt: float, rb: float, h: float, segs: int = 8) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = rt; c.bottom_radius = rb; c.height = h; c.radial_segments = segs
		return c
	var _sph_s := func(r: float) -> SphereMesh:
		var s := SphereMesh.new()
		s.radius = r; s.height = r * 2.0; s.radial_segments = 10; s.rings = 5
		return s

	for i in range(1, rooms.size()):
		var r: Rect2i = rooms[i]
		# Place 2-3 biome landmarks near room edges (clear of center combat space & doors)
		var anchors: Array = [
			Vector3((r.position.x + 1.3) * TILE, 0.0, (r.position.y + r.size.y * 0.5) * TILE),
			Vector3((r.end.x - 1.3) * TILE, 0.0, (r.position.y + r.size.y * 0.5) * TILE),
			Vector3((r.position.x + r.size.x * 0.5) * TILE, 0.0, (r.position.y + 1.3) * TILE),
		]
		anchors.shuffle()
		var cnt: int = 2 if i != boss_room else 3
		for k in mini(cnt, anchors.size()):
			var pos: Vector3 = anchors[k]
			if not can_stand(pos, 0.8):
				continue
			var prop := Node3D.new()
			prop.position = pos
			prop.rotation.y = randf() * TAU
			sc_root.add_child(prop)
			match bid:
				"jungle":
					if k % 2 == 0:
						# Ancient Jungle Banyan Tree with layered emerald foliage canopy
						var trunk := MeshInstance3D.new()
						trunk.mesh = _cyl_s.call(0.24, 0.42, 3.6, 8)
						trunk.position.y = 1.8
						trunk.material_override = bark_m
						trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(trunk)
						for ci in [[Vector3(0, 3.8, 0), 1.55, leaf_m], [Vector3(0.7, 3.3, 0.4), 1.05, leaf_hi], [Vector3(-0.65, 3.4, -0.35), 1.1, leaf_m]]:
							var cr := MeshInstance3D.new()
							cr.mesh = _sph_s.call(float(ci[1]))
							cr.scale = Vector3(1.15, 0.58, 1.15)
							cr.position = ci[0]
							cr.material_override = ci[2]
							cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
							prop.add_child(cr)
					else:
						# Moss-covered Mayan temple ruin pillar + fern tuft
						_tbox(prop, Vector3(0.85, 2.2, 0.85), moss_st, Vector3(0, 1.1, 0))
						_tbox(prop, Vector3(1.05, 0.24, 1.05), moss_st, Vector3(0, 2.25, 0))
						var fern := MeshInstance3D.new()
						fern.mesh = _sph_s.call(0.62)
						fern.scale = Vector3(1.2, 0.42, 1.2)
						fern.position = Vector3(0, 2.48, 0)
						fern.material_override = leaf_hi
						fern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(fern)
				"desert":
					if k % 2 == 0:
						# Golden Sandstone Pharaoh Obelisk with gilded pyramid cap
						var ob := MeshInstance3D.new()
						ob.mesh = _cyl_s.call(0.26, 0.52, 3.4, 4)
						ob.position.y = 1.7
						ob.material_override = sand_m
						ob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(ob)
						var cap := MeshInstance3D.new()
						cap.mesh = _cyl_s.call(0.01, 0.28, 0.65, 4)
						cap.position.y = 3.72
						cap.material_override = gold_m
						cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(cap)
					else:
						# Desert Oasis Date Palm with curved trunk & fanning palm fronds
						var ptk := MeshInstance3D.new()
						ptk.mesh = _cyl_s.call(0.16, 0.26, 3.5, 7)
						ptk.position = Vector3(0, 1.72, 0)
						ptk.rotation.z = 0.14
						ptk.material_override = bark_m
						ptk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(ptk)
						for fi in 6:
							var fa: float = TAU * float(fi) / 6.0
							_tbox(prop, Vector3(0.32, 0.08, 1.55), leaf_hi, Vector3(-0.24 + sin(fa) * 0.72, 3.35, cos(fa) * 0.72), Vector3(0.38, fa, 0))
				"frost":
					# Faceted Glacial Ice Crystal Spire Cluster
					for sp_i in [[Vector3(0, 1.5, 0), 0.36, 3.0, Vector3(0.08, 0, 0.06)], [Vector3(0.36, 0.95, 0.18), 0.22, 1.9, Vector3(-0.22, 0.4, -0.24)], [Vector3(-0.32, 0.85, -0.22), 0.2, 1.7, Vector3(0.24, -0.5, 0.2)]]:
						var cr := MeshInstance3D.new()
						cr.mesh = _cyl_s.call(0.02, float(sp_i[1]), float(sp_i[2]), 6)
						cr.position = sp_i[0]
						cr.rotation = sp_i[3]
						cr.material_override = ice_m
						cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(cr)
				"hell":
					# Jagged Molten Obsidian Lava Spire
					var ls := MeshInstance3D.new()
					ls.mesh = _cyl_s.call(0.04, 0.48, 3.1, 6)
					ls.position.y = 1.55
					ls.material_override = lava_m
					ls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(ls)
				"reef":
					# Bioluminescent Abyssal Coral Spire + Pearl Temple Column!
					var coral_m := _tmat(Color(0.18, 0.86, 0.84), 0.14, 0.28, Color(0.16, 0.78, 0.82), 1.3)
					var pearl_m := _tmat(Color(0.68, 0.82, 0.86), 0.25, 0.36)
					var rcol := MeshInstance3D.new()
					rcol.mesh = _cyl_s.call(0.28, 0.36, 2.8, 8)
					rcol.position.y = 1.4; rcol.material_override = pearl_m; rcol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(rcol)
					for ci in [[Vector3(0.38, 1.0, 0.16), 0.14, 1.9, Vector3(0.18, 0, -0.25)], [Vector3(-0.34, 0.85, -0.18), 0.12, 1.6, Vector3(-0.2, 0, 0.26)]]:
						var co := MeshInstance3D.new()
						co.mesh = _cyl_s.call(0.03, float(ci[1]), float(ci[2]), 6)
						co.position = ci[0]; co.rotation = ci[3]; co.material_override = coral_m; co.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(co)
				"void":
					# Floating Obsidian Astral Monolith + Glowing Amethyst Star Ring!
					var obs_m := _tmat(Color(0.12, 0.08, 0.18), 0.65, 0.26)
					var amet_m := _tmat(Color(0.76, 0.38, 1.0), 0.2, 0.14, Color(0.74, 0.34, 1.0), 2.1)
					var mon := MeshInstance3D.new()
					mon.mesh = _cyl_s.call(0.18, 0.42, 3.2, 4)
					mon.position.y = 1.9; mon.material_override = obs_m; mon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(mon)
					var vr := MeshInstance3D.new()
					var vt := TorusMesh.new(); vt.inner_radius = 0.56; vt.outer_radius = 0.68
					vr.mesh = vt; vr.position.y = 2.4; vr.rotation = Vector3(0.45, 0.3, 0.2); vr.material_override = amet_m; vr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(vr)
				"crimson":
					# Gothic Crimson Blood-Marble Pillar + Scarlet Banner + Glowing Ruby Chalice!
					var cm_st := _tmat(Color(0.24, 0.12, 0.14), 0.14, 0.72)
					var rub_m := _tmat(Color(0.95, 0.14, 0.18), 0.22, 0.16, Color(0.95, 0.12, 0.16), 2.0)
					_tbox(prop, Vector3(0.92, 2.8, 0.92), cm_st, Vector3(0, 1.4, 0))
					_tbox(prop, Vector3(0.54, 1.65, 0.08), _tmat(Color(0.68, 0.08, 0.10), 0.06, 0.8), Vector3(0, 1.55, 0.50))
					var ch := MeshInstance3D.new()
					ch.mesh = _sph_s.call(0.28); ch.position.y = 3.05; ch.material_override = rub_m; ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(ch)
				"celestial":
					# Gilded Heavenly Marble Colonnade + Radiant Floating Golden Sun-Ring!
					var marb_m := _tmat(Color(0.84, 0.80, 0.72), 0.12, 0.42)
					var sun_m := _tmat(Color(1.0, 0.88, 0.42), 0.5, 0.18, Color(1.0, 0.84, 0.34), 1.9)
					_tbox(prop, Vector3(1.02, 0.26, 1.02), gold_m, Vector3(0, 0.13, 0))
					var cc := MeshInstance3D.new()
					cc.mesh = _cyl_s.call(0.32, 0.36, 3.2, 10); cc.position.y = 1.72; cc.material_override = marb_m; cc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(cc)
					var sr_m := MeshInstance3D.new()
					var st_t := TorusMesh.new(); st_t.inner_radius = 0.48; st_t.outer_radius = 0.60
					sr_m.mesh = st_t; sr_m.position.y = 3.72; sr_m.rotation = Vector3(PI * 0.5, 0, 0); sr_m.material_override = sun_m; sr_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(sr_m)
				"obsidian":
					# Volcanic Obsidian Spire with Glowing Amber Magma Core
					var obs_m := _tmat(Color(0.12, 0.10, 0.14), 0.45, 0.32)
					var mag_m := _tmat(Color(1.0, 0.45, 0.12), 0.2, 0.2, Color(1.0, 0.42, 0.10), 2.1)
					var sp_o := MeshInstance3D.new()
					sp_o.mesh = _cyl_s.call(0.14, 0.52, 3.3, 6); sp_o.position.y = 1.65; sp_o.material_override = obs_m; sp_o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(sp_o)
					var core_o := MeshInstance3D.new()
					core_o.mesh = _sph_s.call(0.24); core_o.position.y = 3.45; core_o.material_override = mag_m; core_o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(core_o)
				"witchwood":
					# Bioluminescent Bog Totem & Glowing Emerald Mushroom Cluster
					var bog_m := _tmat(Color(0.18, 0.26, 0.18), 0.06, 0.88)
					var em_m := _tmat(Color(0.28, 0.96, 0.60), 0.15, 0.25, Color(0.28, 0.96, 0.60), 1.8)
					var trk := MeshInstance3D.new()
					trk.mesh = _cyl_s.call(0.22, 0.36, 2.8, 7); trk.position.y = 1.4; trk.material_override = bog_m; trk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(trk)
					var cap_w := MeshInstance3D.new()
					cap_w.mesh = _sph_s.call(0.62); cap_w.scale = Vector3(1.0, 0.42, 1.0); cap_w.position.y = 2.85; cap_w.material_override = em_m; cap_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(cap_w)
				"clockwork":
					# Brass Gear Pylon & Rotating Bronze Wheel Monolith
					var brs_m := _tmat(Color(0.74, 0.56, 0.24), 0.88, 0.28)
					var c_gl := _tmat(Color(0.38, 0.90, 1.0), 0.3, 0.2, Color(0.38, 0.90, 1.0), 1.8)
					_tbox(prop, Vector3(0.95, 2.6, 0.95), brs_m, Vector3(0, 1.3, 0))
					var gr_m := MeshInstance3D.new()
					var gt_t := TorusMesh.new(); gt_t.inner_radius = 0.45; gt_t.outer_radius = 0.68
					gr_m.mesh = gt_t; gr_m.position.y = 2.95; gr_m.material_override = brs_m; gr_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(gr_m)
					var orb_c := MeshInstance3D.new()
					orb_c.mesh = _sph_s.call(0.22); orb_c.position.y = 2.95; orb_c.material_override = c_gl; orb_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(orb_c)
				"eclipse":
					# Onyx Eclipse Obelisk & Floating Solar-Void Halo
					var onx_m := _tmat(Color(0.10, 0.08, 0.16), 0.65, 0.24)
					var ecl_m := _tmat(Color(1.0, 0.82, 0.28), 0.4, 0.2, Color(1.0, 0.80, 0.26), 2.1)
					_tbox(prop, Vector3(0.82, 3.3, 0.82), onx_m, Vector3(0, 1.65, 0))
					var er_m := MeshInstance3D.new()
					var et_t := TorusMesh.new(); et_t.inner_radius = 0.52; et_t.outer_radius = 0.64
					er_m.mesh = et_t; er_m.position.y = 3.65; er_m.rotation = Vector3(PI * 0.5, 0, 0); er_m.material_override = ecl_m; er_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(er_m)
				"forsaken_forest":
					# Layered Dark Pine Tree, Mossy Stone Arch Bridge & Forest River Pool
					if k % 2 == 0:
						var tr_m := MeshInstance3D.new()
						tr_m.mesh = _cyl_s.call(0.18, 0.28, 3.6, 8); tr_m.position.y = 1.8; tr_m.material_override = bark_m; tr_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(tr_m)
						for ti in 3:
							var cn := MeshInstance3D.new()
							cn.mesh = _cyl_s.call(0.05, 1.45 - ti * 0.34, 1.35, 8)
							cn.position.y = 2.4 + ti * 0.95; cn.material_override = leaf_m if ti < 2 else leaf_hi; cn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
							prop.add_child(cn)
					else:
						# Moss-draped ruined stone arch + forest stream pool
						_tbox(prop, Vector3(0.55, 2.4, 0.55), moss_st, Vector3(-0.95, 1.2, 0))
						_tbox(prop, Vector3(0.55, 2.4, 0.55), moss_st, Vector3(0.95, 1.2, 0))
						_tbox(prop, Vector3(2.5, 0.42, 0.62), moss_st, Vector3(0, 2.45, 0))
						_tbox(prop, Vector3(2.4, 0.06, 1.6), water_m, Vector3(0, 0.04, 0))
				"frozen_highlands":
					# Snow-Capped Highland Pine, Frozen Waterfall Cliff & Watchtower Ruin
					if k % 2 == 0:
						_tbox(prop, Vector3(1.4, 3.4, 1.1), crypt_st, Vector3(0, 1.7, 0))
						_tbox(prop, Vector3(1.5, 0.35, 1.2), snow_m, Vector3(0, 3.45, 0))
						# Frozen cascade waterfall sheet + ice basin
						_tbox(prop, Vector3(0.75, 3.1, 0.24), ice_m, Vector3(0, 1.55, 0.62))
						_tbox(prop, Vector3(1.8, 0.08, 1.4), ice_m, Vector3(0, 0.05, 1.1))
					else:
						var ftr := MeshInstance3D.new()
						ftr.mesh = _cyl_s.call(0.16, 0.24, 3.2, 8); ftr.position.y = 1.6; ftr.material_override = bark_m; ftr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(ftr)
						for fi in 3:
							var fc := MeshInstance3D.new()
							fc.mesh = _cyl_s.call(0.05, 1.3 - fi * 0.28, 1.2, 8)
							fc.position.y = 2.1 + fi * 0.85; fc.material_override = snow_m if fi == 2 else leaf_m; fc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
							prop.add_child(fc)
				"forgotten_sands":
					# Desert Aqueduct Ruins, Sandstone Cave Arch & Oasis Spring
					if k % 2 == 0:
						_tbox(prop, Vector3(0.65, 2.8, 0.65), sand_m, Vector3(-1.05, 1.4, 0))
						_tbox(prop, Vector3(0.65, 2.8, 0.65), sand_m, Vector3(1.05, 1.4, 0))
						_tbox(prop, Vector3(2.8, 0.48, 0.72), sand_m, Vector3(0, 2.85, 0))
						_tbox(prop, Vector3(1.9, 0.06, 1.5), water_m, Vector3(0, 0.04, 0))
					else:
						_tbox(prop, Vector3(1.1, 2.6, 1.1), sand_m, Vector3(0, 1.3, 0))
						_tbox(prop, Vector3(0.6, 1.3, 0.6), gold_m, Vector3(0, 3.0, 0))
				"ashen_badlands":
					# Jagged Basalt Spires, Smoldering Magma Fissure & Awakened Cursed Shrine Monolith
					if k % 2 == 0:
						var sp_a := MeshInstance3D.new()
						sp_a.mesh = _cyl_s.call(0.14, 0.72, 3.8, 6); sp_a.position.y = 1.9; sp_a.material_override = lava_m; sp_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(sp_a)
						_tbox(prop, Vector3(2.2, 0.08, 0.55), _tmat(Color(1.0, 0.36, 0.08), 0.1, 0.4, Color(1.0, 0.38, 0.08), 2.4), Vector3(0, 0.05, 0.85))
					else:
						_tbox(prop, Vector3(1.3, 0.42, 1.3), crypt_st, Vector3(0, 0.21, 0))
						_tbox(prop, Vector3(0.68, 2.9, 0.68), lava_m, Vector3(0, 1.75, 0))
						var ashr := MeshInstance3D.new()
						var at_t := TorusMesh.new(); at_t.inner_radius = 0.55; at_t.outer_radius = 0.68
						ashr.mesh = at_t; ashr.position.y = 3.4; ashr.rotation = Vector3(PI * 0.5, 0, 0); ashr.material_override = _tmat(Color(1.0, 0.42, 0.12), 0.2, 0.3, Color(1.0, 0.40, 0.10), 2.5); ashr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(ashr)
				"rotting_marshlands":
					# Gnarled Cypress Tree, Murky Bog Pool & Rotted Wooden Stilt Walkway
					if k % 2 == 0:
						var cy := MeshInstance3D.new()
						cy.mesh = _cyl_s.call(0.22, 0.52, 3.2, 7); cy.position.y = 1.6; cy.material_override = bark_m; cy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(cy)
						var cn2 := MeshInstance3D.new()
						cn2.mesh = _sph_s.call(1.25); cn2.position.y = 3.2; cn2.scale = Vector3(1.2, 0.65, 1.2); cn2.material_override = moss_st; cn2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(cn2)
						_tbox(prop, Vector3(2.4, 0.06, 2.0), marsh_bog_m, Vector3(0, 0.04, 0))
					else:
						_tbox(prop, Vector3(2.5, 0.14, 1.1), bark_m, Vector3(0, 0.38, 0))
						for pi in [-1.0, 1.0]:
							_tbox(prop, Vector3(0.18, 0.55, 0.18), bark_m, Vector3(pi * 1.0, 0.22, -0.4))
							_tbox(prop, Vector3(0.18, 0.55, 0.18), bark_m, Vector3(pi * 1.0, 0.22, 0.4))
						_tbox(prop, Vector3(2.8, 0.05, 1.7), marsh_bog_m, Vector3(0, 0.04, 0))
				"crimson_kingdom":
					# Gothic Redstone Castle Keep Arch, Battlements & Scarlet Banner
					_tbox(prop, Vector3(0.62, 3.2, 0.62), red_st, Vector3(-1.0, 1.6, 0))
					_tbox(prop, Vector3(0.62, 3.2, 0.62), red_st, Vector3(1.0, 1.6, 0))
					_tbox(prop, Vector3(2.7, 0.52, 0.68), red_st, Vector3(0, 3.25, 0))
					_tbox(prop, Vector3(0.45, 1.85, 0.08), _tmat(Color(0.76, 0.10, 0.14), 0.05, 0.85, Color(0.85, 0.14, 0.16), 0.75), Vector3(0, 2.1, 0.38))
				"shattered_void":
					# Floating Obsidian Monolith, Fractured Star-Arch & Cosmic Rift Core
					_tbox(prop, Vector3(0.85, 2.4, 0.85), _tmat(Color(0.10, 0.08, 0.18), 0.6, 0.3), Vector3(0, 1.85, 0), Vector3(0.12, 0.4, -0.1))
					var vr := MeshInstance3D.new()
					var vt := TorusMesh.new(); vt.inner_radius = 0.65; vt.outer_radius = 0.78
					vr.mesh = vt; vr.position.y = 2.4; vr.rotation = Vector3(PI * 0.5, 0.3, 0); vr.material_override = void_gl; vr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					prop.add_child(vr)
				"drowned_coast":
					# Ruined Coastal Lighthouse Tower, Shipwreck Hull Ribs & Tidal Pool
					if k % 2 == 0:
						var lh := MeshInstance3D.new()
						lh.mesh = _cyl_s.call(0.58, 0.82, 4.0, 10); lh.position.y = 2.0; lh.material_override = crypt_st; lh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(lh)
						var lb := MeshInstance3D.new()
						lb.mesh = _sph_s.call(0.36); lb.position.y = 4.25; lb.material_override = _tmat(Color(0.35, 0.92, 0.90), 0.1, 0.2, Color(0.32, 0.90, 0.88), 2.4); lb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(lb)
					else:
						# Shattered galleon ribs emerging from shallow tide pool
						_tbox(prop, Vector3(2.6, 0.06, 1.8), water_m, Vector3(0, 0.04, 0))
						for ri_k in 4:
							_tbox(prop, Vector3(0.18, 1.65, 0.22), bark_m, Vector3(-0.9 + ri_k * 0.6, 0.78, -0.55), Vector3(0.28, 0, 0.14))
							_tbox(prop, Vector3(0.18, 1.55, 0.22), bark_m, Vector3(-0.9 + ri_k * 0.6, 0.72, 0.55), Vector3(-0.28, 0, -0.14))
				_:
					# Gothic Broken Ruin Column + Ancient Stone Warrior Statue / Fallen War Banner!
					if k == 0 and i % 2 == 0:
						# Carved Ancient Stone Statue Pedestal
						_tbox(prop, Vector3(1.05, 0.45, 1.05), crypt_st, Vector3(0, 0.22, 0))
						_tbox(prop, Vector3(0.76, 1.15, 0.76), moss_st if bid == "catacombs" else crypt_st, Vector3(0, 1.02, 0))
						var st_b := MeshInstance3D.new()
						st_b.mesh = _cyl_s.call(0.28, 0.34, 1.25, 8)
						st_b.position.y = 2.22; st_b.material_override = crypt_st; st_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(st_b)
						var st_h := MeshInstance3D.new()
						st_h.mesh = _sph_s.call(0.24)
						st_h.position.y = 3.05; st_h.material_override = crypt_st; st_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(st_h)
					else:
						var col := MeshInstance3D.new()
						col.mesh = _cyl_s.call(0.32, 0.36, randf_range(1.6, 2.7), 8)
						col.position.y = 1.1
						col.material_override = moss_st if bid == "catacombs" else crypt_st
						col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						prop.add_child(col)
						_tbox(prop, Vector3(0.9, 0.22, 0.9), moss_st if bid == "catacombs" else crypt_st, Vector3(0, 0.11, 0))
			# Apply LOD visibility range culling on decorative biome scenery meshes for high FPS across RTX/GTX/Intel laptops
			for ch in prop.get_children():
				if ch is GeometryInstance3D:
					(ch as GeometryInstance3D).visibility_range_end = 44.0
					(ch as GeometryInstance3D).visibility_range_end_margin = 6.0


func _tmat(c: Color, met: float = 0.08, rough: float = 0.84, em: Color = Color.BLACK, eme: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = met
	m.roughness = rough
	if eme > 0.0:
		m.emission_enabled = true
		m.emission = em
		m.emission_energy_multiplier = eme
	return m


func _tbox(parent: Node3D, sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, cast_sh: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_town_fortifications() -> void:
	## Transforms Room 0 into the Walled Sanctuary Town of Ashfall:
	## 4 Corner Stone Watchtowers, Crenelated Curtain Walls, Archway City Gates with Portcullis, & Central Plaza.
	if rooms.is_empty():
		return
	var r: Rect2i = rooms[start_room]
	var town := Node3D.new()
	add_child(town)

	var stone_m := _tmat(Color(0.32, 0.30, 0.34), 0.08, 0.86)
	var stone_dark := _tmat(Color(0.20, 0.19, 0.23), 0.10, 0.88)
	var iron_m := _tmat(Color(0.16, 0.16, 0.19), 0.85, 0.36)
	var banner_m := _tmat(Color(0.68, 0.12, 0.14), 0.06, 0.80)
	var gold_m := _tmat(Color(0.82, 0.66, 0.28), 0.84, 0.30)
	var slit_m := _tmat(Color(1.0, 0.72, 0.28), 0.05, 0.2, Color(1.0, 0.65, 0.22), 1.2)
	var plaza_m := _tmat(Color(0.24, 0.22, 0.26), 0.12, 0.75)

	# 1. Central Carved-Stone Plaza Trim Ring (hollow so PBR cobblestones shine right through!)
	var center: Vector3 = room_center_3d(start_room)
	var ring_mi := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 4.35
	rt.outer_radius = 4.72
	ring_mi.mesh = rt
	ring_mi.position = Vector3(center.x, 0.04, center.z)
	ring_mi.scale = Vector3(1.0, 0.16, 1.0)
	ring_mi.material_override = plaza_m
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.add_child(ring_mi)

	# 1b. Radial Carved Flagstone Walkways + Warm Medieval Town Lamp Posts around the Sanctuary Plaza!
	var flag_m := _tmat(Color(0.28, 0.26, 0.30), 0.08, 0.84)
	var wood_m := _tmat(Color(0.24, 0.15, 0.09), 0.05, 0.88)
	var lamp_g := _tmat(Color(1.0, 0.80, 0.34), 0.05, 0.16, Color(1.0, 0.72, 0.22), 1.75)
	for ri_a in 8:
		var ang: float = TAU * float(ri_a) / 8.0
		for st_k in range(1, 5):
			var dist_s: float = 4.9 + float(st_k) * 1.15
			var sp := Vector3(center.x + cos(ang) * dist_s, 0.015, center.z + sin(ang) * dist_s)
			_tbox(town, Vector3(0.92, 0.03, 0.68), flag_m, sp, Vector3(0, -ang + randf_range(-0.08, 0.08), 0))
		if ri_a % 2 == 1:
			# Wrought-iron Sanctuary Lamp Post at diagonal plaza corners
			var lp := Vector3(center.x + cos(ang) * 5.2, 0.0, center.z + sin(ang) * 5.2)
			_tbox(town, Vector3(0.26, 0.28, 0.26), stone_dark, lp + Vector3(0, 0.14, 0))
			_tbox(town, Vector3(0.10, 2.65, 0.10), iron_m, lp + Vector3(0, 1.45, 0))
			_tbox(town, Vector3(0.46, 0.07, 0.07), iron_m, lp + Vector3(-cos(ang) * 0.20, 2.70, -sin(ang) * 0.20), Vector3(0, -ang, 0))
			_tbox(town, Vector3(0.20, 0.28, 0.20), lamp_g, lp + Vector3(-cos(ang) * 0.36, 2.52, -sin(ang) * 0.36))
	# Rustic supply barrels & timber market cart parked near town outskirts
	for bi_c in [[Vector3(center.x - 10.2, 0, center.z + 5.8), 0.35], [Vector3(center.x + 10.2, 0, center.z + 5.8), -0.42]]:
		var cp: Vector3 = bi_c[0]
		if can_stand(cp, 0.6):
			_tbox(town, Vector3(1.15, 0.42, 0.68), wood_m, cp + Vector3(0, 0.38, 0), Vector3(0, float(bi_c[1]), 0))
			_tbox(town, Vector3(0.36, 0.36, 0.36), stone_m, cp + Vector3(0.18, 0.72, 0), Vector3(0, 0.2, 0))

	# 2. Four Towering 3D Stone Watchtowers on the Corners of Ashfall Town
	var corners: Array = [
		[Vector3((r.position.x + 0.35) * TILE, 0.0, (r.position.y + 0.35) * TILE), 0.78],
		[Vector3((r.end.x - 0.35) * TILE, 0.0, (r.position.y + 0.35) * TILE), -0.78],
		[Vector3((r.position.x + 0.35) * TILE, 0.0, (r.end.y - 0.35) * TILE), 2.35],
		[Vector3((r.end.x - 0.35) * TILE, 0.0, (r.end.y - 0.35) * TILE), -2.35],
	]
	for cf in corners:
		var tw := Node3D.new()
		tw.position = cf[0]
		tw.rotation.y = float(cf[1])
		town.add_child(tw)
		# Octagonal stone keep shaft
		var shaft := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.45; cy.bottom_radius = 1.72; cy.height = 5.2; cy.radial_segments = 8
		shaft.mesh = cy; shaft.position = Vector3(0, 2.6, 0); shaft.material_override = stone_m
		tw.add_child(shaft)
		# Flared corbeled parapet crown
		var crown := MeshInstance3D.new()
		var cy2 := CylinderMesh.new()
		cy2.top_radius = 1.82; cy2.bottom_radius = 1.48; cy2.height = 0.7; cy2.radial_segments = 8
		crown.mesh = cy2; crown.position = Vector3(0, 5.45, 0); crown.material_override = stone_dark
		tw.add_child(crown)
		# 8 Stone Crenelated Merlons around Watchtower parapet
		for mi in 8:
			var a: float = TAU * mi / 8.0
			_tbox(tw, Vector3(0.55, 0.58, 0.36), stone_m, Vector3(sin(a) * 1.62, 6.02, cos(a) * 1.62), Vector3(0, a, 0))
		# Glowing arrow-slit windows + hanging Crimson Ashfall Banner facing town center
		_tbox(tw, Vector3(0.22, 0.72, 0.14), slit_m, Vector3(0, 3.6, 1.52))
		_tbox(tw, Vector3(0.76, 1.85, 0.1), banner_m, Vector3(0, 2.1, 1.66))
		_tbox(tw, Vector3(0.84, 0.12, 0.14), gold_m, Vector3(0, 3.04, 1.68))
		# Watchtower Beacon Flame on top (light disabled on high tower top to keep <= 8 OpenGL lights for zero stutter)
		var tb := Brazier3D.new()
		tb.setup(Color(1.0, 0.58, 0.2), false, false)
		tb.position = Vector3(0, 5.65, 0)
		if tb.light != null:
			tb.light.visible = false
		tw.add_child(tb)

	# 3. Crenelated Curtain Wall Merlons & Stone City Gate Archways along Town Perimeter
	# North & South perimeter walls
	for y_wall in [r.position.y - 1, r.end.y]:
		var gate_runs: Array = []
		var cur_start: int = -1
		for x in range(r.position.x, r.end.x):
			if is_wall(x, y_wall):
				if cur_start >= 0:
					gate_runs.append([cur_start, x - 1])
					cur_start = -1
				if x % 2 == 0:
					_tbox(town, Vector3(0.85, 0.65, 0.75), stone_m, Vector3((x + 0.5) * TILE, 2.95, (y_wall + 0.5) * TILE))
			else:
				if cur_start < 0:
					cur_start = x
		if cur_start >= 0:
			gate_runs.append([cur_start, r.end.x - 1])
		for gr in gate_runs:
			var gx: float = ((float(gr[0]) + float(gr[1]) + 1.0) * 0.5) * TILE
			var gw: float = float(gr[1] - gr[0] + 1) * TILE
			var gz: float = (y_wall + 0.5) * TILE
			_build_city_gate(town, Vector3(gx, 0.0, gz), gw, 0.0, stone_m, stone_dark, iron_m, banner_m)

	# West & East perimeter walls
	for x_wall in [r.position.x - 1, r.end.x]:
		var gate_runs2: Array = []
		var cur_s2: int = -1
		for y in range(r.position.y, r.end.y):
			if is_wall(x_wall, y):
				if cur_s2 >= 0:
					gate_runs2.append([cur_s2, y - 1])
					cur_s2 = -1
				if y % 2 == 0:
					_tbox(town, Vector3(0.75, 0.65, 0.85), stone_m, Vector3((x_wall + 0.5) * TILE, 2.95, (y + 0.5) * TILE))
			else:
				if cur_s2 < 0:
					cur_s2 = y
		if cur_s2 >= 0:
			gate_runs2.append([cur_s2, r.end.y - 1])
		for gr2 in gate_runs2:
			var gz2: float = ((float(gr2[0]) + float(gr2[1]) + 1.0) * 0.5) * TILE
			var gw2: float = float(gr2[1] - gr2[0] + 1) * TILE
			var gx2: float = (x_wall + 0.5) * TILE
			_build_city_gate(town, Vector3(gx2, 0.0, gz2), gw2, PI * 0.5, stone_m, stone_dark, iron_m, banner_m)


func _build_city_gate(parent: Node3D, pos: Vector3, span: float, yaw: float, stone_m: Material, dark_m: Material, iron_m: Material, ban_m: Material) -> void:
	town_gates.append({"pos": pos, "yaw": yaw, "span": span})
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var half: float = span * 0.5 + 0.45
	for side in [-1.0, 1.0]:
		_tbox(g, Vector3(0.95, 4.1, 1.4), stone_m, Vector3(side * half, 2.05, 0))
		_tbox(g, Vector3(1.15, 0.35, 1.6), dark_m, Vector3(side * half, 4.2, 0))
		_tbox(g, Vector3(0.5, 1.2, 0.08), ban_m, Vector3(side * half, 2.6, 0.74))
	# Overhead stone archway lintel + raised iron portcullis teeth
	_tbox(g, Vector3(span + 1.8, 0.78, 1.35), dark_m, Vector3(0, 3.65, 0))
	_tbox(g, Vector3(span + 0.6, 0.25, 0.22), iron_m, Vector3(0, 3.18, 0))
	var spikes: int = maxi(4, int(span * 1.4))
	for si in spikes:
		var sx: float = -span * 0.44 + (span * 0.88) * float(si) / float(maxi(1, spikes - 1))
		_tbox(g, Vector3(0.08, 0.52, 0.08), iron_m, Vector3(sx, 2.92, 0))


func apply_shadow_quality(mode: int) -> void:
	for b in _braziers:
		if is_instance_valid(b) and b.light != null:
			b.light.shadow_enabled = b.is_important and mode >= 2
	if walls_mesh != null and is_instance_valid(walls_mesh):
		walls_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mode >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update_light_culling(focus_pos: Vector3) -> void:
	# Distance-cull BOTH OmniLight3D and flame shader quads on far braziers, scaled by lighting_quality!
	var lq: int = int(Settings.data.get("lighting_quality", 2))
	var max_d: float = 17.5 if lq >= 2 else (13.5 if lq == 1 else 10.5)
	var max_vis: float = 25.0 if lq >= 2 else (20.0 if lq == 1 else 16.0)
	var max_d2: float = max_d * max_d
	var max_vis2: float = max_vis * max_vis
	for b in _braziers:
		if not is_instance_valid(b):
			continue
		var dx: float = b.position.x - focus_pos.x
		var dz: float = b.position.z - focus_pos.z
		var d2: float = dx * dx + dz * dz
		b.visible = d2 < max_vis2
		if b.light != null:
			b.light.visible = d2 < max_d2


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
	var cur := Vector2i(cx, cy)
	if cur == _last_reveal_tile and r <= 6:
		return
	_last_reveal_tile = cur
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


func reveal_all() -> void:
	for y in H:
		for x in W:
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
	flush_minimap()


func flush_minimap() -> void:
	if minimap_dirty:
		minimap_tex.update(minimap_img)
		minimap_dirty = false
		minimap_rev += 1
