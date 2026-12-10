class_name Enemy3D
extends Node3D
## 3D articulated enemy (Skeleton, Ghoul, Brute, Archer, Cultist, Boss) and 3D destructible props (Barrel, Chest).

const S: float = 1.0 / 24.0

var game
var net_id: int = 0
var kind: String = "skeleton"
var def: Dictionary = {}
var display_name: String = ""
var radius: float = 0.55
var hp: float = 30.0
var max_hp: float = 30.0
var dmg: float = 5.0
var speed: float = 3.8
var xp_value: float = 10.0
var area_level: int = 1
var is_prop: bool = false
var is_boss: bool = false
var is_world_boss: bool = false
var is_vaelkor: bool = false
var is_cursed: bool = false
var vaelkor_phase: int = 1
var world_boss_def: Dictionary = {}
var regional_boss_def: Dictionary = {}
var wb_special_cd: float = 4.5
var _prop_cull_t: float = 0.0
var is_elite: bool = false
var minion: bool = false
var affixes: Array = []
var aggro: bool = false
var dead: bool = false
var state: String = "chase"
var state_t: float = 0.0
var windup_total: float = 0.4
var atk_cd: float = 1.0
var cd_scale: float = 1.0
var face: Vector3 = Vector3.FORWARD
var wind_dir: Vector3 = Vector3.FORWARD
var kb: Vector3 = Vector3.ZERO
var flash: float = 0.0
var slow_t: float = 0.0
var slow_f: float = 0.0
var burn_t: float = 0.0
var burn_dps: float = 0.0
var poison_t: float = 0.0
var poison_dps: float = 0.0
var dot_tick: float = 0.0
var path: Array = []
var path_idx: int = 0
var repath_t: float = 0.0
var strafe_dir: float = 1.0
var strafe_t: float = 0.0
var swing_anim: float = 0.0
# boss
var next_atk: float = 1.5
var last_atk: String = ""
var did: bool = false
var did2: bool = false
var summon_cd: float = 6.0
var dash_hit: bool = false
var enraged: bool = false
var theme: Dictionary = {}

var rig: Rig3D
var prop_node: Node3D
var aura: Vfx3D.Aura3D
var target_ring: MeshInstance3D


func setup(g, k: String, al: int, elite: bool) -> void:
	game = g
	kind = k
	def = Data.ENEMIES[k]
	area_level = al
	display_name = def["name"]
	is_prop = def["ai"] == "prop"
	is_boss = def["ai"] == "boss"
	radius = float(def["radius"]) * S
	var hs: float = 1.0 + 0.32 * (al - 1)
	var ds: float = 1.0 + 0.22 * (al - 1)
	max_hp = float(def["hp"]) * (hs if not is_prop else 1.0)
	dmg = float(def["dmg"]) * ds
	speed = float(def["speed"]) * S * 1.15
	xp_value = float(def["xp"]) * (1.0 + 0.15 * (al - 1))
	var a0: float = randf() * TAU
	face = Vector3(cos(a0), 0.0, sin(a0))
	if is_boss:
		theme = game.dungeon.theme if (game != null and game.dungeon != null and not game.dungeon.theme.is_empty()) else Data.THEMES[(game.floor_n - 1) % Data.THEMES.size()]
		display_name = theme["boss"]
	var diff_id: String = game.story_difficulty if game != null else "normal"
	var diff: Dictionary = Data.get_difficulty(diff_id)
	if not is_prop:
		var mp_hp: float = game.net.party_hp_mult() if (game != null and game.net != null and game.net.is_multiplayer()) else 1.0
		max_hp = maxf(8.0, roundf(max_hp * float(diff["hp"]) * mp_hp))
		dmg = maxf(1.0, dmg * float(diff["dmg"]))
		speed = speed * float(diff["speed"])
		xp_value = maxf(2.0, roundf(xp_value * float(diff["xp"])))
		if is_boss and (diff_id == "hell" or diff_id == "nightmare"):
			cd_scale = 0.86 if diff_id == "hell" else 0.74
	if elite and not is_prop and not is_boss:
		is_elite = true
		max_hp *= 3.4
		dmg *= 1.35
		xp_value *= 4.0
		radius *= 1.22
		var pool: Array = Data.ELITE_AFFIXES.duplicate()
		pool.shuffle()
		var n: int = 2 if al >= 4 else 1
		if diff_id == "hell" or diff_id == "nightmare":
			n = mini(pool.size(), n + 1)
		for i in n:
			affixes.append(pool[i])
		display_name = "%s %s" % [" ".join(PackedStringArray(affixes)), def["name"]]
		if affixes.has("Fast"):
			speed *= 1.45
		if affixes.has("Tough"):
			max_hp *= 1.5
		if affixes.has("Frenzied"):
			cd_scale = minf(cd_scale, 0.6)
	hp = max_hp
	atk_cd = randf_range(0.4, 1.2)
	_build_visual()


func setup_world_boss(g, wb_def: Dictionary, al: int) -> void:
	## Spawns a Colossal Rotating 3D World Boss Titan (Solo or 4-Player Co-Op Raid Event!).
	game = g
	kind = "boss"
	def = Data.ENEMIES["boss"]
	area_level = al
	is_prop = false
	is_boss = true
	is_world_boss = true
	world_boss_def = wb_def
	display_name = String(wb_def["name"])
	radius = 1.65
	var b_idx: int = int(wb_def.get("biome_idx", 0)) % Data.THEMES.size()
	theme = Data.THEMES[b_idx]
	var hs: float = 1.0 + 0.32 * (al - 1)
	var ds: float = 1.0 + 0.22 * (al - 1)
	var diff_id: String = game.story_difficulty if game != null else "normal"
	var diff: Dictionary = Data.get_difficulty(diff_id)
	var mp_hp: float = game.net.party_hp_mult() if (game != null and game.net != null and game.net.is_multiplayer()) else 1.0
	max_hp = maxf(250.0, roundf(float(def["hp"]) * hs * float(wb_def["hp_mult"]) * float(diff["hp"]) * mp_hp))
	dmg = maxf(8.0, float(def["dmg"]) * ds * float(wb_def["dmg_mult"]) * float(diff["dmg"]))
	speed = float(def["speed"]) * S * 1.18 * float(diff["speed"])
	xp_value = maxf(60.0, roundf(float(def["xp"]) * (1.0 + 0.18 * (al - 1)) * 3.0 * float(diff["xp"])))
	cd_scale = 0.84 if diff_id in ["hell", "nightmare"] else 0.94
	face = Vector3.LEFT
	hp = max_hp
	atk_cd = 0.8
	wb_special_cd = 4.2
	_build_visual()


func setup_vaelkor(g, al: int) -> void:
	## Spawns Season 1 Original 3-Phase Pinnacle Boss: Vaelkor, the Ashen Sovereign!
	game = g
	kind = "vaelkor"
	def = Data.ENEMIES["boss"]
	area_level = al
	is_prop = false
	is_boss = true
	is_world_boss = true
	is_vaelkor = true
	is_cursed = true
	vaelkor_phase = 1
	world_boss_def = SeasonMgr.VAELKOR_BOSS
	display_name = String(world_boss_def["name"])
	radius = 1.75
	theme = Data.THEMES[mini(17, Data.THEMES.size() - 1)]
	var hs: float = 1.0 + 0.34 * (al - 1)
	var ds: float = 1.0 + 0.24 * (al - 1)
	var diff_id: String = game.story_difficulty if game != null else "normal"
	var diff: Dictionary = Data.get_difficulty(diff_id)
	var mp_hp: float = game.net.party_hp_mult() if (game != null and game.net != null and game.net.is_multiplayer()) else 1.0
	max_hp = maxf(420.0, roundf(float(def["hp"]) * hs * float(world_boss_def["hp_mult"]) * float(diff["hp"]) * mp_hp))
	dmg = maxf(10.0, float(def["dmg"]) * ds * float(world_boss_def["dmg_mult"]) * float(diff["dmg"]))
	speed = float(def["speed"]) * S * 1.22 * float(diff["speed"])
	xp_value = maxf(120.0, roundf(float(def["xp"]) * (1.0 + 0.20 * (al - 1)) * 4.0 * float(diff["xp"])))
	cd_scale = 0.82 if diff_id in ["hell", "nightmare"] else 0.90
	face = Vector3.LEFT
	hp = max_hp
	atk_cd = 0.8
	wb_special_cd = 4.5
	_build_visual()


func setup_regional_boss(g, rb_def: Dictionary, al: int) -> void:
	## Spawns an Expanded Biome Regional Boss with custom scaling & coloration.
	game = g
	kind = "boss"
	def = Data.ENEMIES["boss"]
	area_level = al
	is_prop = false
	is_boss = true
	is_world_boss = false
	regional_boss_def = rb_def
	display_name = String(rb_def.get("name", "Regional Overlord"))
	radius = 1.38
	theme = game.dungeon.theme if (game != null and game.dungeon != null) else Data.THEMES[0]
	var hs: float = 1.0 + 0.32 * (al - 1)
	var ds: float = 1.0 + 0.22 * (al - 1)
	var diff_id: String = game.story_difficulty if game != null else "normal"
	var diff: Dictionary = Data.get_difficulty(diff_id)
	var mp_hp: float = game.net.party_hp_mult() if (game != null and game.net != null and game.net.is_multiplayer()) else 1.0
	max_hp = maxf(180.0, roundf(float(def["hp"]) * hs * float(rb_def.get("hp_mult", 1.7)) * float(diff["hp"]) * mp_hp))
	dmg = maxf(7.0, float(def["dmg"]) * ds * float(rb_def.get("dmg_mult", 1.2)) * float(diff["dmg"]))
	speed = float(def["speed"]) * S * 1.16 * float(diff["speed"])
	xp_value = maxf(50.0, roundf(float(def["xp"]) * (1.0 + 0.16 * (al - 1)) * 2.1 * float(diff["xp"])))
	cd_scale = 0.86 if diff_id in ["hell", "nightmare"] else 0.96
	face = Vector3.LEFT
	hp = max_hp
	atk_cd = 0.8
	_build_visual()


func apply_cursed_variant() -> void:
	## Season 1 Ashen Curse enemy modifier (ember aura, boosted toughness, cinder drops).
	if is_prop or is_cursed:
		return
	is_cursed = true
	if not display_name.begins_with("Cursed "):
		display_name = "Cursed " + display_name
	max_hp = roundf(max_hp * 1.28)
	hp = max_hp
	dmg *= 1.12
	xp_value = roundf(xp_value * 1.35)
	if aura == null:
		aura = Vfx3D.Aura3D.new()
		aura.setup(radius * 2.0, Color(1.0, 0.38, 0.12))
		add_child(aura)


func _build_visual() -> void:
	if is_prop:
		prop_node = Node3D.new()
		add_child(prop_node)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.36, 0.22, 0.12)
		wood.roughness = 0.85
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.24, 0.24, 0.28)
		iron.metallic = 0.82
		iron.roughness = 0.36
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.9, 0.72, 0.24)
		gold.metallic = 0.88
		gold.roughness = 0.25
		if kind == "barrel":
			var body := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.42
			cy.bottom_radius = 0.42
			cy.height = 1.05
			body.mesh = cy
			body.position.y = 0.52
			body.material_override = wood
			prop_node.add_child(body)
			for by in [0.25, 0.78]:
				var band := MeshInstance3D.new()
				var bc := CylinderMesh.new()
				bc.top_radius = 0.45
				bc.bottom_radius = 0.45
				bc.height = 0.08
				band.mesh = bc
				band.position.y = by
				band.material_override = iron
				prop_node.add_child(band)
		else:
			var base := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.15, 0.62, 0.78)
			base.mesh = bm
			base.position.y = 0.31
			base.material_override = wood
			prop_node.add_child(base)
			var lid := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.39
			lm.bottom_radius = 0.39
			lm.height = 1.16
			lid.mesh = lm
			lid.position.y = 0.62
			lid.rotation.z = PI * 0.5
			lid.material_override = wood
			prop_node.add_child(lid)
			var clasp := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.2, 0.28, 0.84)
			clasp.mesh = cm
			clasp.position.y = 0.56
			clasp.material_override = gold
			prop_node.add_child(clasp)
		return

	rig = Rig3D.new()
	var sc: float = 1.35 if is_vaelkor else (1.55 if is_world_boss else (1.24 if is_elite else 1.0))
	var bcol: Color = world_boss_def.get("col", Color.WHITE) if is_world_boss else (regional_boss_def.get("col", theme.get("boss_col", Color.WHITE)) if is_boss else Color.WHITE)
	var ecol: Color = world_boss_def.get("eye", Color(1.0, 0.22, 0.14)) if is_world_boss else (regional_boss_def.get("eye", theme.get("eye", Color(1.0, 0.22, 0.14))) if is_boss else Color(1.0, 0.22, 0.14))
	# Only bosses, elites & world bosses cast dynamic shadows — saves ~85% shadow draw calls on crowded floors!
	rig.build_enemy(kind, sc, bcol, ecol, is_boss or is_elite)
	add_child(rig)
	if is_world_boss:
		aura = Vfx3D.Aura3D.new()
		aura.setup(radius * 2.4, world_boss_def.get("aura", ecol))
		add_child(aura)
	elif is_elite:
		aura = Vfx3D.Aura3D.new()
		aura.setup(radius * 2.1, Color(1.0, 0.78, 0.2))
		add_child(aura)
	elif is_boss:
		aura = Vfx3D.Aura3D.new()
		aura.setup(radius * 2.2, ecol)
		add_child(aura)
	# target lock-on ring (shown when targeted by player)
	target_ring = MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = radius * 1.25
	tr.outer_radius = radius * 1.45
	target_ring.mesh = tr
	target_ring.scale = Vector3(1.0, 0.25, 1.0)
	target_ring.position.y = 0.06
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(1.0, 0.22, 0.18)
	tm.emission_enabled = true
	tm.emission = Color(1.0, 0.22, 0.18)
	tm.emission_energy_multiplier = 3.0
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	target_ring.material_override = tm
	target_ring.visible = false
	add_child(target_ring)


func apply_slow(f: float, dur: float) -> void:
	slow_f = maxf(slow_f, f)
	slow_t = maxf(slow_t, dur)


func apply_dot(dot_kind: String, dps: float, dur: float) -> void:
	if is_prop or dead:
		return
	if dot_kind == "burn":
		burn_dps = maxf(burn_dps, dps)
		burn_t = maxf(burn_t, dur)
	elif dot_kind == "poison":
		poison_dps = maxf(poison_dps, dps)
		poison_t = maxf(poison_t, dur)


func _blood_color() -> Color:
	match kind:
		"ghoul":
			return Color(0.28, 0.04, 0.03, 0.94)
		"skeleton", "archer":
			return Color(0.32, 0.025, 0.03, 0.85)
		_:
			return Color(0.42, 0.018, 0.022, 0.94)


func take_damage(amount: float, crit: bool, from: Vector3, kb_force: float) -> void:
	if dead:
		return
	hp -= amount
	flash = 0.14
	var away := Vector3(position.x - from.x, 0.0, position.z - from.z)
	away = away.normalized() if away.length_squared() > 0.001 else Vector3.RIGHT
	if not is_prop and kb_force > 0.0 and not is_boss:
		kb = away * kb_force * (0.45 if is_elite else 1.0)
	if rig != null:
		rig.trigger_recoil()
	if not aggro and not is_prop:
		_wake()
	var col: Color = Color(1.0, 0.88, 0.3) if crit else Color(0.98, 0.95, 0.92)
	game.float_text(position + Vector3(0, 2.8 if is_boss else 2.0, 0), str(maxi(1, int(amount))) + ("!" if crit else ""), col, 28 if crit else 18)
	if is_prop:
		game.vfx.burst(position, Color(0.55, 0.38, 0.2), 7, 5.5, 0.8, 0.4)
	else:
		var bc: Color = _blood_color()
		game.vfx.blood_spray(position, away, 16 if crit else 8, 7.8 if crit else 5.8, bc, 0.42 if crit else 0.26)
		game.vfx.add_blood_pool(position + away * 0.45, away, 1.05 if crit else 0.72, bc.darkened(0.24))
		if crit:
			game.vfx.blood_mist(position, bc, 5)
			game.vfx.burst(position + Vector3(0, 0.4, 0), Color(1.0, 0.85, 0.35), 6, 7.0, 0.7, 0.3)
			game.hitstop(0.028)
	game.sfx.play("crit" if crit else "hit", -5.0)
	game.last_target = self
	game.last_target_t = 4.0
	if hp <= 0.0:
		die(away)


func _wake() -> void:
	if aggro:
		return
	aggro = true
	for e in game.enemies:
		if not e.aggro and not e.is_prop and not e.dead and _dist(e.position, position) < 10.0:
			e.aggro = true
	if is_boss:
		game.sfx.play("roar")
		game.hud.show_banner(display_name, String(world_boss_def.get("title", "Colossal World Boss Titan!")) if is_world_boss else "Slay the beast")
		game.shake(0.65 if is_world_boss else 0.45)


func die(kill_dir: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	dead = true
	game.enemies.erase(self)
	var kdir: Vector3 = kill_dir if kill_dir.length_squared() > 0.001 else Vector3(cos(randf() * TAU), 0.0, sin(randf() * TAU))
	if is_prop:
		game.sfx.play("hit", -3.0, 0.7)
		game.vfx.burst(position, Color(0.55, 0.38, 0.2), 14, 7.0, 0.95, 0.5)
	else:
		game.sfx.play("die", -3.0)
		var bc: Color = _blood_color()
		var n_drop: int = 30 if is_boss else (20 if is_elite else 15)
		game.vfx.blood_spray(position, kdir, n_drop, 8.8 if is_boss else 7.2, bc, 0.48)
		game.vfx.blood_mist(position, bc, 9 if is_boss else 6)
		game.vfx.gore_gibs(position, kdir, bc, 9 if is_boss else (7 if is_elite else 5), kind in ["skeleton", "archer", "boss"])
		game.vfx.add_blood_pool(position, kdir, 2.0 if is_boss else (1.45 if is_elite else 1.15), bc.darkened(0.22))
		if is_elite or is_boss:
			game.hitstop(0.055 if is_boss else 0.032)
		game.add_corpse(position)
	if affixes.has("Explosive"):
		game.spawn_hazard(position, 3.6, 0.9, dmg * 1.4, Color(1.0, 0.5, 0.1))
	game.on_enemy_killed(self)
	queue_free()


func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _pick_unit(p):
	var best = p
	var best_score: float = _dist(position, p.position)
	for m in game.minions:
		if not is_instance_valid(m) or m.dead:
			continue
		var d: float = _dist(position, m.position)
		var score: float = d * (0.45 if m.taunt else 0.85)
		if score < best_score and d < 13.0:
			best_score = score
			best = m
	return best


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if dead:
		return
	if is_prop:
		if flash > 0.0:
			flash = maxf(0.0, flash - delta)
		if target_ring != null:
			target_ring.visible = (game.player != null and game.player.target == self)
		_prop_cull_t -= delta
		if _prop_cull_t <= 0.0 and game.player != null:
			_prop_cull_t = 0.25
			visible = _dist(position, game.player.position) < 28.0
		return
	var p = game.player
	if p == null or game.state != "playing":
		return
	var d_p: float = _dist(position, p.position)
	# Aggressive distance-sleep & frustum cull distant non-aggro trash monsters for locked smooth FPS!
	if not aggro and not is_boss and d_p > 22.0:
		visible = false
		return
	visible = true
	flash = maxf(0.0, flash - delta)
	swing_anim = maxf(0.0, swing_anim - delta)
	if slow_t > 0.0:
		slow_t -= delta
	_tick_dots(delta)
	if dead:
		return
	if rig != null:
		rig.set_flash(flash > 0.0)
	if target_ring != null:
		target_ring.visible = (p.target == self)
		if target_ring.visible:
			target_ring.rotation.y += delta * 2.4
	if kb.length_squared() > 0.04:
		position = game.dungeon.move_entity(position, kb * delta, radius)
		kb = kb.move_toward(Vector3.ZERO, 28.0 * delta)
	if not aggro:
		if d_p < 14.5 and (d_p < 7.5 or game.dungeon.has_los(position, p.position, 0.2)):
			_wake()
		else:
			if rig != null:
				rig.animate(delta, "idle")
			return
	if p.dead:
		if rig != null:
			rig.animate(delta, "idle")
		return
	atk_cd -= delta
	_separate(delta)
	var tgt = _pick_unit(p)
	var d: float = _dist(position, tgt.position)
	var before: Vector3 = position
	match def["ai"]:
		"melee", "slam":
			_ai_melee(delta, tgt, d)
		"ranged":
			_ai_ranged(delta, tgt, d)
		"boss":
			_ai_boss(delta, p, d_p)
	# Drive real 3D articulated rig animation!
	if rig != null:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(face.x, face.z), minf(1.0, delta * 12.0))
		if state == "windup" or state == "charge_w":
			var wp: float = 1.0 - clampf(state_t / maxf(windup_total, 0.01), 0.0, 1.0)
			rig.animate(delta, "windup", wp)
		elif swing_anim > 0.0:
			rig.animate(delta, "cast_proj" if def["ai"] == "ranged" else "melee", 1.0 - swing_anim / 0.36)
		elif state == "charging":
			rig.animate(delta, "charge", 0.0, 1.8)
		elif _dist(before, position) > 0.005:
			rig.animate(delta, "run", 0.0, eff_speed() / 4.5)
		else:
			rig.animate(delta, "idle")


func _tick_dots(delta: float) -> void:
	if burn_t <= 0.0 and poison_t <= 0.0:
		return
	if burn_t > 0.0:
		burn_t -= delta
	if poison_t > 0.0:
		poison_t -= delta
	dot_tick -= delta
	if dot_tick <= 0.0:
		dot_tick = 0.45
		if burn_t > 0.0 and not dead:
			var bd: float = burn_dps * 0.45
			hp -= bd
			game.float_text(position + Vector3(0, 1.8, 0), str(maxi(1, int(bd))), Color(1.0, 0.55, 0.18), 14)
			game.vfx.burst(position, Color(1.0, 0.48, 0.12), 2, 2.5, 0.55, 0.25)
		if poison_t > 0.0 and not dead:
			var pd: float = poison_dps * 0.45
			hp -= pd
			game.float_text(position + Vector3(0, 1.8, 0), str(maxi(1, int(pd))), Color(0.45, 1.0, 0.35), 14)
			game.vfx.burst(position, Color(0.4, 0.95, 0.25), 2, 2.2, 0.55, 0.25)
		if hp <= 0.0 and not dead:
			die()


func eff_speed() -> float:
	return speed * (1.0 - slow_f if slow_t > 0.0 else 1.0)


func _separate(delta: float) -> void:
	var push := Vector3.ZERO
	for e in game.enemies:
		if e == self or e.is_prop or e.dead or not e.visible or not e.aggro:
			continue
		var off := Vector3(position.x - e.position.x, 0.0, position.z - e.position.z)
		var l: float = off.length()
		var m: float = (radius + e.radius) * 0.95
		if l < m and l > 0.01:
			push += off / l * (m - l)
	if push.length_squared() > 0.001:
		position = game.dungeon.move_entity(position, push * 6.0 * delta, radius)


func _steer(target_pos: Vector3, spd: float, delta: float) -> void:
	var dir := Vector3.ZERO
	if game.dungeon.has_los(position, target_pos, radius * 0.75):
		path.clear()
		var to := Vector3(target_pos.x - position.x, 0.0, target_pos.z - position.z)
		if to.length_squared() > 0.001:
			dir = to.normalized()
	else:
		repath_t -= delta
		if repath_t <= 0.0 or path.size() == 0:
			repath_t = 0.5 + randf() * 0.25
			path = game.dungeon.find_path(position, target_pos, radius)
			path_idx = 0
		while path_idx < path.size() and _dist(position, path[path_idx]) < 0.45:
			path_idx += 1
		if path_idx < path.size():
			var to2 := Vector3(path[path_idx].x - position.x, 0.0, path[path_idx].z - position.z)
			if to2.length_squared() > 0.001:
				dir = to2.normalized()
	if dir != Vector3.ZERO:
		face = face.lerp(dir, 0.3).normalized()
		position = game.dungeon.move_entity(position, dir * spd * delta, radius)


func _ai_melee(delta: float, tgt, d: float) -> void:
	var reach: float = float(def["range"]) * S + tgt.radius + radius * 0.65
	match state:
		"chase":
			if d <= reach and atk_cd <= 0.0:
				state = "windup"
				windup_total = float(def["windup"]) * cd_scale
				state_t = windup_total
				wind_dir = Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z).normalized()
				face = wind_dir
				if def["ai"] == "slam":
					game.sfx.play("telegraph", -8.0)
			elif d > reach * 0.85:
				_steer(tgt.position, eff_speed(), delta)
			else:
				face = Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z).normalized()
		"windup":
			state_t -= delta
			if state_t <= 0.0:
				_strike(tgt)
				swing_anim = 0.36
				state = "recover"
				state_t = 0.35
				atk_cd = float(def["cd"]) * cd_scale
		"recover":
			state_t -= delta
			if state_t <= 0.0:
				state = "chase"


func _strike(tgt) -> void:
	if not is_instance_valid(tgt) or tgt.dead:
		return
	var dealt: bool = false
	if def["ai"] == "slam":
		var c: Vector3 = position + wind_dir * 1.2
		var rad: float = float(def["slam"]) * S
		game.vfx.ring(c, 0.3, rad, 0.32, Color(1.0, 0.55, 0.25))
		game.vfx.burst(c, Color(0.85, 0.6, 0.35), 12, 7.0, 0.9, 0.45)
		game.sfx.play("boom", -4.0, 1.3)
		game.shake(0.26)
		if _dist(tgt.position, c) <= rad + tgt.radius * 0.5:
			tgt.take_damage(dmg, position, self)
			dealt = true
	else:
		var reach: float = float(def["range"]) * S + tgt.radius + radius * 0.7 + 0.5
		game.vfx.slash(position, atan2(wind_dir.x, wind_dir.z), 1.6, reach, 0.2, Color(0.92, 0.88, 0.78))
		game.sfx.play("swing", -9.0, 1.2)
		if _dist(tgt.position, position) <= reach:
			tgt.take_damage(dmg, position, self)
			dealt = true
	if dealt and affixes.has("Vampiric") and not dead:
		hp = minf(max_hp, hp + dmg * 0.8)


func _ai_ranged(delta: float, tgt, d: float) -> void:
	var keep: float = float(def["keep"]) * S
	var rng: float = float(def["range"]) * S
	var los: bool = game.dungeon.has_los(position, tgt.position, 0.22)
	match state:
		"chase":
			strafe_t -= delta
			if strafe_t <= 0.0:
				strafe_t = randf_range(1.0, 2.2)
				strafe_dir = -1.0 if randf() < 0.5 else 1.0
			var to := Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z).normalized()
			face = to
			var right := Vector3(-to.z, 0.0, to.x)
			if d < keep * 0.7:
				position = game.dungeon.move_entity(position, -to * eff_speed() * delta, radius)
			elif d > rng * 0.85 or not los:
				_steer(tgt.position, eff_speed(), delta)
			else:
				position = game.dungeon.move_entity(position, right * strafe_dir * eff_speed() * 0.45 * delta, radius)
			if atk_cd <= 0.0 and d <= rng and los:
				state = "windup"
				windup_total = float(def["windup"]) * cd_scale
				state_t = windup_total
		"windup":
			face = Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z).normalized()
			state_t -= delta
			if state_t <= 0.0:
				_fire(tgt)
				swing_anim = 0.36
				state = "recover"
				state_t = 0.3
				atk_cd = float(def["cd"]) * cd_scale * randf_range(0.9, 1.3)
		"recover":
			state_t -= delta
			if state_t <= 0.0:
				state = "chase"


func _fire(tgt) -> void:
	if not is_instance_valid(tgt) or tgt.dead:
		return
	var dir := Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z).normalized()
	var n: int = int(def["shots"])
	var spread: float = float(def["spread"])
	var base_a: float = atan2(dir.x, dir.z)
	var origin: Vector3 = rig.get_weapon_tip_pos() if rig != null else position + Vector3(0, 1.2, 0)
	for i in n:
		var a: float = base_a + (i - (n - 1) * 0.5) * spread
		var d := Vector3(sin(a), 0.0, cos(a))
		game.spawn_proj({
			"pos": origin, "dir": d, "speed": float(def["pspeed"]) * S * 1.1,
			"dmg": dmg * (0.8 if n > 1 else 1.0), "friendly": false, "radius": 0.32,
			"color": def["pcolor"], "kind": def["pkind"], "life": 2.4,
		})
	game.sfx.play("shoot" if def["pkind"] == "arrow" else "fire", -8.0, 0.9)


func _ai_boss(delta: float, p, d: float) -> void:
	summon_cd -= delta
	if is_vaelkor:
		# Vaelkor 3-Phase Escalating Combat (Phase 2 at 66%, Phase 3 at 33%)
		if vaelkor_phase == 1 and hp < max_hp * 0.66:
			vaelkor_phase = 2
			game.sfx.play("roar")
			game.vfx.ring(position, 1.0, 14.0, 0.7, Color(1.0, 0.44, 0.12))
			game.shake(0.55)
			if game.hud != null:
				game.hud.show_banner("VAELKOR · PHASE II", "The Cinder Tempest — Ashen storm & cursed vanguard awakened!")
			for si in 2:
				var sp_v: Vector3 = game.dungeon.ray_clip(position, position + Vector3(cos(si * PI) * 4.5, 0.0, sin(si * PI) * 4.5), 0.7)
				var sk = game.spawn_enemy("skeleton", sp_v, false, true)
				if sk != null and sk.has_method("apply_cursed_variant"):
					sk.apply_cursed_variant()
		elif vaelkor_phase == 2 and hp < max_hp * 0.33:
			vaelkor_phase = 3
			enraged = true
			game.sfx.play("roar")
			game.vfx.ring(position, 1.0, 16.0, 0.85, Color(1.0, 0.22, 0.08))
			game.shake(0.75)
			if game.hud != null:
				game.hud.show_banner("VAELKOR · PHASE III", "Cataclysm of Ash — Survive the Sovereign's final inferno!")
			_bone_ring(18, 0.0)
			_bone_ring(18, PI / 18.0)
	if is_world_boss:
		wb_special_cd -= delta
		if wb_special_cd <= 0.0 and state == "chase":
			wb_special_cd = (5.4 if vaelkor_phase >= 3 else 6.6) if is_vaelkor else (6.5 if enraged else 8.5)
			var acol: Color = world_boss_def.get("aura", Color(1.0, 0.35, 0.15))
			game.sfx.play("roar", -3.0, 0.85)
			game.vfx.ring(position, 1.0, 12.0, 0.65, acol)
			var h_cnt: int = 6 if (is_vaelkor and vaelkor_phase >= 2) else 5
			for i in h_cnt:
				var a_wb: float = TAU * float(i) / float(h_cnt) + randf() * 0.4
				var hp_wb: Vector3 = game.dungeon.ray_clip(p.position, p.position + Vector3(cos(a_wb) * 5.2, 0.0, sin(a_wb) * 5.2), 0.7)
				game.spawn_hazard(hp_wb, 3.6, 1.15 + i * 0.14, dmg * 1.25, acol)
			_bone_ring(16, randf())
	if not enraged and hp < max_hp * 0.32:
		enraged = true
		game.sfx.play("roar")
		game.vfx.ring(position, 0.8, 9.5, 0.6, Color(1.0, 0.2, 0.1))
		game.shake(0.5)
	var rate: float = 1.4 if enraged else 1.0
	match state:
		"chase":
			next_atk -= delta * rate
			face = Vector3(p.position.x - position.x, 0.0, p.position.z - position.z).normalized()
			if d > 3.6:
				_steer(p.position, eff_speed() * (1.25 if enraged else 1.0), delta)
			if next_atk <= 0.0:
				_boss_choose(p)
			elif d < 3.4 and atk_cd <= 0.0:
				atk_cd = 1.4
				swing_anim = 0.36
				p.take_damage(dmg * 0.8, position, self)
				game.vfx.slash(position, atan2(face.x, face.z), 2.2, 4.2, 0.26, Color(1.0, 0.38, 0.24))
				game.sfx.play("swing", -3.0, 0.6)
		"slam":
			state_t -= delta
			if state_t <= 0.0:
				state = "chase"
				next_atk = 1.4
		"nova":
			state_t -= delta
			if state_t < 0.5 and not did:
				did = true
				_bone_ring(14, 0.0)
			if enraged and state_t < 0.15 and not did2:
				did2 = true
				_bone_ring(14, TAU / 28.0)
			if state_t <= 0.0:
				state = "chase"
				next_atk = 1.3
		"summon":
			state_t -= delta
			if state_t < 0.6 and not did:
				did = true
				for i in 3:
					var a: float = TAU * i / 3.0 + randf()
					var sp: Vector3 = game.dungeon.ray_clip(position, position + Vector3(cos(a) * 4.5, 0.0, sin(a) * 4.5), 0.6)
					game.spawn_enemy("skeleton", sp, false, true)
					game.vfx.burst(sp, Color(0.5, 1.0, 0.4), 12, 6.0, 0.9, 0.5)
				game.sfx.play("buff", -2.0, 0.6)
			if state_t <= 0.0:
				state = "chase"
				next_atk = 1.2
		"charge_w":
			state_t -= delta
			if state_t <= 0.0:
				state = "charging"
				state_t = 0.55
				dash_hit = false
				game.sfx.play("roar", -6.0, 1.4)
		"charging":
			state_t -= delta
			var before: Vector3 = position
			position = game.dungeon.move_entity(position, wind_dir * 22.0 * delta, radius)
			game.vfx.dust(position, 2)
			if not dash_hit and _dist(position, p.position) < radius + p.radius + 0.4:
				dash_hit = true
				p.take_damage(dmg * 1.5, position, self)
			if state_t <= 0.0 or _dist(position, before) < 22.0 * delta * 0.3:
				state = "recover"
				state_t = 0.7
				game.shake(0.35)
		"recover":
			state_t -= delta
			if state_t <= 0.0:
				state = "chase"
				next_atk = 1.0


func _boss_choose(p) -> void:
	var opts: Array = ["slam", "nova", "charge"]
	if hp < max_hp * 0.8 and summon_cd <= 0.0 and game.count_enemy_minions() < 5:
		opts.append("summon")
	if opts.size() > 1 and opts.has(last_atk):
		opts.erase(last_atk)
	var pick: String = opts[randi() % opts.size()]
	last_atk = pick
	did = false
	did2 = false
	var ec: Color = theme["eye"]
	match pick:
		"slam":
			state = "slam"
			state_t = 1.8
			game.sfx.play("telegraph")
			var vel := Vector3(p.position.x - position.x, 0.0, p.position.z - position.z).normalized() * 3.8
			for i in 3:
				var pos_i: Vector3 = game.dungeon.ray_clip(p.position, p.position + vel * float(i), 0.5) if i > 0 else p.position
				game.spawn_hazard(pos_i, 3.8, 0.9 + i * 0.4, dmg * 1.5, Color(1.0, 0.24, 0.1))
		"nova":
			state = "nova"
			state_t = 1.1
			game.sfx.play("telegraph")
			game.vfx.ring(position, 4.5, 0.4, 0.9, ec)
		"summon":
			state = "summon"
			state_t = 1.3
			summon_cd = 12.0
			game.vfx.ring(position, 4.5, 0.4, 1.0, Color(0.5, 1.0, 0.4))
			game.sfx.play("telegraph")
		"charge":
			state = "charge_w"
			windup_total = 0.85
			state_t = 0.85
			wind_dir = Vector3(p.position.x - position.x, 0.0, p.position.z - position.z).normalized()
			face = wind_dir
			game.sfx.play("telegraph")


func _bone_ring(n: int, off: float) -> void:
	for i in n:
		var a: float = TAU * i / n + off
		var d := Vector3(sin(a), 0.0, cos(a))
		game.spawn_proj({
			"pos": position + Vector3(0, 1.3, 0) + d * 1.2, "dir": d, "speed": 9.5,
			"dmg": dmg * 0.7, "friendly": false, "radius": 0.3,
			"color": Color(0.9, 0.88, 0.78), "kind": "bone", "life": 3.0,
		})
	game.vfx.ring(position, 0.8, 6.2, 0.4, theme["eye"])
	game.sfx.play("boom", -4.0, 0.8)
	game.shake(0.32)
