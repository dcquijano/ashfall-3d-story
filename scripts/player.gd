class_name Player
extends Node2D

const BAG_SIZE: int = 24

var game
var cls_id: String = "sorcerer"
var cls: Dictionary = {}
var build_idx: int = 0
var build: Dictionary = {}
var skill_ids: Array = []
var radius: float = 13.0

var level: int = 1
var xp: float = 0.0
var xp_next: float = 60.0
var hp: float = 100.0
var res: float = 0.0
var gold: int = 0
var potions: int = 3
var potion_cd: float = 0.0
var dodge_cd: float = 0.0
var equipment: Dictionary = {}
var bag: Array = []
var stats: Dictionary = {}
var max_hp: float = 100.0
var max_res: float = 100.0

var cds: Array = [0.0, 0.0, 0.0, 0.0]
var cd_max: Array = [1.0, 1.0, 1.0, 1.0]
var buffs: Dictionary = {}
var aura_tick: float = 0.0
var aura_meta: Dictionary = {}

var facing: Vector2 = Vector2.DOWN
var path: PackedVector2Array = PackedVector2Array()
var path_idx: int = 0
var path_timer: float = 0.0
var dest: Vector2 = Vector2.ZERO
var target: Enemy = null
var lmb: bool = false
var act_t: float = 0.0
var act_total: float = 0.3
var act_slot: int = 0
var dodge_t: float = 0.0
var dodge_dir: Vector2 = Vector2.ZERO
var leap_t: float = 0.0
var leap_total: float = 0.35
var leap_from: Vector2 = Vector2.ZERO
var leap_to: Vector2 = Vector2.ZERO
var leap_skill: Dictionary = {}
var charge_t: float = 0.0
var charge_total: float = 0.25
var charge_from: Vector2 = Vector2.ZERO
var charge_to: Vector2 = Vector2.ZERO
var charge_skill: Dictionary = {}
var charge_hits: Array = []
var charge_step_t: float = 0.0
var invuln: float = 0.0
var flash: float = 0.0
var anim: float = 0.0
var moving: bool = false
var dead: bool = false
var stuck_t: float = 0.0
var msg_cd: float = 0.0
var light: PointLight2D
var trail_t: float = 0.0
var _thorns_guard: bool = false
var step_dist: float = 0.0
var step_left: bool = false
var bloody_steps: int = 0
var ghost_t: float = 0.0
var vis_flip: float = 1.0
var lean_x: float = 0.0


func setup(g, id: String, b_idx: int = 0) -> void:
	game = g
	cls_id = id
	cls = Data.CLASSES[id]
	level = 1
	xp = 0.0
	xp_next = 60.0
	gold = 0
	potions = 3
	equipment = {}
	bag = []
	for s in Items.SLOTS:
		equipment[s] = null
	var w: Dictionary = Items.generate(1, 0.0, 0, "weapon")
	var starter_names: Dictionary = {
		"barbarian": "Worn Greataxe", "sorcerer": "Gnarled Staff", "rogue": "Hunting Bow",
		"druid": "Totem Staff", "warlock": "Abyssal Focus", "paladin": "Crusader Flail",
		"spiritborn": "Jungle Glaive", "necromancer": "Bone Scythe",
	}
	w["name"] = starter_names.get(id, "Worn Blade")
	equipment["weapon"] = w
	apply_build(b_idx, false)
	hp = max_hp
	res = 0.0 if id == "barbarian" else max_res * 0.6
	light = Data.make_light(Color(1.0, 0.9, 0.76), 540.0, 1.55)
	light.height = 56.0
	add_child(light)
	z_index = 0


func apply_build(idx: int, notify: bool = true) -> void:
	var builds: Array = cls["builds"]
	build_idx = posmod(idx, builds.size())
	build = builds[build_idx]
	skill_ids = build["skills"]
	for i in 4:
		cds[i] = 0.0
	buffs.clear()
	recalc()
	if notify and game != null:
		game.hud.show_banner("%s [%s-TIER]" % [build["name"], build["tier"]], build["passive"])
		game.fx.ring(position, 10.0, 110.0, 0.45, cls["res_color"], 5.0)
		game.sfx.play("buff")


func swap_build() -> void:
	apply_build(build_idx + 1, true)


func _b(key: String) -> float:
	var b: Dictionary = build.get("bonus", {})
	return float(b.get(key, 0.0))


func recalc() -> void:
	stats = Items.totals(equipment)
	var ratio: float = hp / max_hp if max_hp > 0.0 else 1.0
	max_hp = float(cls["hp"]) + (level - 1) * 16.0 + float(stats["life"]) + _b("life")
	max_res = float(cls["res"]) + float(stats["res"])
	if hp > 0.0:
		hp = minf(max_hp, maxf(1.0, max_hp * ratio))
	res = minf(res, max_res)


func has_aspect(id: String) -> bool:
	return (stats["aspects"] as Array).has(id)


func avg_damage() -> float:
	var wmin: float = float(stats["wmin"]) if float(stats["wmin"]) > 0.0 else float(cls["dmin"])
	var wmax: float = float(stats["wmax"]) if float(stats["wmax"]) > 0.0 else float(cls["dmax"])
	return ((wmin + wmax) * 0.5 + level * 1.45) * dmg_mult()


func dmg_mult() -> float:
	var m: float = 1.0 + (float(stats["dmg"]) + _b("dmg")) / 100.0
	if has_aspect("gravitational"):
		m *= 1.2
	if buffs.has("warcry"):
		m *= 1.35
	if buffs.has("bulwark"):
		m *= 1.2
	return m


func minion_dmg_mult() -> float:
	var m: float = 1.0 + (float(stats["minion"]) + _b("minion")) / 100.0
	if has_aspect("mortacrux"):
		m *= 1.5
	return m


func max_minion_bonus() -> int:
	return int(_b("max_minions"))


func crit_chance() -> float:
	return 5.0 + float(stats["crit"]) + _b("crit")


func crit_mult() -> float:
	var cm: float = 1.5 + (float(stats["critdmg"]) + _b("critdmg")) / 100.0
	if has_aspect("trampled"):
		cm += 0.3
	return cm


func armor() -> float:
	var a: float = float(stats["armor"]) + _b("armor") + level * 2.0
	if buffs.has("warcry"):
		a += 40.0
	if buffs.has("bulwark"):
		a += 60.0
	if buffs.has("retribution"):
		a += 60.0
	if buffs.has("gorilla"):
		a += 70.0
	return a


func thorns() -> float:
	var t: float = float(stats["thorns"]) + _b("thorns") + level * 2.0
	if has_aspect("retribution"):
		t += 120.0
	if buffs.has("retribution"):
		t += 140.0 + level * 14.0
	if buffs.has("gorilla"):
		t += 120.0 + level * 10.0
	return t


func cd_mult() -> float:
	return 0.82 if has_aspect("gravitational") else 1.0


func aspd_mult() -> float:
	return (1.0 + (float(stats["aspd"]) + _b("aspd")) / 100.0) * (1.4 if buffs.has("haste") else 1.0)


func move_speed() -> float:
	var m: float = float(cls["speed"]) * (1.0 + (float(stats["mspd"]) + _b("mspd")) / 100.0)
	if has_aspect("trampled"):
		m *= 1.18
	if buffs.has("haste"):
		m *= 1.3
	if buffs.has("dance_knives"):
		m *= 1.35
	if buffs.has("blood_mist"):
		m *= 1.25
	return m


func is_untouchable() -> bool:
	return dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0 or invuln > 0.0 or buffs.has("blood_mist")


func roll(mult: float) -> Array:
	var wmin: float = float(stats["wmin"]) if float(stats["wmin"]) > 0.0 else float(cls["dmin"])
	var wmax: float = float(stats["wmax"]) if float(stats["wmax"]) > 0.0 else float(cls["dmax"])
	var base: float = randf_range(wmin, wmax) + level * 1.45
	var d: float = base * mult * dmg_mult()
	var is_crit: bool = randf() * 100.0 < crit_chance()
	if is_crit:
		d *= crit_mult()
	return [d, is_crit]


# ---------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		lmb = false


func _unhandled_input(event: InputEvent) -> void:
	if dead or game.state != "playing":
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			lmb = true
			if not game.ui_hover():
				var mp0: Vector2 = get_global_mouse_position()
				if game.enemy_near(mp0, 38.0) == null and not Input.is_key_pressed(KEY_SHIFT):
					game.fx.move_ping(mp0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_use(1, get_global_mouse_position())
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_use(2, get_global_mouse_position())
			KEY_2:
				_use(3, get_global_mouse_position())
			KEY_SPACE:
				_dodge()
			KEY_Q:
				drink_potion()
			KEY_T:
				swap_build()


# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
	if dead or game.state != "playing":
		return
	anim += delta
	_tick(delta)
	_orders(delta)
	_move(delta)
	game.dungeon.reveal(position, 6)
	queue_redraw()


func _tick(delta: float) -> void:
	for i in 4:
		cds[i] = maxf(0.0, cds[i] - delta)
	potion_cd = maxf(0.0, potion_cd - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	act_t = maxf(0.0, act_t - delta)
	invuln = maxf(0.0, invuln - delta)
	flash = maxf(0.0, flash - delta)
	msg_cd = maxf(0.0, msg_cd - delta)
	for k in buffs.keys():
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			buffs.erase(k)
	_tick_auras(delta)
	res = minf(max_res, res + (float(cls["regen"]) + float(stats["rregen"]) + _b("rregen")) * delta)
	if hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.004 * delta)
	if leap_t > 0.0:
		leap_t -= delta
		var k: float = 1.0 - clampf(leap_t / leap_total, 0.0, 1.0)
		position = leap_from.lerp(leap_to, k)
		ghost_t -= delta
		if ghost_t <= 0.0:
			ghost_t = 0.045
			var gtex: Texture2D = Art.sprites.get("hero_" + cls_id, null)
			game.fx.afterimage(gtex, position + Vector2(0, -sin(k * PI) * 52.0), 64.0, -1.0 if facing.x < 0.0 else 1.0, cls["res_color"], 0.24)
		if leap_t <= 0.0:
			position = leap_to
			_leap_land()
	if charge_t > 0.0:
		_tick_charge(delta)
	if dodge_t > 0.0:
		dodge_t -= delta
		position = game.dungeon.move_entity(position, dodge_dir * 780.0 * delta, radius)
		trail_t -= delta
		if trail_t <= 0.0:
			trail_t = 0.032
			var dtex: Texture2D = Art.sprites.get("hero_" + cls_id, null)
			game.fx.afterimage(dtex, position, 64.0, -1.0 if facing.x < 0.0 else 1.0, Color(0.65, 0.8, 1.0), 0.22)
			game.fx.dust(position, dodge_dir, 2)
	# Smooth visual flip & directional velocity lean
	var target_flip: float = -1.0 if facing.x < -0.05 else 1.0
	vis_flip = lerpf(vis_flip, target_flip, minf(1.0, delta * 18.0))
	if absf(vis_flip) < 0.12:
		vis_flip = 0.12 if target_flip > 0.0 else -0.12
	var target_lean: float = clampf(facing.x * 0.09, -0.09, 0.09) if moving else 0.0
	lean_x = lerpf(lean_x, target_lean, minf(1.0, delta * 12.0))


func _tick_charge(delta: float) -> void:
	charge_t -= delta
	var k: float = 1.0 - clampf(charge_t / maxf(charge_total, 0.01), 0.0, 1.0)
	var np: Vector2 = charge_from.lerp(charge_to, k)
	if game.dungeon.can_stand(np, radius):
		position = np
	var w: float = float(charge_skill.get("width", 76.0))
	var col: Color = charge_skill["color"]
	for e in game.enemies_in_radius(position, w):
		var en: Enemy = e
		if charge_hits.has(en.get_instance_id()):
			continue
		charge_hits.append(en.get_instance_id())
		var r: Array = roll(float(charge_skill["mult"]))
		game.hit_enemy(en, r[0], r[1], position, 260.0)
	charge_step_t -= delta
	if charge_step_t <= 0.0:
		charge_step_t = 0.055
		var ctex: Texture2D = Art.sprites.get("hero_" + cls_id, null)
		game.fx.afterimage(ctex, position, 68.0, -1.0 if facing.x < 0.0 else 1.0, col, 0.26)
		game.fx.dust(position, facing, 3)
		game.fx.burst(position, col, 5, 130.0, 3.5, 0.36)
		if bool(charge_skill.get("landslide", false)):
			game.fx.ring(position, 14.0, 95.0, 0.3, col, 5.0)
			game.decals.add_cracks(position, 44.0)
			game.shake(3.5)
		if bool(charge_skill.get("feathers", false)):
			for i in 4:
				var a: float = anim * 6.0 + TAU * i / 4.0
				var d: Vector2 = Vector2.from_angle(a)
				var r2: Array = roll(0.7)
				game.spawn_proj({
					"pos": position + d * 14.0, "dir": d, "speed": 720.0, "dmg": r2[0], "crit": r2[1],
					"friendly": true, "radius": 6.0, "color": col, "kind": "feather", "pierce": 1, "life": 0.7,
				})
	if charge_t <= 0.0:
		if bool(charge_skill.get("landslide", false)):
			game.fx.ring(position, 20.0, 145.0, 0.4, col, 7.0)
			game.decals.add_cracks(position, 78.0)
			game.sfx.play("boom", -3.0, 1.1)
			game.shake(6.0)
			for e in game.enemies_in_radius(position, 145.0):
				var r3: Array = roll(1.1)
				game.hit_enemy(e, r3[0], r3[1], position, 220.0)
		act_t = 0.08


func _tick_auras(delta: float) -> void:
	var has_active: bool = buffs.has("dance_knives") or buffs.has("whirlwind") or buffs.has("retribution") or buffs.has("blood_mist")
	if not has_active:
		return
	aura_tick -= delta
	if aura_tick > 0.0:
		return
	if buffs.has("dance_knives"):
		aura_tick = 0.14
		var rng: float = float(aura_meta.get("dance_knives_range", 240.0))
		var mult: float = float(aura_meta.get("dance_knives_mult", 0.85))
		var col: Color = Color(0.45, 1.0, 0.72)
		var cands: Array = game.enemies_in_radius(position, rng)
		var dir: Vector2 = Vector2.from_angle(anim * 14.0)
		for o in cands:
			if not o.is_prop and not o.dead:
				dir = (o.position - position).normalized()
				break
		for s in [-0.22, 0.22]:
			var d: Vector2 = dir.rotated(s)
			var r: Array = roll(mult)
			game.spawn_proj({
				"pos": position + d * 16.0, "dir": d, "speed": 760.0, "dmg": r[0], "crit": r[1],
				"friendly": true, "radius": 6.0, "color": col, "kind": "dagger", "pierce": 1, "life": 0.45,
			})
		game.sfx.play("swing", -12.0, 1.6)
	elif buffs.has("whirlwind"):
		aura_tick = 0.2
		var rng2: float = float(aura_meta.get("whirlwind_range", 104.0))
		var mult2: float = float(aura_meta.get("whirlwind_mult", 0.75))
		game.fx.slash(position, anim * 18.0, 5.2, rng2, 0.2, Color(1.0, 0.55, 0.3))
		game.sfx.play("swing", -10.0, 1.2)
		for e in game.enemies_in_radius(position, rng2):
			var r2: Array = roll(mult2)
			game.hit_enemy(e, r2[0], r2[1], position, 90.0)
	elif buffs.has("retribution"):
		aura_tick = 0.55
		var rng3: float = float(aura_meta.get("retribution_range", 135.0))
		var mult3: float = float(aura_meta.get("retribution_mult", 0.9))
		game.fx.ring(position, 24.0, rng3, 0.35, Color(1.0, 0.88, 0.35), 4.0)
		for e in game.enemies_in_radius(position, rng3):
			var r3: Array = roll(mult3)
			game.hit_enemy(e, r3[0] + thorns() * 0.25, r3[1], position, 110.0)
	elif buffs.has("blood_mist"):
		aura_tick = 0.28
		game.fx.ring(position, 14.0, 88.0, 0.25, Color(0.88, 0.14, 0.18), 4.0)
		game.add_corpse(position)
		for e in game.enemies_in_radius(position, 88.0):
			if not e.is_prop:
				var r4: Array = roll(0.7)
				game.hit_enemy(e, r4[0], r4[1], position, 60.0)
				hp = minf(max_hp, hp + max_hp * 0.015)


func _orders(delta: float) -> void:
	path_timer -= delta
	if act_t > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0:
		return
	var mp: Vector2 = get_global_mouse_position()
	var basic: Dictionary = Data.SKILLS[skill_ids[0]]
	if lmb and not game.ui_hover():
		var tgt: Enemy = game.enemy_near(mp, 38.0)
		if tgt != null:
			target = tgt
			path = PackedVector2Array()
		elif Input.is_key_pressed(KEY_SHIFT):
			target = null
			_use(0, mp)
			return
		else:
			target = null
			_set_dest(mp)
	if target != null:
		if not is_instance_valid(target) or target.dead:
			target = null
		else:
			var rng: float = _skill_range(basic) + target.radius
			var d: float = position.distance_to(target.position)
			var visible_t: bool = basic["type"] == "melee" or game.dungeon.has_los(position, target.position, 5.0)
			if d <= rng and visible_t:
				path = PackedVector2Array()
				_use(0, target.position)
			elif path_timer <= 0.0:
				path_timer = 0.2
				_path_to(target.position)


func _skill_range(sk: Dictionary) -> float:
	if sk["type"] == "melee":
		return float(sk["range"]) - 6.0
	return 430.0


func _set_dest(p: Vector2) -> void:
	if path_idx < path.size() and dest.distance_to(p) < 8.0:
		return
	if path_timer > 0.0 and path.size() > 0:
		return
	path_timer = 0.1
	dest = p
	_path_to(p)


func _path_to(p: Vector2) -> void:
	if game.dungeon.has_los(position, p, radius * 0.85):
		path = PackedVector2Array([p])
	else:
		path = game.dungeon.find_path(position, p, radius)
	path_idx = 0


func _move(delta: float) -> void:
	moving = false
	if act_t > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0:
		return
	if path_idx < path.size():
		var to: Vector2 = path[path_idx] - position
		var dist: float = to.length()
		var step: float = move_speed() * delta
		if dist <= maxf(step, 5.0):
			path_idx += 1
			stuck_t = 0.0
		else:
			facing = to / dist
			var before: Vector2 = position
			position = game.dungeon.move_entity(position, facing * step, radius)
			moving = true
			var moved: float = position.distance_to(before)
			step_dist += moved
			if step_dist >= 28.0:
				step_dist = 0.0
				step_left = not step_left
				game.fx.dust(position + Vector2(0, 6), facing, 2)
				if game.decals.has_fresh_blood_near(position, 22.0):
					bloody_steps = 7
				if bloody_steps > 0:
					bloody_steps -= 1
					game.decals.add_footprint(position + Vector2(0, 5), facing, step_left)
				if buffs.has("dance_knives") or buffs.has("whirlwind") or buffs.has("haste"):
					var atex: Texture2D = Art.sprites.get("hero_" + cls_id, null)
					game.fx.afterimage(atex, position, 64.0, -1.0 if facing.x < 0.0 else 1.0, cls["res_color"], 0.18)
			if moved < step * 0.15:
				stuck_t += delta
				if stuck_t > 0.25:
					path = PackedVector2Array()
					stuck_t = 0.0
			else:
				stuck_t = 0.0


# ---------------------------------------------------------------- skills
func _use(slot: int, aim: Vector2) -> bool:
	if act_t > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0 or dead:
		return false
	var id: String = skill_ids[slot]
	var sk: Dictionary = Data.SKILLS[id]
	if cds[slot] > 0.0:
		return false
	var cost: float = float(sk.get("cost", 0.0))
	if res < cost:
		if msg_cd <= 0.0:
			msg_cd = 1.0
			game.hud.log_msg("Not enough %s" % cls["res_name"], Color(0.6, 0.7, 1.0))
		return false
	var dir: Vector2 = aim - position
	if dir.length() < 2.0:
		dir = facing
	dir = dir.normalized()
	facing = dir
	if sk["type"] != "aura":
		path = PackedVector2Array()
	res -= cost
	var cd: float = float(sk["cd"]) * cd_mult()
	cds[slot] = cd
	cd_max[slot] = maxf(cd, 0.01)
	act_total = float(sk["time"]) / aspd_mult()
	act_t = act_total
	act_slot = slot
	match sk["type"]:
		"melee":
			_do_melee(sk, dir)
		"proj":
			_do_proj(sk, dir)
		"nova":
			_do_nova(sk)
		"leap":
			_do_leap(sk, aim)
		"teleport":
			_do_teleport(sk, aim)
		"buff":
			_do_buff(sk)
		"orbit":
			_do_orbit(sk)
		"charge":
			_do_charge(sk, aim)
		"aura":
			_do_aura(sk)
		"storm":
			_do_storm(sk, aim)
		"summon":
			_do_summon(sk)
		"corpse_boom":
			_do_corpse_boom(sk, aim)
	return true


func _do_melee(sk: Dictionary, dir: Vector2) -> void:
	var rng: float = float(sk["range"])
	var arc: float = float(sk["arc"])
	var col: Color = sk["color"]
	game.fx.slash(position, dir.angle(), minf(arc, TAU), rng, 0.24, col)
	game.sfx.play("swing", -4.0)
	var hit_any: bool = false
	var first_pos: Vector2 = position + dir * 48.0
	for e in game.enemies_in_radius(position, rng + 40.0):
		var en: Enemy = e
		var to: Vector2 = en.position - position
		var d: float = to.length()
		if d > rng + en.radius:
			continue
		if arc < TAU - 0.1:
			var half: float = arc * 0.5 + atan2(en.radius, maxf(d, 1.0))
			if absf(angle_difference(dir.angle(), to.angle())) > half:
				continue
		if not hit_any:
			first_pos = en.position
		var r: Array = roll(float(sk["mult"]))
		game.hit_enemy(en, r[0], r[1], position, 170.0)
		if not en.is_prop:
			hit_any = true
	if hit_any:
		res = minf(max_res, res + float(sk.get("gain", 0.0)))
		game.shake(2.5 + (2.0 if float(sk["mult"]) > 1.5 else 0.0))
		if bool(sk.get("spawn_corpse", false)):
			game.add_corpse(first_pos)
	position = game.dungeon.move_entity(position, dir * 6.0, radius)


func _do_proj(sk: Dictionary, dir: Vector2) -> void:
	var n: int = int(sk.get("count", 1))
	var spread: float = float(sk.get("spread", 0.0))
	var ring: bool = bool(sk.get("ring", false))
	var col: Color = sk["color"]
	for i in n:
		var a: float
		if ring:
			a = TAU * i / n + randf() * 0.05
		else:
			a = dir.angle() + (i - (n - 1) * 0.5) * spread
		var d: Vector2 = Vector2.from_angle(a)
		var r: Array = roll(float(sk["mult"]))
		game.spawn_proj({
			"pos": position + d * 18.0 + Vector2(0, -8), "dir": d, "speed": sk["speed"], "dmg": r[0], "crit": r[1],
			"friendly": true, "radius": float(sk.get("radius", 7.0)), "color": col,
			"pierce": int(sk.get("pierce", 0)), "explode": float(sk.get("explode", 0.0)),
			"burn_dps": float(sk.get("burn_dps", 0.0)) * dmg_mult(),
			"poison_dps": float(sk.get("poison_dps", 0.0)) * dmg_mult(),
			"lifesteal": float(sk.get("lifesteal", 0.0)),
			"shatter": bool(sk.get("shatter", false)),
			"kb": float(sk.get("kb", 130.0)),
			"kind": sk["kind"], "life": 1.45,
		})
	res = minf(max_res, res + float(sk.get("gain", 0.0)))
	game.sfx.play("fire" if sk["kind"] in ["fire", "boulder"] else "shoot", -4.0)
	game.fx.spark_dir(position + dir * 18.0, dir, col, 4)


func _do_orbit(sk: Dictionary) -> void:
	var n: int = int(sk.get("count", 2))
	var col: Color = sk["color"]
	var kname: String = sk["kind"]
	# cap active orbiting orbs at 6 so spamming stays clean
	var existing: Array = []
	for c in game.entities.get_children():
		if c is Projectile and c.orbit and c.kind == kname:
			existing.append(c)
	while existing.size() + n > 6 and existing.size() > 0:
		var old = existing.pop_front()
		old.queue_free()
	var base_a: float = anim * 3.0
	for i in n:
		game.spawn_proj({
			"pos": position, "dir": Vector2.RIGHT, "dmg": float(sk["mult"]), "friendly": true,
			"radius": 14.0, "color": col, "kind": kname, "life": float(sk.get("dur", 6.5)),
			"orbit": true, "orbit_angle": base_a + TAU * i / n,
			"orbit_r": float(sk.get("orbit_r", 96.0)), "orbit_spd": float(sk.get("orbit_spd", 4.5)),
			"poison_dps": float(sk.get("poison_dps", 0.0)),
		})
	game.fx.ring(position, 14.0, float(sk.get("orbit_r", 96.0)), 0.35, col, 4.0)
	game.sfx.play("nova", -5.0, 1.3)


func _do_charge(sk: Dictionary, aim: Vector2) -> void:
	var to: Vector2 = position + (aim - position).limit_length(float(sk["range"]))
	charge_to = game.dungeon.ray_clip(position, to, radius)
	charge_from = position
	charge_skill = sk
	charge_total = float(sk["time"])
	charge_t = charge_total
	charge_hits.clear()
	charge_step_t = 0.0
	act_t = 0.0
	game.sfx.play("roar" if bool(sk.get("landslide", false)) else "dodge", -4.0, 1.3)


func _do_aura(sk: Dictionary) -> void:
	var aname: String = sk["aura"]
	buffs[aname] = float(sk["dur"])
	aura_meta[aname + "_range"] = float(sk.get("range", 120.0))
	aura_meta[aname + "_mult"] = float(sk.get("mult", 0.8))
	aura_tick = 0.0
	var col: Color = sk["color"]
	game.fx.ring(position, 12.0, float(sk.get("range", 120.0)), 0.4, col, 5.0)
	game.fx.burst(position, col, 18, 200.0, 4.0, 0.5)
	game.sfx.play("buff", -3.0, 1.1)


func _do_storm(sk: Dictionary, aim: Vector2) -> void:
	var rad: float = float(sk["radius"])
	var strikes: int = int(sk["strikes"])
	var col: Color = sk["color"]
	var center: Vector2 = position + (aim - position).limit_length(420.0)
	var cands: Array = game.enemies_in_radius(center, rad)
	game.fx.ring(center, 18.0, rad, 0.4, col, 5.0)
	game.sfx.play("nova", -2.0, 1.4)
	game.shake(4.0)
	for i in strikes:
		var pt: Vector2 = center + Vector2.from_angle(randf() * TAU) * randf_range(0.0, rad * 0.7)
		if cands.size() > 0:
			var en: Enemy = cands[i % cands.size()]
			if is_instance_valid(en) and not en.dead:
				pt = en.position
		game.fx.bolt(pt + Vector2(randf_range(-18, 18), -180), pt, col, 0.25)
		game.fx.ring(pt, 6.0, 62.0, 0.25, col, 3.5)
		game.fx.burst(pt, col, 8, 150.0, 3.0, 0.35)
		for e in game.enemies_in_radius(pt, 62.0):
			var r: Array = roll(float(sk["mult"]))
			game.hit_enemy(e, r[0], r[1], pt, 90.0)


func _do_summon(sk: Dictionary) -> void:
	var mkind: String = sk["minion"]
	var count: int = int(sk.get("count", 1))
	var cap: int = int(sk.get("cap", 3)) + max_minion_bonus()
	var col: Color = sk["color"]
	var spawned: int = 0
	var cur: int = game.count_player_minions(mkind)
	for _i in count:
		if cur + spawned >= cap:
			break
		var pos: Vector2 = game.dungeon.ray_clip(position, position + Vector2.from_angle(randf() * TAU) * 68.0, 16.0)
		game.spawn_minion(mkind, pos)
		spawned += 1
	if bool(sk.get("golem", false)) and game.count_player_minions("golem") == 0:
		var gp: Vector2 = game.dungeon.ray_clip(position, position + facing * 64.0, 20.0)
		game.spawn_minion("golem", gp)
		spawned += 1
	if sk.has("also"):
		var ak: String = sk["also"]
		var acap: int = 2 + max_minion_bonus()
		if game.count_player_minions(ak) < acap:
			var ap: Vector2 = game.dungeon.ray_clip(position, position + Vector2.from_angle(randf() * TAU) * 70.0, 14.0)
			game.spawn_minion(ak, ap)
			spawned += 1
	if spawned == 0:
		for m in game.minions:
			if is_instance_valid(m) and not m.dead:
				m.heal_full()
		game.fx.text(position + Vector2(0, -40), "Minions Empowered!", col, 17)
	game.fx.ring(position, 12.0, 95.0, 0.4, col, 4.0)
	game.sfx.play("buff", -3.0, 0.8)


func _do_corpse_boom(sk: Dictionary, aim: Vector2) -> void:
	var rad: float = float(sk["radius"])
	var col: Color = sk["color"]
	var pts: Array = game.decals.consume_corpses_near(aim, 340.0, 3)
	if pts.size() == 0:
		pts = game.decals.consume_corpses_near(position, 360.0, 3)
	var fallback: bool = false
	if pts.size() == 0:
		fallback = true
		pts = [position + (aim - position).limit_length(280.0)]
	for cp in pts:
		var p: Vector2 = cp
		game.fx.ring(p, 12.0, rad, 0.42, col, 7.0)
		game.fx.blood_spray(p, Vector2.ZERO, 18, 260.0, Color(0.68, 0.04, 0.08, 0.96), 0.55)
		game.decals.add_blood(p, Vector2.from_angle(randf() * TAU), 1.5, Color(0.45, 0.02, 0.04, 0.92))
		game.decals.add_scorch(p, rad * 0.65, Color(0.95, 0.18, 0.28))
		game.fx.burst(p, col, 22, 260.0, 4.5, 0.6)
		for e in game.enemies_in_radius(p, rad):
			var r: Array = roll(float(sk["mult"]) * (0.65 if fallback else 1.0))
			game.hit_enemy(e, r[0], r[1], p, 210.0)
	game.sfx.play("boom", -2.0, 1.0)
	game.shake(5.5)


func _do_nova(sk: Dictionary) -> void:
	var rad: float = float(sk["radius"])
	var col: Color = sk["color"]
	game.fx.ring(position, 20.0, rad, 0.45, col, 8.0)
	game.fx.ring(position, 10.0, rad * 0.7, 0.35, Color(1, 1, 1), 3.0)
	game.fx.burst(position, col, 30, 300.0, 4.0, 0.6)
	game.sfx.play("nova")
	game.shake(3.5)
	if float(sk.get("heal_pct", 0.0)) > 0.0:
		heal(max_hp * float(sk["heal_pct"]))
	var bonus_thorns: float = thorns() * 0.5 if sk["name"] == "Payback" else 0.0
	for e in game.enemies_in_radius(position, rad):
		var en: Enemy = e
		if position.distance_to(en.position) > rad + en.radius:
			continue
		var r: Array = roll(float(sk["mult"]))
		game.hit_enemy(en, r[0] + bonus_thorns, r[1], position, 240.0)
		if not en.is_prop:
			if float(sk.get("slow", 0.0)) > 0.0:
				en.apply_slow(float(sk["slow"]), float(sk.get("slow_dur", 3.0)))
			if float(sk.get("burn_dps", 0.0)) > 0.0:
				en.apply_dot("burn", float(sk["burn_dps"]) * dmg_mult(), 3.5)


func _do_leap(sk: Dictionary, aim: Vector2) -> void:
	var to: Vector2 = position + (aim - position).limit_length(float(sk["range"]))
	leap_to = game.dungeon.ray_clip(position, to, radius)
	leap_from = position
	leap_skill = sk
	leap_total = 0.34
	leap_t = leap_total
	act_t = 0.0
	game.sfx.play("swing", -2.0, 0.7)


func _leap_land() -> void:
	var rad: float = float(leap_skill["radius"])
	game.fx.ring(position, 20.0, rad, 0.4, leap_skill["color"], 8.0)
	game.fx.burst(position, Color(0.7, 0.6, 0.45), 26, 280.0, 5.0, 0.7)
	game.decals.add_cracks(position, rad * 0.78)
	game.sfx.play("boom", -3.0, 1.1)
	game.shake(7.0)
	for e in game.enemies_in_radius(position, rad):
		var en: Enemy = e
		if position.distance_to(en.position) > rad + en.radius:
			continue
		var r: Array = roll(float(leap_skill["mult"]))
		game.hit_enemy(en, r[0], r[1], position, 280.0)
	if bool(leap_skill.get("quake", false)):
		game.fx.ring(position, 10.0, rad * 1.35, 0.65, Color(1.0, 0.45, 0.12), 9.0)
		game.decals.add_scorch(position, rad * 0.9, Color(1.0, 0.42, 0.1))
		for e in game.enemies_in_radius(position, rad * 1.35):
			if not e.is_prop:
				e.apply_dot("burn", 9.0 * dmg_mult(), 3.0)
	act_t = 0.12


func _do_teleport(sk: Dictionary, aim: Vector2) -> void:
	var to: Vector2 = position + (aim - position).limit_length(float(sk["range"]))
	var dst: Vector2 = game.dungeon.ray_clip(position, to, radius)
	var col: Color = sk["color"]
	game.fx.ring(position, 5.0, 60.0, 0.3, col, 5.0)
	game.fx.burst(position, col, 18, 200.0, 4.0, 0.5)
	position = dst
	game.fx.ring(position, 60.0, 5.0, 0.3, col, 5.0)
	game.fx.burst(position, col, 18, 200.0, 4.0, 0.5)
	game.sfx.play("teleport")
	invuln = 0.25


func _do_buff(sk: Dictionary) -> void:
	buffs[sk["buff"]] = float(sk["dur"])
	var col: Color = sk["color"]
	if float(sk.get("heal_pct", 0.0)) > 0.0:
		heal(max_hp * float(sk["heal_pct"]))
	game.fx.ring(position, 10.0, 90.0, 0.5, col, 6.0)
	game.fx.burst(position, col, 24, 220.0, 4.0, 0.7)
	game.sfx.play("buff")
	game.fx.text(position + Vector2(0, -40), sk["name"] + "!", col, 20)


func _dodge() -> void:
	if dodge_cd > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0:
		return
	var dir: Vector2 = get_global_mouse_position() - position
	if path_idx < path.size() and moving:
		dir = path[path_idx] - position
	if dir.length() < 2.0:
		dir = facing
	dodge_dir = dir.normalized()
	facing = dodge_dir
	dodge_t = 0.2
	dodge_cd = 2.5 * cd_mult()
	act_t = 0.0
	path = PackedVector2Array()
	target = null
	game.sfx.play("dodge")


func drink_potion() -> void:
	if potions <= 0 or potion_cd > 0.0 or hp >= max_hp or dead:
		return
	potions -= 1
	potion_cd = 8.0
	heal(max_hp * 0.45)
	game.sfx.play("potion")
	game.fx.ring(position, 8.0, 50.0, 0.4, Color(1, 0.3, 0.3), 4.0)


func heal(amount: float) -> void:
	var before: float = hp
	hp = minf(max_hp, hp + amount)
	var got: int = int(hp - before)
	if got > 0:
		game.fx.text(position + Vector2(0, -34), "+%d" % got, Color(0.4, 1.0, 0.45), 16)


# ---------------------------------------------------------------- damage / xp
func take_damage(amount: float, from: Vector2, attacker = null) -> void:
	if dead or is_untouchable():
		return
	var arm: float = armor()
	var red: float = arm / (arm + 60.0 + level * 12.0)
	var d: float = amount * (1.0 - red)
	if has_aspect("bulwark"):
		d *= 0.85
	d = maxf(1.0, d)
	hp -= d
	flash = 0.15
	game.fx.text(position + Vector2(0, -34), str(int(d)), Color(1.0, 0.25, 0.2), 20)
	var bdir: Vector2 = (position - from).normalized() if position.distance_squared_to(from) > 1.0 else Vector2.DOWN
	game.fx.blood_spray(position, bdir, 9, 175.0, Color(0.68, 0.03, 0.04, 0.96), 0.45)
	game.decals.add_blood(position + bdir * 10.0, bdir, 0.75)
	game.sfx.play("hurt", -2.0)
	game.shake(5.0)
	game.hud.hurt = 0.5
	# Thorns & Retribution reflection
	var th: float = thorns()
	if th > 0.0 and not _thorns_guard:
		_thorns_guard = true
		if attacker != null and is_instance_valid(attacker) and attacker is Enemy and not attacker.dead:
			game.hit_enemy(attacker, th * 0.65, false, position, 80.0)
			game.fx.bolt(position, attacker.position, Color(1.0, 0.9, 0.4), 0.16)
		if buffs.has("retribution") or has_aspect("retribution"):
			game.fx.ring(position, 14.0, 140.0, 0.3, Color(1.0, 0.88, 0.35), 5.0)
			for e in game.enemies_in_radius(position, 140.0):
				if not e.is_prop:
					game.hit_enemy(e, th * 0.5, false, position, 120.0)
		_thorns_guard = false
	if hp <= 0.0:
		hp = 0.0
		die()


func die() -> void:
	dead = true
	lmb = false
	target = null
	game.fx.burst(position, Color(0.8, 0.05, 0.05), 40, 300.0, 5.0, 1.0)
	game.sfx.play("die")
	game.on_player_died()


func revive(pos: Vector2) -> void:
	dead = false
	hp = max_hp
	res = 0.0 if cls_id == "barbarian" else max_res * 0.6
	position = pos
	path = PackedVector2Array()
	invuln = 2.0
	buffs.clear()
	potions = maxi(potions, 2)


func add_xp(amount: float) -> void:
	xp += amount
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		xp_next = 60.0 * pow(level, 1.4)
		recalc()
		hp = max_hp
		res = max_res
		game.sfx.play("levelup")
		game.fx.ring(position, 10.0, 160.0, 0.8, Color(1, 0.9, 0.4), 6.0)
		game.fx.burst(position, Color(1, 0.9, 0.4), 40, 260.0, 4.0, 1.0)
		game.fx.text(position + Vector2(0, -50), "LEVEL %d!" % level, Color(1, 0.9, 0.4), 30)
		game.hud.show_banner("Level %d" % level, "Your power grows.")


# ---------------------------------------------------------------- inventory
func add_item(item: Dictionary) -> bool:
	if bag.size() >= BAG_SIZE:
		return false
	bag.append(item)
	if int(item["rarity"]) == 3:
		game.sfx.play("legendary")
		game.hud.show_banner("Legendary!", item["name"])
	return true


func equip_from_bag(i: int) -> void:
	if i < 0 or i >= bag.size():
		return
	var it: Dictionary = bag[i]
	var slot: String = it["slot"]
	var old = equipment[slot]
	equipment[slot] = it
	if old != null:
		bag[i] = old
	else:
		bag.remove_at(i)
	recalc()
	game.sfx.play("click")


func unequip(slot: String) -> void:
	var it = equipment[slot]
	if it == null or bag.size() >= BAG_SIZE:
		return
	equipment[slot] = null
	bag.append(it)
	recalc()
	game.sfx.play("click")


func salvage(i: int) -> void:
	if i < 0 or i >= bag.size():
		return
	var it: Dictionary = bag[i]
	gold += Items.value(it)
	bag.remove_at(i)
	game.sfx.play("coin")


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var f: Vector2 = facing
	var moving_k: float = 1.0 if moving else 0.0
	var stride: float = sin(anim * 13.0)
	var bob: float = absf(stride) * -4.2 * moving_k + sin(anim * 2.6) * 0.9
	var sx: float = 1.0 + cos(anim * 26.0) * 0.045 * moving_k
	var sy: float = 1.0 - cos(anim * 26.0) * 0.045 * moving_k + sin(anim * 2.6) * 0.015 * (1.0 - moving_k)
	var tilt: float = lean_x + stride * 0.055 * moving_k
	var alpha: float = 0.42 if dodge_t > 0.0 else 1.0
	if leap_t > 0.0:
		var k: float = 1.0 - clampf(leap_t / leap_total, 0.0, 1.0)
		bob -= sin(k * PI) * 56.0
		sx = 0.92
		sy = 1.12
	modulate.a = alpha
	# Blood Mist form
	if buffs.has("blood_mist"):
		AuraFx.draw_runic_aura(self, Vector2(0, 4), 48.0, anim, Color(0.95, 0.14, 0.18), "blood")
		draw_circle(Vector2(0, -10), 28.0 + sin(anim * 12.0) * 3.5, Color(0.75, 0.06, 0.12, 0.52))
		draw_circle(Vector2(0, -10), 15.0, Color(1.0, 0.25, 0.28, 0.76))
		return
	# soft dark elliptical contact shadow
	draw_set_transform(Vector2(0, 7), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 21.0, Color(0, 0, 0, 0.58))
	draw_circle(Vector2.ZERO, 13.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Subtle class resonance ground halo + dramatic rotating runic buff auras
	var rc: Color = cls["res_color"]
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.54))
	draw_arc(Vector2.ZERO, 24.0 + sin(anim * 3.5) * 1.2, 0, TAU, 32, Color(rc.r, rc.g, rc.b, 0.24), 1.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if buffs.has("retribution"):
		AuraFx.draw_runic_aura(self, Vector2(0, 5), 54.0, anim, Color(1.0, 0.88, 0.34), "sacred")
	elif buffs.has("warcry"):
		AuraFx.draw_runic_aura(self, Vector2(0, 5), 44.0, anim, Color(1.0, 0.52, 0.18), "sacred")
	elif buffs.has("bulwark") or buffs.has("gorilla"):
		AuraFx.draw_runic_aura(self, Vector2(0, 5), 44.0, anim, Color(0.92, 0.72, 0.36), "earth")
	elif buffs.has("dance_knives"):
		AuraFx.draw_runic_aura(self, Vector2(0, 5), 50.0, anim, Color(0.45, 1.0, 0.76), "blade")
	elif buffs.has("whirlwind"):
		AuraFx.draw_runic_aura(self, Vector2(0, 5), 54.0, anim, Color(1.0, 0.48, 0.22), "blade")
	elif buffs.has("haste"):
		AuraFx.draw_runic_aura(self, Vector2(0, 5), 40.0, anim, Color(0.5, 1.0, 0.65), "blade")
	elif cls_id == "warlock":
		AuraFx.draw_runic_aura(self, Vector2(0, 6), 30.0, anim * 0.7, Color(0.75, 0.26, 0.95, 0.6), "abyss")
	elif cls_id == "necromancer":
		AuraFx.draw_runic_aura(self, Vector2(0, 6), 30.0, anim * 0.65, Color(0.35, 0.95, 0.75, 0.55), "blood")
	# attack lunge + squash/stretch punch
	var lunge: Vector2 = Vector2.ZERO
	var scale_punch: float = 1.0
	if act_t > 0.0:
		var prog: float = 1.0 - act_t / maxf(act_total, 0.01)
		var sw: float = sin(prog * PI)
		lunge = f * (sw * 8.5)
		scale_punch = 1.0 + sw * 0.1
		tilt += (0.14 if f.x >= 0.0 else -0.14) * sw
	if charge_t > 0.0 and bool(charge_skill.get("landslide", false)):
		scale_punch = 1.32
		AuraFx.draw_runic_aura(self, Vector2(0, 4), 48.0, anim * 2.0, Color(0.96, 0.68, 0.28), "earth")
	var tex: Texture2D = Art.sprites.get("hero_" + cls_id, null)
	if tex != null:
		var sp_sz: float = 64.0 * scale_punch
		var tint: Color = Color(1.6, 1.6, 1.6, 1.0) if flash > 0.0 else Color.WHITE
		if charge_t > 0.0 and bool(charge_skill.get("landslide", false)):
			tint = Color(1.18, 0.92, 0.7, 1.0)
		draw_set_transform(lunge + Vector2(0, 8 + bob), tilt, Vector2(vis_flip * sx, sy))
		draw_texture_rect(tex, Rect2(-sp_sz * 0.5, -sp_sz + 4.0, sp_sz, sp_sz), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_circle(Vector2(0, -10 + bob), 13.0, cls["color"])
