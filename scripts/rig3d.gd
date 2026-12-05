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

static var _pbr_ready: bool = false
static var _pbr_tex: Dictionary = {}
static var _pbr_norm: Dictionary = {}
static var _feather_mesh: ArrayMesh = null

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


func _mat(col: Color, metallic: float = 0.15, rough: float = 0.62, emit: Color = Color.BLACK, emit_e: float = 0.0, pbr_kind: String = "") -> StandardMaterial3D:
	_ensure_pbr_tex()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = rough
	var pk: String = pbr_kind
	if pk == "" and emit_e <= 0.1:
		if metallic >= 0.42:
			pk = "metal"
		elif rough >= 0.85:
			pk = "cloth"
	if pk != "" and _pbr_tex.has(pk):
		m.albedo_texture = _pbr_tex[pk]
		m.normal_enabled = true
		m.normal_texture = _pbr_norm[pk]
		m.normal_scale = 1.15 if pk == "metal" else (0.95 if pk in ["cloth", "wood"] else 0.4)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.8, 1.8, 1.8) if pk != "wood" else Vector3(2.2, 0.9, 2.2)
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_meshes.append(mi)
	_base_mats.append(mat)
	return mi


func _cap(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 14
	m.rings = 6
	return m


func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = 14
	return m


func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _box(sz: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = sz
	return m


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
	_init_skeleton(col, skin, glow_c, h_scale, bool(body_def["slender"]), float(body_def["w"]), trim_c, cloak_c, true)

	# Apply physical Muscle / Bulk proportions to torso, arms & legs
	var mt: float = float(mus_def["torso"])
	var ml: float = float(mus_def["limb"])
	torso.scale = Vector3(mt, 1.0 + (mt - 1.0) * 0.25, mt)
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

	# Custom Hair & Beard (hair always shown when helm is hidden, or underneath open circlets)
	var show_helm: bool = bool(app["show_helm"])
	if not show_helm or String(cost["id"]) in ["archangel", "royal_noble", "wildheart"]:
		_build_hair(int(app["hair_style"]), hcol)
	_build_beard(int(app["beard"]), hcol)

	# Costume silhouette details + class weapons
	_apply_costume_details(String(cost["id"]), col, trim_c, glow_c, show_helm)
	_decorate_hero(cls_id, col, glow_c, show_helm and String(cost["id"]) == "default")


func build_enemy(kind: String, scale_mult: float = 1.0, boss_col: Color = Color.WHITE, eye_col: Color = Color(1.0, 0.2, 0.15)) -> void:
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
				# rusted broadsword + kite shield
				var blade_m := _mat(Color(0.55, 0.56, 0.6), 0.8, 0.35)
				_add_part(forearm_r, _box(Vector3(0.06, 0.85, 0.12)), blade_m, Vector3(0, -0.58, 0.22), Vector3(0.75, 0, 0))
				_add_part(forearm_r, _box(Vector3(0.28, 0.06, 0.08)), _mat(Color(0.35, 0.25, 0.15), 0.5, 0.5), Vector3(0, -0.26, 0.06))
				_add_part(forearm_l, _box(Vector3(0.08, 0.58, 0.44)), _mat(Color(0.32, 0.22, 0.14), 0.35, 0.65), Vector3(-0.12, -0.25, 0.12))
			else:
				# bone recurve bow
				_add_part(forearm_l, _cyl(0.028, 0.028, 1.05), _mat(Color(0.45, 0.32, 0.18), 0.1, 0.7), Vector3(0, -0.3, 0.18), Vector3(0.2, 0, 0))
				weapon_tip.position = Vector3(0, -0.3, 0.35)
		"ghoul":
			var flesh := Color(0.38, 0.48, 0.3)
			_init_skeleton(flesh.darkened(0.25), flesh, Color(0.85, 0.95, 0.2), scale_mult * 0.92, true)
			torso.rotation.x = 0.38 # hunched feral posture
			_add_eyes(Color(0.95, 0.95, 0.2), 2.4)
			var claw_m := _mat(Color(0.65, 0.16, 0.14), 0.2, 0.5)
			_add_part(forearm_r, _cyl(0.01, 0.04, 0.35), claw_m, Vector3(0, -0.45, 0.1), Vector3(0.5, 0, 0))
			_add_part(forearm_l, _cyl(0.01, 0.04, 0.35), claw_m, Vector3(0, -0.45, 0.1), Vector3(0.5, 0, 0))
		"brute":
			var hide := Color(0.45, 0.24, 0.2)
			_init_skeleton(Color(0.25, 0.2, 0.18), hide, Color(1.0, 0.6, 0.15), scale_mult * 1.48, false)
			torso.scale = Vector3(1.32, 1.12, 1.28)
			_add_eyes(Color(1.0, 0.65, 0.15), 2.4)
			# massive iron cleaver
			_add_part(forearm_r, _cyl(0.04, 0.04, 0.9), _mat(Color(0.32, 0.2, 0.12), 0.1, 0.8), Vector3(0, -0.5, 0.2), Vector3(0.7, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.08, 0.72, 0.36)), _mat(Color(0.5, 0.48, 0.5), 0.78, 0.38), Vector3(0, -0.82, 0.46), Vector3(0.7, 0, 0))
		"cultist":
			var robe := Color(0.34, 0.12, 0.42)
			_init_skeleton(robe, Color(0.15, 0.12, 0.18), Color(0.9, 0.3, 1.0), scale_mult, false)
			_add_eyes(Color(1.0, 0.35, 1.0), 3.0)
			# hooded cowl
			_add_part(head_pivot, _cyl(0.04, 0.28, 0.48), _mat(robe.darkened(0.25), 0.05, 0.85), Vector3(0, 0.35, -0.02))
			# occult staff
			_add_part(forearm_r, _cyl(0.028, 0.032, 1.65), _mat(Color(0.22, 0.16, 0.14), 0.1, 0.8), Vector3(0, -0.2, 0.18), Vector3(0.25, 0, 0))
			_add_part(forearm_r, _sph(0.13), _mat(Color(0.9, 0.3, 1.0), 0.2, 0.2, Color(0.9, 0.3, 1.0), 3.2), Vector3(0, 0.58, 0.38))
			weapon_tip.position = Vector3(0, 0.58, 0.38)
		"boss":
			var bc: Color = boss_col.lerp(Color(0.22, 0.18, 0.2), 0.45)
			_init_skeleton(bc, Color(0.84, 0.8, 0.72), eye_col, scale_mult * 2.05, false)
			_add_eyes(eye_col, 3.8)
			# spiked obsidian-gold crown
			var crown_m := _mat(Color(0.86, 0.68, 0.25), 0.85, 0.28, eye_col, 0.5)
			_add_part(head_pivot, _cyl(0.22, 0.24, 0.14), crown_m, Vector3(0, 0.38, 0))
			for i in 5:
				var a: float = TAU * i / 5.0
				_add_part(head_pivot, _cyl(0.01, 0.045, 0.28), crown_m, Vector3(cos(a) * 0.2, 0.52, sin(a) * 0.2))
			# colossal runeblade / warscythe
			_add_part(forearm_r, _cyl(0.04, 0.045, 1.85), _mat(Color(0.22, 0.18, 0.2), 0.7, 0.35), Vector3(0, -0.25, 0.2), Vector3(0.55, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.07, 0.92, 0.24)), _mat(eye_col, 0.7, 0.25, eye_col, 2.2), Vector3(0, -0.95, 0.68), Vector3(0.55, 0, 0))
		"npc_rowan":
			var robe := Color(0.28, 0.16, 0.14)
			var sk_r := Color(0.84, 0.68, 0.56)
			_init_skeleton(robe, sk_r, Color(1.0, 0.72, 0.28), 1.04, false, 0.94, Color(0.76, 0.60, 0.30), Color(0.20, 0.11, 0.10), true)
			_add_human_face(sk_r, Color(0.76, 0.74, 0.70), Color(0.32, 0.44, 0.54), 0.0)
			_build_hair(0, Color(0.78, 0.76, 0.72))
			_build_beard(3, Color(0.78, 0.76, 0.72))
			# deep scholar cowl + brass lantern staff
			_add_part(head_pivot, _cyl(0.08, 0.26, 0.42), _mat(robe.darkened(0.3), 0.04, 0.92), Vector3(0, 0.36, -0.06))
			_add_part(forearm_r, _cyl(0.026, 0.03, 1.9), _mat(Color(0.32, 0.22, 0.14), 0.1, 0.85), Vector3(0, 0.05, 0.22))
			_add_part(forearm_r, _cyl(0.11, 0.11, 0.22), _mat(Color(0.32, 0.25, 0.16), 0.8, 0.35), Vector3(0, 0.96, 0.22))
			_add_part(forearm_r, _sph(0.09), _mat(Color(1.0, 0.78, 0.32), 0.0, 0.2, Color(1.0, 0.72, 0.22), 2.2), Vector3(0, 0.96, 0.22))
		"npc_varek":
			# Blacksmith Varek: muscular human smith, leather apron, short dark hair, knight beard & hammer
			var leather := Color(0.24, 0.15, 0.10)
			var sk_v := Color(0.78, 0.60, 0.46)
			_init_skeleton(leather, sk_v, Color(1.0, 0.45, 0.12), 1.10, false, 1.06, Color(0.62, 0.48, 0.26), Color(0.16, 0.10, 0.07), true)
			torso.scale = Vector3(1.16, 1.04, 1.12)
			_add_human_face(sk_v, Color(0.18, 0.13, 0.10), Color(0.38, 0.24, 0.14), 0.0)
			_build_hair(0, Color(0.18, 0.13, 0.10))
			_build_beard(2, Color(0.18, 0.13, 0.10))
			_add_part(forearm_r, _cyl(0.03, 0.032, 0.85), _mat(Color(0.32, 0.2, 0.12), 0.1, 0.85), Vector3(0, -0.45, 0.2), Vector3(0.75, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.34, 0.18, 0.18)), _mat(Color(0.38, 0.36, 0.4), 0.88, 0.32), Vector3(0, -0.78, 0.52), Vector3(0.75, 0, 0))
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
			_add_part(forearm_r, _box(Vector3(0.06, 0.95, 0.11)), _mat(Color(0.78, 0.82, 0.88), 0.9, 0.22), Vector3(0, -0.56, 0.34), Vector3(0.72, 0, 0))
		"npc_isolde":
			# Sister Isolde: ivory & gold cathedral vestments, golden hair, gilded circlet & holy staff
			var ivory := Color(0.74, 0.7, 0.62)
			var sk_i := Color(0.90, 0.78, 0.68)
			_init_skeleton(ivory, sk_i, Color(1.0, 0.92, 0.58), 0.97, true, 0.84, Color(0.88, 0.74, 0.34), Color(0.62, 0.56, 0.46), true)
			_add_human_face(sk_i, Color(0.82, 0.68, 0.38), Color(0.34, 0.56, 0.74), 0.0)
			_build_hair(1, Color(0.82, 0.68, 0.38))
			_add_part(head_pivot, _cyl(0.18, 0.18, 0.05), _mat(Color(0.90, 0.76, 0.36), 0.85, 0.28), Vector3(0, 0.32, 0))
			_add_part(forearm_r, _cyl(0.036, 0.044, 1.75), _mat(Color(0.78, 0.64, 0.32), 0.82, 0.3), Vector3(0, -0.1, 0.28), Vector3(0.14, 0, 0))
			_add_part(forearm_r, _sph(0.13), _mat(Color(1.0, 0.95, 0.68), 0.1, 0.15, Color(1.0, 0.9, 0.52), 1.4), Vector3(0, 0.82, 0.4))
		"npc_mayor":
			# Mayor Aldric: dignified human lord, crimson velvet doublet, white fur mantle, silver hair/beard & charter
			var crim := Color(0.54, 0.13, 0.14)
			var sk_m := Color(0.86, 0.72, 0.60)
			_init_skeleton(crim, sk_m, Color(1.0, 0.82, 0.32), 1.05, false, 0.98, Color(0.88, 0.72, 0.30), Color(0.42, 0.09, 0.10), true)
			_add_human_face(sk_m, Color(0.74, 0.72, 0.70), Color(0.34, 0.42, 0.52), 0.0)
			_build_beard(2, Color(0.74, 0.72, 0.70))
			_add_part(torso, _cyl(0.35, 0.41, 0.17), _mat(Color(0.88, 0.86, 0.82), 0.02, 0.95), Vector3(0, 0.56, 0))
			_add_part(head_pivot, _cyl(0.21, 0.19, 0.16), _mat(crim.darkened(0.25), 0.12, 0.75), Vector3(0, 0.34, -0.01))
			_add_part(head_pivot, _cyl(0.215, 0.215, 0.045), _mat(Color(0.88, 0.72, 0.32), 0.86, 0.26), Vector3(0, 0.27, -0.01))
			_add_part(forearm_r, _cyl(0.045, 0.045, 0.34), _mat(Color(0.9, 0.82, 0.64), 0.0, 0.85), Vector3(0, -0.32, 0.24), Vector3(0.4, 0, 0.35))
		"npc_garrick":
			# Captain Garrick: watchtower commander, sculpted face under open steel helm, crimson plume, shield & halberd
			var cmd := Color(0.22, 0.22, 0.28)
			var sk_g := Color(0.80, 0.64, 0.52)
			_init_skeleton(cmd, sk_g, Color(0.38, 0.86, 1.0), 1.10, false, 1.02, Color(0.9, 0.72, 0.28), Color(0.45, 0.08, 0.1), true)
			_add_human_face(sk_g, Color(0.20, 0.16, 0.14), Color(0.26, 0.46, 0.58), 0.0)
			_build_beard(1, Color(0.20, 0.16, 0.14))
			_add_part(head_pivot, _sph(0.205), _mat(Color(0.3, 0.32, 0.38), 0.88, 0.26), Vector3(0, 0.27, -0.02), Vector3.ZERO, Vector3(1.04, 0.74, 1.06))
			_add_part(head_pivot, _box(Vector3(0.065, 0.22, 0.38)), _mat(Color(0.84, 0.14, 0.14), 0.08, 0.72), Vector3(0, 0.46, -0.04))
			_add_part(forearm_l, _box(Vector3(0.09, 0.76, 0.48)), _mat(Color(0.28, 0.26, 0.32), 0.84, 0.3), Vector3(-0.15, -0.2, 0.14))
			_add_part(forearm_r, _cyl(0.028, 0.032, 2.2), _mat(Color(0.32, 0.22, 0.14), 0.15, 0.78), Vector3(0, 0.15, 0.24), Vector3(0.16, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.06, 0.48, 0.28)), _mat(Color(0.82, 0.86, 0.92), 0.92, 0.2), Vector3(0, 1.15, 0.42), Vector3(0.16, 0, 0))
		_:
			_init_skeleton(Color(0.4, 0.4, 0.45), Color(0.8, 0.75, 0.7), eye_col, scale_mult, false)


func build_minion(kind: String) -> void:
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
			_add_part(forearm_r, _box(Vector3(0.06, 0.9, 0.1)), _mat(Color(0.84, 0.9, 0.98), 0.92, 0.2, col, 0.6), Vector3(0, -0.54, 0.34), Vector3(0.74, 0, 0))


func _init_skeleton(armor_col: Color, skin_col: Color, glow_col: Color, sc: float, slender: bool, width_override: float = -1.0, trim_col: Color = Color(0.72, 0.56, 0.28), cloak_col: Color = Color(0, 0, 0, 0), is_human: bool = false) -> void:
	scale = Vector3.ONE * sc
	_flash_mat = _mat(Color(1.0, 0.95, 0.9), 0.0, 0.4, Color(1.0, 0.88, 0.78), 2.4)
	var m_armor := _mat(armor_col, 0.56 if is_human else 0.52, 0.42 if is_human else 0.46, Color.BLACK, 0.0, "metal")
	var m_dark := _mat(armor_col.darkened(0.48), 0.18, 0.78, Color.BLACK, 0.0, "cloth")
	var m_metal := _mat(Color(0.30, 0.30, 0.35), 0.84, 0.32, Color.BLACK, 0.0, "metal")
	var m_skin := _mat(skin_col.darkened(0.03), 0.02, 0.74, Color.BLACK, 0.0, "skin") # lifelike warm organic human skin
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

	# Anatomical 2-segment legs (thigh + knee + sculpted calf + contoured human boot!)
	leg_l = Node3D.new()
	leg_l.position = Vector3(-0.125 * w, -0.05, 0)
	hips.add_child(leg_l)
	_add_part(leg_l, _cap(0.092 * w, 0.45), m_dark, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.06))
	shin_l = Node3D.new()
	shin_l.position = Vector3(0, -0.42, 0)
	leg_l.add_child(shin_l)
	_add_part(shin_l, _sph(0.082 * w), m_metal, Vector3(0, -0.02, 0.035))
	_add_part(shin_l, _cyl(0.078 * w, 0.056 * w, 0.42), m_boot, Vector3(0, -0.22, -0.01))
	_add_part(shin_l, _cap(0.068 * w, 0.26), m_boot, Vector3(0, -0.44, 0.06), Vector3(PI * 0.5, 0, 0), Vector3(1.0, 1.0, 0.76))

	leg_r = Node3D.new()
	leg_r.position = Vector3(0.125 * w, -0.05, 0)
	hips.add_child(leg_r)
	_add_part(leg_r, _cap(0.092 * w, 0.45), m_dark, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.06))
	shin_r = Node3D.new()
	shin_r.position = Vector3(0, -0.42, 0)
	leg_r.add_child(shin_r)
	_add_part(shin_r, _sph(0.082 * w), m_metal, Vector3(0, -0.02, 0.035))
	_add_part(shin_r, _cyl(0.078 * w, 0.056 * w, 0.42), m_boot, Vector3(0, -0.22, -0.01))
	_add_part(shin_r, _cap(0.068 * w, 0.26), m_boot, Vector3(0, -0.44, 0.06), Vector3(PI * 0.5, 0, 0), Vector3(1.0, 1.0, 0.76))

	# Anatomical Sculpted Human Torso (athletic V-tapered chest, ribcage, shoulders & gorget)
	torso = Node3D.new()
	torso.position = Vector3(0, 0.1, 0)
	hips.add_child(torso)
	_add_part(torso, _cyl(0.265 * w, 0.19 * w, 0.62), m_armor, Vector3(0, 0.30, 0), Vector3.ZERO, Vector3(1.10, 1.0, 0.76))
	if is_human:
		# Sleek sculpted chest cuirass & clavicle/trapezius bridge for natural athletic human build
		_add_part(torso, _box(Vector3(0.36 * w, 0.28, 0.18 * w)), m_armor, Vector3(0, 0.42, 0.06 * w), Vector3(0.08, 0, 0))
		_add_part(torso, _cyl(0.11 * w, 0.22 * w, 0.11), m_armor, Vector3(0, 0.59, 0), Vector3.ZERO, Vector3(1.06, 1.0, 0.76))
	_add_part(torso, _cyl(0.16 * w, 0.23 * w, 0.11), m_metal, Vector3(0, 0.57, 0), Vector3.ZERO, Vector3(1.05, 1.0, 0.84))
	_add_part(torso, _sph(0.065 * w), m_glow, Vector3(0, 0.41, 0.165 * w), Vector3.ZERO, Vector3(0.82, 0.88, 0.24))
	# Layered forged medieval shoulder pauldrons (overlapping riveted lames + gold trim)
	for side in [-1.0, 1.0]:
		_add_part(torso, _sph(0.155 * w), m_metal, Vector3(side * 0.31 * w, 0.52, 0), Vector3(0, 0, -side * 0.18), Vector3(1.16, 0.82, 1.04))
		_add_part(torso, _cyl(0.148 * w, 0.175 * w, 0.06), m_trim, Vector3(side * 0.31 * w, 0.455, 0), Vector3(0, 0, -side * 0.18))
		_add_part(torso, _cyl(0.135 * w, 0.155 * w, 0.065), m_armor, Vector3(side * 0.33 * w, 0.39, 0), Vector3(0, 0, -side * 0.22))
	if is_human:
		# Forged chestplate center ridge & diagonal leather baldric cross-strap
		_add_part(torso, _box(Vector3(0.045 * w, 0.42, 0.045)), m_trim, Vector3(0, 0.36, 0.155 * w))
		_add_part(torso, _box(Vector3(0.065 * w, 0.62, 0.24 * w)), m_boot, Vector3(0, 0.34, 0.02), Vector3(0, 0, 0.58))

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
		# Anatomical neck cylinder + oval cranium + tapered lower jaw/chin!
		_add_part(head_pivot, _cyl(0.072, 0.092, 0.16), m_skin, Vector3(0, 0.06, -0.01))
		_add_part(head_pivot, _sph(0.175), m_skin, Vector3(0, 0.235, 0), Vector3.ZERO, Vector3(0.89, 1.04, 0.95))
		_add_part(head_pivot, _cap(0.086, 0.17), m_skin, Vector3(0, 0.14, 0.055), Vector3(0.26, 0, 0), Vector3(1.06, 0.85, 0.88))
	else:
		_add_part(head_pivot, _sph(0.195), m_skin, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(0.92, 1.06, 0.96))

	# Left arm (deltoid + bicep + elbow + forearm + sculpted human hand & thumb!)
	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.31 * w, 0.49, 0)
	torso.add_child(arm_l)
	_add_part(arm_l, _cap(0.074 * w, 0.37), m_armor, Vector3(0, -0.17, 0))
	forearm_l = Node3D.new()
	forearm_l.position = Vector3(0, -0.33, 0)
	arm_l.add_child(forearm_l)
	_add_part(forearm_l, _cyl(0.064 * w, 0.050 * w, 0.30), m_metal, Vector3(0, -0.15, 0))
	if is_human:
		_add_part(forearm_l, _sph(0.054 * w), m_skin, Vector3(0, -0.32, 0.01), Vector3.ZERO, Vector3(0.82, 1.12, 0.62))
		_add_part(forearm_l, _cap(0.020 * w, 0.08), m_skin, Vector3(0.042 * w, -0.31, 0.03), Vector3(0, 0, -0.45))

	# Right arm (primary weapon / casting arm + sculpted human hand!)
	arm_r = Node3D.new()
	arm_r.position = Vector3(0.31 * w, 0.49, 0)
	torso.add_child(arm_r)
	_add_part(arm_r, _cap(0.074 * w, 0.37), m_armor, Vector3(0, -0.17, 0))
	forearm_r = Node3D.new()
	forearm_r.position = Vector3(0, -0.33, 0)
	arm_r.add_child(forearm_r)
	_add_part(forearm_r, _cyl(0.064 * w, 0.050 * w, 0.30), m_metal, Vector3(0, -0.15, 0))
	if is_human:
		_add_part(forearm_r, _sph(0.054 * w), m_skin, Vector3(0, -0.32, 0.01), Vector3.ZERO, Vector3(0.82, 1.12, 0.62))
		_add_part(forearm_r, _cap(0.020 * w, 0.08), m_skin, Vector3(-0.042 * w, -0.31, 0.03), Vector3(0, 0, 0.45))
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
			var m_wing := _mat(Color(0.96, 0.92, 0.82), 0.18, 0.42, glow_c.lerp(Color(1.0, 0.9, 0.68), 0.6), 0.48, "cloth")
			m_wing.cull_mode = BaseMaterial3D.CULL_DISABLED
			var m_wing_inner := _mat(Color(0.88, 0.76, 0.50), 0.45, 0.38, glow_c, 0.32, "cloth")
			m_wing_inner.cull_mode = BaseMaterial3D.CULL_DISABLED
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
				_add_part(torso, _cyl(0.01, 0.05, 0.26), m_trim, Vector3(side * 0.44, 0.64, 0), Vector3(0, 0, -side * 0.55))
			if show_helm:
				_add_part(head_pivot, _cyl(0.22, 0.23, 0.34), m_dark, Vector3(0, 0.23, 0))
				_add_part(head_pivot, _cyl(0.01, 0.045, 0.38), m_trim, Vector3(-0.20, 0.42, 0), Vector3(-0.15, 0, 0.55))
				_add_part(head_pivot, _cyl(0.01, 0.045, 0.38), m_trim, Vector3(0.20, 0.42, 0), Vector3(-0.15, 0, -0.55))
		"shadow_assassin":
			var m_scarf := _mat(trim_c, 0.05, 0.88)
			_add_part(torso, _cyl(0.27, 0.31, 0.18), m_scarf, Vector3(0, 0.60, 0.02))
			if show_helm:
				_add_part(head_pivot, _cyl(0.08, 0.27, 0.42), m_dark, Vector3(0, 0.34, -0.04))
		"frostborne":
			var m_fur := _mat(Color(0.86, 0.90, 0.94), 0.02, 0.94)
			_add_part(torso, _cyl(0.38, 0.44, 0.22), m_fur, Vector3(0, 0.58, -0.02))
			for side in [-1.0, 1.0]:
				_add_part(torso, _cyl(0.012, 0.05, 0.28), m_glow, Vector3(side * 0.40, 0.68, -0.04), Vector3(0, 0, -side * 0.42))
			if show_helm:
				_add_part(head_pivot, _sph(0.22), m_fur, Vector3(0, 0.24, -0.04), Vector3.ZERO, Vector3(1.06, 0.92, 1.06))
		"hellfire":
			for side in [-1.0, 1.0]:
				_add_part(torso, _sph(0.09), m_glow, Vector3(side * 0.38, 0.54, 0.06))
			if show_helm:
				_add_part(head_pivot, _cyl(0.22, 0.23, 0.32), m_dark, Vector3(0, 0.23, 0))
				_add_part(head_pivot, _cyl(0.012, 0.052, 0.44), m_glow, Vector3(-0.18, 0.42, 0), Vector3(-0.2, 0, 0.48))
				_add_part(head_pivot, _cyl(0.012, 0.052, 0.44), m_glow, Vector3(0.18, 0.42, 0), Vector3(-0.2, 0, -0.48))
		"royal_noble":
			var m_ermine := _mat(Color(0.92, 0.90, 0.86), 0.02, 0.94)
			_add_part(torso, _cyl(0.36, 0.42, 0.18), m_ermine, Vector3(0, 0.58, -0.02))
			_add_part(head_pivot, _cyl(0.21, 0.21, 0.06), m_trim, Vector3(0, 0.34, 0))
			_add_part(head_pivot, _sph(0.04), m_glow, Vector3(0, 0.36, 0.20))
		"wildheart":
			var m_antler := _mat(Color(0.62, 0.52, 0.36), 0.1, 0.76)
			_add_part(torso, _cyl(0.35, 0.41, 0.20), _mat(Color(0.14, 0.30, 0.16), 0.05, 0.92), Vector3(0, 0.58, -0.02))
			_add_part(head_pivot, _cyl(0.014, 0.042, 0.46), m_antler, Vector3(-0.18, 0.42, 0), Vector3(0, 0, 0.52))
			_add_part(head_pivot, _cyl(0.014, 0.042, 0.46), m_antler, Vector3(0.18, 0.42, 0), Vector3(0, 0, -0.52))


func _build_ornate_staff(m_wood: Material, m_metal: Material, m_glow: Material, height_s: float = 1.85) -> void:
	# Carved oak shaft + iron/gold ferrules + leather grip + 3 forged cradle prongs holding a faceted jewel!
	_add_part(forearm_r, _cyl(0.026, 0.033, height_s), m_wood, Vector3(0, 0.06, 0.18), Vector3(0.2, 0, 0))
	for fy in [-0.55, -0.12, 0.35, 0.78]:
		_add_part(forearm_r, _cyl(0.036, 0.036, 0.065), m_metal, Vector3(0, 0.06 + fy, 0.18 + fy * 0.2), Vector3(0.2, 0, 0))
	var top_p := Vector3(0, 0.06 + height_s * 0.5 + 0.06, 0.18 + height_s * 0.1 + 0.015)
	for pi in 3:
		var pa: float = TAU * float(pi) / 3.0
		_add_part(forearm_r, _cyl(0.008, 0.020, 0.24), m_metal, top_p + Vector3(cos(pa) * 0.08, -0.02, sin(pa) * 0.08), Vector3(0.2 - sin(pa) * 0.35, 0, cos(pa) * 0.35))
	# Faceted arcane crystal core + thin rune ring (rich jewel tone, never a flat white ball!)
	var crys := CylinderMesh.new()
	crys.top_radius = 0.01; crys.bottom_radius = 0.095; crys.height = 0.14; crys.radial_segments = 6
	_add_part(forearm_r, crys, m_glow, top_p + Vector3(0, 0.05, 0.01), Vector3(0.2, 0, 0), Vector3.ONE, false)
	var crys2 := CylinderMesh.new()
	crys2.top_radius = 0.095; crys2.bottom_radius = 0.01; crys2.height = 0.11; crys2.radial_segments = 6
	_add_part(forearm_r, crys2, m_glow, top_p + Vector3(0, -0.06, -0.01), Vector3(0.2, 0, 0), Vector3.ONE, false)
	var ring_s := TorusMesh.new()
	ring_s.inner_radius = 0.115; ring_s.outer_radius = 0.132; ring_s.rings = 20
	_add_part(forearm_r, ring_s, m_metal, top_p, Vector3(1.2, 0.4, 0), Vector3.ONE, false)
	weapon_tip.position = top_p


func _decorate_hero(cls_id: String, col: Color, glow: Color, include_class_helm: bool = true) -> void:
	var m_wood := _mat(Color(0.32, 0.20, 0.12), 0.06, 0.80, Color.BLACK, 0.0, "wood")
	var m_steel := _mat(Color(0.74, 0.78, 0.84), 0.90, 0.22, Color.BLACK, 0.0, "metal")
	var m_gold := _mat(Color(0.90, 0.74, 0.30), 0.90, 0.24, Color.BLACK, 0.0, "metal")
	var m_glow := _mat(glow, 0.22, 0.14, glow, 1.85)
	match cls_id:
		"sorcerer":
			if include_class_helm:
				_add_part(head_pivot, _cyl(0.04, 0.27, 0.48), _mat(col.darkened(0.2), 0.1, 0.78, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.38, -0.02))
			_build_ornate_staff(m_wood, m_gold, m_glow, 1.92)
		"rogue":
			if include_class_helm:
				_add_part(head_pivot, _cyl(0.1, 0.26, 0.38), _mat(col.darkened(0.35), 0.08, 0.85, Color.BLACK, 0.0, "cloth"), Vector3(0, 0.32, -0.03))
			for arm_p in [forearm_r, forearm_l]:
				_add_part(arm_p, _cyl(0.018, 0.022, 0.22), m_wood, Vector3(0, -0.32, 0.08), Vector3(0.85, 0, 0))
				_add_part(arm_p, _box(Vector3(0.16, 0.03, 0.05)), m_gold, Vector3(0, -0.38, 0.14), Vector3(0.85, 0, 0))
				_add_part(arm_p, _cyl(0.006, 0.048, 0.56), m_steel, Vector3(0, -0.58, 0.34), Vector3(0.85, 0, 0), Vector3(0.45, 1.0, 1.0))
			weapon_tip.position = Vector3(0, -0.58, 0.42)
		"druid":
			if include_class_helm:
				var m_fur := _mat(Color(0.28, 0.22, 0.17), 0.02, 0.95, Color.BLACK, 0.0, "cloth")
				var m_antler := _mat(Color(0.62, 0.52, 0.36), 0.1, 0.76, Color.BLACK, 0.0, "wood")
				_add_part(head_pivot, _sph(0.21), m_fur, Vector3(0, 0.26, -0.04), Vector3.ZERO, Vector3(1.04, 0.90, 1.04))
				_add_part(torso, _cyl(0.36, 0.42, 0.22), m_fur, Vector3(0, 0.58, -0.04))
				_add_part(head_pivot, _cyl(0.015, 0.045, 0.48), m_antler, Vector3(-0.18, 0.42, 0), Vector3(0, 0, 0.52))
				_add_part(head_pivot, _cyl(0.015, 0.045, 0.48), m_antler, Vector3(0.18, 0.42, 0), Vector3(0, 0, -0.52))
				_add_part(head_pivot, _cyl(0.012, 0.03, 0.28), m_antler, Vector3(-0.32, 0.58, 0.05), Vector3(0.3, 0, 0.2))
				_add_part(head_pivot, _cyl(0.012, 0.03, 0.28), m_antler, Vector3(0.32, 0.58, 0.05), Vector3(0.3, 0, -0.2))
			_build_ornate_staff(m_wood, m_gold, m_glow, 1.82)
		"warlock":
			if include_class_helm:
				var m_horn := _mat(Color(0.2, 0.06, 0.26), 0.45, 0.4, glow, 0.6)
				_add_part(head_pivot, _cyl(0.012, 0.052, 0.44), m_horn, Vector3(-0.16, 0.4, 0), Vector3(-0.2, 0, 0.42))
				_add_part(head_pivot, _cyl(0.012, 0.052, 0.44), m_horn, Vector3(0.16, 0.4, 0), Vector3(-0.2, 0, -0.42))
			_add_part(forearm_r, _sph(0.16), m_glow, Vector3(0, -0.35, 0.32))
			_add_part(forearm_l, _sph(0.11), m_glow, Vector3(0, -0.35, 0.28))
			weapon_tip.position = Vector3(0, -0.35, 0.36)
		"paladin":
			if include_class_helm:
				_add_part(head_pivot, _cyl(0.22, 0.23, 0.34), m_gold, Vector3(0, 0.22, 0))
				var halo := TorusMesh.new()
				halo.inner_radius = 0.2
				halo.outer_radius = 0.25
				_add_part(head_pivot, halo, m_glow, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, false)
			_add_part(forearm_l, _box(Vector3(0.1, 0.72, 0.52)), m_gold, Vector3(-0.14, -0.24, 0.16))
			_add_part(forearm_l, _box(Vector3(0.12, 0.5, 0.08)), m_glow, Vector3(-0.16, -0.24, 0.16))
			_add_part(forearm_r, _cyl(0.032, 0.032, 0.95), m_gold, Vector3(0, -0.5, 0.2), Vector3(0.75, 0, 0))
			_add_part(forearm_r, _sph(0.15), m_glow, Vector3(0, -0.84, 0.48))
			weapon_tip.position = Vector3(0, -0.84, 0.48)
		"spiritborn":
			if include_class_helm:
				_add_part(head_pivot, _box(Vector3(0.08, 0.34, 0.36)), m_glow, Vector3(0, 0.38, -0.04))
			_add_part(forearm_r, _cyl(0.026, 0.026, 1.95), m_gold, Vector3(0, -0.1, 0.22), Vector3(0.65, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.04, 0.55, 0.15)), m_glow, Vector3(0, -0.85, 0.72), Vector3(0.65, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.04, 0.42, 0.12)), m_glow, Vector3(0, 0.65, -0.25), Vector3(0.65, 0, 0))
			weapon_tip.position = Vector3(0, -0.85, 0.72)
		"necromancer":
			if include_class_helm:
				_add_part(head_pivot, _cyl(0.08, 0.26, 0.42), _mat(Color(0.14, 0.16, 0.18), 0.1, 0.85), Vector3(0, 0.34, -0.04))
			_add_part(forearm_r, _cyl(0.03, 0.032, 2.05), _mat(Color(0.24, 0.26, 0.28), 0.65, 0.4), Vector3(0, 0.05, 0.22), Vector3(0.45, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.68, 0.06, 0.16)), m_glow, Vector3(-0.26, 0.92, 0.62), Vector3(0.45, 0.25, -0.28))
			weapon_tip.position = Vector3(-0.26, 0.92, 0.62)
		"barbarian":
			if include_class_helm:
				_add_part(head_pivot, _sph(0.23), m_steel, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1.05, 0.78, 1.05))
				_add_part(head_pivot, _cyl(0.012, 0.048, 0.34), _mat(Color(0.84, 0.8, 0.72), 0.1, 0.6), Vector3(-0.22, 0.34, 0), Vector3(0, 0, 0.68))
				_add_part(head_pivot, _cyl(0.012, 0.048, 0.34), _mat(Color(0.84, 0.8, 0.72), 0.1, 0.6), Vector3(0.22, 0.34, 0), Vector3(0, 0, -0.68))
			_add_part(forearm_r, _cyl(0.038, 0.04, 1.45), m_wood, Vector3(0, -0.45, 0.22), Vector3(0.75, 0, 0))
			_add_part(forearm_r, _box(Vector3(0.62, 0.36, 0.08)), m_steel, Vector3(0, -0.95, 0.68), Vector3(0.75, 0, 0))
			weapon_tip.position = Vector3(0, -0.95, 0.68)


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
