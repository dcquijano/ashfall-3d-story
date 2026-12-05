class_name Vfx3D
extends Node3D
## True 3D combat VFX: wet glossy arterial blood spray & splatters, 3D tapered glowing weapon slashes,
## 3D branching lightning bolts, shockwave rings, dynamic OmniLight3D spell flashes,
## scorch craters, corpses, click-to-move ground reticles, and 3D rotating runic auras.

var game
var decals_node: Node3D
var decals_list: Array = []
var corpses: Array = [] # Array of {pos: Vector3, node: Node3D}
var drops: Array = []   # 3D arcing blood droplets
var gibs: Array = []    # 3D tumbling gore & shattered bone fragments
var sparks: Array = []  # 3D glowing sparks / dust / blood mist
var rings: Array = []
var slashes: Array = []
var bolts: Array = []
var flashes: Array = []
var pings: Array = []

var _sph_mesh: SphereMesh
var _drop_mesh: CapsuleMesh
var _gib_mesh: CapsuleMesh
var _cyl_mesh: CylinderMesh
var _disc_mesh: CylinderMesh
var _torus_mesh: TorusMesh
var _blood_mats: Dictionary = {}
var _add_mats: Dictionary = {}
var _char_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D


class Aura3D extends Node3D:
	var outer_ring: MeshInstance3D
	var inner_ring: MeshInstance3D
	var motes: Array = []
	var t: float = 0.0
	var base_r: float = 1.6

	func setup(radius: float, col: Color, intensity: float = 1.2, alpha_v: float = 0.45) -> void:
		base_r = radius
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(col.r, col.g, col.b, alpha_v)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = intensity * 0.55
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		outer_ring = MeshInstance3D.new()
		var t1 := TorusMesh.new()
		t1.inner_radius = radius * 0.92
		t1.outer_radius = radius
		t1.rings = 32
		t1.ring_segments = 8
		outer_ring.mesh = t1
		outer_ring.material_override = mat
		outer_ring.scale = Vector3(1.0, 0.25, 1.0)
		outer_ring.position.y = 0.05
		outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(outer_ring)

		inner_ring = MeshInstance3D.new()
		var t2 := TorusMesh.new()
		t2.inner_radius = radius * 0.62
		t2.outer_radius = radius * 0.69
		t2.rings = 6
		t2.ring_segments = 6
		inner_ring.mesh = t2
		inner_ring.material_override = mat
		inner_ring.scale = Vector3(1.0, 0.25, 1.0)
		inner_ring.position.y = 0.06
		inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inner_ring)

		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		for i in 4:
			var m := MeshInstance3D.new()
			m.mesh = sm
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			motes.append({"node": m, "ph": float(i) * 0.25})

	func _process(delta: float) -> void:
		t += delta
		outer_ring.rotation.y += delta * 1.1
		inner_ring.rotation.y -= delta * 1.6
		for i in motes.size():
			var d: Dictionary = motes[i]
			var p: float = fposmod(t * 0.85 + float(d["ph"]), 1.0)
			var a: float = t * 1.8 + TAU * float(i) / float(motes.size())
			var n: MeshInstance3D = d["node"]
			n.position = Vector3(cos(a) * base_r * 0.82, 0.12 + p * 1.85, sin(a) * base_r * 0.82)
			n.scale = Vector3.ONE * sin(p * PI)


func _ready() -> void:
	decals_node = Node3D.new()
	add_child(decals_node)
	_sph_mesh = SphereMesh.new()
	_sph_mesh.radius = 0.12
	_sph_mesh.height = 0.24
	_sph_mesh.radial_segments = 8
	_sph_mesh.rings = 4
	_drop_mesh = CapsuleMesh.new()
	_drop_mesh.radius = 0.055
	_drop_mesh.height = 0.22
	_drop_mesh.radial_segments = 6
	_drop_mesh.rings = 2
	_gib_mesh = CapsuleMesh.new()
	_gib_mesh.radius = 0.042
	_gib_mesh.height = 0.22
	_gib_mesh.radial_segments = 6
	_gib_mesh.rings = 2
	_cyl_mesh = CylinderMesh.new()
	_cyl_mesh.top_radius = 0.045
	_cyl_mesh.bottom_radius = 0.045
	_cyl_mesh.height = 1.0
	_cyl_mesh.radial_segments = 6
	_disc_mesh = CylinderMesh.new()
	_disc_mesh.top_radius = 0.5
	_disc_mesh.bottom_radius = 0.5
	_disc_mesh.height = 0.015
	_disc_mesh.radial_segments = 12
	_torus_mesh = TorusMesh.new()
	_torus_mesh.inner_radius = 0.86
	_torus_mesh.outer_radius = 1.0
	_torus_mesh.rings = 32
	_torus_mesh.ring_segments = 6
	_char_mat = StandardMaterial3D.new()
	_char_mat.albedo_color = Color(0.03, 0.025, 0.025, 0.85)
	_char_mat.roughness = 0.95
	_char_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat = StandardMaterial3D.new()
	_dust_mat.albedo_color = Color(0.52, 0.48, 0.44, 0.35)
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func clear_all() -> void:
	for c in decals_node.get_children():
		c.queue_free()
	decals_list.clear()
	corpses.clear()
	for arr in [drops, gibs, sparks, rings, slashes, bolts, flashes, pings]:
		for item in arr:
			if item.has("n") and is_instance_valid(item["n"]):
				item["n"].queue_free()
		arr.clear()


func _add_mat(col: Color, emit_e: float = 3.0) -> StandardMaterial3D:
	# Shared cached material ONLY for non-mutating VFX (sparks, scorch embers)
	var key: String = "%d_%d_%d_%d" % [int(col.r * 16), int(col.g * 16), int(col.b * 16), int(emit_e * 4)]
	if _add_mats.has(key):
		return _add_mats[key]
	var m := _unique_add_mat(col, emit_e)
	_add_mats[key] = m
	return m


func _unique_add_mat(col: Color, emit_e: float = 3.0) -> StandardMaterial3D:
	# Per-instance material for fading VFX (rings, slashes, bolts, move pings) so fading never corrupts shared cache!
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = emit_e
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _wet_blood_mat(col: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(col.r * 20), int(col.g * 20), int(col.b * 20)]
	if _blood_mats.has(key):
		return _blood_mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.06 # glistening wet arterial sheen!
	m.metallic = 0.14
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.08
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blood_mats[key] = m
	return m


func flash_light(pos: Vector3, col: Color, range_m: float = 10.0, energy: float = 4.0, dur: float = 0.28) -> void:
	# Cap simultaneous dynamic flashes to stay well within OpenGL 3.3's 8-light-per-object limit
	if flashes.size() >= 3:
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_m
	l.position = pos + Vector3(0, 1.35, 0)
	add_child(l)
	flashes.append({"n": l, "t": 0.0, "dur": dur, "e0": energy})


func blood_spray(pos: Vector3, dir: Vector3, n: int = 12, spd: float = 7.0, col: Color = Color(0.42, 0.018, 0.022, 0.94), splat_chance: float = 0.32) -> void:
	var bm: float = Settings.blood_mult()
	var count: int = maxi(2, int(roundf(float(n) * bm)))
	if drops.size() > int(90.0 * bm) + 16:
		return
	var mat: StandardMaterial3D = _wet_blood_mat(col)
	var base_a: float = atan2(dir.z, dir.x) if Vector2(dir.x, dir.z).length_squared() > 0.001 else randf() * TAU
	for _i in count:
		var a: float = base_a + randf_range(-0.75, 0.75)
		var s: float = spd * randf_range(0.35, 1.25)
		var mi := MeshInstance3D.new()
		mi.mesh = _drop_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(randf_range(-0.2, 0.2), randf_range(0.5, 1.35), randf_range(-0.2, 0.2))
		mi.scale = Vector3.ONE * randf_range(0.65, 1.45)
		add_child(mi)
		drops.append({
			"n": mi,
			"v": Vector3(cos(a) * s, randf_range(2.8, 7.2), sin(a) * s),
			"c": col,
			"splat": randf() < splat_chance,
		})


func blood_mist(pos: Vector3, col: Color = Color(0.55, 0.02, 0.025, 0.55), n: int = 6) -> void:
	## Expanding 3D arterial crimson mist cloud on brutal hits & executions
	var bm: float = Settings.blood_mult()
	if sparks.size() > 110 or bm <= 0.1:
		return
	var mat := _wet_blood_mat(Color(col.r, col.g, col.b, 0.44))
	var cnt: int = maxi(2, int(roundf(float(n) * bm)))
	for _i in cnt:
		var a: float = randf() * TAU
		var s: float = randf_range(0.8, 2.8)
		var mi := MeshInstance3D.new()
		mi.mesh = _sph_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.55, 1.3), randf_range(-0.3, 0.3))
		mi.scale = Vector3.ONE * randf_range(1.6, 3.0)
		add_child(mi)
		sparks.append({"n": mi, "v": Vector3(cos(a) * s, randf_range(0.6, 1.8), sin(a) * s), "t": 0.0, "life": randf_range(0.35, 0.58), "s0": mi.scale.x})


func gore_gibs(pos: Vector3, dir: Vector3, col: Color = Color(0.38, 0.02, 0.025, 1.0), n: int = 6, bone_mix: bool = false) -> void:
	## Tumbling 3D bone & gore shards that bounce off stone floors and leave trailing blood smears!
	var bm: float = Settings.blood_mult()
	if gibs.size() > 36 or bm <= 0.1:
		return
	var cnt: int = maxi(2, int(roundf(float(n) * bm)))
	var flesh_m := _wet_blood_mat(Color(col.r * 0.85, col.g * 0.7, col.b * 0.7, 1.0))
	var bone_m := _wet_blood_mat(Color(0.76, 0.72, 0.62, 1.0))
	var base_a: float = atan2(dir.z, dir.x) if Vector2(dir.x, dir.z).length_squared() > 0.001 else randf() * TAU
	for i in cnt:
		var a: float = base_a + randf_range(-1.3, 1.3)
		var s: float = randf_range(2.5, 7.2)
		var mi := MeshInstance3D.new()
		var is_b: bool = bone_mix and i % 2 == 0
		mi.mesh = _gib_mesh if is_b else _sph_mesh
		mi.material_override = bone_m if is_b else flesh_m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(randf_range(-0.25, 0.25), randf_range(0.5, 1.35), randf_range(-0.25, 0.25))
		mi.scale = Vector3(randf_range(0.8, 1.3), randf_range(0.8, 1.3), randf_range(0.8, 1.4)) if is_b else Vector3(randf_range(0.55, 1.05), randf_range(0.35, 0.72), randf_range(0.65, 1.15))
		add_child(mi)
		gibs.append({
			"n": mi,
			"v": Vector3(cos(a) * s, randf_range(3.6, 7.8), sin(a) * s),
			"rot": Vector3(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)),
			"c": col,
			"bounces": 0,
			"t": 0.0,
			"life": randf_range(3.0, 5.2),
		})


func add_blood_pool(pos: Vector3, dir: Vector3, sc: float = 1.0, col: Color = Color(0.28, 0.012, 0.016, 0.90)) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.018 + randf() * 0.012, pos.z)
	var mat_core: StandardMaterial3D = _wet_blood_mat(col.darkened(0.32))
	var mat_wet: StandardMaterial3D = _wet_blood_mat(Color(minf(1.0, col.r * 1.45), col.g, col.b, 0.92))
	var ang: float = atan2(dir.z, dir.x) if Vector2(dir.x, dir.z).length_squared() > 0.001 else randf() * TAU
	# Coagulated deep center + glistening wet arterial outer puddle + directional splatter droplets!
	for i in 8:
		var mi := MeshInstance3D.new()
		mi.mesh = _disc_mesh
		mi.material_override = mat_core if i == 0 else mat_wet
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r: float = (randf_range(0.72, 1.18) if i == 0 else (randf_range(0.50, 0.86) if i == 1 else randf_range(0.14, 0.44))) * sc
		var dist: float = 0.0 if i == 0 else (randf_range(0.18, 0.45) * sc if i == 1 else randf_range(0.42, 1.75) * sc)
		var da: float = ang + randf_range(-0.62, 0.62)
		mi.position = Vector3(cos(da) * dist, 0.002 if i == 0 else 0.0, sin(da) * dist)
		mi.scale = Vector3(r * randf_range(0.85, 1.48), 1.0, r * randf_range(0.65, 1.18))
		mi.rotation.y = da if i > 1 else randf() * TAU
		root.add_child(mi)
	decals_node.add_child(root)
	decals_list.append(root)
	_trim_decals()


func add_scorch(pos: Vector3, radius: float, ember_col: Color = Color(1.0, 0.4, 0.1)) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.02, pos.z)
	var disc := MeshInstance3D.new()
	disc.mesh = _disc_mesh
	disc.material_override = _char_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.scale = Vector3(radius * 1.4, 1.0, radius * 1.4)
	root.add_child(disc)
	var ring_m := MeshInstance3D.new()
	ring_m.mesh = _torus_mesh
	ring_m.material_override = _add_mat(ember_col, 2.2)
	ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_m.scale = Vector3(radius * 0.52, 0.15, radius * 0.52)
	ring_m.position.y = 0.02
	root.add_child(ring_m)
	decals_node.add_child(root)
	decals_list.append(root)
	_trim_decals()


func _trim_decals() -> void:
	var cap: int = Settings.max_decals()
	while decals_list.size() > cap:
		var old = decals_list.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func add_corpse(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.04, pos.z)
	var aura := Aura3D.new()
	aura.setup(0.62, Color(0.95, 0.18, 0.28))
	root.add_child(aura)
	decals_node.add_child(root)
	corpses.append({"pos": pos, "node": root})
	if corpses.size() > 18:
		var old: Dictionary = corpses.pop_front()
		if is_instance_valid(old["node"]):
			old["node"].queue_free()


func consume_corpses_near(pos: Vector3, max_d: float, count: int) -> Array:
	var out: Array = []
	for _k in count:
		var bi: int = -1
		var bd: float = max_d
		for i in corpses.size():
			var d: float = (corpses[i]["pos"] as Vector3).distance_to(pos)
			if d < bd:
				bd = d
				bi = i
		if bi >= 0:
			out.append(corpses[bi]["pos"])
			if is_instance_valid(corpses[bi]["node"]):
				corpses[bi]["node"].queue_free()
			corpses.remove_at(bi)
		else:
			break
	return out


func burst(pos: Vector3, col: Color, n: int = 12, spd: float = 6.0, sz: float = 1.0, life: float = 0.45) -> void:
	if sparks.size() > 120:
		return
	var mat := _add_mat(col, 3.2)
	for _i in n:
		var a: float = randf() * TAU
		var s: float = spd * randf_range(0.3, 1.15)
		var mi := MeshInstance3D.new()
		mi.mesh = _sph_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(0, 0.9, 0)
		mi.scale = Vector3.ONE * sz * randf_range(0.5, 1.2)
		add_child(mi)
		sparks.append({"n": mi, "v": Vector3(cos(a) * s, randf_range(0.5, 4.2), sin(a) * s), "t": 0.0, "life": life * randf_range(0.6, 1.2), "s0": mi.scale.x})


func dust(pos: Vector3, n: int = 3) -> void:
	if sparks.size() > 120:
		return
	for _i in n:
		var a: float = randf() * TAU
		var mi := MeshInstance3D.new()
		mi.mesh = _sph_mesh
		mi.material_override = _dust_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(randf_range(-0.2, 0.2), 0.12, randf_range(-0.2, 0.2))
		mi.scale = Vector3.ONE * randf_range(0.8, 1.5)
		add_child(mi)
		sparks.append({"n": mi, "v": Vector3(cos(a) * 1.4, randf_range(0.4, 1.2), sin(a) * 1.4), "t": 0.0, "life": 0.42, "s0": mi.scale.x})


func ring(pos: Vector3, r0: float, r1: float, dur: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _torus_mesh
	var mat := _unique_add_mat(col, 3.4)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(pos.x, 0.14, pos.z)
	mi.scale = Vector3(r0, 0.35, r0)
	add_child(mi)
	rings.append({"n": mi, "mat": mat, "r0": r0, "r1": r1, "t": 0.0, "dur": dur})
	flash_light(pos, col, maxf(7.0, r1 * 2.4), 3.6, minf(dur, 0.34))


func move_ping(pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _torus_mesh
	var mat := _unique_add_mat(Color(0.98, 0.82, 0.38), 2.6)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(pos.x, 0.06, pos.z)
	mi.scale = Vector3(0.75, 0.2, 0.75)
	add_child(mi)
	pings.append({"n": mi, "mat": mat, "t": 0.0, "dur": 0.36})


func slash(pos: Vector3, yaw: float, arc: float, radius: float, dur: float, col: Color) -> void:
	# Curved 3D tapered luminescent crescent blade ribbon at waist height!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	var half: float = minf(arc, TAU * 0.95) * 0.5
	var thick: float = clampf(radius * 0.34, 0.45, 1.15)
	for i in segs:
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		var a0: float = -half + (half * 2.0) * u0
		var a1: float = -half + (half * 2.0) * u1
		var w0: float = maxf(0.08, sin(u0 * PI)) * thick
		var w1: float = maxf(0.08, sin(u1 * PI)) * thick
		var o0 := Vector3(sin(a0) * radius, 0.0, cos(a0) * radius)
		var o1 := Vector3(sin(a1) * radius, 0.0, cos(a1) * radius)
		var i0 := Vector3(sin(a0) * maxf(0.2, radius - w0), 0.0, cos(a0) * maxf(0.2, radius - w0))
		var i1 := Vector3(sin(a1) * maxf(0.2, radius - w1), 0.0, cos(a1) * maxf(0.2, radius - w1))
		st.add_vertex(o0)
		st.add_vertex(o1)
		st.add_vertex(i1)
		st.add_vertex(o0)
		st.add_vertex(i1)
		st.add_vertex(i0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _unique_add_mat(col, 3.8)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(pos.x, 1.05, pos.z)
	mi.rotation.y = yaw
	add_child(mi)
	slashes.append({"n": mi, "mat": mat, "t": 0.0, "dur": dur, "yaw": yaw})
	flash_light(pos + Vector3(sin(yaw), 0.0, cos(yaw)) * (radius * 0.5), col, radius * 3.0, 2.4, dur)


func bolt(a: Vector3, b: Vector3, col: Color, dur: float = 0.2) -> void:
	var root := Node3D.new()
	var mat := _unique_add_mat(col, 4.4)
	var segs: int = maxi(4, int(a.distance_to(b) * 1.4))
	var prev: Vector3 = a
	for i in range(1, segs + 1):
		var cur: Vector3 = a.lerp(b, float(i) / float(segs))
		if i < segs:
			cur += Vector3(randf_range(-0.35, 0.35), randf_range(-0.25, 0.25), randf_range(-0.35, 0.35))
		_add_beam_seg(root, prev, cur, mat, 0.07)
		prev = cur
	add_child(root)
	bolts.append({"n": root, "mat": mat, "t": 0.0, "dur": dur})
	flash_light(a.lerp(b, 0.5), col, 9.5, 4.2, dur)


func _add_beam_seg(parent: Node3D, a: Vector3, b: Vector3, mat: Material, rad: float) -> void:
	var dist: float = a.distance_to(b)
	if dist < 0.02:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _cyl_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = (a + b) * 0.5
	var up: Vector3 = (b - a).normalized()
	var ref: Vector3 = Vector3.RIGHT if absf(up.y) > 0.95 else Vector3.UP
	var x_axis: Vector3 = ref.cross(up).normalized()
	var z_axis: Vector3 = x_axis.cross(up).normalized()
	mi.basis = Basis(x_axis * rad * 20.0, up * dist, z_axis * rad * 20.0)
	parent.add_child(mi)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	# 3D blood droplets arcing with gravity & splattering on the stone floor!
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		var n: MeshInstance3D = d["n"]
		var v: Vector3 = d["v"]
		v.y -= 24.0 * delta
		d["v"] = v
		n.position += v * delta
		if v.length_squared() > 0.1:
			var up_v := Vector3.FORWARD if absf(v.normalized().y) > 0.94 else Vector3.UP
			n.look_at(n.position + v, up_v)
			n.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		if n.position.y <= 0.03:
			if d["splat"]:
				add_blood_pool(n.position, v, randf_range(0.45, 0.85), d["c"])
			n.queue_free()
			drops.remove_at(i)
	# 3D tumbling gore & shattered bone fragments bouncing across flagstones!
	for i in range(gibs.size() - 1, -1, -1):
		var g: Dictionary = gibs[i]
		g["t"] += delta
		var n: MeshInstance3D = g["n"]
		if g["t"] >= g["life"] or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			gibs.remove_at(i)
			continue
		var v: Vector3 = g["v"]
		if n.position.y > 0.06 or v.y > 0.0:
			v.y -= 24.0 * delta
			n.position += v * delta
			var rvel: Vector3 = g["rot"]
			n.rotation += rvel * delta
			if n.position.y <= 0.06:
				n.position.y = 0.06
				if int(g["bounces"]) < 2 and absf(v.y) > 1.4:
					v.y = -v.y * 0.38
					v.x *= 0.62
					v.z *= 0.62
					g["bounces"] = int(g["bounces"]) + 1
					add_blood_pool(n.position, v, 0.48, g["c"])
				else:
					v = Vector3.ZERO
					g["rot"] = Vector3.ZERO
			g["v"] = v
	for i in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[i]
		s["t"] += delta
		var n: MeshInstance3D = s["n"]
		if s["t"] >= s["life"]:
			n.queue_free()
			sparks.remove_at(i)
		else:
			n.position += s["v"] * delta
			s["v"] *= maxf(0.0, 1.0 - 2.6 * delta)
			var k: float = 1.0 - s["t"] / s["life"]
			n.scale = Vector3.ONE * float(s["s0"]) * k
	for i in range(rings.size() - 1, -1, -1):
		var r: Dictionary = rings[i]
		r["t"] += delta
		var n: MeshInstance3D = r["n"]
		if r["t"] >= r["dur"]:
			n.queue_free()
			rings.remove_at(i)
		else:
			var k: float = r["t"] / r["dur"]
			var rad: float = lerpf(r["r0"], r["r1"], 1.0 - pow(1.0 - k, 2.2))
			n.scale = Vector3(rad, 0.35 * (1.0 - k * 0.6), rad)
			var m: StandardMaterial3D = r["mat"]
			m.albedo_color.a = 1.0 - k
			m.emission_energy_multiplier = 3.6 * (1.0 - k)
	for i in range(slashes.size() - 1, -1, -1):
		var s: Dictionary = slashes[i]
		s["t"] += delta
		var n: MeshInstance3D = s["n"]
		if s["t"] >= s["dur"]:
			n.queue_free()
			slashes.remove_at(i)
		else:
			var k: float = s["t"] / s["dur"]
			n.rotation.y = float(s["yaw"]) + (k - 0.5) * 0.55
			n.scale = Vector3.ONE * (0.75 + k * 0.45)
			var m: StandardMaterial3D = s["mat"]
			m.albedo_color.a = pow(1.0 - k, 1.3)
			m.emission_energy_multiplier = 4.0 * (1.0 - k)
	for i in range(bolts.size() - 1, -1, -1):
		var b: Dictionary = bolts[i]
		b["t"] += delta
		if b["t"] >= b["dur"]:
			b["n"].queue_free()
			bolts.remove_at(i)
		else:
			var k: float = 1.0 - b["t"] / b["dur"]
			b["mat"].albedo_color.a = k
			b["mat"].emission_energy_multiplier = 4.5 * k
	for i in range(pings.size() - 1, -1, -1):
		var pg: Dictionary = pings[i]
		pg["t"] += delta
		var n: MeshInstance3D = pg["n"]
		if pg["t"] >= pg["dur"]:
			n.queue_free()
			pings.remove_at(i)
		else:
			var k: float = pg["t"] / pg["dur"]
			var r: float = lerpf(0.75, 0.12, k)
			n.scale = Vector3(r, 0.2, r)
			pg["mat"].albedo_color.a = 1.0 - k
	for i in range(flashes.size() - 1, -1, -1):
		var fl: Dictionary = flashes[i]
		fl["t"] += delta
		var l: OmniLight3D = fl["n"]
		if fl["t"] >= fl["dur"] or not is_instance_valid(l):
			if is_instance_valid(l):
				l.queue_free()
			flashes.remove_at(i)
		else:
			var k: float = 1.0 - fl["t"] / fl["dur"]
			l.light_energy = fl["e0"] * k * k
