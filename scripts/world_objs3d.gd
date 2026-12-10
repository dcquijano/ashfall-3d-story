class_name WorldObjs3D
extends RefCounted
## 3D world interactive objects: Telegraphed Hazards, Loot Beams & Pickups,
## Descent Portal, Interactive Story Shrines, and Sanctuary NPC Elder Rowan.


class Hazard3D extends Node3D:
	var game
	var radius: float = 3.5
	var delay: float = 1.0
	var dmg: float = 10.0
	var color: Color = Color(1.0, 0.22, 0.12)
	var t: float = 0.0
	var fired: bool = false
	var outer_m: MeshInstance3D
	var fill_m: MeshInstance3D

	func setup(g, pos: Vector3, r: float, dly: float, d: float, col: Color) -> void:
		game = g
		position = Vector3(pos.x, 0.04, pos.z)
		radius = r
		delay = dly
		dmg = d
		color = col
		var mat_o := StandardMaterial3D.new()
		mat_o.albedo_color = col
		mat_o.emission_enabled = true
		mat_o.emission = col
		mat_o.emission_energy_multiplier = 2.8
		mat_o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_o.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat_o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outer_m = MeshInstance3D.new()
		var tr := TorusMesh.new()
		tr.inner_radius = r * 0.92
		tr.outer_radius = r
		tr.rings = 32
		outer_m.mesh = tr
		outer_m.scale = Vector3(1.0, 0.2, 1.0)
		outer_m.material_override = mat_o
		outer_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(outer_m)

		var mat_f := StandardMaterial3D.new()
		mat_f.albedo_color = Color(col.r, col.g, col.b, 0.32)
		mat_f.emission_enabled = true
		mat_f.emission = col
		mat_f.emission_energy_multiplier = 1.5
		mat_f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_f.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat_f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fill_m = MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		cy.height = 0.02
		fill_m.mesh = cy
		fill_m.scale = Vector3(0.05, 1.0, 0.05)
		fill_m.material_override = mat_f
		fill_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fill_m)

	func _process(delta: float) -> void:
		t += delta
		var k: float = clampf(t / maxf(delay, 0.01), 0.0, 1.0)
		fill_m.scale = Vector3(radius * k, 1.0, radius * k)
		if not fired and t >= delay:
			fired = true
			game.vfx.ring(position, radius * 0.3, radius, 0.35, color)
			game.vfx.burst(position, color, 16, 8.0, 1.1, 0.5)
			game.vfx.add_scorch(position, radius * 0.75, color)
			game.sfx.play("boom", -2.0, 1.0)
			game.shake(0.32)
			var p = game.player
			if p != null and not p.dead and Vector2(p.position.x - position.x, p.position.z - position.z).length() <= radius + p.radius * 0.5:
				p.take_damage(dmg, position)
		if t >= delay + 0.3:
			queue_free()


class Pickup3D extends Node3D:
	var game
	var type: String = "gold" # gold | potion | item | crystal
	var item: Dictionary = {}
	var amount: int = 0
	var t: float = 0.0
	var vel: Vector3 = Vector3.ZERO
	var body: Node3D
	var full_msg_t: float = 0.0

	func setup(g, pos: Vector3, tp: String, amt: int = 0, it: Dictionary = {}) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		type = tp
		amount = amt
		item = it
		var a: float = randf() * TAU
		vel = Vector3(cos(a) * randf_range(1.8, 4.2), randf_range(4.2, 6.2), sin(a) * randf_range(1.8, 4.2))
		body = Node3D.new()
		add_child(body)
		match type:
			"gold":
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(1.0, 0.82, 0.22)
				m.metallic = 0.9
				m.roughness = 0.2
				m.emission_enabled = true
				m.emission = Color(1.0, 0.75, 0.15)
				m.emission_energy_multiplier = 0.8
				var mi := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				cy.top_radius = 0.24
				cy.bottom_radius = 0.24
				cy.height = 0.1
				mi.mesh = cy
				mi.position.y = 0.12
				mi.material_override = m
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(mi)
			"potion":
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.9, 0.12, 0.14)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.18, 0.18)
				m.emission_energy_multiplier = 2.0
				var mi := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.22
				sp.height = 0.44
				mi.mesh = sp
				mi.position.y = 0.26
				mi.material_override = m
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(mi)
			"crystal":
				var cm := StandardMaterial3D.new()
				cm.albedo_color = Color(0.55, 0.90, 1.0)
				cm.metallic = 0.35
				cm.roughness = 0.12
				cm.emission_enabled = true
				cm.emission = Color(0.46, 0.78, 1.0)
				cm.emission_energy_multiplier = 2.6
				var top_c := MeshInstance3D.new()
				var cy1 := CylinderMesh.new()
				cy1.top_radius = 0.01; cy1.bottom_radius = 0.17; cy1.height = 0.28; cy1.radial_segments = 6
				top_c.mesh = cy1; top_c.position.y = 0.44; top_c.material_override = cm
				top_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(top_c)
				var bot_c := MeshInstance3D.new()
				var cy2 := CylinderMesh.new()
				cy2.top_radius = 0.17; cy2.bottom_radius = 0.01; cy2.height = 0.22; cy2.radial_segments = 6
				bot_c.mesh = cy2; bot_c.position.y = 0.20; bot_c.material_override = cm
				bot_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(bot_c)
				var cb := MeshInstance3D.new()
				var bcm := CylinderMesh.new()
				bcm.top_radius = 0.04; bcm.bottom_radius = 0.14; bcm.height = 2.6
				cb.mesh = bcm; cb.position.y = 1.3
				var cbmat := StandardMaterial3D.new()
				cbmat.albedo_color = Color(0.45, 0.85, 1.0, 0.36)
				cbmat.emission_enabled = true; cbmat.emission = Color(0.42, 0.82, 1.0); cbmat.emission_energy_multiplier = 2.2
				cbmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				cbmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				cbmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				cb.material_override = cbmat; cb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(cb)
			"item":
				var r: int = int(item["rarity"])
				var c: Color = Items.RARITY_COLORS[r]
				var m := StandardMaterial3D.new()
				m.albedo_color = c
				m.metallic = 0.72
				m.roughness = 0.22
				m.emission_enabled = true
				m.emission = c
				m.emission_energy_multiplier = 2.8 if r == 3 else (2.4 if r == 2 else 2.2)
				var box := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.44, 0.44, 0.44)
				box.mesh = bm
				box.position.y = 0.36
				box.material_override = m
				box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(box)
				# Dramatic vertical Diablo loot light beam (vivid Emerald for Uncommon, Gold for Rare, Blazing Orange for Legendary!)
				if r >= 1:
					var beam := MeshInstance3D.new()
					var bc := CylinderMesh.new()
					var bh: float = 6.4 if r == 3 else (4.3 if r == 2 else 3.1)
					bc.top_radius = 0.07 if r == 3 else 0.055
					bc.bottom_radius = 0.26 if r == 3 else (0.18 if r == 2 else 0.15)
					bc.height = bh
					beam.mesh = bc
					beam.position.y = bh * 0.5
					var bmat := StandardMaterial3D.new()
					bmat.albedo_color = Color(c.r, c.g, c.b, 0.48 if r >= 2 else 0.44)
					bmat.emission_enabled = true
					bmat.emission = c
					bmat.emission_energy_multiplier = 3.5 if r == 3 else (2.5 if r == 2 else 2.2)
					bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
					bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					beam.material_override = bmat
					beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(beam)
				if r >= 3:
					var l := OmniLight3D.new()
					l.light_color = c
					l.light_energy = 2.8
					l.omni_range = 7.0
					l.position.y = 1.0
					add_child(l)

	func _process(delta: float) -> void:
		t += delta
		full_msg_t -= delta
		if body.position.y > 0.0 or vel.y > 0.0:
			body.position.y += vel.y * delta
			vel.y -= 20.0 * delta
			if body.position.y <= 0.0:
				body.position.y = 0.0
				vel.y = 0.0
			position = game.dungeon.move_entity(position, Vector3(vel.x, 0.0, vel.z) * delta, 0.25)
			vel.x *= maxf(0.0, 1.0 - 4.0 * delta)
			vel.z *= maxf(0.0, 1.0 - 4.0 * delta)
		body.rotation.y += delta * 2.2
		var p = game.player
		if p == null or p.dead:
			return
		var d: float = Vector2(position.x - p.position.x, position.z - p.position.z).length()
		var mag_r: float = 6.8 if (p.equipped_pet != "" and type == "gold") else 4.5
		if type != "item" and d < mag_r and t > 0.4:
			var step_v: Vector3 = (p.position - position)
			step_v.y = 0.0
			if step_v.length() > 0.05:
				position += step_v.normalized() * (10.5 + (mag_r - d) * 3.0) * delta
			d = Vector2(position.x - p.position.x, position.z - p.position.z).length()
		if d < (1.05 if type != "item" else 1.48) and t > 0.45:
			_collect(p)

	func _collect(p) -> void:
		match type:
			"gold":
				p.gold += amount
				game.sfx.play("coin", -6.0)
				game.float_text(position + Vector3(0, 1.0, 0), "+%d gold" % amount, Color(1.0, 0.88, 0.3), 15)
				game.request_autosave()
				queue_free()
			"crystal":
				p.crystals += maxi(1, amount)
				game.sfx.play("levelup", -5.0, 1.35)
				game.vfx.ring(position, 0.3, 2.4, 0.35, Color(0.45, 0.88, 1.0))
				game.float_text(position + Vector3(0, 1.15, 0), "+%d Arcane Crystal!" % maxi(1, amount), Color(0.55, 0.92, 1.0), 17)
				game.hud.log_msg("Collected +%d Arcane Crystal! (Use in [U] Stats or Shop)" % maxi(1, amount), Color(0.52, 0.92, 1.0))
				game.request_autosave()
				queue_free()
			"potion":
				p.potions = mini(p.potions + 1, 9)
				game.sfx.play("pickup", -4.0)
				game.float_text(position + Vector3(0, 1.0, 0), "+1 Potion", Color(1.0, 0.35, 0.35), 16)
				game.request_autosave()
				queue_free()
			"item":
				var r_idx: int = int(item["rarity"])
				var r_tag: String = Items.RARITY_NAMES[clampi(r_idx, 0, Items.RARITY_NAMES.size() - 1)]
				if r_idx == 0:
					var v: int = Items.value(item)
					p.gold += v
					game.sfx.play("coin", -6.0)
					game.float_text(position + Vector3(0, 1.0, 0), "+%d gold (salvaged)" % v, Color(0.8, 0.8, 0.8), 14)
					game.item_pickups.erase(self)
					game.request_autosave()
					queue_free()
				elif p.add_item(item):
					game.sfx.play("legendary" if r_idx == 3 else "pickup")
					game.hud.log_msg("Looted [%s] %s" % [r_tag, item["name"]], Items.RARITY_COLORS[r_idx])
					game.item_pickups.erase(self)
					game.request_autosave()
					queue_free()
				elif full_msg_t <= 0.0:
					full_msg_t = 2.0
					game.hud.log_msg("Satchel is full! (Press I)", Color(1.0, 0.4, 0.4))


class Portal3D extends Node3D:
	var game
	var ring_m: MeshInstance3D
	var t: float = 0.0
	var used: bool = false

	func setup(g, pos: Vector3) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.68, 0.42, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.68, 0.38, 1.0)
		mat.emission_energy_multiplier = 3.8
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_m = MeshInstance3D.new()
		var tr := TorusMesh.new()
		tr.inner_radius = 1.05
		tr.outer_radius = 1.38
		ring_m.mesh = tr
		ring_m.position.y = 1.65
		ring_m.rotation.x = PI * 0.5
		ring_m.material_override = mat
		add_child(ring_m)
		var aura := Vfx3D.Aura3D.new()
		aura.setup(1.75, Color(0.7, 0.45, 1.0))
		add_child(aura)
		var l := OmniLight3D.new()
		l.light_color = Color(0.68, 0.42, 1.0)
		l.light_energy = 4.2
		l.omni_range = 10.0
		l.position.y = 1.8
		add_child(l)

	func _process(delta: float) -> void:
		t += delta
		ring_m.rotation.z += delta * 2.4
		var p = game.player
		if not used and p != null and not p.dead and game.state == "playing":
			if Vector2(p.position.x - position.x, p.position.z - position.z).length() < 1.6:
				used = true
				game.next_floor()


class Shrine3D extends Node3D:
	var game
	var shrine_idx: int = 0
	var shrine_name: String = "Reliquary"
	var color: Color = Color(0.45, 0.85, 1.0)
	var activated: bool = false
	var crystal: MeshInstance3D
	var aura: Vfx3D.Aura3D
	var light: OmniLight3D
	var t: float = 0.0

	func setup(g, pos: Vector3, idx: int, nm: String, col: Color) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		shrine_idx = idx
		shrine_name = nm
		color = col
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.24, 0.22, 0.25)
		stone.roughness = 0.82
		var ped := MeshInstance3D.new()
		var c1 := CylinderMesh.new()
		c1.top_radius = 0.55
		c1.bottom_radius = 0.72
		c1.height = 1.0
		ped.mesh = c1
		ped.position.y = 0.5
		ped.material_override = stone
		add_child(ped)

		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = col
		cmat.emission_enabled = true
		cmat.emission = col
		cmat.emission_energy_multiplier = 3.8
		crystal = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.45, 0.95, 0.45)
		crystal.mesh = bm
		crystal.position.y = 1.65
		crystal.rotation = Vector3(0.4, 0.0, 0.4)
		crystal.material_override = cmat
		add_child(crystal)

		aura = Vfx3D.Aura3D.new()
		aura.setup(1.55, col)
		add_child(aura)

		light = OmniLight3D.new()
		light.light_color = col
		light.light_energy = 3.5
		light.omni_range = 9.0
		light.position.y = 2.0
		add_child(light)

	func _process(delta: float) -> void:
		t += delta
		if not activated:
			crystal.rotation.y += delta * 1.8
			crystal.position.y = 1.65 + sin(t * 3.0) * 0.14
			var p = game.player
			if p != null and not p.dead and game.state == "playing":
				if Vector2(p.position.x - position.x, p.position.z - position.z).length() < 2.2:
					_activate()

	func activate() -> void:
		if not activated:
			_activate()

	func _activate() -> void:
		activated = true
		crystal.visible = false
		aura.visible = false
		light.light_energy = 0.4
		game.on_shrine_activated(self)


class SanctuaryNpc3D extends Node3D:
	## 7 Sanctuary Town NPCs, each with a custom 3D medieval house/shopfront behind them & Act-reactive lore:
	## Mayor Aldric, Elder Rowan, Blacksmith Varek, Mystic Lyra, Alchemist Seraphina, Quartermaster Torin, Sister Isolde.
	var game
	var role: String = "rowan" # mayor | rowan | varek | lyra | seraphina | torin | isolde
	var display_name: String = "Elder Rowan"
	var subtitle: String = "Chronicle Keeper"
	var accent: Color = Color(1.0, 0.85, 0.35)
	var rig: Rig3D
	var stable_mount: Rig3D
	var orb_crystals: Array = []
	var talked: bool = false
	var t: float = 0.0

	func setup(g, pos: Vector3, r: String, house_yaw: float = 0.0) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		role = r
		rig = Rig3D.new()
		match r:
			"mayor":
				display_name = "Mayor Aldric"
				subtitle = "Lord Mayor of Ashfall"
				accent = Color(1.0, 0.78, 0.3)
				rig.build_enemy("npc_mayor", 1.0)
			"rowan":
				display_name = "Elder Rowan"
				subtitle = "Chronicle & Quests"
				accent = Color(1.0, 0.86, 0.42)
				rig.build_enemy("npc_rowan", 1.0)
			"varek":
				display_name = "Blacksmith Varek"
				subtitle = "Master Armorsmith"
				accent = Color(1.0, 0.56, 0.24)
				rig.build_enemy("npc_varek", 1.0)
				_build_anvil()
			"lyra":
				display_name = "Mystic Lyra"
				subtitle = "Occultist & Relics"
				accent = Color(0.8, 0.5, 1.0)
				rig.build_enemy("npc_lyra", 1.0)
				_build_lectern()
			"seraphina":
				display_name = "Alchemist Seraphina"
				subtitle = "Apothecary & Elixirs"
				accent = Color(0.32, 0.95, 0.64)
				rig.build_enemy("npc_seraphina", 1.0)
				_build_cauldron()
			"torin":
				display_name = "Quartermaster Torin"
				subtitle = "Armory & Bounties"
				accent = Color(0.5, 0.82, 1.0)
				rig.build_enemy("npc_torin", 1.0)
				_build_armory()
			"isolde":
				display_name = "Sister Isolde"
				subtitle = "Cathedral Healer"
				accent = Color(1.0, 0.94, 0.68)
				rig.build_enemy("npc_isolde", 1.0)
				_build_font()
			"garrick":
				display_name = "Captain Garrick"
				subtitle = "Watchtower & Walls"
				accent = Color(0.38, 0.86, 1.0)
				rig.build_enemy("npc_garrick", 1.0)
		add_child(rig)
		_build_house(r, house_yaw)
		var ring := Vfx3D.Aura3D.new()
		ring.setup(0.9, accent, 0.9, 0.3)
		add_child(ring)

	func _hmat(c: Color, met: float = 0.06, rough: float = 0.82, em: Color = Color.BLACK, eme: float = 0.0, pbr: String = "") -> StandardMaterial3D:
		Rig3D._ensure_pbr_tex()
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = met
		m.roughness = rough
		if pbr != "" and Rig3D._pbr_tex.has(pbr):
			m.albedo_texture = Rig3D._pbr_tex[pbr]
			m.normal_enabled = true
			m.normal_texture = Rig3D._pbr_norm[pbr]
			m.normal_scale = 0.95 if pbr == "metal" else 0.80
			m.uv1_scale = Vector3(1.5, 1.5, 1.5)
		if eme > 0.0:
			m.emission_enabled = true
			m.emission = em
			m.emission_energy_multiplier = eme
		return m

	func _add_hb(parent: Node3D, sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, cast_sh: bool = false) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

	func _add_hcyl(parent: Node3D, rt: float, rb: float, h: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, segs: int = 10) -> void:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
		mi.mesh = cm; mi.material_override = mat; mi.position = pos; mi.rotation = rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

	func _build_house(r: String, house_yaw: float) -> void:
		## Builds a realistic, textured 3D medieval house/workshop behind each Sanctuary NPC
		## with timber framing, X-braces, mullioned windows, hanging lanterns, specialized shop displays,
		## and randomized rustic town clutter (barrels, crates, firewood, banners)!
		var pivot := Node3D.new()
		pivot.rotation.y = house_yaw
		add_child(pivot)
		var h := Node3D.new()
		h.position = Vector3(0, 0, -2.35) # sits cleanly behind the NPC facing +Z toward the courtyard
		pivot.add_child(h)

		var timber := _hmat(Color(0.22, 0.14, 0.085), 0.04, 0.86, Color.BLACK, 0.0, "wood")
		var door_m := _hmat(Color(0.18, 0.105, 0.06), 0.08, 0.82, Color.BLACK, 0.0, "wood")
		var stone_base := _hmat(Color(0.28, 0.27, 0.30), 0.08, 0.84, Color.BLACK, 0.0, "cloth")
		var gold_m := _hmat(Color(0.84, 0.66, 0.26), 0.86, 0.28, Color.BLACK, 0.0, "metal")
		var iron_m := _hmat(Color(0.22, 0.23, 0.27), 0.88, 0.32, Color.BLACK, 0.0, "metal")
		var lantern_m := _hmat(Color(1.0, 0.80, 0.34), 0.05, 0.15, Color(1.0, 0.72, 0.24), 1.65)
		var barrel_m := _hmat(Color(0.30, 0.19, 0.11), 0.06, 0.82, Color.BLACK, 0.0, "wood")
		var hay_m := _hmat(Color(0.76, 0.62, 0.28), 0.02, 0.94, Color.BLACK, 0.0, "cloth")

		if r == "garrick":
			# Captain Garrick: Tall 3D Stone Watchtower + Crenelated Fortress Curtain Wall Wings + Guard Pike Rack!
			var st_m := _hmat(Color(0.32, 0.30, 0.35), 0.08, 0.86, Color.BLACK, 0.0, "cloth")
			var st_d := _hmat(Color(0.20, 0.19, 0.24), 0.10, 0.88, Color.BLACK, 0.0, "cloth")
			var bn_m := _hmat(Color(0.70, 0.13, 0.14), 0.06, 0.78, Color.BLACK, 0.0, "cloth")
			var sl_m := _hmat(Color(1.0, 0.76, 0.32), 0.05, 0.2, Color(1.0, 0.68, 0.22), 1.35)
			_add_hcyl(h, 1.12, 1.32, 4.4, st_m, Vector3(0, 2.2, 0), Vector3.ZERO, 8)
			_add_hcyl(h, 1.44, 1.14, 0.58, st_d, Vector3(0, 4.55, 0), Vector3.ZERO, 8)
			for mi in 8:
				var a: float = TAU * mi / 8.0
				_add_hb(h, Vector3(0.44, 0.50, 0.30), st_m, Vector3(sin(a) * 1.28, 5.04, cos(a) * 1.28), Vector3(0, a, 0))
			_add_hb(h, Vector3(0.24, 0.70, 0.14), sl_m, Vector3(0, 3.05, 1.16))
			_add_hb(h, Vector3(0.74, 1.55, 0.08), bn_m, Vector3(0, 1.68, 1.24))
			_add_hb(h, Vector3(0.84, 0.12, 0.14), gold_m, Vector3(0, 2.48, 1.26))
			for side in [-1.0, 1.0]:
				_add_hb(h, Vector3(2.2, 2.35, 0.82), st_m, Vector3(side * 2.1, 1.18, -0.15))
				_add_hb(h, Vector3(2.25, 0.24, 0.96), st_d, Vector3(side * 2.1, 2.42, -0.15))
				for wx in [-0.68, 0.0, 0.68]:
					_add_hb(h, Vector3(0.44, 0.44, 0.34), st_m, Vector3(side * 2.1 + wx, 2.72, 0.1))
				# Mounted Garrison Shields on curtain walls
				_add_hb(h, Vector3(0.48, 0.62, 0.08), iron_m, Vector3(side * 1.85, 1.45, 0.30))
				_add_hb(h, Vector3(0.18, 0.42, 0.10), gold_m, Vector3(side * 1.85, 1.45, 0.32))
			return

		if r == "lyra":
			# Mystic Lyra: Gothic Stone Arcane Spire Tower + Stained Violet Windows + Orbiting Crystals!
			var tower_m := _hmat(Color(0.22, 0.18, 0.28), 0.08, 0.82, Color.BLACK, 0.0, "cloth")
			var roof_m := _hmat(Color(0.14, 0.08, 0.24), 0.16, 0.68, Color.BLACK, 0.0, "cloth")
			var win_m := _hmat(Color(0.72, 0.42, 0.98), 0.1, 0.2, Color(0.68, 0.36, 0.95), 1.4)
			var cry_m := _hmat(Color(0.55, 0.86, 1.0), 0.22, 0.14, Color(0.50, 0.78, 1.0), 2.1)
			_add_hcyl(h, 1.12, 1.32, 3.0, tower_m, Vector3(0, 1.5, 0), Vector3.ZERO, 8)
			_add_hcyl(h, 1.24, 1.24, 0.22, stone_base, Vector3(0, 2.95, 0), Vector3.ZERO, 8)
			_add_hcyl(h, 0.06, 1.62, 1.95, roof_m, Vector3(0, 4.02, 0), Vector3.ZERO, 8)
			_add_hcyl(h, 0.02, 0.08, 0.55, gold_m, Vector3(0, 5.15, 0), Vector3.ZERO, 6)
			_add_hb(h, Vector3(0.78, 1.42, 0.14), door_m, Vector3(0, 0.72, 1.22))
			_add_hb(h, Vector3(0.92, 0.14, 0.20), stone_base, Vector3(0, 1.46, 1.24))
			_add_hb(h, Vector3(0.48, 0.68, 0.12), win_m, Vector3(0, 2.15, 1.15))
			_add_hb(h, Vector3(0.06, 0.68, 0.15), timber, Vector3(0, 2.15, 1.16))
			_add_hb(h, Vector3(0.48, 0.06, 0.15), timber, Vector3(0, 2.15, 1.16))
			# Orbiting Arcane Crystals above spire!
			for ci in 3:
				var oc := MeshInstance3D.new()
				var ocy := CylinderMesh.new()
				ocy.top_radius = 0.02; ocy.bottom_radius = 0.12; ocy.height = 0.38; ocy.radial_segments = 6
				oc.mesh = ocy; oc.material_override = cry_m; oc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				h.add_child(oc)
				orb_crystals.append(oc)
			return

		# Detailed Half-Timbered Medieval Houses for Mayor, Varek, Seraphina, Torin, Isolde & Rowan!
		var w: float = 3.55 if r == "mayor" else (3.15 if r in ["varek", "torin"] else 2.85)
		var d: float = 2.45 if r == "mayor" else 2.15
		var hh: float = 2.75 if r == "mayor" else (2.55 if r == "isolde" else 2.25)
		var wall_c := Color(0.38, 0.34, 0.29)
		var roof_c := Color(0.18, 0.14, 0.16)
		var win_c := Color(1.0, 0.76, 0.34)
		var banner_c := Color(0.64, 0.14, 0.14)
		match r:
			"mayor":
				wall_c = Color(0.44, 0.39, 0.33); roof_c = Color(0.34, 0.11, 0.11); win_c = Color(1.0, 0.80, 0.38); banner_c = Color(0.74, 0.14, 0.14)
			"varek":
				wall_c = Color(0.28, 0.26, 0.27); roof_c = Color(0.16, 0.13, 0.14); win_c = Color(1.0, 0.46, 0.12); banner_c = Color(0.80, 0.34, 0.10)
			"seraphina":
				wall_c = Color(0.30, 0.35, 0.29); roof_c = Color(0.12, 0.24, 0.18); win_c = Color(0.26, 0.90, 0.54); banner_c = Color(0.16, 0.58, 0.36)
			"torin":
				wall_c = Color(0.28, 0.31, 0.36); roof_c = Color(0.18, 0.23, 0.30); win_c = Color(0.62, 0.84, 1.0); banner_c = Color(0.20, 0.42, 0.72)
			"isolde":
				wall_c = Color(0.50, 0.48, 0.43); roof_c = Color(0.22, 0.20, 0.26); win_c = Color(1.0, 0.88, 0.50); banner_c = Color(0.86, 0.74, 0.34)
			"rowan":
				wall_c = Color(0.38, 0.32, 0.25); roof_c = Color(0.22, 0.15, 0.11); win_c = Color(1.0, 0.78, 0.40); banner_c = Color(0.68, 0.52, 0.22)

		var wall_m := _hmat(wall_c, 0.04, 0.86, Color.BLACK, 0.0, "cloth")
		var roof_m := _hmat(roof_c, 0.10, 0.76, Color.BLACK, 0.0, "wood")
		var win_m := _hmat(win_c, 0.05, 0.18, win_c, 1.35)
		var ban_m := _hmat(banner_c, 0.06, 0.78, Color.BLACK, 0.0, "cloth")

		# Stone foundation plinth + textured timber-framed walls + mid-story timber fascia
		_add_hb(h, Vector3(w + 0.24, 0.50, d + 0.24), stone_base, Vector3(0, 0.25, 0))
		_add_hb(h, Vector3(w, hh, d), wall_m, Vector3(0, hh * 0.5 + 0.24, 0))
		_add_hb(h, Vector3(w + 0.16, 0.14, d + 0.16), timber, Vector3(0, hh * 0.52 + 0.24, 0))
		# 4 Corner oak pillars + front timber cross-braces
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_add_hb(h, Vector3(0.18, hh + 0.18, 0.18), timber, Vector3(sx * (w * 0.5), hh * 0.5 + 0.24, sz * (d * 0.5)))
			# Diagonal half-timber cross-beams on front corners
			_add_hb(h, Vector3(0.10, 1.05, 0.10), timber, Vector3(sx * (w * 0.35), hh * 0.74 + 0.2, d * 0.5 + 0.02), Vector3(0, 0, sx * 0.52))
		_add_hb(h, Vector3(w + 0.18, 0.16, d + 0.18), timber, Vector3(0, hh + 0.24, 0))

		# Detailed Front Oak Doorway + Iron Studs + Stone Doorstep + Hanging Wrought-Iron Porch Lantern!
		_add_hb(h, Vector3(0.84, 1.44, 0.14), door_m, Vector3(0, 0.74, d * 0.5 + 0.02))
		_add_hb(h, Vector3(0.98, 0.14, 0.22), timber, Vector3(0, 1.48, d * 0.5 + 0.05))
		_add_hb(h, Vector3(1.16, 0.16, 0.48), stone_base, Vector3(0, 0.08, d * 0.5 + 0.24))
		# Hanging Porch Sign & Glowing Iron Lantern bracket beside door
		_add_hb(h, Vector3(0.46, 0.06, 0.06), iron_m, Vector3(0.62, 1.62, d * 0.5 + 0.24), Vector3(0, 0.25, 0))
		_add_hb(h, Vector3(0.16, 0.24, 0.16), lantern_m, Vector3(0.76, 1.46, d * 0.5 + 0.28))

		# Glowing Mullioned Windows with Timber Crossbars
		for wx_pos in ([-w * 0.32, w * 0.32] if r in ["mayor", "isolde", "rowan"] else [-w * 0.32]):
			_add_hb(h, Vector3(0.54, 0.58, 0.10), win_m, Vector3(wx_pos, 1.38, d * 0.5 + 0.02))
			_add_hb(h, Vector3(0.62, 0.07, 0.14), timber, Vector3(wx_pos, 1.07, d * 0.5 + 0.04))
			_add_hb(h, Vector3(0.05, 0.58, 0.13), timber, Vector3(wx_pos, 1.38, d * 0.5 + 0.04))
			_add_hb(h, Vector3(0.54, 0.05, 0.13), timber, Vector3(wx_pos, 1.38, d * 0.5 + 0.04))
		if not (r in ["mayor", "isolde", "rowan"]):
			_add_hb(h, Vector3(0.48, 0.82, 0.08), ban_m, Vector3(w * 0.32, 1.46, d * 0.5 + 0.05))
			_add_hb(h, Vector3(0.54, 0.08, 0.10), gold_m, Vector3(w * 0.32, 1.88, d * 0.5 + 0.06))

		# Specialized Architecture per NPC House!
		if r == "mayor":
			# Grand 2-Story Pillared Portico + Heraldic Crest + Twin Banners
			for px in [-0.72, 0.72]:
				_add_hcyl(h, 0.12, 0.14, 1.92, stone_base, Vector3(px, 0.96, d * 0.5 + 0.52), Vector3.ZERO, 8)
			_add_hb(h, Vector3(1.88, 0.18, 0.76), roof_m, Vector3(0, 1.98, d * 0.5 + 0.38), Vector3(0.18, 0, 0))
			_add_hb(h, Vector3(0.76, 0.92, 0.08), ban_m, Vector3(0, 2.38, d * 0.5 + 0.08))
			_add_hb(h, Vector3(0.28, 0.28, 0.10), gold_m, Vector3(0, 2.42, d * 0.5 + 0.11))
		elif r == "varek":
			# Blacksmith Forge Hearth & Glowing Furnace Mouth + Chimney Stack + Awning!
			_add_hb(h, Vector3(0.74, 2.05, 0.74), stone_base, Vector3(w * 0.36, hh + 0.72, -0.15))
			_add_hb(h, Vector3(0.92, 1.15, 0.65), stone_base, Vector3(-w * 0.5 - 0.32, 0.58, 0.25))
			var fire_m := _hmat(Color(1.0, 0.42, 0.08), 0.0, 0.2, Color(1.0, 0.36, 0.06), 2.4)
			_add_hb(h, Vector3(0.54, 0.46, 0.38), fire_m, Vector3(-w * 0.5 - 0.32, 0.62, 0.46))
			# Quenching oak barrel beside furnace
			_add_hcyl(h, 0.28, 0.26, 0.68, barrel_m, Vector3(-w * 0.5 - 0.38, 0.34, 1.15), Vector3.ZERO, 10)
			_add_hcyl(h, 0.29, 0.29, 0.06, iron_m, Vector3(-w * 0.5 - 0.38, 0.52, 1.15), Vector3.ZERO, 10)
		elif r == "torin":
			# Royal Mount Stables Corral + Hay Bales + Tethered Live 3D Warhorse beside Torin's Armory!
			var corral := Node3D.new()
			corral.position = Vector3(-w * 0.5 - 1.25, 0.0, 0.55)
			h.add_child(corral)
			# Timber stable lean-to roof & hitching rail
			for fx in [-0.95, 0.95]:
				_add_hb(corral, Vector3(0.14, 2.05, 0.14), timber, Vector3(fx, 1.02, -0.75))
				_add_hb(corral, Vector3(0.12, 1.15, 0.12), timber, Vector3(fx, 0.58, 0.85))
			_add_hb(corral, Vector3(2.15, 0.14, 1.55), roof_m, Vector3(0, 2.08, -0.18), Vector3(0.22, 0, 0))
			_add_hb(corral, Vector3(2.05, 0.10, 0.10), timber, Vector3(0, 0.92, 0.85))
			_add_hb(corral, Vector3(0.68, 0.44, 0.52), hay_m, Vector3(-0.55, 0.22, -0.25))
			# Live tethered animated 3D Warhorse inside the stable!
			stable_mount = Rig3D.new()
			stable_mount.build_standalone_mount("warhorse", 0.86)
			stable_mount.position = Vector3(0.18, 0.0, 0.08)
			stable_mount.rotation.y = 0.28
			corral.add_child(stable_mount)
		elif r == "seraphina":
			# Apothecary Herb-Drying Rack & Glowing Elixir Display Shelf!
			_add_hb(h, Vector3(1.10, 0.72, 0.46), timber, Vector3(-w * 0.5 - 0.48, 0.36, 0.55))
			var ph_cols: Array = [Color(0.95, 0.18, 0.18), Color(0.24, 0.95, 0.56), Color(0.32, 0.65, 1.0), Color(0.86, 0.36, 1.0)]
			for bi in ph_cols.size():
				var pm := _hmat(ph_cols[bi], 0.1, 0.15, ph_cols[bi], 1.5)
				_add_hcyl(h, 0.04, 0.085, 0.24, pm, Vector3(-w * 0.5 - 0.84 + bi * 0.24, 0.84, 0.55), Vector3.ZERO, 8)
		elif r == "rowan":
			# Scholar's Exterior Bookcase & Stacked Leather Tomes!
			_add_hb(h, Vector3(1.05, 0.88, 0.44), timber, Vector3(w * 0.5 + 0.45, 0.44, 0.45))
			for ti in 4:
				var bc: Color = [Color(0.55, 0.14, 0.14), Color(0.18, 0.32, 0.52), Color(0.22, 0.42, 0.22), Color(0.58, 0.44, 0.18)][ti]
				_add_hb(h, Vector3(0.18, 0.24, 0.26), _hmat(bc, 0.08, 0.8), Vector3(w * 0.5 + 0.18 + ti * 0.20, 1.00, 0.45))
		elif r == "isolde":
			# Cathedral Stone Buttresses & Glowing Rose Window
			for sx in [-1.0, 1.0]:
				_add_hb(h, Vector3(0.36, 1.85, 0.55), stone_base, Vector3(sx * (w * 0.5 + 0.14), 0.92, 0.2))
			_add_hcyl(h, 0.34, 0.34, 0.10, win_m, Vector3(0, 2.08, d * 0.5 + 0.04), Vector3(PI * 0.5, 0, 0), 12)

		# Roof style: Crenelated Battlements for Torin's Armory; Steep Shingled Gable Roof for others
		if r == "torin":
			_add_hb(h, Vector3(w + 0.28, 0.24, d + 0.28), stone_base, Vector3(0, hh + 0.34, 0))
			for bx in [-1.18, -0.40, 0.40, 1.18]:
				_add_hb(h, Vector3(0.38, 0.40, 0.26), stone_base, Vector3(bx, hh + 0.62, d * 0.5))
				_add_hb(h, Vector3(0.38, 0.40, 0.26), stone_base, Vector3(bx, hh + 0.62, -d * 0.5))
		else:
			var r_len: float = d * 0.72 + 0.42
			var r_y: float = hh + 0.76
			_add_hb(h, Vector3(w + 0.52, 0.18, r_len), roof_m, Vector3(0, r_y, d * 0.28), Vector3(0.58, 0, 0))
			_add_hb(h, Vector3(w + 0.52, 0.18, r_len), roof_m, Vector3(0, r_y, -d * 0.28), Vector3(-0.58, 0, 0))
			_add_hb(h, Vector3(w + 0.58, 0.20, 0.22), timber, Vector3(0, r_y + 0.46, 0))
			# Triangular wooden gable infill at left & right roof ends
			for gx in [-w * 0.5 + 0.06, w * 0.5 - 0.06]:
				_add_hb(h, Vector3(0.14, 0.75, d * 0.64), wall_m, Vector3(gx, hh + 0.58, 0))
			if r == "isolde":
				_add_hcyl(h, 0.02, 0.16, 1.12, gold_m, Vector3(0, r_y + 0.98, 0), Vector3.ZERO, 8)
				_add_hb(h, Vector3(0.38, 0.07, 0.07), gold_m, Vector3(0, r_y + 1.30, 0))

		# Randomized rustic exterior props beside each house (barrels, supply crates, stacked firewood!)
		var prop_side: float = 1.0 if r in ["varek", "torin", "seraphina"] else -1.0
		var roll_p: int = randi() % 3
		if roll_p == 0:
			_add_hcyl(h, 0.24, 0.22, 0.62, barrel_m, Vector3(prop_side * (w * 0.5 + 0.38), 0.31, 0.65), Vector3.ZERO, 10)
			_add_hcyl(h, 0.22, 0.20, 0.56, barrel_m, Vector3(prop_side * (w * 0.5 + 0.78), 0.28, 0.42), Vector3.ZERO, 10)
		elif roll_p == 1:
			_add_hb(h, Vector3(0.56, 0.52, 0.56), barrel_m, Vector3(prop_side * (w * 0.5 + 0.45), 0.26, 0.62), Vector3(0, 0.2, 0))
			_add_hb(h, Vector3(0.42, 0.40, 0.42), timber, Vector3(prop_side * (w * 0.5 + 0.45), 0.72, 0.62), Vector3(0, -0.35, 0))
		else:
			# Stacked firewood logs + lantern post
			for li in 3:
				_add_hcyl(h, 0.09, 0.09, 0.72, timber, Vector3(prop_side * (w * 0.5 + 0.45), 0.10 + li * 0.14, 0.62), Vector3(0, 0, PI * 0.5), 6)

	func _build_anvil() -> void:
		var iron := _hmat(Color(0.22, 0.22, 0.26), 0.88, 0.32, Color.BLACK, 0.0, "metal")
		var wood := _hmat(Color(0.30, 0.19, 0.11), 0.06, 0.84, Color.BLACK, 0.0, "wood")
		var steel := _hmat(Color(0.76, 0.80, 0.86), 0.92, 0.20, Color.BLACK, 0.0, "metal")
		var gold := _hmat(Color(0.86, 0.68, 0.28), 0.88, 0.26, Color.BLACK, 0.0, "metal")
		# Forged Iron Anvil + Glowing Molten Sword Blank
		_add_hb(self, Vector3(0.55, 0.65, 0.40), iron, Vector3(0.95, 0.32, 0.20))
		_add_hb(self, Vector3(0.94, 0.22, 0.44), iron, Vector3(0.95, 0.72, 0.20))
		var hot := _hmat(Color(1.0, 0.45, 0.10), 0.2, 0.25, Color(1.0, 0.38, 0.08), 2.6)
		_add_hb(self, Vector3(0.48, 0.06, 0.12), hot, Vector3(0.95, 0.86, 0.20))
		# Realistic 3D Blacksmith Weapon & Shield Display Rack displaying real forged weapons!
		var rack := Node3D.new()
		rack.position = Vector3(-1.15, 0.0, 0.05)
		rack.rotation.y = 0.35
		add_child(rack)
		_add_hb(rack, Vector3(1.42, 0.12, 0.42), wood, Vector3(0, 0.06, 0))
		for sx in [-0.62, 0.62]:
			_add_hb(rack, Vector3(0.10, 1.25, 0.10), wood, Vector3(sx, 0.66, -0.08))
		_add_hb(rack, Vector3(1.36, 0.09, 0.10), wood, Vector3(0, 1.05, -0.08))
		# 1. Forged Steel Greatsword on rack
		_add_hb(rack, Vector3(0.09, 1.02, 0.035), steel, Vector3(-0.36, 0.82, 0.04))
		_add_hb(rack, Vector3(0.28, 0.05, 0.06), gold, Vector3(-0.36, 0.32, 0.04))
		# 2. Double-Bit Waraxe on rack
		_add_hcyl(rack, 0.025, 0.028, 1.18, wood, Vector3(0.0, 0.64, 0.04))
		_add_hb(rack, Vector3(0.40, 0.24, 0.05), steel, Vector3(0.0, 1.08, 0.04))
		# 3. War Spear + Mounted Heater Shield on rack
		_add_hcyl(rack, 0.022, 0.024, 1.48, wood, Vector3(0.36, 0.76, 0.04))
		_add_hcyl(rack, 0.008, 0.06, 0.28, steel, Vector3(0.36, 1.54, 0.04))
		_add_hb(rack, Vector3(0.42, 0.56, 0.07), iron, Vector3(0.0, 0.48, 0.14))
		_add_hb(rack, Vector3(0.14, 0.38, 0.09), gold, Vector3(0.0, 0.48, 0.15))

	func _build_lectern() -> void:
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.22, 0.18, 0.26)
		stone.roughness = 0.8
		var col := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.24
		cy.bottom_radius = 0.34
		cy.height = 1.0
		col.mesh = cy
		col.position = Vector3(-0.95, 0.5, 0.2)
		col.material_override = stone
		add_child(col)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.8, 0.45, 1.0)
		cmat.emission_enabled = true
		cmat.emission = Color(0.78, 0.4, 1.0)
		cmat.emission_energy_multiplier = 2.8
		var orb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.2
		sp.height = 0.4
		orb.mesh = sp
		orb.position = Vector3(-0.95, 1.25, 0.2)
		orb.material_override = cmat
		add_child(orb)

	func _build_cauldron() -> void:
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.14, 0.15, 0.16)
		iron.metallic = 0.78
		iron.roughness = 0.42
		var pot := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.42
		sp.height = 0.68
		pot.mesh = sp
		pot.position = Vector3(0.98, 0.38, 0.15)
		pot.material_override = iron
		add_child(pot)
		var brew := StandardMaterial3D.new()
		brew.albedo_color = Color(0.16, 0.78, 0.42)
		brew.emission_enabled = true
		brew.emission = Color(0.14, 0.75, 0.38)
		brew.emission_energy_multiplier = 1.15
		var top := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.32
		cy.bottom_radius = 0.32
		cy.height = 0.08
		top.mesh = cy
		top.position = Vector3(0.98, 0.68, 0.15)
		top.material_override = brew
		add_child(top)
		# Red & green potions beside cauldron
		var flask_r := StandardMaterial3D.new()
		flask_r.albedo_color = Color(0.92, 0.16, 0.14)
		flask_r.emission_enabled = true
		flask_r.emission = Color(0.85, 0.14, 0.12)
		flask_r.emission_energy_multiplier = 1.6
		var f1 := MeshInstance3D.new()
		var fc := CylinderMesh.new()
		fc.top_radius = 0.05
		fc.bottom_radius = 0.11
		fc.height = 0.26
		f1.mesh = fc
		f1.position = Vector3(0.58, 0.13, 0.55)
		f1.material_override = flask_r
		add_child(f1)

	func _build_armory() -> void:
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.32, 0.2, 0.12)
		wood.roughness = 0.85
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.76, 0.58, 0.24)
		gold.metallic = 0.82
		gold.roughness = 0.32
		var chest := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.76, 0.46, 0.46)
		chest.mesh = cb
		chest.position = Vector3(0.98, 0.23, 0.15)
		chest.material_override = wood
		add_child(chest)
		var band := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.8, 0.08, 0.5)
		band.mesh = bb
		band.position = Vector3(0.98, 0.34, 0.15)
		band.material_override = gold
		add_child(band)
		# Upright weapon rack behind chest
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.7, 0.76, 0.84)
		steel.metallic = 0.9
		steel.roughness = 0.25
		for sx in [-0.22, 0.22]:
			var blade := MeshInstance3D.new()
			var bl := BoxMesh.new()
			bl.size = Vector3(0.06, 1.05, 0.1)
			blade.mesh = bl
			blade.position = Vector3(0.98 + sx, 0.72, -0.22)
			blade.rotation.z = sx * 0.45
			blade.material_override = steel
			add_child(blade)

	func _build_font() -> void:
		var marble := StandardMaterial3D.new()
		marble.albedo_color = Color(0.36, 0.34, 0.32)
		marble.roughness = 0.72
		var ped := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.42
		cy.bottom_radius = 0.28
		cy.height = 0.88
		ped.mesh = cy
		ped.position = Vector3(-0.98, 0.44, 0.15)
		ped.material_override = marble
		add_child(ped)
		var water := StandardMaterial3D.new()
		water.albedo_color = Color(0.95, 0.82, 0.38)
		water.emission_enabled = true
		water.emission = Color(0.95, 0.78, 0.32)
		water.emission_energy_multiplier = 1.15
		var basin := MeshInstance3D.new()
		var bcy := CylinderMesh.new()
		bcy.top_radius = 0.34
		bcy.bottom_radius = 0.34
		bcy.height = 0.08
		basin.mesh = bcy
		basin.position = Vector3(-0.98, 0.88, 0.15)
		basin.material_override = water
		add_child(basin)

	func _process(delta: float) -> void:
		var p = game.player
		if p != null and not p.dead:
			var dx: float = p.position.x - position.x
			var dz: float = p.position.z - position.z
			var d2: float = dx * dx + dz * dz
			if d2 > 784.0: # Hide & sleep entire Town NPC + house rig beyond 28m for high dungeon FPS!
				visible = false
				return
			visible = true
			t += delta
			rig.animate(delta, "idle")
			if stable_mount != null:
				stable_mount.animate_standalone_mount(delta)
			for ci in orb_crystals.size():
				var oc: MeshInstance3D = orb_crystals[ci]
				var oa: float = t * 1.4 + TAU * float(ci) / float(orb_crystals.size())
				oc.position = Vector3(cos(oa) * 1.38, 3.65 + sin(t * 2.4 + ci) * 0.18, sin(oa) * 1.38)
				oc.rotation.y = oa
			if d2 > 0.05:
				rig.rotation.y = lerp_angle(rig.rotation.y, atan2(dx, dz), minf(1.0, delta * 6.0))
		else:
			t += delta
			rig.animate(delta, "idle")
			if stable_mount != null:
				stable_mount.animate_standalone_mount(delta)


class Waypoint3D extends Node3D:
	## 3D Ashfall Town Waypoint Pedestal: carved rune dais, 4 obsidian obelisks, floating cyan crystal.
	var game
	var crystal: MeshInstance3D
	var t: float = 0.0

	func setup(g, pos: Vector3) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.22, 0.22, 0.27)
		stone.roughness = 0.78
		stone.metallic = 0.18
		var dais := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.45; cy.bottom_radius = 1.65; cy.height = 0.22; cy.radial_segments = 16
		dais.mesh = cy; dais.position.y = 0.11; dais.material_override = stone
		add_child(dais)
		# 4 Rune Obelisks around the Waypoint dais
		var ob_m := StandardMaterial3D.new()
		ob_m.albedo_color = Color(0.16, 0.18, 0.24)
		ob_m.metallic = 0.45; ob_m.roughness = 0.5
		for i in 4:
			var a: float = TAU * i / 4.0 + PI * 0.25
			var ob := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 1.05, 0.22)
			ob.mesh = bm
			ob.position = Vector3(cos(a) * 1.25, 0.56, sin(a) * 1.25)
			ob.rotation.y = -a
			ob.material_override = ob_m
			add_child(ob)
		var aura := Vfx3D.Aura3D.new()
		aura.setup(1.42, Color(0.32, 0.86, 1.0), 1.0, 0.42)
		aura.position.y = 0.24
		add_child(aura)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.4, 0.92, 1.0)
		cmat.emission_enabled = true
		cmat.emission = Color(0.3, 0.86, 1.0)
		cmat.emission_energy_multiplier = 2.0
		crystal = MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.45, 0.72, 0.45)
		crystal.mesh = pm
		crystal.position.y = 1.35
		crystal.material_override = cmat
		add_child(crystal)
		var l := OmniLight3D.new()
		l.light_color = Color(0.35, 0.86, 1.0)
		l.light_energy = 2.4
		l.omni_range = 8.5
		l.position.y = 1.5
		add_child(l)

	func _process(delta: float) -> void:
		t += delta
		if crystal != null:
			crystal.rotation.y = t * 1.6
			crystal.position.y = 1.35 + sin(t * 2.8) * 0.14


class TownPortal3D extends Node3D:
	## Bi-directional glowing cyan Diablo-style Town Portal (links Dungeon <-> Ashfall Town).
	var game
	var label: String = "Town Portal"
	var target_kind: String = "town" # town | dungeon
	var ring_m: MeshInstance3D
	var t: float = 0.0

	func setup(g, pos: Vector3, kind: String) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		target_kind = kind
		label = "Portal to Ashfall Town" if kind == "town" else "Return to Dungeon"
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.32, 0.86, 1.0, 0.9)
		mat.emission_enabled = true
		mat.emission = Color(0.28, 0.82, 1.0)
		mat.emission_energy_multiplier = 2.6
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_m = MeshInstance3D.new()
		var tr := TorusMesh.new()
		tr.inner_radius = 0.72; tr.outer_radius = 0.98
		ring_m.mesh = tr
		ring_m.position.y = 1.35
		ring_m.rotation.x = PI * 0.5
		ring_m.scale = Vector3(0.82, 1.0, 1.25)
		ring_m.material_override = mat
		add_child(ring_m)
		var core := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.7; sp.height = 1.9
		core.mesh = sp; core.position.y = 1.35; core.scale = Vector3(0.85, 1.0, 0.18)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.24, 0.72, 1.0, 0.42)
		cmat.emission_enabled = true
		cmat.emission = Color(0.28, 0.82, 1.0)
		cmat.emission_energy_multiplier = 1.4
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core.material_override = cmat
		add_child(core)
		var aura := Vfx3D.Aura3D.new()
		aura.setup(1.25, Color(0.3, 0.84, 1.0), 1.4, 0.45)
		add_child(aura)
		var l := OmniLight3D.new()
		l.light_color = Color(0.35, 0.86, 1.0)
		l.light_energy = 2.6
		l.omni_range = 8.0
		l.position.y = 1.4
		add_child(l)

	func _process(delta: float) -> void:
		t += delta
		if ring_m != null:
			ring_m.rotation.z = t * 2.2


class TownGuard3D extends Node3D:
	## Armored Ashfall Town Guard: supports "standby" (holding Gate/Watchtower posts)
	## and "roving" (marching perimeter patrol routes around Ashfall Town). Actively defends
	## the town gates against any approaching dungeon monsters, and players can click or press [E]
	## to switch any guard between Roving Patrol and Standby Post!
	var game
	var mode: String = "standby" # standby | roving
	var display_name: String = "Gate Sentinel"
	var subtitle: String = "Standby Watch"
	var accent: Color = Color(0.52, 0.82, 1.0)
	var home_pos: Vector3 = Vector3.ZERO
	var home_yaw: float = 0.0
	var patrol_pts: Array = []
	var patrol_idx: int = 0
	var pause_t: float = 0.0
	var atk_cd: float = 0.0
	var swing_t: float = 0.0
	var rig: Rig3D

	func setup(g, pos: Vector3, guard_mode: String, yaw: float = 0.0, route: Array = []) -> void:
		game = g
		position = Vector3(pos.x, 0.0, pos.z)
		home_pos = position
		home_yaw = yaw
		patrol_pts = route
		mode = guard_mode
		_sync_labels()
		rig = Rig3D.new()
		rig.build_minion("guard", false)
		rig.rotation.y = yaw
		add_child(rig)
		var ring := Vfx3D.Aura3D.new()
		ring.setup(0.75, accent, 0.75, 0.25)
		add_child(ring)

	func _sync_labels() -> void:
		if mode == "roving":
			display_name = "Town Patrol"
			subtitle = "Roving Watch"
			accent = Color(0.48, 0.88, 1.0)
		else:
			display_name = "Gate Sentinel"
			subtitle = "Standby Post"
			accent = Color(0.72, 0.82, 0.94)

	func toggle_stance() -> void:
		if mode == "standby":
			mode = "roving"
			if patrol_pts.is_empty():
				var c: Vector3 = game.dungeon.room_center_3d(game.dungeon.start_room)
				patrol_pts = [
					c + Vector3(-11.0, 0, -8.5), c + Vector3(11.0, 0, -8.5),
					c + Vector3(11.0, 0, 8.5), c + Vector3(-11.0, 0, 8.5),
				]
			patrol_idx = randi() % patrol_pts.size()
			pause_t = 0.0
		else:
			mode = "standby"
			home_pos = position
		_sync_labels()
		game.sfx.play("click")
		game.hud.log_msg("%s → %s" % [display_name, subtitle], accent)

	func _process(delta: float) -> void:
		var p = game.player
		if p == null or game.state != "playing":
			return
		var d2_p: float = (p.position.x - position.x) * (p.position.x - position.x) + (p.position.z - position.z) * (p.position.z - position.z)
		if d2_p > 784.0: # Hide & sleep Town Guards when player is deep in dungeon (> 28m away)
			visible = false
			return
		visible = true
		atk_cd = maxf(0.0, atk_cd - delta)
		swing_t = maxf(0.0, swing_t - delta)

		# 1. Intercept any enemy approaching the Town Walls/Gates!
		var foe = null
		var best_d: float = 9.5
		for e in game.enemies:
			if not is_instance_valid(e) or e.dead or e.is_prop:
				continue
			var d: float = Vector2(e.position.x - position.x, e.position.z - position.z).length()
			if d < best_d:
				best_d = d
				foe = e
		if foe != null:
			var to_f := Vector3(foe.position.x - position.x, 0.0, foe.position.z - position.z)
			var df: float = to_f.length()
			if df > 0.05:
				rig.rotation.y = lerp_angle(rig.rotation.y, atan2(to_f.x, to_f.z), minf(1.0, delta * 12.0))
			if df > 1.85:
				position = game.dungeon.move_entity(position, to_f.normalized() * 5.6 * delta, 0.52)
				rig.animate(delta, "run", 0.0, 1.15)
			else:
				if atk_cd <= 0.0:
					atk_cd = 0.95
					swing_t = 0.34
					var dmg_v: float = 16.0 + float(game.area_level) * 5.0
					game.hit_enemy(foe, dmg_v, false, position, 6.0)
					game.vfx.slash(position, atan2(to_f.x, to_f.z), 1.35, 1.8, 0.22, Color(0.55, 0.88, 1.0))
					game.sfx.play("swing", -9.0, 1.05)
				if swing_t > 0.0:
					rig.animate(delta, "melee", 1.0 - swing_t / 0.34)
				else:
					rig.animate(delta, "idle")
			return

		# 2. Roving Perimeter Patrol OR Standby Guard Post
		if mode == "roving" and patrol_pts.size() > 0:
			if pause_t > 0.0:
				pause_t -= delta
				rig.animate(delta, "idle")
				return
			var goal: Vector3 = patrol_pts[patrol_idx]
			var diff := Vector3(goal.x - position.x, 0.0, goal.z - position.z)
			var dist: float = diff.length()
			if dist < 0.75:
				patrol_idx = (patrol_idx + 1) % patrol_pts.size()
				pause_t = randf_range(1.6, 3.2)
				rig.animate(delta, "idle")
			else:
				var dir: Vector3 = diff / dist
				position = game.dungeon.move_entity(position, dir * 3.4 * delta, 0.5)
				rig.rotation.y = lerp_angle(rig.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 8.0))
				rig.animate(delta, "run", 0.0, 0.72)
		else:
			var back := Vector3(home_pos.x - position.x, 0.0, home_pos.z - position.z)
			if back.length() > 0.55:
				var dir_b: Vector3 = back.normalized()
				position = game.dungeon.move_entity(position, dir_b * 3.8 * delta, 0.5)
				rig.rotation.y = lerp_angle(rig.rotation.y, atan2(dir_b.x, dir_b.z), minf(1.0, delta * 8.0))
				rig.animate(delta, "run", 0.0, 0.8)
			else:
				rig.rotation.y = lerp_angle(rig.rotation.y, home_yaw, minf(1.0, delta * 5.0))
				rig.animate(delta, "idle")


class PetCompanion3D extends Node3D:
	## Sculpted animated 3D Companion Pet that trots or hovers beside the Hero & displays its aura!
	var game
	var pet_id: String = "hound"
	var display_name: String = "Sanctuary Hound"
	var accent: Color = Color(1.0, 0.84, 0.38)
	var rig: Rig3D
	var t: float = 0.0

	func setup(g, pid: String, start_pos: Vector3) -> void:
		game = g
		pet_id = pid
		var pd: Dictionary = Data.PETS.get(pid, Data.PETS["hound"])
		display_name = String(pd["name"])
		accent = pd["glow"]
		position = Vector3(start_pos.x, 0.0, start_pos.z)
		rig = Rig3D.new()
		rig.build_pet(pid)
		add_child(rig)
		var ring := Vfx3D.Aura3D.new()
		ring.setup(0.52, accent, 0.9, 0.25)
		add_child(ring)

	func _process(delta: float) -> void:
		var p = game.player
		if p == null or not is_instance_valid(p):
			return
		t += delta
		var right_v: Vector3 = Vector3(-p.facing.z, 0.0, p.facing.x).normalized()
		if right_v.length_squared() < 0.01:
			right_v = Vector3.RIGHT
		var target_pos: Vector3 = p.position + right_v * 1.45 - p.facing * 0.75
		target_pos.y = 0.0
		var diff: Vector3 = target_pos - position
		diff.y = 0.0
		var dist: float = diff.length()
		var moving: bool = false
		if dist > 10.0:
			position = target_pos
		elif dist > 0.35:
			moving = true
			var spd: float = clampf(dist * 4.5, 4.0, 14.5)
			position += diff.normalized() * minf(dist, spd * delta)
			rig.rotation.y = lerp_angle(rig.rotation.y, atan2(diff.x, diff.z), minf(1.0, delta * 10.0))
		else:
			rig.rotation.y = lerp_angle(rig.rotation.y, atan2(p.facing.x, p.facing.z), minf(1.0, delta * 6.0))
		rig.animate_pet(delta, moving)
