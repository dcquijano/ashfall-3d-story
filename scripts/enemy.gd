class_name Enemy
extends Node2D

var game
var kind: String = "skeleton"
var def: Dictionary = {}
var display_name: String = ""
var radius: float = 13.0
var hp: float = 30.0
var max_hp: float = 30.0
var dmg: float = 5.0
var speed: float = 90.0
var xp_value: float = 10.0
var area_level: int = 1
var is_prop: bool = false
var is_boss: bool = false
var is_elite: bool = false
var minion: bool = false
var affixes: Array = []
var aggro: bool = false
var dead: bool = false
var state: String = "chase"
var state_t: float = 0.0
var atk_cd: float = 1.0
var cd_scale: float = 1.0
var face: Vector2 = Vector2.DOWN
var wind_dir: Vector2 = Vector2.DOWN
var kb: Vector2 = Vector2.ZERO
var flash: float = 0.0
var slow_t: float = 0.0
var slow_f: float = 0.0
var burn_t: float = 0.0
var burn_dps: float = 0.0
var poison_t: float = 0.0
var poison_dps: float = 0.0
var dot_tick: float = 0.0
var path: PackedVector2Array = PackedVector2Array()
var path_idx: int = 0
var repath_t: float = 0.0
var anim: float = 0.0
var strafe_dir: float = 1.0
var strafe_t: float = 0.0
var font: Font
# boss
var next_atk: float = 1.5
var last_atk: String = ""
var did: bool = false
var did2: bool = false
var summon_cd: float = 6.0
var dash_hit: bool = false
var enraged: bool = false
var theme: Dictionary = {}


func setup(g, k: String, al: int, elite: bool) -> void:
	game = g
	kind = k
	def = Data.ENEMIES[k]
	area_level = al
	font = ThemeDB.fallback_font
	display_name = def["name"]
	is_prop = def["ai"] == "prop"
	is_boss = def["ai"] == "boss"
	radius = def["radius"]
	var hs: float = 1.0 + 0.32 * (al - 1)
	var ds: float = 1.0 + 0.22 * (al - 1)
	max_hp = float(def["hp"]) * (hs if not is_prop else 1.0)
	dmg = float(def["dmg"]) * ds
	speed = def["speed"]
	xp_value = float(def["xp"]) * (1.0 + 0.15 * (al - 1))
	face = Vector2.from_angle(randf() * TAU)
	if is_boss:
		theme = Data.THEMES[(game.floor_n - 1) % Data.THEMES.size()]
		display_name = theme["boss"]
	if elite and not is_prop and not is_boss:
		is_elite = true
		max_hp *= 3.4
		dmg *= 1.35
		xp_value *= 4.0
		radius *= 1.25
		var pool: Array = Data.ELITE_AFFIXES.duplicate()
		pool.shuffle()
		var n: int = 2 if al >= 4 else 1
		for i in n:
			affixes.append(pool[i])
		display_name = "%s %s" % [" ".join(PackedStringArray(affixes)), def["name"]]
		if affixes.has("Fast"):
			speed *= 1.45
		if affixes.has("Tough"):
			max_hp *= 1.5
		if affixes.has("Frenzied"):
			cd_scale = 0.6
	hp = max_hp
	atk_cd = randf_range(0.4, 1.2)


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
			return Color(0.16, 0.28, 0.06, 0.82) # dark rotting plague ichor
		"skeleton", "archer":
			return Color(0.24, 0.025, 0.03, 0.72) # dark dried cursed ichor
		"boss":
			return Color(0.36, 0.02, 0.03, 0.88)
		_:
			return Color(0.34, 0.018, 0.022, 0.86) # deep realistic oxblood crimson


func take_damage(amount: float, crit: bool, from: Vector2, kb_force: float) -> void:
	if dead:
		return
	hp -= amount
	flash = 0.14
	var away: Vector2 = (position - from).normalized() if position.distance_squared_to(from) > 1.0 else Vector2.RIGHT
	if not is_prop and kb_force > 0.0 and not is_boss:
		kb = away * kb_force * (0.5 if is_elite else 1.0)
	if not aggro and not is_prop:
		_wake()
	var col: Color = Color(1.0, 0.9, 0.32) if crit else Color(0.98, 0.95, 0.92)
	game.fx.text(position + Vector2(0, -radius - 20), str(maxi(1, int(amount))) + ("!" if crit else ""), col, 29 if crit else 18)
	if is_prop:
		game.fx.burst(position, def["color"], 6 if not crit else 11, 150.0, 3.5, 0.45)
	else:
		var bc: Color = _blood_color()
		game.fx.blood_spray(position, away, 12 if crit else 6, 235.0 if crit else 175.0, bc.lightened(0.16), 0.22 if crit else 0.14)
		game.decals.add_blood(position + away * 10.0, away, 0.95 if crit else 0.65, bc.darkened(0.24))
		if crit:
			game.fx.spark_dir(position + Vector2(0, -14), away, Color(1.0, 0.86, 0.4), 7, 230.0)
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
		var en: Enemy = e
		if not en.aggro and not en.is_prop and not en.dead and en.position.distance_to(position) < 240.0:
			en.aggro = true
	if is_boss:
		game.sfx.play("roar")
		game.hud.show_banner(display_name, "Slay the beast")
		game.shake(8.0)


func die(kill_dir: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return
	dead = true
	game.enemies.erase(self)
	var kdir: Vector2 = kill_dir if kill_dir.length_squared() > 0.01 else Vector2.from_angle(randf() * TAU)
	if is_prop:
		game.sfx.play("hit", -3.0, 0.7)
		game.fx.burst(position, def["color"], 16, 210.0, 4.0, 0.6)
		game.decals.add(position, Color(0.32, 0.22, 0.12, 0.75), 14.0, "bones")
	else:
		game.sfx.play("die", -3.0)
		var bc: Color = _blood_color()
		var n_drop: int = 26 if is_boss else (18 if is_elite else 12)
		game.fx.blood_spray(position, kdir, n_drop, 255.0 if is_boss else 205.0, bc.lightened(0.18), 0.28)
		game.decals.add_blood(position, kdir, 1.55 if is_boss else (1.2 if is_elite else 0.92), bc.darkened(0.22))
		if kind == "skeleton" or kind == "archer" or is_boss:
			game.decals.add(position, Color(0.76, 0.72, 0.62, 0.85), radius * 1.1, "bones")
		if is_elite or is_boss:
			game.hitstop(0.055 if is_boss else 0.032)
		game.add_corpse(position)
	if affixes.has("Explosive"):
		game.spawn_hazard(position, 95.0, 0.9, dmg * 1.4, Color(1.0, 0.5, 0.1))
	game.on_enemy_killed(self)
	queue_free()


# ----------------------------------------------------------------- AI
func _pick_unit(p: Player):
	var best = p
	var best_score: float = position.distance_to(p.position)
	for m in game.minions:
		if not is_instance_valid(m) or m.dead:
			continue
		var d: float = position.distance_to(m.position)
		var score: float = d * (0.45 if m.taunt else 0.85)
		if score < best_score and d < 320.0:
			best_score = score
			best = m
	return best


func _process(delta: float) -> void:
	if dead:
		return
	anim += delta
	flash = maxf(0.0, flash - delta)
	if slow_t > 0.0:
		slow_t -= delta
	_tick_dots(delta)
	if dead:
		return
	if kb.length_squared() > 25.0:
		position = game.dungeon.move_entity(position, kb * delta, radius)
		kb = kb.move_toward(Vector2.ZERO, 1000.0 * delta)
	queue_redraw()
	if is_prop:
		return
	var p: Player = game.player
	if p == null or game.state != "playing":
		return
	var d_p: float = position.distance_to(p.position)
	if not aggro:
		if d_p < 380.0 and (d_p < 190.0 or game.dungeon.has_los(position, p.position, 4.0)):
			_wake()
		return
	if p.dead:
		return
	atk_cd -= delta
	_separate(delta)
	var tgt = _pick_unit(p)
	var d: float = position.distance_to(tgt.position)
	match def["ai"]:
		"melee", "slam":
			_ai_melee(delta, tgt, d)
		"ranged":
			_ai_ranged(delta, tgt, d)
		"boss":
			_ai_boss(delta, p, d_p)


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
			game.fx.text(position + Vector2(0, -radius - 14), str(maxi(1, int(bd))), Color(1.0, 0.55, 0.18), 14)
			game.fx.burst(position, Color(1.0, 0.5, 0.1), 2, 60.0, 2.5, 0.3)
		if poison_t > 0.0 and not dead:
			var pd: float = poison_dps * 0.45
			hp -= pd
			game.fx.text(position + Vector2(0, -radius - 14), str(maxi(1, int(pd))), Color(0.45, 1.0, 0.35), 14)
			game.fx.burst(position, Color(0.4, 0.95, 0.25), 2, 55.0, 2.5, 0.3)
		if hp <= 0.0 and not dead:
			die()


func eff_speed() -> float:
	return speed * (1.0 - slow_f if slow_t > 0.0 else 1.0)


func _separate(delta: float) -> void:
	var push: Vector2 = Vector2.ZERO
	for e in game.enemies:
		var en: Enemy = e
		if en == self or en.is_prop or en.dead:
			continue
		var off: Vector2 = position - en.position
		var l: float = off.length()
		var m: float = (radius + en.radius) * 0.9
		if l < m and l > 0.01:
			push += off / l * (m - l)
	if push.length_squared() > 0.01:
		position = game.dungeon.move_entity(position, push * 7.0 * delta, radius)


func _steer(target_pos: Vector2, spd: float, delta: float) -> void:
	var dir: Vector2 = Vector2.ZERO
	if game.dungeon.has_los(position, target_pos, radius * 0.8):
		path = PackedVector2Array()
		dir = (target_pos - position).normalized()
	else:
		repath_t -= delta
		if repath_t <= 0.0 or path.size() == 0:
			repath_t = 0.5 + randf() * 0.25
			path = game.dungeon.find_path(position, target_pos, radius)
			path_idx = 0
		while path_idx < path.size() and position.distance_to(path[path_idx]) < 10.0:
			path_idx += 1
		if path_idx < path.size():
			dir = (path[path_idx] - position).normalized()
	if dir != Vector2.ZERO:
		face = face.lerp(dir, 0.3).normalized()
		position = game.dungeon.move_entity(position, dir * spd * delta, radius)


func _ai_melee(delta: float, tgt, d: float) -> void:
	var reach: float = float(def["range"]) + tgt.radius + radius * 0.6
	match state:
		"chase":
			if d <= reach and atk_cd <= 0.0:
				state = "windup"
				state_t = float(def["windup"]) * cd_scale
				wind_dir = (tgt.position - position).normalized()
				face = wind_dir
				if def["ai"] == "slam":
					game.sfx.play("telegraph", -8.0)
			elif d > reach * 0.85:
				_steer(tgt.position, eff_speed(), delta)
			else:
				face = (tgt.position - position).normalized()
		"windup":
			state_t -= delta
			if state_t <= 0.0:
				_strike(tgt)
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
		var c: Vector2 = position + wind_dir * 30.0
		var rad: float = float(def["slam"])
		game.fx.ring(c, 10.0, rad, 0.3, Color(1.0, 0.6, 0.3), 6.0)
		game.fx.burst(c, Color(0.6, 0.5, 0.4), 14, 200.0, 4.0, 0.5)
		game.sfx.play("boom", -4.0, 1.3)
		game.shake(4.0)
		if tgt.position.distance_to(c) <= rad + tgt.radius * 0.5:
			tgt.take_damage(dmg, position, self)
			dealt = true
	else:
		var to: Vector2 = tgt.position - position
		var reach: float = float(def["range"]) + tgt.radius + radius * 0.6 + 10.0
		game.fx.slash(position, wind_dir.angle(), 1.6, reach, 0.18, Color(0.9, 0.9, 0.8, 0.6))
		game.sfx.play("swing", -9.0, 1.2)
		if to.length() <= reach and absf(angle_difference(wind_dir.angle(), to.angle())) < 1.1:
			tgt.take_damage(dmg, position, self)
			dealt = true
	if dealt and affixes.has("Vampiric") and not dead:
		hp = minf(max_hp, hp + dmg * 0.8)


func _ai_ranged(delta: float, tgt, d: float) -> void:
	var keep: float = float(def["keep"])
	var rng: float = float(def["range"])
	var los: bool = game.dungeon.has_los(position, tgt.position, 5.0)
	match state:
		"chase":
			strafe_t -= delta
			if strafe_t <= 0.0:
				strafe_t = randf_range(1.0, 2.2)
				strafe_dir = -1.0 if randf() < 0.5 else 1.0
			var to: Vector2 = (tgt.position - position).normalized()
			face = to
			if d < keep * 0.7:
				var np: Vector2 = game.dungeon.move_entity(position, -to * eff_speed() * delta, radius)
				if np.distance_to(position) < eff_speed() * delta * 0.3:
					np = game.dungeon.move_entity(position, to.orthogonal() * strafe_dir * eff_speed() * delta, radius)
				position = np
			elif d > rng * 0.85 or not los:
				_steer(tgt.position, eff_speed(), delta)
			else:
				position = game.dungeon.move_entity(position, to.orthogonal() * strafe_dir * eff_speed() * 0.45 * delta, radius)
			if atk_cd <= 0.0 and d <= rng and los:
				state = "windup"
				state_t = float(def["windup"]) * cd_scale
		"windup":
			face = (tgt.position - position).normalized()
			state_t -= delta
			if state_t <= 0.0:
				_fire(tgt)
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
	var dir: Vector2 = (tgt.position - position).normalized()
	var n: int = int(def["shots"])
	var spread: float = float(def["spread"])
	for i in n:
		var a: float = dir.angle() + (i - (n - 1) * 0.5) * spread
		game.spawn_proj({"pos": position + Vector2.from_angle(a) * 18.0, "dir": Vector2.from_angle(a), "speed": def["pspeed"],
			"dmg": dmg * (0.8 if n > 1 else 1.0), "friendly": false, "radius": 7.0, "color": def["pcolor"],
			"kind": def["pkind"], "life": 2.4})
	game.sfx.play("shoot" if def["pkind"] == "arrow" else "fire", -8.0, 0.9)


# ----------------------------------------------------------------- boss
func _ai_boss(delta: float, p: Player, d: float) -> void:
	summon_cd -= delta
	if not enraged and hp < max_hp * 0.3:
		enraged = true
		game.sfx.play("roar")
		game.fx.ring(position, 20.0, 260.0, 0.6, Color(1, 0.2, 0.1), 8.0)
		game.shake(8.0)
	var rate: float = 1.4 if enraged else 1.0
	match state:
		"chase":
			next_atk -= delta * rate
			face = (p.position - position).normalized()
			if d > 90.0:
				_steer(p.position, eff_speed() * (1.25 if enraged else 1.0), delta)
			if next_atk <= 0.0:
				_boss_choose(p)
			elif d < 80.0 and atk_cd <= 0.0:
				atk_cd = 1.4
				wind_dir = face
				p.take_damage(dmg * 0.8, position, self)
				game.fx.slash(position, face.angle(), 2.2, 110.0, 0.25, Color(1, 0.4, 0.3))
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
					var sp: Vector2 = game.dungeon.ray_clip(position, position + Vector2.from_angle(a) * 120.0, 14.0)
					game.spawn_enemy("skeleton", sp, false, true)
					game.fx.burst(sp, Color(0.6, 0.9, 0.4), 14, 150.0, 4.0, 0.6)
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
			var before: Vector2 = position
			position = game.dungeon.move_entity(position, wind_dir * 650.0 * delta, radius)
			game.fx.burst(position, Color(0.8, 0.8, 0.7, 0.5), 1, 30.0, 8.0, 0.3)
			if not dash_hit and position.distance_to(p.position) < radius + p.radius + 6.0:
				dash_hit = true
				p.take_damage(dmg * 1.5, position, self)
			if state_t <= 0.0 or position.distance_to(before) < 650.0 * delta * 0.3:
				state = "recover"
				state_t = 0.7
				game.shake(5.0)
		"recover":
			state_t -= delta
			if state_t <= 0.0:
				state = "chase"
				next_atk = 1.0


func _boss_choose(p: Player) -> void:
	var opts: Array = ["slam", "nova", "charge"]
	if hp < max_hp * 0.8 and summon_cd <= 0.0 and game.count_minions() < 5:
		opts.append("summon")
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
			state_t = 1.9
			game.sfx.play("telegraph")
			var lead: Vector2 = p.position
			var vel: Vector2 = (p.position - position).normalized() * 120.0
			for i in 3:
				var pos_i: Vector2 = game.dungeon.ray_clip(p.position, lead + vel * i * 0.9, 10.0) if i > 0 else lead
				game.spawn_hazard(pos_i, 105.0, 0.9 + i * 0.4, dmg * 1.5, Color(1.0, 0.25, 0.1))
		"nova":
			state = "nova"
			state_t = 1.1
			game.sfx.play("telegraph")
			game.fx.ring(position, 120.0, 10.0, 0.9, ec, 5.0)
		"summon":
			state = "summon"
			state_t = 1.3
			summon_cd = 12.0
			game.fx.ring(position, 120.0, 10.0, 1.0, Color(0.5, 1.0, 0.4), 5.0)
			game.sfx.play("telegraph")
		"charge":
			state = "charge_w"
			state_t = 0.85
			wind_dir = (p.position - position).normalized()
			face = wind_dir
			game.sfx.play("telegraph")
			game.spawn_hazard(position, 10.0, 0.85, 0.0, Color(1.0, 0.2, 0.1), true, position + wind_dir * 480.0, 80.0)


func _bone_ring(n: int, off: float) -> void:
	for i in n:
		var a: float = TAU * i / n + off
		game.spawn_proj({"pos": position + Vector2.from_angle(a) * 30.0, "dir": Vector2.from_angle(a), "speed": 230.0,
			"dmg": dmg * 0.7, "friendly": false, "radius": 7.0, "color": Color(0.9, 0.88, 0.78), "kind": "bone", "life": 3.0})
	game.fx.ring(position, 20.0, 160.0, 0.4, theme["eye"], 6.0)
	game.sfx.play("boom", -4.0, 0.8)
	game.shake(4.0)


# ----------------------------------------------------------------- drawing
func _draw() -> void:
	var sc: float = radius / 13.0
	var sp_map: Dictionary = {
		"skeleton": "enemy_skeleton", "archer": "enemy_skeleton",
		"ghoul": "enemy_ghoul", "brute": "enemy_brute",
		"cultist": "enemy_cultist", "boss": "enemy_boss",
		"barrel": "prop_barrel", "chest": "prop_chest",
	}
	var tint := Color.WHITE
	if kind == "archer":
		tint = Color(0.78, 0.86, 0.95, 1.0)
	elif is_boss:
		tint = theme.get("boss_col", Color.WHITE).lerp(Color.WHITE, 0.55)
	if flash > 0.0:
		tint = Color(1.65, 1.65, 1.65, 1.0)
	elif poison_t > 0.0:
		tint = tint.lerp(Color(0.45, 1.0, 0.35), 0.48)
	elif burn_t > 0.0:
		tint = tint.lerp(Color(1.0, 0.52, 0.16), 0.48)
	elif slow_t > 0.0:
		tint = tint.lerp(Color(0.55, 0.85, 1.0), 0.52)

	# soft elliptical contact shadow + elite/boss/target runic ground rings
	draw_set_transform(Vector2(0, 6 * sc), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 18.0 * sc, Color(0, 0, 0, 0.58))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if is_elite:
		AuraFx.draw_runic_aura(self, Vector2(0, 6 * sc), 28.0 * sc, anim, Color(1.0, 0.78, 0.22), "sacred")
	elif is_boss:
		var ec: Color = theme.get("eye", Color(1, 0.25, 0.15))
		AuraFx.draw_runic_aura(self, Vector2(0, 8 * sc), 46.0 * sc, anim * (1.6 if enraged else 1.0), ec, "abyss")
	if game.player != null and game.player.target == self:
		AuraFx.draw_target_ring(self, Vector2(0, 6 * sc), 22.0 * sc, anim, Color(0.95, 0.22, 0.18))

	# painted sprite with breathing, stride squash/stretch, knockback recoil & windup coil
	var tex: Texture2D = Art.sprites.get(sp_map.get(kind, ""), null)
	if tex != null:
		var bob: float = 0.0
		var tilt: float = 0.0
		var sx: float = 1.0
		var sy: float = 1.0
		var winding: bool = state == "windup" or state == "charge_w"
		if not is_prop:
			var rate: float = 10.5 if aggro else 2.6
			var s_val: float = sin(anim * rate)
			bob = absf(s_val) * (-3.2 if aggro else -0.8)
			tilt = s_val * (0.065 if aggro else 0.0) + clampf(kb.x * 0.0008, -0.22, 0.22)
			sx = 1.0 + cos(anim * rate * 2.0) * (0.045 if aggro else 0.015)
			sy = 1.0 - cos(anim * rate * 2.0) * (0.045 if aggro else 0.022)
			if winding:
				sx *= 1.14
				sy *= 0.88
				tilt += (-0.12 if face.x >= 0.0 else 0.12)
		var base_sz: float = 54.0 if not is_prop else (42.0 if kind == "barrel" else 50.0)
		if is_boss:
			base_sz = 112.0
		else:
			base_sz *= clampf(sc, 0.85, 1.7)
		var flip_x: float = -1.0 if (not is_prop and face.x < -0.05) else 1.0
		draw_set_transform(Vector2(0, 8 * sc + bob), tilt, Vector2(flip_x * sx, sy))
		draw_texture_rect(tex, Rect2(-base_sz * 0.5, -base_sz + 4.0, base_sz, base_sz), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if winding and not is_prop:
			# crisp crimson weapon/eye telegraph glint
			var gl_p := Vector2(face.x * 8.0, -base_sz * 0.65)
			draw_circle(gl_p, 8.0, Color(1.0, 0.2, 0.12, 0.45))
			draw_line(gl_p + Vector2(-11, 0), gl_p + Vector2(11, 0), Color(1.0, 0.7, 0.35, 0.85), 2.0)
			draw_line(gl_p + Vector2(0, -11), gl_p + Vector2(0, 11), Color(1.0, 0.7, 0.35, 0.85), 2.0)
		if is_boss and enraged:
			draw_arc(Vector2(0, -base_sz * 0.4), base_sz * 0.48, 0, TAU, 28, Color(1.0, 0.25, 0.12, 0.5), 3.0)
	else:
		draw_circle(Vector2(0, -8 * sc), radius, def["color"])

	# attack telegraphs
	if state == "windup" and not is_prop:
		var k: float = 1.0 - clampf(state_t / maxf(float(def["windup"]) * cd_scale, 0.01), 0.0, 1.0)
		if def["ai"] == "slam":
			var rad: float = float(def["slam"])
			var c: Vector2 = wind_dir * 30.0
			draw_circle(c, rad, Color(1, 0.2, 0.1, 0.14))
			draw_circle(c, rad * k, Color(1, 0.2, 0.1, 0.34))
			draw_arc(c, rad, 0, TAU, 40, Color(1, 0.32, 0.12, 0.85), 2.2)
		elif def["ai"] == "melee":
			var reach: float = float(def["range"]) + 22.0 + radius * 0.6
			draw_arc(Vector2.ZERO, reach * k, wind_dir.angle() - 0.9, wind_dir.angle() + 0.9, 12, Color(1, 0.25, 0.15, 0.72), 4.0)
		elif def["ai"] == "ranged":
			draw_line(Vector2.ZERO, face * 300.0 * k, Color(1, 0.3, 0.2, 0.15 + 0.22 * k), 2.0)

	# crisp gothic enemy health bar & elite nameplate
	if not is_prop and (hp < max_hp or (is_boss and aggro) or is_elite):
		var w: float = 36.0 * (1.0 + (sc - 1.0) * 0.55)
		var y: float = -106.0 if is_boss else (-52.0 * clampf(sc, 0.9, 1.65) - 6.0)
		draw_rect(Rect2(-w * 0.5 - 1.5, y - 1.5, w + 3.0, 7.0), Color(0.03, 0.02, 0.03, 0.88))
		var bar_col: Color = Color(0.82, 0.14, 0.1) if not is_elite else Color(0.95, 0.72, 0.18)
		var fw: float = w * clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-w * 0.5, y, fw, 4.0), bar_col)
		draw_rect(Rect2(-w * 0.5, y, fw, 1.4), bar_col.lightened(0.35))
		draw_rect(Rect2(-w * 0.5 - 1, y - 1, w + 2, 6), Color(0.45, 0.36, 0.24, 0.8), false, 1.0)
		if is_elite:
			var f_el: Font = Art.font_bold if Art.font_bold != null else font
			draw_string_outline(f_el, Vector2(-120, y - 5), display_name, HORIZONTAL_ALIGNMENT_CENTER, 240, 13, 4, Color(0, 0, 0, 0.92))
			draw_string(f_el, Vector2(-120, y - 5), display_name, HORIZONTAL_ALIGNMENT_CENTER, 240, 13, Color(1.0, 0.85, 0.35))
