class_name Rig3D
extends Node3D
## Articulated 3D dark-fantasy humanoid & creature rig with real procedural animations:
## walking/running stride with knee bend, billowing cape, raised-staff spell casting,
## melee weapon cleave swings, overhead slams, 360-degree spins, dodge rolls,
## enemy windup coils, hit recoil, and glowing weapon tips.

var hips: Node3D
var torso: Node3D
var head_pivot: Node3D
var cape_pivot: Node3D
var wing_l: Node3D
var wing_r: Node3D
var arm_l: Node3D
var forearm_l: Node3D
var arm_r: Node3D
var forearm_r: Node3D
var weapon_tip: Node3D
var leg_l: Node3D
var shin_l: Node3D
var leg_r: Node3D
var shin_r: Node3D
var mount_root: Node3D
var _mount_legs: Array = []
var _mount_wings: Array = []
var _mount_tail: Node3D
var _mount_head: Node3D
var _pet_legs: Array = []
var _pet_wings: Array = []
var _pet_tail: Node3D
var _pet_fly: bool = false
var _is_mounted: bool = false

static var _pbr_ready: bool = false
static var _pbr_tex: Dictionary = {}
static var _pbr_norm: Dictionary = {}
static var _feather_mesh: ArrayMesh = null
static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}

var _cast_shadows: bool = true
var _meshes: Array = []
var _base_mats: Array = []
var _flash_mat: StandardMaterial3D
var _cur_flash: bool = false
var _anim_t: float = 0.0
var _recoil: float = 0.0
var _spin_angle: float = 0.0
var _kind: String = "sorcerer"
var _accent: Color = Color(0.3, 0.6, 1.0)


static func _hash2(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


static func _make_normal_from_h(h: PackedFloat32Array, sz: int, strength: float) -> ImageTexture:
	var nimg := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	for y in sz:
		var ym: int = (y + sz - 1) % sz
		var yp: int = (y + 1) % sz
		for x in sz:
			var xm: int = (x + sz - 1) % sz
			var xp: int = (x + 1) % sz
			var gx: float = (h[y * sz + xp] - h[y * sz + xm]) * strength
			var gy: float = (h[yp * sz + x] - h[ym * sz + x]) * strength
			var inv: float = 1.0 / sqrt(gx * gx + gy * gy + 1.0)
			nimg.set_pixel(x, y, Color((-gx * inv) * 0.5 + 0.5, (-gy * inv) * 0.5 + 0.5, (inv) * 0.5 + 0.5))
	return ImageTexture.create_from_image(nimg)


static func _ensure_pbr_tex() -> void:
	if _pbr_ready:
		return
	_pbr_ready = true
	var sz: int = 96
	for kind in ["metal", "cloth", "wood", "skin"]:
		var img := Image.create(sz, sz, false, Image.FORMAT_RGB8)
		var hf := PackedFloat32Array()
		hf.resize(sz * sz)
		for y in sz:
			for x in sz:
				var u: float = float(x) / float(sz)
				var v: float = float(y) / float(sz)
				var n1: float = _hash2(x, y, 7)
				var n2: float = _hash2(x >> 2, y >> 2, 19)
				var val: float = 0.85
				match kind:
					"metal":
						# Hammered dark-fantasy steel with brushed scratches & subtle forge dimples
						var brush: float = _hash2(x >> 3, y, 31) * 0.14
						var dimple: float = sin(u * TAU * 4.0) * cos(v * TAU * 4.0) * 0.08
						var seam: float = -0.22 if (y == 0 or y == sz / 2) else 0.0
						val = clampf(0.84 + brush + dimple + (n1 - 0.5) * 0.1 + seam, 0.35, 1.0)
					"cloth":
						# Woven medieval linen/leather twill weave
						var weave: float = 0.12 if (((x + y) / 2) % 2 == 0) else -0.08
						var thread: float = sin(u * TAU * 16.0) * 0.05 + cos(v * TAU * 16.0) * 0.05
						val = clampf(0.82 + weave + thread + (n2 - 0.5) * 0.14, 0.45, 1.0)
					"wood":
						# Aged oak grain with dark longitudinal fibers & knots
						var grain: float = sin(u * TAU * 7.0 + sin(v * TAU * 2.0) * 1.4) * 0.18
						val = clampf(0.76 + grain + (n1 - 0.5) * 0.12, 0.38, 1.0)
					"skin":
						# Subtle warm organic human skin pore variation
						val = clampf(0.94 + (n2 - 0.5) * 0.07 + (n1 - 0.5) * 0.04, 0.82, 1.0)
				hf[y * sz + x] = val
				img.set_pixel(x, y, Color(val, val, val))
		_pbr_tex[kind] = ImageTexture.create_from_image(img)
		var nstr: float = 3.2 if kind == "metal" else (2.6 if kind in ["cloth", "wood"] else 0.9)
		_pbr_norm[kind] = _make_normal_from_h(hf, sz, nstr)

	# Build sculpted curved 3D tapered feather plume mesh once for realistic Angel Wings!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 8
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var w0: float = sin(pow(t0, 0.65) * PI) * 0.115
		var w1: float = sin(pow(t1, 0.65) * PI) * 0.115
		var z0: float = -sin(t0 * PI) * 0.08
		var z1: float = -sin(t1 * PI) * 0.08
		var y0: float = -t0 * t0 * 0.16
		var y1: float = -t1 * t1 * 0.16
		var a0 := Vector3(t0, y0 + w0, z0)
		var b0 := Vector3(t0, y0 - w0, z0 + 0.015)
		var a1 := Vector3(t1, y1 + w1, z1)
		var b1 := Vector3(t1, y1 - w1, z1 + 0.015)
		st.add_vertex(a0); st.add_vertex(a1); st.add_vertex(b1)
		st.add_vertex(a0); st.add_vertex(b1); st.add_vertex(b0)
	st.generate_normals()
	_feather_mesh = st.commit()


func _mat(col: Color, metallic: float = 0.15, rough: float = 0.62, emit: Color = Color.BLACK, emit_e: float = 0.0, pbr_kind: String = "", cull_off: bool = false) -> StandardMaterial3D:
	_ensure_pbr_tex()
	var pk: String = pbr_kind
	if pk == "" and emit_e <= 0.1:
		if metallic >= 0.42:
			pk = "metal"
		elif rough >= 0.85:
			pk = "cloth"
	var key: String = "%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%s_%d" % [
		int(roundf(col.r * 255.0)), int(roundf(col.g * 255.0)), int(roundf(col.b * 255.0)), int(roundf(col.a * 255.0)),
		int(roundf(metallic * 100.0)), int(roundf(rough * 100.0)),
		int(roundf(emit.r * 255.0)), int(roundf(emit.g * 255.0)), int(roundf(emit.b * 255.0)), int(roundf(emit_e * 100.0)),
		pk, 1 if cull_off else 0,
	]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = rough
	if pk != "" and _pbr_tex.has(pk):
		m.albedo_texture = _pbr_tex[pk]
		m.normal_enabled = true
		m.normal_texture = _pbr_norm[pk]
		m.normal_scale = 0.95 if pk == "metal" else (0.75 if pk in ["cloth", "wood"] else 0.35)
		m.uv1_scale = Vector3(1.6, 1.6, 1.6) if pk != "wood" else Vector3(1.8, 1.0, 1.8)
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	if cull_off:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m


func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	var do_sh: bool = cast_sh and _cast_shadows
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if do_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_meshes.append(mi)
	_base_mats.append(mat)
	return mi


func _cap(r: float, h: float) -> CapsuleMesh:
	var k: String = "cap_%d_%d" % [int(roundf(r * 1000.0)), int(roundf(h * 1000.0))]
	if _mesh_cache.has(k):
		return _mesh_cache[k]
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 5
	_mesh_cache[k] = m
	return m


func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var k: String = "cyl_%d_%d_%d" % [int(roundf(rt * 1000.0)), int(roundf(rb * 1000.0)), int(roundf(h * 1000.0))]
	if _mesh_cache.has(k):
		return _mesh_cache[k]
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = 12
	_mesh_cache[k] = m
	return m


func _sph(r: float) -> SphereMesh:
	var k: String = "sph_%d" % int(roundf(r * 1000.0))
	if _mesh_cache.has(k):
		return _mesh_cache[k]
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	_mesh_cache[k] = m
	return m


func _box(sz: Vector3) -> BoxMesh:
	var k: String = "box_%d_%d_%d" % [int(roundf(sz.x * 1000.0)), int(roundf(sz.y * 1000.0)), int(roundf(sz.z * 1000.0))]
	if _mesh_cache.has(k):
		return _mesh_cache[k]
	var m := BoxMesh.new()
	m.size = sz
	_mesh_cache[k] = m
	return m


func _weapon_root(parent: Node3D, grip: Vector3, rot_e: Vector3) -> Node3D:
	## Creates a local weapon space anchored directly in the character's hand so shafts,
	## guards, blades, and hammer/axe heads stay 100% connected along local +Y/-Y at any pose.
	var wr := Node3D.new()
	wr.position = grip
	wr.rotation = rot_e
	parent.add_child(wr)
	return wr


func build_hero(cls_id: String, appearance: Dictionary = {}) -> void:
	for c in get_children():
		c.queue_free()
	_meshes.clear()
	_base_mats.clear()
	wing_l = null
	wing_r = null
	_cur_flash = false
	_kind = cls_id
	var cls: Dictionary = Data.CLASSES[cls_id]
	var app: Dictionary = HeroCustom.sanitize(appearance, cls_id)

	var body_def: Dictionary = HeroCustom.BODY_TYPES[int(app["body_type"])]
	var mus_def: Dictionary = HeroCustom.MUSCLES[int(app["muscle"])]
	var h_scale: float = float(HeroCustom.HEIGHTS[int(app["height"])]["scale"])
	var skin: Color = HeroCustom.SKINS[int(app["skin"])]["col"]
	var cost: Dictionary = HeroCustom.COSTUMES[int(app["costume"])]
	var dye: Dictionary = HeroCustom.DYES[int(app["dye"])]

	var col: Color = cls["color"] if (cost["armor"] as Color).a < 0.05 else cost["armor"]
	var trim_c: Color = cost["trim"]
	var glow_c: Color = cls["res_color"] if (cost["glow"] as Color).a < 0.05 else cost["glow"]
	var cloak_c: Color = col.darkened(0.55) if (cost["cloak"] as Color).a < 0.05 else cost["cloak"]
	if (dye["tint"] as Color).a > 0.05:
		col = dye["tint"]
		cloak_c = col.darkened(0.42)
	if (dye["trim"] as Color).a > 0.05:
		trim_c = dye["trim"]

	_accent = glow_c
	var bare_arms: bool = (cls_id in ["barbarian", "spiritborn", "monk"]) and String(cost["id"]) in ["default", "wildheart", "frostborne"]
	_init_skeleton(col, skin, glow_c, h_scale, bool(body_def["slender"]), float(body_def["w"]), trim_c, cloak_c, true, bare_arms)

	# Apply physical Muscle / Bulk proportions to torso, arms & legs
	var mt: float = float(mus_def["torso"])
	var ml: float = float(mus_def["limb"])
	torso.scale = Vector3(mt, 1.0 + (mt - 1.0) * 0.22, mt)
	arm_l.scale = Vector3(ml, 1.0, ml)
	arm_r.scale = Vector3(ml, 1.0, ml)
	leg_l.scale = Vector3(1.0 + (ml - 1.0) * 0.65, 1.0, 1.0 + (ml - 1.0) * 0.65)
	leg_r.scale = Vector3(1.0 + (ml - 1.0) * 0.65, 1.0, 1.0 + (ml - 1.0) * 0.65)

	# Realistic sculpted 3D human face (nose, jawline, ears, eyebrows, realistic sclera/iris eyes & mouth)
	var hcol: Color = HeroCustom.HAIR_COLORS[int(app["hair_color"])]["col"]
	var eg: Dictionary = HeroCustom.EYE_GLOWS[int(app["eye_glow"])]
	var eye_c: Color = eg["col"] if (eg["col"] as Color).a > 0.05 else Color(0.26, 0.44, 0.62)
	var eye_e: float = float(eg["energy"]) * 0.65 if (eg["col"] as Color).a > 0.05 else 0.0
	_add_human_face(skin, hcol, eye_c, eye_e)

	# Custom Hair & Beard (always visible beneath open-face helms & circlets!)
	var show_helm: bool = bool(app["show_helm"])
	if not show_helm or String(cost["id"]) in ["archangel", "royal_noble", "wildheart", "frostborne"]:
		_build_hair(int(app["hair_style"]), hcol)
	_build_beard(int(app["beard"]), hcol)

	# Costume silhouette details + hand-anchored class weapons
	_apply_costume_details(String(cost["id"]), col, trim_c, glow_c, show_helm)
	_decorate_hero(cls_id, col, glow_c, show_helm and String(cost["id"]) == "default")


func set_mount(mount_id: String) -> void:
	## Attaches or removes a sculpted, animated 3D rideable Mount directly beneath the Hero!
	if mount_root != null and is_instance_valid(mount_root):
		mount_root.queue_free()
		mount_root = null
	_mount_legs.clear()
	_mount_wings.clear()
	_mount_tail = null
	_mount_head = null
	_is_mounted = false
	if mount_id == "" or not Data.MOUNTS.has(mount_id):
		return
	var md: Dictionary = Data.MOUNTS[mount_id]
	_is_mounted = true
	mount_root = _build_mount_node(md)
	add_child(mount_root)


func build_standalone_mount(mount_id: String, sc: float = 1.0) -> void:
	## Builds a standalone 3D Mount (used for Quartermaster Torin's Royal Stables display!).
	for c in get_children():
		c.queue_free()
	_meshes.clear(); _base_mats.clear()
	_mount_legs.clear(); _mount_wings.clear(); _mount_tail = null; _mount_head = null
	scale = Vector3.ONE * sc
	var md: Dictionary = Data.MOUNTS.get(mount_id, Data.MOUNTS["warhorse"])
	mount_root = _build_mount_node(md)
	add_child(mount_root)


func _build_mount_node(md: Dictionary) -> Node3D:
	var root := Node3D.new()
	var shape: String = String(md.get("shape", "horse"))
	var coat_c: Color = md["coat"]
	var mane_c: Color = md["mane"]
	var arm_c: Color = md["armor"]
	var glow_c: Color = md["glow"]
	var is_glow_mane: bool = (mane_c.r > 0.85 and mane_c.g < 0.55)
	var m_coat := _mat(coat_c, 0.08, 0.74, Color.BLACK, 0.0, "cloth")
	var m_mane := _mat(mane_c, 0.06, 0.78, mane_c if is_glow_mane else Color.BLACK, 1.5 if is_glow_mane else 0.0, "cloth")
	var m_arm := _mat(arm_c, 0.84, 0.28, Color.BLACK, 0.0, "metal")
	var m_leather := _mat(Color(0.24, 0.14, 0.09), 0.12, 0.76, Color.BLACK, 0.0, "cloth")
	var m_hoof := _mat(Color(0.10, 0.09, 0.10), 0.25, 0.55)
	var m_eye := _mat(glow_c, 0.1, 0.2, glow_c, 1.8)
	var bh: float = 0.88 if shape in ["wolf", "panther"] else 1.08
	var blen: float = 1.65 if shape in ["wolf", "panther"] else 1.78
	var brad: float = 0.34 if shape == "panther" else (0.38 if shape == "wolf" else 0.42)
	# Muscular barrel torso (chest + flank)
	_add_part(root, _cap(brad, blen), m_coat, Vector3(0, bh, 0.0), Vector3(PI * 0.5, 0, 0), Vector3(0.95, 1.0, 1.05))
	_add_part(root, _sph(brad * 1.04), m_coat, Vector3(0, bh + 0.04, 0.52), Vector3.ZERO, Vector3(0.94, 0.96, 1.05))
	_add_part(root, _sph(brad * 0.98), m_coat, Vector3(0, bh + 0.02, -0.52), Vector3.ZERO, Vector3(0.94, 0.96, 1.02))
	# Armored barding chest plate + saddle + stirrups
	_add_part(root, _box(Vector3(brad * 1.78, 0.14, 0.68)), m_leather, Vector3(0, bh + brad * 0.92, -0.02))
	_add_part(root, _box(Vector3(brad * 1.4, 0.22, 0.16)), m_arm, Vector3(0, bh + brad * 1.06, -0.34))
	_add_part(root, _box(Vector3(brad * 1.35, 0.18, 0.14)), m_arm, Vector3(0, bh + brad * 1.02, 0.30))
	_add_part(root, _cyl(brad * 0.96, brad * 0.84, 0.56), m_arm, Vector3(0, bh + 0.02, 0.68), Vector3(PI * 0.5, 0, 0), Vector3(0.96, 1.0, 0.96))
	# Neck + Sculpted Head + Ears + Mane
	_mount_head = Node3D.new()
	_mount_head.position = Vector3(0, bh + 0.14, 0.72)
	root.add_child(_mount_head)
	if shape in ["wolf", "panther"]:
		_add_part(_mount_head, _cyl(0.20, 0.30, 0.56), m_coat, Vector3(0, 0.14, 0.16), Vector3(0.88, 0, 0))
		_add_part(_mount_head, _sph(0.24), m_coat, Vector3(0, 0.26, 0.44), Vector3.ZERO, Vector3(0.92, 0.86, 1.12))
		_add_part(_mount_head, _cyl(0.09, 0.15, 0.34), m_coat, Vector3(0, 0.20, 0.68), Vector3(PI * 0.5, 0, 0))
		for sd in [-1.0, 1.0]:
			_add_part(_mount_head, _cyl(0.015, 0.07, 0.18), m_mane, Vector3(sd * 0.14, 0.46, 0.36), Vector3(-0.15, 0, -sd * 0.24))
			_add_part(_mount_head, _sph(0.036), m_eye, Vector3(sd * 0.14, 0.31, 0.57), Vector3.ZERO, Vector3.ONE, false)
		if shape == "wolf":
			_add_part(_mount_head, _sph(0.32), m_mane, Vector3(0, 0.08, 0.08), Vector3.ZERO, Vector3(1.05, 0.92, 0.88))
	else:
		# Majestic Warhorse / Nightmare / Celestial Pegasus neck & armored chanfron head
		_add_part(_mount_head, _cyl(0.16, 0.28, 0.78), m_coat, Vector3(0, 0.32, 0.18), Vector3(0.42, 0, 0))
		_add_part(_mount_head, _box(Vector3(0.08, 0.72, 0.18)), m_mane, Vector3(0, 0.38, 0.02), Vector3(0.42, 0, 0))
		_add_part(_mount_head, _box(Vector3(0.26, 0.26, 0.44)), m_coat, Vector3(0, 0.64, 0.48), Vector3(0.35, 0, 0))
		_add_part(_mount_head, _cyl(0.09, 0.13, 0.34), m_coat, Vector3(0, 0.54, 0.74), Vector3(1.18, 0, 0))
		_add_part(_mount_head, _box(Vector3(0.14, 0.08, 0.46)), m_arm, Vector3(0, 0.72, 0.56), Vector3(0.42, 0, 0))
		for sd in [-1.0, 1.0]:
			_add_part(_mount_head, _cyl(0.012, 0.045, 0.18), m_coat, Vector3(sd * 0.10, 0.84, 0.36), Vector3(-0.1, 0, -sd * 0.16))
			_add_part(_mount_head, _sph(0.032), m_eye, Vector3(sd * 0.13, 0.68, 0.58), Vector3.ZERO, Vector3.ONE, false)
	# Animated Tail
	_mount_tail = Node3D.new()
	_mount_tail.position = Vector3(0, bh + 0.08, -0.86)
	root.add_child(_mount_tail)
	_add_part(_mount_tail, _cyl(0.05, 0.12, 0.78), m_mane, Vector3(0, -0.32, -0.18), Vector3(-0.48, 0, 0))
	# 4 Articulated Galloping Legs + Armored Greaves + Hooves/Paws
	var leg_offsets: Array = [
		Vector3(-0.26, bh - 0.14, 0.56), Vector3(0.26, bh - 0.14, 0.56),
		Vector3(-0.26, bh - 0.14, -0.56), Vector3(0.26, bh - 0.14, -0.56),
	]
	var leg_h: float = bh - 0.14
	for lo in leg_offsets:
		var lp := Node3D.new()
		lp.position = lo
		root.add_child(lp)
		_add_part(lp, _cap(0.105, leg_h * 0.58), m_coat, Vector3(0, -leg_h * 0.25, 0))
		_add_part(lp, _cyl(0.082, 0.068, leg_h * 0.54), m_arm if shape != "panther" else m_coat, Vector3(0, -leg_h * 0.68, 0))
		_add_part(lp, _cyl(0.082, 0.095, 0.12), m_hoof, Vector3(0, -leg_h + 0.06, 0.02))
		_mount_legs.append(lp)
	# Celestial Pegasus feathered 3D wings!
	if shape == "pegasus":
		_ensure_pbr_tex()
		var mw := _mat(Color(0.98, 0.95, 0.86), 0.16, 0.36, glow_c, 0.55, "cloth", true)
		for sd in [-1.0, 1.0]:
			var wp := Node3D.new()
			wp.position = Vector3(sd * 0.34, bh + 0.26, 0.18)
			root.add_child(wp)
			for f in 6:
				var u: float = float(f) / 5.0
				var flen: float = lerpf(0.75, 1.25, sin(u * PI * 0.8 + 0.15))
				_add_part(wp, _feather_mesh, mw, Vector3(sd * lerpf(0.18, 0.95, u), 0.18 + sin(u * PI) * 0.18, -0.08 - u * 0.32), Vector3(0.1, -sd * (0.2 + u * 0.25), sd * lerpf(-0.6, -0.1, u)), Vector3(sd * flen, 1.15, 1.0), false)
			_mount_wings.append(wp)
	return root


func build_pet(pet_id: String) -> void:
	## Builds a sculpted, animated 3D Pet Companion (Hound, Fox, Owl, Raven, Panther Cub, Scarab, Imp, Wyrmling)!
	for c in get_children():
		c.queue_free()
	_meshes.clear(); _base_mats.clear()
	_pet_legs.clear(); _pet_wings.clear(); _pet_tail = null
	var pd: Dictionary = Data.PETS.get(pet_id, Data.PETS["hound"])
	var shape: String = String(pd.get("shape", "quad"))
	_pet_fly = bool(pd.get("fly", false))
	var col: Color = pd["col"]
	var acc: Color = pd["accent"]
	var glow: Color = pd["glow"]
	var m_body := _mat(col, 0.18 if shape == "scarab" else 0.08, 0.35 if shape == "scarab" else 0.76, Color.BLACK, 0.0, "metal" if shape == "scarab" else "cloth")
	var m_acc := _mat(acc, 0.65 if shape == "scarab" else 0.15, 0.42, glow if shape in ["imp", "dragon"] else Color.BLACK, 0.45 if shape in ["imp", "dragon"] else 0.0)
	var m_eye := _mat(glow, 0.1, 0.15, glow, 2.4)
	var root := Node3D.new()
	root.position = Vector3(0, 1.25 if _pet_fly else 0.44, 0)
	add_child(root)
	hips = root
	match shape:
		"quad":
			_add_part(root, _cap(0.19, 0.62), m_body, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
			_add_part(root, _sph(0.17), m_body, Vector3(0, 0.14, 0.36))
			_add_part(root, _cyl(0.06, 0.10, 0.22), m_acc, Vector3(0, 0.10, 0.52), Vector3(PI * 0.5, 0, 0))
			for sd in [-1.0, 1.0]:
				_add_part(root, _cyl(0.015, 0.05, 0.15), m_acc, Vector3(sd * 0.10, 0.30, 0.32), Vector3(0, 0, -sd * 0.2))
				_add_part(root, _sph(0.028), m_eye, Vector3(sd * 0.085, 0.18, 0.49), Vector3.ZERO, Vector3.ONE, false)
			_pet_tail = Node3D.new(); _pet_tail.position = Vector3(0, 0.06, -0.34); root.add_child(_pet_tail)
			_add_part(_pet_tail, _cyl(0.035, 0.07, 0.36), m_acc, Vector3(0, 0.08, -0.14), Vector3(0.65, 0, 0))
			for lo in [Vector3(-0.12, -0.06, 0.22), Vector3(0.12, -0.06, 0.22), Vector3(-0.12, -0.06, -0.22), Vector3(0.12, -0.06, -0.22)]:
				var lp := Node3D.new(); lp.position = lo; root.add_child(lp)
				_add_part(lp, _cap(0.052, 0.34), m_body, Vector3(0, -0.16, 0))
				_pet_legs.append(lp)
		"bird":
			_add_part(root, _sph(0.20), m_body, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.08, 1.25))
			_add_part(root, _sph(0.14), m_body, Vector3(0, 0.22, 0.14))
			_add_part(root, _cyl(0.01, 0.055, 0.14), m_acc, Vector3(0, 0.20, 0.28), Vector3(PI * 0.5, 0, 0))
			for sd in [-1.0, 1.0]:
				_add_part(root, _sph(0.028), m_eye, Vector3(sd * 0.07, 0.25, 0.24), Vector3.ZERO, Vector3.ONE, false)
				var wp := Node3D.new(); wp.position = Vector3(sd * 0.16, 0.06, 0.0); root.add_child(wp)
				_add_part(wp, _box(Vector3(0.46, 0.04, 0.26)), m_acc, Vector3(sd * 0.22, 0, -0.04))
				_pet_wings.append(wp)
			_pet_tail = Node3D.new(); _pet_tail.position = Vector3(0, -0.02, -0.24); root.add_child(_pet_tail)
			_add_part(_pet_tail, _box(Vector3(0.18, 0.04, 0.24)), m_acc, Vector3(0, -0.02, -0.10), Vector3(-0.2, 0, 0))
		"scarab":
			_add_part(root, _sph(0.24), m_body, Vector3.ZERO, Vector3.ZERO, Vector3(1.05, 0.68, 1.32))
			_add_part(root, _sph(0.12), m_acc, Vector3(0, 0.06, 0.26))
			_add_part(root, _sph(0.09), m_eye, Vector3(0, 0.12, 0.0), Vector3.ZERO, Vector3(0.9, 0.5, 1.1), false)
			for sd in [-1.0, 1.0]:
				var wp := Node3D.new(); wp.position = Vector3(sd * 0.16, 0.08, 0.0); root.add_child(wp)
				_add_part(wp, _box(Vector3(0.36, 0.025, 0.18)), m_eye, Vector3(sd * 0.18, 0.04, -0.04), Vector3(0, 0, sd * 0.22), Vector3.ONE, false)
				_pet_wings.append(wp)
		_:
			# Imp Familiar or Mini Ember Wyrmling Dragon!
			_add_part(root, _cap(0.18, 0.52), m_body, Vector3.ZERO, Vector3(0.45 if shape == "dragon" else 0.15, 0, 0))
			_add_part(root, _sph(0.16), m_body, Vector3(0, 0.24, 0.22))
			if shape == "dragon":
				_add_part(root, _cyl(0.06, 0.11, 0.26), m_body, Vector3(0, 0.22, 0.40), Vector3(PI * 0.5, 0, 0))
			for sd in [-1.0, 1.0]:
				_add_part(root, _cyl(0.012, 0.045, 0.22), m_acc, Vector3(sd * 0.11, 0.38, 0.16), Vector3(-0.25, 0, -sd * 0.35))
				_add_part(root, _sph(0.032), m_eye, Vector3(sd * 0.075, 0.28, 0.34), Vector3.ZERO, Vector3.ONE, false)
				var wp := Node3D.new(); wp.position = Vector3(sd * 0.16, 0.12, -0.04); root.add_child(wp)
				_add_part(wp, _box(Vector3(0.56, 0.04, 0.30)), m_acc, Vector3(sd * 0.28, 0.04, -0.05), Vector3(0.1, -sd * 0.2, 0))
				_pet_wings.append(wp)
			_pet_tail = Node3D.new(); _pet_tail.position = Vector3(0, -0.10, -0.22); root.add_child(_pet_tail)
			_add_part(_pet_tail, _cyl(0.02, 0.065, 0.48), m_acc, Vector3(0, -0.06, -0.20), Vector3(1.15, 0, 0))


func animate_pet(delta: float, moving: bool) -> void:
	_anim_t += delta * (1.7 if moving else 1.0)
	if hips != null:
		if _pet_fly:
			hips.position.y = 1.28 + sin(_anim_t * 4.2) * 0.14
		else:
			hips.position.y = 0.44 + (absf(sin(_anim_t * 10.5)) * 0.08 if moving else sin(_anim_t * 2.5) * 0.015)
	for wi in _pet_wings.size():
		var sd: float = -1.0 if wi == 0 else 1.0
		(_pet_wings[wi] as Node3D).rotation.z = sd * sin(_anim_t * 11.0) * 0.58
	for li in _pet_legs.size():
		var ph: float = _anim_t * 10.5 + (PI if (li == 1 or li == 2) else 0.0)
		(_pet_legs[li] as Node3D).rotation.x = sin(ph) * (0.78 if moving else 0.0)
	if _pet_tail != null:
		_pet_tail.rotation.y = sin(_anim_t * 5.2) * 0.32


func animate_standalone_mount(delta: float) -> void:
	_anim_t += delta
	if _mount_head != null:
		_mount_head.rotation.x = sin(_anim_t * 1.4) * 0.07
		_mount_head.rotation.y = sin(_anim_t * 0.7) * 0.16
	if _mount_tail != null:
		_mount_tail.rotation.y = sin(_anim_t * 2.4) * 0.22


func build_enemy(kind: String, scale_mult: float = 1.0, boss_col: Color = Color.WHITE, eye_col: Color = Color(1.0, 0.2, 0.15), cast_shadows: bool = true) -> void:
	_cast_shadows = cast_shadows
	_kind = kind
	_accent = eye_col
	match kind:
		"skeleton", "archer":
			var bone := Color(0.8, 0.77, 0.68)
			var rust := Color(0.28, 0.24, 0.22) if kind == "skeleton" else Color(0.2, 0.25, 0.3)
			_init_skeleton(rust, bone, eye_col, scale_mult, true)
			_add_eyes(eye_col, 2.2)
			# rusted helm
			_add_part(head_pivot, _sph(0.23), _mat(rust, 0.65, 0.42), Vector3(0, 0.26, 0), Vector3.ZERO, Vector3(1.05, 0.72, 1.05))
			if kind == "skeleton":
				var wr := _weapon_root(forearm_r, Vector3(0, -0.31, 0.04), Vector3(0.88, 0, 0))
				var blade_m := _mat(Color(0.58, 0.60, 0.65), 0.84, 0.32, Color.BLACK, 0.0, "metal")
				_add_part(wr, _cyl(0.022, 0.024, 0.24), _mat(Color(0.28, 0.18, 0.11), 0.1, 0.8), Vector3(0, 0.0, 0))
				_add_part(wr, _box(Vector3(0.28, 0.055, 0.075)), _mat(Color(0.36, 0.26, 0.16), 0.6, 0.45), Vector3(0, 0.13, 0))
				_add_part(wr, _box(Vector3(0.095, 0.78, 0.045)), blade_m, Vector3(0, 0.54, 0))
				_add_part(forearm_l, _box(Vector3(0.08, 0.58, 0.44)), _mat(Color(0.32, 0.22, 0.14), 0.35, 0.65), Vector3(-0.12, -0.25, 0.12))
				weapon_tip.position = Vector3(0, -0.75, 0.55)
			else:
				var wb := _weapon_root(forearm_l, Vector3(0, -0.30, 0.08), Vector3(0.2, 0, 0))
				_add_part(wb, _cyl(0.026, 0.026, 1.05), _mat(Color(0.45, 0.32, 0.18), 0.1, 0.7), Vector3(0, 0.05, 0.08))
				weapon_tip.position = Vector3(0, -0.3, 0.35)
		"ghoul":
			var flesh := Color(0.38, 0.48, 0.3)
			_init_skeleton(flesh.darkened(0.25), flesh, Color(0.85, 0.95, 0.2), scale_mult * 0.92, true, 0.88, Color(0.35, 0.25, 0.18), Color(0, 0, 0, 0), true, true)
			torso.rotation.x = 0.38 # hunched feral posture
			_add_eyes(Color(0.95, 0.95, 0.2), 2.4)
			var claw_m := _mat(Color(0.65, 0.16, 0.14), 0.2, 0.5)
			_add_part(forearm_r, _cyl(0.01, 0.04, 0.35), claw_m, Vector3(0, -0.45, 0.1), Vector3(0.5, 0, 0))
			_add_part(forearm_l, _cyl(0.01, 0.04, 0.35), claw_m, Vector3(0, -0.45, 0.1), Vector3(0.5, 0, 0))
		"brute":
			var hide := Color(0.52, 0.28, 0.22)
			_init_skeleton(Color(0.26, 0.18, 0.16), hide, Color(1.0, 0.6, 0.15), scale_mult * 1.48, false, 1.18, Color(0.48, 0.34, 0.22), Color(0.16, 0.10, 0.08), true, true)
			torso.scale = Vector3(1.36, 1.14, 1.30)
			arm_l.scale = Vector3(1.32, 1.0, 1.32); arm_r.scale = Vector3(1.32, 1.0, 1.32)
			_add_eyes(Color(1.0, 0.65, 0.15), 2.4)
			# massive connected iron cleaver anchored in hand
			var wb_r := _weapon_root(forearm_r, Vector3(0, -0.32, 0.05), Vector3(0.92, 0, 0))
			_add_part(wb_r, _cyl(0.04, 0.044, 1.05), _mat(Color(0.30, 0.19, 0.11), 0.1, 0.82, Color.BLACK, 0.0, "wood"), Vector3(0, 0.28, 0))
			_add_part(wb_r, _box(Vector3(0.10, 0.72, 0.34)), _mat(Color(0.54, 0.52, 0.56), 0.84, 0.32, Color.BLACK, 0.0, "metal"), Vector3(0, 0.66, 0.12))
			weapon_tip.position = Vector3(0, -0.82, 0.62)
		"marauder":
			# Muscular scarred Blood Marauder: bare sculpted arms, war mohawk & twin bolted hand-axes!
			var m_skin := Color(0.74, 0.54, 0.42)
			_init_skeleton(Color(0.42, 0.12, 0.10), m_skin, Color(1.0, 0.25, 0.16), scale_mult * 1.08, false, 1.06, Color(0.62, 0.52, 0.32), Color(0.24, 0.06, 0.06), true, true)
			torso.scale = Vector3(1.22, 1.05, 1.18)
			arm_l.scale = Vector3(1.20, 1.0, 1.20); arm_r.scale = Vector3(1.20, 1.0, 1.20)
			_add_human_face(m_skin, Color(0.14, 0.10, 0.10), Color(0.95, 0.22, 0.14), 1.4)
			_build_hair(5, Color(0.18, 0.12, 0.12))
			_build_beard(1, Color(0.18, 0.12, 0.12))
			var ax_w := _mat(Color(0.30, 0.18, 0.10), 0.08, 0.8, Color.BLACK, 0.0, "wood")
			var ax_s := _mat(Color(0.72, 0.74, 0.80), 0.88, 0.26, Color.BLACK, 0.0, "metal")
			for ap in [forearm_r, forearm_l]:
				var wra := _weapon_root(ap, Vector3(0, -0.31, 0.04), Vector3(0.95, 0, 0))
				_add_part(wra, _cyl(0.025, 0.028, 0.76), ax_w, Vector3(0, 0.22, 0))
				_add_part(wra, _box(Vector3(0.34, 0.22, 0.06)), ax_s, Vector3(0, 0.50, 0))
			weapon_tip.position = Vector3(0, -0.68, 0.48)
		"knight":
			# Towering Dread Knight: forged obsidian-steel plate, horned greathelm, tower shield & burning greatsword!
			var kp := Color(0.18, 0.18, 0.24)
			_init_skeleton(kp, Color(0.12, 0.11, 0.14), Color(1.0, 0.26, 0.14), scale_mult * 1.24, false, 1.12, Color(0.78, 0.58, 0.24), Color(0.28, 0.06, 0.08), true, false)
			torso.scale = Vector3(1.22, 1.08, 1.18)
			_add_eyes(Color(1.0, 0.26, 0.14), 3.0)
			var km := _mat(Color(0.26, 0.26, 0.34), 0.90, 0.24, Color.BLACK, 0.0, "metal")
			_add_part(head_pivot, _sph(0.205), km, Vector3(0, 0.25, -0.01), Vector3.ZERO, Vector3(1.02, 0.96, 1.06))
			for sd in [-1.0, 1.0]:
				_add_part(head_pivot, _cyl(0.012, 0.045, 0.34), _mat(Color(0.78, 0.58, 0.24), 0.88, 0.24), Vector3(sd * 0.19, 0.38, 0), Vector3(-0.15, 0, -sd * 0.52))
			_add_part(forearm_l, _box(Vector3(0.10, 0.86, 0.56)), km, Vector3(-0.15, -0.22, 0.14))
			_add_part(forearm_l, _box(Vector3(0.12, 0.56, 0.10)), _mat(Color(1.0, 0.3, 0.14), 0.2, 0.2, Color(1.0, 0.28, 0.12), 1.8), Vector3(-0.17, -0.22, 0.14))
			var wrk := _weapon_root(forearm_r, Vector3(0, -0.32, 0.05), Vector3(0.86, 0, 0))
			_add_part(wrk, _cyl(0.026, 0.030, 0.34), _mat(Color(0.22, 0.14, 0.10), 0.1, 0.8), Vector3(0, 0.0, 0))
			_add_part(wrk, _box(Vector3(0.36, 0.065, 0.085)), _mat(Color(0.80, 0.62, 0.26), 0.88, 0.25), Vector3(0, 0.18, 0))
			_add_part(wrk, _box(Vector3(0.12, 1.12, 0.055)), _mat(Color(0.76, 0.78, 0.84), 0.92, 0.2, Color(1.0, 0.28, 0.12), 0.75), Vector3(0, 0.76, 0))
			weapon_tip.position = Vector3(0, -0.95, 0.75)
		"shaman":
			# Blight Shaman: antlered mystic with weathered leather robes & glowing emerald totem staff!
			var s_robe := Color(0.16, 0.32, 0.20)
			var s_skin := Color(0.62, 0.58, 0.46)
			_init_skeleton(s_robe, s_skin, Color(0.34, 0.98, 0.44), scale_mult * 1.02, true, 0.90, Color(0.66, 0.58, 0.36), Color(0.10, 0.20, 0.12), true, false)
			_add_human_face(s_skin, Color(0.22, 0.20, 0.16), Color(0.34, 1.0, 0.44), 1.8)
			var ant_m := _mat(Color(0.64, 0.56, 0.40), 0.12, 0.76, Color.BLACK, 0.0, "wood")
			for sd in [-1.0, 1.0]:
				_add_part(head_pivot, _cyl(0.012, 0.04, 0.42), ant_m, Vector3(sd * 0.16, 0.40, 0), Vector3(-0.1, 0, -sd * 0.52))
			var wrs := _weapon_root(forearm_r, Vector3(0, -0.30, 0.05), Vector3(0.24, 0, 0))
			_add_part(wrs, _cyl(0.026, 0.032, 1.72), _mat(Color(0.26, 0.18, 0.12), 0.08, 0.82, Color.BLACK, 0.0, "wood"), Vector3(0, 0.45, 0))
			_add_part(wrs, _sph(0.13), _mat(Color(0.32, 0.98, 0.44), 0.2, 0.18, Color(0.32, 0.98, 0.44), 2.4), Vector3(0, 1.36, 0))
			weapon_tip.position = Vector3(0, 0.85, 0.34)
		"cultist":
			var robe := Color(0.34, 0.12, 0.42)
			_init_skeleton(robe, Color(0.15, 0.12, 0.18), Color(0.9, 0.3, 1.0), scale_mult, false)
			_add_eyes(Color(1.0, 0.35, 1.0), 3.0)
			# hooded cowl
			_add_part(head_pivot, _cyl(0.05, 0.24, 0.40), _mat(robe.darkened(0.25), 0.05, 0.85), Vector3(0, 0.34, -0.02))
			# connected occult staff
			var wrc := _weapon_root(forearm_r, Vector3(0, -0.30, 0.05), Vector3(0.25, 0, 0))
			_add_part(wrc, _cyl(0.028, 0.032, 1.65), _mat(Color(0.22, 0.16, 0.14), 0.1, 0.8), Vector3(0, 0.42, 0))
			_add_part(wrc, _sph(0.13), _mat(Color(0.9, 0.3, 1.0), 0.2, 0.2, Color(0.9, 0.3, 1.0), 3.2), Vector3(0, 1.28, 0))
			weapon_tip.position = Vector3(0, 0.65, 0.36)
		"boss":
			var bc: Color = boss_col.lerp(Color(0.22, 0.18, 0.2), 0.45)
			_init_skeleton(bc, Color(0.84, 0.8, 0.72), eye_col, scale_mult * 2.05, false, 1.15, Color(0.86, 0.68, 0.25), bc.darkened(0.55), true, false)
			torso.scale = Vector3(1.24, 1.10, 1.20)
			_add_eyes(eye_col, 3.8)
			# spiked obsidian-gold crown
			var crown_m := _mat(Color(0.86, 0.68, 0.25), 0.85, 0.28, eye_col, 0.5)
			_add_part(head_pivot, _cyl(0.20, 0.21, 0.13), crown_m, Vector3(0, 0.36, 0))
			for i in 5:
				var a: float = TAU * i / 5.0
				_add_part(head_pivot, _cyl(0.01, 0.042, 0.26), crown_m, Vector3(cos(a) * 0.18, 0.50, sin(a) * 0.18))
			# colossal connected runeblade / warscythe
			var wrb := _weapon_root(forearm_r, Vector3(0, -0.32, 0.05), Vector3(0.75, 0, 0))
			_add_part(wrb, _cyl(0.038, 0.044, 1.55), _mat(Color(0.22, 0.18, 0.2), 0.72, 0.34, Color.BLACK, 0.0, "metal"), Vector3(0, 0.42, 0))
			_add_part(wrb, _box(Vector3(0.42, 0.08, 0.10)), crown_m, Vector3(0, 0.55, 0))
			_add_part(wrb, _box(Vector3(0.18, 1.02, 0.075)), _mat(eye_col, 0.72, 0.24, eye_col, 2.0), Vector3(0, 1.10, 0))
			weapon_tip.position = Vector3(0, -1.05, 0.85)
		"vaelkor":
			# Season 1 Original Boss: Vaelkor, the Ashen Sovereign — towering obsidian-ash titan with blazing cinder wings,
			# jagged molten crown, burning chest core, spiked pauldrons & twin-edged Ashen Greatsword!
			var v_obs := Color(0.14, 0.11, 0.13)
			var v_ash := Color(0.32, 0.22, 0.20)
			var v_fire := Color(1.0, 0.38, 0.08)
			_init_skeleton(v_obs, v_ash, v_fire, scale_mult * 2.45, false, 1.24, Color(0.86, 0.42, 0.14), Color(0.16, 0.06, 0.05), true, false)
			torso.scale = Vector3(1.32, 1.16, 1.26)
			_add_eyes(Color(1.0, 0.56, 0.12), 4.8)
			# Burning molten heart core embedded in chest plate
			var fire_m := _mat(v_fire, 0.25, 0.22, v_fire, 3.8)
			var crown_v := _mat(Color(0.22, 0.16, 0.14), 0.88, 0.26, v_fire, 1.4)
			_add_part(torso, _sph(0.20), fire_m, Vector3(0, 0.48, 0.20), Vector3.ZERO, Vector3(1.1, 1.35, 0.6))
			# Jagged 7-spike Sovereign Ash Crown
			_add_part(head_pivot, _cyl(0.22, 0.24, 0.15), crown_v, Vector3(0, 0.36, 0))
			for i in 7:
				var av: float = TAU * float(i) / 7.0
				_add_part(head_pivot, _cyl(0.012, 0.048, 0.34 if i % 2 == 0 else 0.22), crown_v, Vector3(cos(av) * 0.20, 0.54, sin(av) * 0.20))
			# Blazing Cinder Wings (articulated via wing_l / wing_r)
			_ensure_pbr_tex()
			wing_l = Node3D.new(); wing_l.position = Vector3(-0.22, 0.62, -0.20); torso.add_child(wing_l)
			wing_r = Node3D.new(); wing_r.position = Vector3(0.22, 0.62, -0.20); torso.add_child(wing_r)
			for side in [-1.0, 1.0]:
				var wp: Node3D = wing_l if side < 0.0 else wing_r
				for fi in 6:
					var f_ang: float = -0.35 + float(fi) * 0.24
					var f_len: float = 0.95 + float(fi) * 0.16
					var f_mat: Material = fire_m if fi >= 4 else crown_v
					_add_part(wp, _feather_mesh, f_mat, Vector3(side * (0.28 + fi * 0.12), 0.18 - fi * 0.10, -0.08 - fi * 0.04), Vector3(0.15, side * 0.25, side * f_ang), Vector3(0.65, f_len, 0.65))
			# Colossal Ashen Sovereign Greatsword
			var wrv := _weapon_root(forearm_r, Vector3(0, -0.34, 0.06), Vector3(0.72, 0, 0))
			_add_part(wrv, _cyl(0.045, 0.052, 1.85), _mat(v_obs, 0.85, 0.28, Color.BLACK, 0.0, "metal"), Vector3(0, 0.48, 0))
			_add_part(wrv, _box(Vector3(0.56, 0.11, 0.14)), crown_v, Vector3(0, 0.64, 0))
			_add_part(wrv, _box(Vector3(0.22, 1.28, 0.085)), _mat(v_obs, 0.82, 0.24, v_fire, 1.6), Vector3(0, 1.32, 0))
			_add_part(wrv, _box(Vector3(0.08, 1.22, 0.11)), fire_m, Vector3(0, 1.32, 0))
			weapon_tip.position = Vector3(0, -1.25, 0.95)
		"npc_rowan":
			var robe := Color(0.28, 0.16, 0.14)
			var sk_r := Color(0.84, 0.68, 0.56)
			_init_skeleton(robe, sk_r, Color(1.0, 0.72, 0.28), 1.04, false, 0.94, Color(0.76, 0.60, 0.30), Color(0.20, 0.11, 0.10), true)
			_add_human_face(sk_r, Color(0.76, 0.74, 0.70), Color(0.32, 0.44, 0.54), 0.0)
			_build_hair(0, Color(0.78, 0.76, 0.72))
			_build_beard(3, Color(0.78, 0.76, 0.72))
			# scholar hood + hand-held brass lantern staff
			_add_part(head_pivot, _sph(0.20), _mat(robe.darkened(0.3), 0.04, 0.92, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.28, -0.04), Vector3.ZERO, Vector3(1.04, 0.84, 1.08))
			var wrr := _weapon_root(forearm_r, Vector3(0, -0.30, 0.05), Vector3(0.12, 0, 0))
			_add_part(wrr, _cyl(0.026, 0.03, 1.9), _mat(Color(0.32, 0.22, 0.14), 0.1, 0.85, Color.BLACK, 0.0, "wood"), Vector3(0, 0.50, 0))
			_add_part(wrr, _cyl(0.10, 0.10, 0.22), _mat(Color(0.32, 0.25, 0.16), 0.8, 0.35), Vector3(0, 1.44, 0))
			_add_part(wrr, _sph(0.085), _mat(Color(1.0, 0.78, 0.32), 0.0, 0.2, Color(1.0, 0.72, 0.22), 2.0), Vector3(0, 1.44, 0))
		"npc_varek":
			# Blacksmith Varek: muscular bare-armed human smith, leather apron, short dark hair, knight beard & bolted forge hammer!
			var leather := Color(0.24, 0.15, 0.10)
			var sk_v := Color(0.78, 0.60, 0.46)
			_init_skeleton(leather, sk_v, Color(1.0, 0.45, 0.12), 1.10, false, 1.08, Color(0.62, 0.48, 0.26), Color(0.16, 0.10, 0.07), true, true)
			torso.scale = Vector3(1.22, 1.05, 1.16)
			arm_l.scale = Vector3(1.22, 1.0, 1.22); arm_r.scale = Vector3(1.22, 1.0, 1.22)
			_add_human_face(sk_v, Color(0.18, 0.13, 0.10), Color(0.38, 0.24, 0.14), 0.0)
			_build_hair(0, Color(0.18, 0.13, 0.10))
			_build_beard(2, Color(0.18, 0.13, 0.10))
			var wrv := _weapon_root(forearm_r, Vector3(0, -0.32, 0.04), Vector3(0.88, 0, 0))
			_add_part(wrv, _cyl(0.028, 0.032, 0.78), _mat(Color(0.32, 0.2, 0.12), 0.1, 0.85, Color.BLACK, 0.0, "wood"), Vector3(0, 0.24, 0))
			_add_part(wrv, _box(Vector3(0.34, 0.18, 0.18)), _mat(Color(0.38, 0.36, 0.4), 0.88, 0.32, Color.BLACK, 0.0, "metal"), Vector3(0, 0.60, 0))
		"npc_lyra":
			# Mystic Lyra: slender human sorceress with flowing raven hair, violet robes & floating focus
			var silk := Color(0.32, 0.16, 0.46)
			var sk_l := Color(0.86, 0.72, 0.62)
			_init_skeleton(silk, sk_l, Color(0.78, 0.45, 1.0), 0.97, true, 0.84, Color(0.82, 0.68, 0.34), Color(0.22, 0.10, 0.34), true)
			_add_human_face(sk_l, Color(0.16, 0.12, 0.22), Color(0.62, 0.35, 0.92), 0.5)
			_build_hair(1, Color(0.16, 0.12, 0.22))
			_add_part(forearm_r, _sph(0.14), _mat(Color(0.78, 0.45, 1.0), 0.2, 0.15, Color(0.78, 0.42, 1.0), 2.4), Vector3(0, -0.25, 0.32))
		"npc_seraphina":
			# Alchemist Seraphina: emerald apothecary vestments, braided auburn hair & glowing elixir flask
			var herb := Color(0.13, 0.38, 0.3)
			var sk_s := Color(0.88, 0.74, 0.64)
			_init_skeleton(herb, sk_s, Color(0.32, 0.95, 0.65), 0.96, true, 0.84, Color(0.74, 0.62, 0.30), Color(0.08, 0.24, 0.18), true)
			_add_human_face(sk_s, Color(0.56, 0.24, 0.14), Color(0.22, 0.62, 0.38), 0.0)
			_build_hair(4, Color(0.56, 0.24, 0.14))
			_add_part(forearm_r, _cyl(0.06, 0.11, 0.22), _mat(Color(0.25, 0.95, 0.58), 0.15, 0.15, Color(0.25, 0.92, 0.52), 2.2), Vector3(0, -0.32, 0.24))
		"npc_torin":
			# Quartermaster Torin: veteran human captain, steel-blue plate, open helm, trimmed beard & sword
			var steel := Color(0.25, 0.36, 0.52)
			var sk_t := Color(0.82, 0.66, 0.54)
			_init_skeleton(steel, sk_t, Color(0.55, 0.82, 1.0), 1.06, false, 1.0, Color(0.78, 0.66, 0.36), Color(0.14, 0.20, 0.32), true)
			_add_human_face(sk_t, Color(0.26, 0.20, 0.16), Color(0.28, 0.44, 0.62), 0.0)
			_build_beard(1, Color(0.26, 0.20, 0.16))
			_add_part(head_pivot, _sph(0.205), _mat(Color(0.38, 0.42, 0.48), 0.88, 0.28), Vector3(0, 0.27, -0.02), Vector3.ZERO, Vector3(1.04, 0.72, 1.06))
			_add_part(head_pivot, _box(Vector3(0.055, 0.16, 0.32)), _mat(Color(0.78, 0.18, 0.16), 0.1, 0.75), Vector3(0, 0.44, -0.04))
			_add_part(forearm_l, _box(Vector3(0.08, 0.66, 0.44)), _mat(steel.lightened(0.1), 0.75, 0.35), Vector3(-0.14, -0.18, 0.12))
			var wrt := _weapon_root(forearm_r, Vector3(0, -0.31, 0.04), Vector3(0.84, 0, 0))
			_add_part(wrt, _cyl(0.022, 0.024, 0.24), _mat(Color(0.28, 0.18, 0.11), 0.1, 0.8), Vector3(0, 0.0, 0))
			_add_part(wrt, _box(Vector3(0.26, 0.05, 0.07)), _mat(Color(0.78, 0.66, 0.36), 0.85, 0.26), Vector3(0, 0.13, 0))
			_add_part(wrt, _box(Vector3(0.09, 0.88, 0.045)), _mat(Color(0.78, 0.82, 0.88), 0.9, 0.22, Color.BLACK, 0.0, "metal"), Vector3(0, 0.58, 0))
		"npc_isolde":
			# Sister Isolde: ivory & gold cathedral vestments, golden hair, gilded circlet & holy staff
			var ivory := Color(0.74, 0.7, 0.62)
			var sk_i := Color(0.90, 0.78, 0.68)
			_init_skeleton(ivory, sk_i, Color(1.0, 0.92, 0.58), 0.97, true, 0.84, Color(0.88, 0.74, 0.34), Color(0.62, 0.56, 0.46), true)
			_add_human_face(sk_i, Color(0.82, 0.68, 0.38), Color(0.34, 0.56, 0.74), 0.0)
			_build_hair(1, Color(0.82, 0.68, 0.38))
			_add_part(head_pivot, _cyl(0.18, 0.18, 0.05), _mat(Color(0.90, 0.76, 0.36), 0.85, 0.28), Vector3(0, 0.32, 0))
			var wri := _weapon_root(forearm_r, Vector3(0, -0.30, 0.05), Vector3(0.14, 0, 0))
			_add_part(wri, _cyl(0.032, 0.038, 1.75), _mat(Color(0.78, 0.64, 0.32), 0.82, 0.3, Color.BLACK, 0.0, "metal"), Vector3(0, 0.42, 0))
			_add_part(wri, _sph(0.12), _mat(Color(1.0, 0.95, 0.68), 0.1, 0.15, Color(1.0, 0.9, 0.52), 1.4), Vector3(0, 1.32, 0))
		"npc_mayor":
			# Mayor Aldric: dignified human lord, crimson velvet doublet, snug gold-trimmed fur collar, silver hair/beard & charter
			var crim := Color(0.54, 0.13, 0.14)
			var sk_m := Color(0.86, 0.72, 0.60)
			_init_skeleton(crim, sk_m, Color(1.0, 0.82, 0.32), 1.05, false, 0.98, Color(0.88, 0.72, 0.30), Color(0.42, 0.09, 0.10), true)
			_add_human_face(sk_m, Color(0.74, 0.72, 0.70), Color(0.34, 0.42, 0.52), 0.0)
			_build_hair(0, Color(0.74, 0.72, 0.70))
			_build_beard(2, Color(0.74, 0.72, 0.70))
			# Snug tailored velvet/ermine shoulder trim (no oversized white saucer!)
			_add_part(torso, _cyl(0.24, 0.28, 0.11), _mat(Color(0.72, 0.68, 0.62), 0.04, 0.92, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.56, -0.01), Vector3.ZERO, Vector3(1.04, 1.0, 0.84))
			_add_part(head_pivot, _cyl(0.185, 0.175, 0.13), _mat(crim.darkened(0.25), 0.12, 0.75, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.34, -0.01))
			_add_part(head_pivot, _cyl(0.195, 0.195, 0.04), _mat(Color(0.88, 0.72, 0.32), 0.86, 0.26, Color.BLACK, 0.0, "metal"), Vector3(0, 0.28, -0.01))
			_add_part(forearm_r, _cyl(0.042, 0.042, 0.34), _mat(Color(0.86, 0.78, 0.60), 0.0, 0.85), Vector3(0, -0.32, 0.14), Vector3(0.4, 0, 0.35))
		"npc_garrick":
			# Captain Garrick: muscular watchtower commander, sculpted face under open steel helm, crimson plume, shield & bolted halberd
			var cmd := Color(0.22, 0.22, 0.28)
			var sk_g := Color(0.80, 0.64, 0.52)
			_init_skeleton(cmd, sk_g, Color(0.38, 0.86, 1.0), 1.10, false, 1.04, Color(0.9, 0.72, 0.28), Color(0.45, 0.08, 0.1), true)
			torso.scale = Vector3(1.14, 1.04, 1.12)
			_add_human_face(sk_g, Color(0.20, 0.16, 0.14), Color(0.26, 0.46, 0.58), 0.0)
			_build_beard(1, Color(0.20, 0.16, 0.14))
			_add_part(head_pivot, _sph(0.205), _mat(Color(0.3, 0.32, 0.38), 0.88, 0.26), Vector3(0, 0.27, -0.02), Vector3.ZERO, Vector3(1.04, 0.74, 1.06))
			_add_part(head_pivot, _box(Vector3(0.065, 0.22, 0.38)), _mat(Color(0.84, 0.14, 0.14), 0.08, 0.72), Vector3(0, 0.46, -0.04))
			_add_part(forearm_l, _box(Vector3(0.09, 0.76, 0.48)), _mat(Color(0.28, 0.26, 0.32), 0.84, 0.3), Vector3(-0.15, -0.2, 0.14))
			var wrg := _weapon_root(forearm_r, Vector3(0, -0.32, 0.05), Vector3(0.16, 0, 0))
			_add_part(wrg, _cyl(0.028, 0.032, 2.2), _mat(Color(0.32, 0.22, 0.14), 0.15, 0.78, Color.BLACK, 0.0, "wood"), Vector3(0, 0.55, 0))
			_add_part(wrg, _box(Vector3(0.06, 0.48, 0.28)), _mat(Color(0.82, 0.86, 0.92), 0.92, 0.2, Color.BLACK, 0.0, "metal"), Vector3(0, 1.48, 0.12))
		_:
			_init_skeleton(Color(0.4, 0.4, 0.45), Color(0.8, 0.75, 0.7), eye_col, scale_mult, false)


func build_minion(kind: String, cast_shadows: bool = true) -> void:
	_cast_shadows = cast_shadows
	_kind = kind
	var def: Dictionary = Data.MINIONS[kind]
	var col: Color = def["color"]
	_accent = col
	match kind:
		"skeleton":
			_init_skeleton(Color(0.18, 0.28, 0.26), Color(0.75, 0.88, 0.82), col, 0.86, true)
			_add_eyes(col, 3.0)
			_add_part(forearm_r, _box(Vector3(0.05, 0.72, 0.1)), _mat(col, 0.7, 0.3, col, 1.4), Vector3(0, -0.5, 0.2), Vector3(0.75, 0, 0))
		"golem":
			_init_skeleton(Color(0.28, 0.34, 0.32), Color(0.78, 0.84, 0.78), col, 1.42, false)
			torso.scale = Vector3(1.35, 1.15, 1.3)
			_add_eyes(col, 3.2)
		"imp":
			_init_skeleton(Color(0.28, 0.1, 0.35), Color(0.6, 0.22, 0.68), col, 0.76, true)
			_add_eyes(Color(1.0, 0.85, 0.25), 3.0)
			_add_part(head_pivot, _cyl(0.01, 0.05, 0.26), _mat(Color(0.15, 0.06, 0.18), 0.4, 0.5), Vector3(-0.14, 0.34, 0), Vector3(0, 0, 0.45))
			_add_part(head_pivot, _cyl(0.01, 0.05, 0.26), _mat(Color(0.15, 0.06, 0.18), 0.4, 0.5), Vector3(0.14, 0.34, 0), Vector3(0, 0, -0.45))
		"colossus":
			_init_skeleton(Color(0.28, 0.08, 0.18), Color(0.52, 0.16, 0.26), col, 1.62, false)
			torso.scale = Vector3(1.4, 1.2, 1.35)
			_add_eyes(Color(1.0, 0.9, 0.25), 3.6)
			_add_part(head_pivot, _cyl(0.01, 0.06, 0.38), _mat(Color(0.18, 0.05, 0.1), 0.6, 0.4), Vector3(-0.18, 0.36, 0), Vector3(0, 0, 0.5))
			_add_part(head_pivot, _cyl(0.01, 0.06, 0.38), _mat(Color(0.18, 0.05, 0.1), 0.6, 0.4), Vector3(0.18, 0.36, 0), Vector3(0, 0, -0.5))
		"guard":
			# Sanctuary Sellsword / Town Guard: realistic human face under open steel helm, plate & sword
			var pl := Color(0.26, 0.38, 0.56)
			var sk_gd := Color(0.82, 0.66, 0.54)
			_init_skeleton(pl, sk_gd, col, 1.02, false, 0.98, Color(0.80, 0.66, 0.34), Color(0.16, 0.24, 0.38), true)
			_add_human_face(sk_gd, Color(0.22, 0.16, 0.12), Color(0.28, 0.42, 0.56), 0.0)
			_add_part(head_pivot, _sph(0.20), _mat(Color(0.42, 0.46, 0.52), 0.88, 0.28), Vector3(0, 0.27, -0.02), Vector3.ZERO, Vector3(1.04, 0.74, 1.06))
			_add_part(forearm_l, _box(Vector3(0.08, 0.6, 0.4)), _mat(pl.lightened(0.12), 0.8, 0.32), Vector3(-0.14, -0.16, 0.12))
			var wrgd := _weapon_root(forearm_r, Vector3(0, -0.31, 0.04), Vector3(0.84, 0, 0))
			_add_part(wrgd, _cyl(0.020, 0.022, 0.22), _mat(Color(0.28, 0.18, 0.11), 0.1, 0.8), Vector3(0, 0.0, 0))
			_add_part(wrgd, _box(Vector3(0.24, 0.048, 0.068)), _mat(Color(0.80, 0.66, 0.34), 0.85, 0.26), Vector3(0, 0.12, 0))
			_add_part(wrgd, _box(Vector3(0.085, 0.84, 0.042)), _mat(Color(0.84, 0.9, 0.98), 0.92, 0.2, col, 0.5), Vector3(0, 0.55, 0))


func _init_skeleton(armor_col: Color, skin_col: Color, glow_col: Color, sc: float, slender: bool, width_override: float = -1.0, trim_col: Color = Color(0.72, 0.56, 0.28), cloak_col: Color = Color(0, 0, 0, 0), is_human: bool = false, bare_arms: bool = false) -> void:
	scale = Vector3.ONE * sc
	_flash_mat = _mat(Color(1.0, 0.95, 0.9), 0.0, 0.4, Color(1.0, 0.88, 0.78), 2.4)
	var m_armor := _mat(armor_col, 0.56 if is_human else 0.52, 0.42 if is_human else 0.46, Color.BLACK, 0.0, "metal")
	var m_dark := _mat(armor_col.darkened(0.48), 0.18, 0.78, Color.BLACK, 0.0, "cloth")
	var m_metal := _mat(Color(0.30, 0.30, 0.35), 0.84, 0.32, Color.BLACK, 0.0, "metal")
	var m_skin := _mat(skin_col.darkened(0.03), 0.02, 0.72, Color.BLACK, 0.0, "skin") # lifelike warm organic human skin
	var m_trim := _mat(trim_col, 0.88, 0.26, Color.BLACK, 0.0, "metal")
	var m_glow := _mat(glow_col, 0.2, 0.18, glow_col, 1.25 if is_human else 1.7)
	var m_boot := _mat(Color(0.18, 0.13, 0.10), 0.16, 0.72, Color.BLACK, 0.0, "cloth") if is_human else m_metal

	var w: float = width_override if width_override > 0.0 else (0.84 if slender else 1.0)

	hips = Node3D.new()
	hips.position = Vector3(0, 0.92, 0)
	add_child(hips)
	# Contoured human pelvis & belted waist
	_add_part(hips, _cyl(0.21 * w, 0.24 * w, 0.22), m_dark, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.05, 1.0, 0.82))
	_add_part(hips, _cyl(0.23 * w, 0.23 * w, 0.065), m_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.04, 1.0, 0.84))
	_add_part(hips, _box(Vector3(0.10 * w, 0.09, 0.05)), m_trim, Vector3(0, 0.06, 0.20 * w))
	# Tailored cloth tabard & hip plates
	_add_part(hips, _box(Vector3(0.18 * w, 0.40, 0.045)), m_armor, Vector3(0, -0.21, 0.19 * w), Vector3(-0.08, 0, 0))
	_add_part(hips, _box(Vector3(0.13 * w, 0.28, 0.19)), m_metal, Vector3(-0.22 * w, -0.13, 0.01), Vector3(0, 0, 0.14))
	_add_part(hips, _box(Vector3(0.13 * w, 0.28, 0.19)), m_metal, Vector3(0.22 * w, -0.13, 0.01), Vector3(0, 0, -0.14))

	# Anatomical muscular 2-segment legs (quadriceps thigh + knee + sculpted calf + contoured human boot!)
	for side_l in [-1.0, 1.0]:
		var lg := Node3D.new()
		lg.position = Vector3(side_l * 0.128 * w, -0.05, 0)
		hips.add_child(lg)
		_add_part(lg, _cap(0.098 * w, 0.45), m_dark, Vector3(0, -0.22, 0.01), Vector3.ZERO, Vector3(1.04, 1.0, 1.10))
		if is_human:
			# Sculpted quadriceps contour
			_add_part(lg, _sph(0.086 * w), m_dark, Vector3(0, -0.16, 0.036), Vector3.ZERO, Vector3(0.95, 1.45, 0.88))
		var sh := Node3D.new()
		sh.position = Vector3(0, -0.42, 0)
		lg.add_child(sh)
		_add_part(sh, _sph(0.080 * w), m_metal, Vector3(0, -0.02, 0.038))
		_add_part(sh, _cyl(0.080 * w, 0.056 * w, 0.42), m_boot, Vector3(0, -0.22, -0.01))
		if is_human:
			# Sculpted gastrocnemius calf bulge
			_add_part(sh, _sph(0.070 * w), m_boot, Vector3(0, -0.15, -0.036), Vector3.ZERO, Vector3(0.92, 1.45, 0.88))
		_add_part(sh, _cap(0.068 * w, 0.26), m_boot, Vector3(0, -0.44, 0.06), Vector3(PI * 0.5, 0, 0), Vector3(1.0, 1.0, 0.76))
		if side_l < 0.0:
			leg_l = lg; shin_l = sh
		else:
			leg_r = lg; shin_r = sh

	# Anatomical Sculpted Muscular Human Torso (V-tapered ribcage, sculpted pectorals, abs, trapezius & gorget!)
	torso = Node3D.new()
	torso.position = Vector3(0, 0.1, 0)
	hips.add_child(torso)
	var m_chest: Material = m_skin if (is_human and bare_arms and _kind in ["barbarian", "marauder"]) else m_armor
	_add_part(torso, _cyl(0.275 * w, 0.185 * w, 0.62), m_chest, Vector3(0, 0.30, 0), Vector3.ZERO, Vector3(1.12, 1.0, 0.76))
	if is_human:
		# Sculpted Left & Right Pectoral Muscle Lobes + Oblique Core + Trapezius Neck-Shoulder Slopes!
		for sd in [-1.0, 1.0]:
			_add_part(torso, _sph(0.135 * w), m_chest, Vector3(sd * 0.105 * w, 0.44, 0.088 * w), Vector3(0.08, sd * 0.18, 0), Vector3(1.12, 0.86, 0.74))
			_add_part(torso, _cyl(0.072 * w, 0.135 * w, 0.18), m_chest, Vector3(sd * 0.135 * w, 0.57, -0.01), Vector3(0, 0, sd * 0.46), Vector3(1.0, 1.0, 0.72))
		# Defined Abdominal Core Ridge (3 paired sculpted segments)
		for ab_i in 3:
			var aby: float = 0.28 - float(ab_i) * 0.082
			for sd in [-1.0, 1.0]:
				_add_part(torso, _sph(0.062 * w), m_chest, Vector3(sd * 0.056 * w, aby, 0.115 * w), Vector3.ZERO, Vector3(1.05, 0.72, 0.55))
		# Diagonal warrior leather harness / baldric strap
		_add_part(torso, _box(Vector3(0.068 * w, 0.62, 0.25 * w)), m_boot, Vector3(0, 0.34, 0.02), Vector3(0, 0, 0.58))
		if m_chest != m_skin:
			_add_part(torso, _box(Vector3(0.045 * w, 0.42, 0.045)), m_trim, Vector3(0, 0.36, 0.16 * w))
	_add_part(torso, _cyl(0.155 * w, 0.22 * w, 0.10), m_metal, Vector3(0, 0.58, 0), Vector3.ZERO, Vector3(1.04, 1.0, 0.82))
	_add_part(torso, _sph(0.062 * w), m_glow, Vector3(0, 0.42, 0.175 * w), Vector3.ZERO, Vector3(0.80, 0.86, 0.24))
	# Layered forged medieval shoulder pauldrons (sleeker on bare-armed heroes so deltoid muscles shine!)
	for side in [-1.0, 1.0]:
		if is_human and bare_arms:
			# Exposed sculpted deltoid muscle + single rugged war pauldron on left shoulder only
			_add_part(torso, _sph(0.128 * w), m_skin, Vector3(side * 0.315 * w, 0.49, 0.0), Vector3.ZERO, Vector3(1.05, 0.96, 0.98))
			if side < 0.0:
				_add_part(torso, _sph(0.152 * w), m_metal, Vector3(side * 0.325 * w, 0.535, 0.0), Vector3(0, 0, -side * 0.24), Vector3(1.12, 0.72, 1.02))
				_add_part(torso, _cyl(0.145 * w, 0.168 * w, 0.05), m_trim, Vector3(side * 0.325 * w, 0.47, 0.0), Vector3(0, 0, -side * 0.24))
		else:
			_add_part(torso, _sph(0.152 * w), m_metal, Vector3(side * 0.31 * w, 0.52, 0), Vector3(0, 0, -side * 0.18), Vector3(1.14, 0.80, 1.02))
			_add_part(torso, _cyl(0.144 * w, 0.168 * w, 0.058), m_trim, Vector3(side * 0.31 * w, 0.455, 0), Vector3(0, 0, -side * 0.18))
			_add_part(torso, _cyl(0.132 * w, 0.150 * w, 0.062), m_armor, Vector3(side * 0.33 * w, 0.39, 0), Vector3(0, 0, -side * 0.22))

	# Tapered Draped Cloak
	cape_pivot = Node3D.new()
	cape_pivot.position = Vector3(0, 0.55, -0.18 * w)
	torso.add_child(cape_pivot)
	var cc: Color = cloak_col if cloak_col.a > 0.05 else armor_col.darkened(0.55)
	var m_cloak := _mat(cc, 0.02, 0.94)
	_add_part(cape_pivot, _cyl(0.24 * w, 0.40 * w, 0.96), m_cloak, Vector3(0, -0.48, -0.05), Vector3(0.13, 0, 0), Vector3(1.0, 1.0, 0.20))
	_add_part(cape_pivot, _cyl(0.26 * w, 0.24 * w, 0.12), m_trim, Vector3(0, -0.02, -0.01), Vector3.ZERO, Vector3(1.0, 1.0, 0.42))

	# Human Neck + Sculpted Cranium Head Pivot
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 0.63, 0)
	torso.add_child(head_pivot)
	if is_human:
		_add_part(head_pivot, _cyl(0.074, 0.096, 0.16), m_skin, Vector3(0, 0.06, -0.01))
		_add_part(head_pivot, _sph(0.175), m_skin, Vector3(0, 0.235, 0), Vector3.ZERO, Vector3(0.89, 1.04, 0.95))
		_add_part(head_pivot, _cap(0.086, 0.17), m_skin, Vector3(0, 0.14, 0.055), Vector3(0.26, 0, 0), Vector3(1.06, 0.85, 0.88))
	else:
		_add_part(head_pivot, _sph(0.195), m_skin, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(0.92, 1.06, 0.96))

	# Muscular Human Arms (deltoid + sculpted bicep/tricep + elbow + forearm + leather/iron bracer + sculpted hand!)
	var m_uarm: Material = m_skin if (is_human and bare_arms) else m_armor
	var m_farm: Material = m_skin if (is_human and bare_arms) else m_metal
	for side_a in [-1.0, 1.0]:
		var am := Node3D.new()
		am.position = Vector3(side_a * 0.315 * w, 0.48, 0)
		torso.add_child(am)
		_add_part(am, _cap(0.080 * w, 0.37), m_uarm, Vector3(0, -0.17, 0))
		if is_human:
			# Distinct sculpted bicep peak & tricep fullness
			_add_part(am, _sph(0.076 * w), m_uarm, Vector3(0, -0.16, 0.028), Vector3.ZERO, Vector3(0.95, 1.32, 0.96))
		var fa := Node3D.new()
		fa.position = Vector3(0, -0.33, 0)
		am.add_child(fa)
		_add_part(fa, _cyl(0.068 * w, 0.050 * w, 0.30), m_farm, Vector3(0, -0.15, 0))
		if is_human and bare_arms:
			# Forged wrist bracer cuff over bare muscular forearm
			_add_part(fa, _cyl(0.062 * w, 0.054 * w, 0.15), m_metal, Vector3(0, -0.21, 0))
			_add_part(fa, _cyl(0.064 * w, 0.064 * w, 0.025), m_trim, Vector3(0, -0.14, 0))
		if is_human:
			_add_part(fa, _sph(0.055 * w), m_skin, Vector3(0, -0.32, 0.01), Vector3.ZERO, Vector3(0.84, 1.12, 0.64))
			_add_part(fa, _cap(0.020 * w, 0.08), m_skin, Vector3(-side_a * 0.042 * w, -0.31, 0.03), Vector3(0, 0, side_a * 0.45))
		if side_a < 0.0:
			arm_l = am; forearm_l = fa
		else:
			arm_r = am; forearm_r = fa
	weapon_tip = Node3D.new()
	weapon_tip.position = Vector3(0, -0.36, 0.35)
	forearm_r.add_child(weapon_tip)


func _add_human_face(skin_col: Color, brow_col: Color, iris_col: Color, glow_e: float = 0.0) -> void:
	## Sculpted realistic human facial anatomy: nose bridge, ears, eyebrows, sclera/iris/pupil eyes & mouth.
	var m_skin := _mat(skin_col.darkened(0.04), 0.01, 0.86)
	var m_lip := _mat(skin_col.darkened(0.24).lerp(Color(0.62, 0.28, 0.26), 0.45), 0.02, 0.72)
	var m_brow := _mat(brow_col.darkened(0.15), 0.04, 0.88)
	var m_sclera := _mat(Color(0.94, 0.92, 0.90), 0.02, 0.25)
	var m_iris := _mat(iris_col, 0.08, 0.18, iris_col, glow_e)
	var m_pupil := _mat(Color(0.04, 0.04, 0.06), 0.05, 0.15)
	# Sculpted nose bridge & tip
	_add_part(head_pivot, _cyl(0.014, 0.026, 0.072), m_skin, Vector3(0, 0.215, 0.162), Vector3(-0.32, 0, 0), Vector3(0.9, 1.0, 1.1), false)
	# Left & Right Ears
	_add_part(head_pivot, _sph(0.036), m_skin, Vector3(-0.152, 0.225, -0.005), Vector3.ZERO, Vector3(0.42, 1.12, 0.78), false)
	_add_part(head_pivot, _sph(0.036), m_skin, Vector3(0.152, 0.225, -0.005), Vector3.ZERO, Vector3(0.42, 1.12, 0.78), false)
	# Eyebrow arches
	_add_part(head_pivot, _box(Vector3(0.056, 0.014, 0.016)), m_brow, Vector3(-0.056, 0.265, 0.156), Vector3(0, 0, 0.10), Vector3.ONE, false)
	_add_part(head_pivot, _box(Vector3(0.056, 0.014, 0.016)), m_brow, Vector3(0.056, 0.265, 0.156), Vector3(0, 0, -0.10), Vector3.ONE, false)
	# Realistic Human Eyes (Sclera + Iris + Pupil)
	for side in [-1.0, 1.0]:
		_add_part(head_pivot, _sph(0.028), m_sclera, Vector3(side * 0.056, 0.238, 0.146), Vector3.ZERO, Vector3(1.15, 0.76, 0.55), false)
		_add_part(head_pivot, _sph(0.017), m_iris, Vector3(side * 0.056, 0.238, 0.160), Vector3.ZERO, Vector3(1.0, 1.0, 0.45), false)
		if glow_e <= 0.1:
			_add_part(head_pivot, _sph(0.009), m_pupil, Vector3(side * 0.056, 0.238, 0.166), Vector3.ZERO, Vector3(1.0, 1.0, 0.4), false)
	# Subtle sculpted mouth/lips
	_add_part(head_pivot, _box(Vector3(0.058, 0.012, 0.016)), m_lip, Vector3(0, 0.152, 0.150), Vector3.ZERO, Vector3.ONE, false)


func _add_eyes(col: Color, energy: float) -> void:
	var em := _mat(col, 0.0, 0.2, col, energy)
	_add_part(head_pivot, _sph(0.036), em, Vector3(-0.075, 0.22, 0.175), Vector3.ZERO, Vector3.ONE, false)
	_add_part(head_pivot, _sph(0.036), em, Vector3(0.075, 0.22, 0.175), Vector3.ZERO, Vector3.ONE, false)


func _build_hair(style_idx: int, col: Color) -> void:
	if style_idx == 6: # Shaved
		return
	var mh := _mat(col, 0.06, 0.82, Color.BLACK, 0.0, "cloth")
	# Full cranial hair crown sitting cleanly above forehead & eyes with zero bald-spot clipping!
	_add_part(head_pivot, _sph(0.176), mh, Vector3(0, 0.278, -0.032), Vector3.ZERO, Vector3(0.96, 0.90, 0.96))
	_add_part(head_pivot, _sph(0.155), mh, Vector3(0, 0.335, -0.015), Vector3.ZERO, Vector3(0.95, 0.62, 0.94))
	# Temple sideburns framing the ears naturally
	_add_part(head_pivot, _cap(0.028, 0.12), mh, Vector3(-0.145, 0.245, 0.035), Vector3(0.12, 0, 0.08))
	_add_part(head_pivot, _cap(0.028, 0.12), mh, Vector3(0.145, 0.245, 0.035), Vector3(0.12, 0, -0.08))
	match style_idx:
		0: # Short Crop
			_add_part(head_pivot, _box(Vector3(0.26, 0.065, 0.11)), mh, Vector3(0, 0.365, 0.03), Vector3(0.22, 0, 0))
			_add_part(head_pivot, _box(Vector3(0.30, 0.13, 0.11)), mh, Vector3(0, 0.24, -0.135))
		1: # Long Flowing
			_add_part(head_pivot, _cyl(0.16, 0.23, 0.58), mh, Vector3(0, 0.02, -0.155), Vector3(0.16, 0, 0), Vector3(1.02, 1.0, 0.42))
			_add_part(head_pivot, _cap(0.045, 0.30), mh, Vector3(-0.152, 0.12, -0.01), Vector3(0, 0, 0.10))
			_add_part(head_pivot, _cap(0.045, 0.30), mh, Vector3(0.152, 0.12, -0.01), Vector3(0, 0, -0.10))
		2: # Battle Ponytail
			var clasp := _mat(Color(0.84, 0.68, 0.3), 0.85, 0.28)
			_add_part(head_pivot, _cyl(0.05, 0.05, 0.055), clasp, Vector3(0, 0.28, -0.195), Vector3(1.1, 0, 0))
			_add_part(head_pivot, _cyl(0.06, 0.095, 0.52), mh, Vector3(0, 0.09, -0.285), Vector3(0.42, 0, 0))
		3: # Spiky Warlock
			for s in [
				[Vector3(0, 0.44, -0.01), Vector3(-0.18, 0, 0)],
				[Vector3(-0.12, 0.41, -0.03), Vector3(-0.12, 0, 0.46)],
				[Vector3(0.12, 0.41, -0.03), Vector3(-0.12, 0, -0.46)],
				[Vector3(-0.09, 0.38, -0.13), Vector3(-0.45, 0, 0.28)],
				[Vector3(0.09, 0.38, -0.13), Vector3(-0.45, 0, -0.28)],
			]:
				_add_part(head_pivot, _cyl(0.01, 0.052, 0.20), mh, s[0], s[1])
		4: # Braided Crown
			var crown := TorusMesh.new()
			crown.inner_radius = 0.135
			crown.outer_radius = 0.185
			_add_part(head_pivot, crown, mh, Vector3(0, 0.355, -0.02))
			_add_part(head_pivot, _cap(0.038, 0.36), mh, Vector3(-0.142, 0.04, 0.03), Vector3(-0.10, 0, 0.08))
			_add_part(head_pivot, _cap(0.038, 0.36), mh, Vector3(0.142, 0.04, 0.03), Vector3(-0.10, 0, -0.08))
		5: # Mohawk Crest
			_add_part(head_pivot, _box(Vector3(0.065, 0.19, 0.32)), mh, Vector3(0, 0.425, -0.04), Vector3(-0.1, 0, 0))
			_add_part(head_pivot, _box(Vector3(0.06, 0.16, 0.18)), mh, Vector3(0, 0.27, -0.20), Vector3(-0.45, 0, 0))


func _build_beard(beard_idx: int, col: Color) -> void:
	if beard_idx <= 0:
		return
	var mb := _mat(col, 0.04, 0.92)
	match beard_idx:
		1: # Short Stubble (hugs jawline below lips)
			_add_part(head_pivot, _cap(0.072, 0.13), mb, Vector3(0, 0.115, 0.095), Vector3(0.28, 0, 0), Vector3(1.18, 0.72, 0.82))
		2: # Knight's Beard
			_add_part(head_pivot, _cyl(0.082, 0.032, 0.17), mb, Vector3(0, 0.075, 0.115), Vector3(0.16, 0, 0), Vector3(1.15, 1.0, 0.85))
			_add_part(head_pivot, _box(Vector3(0.13, 0.026, 0.04)), mb, Vector3(0, 0.166, 0.148))
		3: # Elder Full Beard
			_add_part(head_pivot, _cyl(0.095, 0.032, 0.28), mb, Vector3(0, 0.02, 0.115), Vector3(0.18, 0, 0), Vector3(1.15, 1.0, 0.85))
			_add_part(head_pivot, _box(Vector3(0.14, 0.03, 0.045)), mb, Vector3(0, 0.166, 0.152))


func _apply_costume_details(cid: String, col: Color, trim_c: Color, glow_c: Color, show_helm: bool) -> void:
	var m_trim := _mat(trim_c, 0.86, 0.26)
	var m_glow := _mat(glow_c, 0.18, 0.18, glow_c, 2.2)
	var m_dark := _mat(col.darkened(0.35), 0.55, 0.42)
	match cid:
		"archangel":
			# Sculpted Curved Layered Feathered 3D Archangel Wings (animated!) + Filigreed Golden Halo!
			_ensure_pbr_tex()
			var m_wing := _mat(Color(0.96, 0.92, 0.82), 0.18, 0.42, glow_c.lerp(Color(1.0, 0.9, 0.68), 0.6), 0.48, "cloth", true)
			var m_wing_inner := _mat(Color(0.88, 0.76, 0.50), 0.45, 0.38, glow_c, 0.32, "cloth", true)
			wing_l = Node3D.new(); wing_l.position = Vector3(-0.14, 0.50, -0.22); torso.add_child(wing_l)
			wing_r = Node3D.new(); wing_r.position = Vector3(0.14, 0.50, -0.22); torso.add_child(wing_r)
			for wi in [[-1.0, wing_l], [1.0, wing_r]]:
				var sd: float = float(wi[0])
				var wp: Node3D = wi[1]
				# Continuous arched golden pinion ridge seated flush along the wing's leading edge
				var spine_pts: Array = [
					[Vector3(sd * 0.14, 0.08, -0.04), Vector3(0.08, -sd * 0.28, -sd * 1.15), 0.30],
					[Vector3(sd * 0.38, 0.20, -0.13), Vector3(0.10, -sd * 0.32, -sd * 1.38), 0.32],
					[Vector3(sd * 0.64, 0.24, -0.22), Vector3(0.10, -sd * 0.36, -sd * 1.62), 0.32],
					[Vector3(sd * 0.88, 0.18, -0.31), Vector3(0.08, -sd * 0.40, -sd * 1.92), 0.28],
				]
				for sp_s in spine_pts:
					_add_part(wp, _cyl(0.022, 0.030, float(sp_s[2])), m_trim, sp_s[0], sp_s[1])
				# 7 primary curved sweeping flight feathers + 5 secondary gilded covert feathers!
				for f in 7:
					var u: float = float(f) / 6.0
					var fx: float = sd * lerpf(0.24, 0.92, u)
					var fy: float = lerpf(0.18, 0.25, sin(u * PI)) - u * 0.08
					var fz: float = -0.08 - u * 0.26
					var flen: float = lerpf(0.68, 1.08, sin(u * PI * 0.82 + 0.15))
					var frot := Vector3(0.12, -sd * (0.28 + u * 0.25), sd * lerpf(-0.92, -0.18, u))
					var fscl := Vector3(sd * flen, 1.05, 1.0)
					_add_part(wp, _feather_mesh, m_wing, Vector3(fx, fy, fz), frot, fscl, false)
				for f2 in 5:
					var u2: float = float(f2) / 4.0
					var fx2: float = sd * lerpf(0.18, 0.72, u2)
					var fy2: float = lerpf(0.14, 0.24, sin(u2 * PI)) - u2 * 0.04
					var fz2: float = -0.04 - u2 * 0.18
					var flen2: float = lerpf(0.42, 0.64, sin(u2 * PI * 0.8 + 0.2))
					var frot2 := Vector3(0.18, -sd * (0.22 + u2 * 0.20), sd * lerpf(-0.78, -0.24, u2))
					_add_part(wp, _feather_mesh, m_wing_inner, Vector3(fx2, fy2, fz2), frot2, Vector3(sd * flen2, 0.9, 1.0), false)
			# Delicate twin-ring filigreed celestial halo
			var halo := TorusMesh.new()
			halo.inner_radius = 0.205
			halo.outer_radius = 0.228
			halo.rings = 32
			_add_part(head_pivot, halo, m_trim, Vector3(0, 0.54, -0.02), Vector3(-0.08, 0, 0), Vector3.ONE, false)
			var halo_g := TorusMesh.new()
			halo_g.inner_radius = 0.195
			halo_g.outer_radius = 0.212
			halo_g.rings = 32
			_add_part(head_pivot, halo_g, _mat(glow_c, 0.1, 0.2, glow_c, 1.35), Vector3(0, 0.54, -0.02), Vector3(-0.08, 0, 0), Vector3.ONE, false)
		"blood_knight":
			for side in [-1.0, 1.0]:
				_add_part(torso, _cyl(0.01, 0.042, 0.22), m_trim, Vector3(side * 0.40, 0.62, 0), Vector3(0, 0, -side * 0.52))
			if show_helm:
				# Sculpted open-visor Blood Knight greathelm + swept crimson horns
				_add_part(head_pivot, _sph(0.20), m_dark, Vector3(0, 0.27, -0.02), Vector3.ZERO, Vector3(1.02, 0.78, 1.06))
				_add_part(head_pivot, _box(Vector3(0.036, 0.14, 0.04)), m_trim, Vector3(0, 0.23, 0.175))
				_add_part(head_pivot, _cyl(0.01, 0.04, 0.34), m_trim, Vector3(-0.18, 0.40, 0), Vector3(-0.15, 0, 0.55))
				_add_part(head_pivot, _cyl(0.01, 0.04, 0.34), m_trim, Vector3(0.18, 0.40, 0), Vector3(-0.15, 0, -0.55))
		"shadow_assassin":
			var m_scarf := _mat(trim_c, 0.05, 0.88, Color.BLACK, 0.0, "cloth")
			_add_part(torso, _cyl(0.22, 0.25, 0.12), m_scarf, Vector3(0, 0.59, 0.01), Vector3.ZERO, Vector3(1.04, 1.0, 0.84))
			if show_helm:
				_add_part(head_pivot, _sph(0.20), m_dark, Vector3(0, 0.27, -0.04), Vector3.ZERO, Vector3(1.04, 0.86, 1.08))
		"frostborne":
			# FIXED Costume (Picture 2): sleek grey wolf-pelt shoulder trim + sculpted open-face Nordic Viking frost helm!
			var m_wolf := _mat(Color(0.46, 0.52, 0.58), 0.04, 0.90, Color.BLACK, 0.0, "cloth")
			var m_fsteel := _mat(Color(0.32, 0.44, 0.56), 0.84, 0.28, Color.BLACK, 0.0, "metal")
			# Snug contoured wolf-fur collar around neck/shoulders (no giant white UFO lampshade!)
			_add_part(torso, _cyl(0.22, 0.27, 0.11), m_wolf, Vector3(0, 0.57, -0.02), Vector3.ZERO, Vector3(1.06, 1.0, 0.82))
			for side in [-1.0, 1.0]:
				_add_part(torso, _sph(0.11), m_wolf, Vector3(side * 0.26, 0.55, -0.04), Vector3.ZERO, Vector3(1.15, 0.72, 1.0))
				_add_part(torso, _cyl(0.012, 0.038, 0.22), m_glow, Vector3(side * 0.36, 0.64, -0.04), Vector3(0, 0, -side * 0.45))
			if show_helm:
				# Open-face steel Nordic Viking crown helm (keeps sculpted human face, eyes & beard visible!)
				_add_part(head_pivot, _sph(0.195), m_fsteel, Vector3(0, 0.285, -0.02), Vector3.ZERO, Vector3(1.02, 0.68, 1.05))
				_add_part(head_pivot, _cyl(0.192, 0.196, 0.055), m_trim, Vector3(0, 0.275, -0.01))
				_add_part(head_pivot, _box(Vector3(0.032, 0.11, 0.035)), m_trim, Vector3(0, 0.24, 0.18))
				for sd in [-1.0, 1.0]:
					_add_part(head_pivot, _cyl(0.01, 0.036, 0.26), m_trim, Vector3(sd * 0.19, 0.36, -0.01), Vector3(-0.12, 0, -sd * 0.65))
		"hellfire":
			for side in [-1.0, 1.0]:
				_add_part(torso, _sph(0.08), m_glow, Vector3(side * 0.36, 0.54, 0.05))
			if show_helm:
				_add_part(head_pivot, _sph(0.198), m_dark, Vector3(0, 0.275, -0.02), Vector3.ZERO, Vector3(1.02, 0.76, 1.05))
				_add_part(head_pivot, _cyl(0.012, 0.044, 0.36), m_glow, Vector3(-0.17, 0.40, 0), Vector3(-0.2, 0, 0.48))
				_add_part(head_pivot, _cyl(0.012, 0.044, 0.36), m_glow, Vector3(0.17, 0.40, 0), Vector3(-0.2, 0, -0.48))
		"royal_noble":
			var m_ermine := _mat(Color(0.76, 0.72, 0.66), 0.04, 0.90, Color.BLACK, 0.0, "cloth")
			_add_part(torso, _cyl(0.23, 0.27, 0.11), m_ermine, Vector3(0, 0.57, -0.02), Vector3.ZERO, Vector3(1.04, 1.0, 0.82))
			_add_part(head_pivot, _cyl(0.19, 0.19, 0.055), m_trim, Vector3(0, 0.34, 0))
			_add_part(head_pivot, _sph(0.036), m_glow, Vector3(0, 0.36, 0.185))
		"wildheart":
			var m_antler := _mat(Color(0.62, 0.52, 0.36), 0.1, 0.76, Color.BLACK, 0.0, "wood")
			_add_part(torso, _cyl(0.23, 0.28, 0.12), _mat(Color(0.14, 0.30, 0.16), 0.05, 0.92, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.57, -0.02), Vector3.ZERO, Vector3(1.04, 1.0, 0.84))
			_add_part(head_pivot, _cyl(0.012, 0.038, 0.42), m_antler, Vector3(-0.17, 0.40, 0), Vector3(0, 0, 0.52))
			_add_part(head_pivot, _cyl(0.012, 0.038, 0.42), m_antler, Vector3(0.17, 0.40, 0), Vector3(0, 0, -0.52))


func _build_ornate_staff(m_wood: Material, m_metal: Material, m_glow: Material, height_s: float = 1.85) -> void:
	# Carved oak shaft + iron/gold ferrules + 3 forged prongs holding faceted jewel — anchored via _weapon_root!
	var wr := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.22, 0, 0))
	_add_part(wr, _cyl(0.026, 0.033, height_s), m_wood, Vector3(0, 0.35, 0))
	for fy in [-0.30, 0.12, 0.60, 1.08]:
		_add_part(wr, _cyl(0.036, 0.036, 0.06), m_metal, Vector3(0, fy, 0))
	var top_y: float = 0.35 + height_s * 0.5 + 0.05
	for pi in 3:
		var pa: float = TAU * float(pi) / 3.0
		_add_part(wr, _cyl(0.008, 0.020, 0.22), m_metal, Vector3(cos(pa) * 0.075, top_y - 0.02, sin(pa) * 0.075), Vector3(-sin(pa) * 0.32, 0, cos(pa) * 0.32))
	var crys := CylinderMesh.new()
	crys.top_radius = 0.01; crys.bottom_radius = 0.09; crys.height = 0.14; crys.radial_segments = 6
	_add_part(wr, crys, m_glow, Vector3(0, top_y + 0.06, 0), Vector3.ZERO, Vector3.ONE, false)
	var crys2 := CylinderMesh.new()
	crys2.top_radius = 0.09; crys2.bottom_radius = 0.01; crys2.height = 0.11; crys2.radial_segments = 6
	_add_part(wr, crys2, m_glow, Vector3(0, top_y - 0.06, 0), Vector3.ZERO, Vector3.ONE, false)
	var ring_s := TorusMesh.new()
	ring_s.inner_radius = 0.11; ring_s.outer_radius = 0.128; ring_s.rings = 20
	_add_part(wr, ring_s, m_metal, Vector3(0, top_y, 0), Vector3(1.2, 0.4, 0), Vector3.ONE, false)
	weapon_tip.position = Vector3(0, -0.31 + top_y * cos(0.22), 0.05 + top_y * sin(0.22))


func _decorate_hero(cls_id: String, col: Color, glow: Color, include_class_helm: bool = true) -> void:
	var m_wood := _mat(Color(0.32, 0.20, 0.12), 0.06, 0.80, Color.BLACK, 0.0, "wood")
	var m_steel := _mat(Color(0.74, 0.78, 0.84), 0.90, 0.22, Color.BLACK, 0.0, "metal")
	var m_gold := _mat(Color(0.90, 0.74, 0.30), 0.90, 0.24, Color.BLACK, 0.0, "metal")
	var m_glow := _mat(glow, 0.22, 0.14, glow, 1.85)
	match cls_id:
		"sorcerer":
			if include_class_helm:
				_add_part(head_pivot, _cyl(0.05, 0.22, 0.36), _mat(col.darkened(0.2), 0.1, 0.78, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.39, -0.02))
				_add_part(head_pivot, _cyl(0.20, 0.21, 0.045), m_gold, Vector3(0, 0.28, -0.01))
			_build_ornate_staff(m_wood, m_gold, m_glow, 1.92)
		"rogue":
			if include_class_helm:
				_add_part(head_pivot, _sph(0.20), _mat(col.darkened(0.35), 0.08, 0.85, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.28, -0.04), Vector3.ZERO, Vector3(1.04, 0.86, 1.08))
			for arm_p in [forearm_r, forearm_l]:
				var wr := _weapon_root(arm_p, Vector3(0, -0.31, 0.04), Vector3(1.05, 0, 0))
				_add_part(wr, _cyl(0.018, 0.022, 0.24), m_wood, Vector3(0, 0.0, 0))
				_add_part(wr, _box(Vector3(0.18, 0.032, 0.05)), m_gold, Vector3(0, 0.12, 0))
				_add_part(wr, _cyl(0.006, 0.046, 0.56), m_steel, Vector3(0, 0.41, 0), Vector3.ZERO, Vector3(0.45, 1.0, 1.0))
			weapon_tip.position = Vector3(0, -0.62, 0.52)
		"druid":
			if include_class_helm:
				var m_fur := _mat(Color(0.28, 0.22, 0.17), 0.02, 0.95, Color.BLACK, 0.0, "cloth")
				var m_antler := _mat(Color(0.62, 0.52, 0.36), 0.1, 0.76, Color.BLACK, 0.0, "wood")
				_add_part(head_pivot, _sph(0.195), m_fur, Vector3(0, 0.28, -0.04), Vector3.ZERO, Vector3(1.02, 0.72, 1.04))
				_add_part(torso, _cyl(0.24, 0.28, 0.12), m_fur, Vector3(0, 0.57, -0.03), Vector3.ZERO, Vector3(1.04, 1.0, 0.84))
				_add_part(head_pivot, _cyl(0.014, 0.042, 0.44), m_antler, Vector3(-0.18, 0.40, 0), Vector3(0, 0, 0.52))
				_add_part(head_pivot, _cyl(0.014, 0.042, 0.44), m_antler, Vector3(0.18, 0.40, 0), Vector3(0, 0, -0.52))
				_add_part(head_pivot, _cyl(0.010, 0.028, 0.24), m_antler, Vector3(-0.30, 0.55, 0.04), Vector3(0.3, 0, 0.2))
				_add_part(head_pivot, _cyl(0.010, 0.028, 0.24), m_antler, Vector3(0.30, 0.55, 0.04), Vector3(0.3, 0, -0.2))
			_build_ornate_staff(m_wood, m_gold, m_glow, 1.82)
		"warlock":
			if include_class_helm:
				var m_horn := _mat(Color(0.2, 0.06, 0.26), 0.45, 0.4, glow, 0.6)
				_add_part(head_pivot, _cyl(0.012, 0.048, 0.40), m_horn, Vector3(-0.16, 0.38, 0), Vector3(-0.2, 0, 0.42))
				_add_part(head_pivot, _cyl(0.012, 0.048, 0.40), m_horn, Vector3(0.16, 0.38, 0), Vector3(-0.2, 0, -0.42))
			_add_part(forearm_r, _sph(0.15), m_glow, Vector3(0, -0.35, 0.22))
			_add_part(forearm_l, _box(Vector3(0.22, 0.28, 0.07)), _mat(Color(0.22, 0.08, 0.26), 0.25, 0.65), Vector3(0, -0.33, 0.14), Vector3(0.45, 0.2, 0))
			_add_part(forearm_l, _sph(0.075), m_glow, Vector3(0, -0.33, 0.18), Vector3.ZERO, Vector3.ONE, false)
			weapon_tip.position = Vector3(0, -0.35, 0.30)
		"paladin":
			if include_class_helm:
				_add_part(head_pivot, _sph(0.198), m_gold, Vector3(0, 0.28, -0.02), Vector3.ZERO, Vector3(1.02, 0.72, 1.05))
				_add_part(head_pivot, _box(Vector3(0.034, 0.13, 0.036)), m_gold, Vector3(0, 0.24, 0.18))
				var halo := TorusMesh.new()
				halo.inner_radius = 0.20; halo.outer_radius = 0.23
				_add_part(head_pivot, halo, m_glow, Vector3(0, 0.54, 0), Vector3.ZERO, Vector3.ONE, false)
			_add_part(forearm_l, _box(Vector3(0.1, 0.74, 0.52)), m_gold, Vector3(-0.14, -0.22, 0.14))
			_add_part(forearm_l, _box(Vector3(0.12, 0.48, 0.08)), m_glow, Vector3(-0.16, -0.22, 0.14))
			var wrp := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.92, 0, 0))
			_add_part(wrp, _cyl(0.030, 0.032, 0.88), m_gold, Vector3(0, 0.30, 0))
			_add_part(wrp, _sph(0.15), m_glow, Vector3(0, 0.78, 0))
			_add_part(wrp, _cyl(0.17, 0.17, 0.04), m_gold, Vector3(0, 0.78, 0))
			weapon_tip.position = Vector3(0, -0.75, 0.65)
		"spiritborn":
			if include_class_helm:
				_add_part(head_pivot, _box(Vector3(0.07, 0.30, 0.34)), m_glow, Vector3(0, 0.38, -0.04))
				_add_part(head_pivot, _cyl(0.19, 0.19, 0.05), m_gold, Vector3(0, 0.28, -0.01))
			var wrs := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.75, 0, 0))
			_add_part(wrs, _cyl(0.025, 0.026, 1.92), m_gold, Vector3(0, 0.22, 0))
			_add_part(wrs, _cyl(0.008, 0.065, 0.52), m_glow, Vector3(0, 1.24, 0), Vector3.ZERO, Vector3(0.45, 1.0, 1.0))
			_add_part(wrs, _cyl(0.055, 0.008, 0.40), m_glow, Vector3(0, -0.82, 0), Vector3.ZERO, Vector3(0.45, 1.0, 1.0))
			weapon_tip.position = Vector3(0, -0.90, 0.85)
		"necromancer":
			if include_class_helm:
				_add_part(head_pivot, _sph(0.20), _mat(Color(0.14, 0.16, 0.18), 0.1, 0.85, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.28, -0.04), Vector3.ZERO, Vector3(1.04, 0.86, 1.08))
			var wrn := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.42, 0, 0))
			_add_part(wrn, _cyl(0.028, 0.032, 1.98), _mat(Color(0.24, 0.26, 0.28), 0.65, 0.4, Color.BLACK, 0.0, "metal"), Vector3(0, 0.52, 0))
			_add_part(wrn, _box(Vector3(0.74, 0.10, 0.05)), m_glow, Vector3(-0.32, 1.46, 0.02), Vector3(0, 0, -0.22))
			_add_part(wrn, _box(Vector3(0.26, 0.09, 0.05)), m_steel, Vector3(-0.08, 1.48, 0.02))
			weapon_tip.position = Vector3(-0.26, 0.92, 0.62)
		"barbarian":
			if include_class_helm:
				_add_part(head_pivot, _sph(0.20), m_steel, Vector3(0, 0.275, -0.02), Vector3.ZERO, Vector3(1.04, 0.70, 1.06))
				_add_part(head_pivot, _cyl(0.012, 0.042, 0.30), _mat(Color(0.84, 0.8, 0.72), 0.1, 0.6), Vector3(-0.20, 0.35, 0), Vector3(0, 0, 0.68))
				_add_part(head_pivot, _cyl(0.012, 0.042, 0.30), _mat(Color(0.84, 0.8, 0.72), 0.1, 0.6), Vector3(0.20, 0.35, 0), Vector3(0, 0, -0.68))
			# FIXED Barbarian Double-Bit Battleaxe: 100% bolted to shaft via _weapon_root (ZERO detached floating blade!)
			var wrb := _weapon_root(forearm_r, Vector3(0, -0.32, 0.05), Vector3(0.88, 0, 0))
			_add_part(wrb, _cyl(0.036, 0.040, 1.42), m_wood, Vector3(0, 0.42, 0))
			_add_part(wrb, _sph(0.055), m_gold, Vector3(0, -0.30, 0)) # weighted bronze pommel
			_add_part(wrb, _cyl(0.052, 0.052, 0.14), m_gold, Vector3(0, 0.96, 0)) # forged axe collar
			# Twin forged crescent battleaxe blades bolted flush into the collar!
			_add_part(wrb, _box(Vector3(0.58, 0.34, 0.065)), m_steel, Vector3(0, 0.96, 0))
			_add_part(wrb, _box(Vector3(0.68, 0.22, 0.032)), m_steel, Vector3(0, 0.96, 0)) # keen honed cutting edge
			_add_part(wrb, _cyl(0.010, 0.042, 0.24), m_steel, Vector3(0, 1.24, 0)) # top spear spike
			weapon_tip.position = Vector3(0, -0.88, 0.78)
		"monk":
			# Golden monastic prayer-bead necklace draped across muscular bare chest!
			for bi in 9:
				var ba: float = lerpf(-0.95, 0.95, float(bi) / 8.0)
				_add_part(torso, _sph(0.042), m_wood if bi % 2 == 0 else m_gold, Vector3(sin(ba) * 0.24, 0.44 - cos(ba) * 0.16, 0.175 + cos(ba) * 0.04))
			if include_class_helm:
				_add_part(head_pivot, _cyl(0.194, 0.196, 0.045), m_gold, Vector3(0, 0.30, -0.01))
				_add_part(head_pivot, _sph(0.036), m_glow, Vector3(0, 0.31, 0.19), Vector3.ZERO, Vector3.ONE, false)
			# Twin-tipped Dragon Quarterstaff + glowing chi hand wraps!
			var wrm := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.55, 0, 0))
			_add_part(wrm, _cyl(0.028, 0.028, 2.02), m_wood, Vector3(0, 0.25, 0))
			_add_part(wrm, _cyl(0.038, 0.038, 0.14), m_gold, Vector3(0, 1.18, 0))
			_add_part(wrm, _cyl(0.038, 0.038, 0.14), m_gold, Vector3(0, -0.68, 0))
			_add_part(wrm, _sph(0.075), m_glow, Vector3(0, 1.28, 0), Vector3.ZERO, Vector3.ONE, false)
			_add_part(wrm, _sph(0.065), m_glow, Vector3(0, -0.78, 0), Vector3.ZERO, Vector3.ONE, false)
			_add_part(forearm_l, _sph(0.095), m_glow, Vector3(0, -0.32, 0.06), Vector3.ZERO, Vector3.ONE, false)
			weapon_tip.position = Vector3(0, -0.78, 0.88)
		"demon_hunter":
			var m_scarf_dh := _mat(Color(0.62, 0.08, 0.12), 0.05, 0.88, Color.BLACK, 0.0, "cloth")
			_add_part(torso, _cyl(0.22, 0.26, 0.12), m_scarf_dh, Vector3(0, 0.57, 0.01), Vector3.ZERO, Vector3(1.05, 1.0, 0.86))
			if include_class_helm:
				_add_part(head_pivot, _sph(0.205), _mat(Color(0.10, 0.09, 0.12), 0.08, 0.86, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.28, -0.04), Vector3.ZERO, Vector3(1.05, 0.88, 1.08))
			# Twin hand-anchored Dark-Steel Hand-Crossbows with glowing ember bolts!
			var m_cbow := _mat(Color(0.20, 0.19, 0.24), 0.86, 0.30, Color.BLACK, 0.0, "metal")
			for arm_c in [forearm_r, forearm_l]:
				var wrc := _weapon_root(arm_c, Vector3(0, -0.31, 0.06), Vector3(1.25, 0, 0))
				_add_part(wrc, _box(Vector3(0.055, 0.42, 0.075)), m_cbow, Vector3(0, 0.16, 0))
				_add_part(wrc, _box(Vector3(0.42, 0.048, 0.045)), m_steel, Vector3(0, 0.34, 0))
				_add_part(wrc, _cyl(0.008, 0.016, 0.36), m_glow, Vector3(0, 0.38, 0.04), Vector3.ZERO, Vector3.ONE, false)
			weapon_tip.position = Vector3(0, -0.58, 0.62)
		"blood_knight":
			if include_class_helm:
				var m_bk := _mat(Color(0.22, 0.05, 0.08), 0.84, 0.28, Color.BLACK, 0.0, "metal")
				_add_part(head_pivot, _sph(0.20), m_bk, Vector3(0, 0.28, -0.02), Vector3.ZERO, Vector3(1.02, 0.76, 1.06))
				_add_part(head_pivot, _box(Vector3(0.032, 0.13, 0.038)), m_gold, Vector3(0, 0.23, 0.18))
				for sd in [-1.0, 1.0]:
					_add_part(head_pivot, _cyl(0.010, 0.038, 0.32), m_glow, Vector3(sd * 0.17, 0.39, 0), Vector3(-0.18, 0, -sd * 0.52))
			# Towering Crimson Blood Halberd anchored cleanly to right hand!
			var wrk := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.68, 0, 0))
			_add_part(wrk, _cyl(0.030, 0.034, 2.08), _mat(Color(0.18, 0.15, 0.18), 0.82, 0.32, Color.BLACK, 0.0, "metal"), Vector3(0, 0.56, 0))
			_add_part(wrk, _sph(0.068), m_glow, Vector3(0, 1.38, 0), Vector3.ZERO, Vector3.ONE, false)
			_add_part(wrk, _box(Vector3(0.42, 0.44, 0.048)), m_glow, Vector3(0.18, 1.44, 0))
			_add_part(wrk, _box(Vector3(0.24, 0.14, 0.045)), m_steel, Vector3(-0.14, 1.48, 0))
			_add_part(wrk, _cyl(0.008, 0.052, 0.48), m_steel, Vector3(0, 1.82, 0))
			weapon_tip.position = Vector3(0, -0.92, 1.05)
		"ronin":
			if include_class_helm:
				# Lacquered Samurai Kabuto helm + golden crescent Kuwagata crest!
				var m_kab := _mat(Color(0.14, 0.14, 0.20), 0.78, 0.32, Color.BLACK, 0.0, "metal")
				_add_part(head_pivot, _sph(0.20), m_kab, Vector3(0, 0.28, -0.02), Vector3.ZERO, Vector3(1.06, 0.72, 1.08))
				_add_part(head_pivot, _cyl(0.22, 0.25, 0.07), m_kab, Vector3(0, 0.21, -0.04))
				for sd in [-1.0, 1.0]:
					_add_part(head_pivot, _box(Vector3(0.028, 0.24, 0.018)), m_gold, Vector3(sd * 0.10, 0.42, 0.14), Vector3(0.12, 0, -sd * 0.58))
			# Gleaming Curved Odachi Katana with wrapped hilt, golden tsuba & azure spirit edge!
			var wrr := _weapon_root(forearm_r, Vector3(0, -0.31, 0.05), Vector3(0.95, 0, 0))
			_add_part(wrr, _cyl(0.022, 0.024, 0.38), _mat(Color(0.32, 0.08, 0.10), 0.08, 0.85, Color.BLACK, 0.0, "cloth"), Vector3(0, -0.06, 0))
			_add_part(wrr, _cyl(0.085, 0.085, 0.022), m_gold, Vector3(0, 0.14, 0))
			_add_part(wrr, _box(Vector3(0.028, 1.28, 0.068)), m_steel, Vector3(0, 0.78, 0.01), Vector3(-0.04, 0, 0))
			_add_part(wrr, _box(Vector3(0.014, 1.24, 0.022)), m_glow, Vector3(0, 0.78, 0.048), Vector3(-0.04, 0, 0), Vector3.ONE, false)
			weapon_tip.position = Vector3(0, -0.92, 0.86)


func get_weapon_tip_pos() -> Vector3:
	if weapon_tip != null and is_inside_tree():
		return weapon_tip.global_position
	return global_position + Vector3(0, 1.3, 0)


func trigger_recoil() -> void:
	_recoil = 1.0


func set_flash(on: bool) -> void:
	if on == _cur_flash:
		return
	_cur_flash = on
	for i in _meshes.size():
		var mi: MeshInstance3D = _meshes[i]
		mi.material_override = _flash_mat if on else _base_mats[i]


## Real procedural 3D animation blender!
## mode: "idle" | "run" | "melee" | "cast_proj" | "cast_nova" | "spin" | "leap" | "charge" | "dodge" | "windup"
func animate(delta: float, mode: String, prog: float = 0.0, speed_ratio: float = 1.0) -> void:
	_anim_t += delta * (1.0 + speed_ratio * 0.45 if mode == "run" else 1.0)
	_recoil = move_toward(_recoil, 0.0, delta * 5.5)

	# Default neutral targets
	var hips_y: float = 0.92
	var hips_rx: float = 0.0
	var hips_ry: float = 0.0
	var torso_rx: float = 0.0
	var torso_ry: float = 0.0
	var leg_l_rx: float = 0.0
	var shin_l_rx: float = 0.0
	var leg_r_rx: float = 0.0
	var shin_r_rx: float = 0.0
	var arm_l_rx: float = -0.12
	var arm_l_rz: float = 0.12
	var fore_l_rx: float = -0.35
	var arm_r_rx: float = -0.22
	var arm_r_rz: float = -0.12
	var fore_r_rx: float = -0.45
	var cape_rx: float = 0.14 + sin(_anim_t * 2.5) * 0.06
	var head_rx: float = 0.0
	var head_ry: float = 0.0

	match mode:
		"idle":
			var br: float = sin(_anim_t * 2.4)
			hips_y = 0.92 + br * 0.022
			torso_rx = 0.03 + br * 0.018
			head_ry = sin(_anim_t * 0.85) * 0.14
			head_rx = sin(_anim_t * 1.4) * 0.04
			arm_r_rx = -0.24 + br * 0.045
			arm_l_rx = -0.15 - br * 0.038
		"run":
			var ph: float = _anim_t * 9.5
			var s: float = sin(ph)
			hips_y = 0.9 + absf(cos(ph)) * 0.1
			torso_rx = 0.24
			torso_ry = s * 0.16
			leg_l_rx = s * 0.85
			shin_l_rx = maxf(0.0, -cos(ph)) * 0.85
			leg_r_rx = -s * 0.85
			shin_r_rx = maxf(0.0, cos(ph)) * 0.85
			arm_l_rx = -s * 0.65 - 0.15
			fore_l_rx = -0.55
			arm_r_rx = s * 0.45 - 0.28
			fore_r_rx = -0.55
			cape_rx = 0.62 + sin(ph * 1.3) * 0.16
		"melee":
			# Dramatic windup -> explosive full-torso cleave -> follow-through
			var k: float = clampf(prog, 0.0, 1.0)
			if k < 0.28:
				var u: float = k / 0.28
				torso_ry = lerpf(0.0, -0.85, u)
				torso_rx = lerpf(0.0, -0.12, u)
				arm_r_rx = lerpf(-0.25, -2.05, u)
				arm_r_rz = lerpf(-0.12, -0.55, u)
				fore_r_rx = -0.3
			else:
				var u: float = (k - 0.28) / 0.72
				var sw: float = 1.0 - pow(1.0 - u, 3.0)
				torso_ry = lerpf(-0.85, 1.15, sw)
				torso_rx = lerpf(-0.12, 0.32, sw)
				arm_r_rx = lerpf(-2.05, -0.15, sw)
				arm_r_rz = lerpf(-0.55, 0.75, sw)
				fore_r_rx = lerpf(-0.3, -0.75, sw)
				arm_l_rx = 0.35 * sw
				cape_rx = 0.55
		"cast_proj":
			# Raise staff/cast hand high, gather power, thrust forward sharply!
			var k: float = clampf(prog, 0.0, 1.0)
			var thrust: float = sin(k * PI)
			torso_rx = lerpf(-0.16, 0.26, k)
			torso_ry = lerpf(-0.4, 0.35, k)
			arm_r_rx = lerpf(-2.2, -1.35, k) - thrust * 0.2
			arm_r_rz = -0.18
			fore_r_rx = lerpf(-0.6, -0.08, thrust)
			arm_l_rx = -0.85 * thrust
			arm_l_rz = 0.45 * thrust
			cape_rx = 0.45 + thrust * 0.3
		"cast_nova":
			# Both arms raised skyward channeling energy, then slammed outward!
			var k: float = clampf(prog, 0.0, 1.0)
			if k < 0.4:
				var u: float = k / 0.4
				hips_y = 0.92 + u * 0.14
				torso_rx = -0.22 * u
				head_rx = -0.28 * u
				arm_r_rx = lerpf(-0.3, -2.65, u)
				arm_l_rx = lerpf(-0.3, -2.65, u)
				arm_r_rz = -0.35 * u
				arm_l_rz = 0.35 * u
			else:
				var u: float = (k - 0.4) / 0.6
				var slam: float = sin(u * PI)
				hips_y = 0.92 - slam * 0.12
				torso_rx = 0.28 * slam
				arm_r_rx = lerpf(-2.65, -0.8, u)
				arm_l_rx = lerpf(-2.65, -0.8, u)
				arm_r_rz = -1.2 * slam
				arm_l_rz = 1.2 * slam
			cape_rx = 0.72
		"spin":
			_spin_angle += delta * 17.0
			hips_ry = _spin_angle
			torso_rx = 0.18
			arm_r_rx = -1.45
			arm_r_rz = -1.1
			arm_l_rx = -1.45
			arm_l_rz = 1.1
			cape_rx = 0.95
		"leap":
			var k: float = clampf(prog, 0.0, 1.0)
			hips_y = 0.92 + sin(k * PI) * 2.8
			torso_rx = lerpf(-0.2, 0.55, k)
			arm_r_rx = lerpf(-2.7, -0.35, k)
			arm_l_rx = lerpf(-2.2, 0.25, k)
			leg_l_rx = -0.75 * sin(k * PI)
			shin_l_rx = 1.15 * sin(k * PI)
			leg_r_rx = 0.45 * sin(k * PI)
			cape_rx = 1.15
		"charge":
			hips_y = 0.78
			torso_rx = 0.62
			arm_l_rx = -1.35
			arm_r_rx = 0.55
			var ph: float = _anim_t * 16.0
			leg_l_rx = sin(ph) * 0.95
			leg_r_rx = -sin(ph) * 0.95
			cape_rx = 1.05
		"dodge":
			var k: float = clampf(prog, 0.0, 1.0)
			hips_y = 0.72 + sin(k * PI) * 0.45
			hips_rx = k * TAU # full forward somersault roll!
			leg_l_rx = -1.1
			shin_l_rx = 1.4
			leg_r_rx = -1.1
			shin_r_rx = 1.4
			arm_l_rx = -1.2
			arm_r_rx = -1.2
		"windup":
			# Enemy telegraphed overhead weapon raise
			var k: float = clampf(prog, 0.0, 1.0)
			torso_rx = -0.25 * k
			torso_ry = -0.55 * k
			arm_r_rx = lerpf(-0.3, -2.55, k)
			arm_r_rz = -0.35 * k
			arm_l_rx = -0.6 * k

	# Seated riding posture + galloping 3D Mount animation when mounted!
	if _is_mounted and mount_root != null:
		var gal: bool = (mode == "run" or mode == "charge")
		var mph: float = _anim_t * (12.5 if gal else 2.2)
		var bounce: float = absf(sin(mph)) * (0.11 if gal else 0.015)
		hips_y = 1.56 + bounce
		leg_l_rx = -0.62
		leg_r_rx = -0.62
		shin_l_rx = 0.78
		shin_r_rx = 0.78
		leg_l.rotation.z = lerpf(leg_l.rotation.z, 0.42, minf(1.0, delta * 16.0))
		leg_r.rotation.z = lerpf(leg_r.rotation.z, -0.42, minf(1.0, delta * 16.0))
		mount_root.position.y = bounce * 0.75
		mount_root.rotation.x = sin(mph) * (0.06 if gal else 0.0)
		for li in _mount_legs.size():
			var lph: float = mph + (0.45 if li == 1 else (PI if li == 2 else (PI + 0.45 if li == 3 else 0.0)))
			(_mount_legs[li] as Node3D).rotation.x = sin(lph) * (0.82 if gal else 0.0)
		if _mount_head != null:
			_mount_head.rotation.x = sin(mph) * (0.14 if gal else 0.04)
		if _mount_tail != null:
			_mount_tail.rotation.y = sin(mph * 0.7) * (0.38 if gal else 0.14)
		for wi in _mount_wings.size():
			var wsd: float = -1.0 if wi == 0 else 1.0
			(_mount_wings[wi] as Node3D).rotation.z = wsd * sin(_anim_t * (7.2 if gal else 2.6)) * (0.42 if gal else 0.16)
	else:
		leg_l.rotation.z = lerpf(leg_l.rotation.z, 0.0, minf(1.0, delta * 16.0))
		leg_r.rotation.z = lerpf(leg_r.rotation.z, 0.0, minf(1.0, delta * 16.0))

	# Apply hit stagger recoil
	torso_rx -= _recoil * 0.38
	if mode != "spin":
		_spin_angle = 0.0

	var sm: float = minf(1.0, delta * 22.0)
	hips.position.y = lerpf(hips.position.y, hips_y, sm)
	hips.rotation.x = hips_rx if mode == "dodge" else lerpf(hips.rotation.x, hips_rx, sm)
	hips.rotation.y = hips_ry if mode == "spin" else lerpf(hips.rotation.y, hips_ry, sm)
	torso.rotation.x = lerpf(torso.rotation.x, torso_rx, sm)
	torso.rotation.y = lerpf(torso.rotation.y, torso_ry, sm)
	head_pivot.rotation.x = lerpf(head_pivot.rotation.x, head_rx, sm)
	head_pivot.rotation.y = lerpf(head_pivot.rotation.y, head_ry, sm)
	cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, cape_rx, sm)
	if wing_l != null and wing_r != null:
		var wbeat: float = sin(_anim_t * (5.2 if mode == "run" else 2.2)) * (0.24 if mode == "run" else 0.11)
		wing_l.rotation.y = lerpf(wing_l.rotation.y, wbeat, sm)
		wing_r.rotation.y = lerpf(wing_r.rotation.y, -wbeat, sm)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, leg_l_rx, sm)
	shin_l.rotation.x = lerpf(shin_l.rotation.x, shin_l_rx, sm)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, leg_r_rx, sm)
	shin_r.rotation.x = lerpf(shin_r.rotation.x, shin_r_rx, sm)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, arm_l_rx, sm)
	arm_l.rotation.z = lerpf(arm_l.rotation.z, arm_l_rz, sm)
	forearm_l.rotation.x = lerpf(forearm_l.rotation.x, fore_l_rx, sm)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, arm_r_rx, sm)
	arm_r.rotation.z = lerpf(arm_r.rotation.z, arm_r_rz, sm)
	forearm_r.rotation.x = lerpf(forearm_r.rotation.x, fore_r_rx, sm)


func apply_equipment_visuals(equipment: Dictionary) -> void:
	## Visually updates 3D weapon rune-glow and chest/pauldron rarity crest based on equipped gear.
	if torso == null or weapon_tip == null:
		return
	var old_w = weapon_tip.get_node_or_null("EquipWeaponGlow")
	if old_w != null:
		old_w.queue_free()
	var old_c = torso.get_node_or_null("EquipArmorCrest")
	if old_c != null:
		old_c.queue_free()
	var wp = equipment.get("weapon", null)
	if wp is Dictionary and int(wp.get("rarity", 0)) >= 1:
		var wr: int = clampi(int(wp.get("rarity", 1)), 0, Items.RARITY_COLORS.size() - 1)
		var wcol: Color = Items.RARITY_COLORS[wr]
		var wm := MeshInstance3D.new()
		wm.name = "EquipWeaponGlow"
		wm.mesh = _sph(0.08 + wr * 0.025)
		wm.material_override = _mat(wcol, 0.2, 0.2, wcol, 1.4 + wr * 0.9)
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weapon_tip.add_child(wm)
	var ch = equipment.get("chest", null)
	if ch is Dictionary and int(ch.get("rarity", 0)) >= 2:
		var cr: int = clampi(int(ch.get("rarity", 2)), 0, Items.RARITY_COLORS.size() - 1)
		var ccol: Color = Items.RARITY_COLORS[cr]
		var cm := MeshInstance3D.new()
		cm.name = "EquipArmorCrest"
		cm.mesh = _box(Vector3(0.24, 0.16, 0.06))
		cm.position = Vector3(0.0, 0.44, 0.19)
		cm.material_override = _mat(ccol, 0.72, 0.28, ccol, 0.9 + cr * 0.55)
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		torso.add_child(cm)

