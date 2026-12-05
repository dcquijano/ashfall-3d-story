class_name Minion
extends Node2D
## Allied summon (Skeleton Warrior, Bone Golem, Abyssal Imp, Abyssal Colossus).

var game
var kind: String = "skeleton"
var def: Dictionary = {}
var hp: float = 80.0
var max_hp: float = 80.0
var radius: float = 11.0
var speed: float = 180.0
var atk_cd: float = 0.2
var face: Vector2 = Vector2.DOWN
var dead: bool = false
var flash: float = 0.0
var anim: float = 0.0
var taunt: bool = false
var is_ranged: bool = false
var light: PointLight2D


func setup(g, k: String) -> void:
	game = g
	kind = k
	def = Data.MINIONS[k]
	radius = def["radius"]
	speed = def["speed"]
	taunt = bool(def["taunt"])
	is_ranged = bool(def["ranged"])
	var lv: int = game.player.level if game.player != null else 1
	max_hp = float(def["hp"]) * (1.0 + 0.18 * (lv - 1))
	hp = max_hp
	if kind == "imp" or kind == "colossus":
		light = Data.make_light(def["color"], 110.0, 0.55)
		add_child(light)


func heal_full() -> void:
	hp = max_hp
	game.fx.ring(position, 6.0, radius * 2.2, 0.35, def["color"], 3.0)


func take_damage(amount: float, _from: Vector2, _attacker = null) -> void:
	if dead:
		return
	hp -= maxf(1.0, amount * 0.75)
	flash = 0.12
	game.fx.burst(position, def["color"], 4, 110.0, 2.5, 0.3)
	if hp <= 0.0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	game.minions.erase(self)
	game.fx.burst(position, def["color"], 12, 180.0, 3.5, 0.5)
	if kind == "skeleton" or kind == "golem":
		game.add_corpse(position)
	queue_free()


func _process(delta: float) -> void:
	if dead or game.state != "playing":
		return
	var p: Player = game.player
	if p == null or p.dead:
		return
	anim += delta
	flash = maxf(0.0, flash - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	# leash if too far from player
	if position.distance_to(p.position) > 520.0:
		position = game.dungeon.ray_clip(p.position, p.position + Vector2.from_angle(randf() * TAU) * 56.0, radius)
	_separate(delta)
	var tgt: Enemy = _find_target(p)
	if tgt != null:
		var d: float = position.distance_to(tgt.position)
		var rng: float = float(def["range"]) + tgt.radius + radius
		face = (tgt.position - position).normalized()
		if d <= rng and (not is_ranged or game.dungeon.has_los(position, tgt.position, 4.0)):
			if atk_cd <= 0.0:
				_attack(tgt)
				atk_cd = float(def["cd"])
		else:
			position = game.dungeon.move_entity(position, face * speed * delta, radius)
	else:
		# orbit loosely near player
		var follow_off: Vector2 = Vector2.from_angle(float(get_instance_id() % 360) * 0.01745 + anim * 0.25) * 62.0
		var goal: Vector2 = p.position + follow_off
		var dist: float = position.distance_to(goal)
		if dist > 20.0:
			var dir: Vector2 = (goal - position).normalized()
			face = dir
			position = game.dungeon.move_entity(position, dir * minf(speed * delta, dist), radius)
	queue_redraw()


func _separate(delta: float) -> void:
	var push: Vector2 = Vector2.ZERO
	for m in game.minions:
		if m == self or not is_instance_valid(m) or m.dead:
			continue
		var off: Vector2 = position - m.position
		var l: float = off.length()
		var min_d: float = radius + m.radius + 6.0
		if l < min_d and l > 0.01:
			push += off / l * (min_d - l)
	if push.length_squared() > 0.01:
		position = game.dungeon.move_entity(position, push * 6.0 * delta, radius)


func _find_target(p: Player) -> Enemy:
	var best: Enemy = null
	var bd: float = 420.0
	for e in game.enemies:
		var en: Enemy = e
		if en.dead or en.is_prop:
			continue
		var d: float = en.position.distance_to(p.position)
		if d > 440.0:
			continue
		var md: float = en.position.distance_to(position)
		if en.aggro:
			md *= 0.7
		if md < bd:
			bd = md
			best = en
	return best


func _attack(tgt: Enemy) -> void:
	var p: Player = game.player
	var m_mult: float = float(def["dmg_mult"]) * p.minion_dmg_mult()
	var r: Array = p.roll(m_mult)
	if is_ranged:
		var d: Vector2 = (tgt.position - position).normalized()
		game.spawn_proj({
			"pos": position + d * 12.0, "dir": d, "speed": 520.0, "dmg": r[0], "crit": r[1],
			"friendly": true, "radius": 6.0, "color": def["color"], "kind": "shadow", "life": 1.1,
		})
		game.sfx.play("shoot", -12.0, 1.3)
	else:
		if taunt:
			# golem / colossus slams small AoE
			game.fx.ring(tgt.position, 8.0, 62.0, 0.25, def["color"], 4.0)
			for e in game.enemies_in_radius(tgt.position, 62.0):
				if not e.is_prop:
					game.hit_enemy(e, r[0], r[1], position, 140.0)
			game.sfx.play("hit", -8.0, 0.7)
		else:
			game.fx.slash(position, face.angle(), 1.4, 42.0, 0.16, def["color"])
			game.hit_enemy(tgt, r[0], r[1], position, 90.0)


func _draw() -> void:
	var sc: float = radius / 11.0
	var col: Color = def["color"]
	var sp_map: Dictionary = {
		"skeleton": "enemy_skeleton", "golem": "enemy_brute",
		"imp": "enemy_cultist", "colossus": "enemy_boss",
	}
	var tint: Color = col.lerp(Color.WHITE, 0.34)
	if flash > 0.0:
		tint = Color(1.6, 1.6, 1.6, 1.0)
	draw_set_transform(Vector2(0, 6 * sc), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 15.0 * sc, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var style: String = "abyss" if kind in ["imp", "colossus"] else "blood"
	AuraFx.draw_runic_aura(self, Vector2(0, 6 * sc), 19.0 * sc, anim * 1.1, Color(col.r, col.g, col.b, 0.72), style)
	var stride: float = sin(anim * 11.0)
	var bob: float = absf(stride) * -2.8
	var sx: float = 1.0 + cos(anim * 22.0) * 0.04
	var sy: float = 1.0 - cos(anim * 22.0) * 0.04
	var tex: Texture2D = Art.sprites.get(sp_map.get(kind, "enemy_skeleton"), null)
	var sp_sz: float = 46.0 * clampf(sc, 0.9, 1.65)
	if tex != null:
		var flip_x: float = -1.0 if face.x < -0.05 else 1.0
		draw_set_transform(Vector2(0, 7 * sc + bob), stride * 0.05, Vector2(flip_x * sx, sy))
		draw_texture_rect(tex, Rect2(-sp_sz * 0.5, -sp_sz + 4.0, sp_sz, sp_sz), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_circle(Vector2(0, -8 * sc + bob), radius, col)
	if hp < max_hp:
		var w: float = 28.0 * clampf(sc, 0.9, 1.5)
		var y: float = -sp_sz - 4.0
		draw_rect(Rect2(-w * 0.5 - 1, y - 1, w + 2, 5), Color(0, 0, 0, 0.78))
		draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 3), Color(0.35, 0.94, 0.64))
