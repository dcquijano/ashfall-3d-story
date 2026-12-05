class_name Minion3D
extends Node3D
## 3D articulated allied summon (Skeleton Warrior, Bone Golem, Abyssal Imp, Abyssal Colossus).

var game
var kind: String = "skeleton"
var def: Dictionary = {}
var hp: float = 85.0
var max_hp: float = 85.0
var radius: float = 0.48
var speed: float = 6.2
var atk_cd: float = 0.2
var atk_anim: float = 0.0
var face: Vector3 = Vector3.FORWARD
var dead: bool = false
var flash: float = 0.0
var taunt: bool = false
var is_ranged: bool = false
var rig: Rig3D
var aura: Vfx3D.Aura3D


func setup(g, k: String) -> void:
	game = g
	kind = k
	def = Data.MINIONS[k]
	radius = float(def["radius"]) / 24.0
	speed = float(def["speed"]) / 26.0
	taunt = bool(def["taunt"])
	is_ranged = bool(def["ranged"])
	var lv: int = game.player.level if game.player != null else 1
	max_hp = float(def["hp"]) * (1.0 + 0.18 * (lv - 1))
	hp = max_hp
	rig = Rig3D.new()
	rig.build_minion(k)
	add_child(rig)
	aura = Vfx3D.Aura3D.new()
	aura.setup(radius * 1.65, def["color"])
	add_child(aura)


func heal_full() -> void:
	hp = max_hp
	game.vfx.ring(position, 0.3, radius * 2.4, 0.35, def["color"])


func take_damage(amount: float, _from: Vector3, _attacker = null) -> void:
	if dead:
		return
	hp -= maxf(1.0, amount * 0.75)
	flash = 0.14
	rig.trigger_recoil()
	game.vfx.burst(position, def["color"], 5, 4.0, 0.65, 0.3)
	if hp <= 0.0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	game.minions.erase(self)
	game.vfx.burst(position, def["color"], 12, 6.0, 0.9, 0.5)
	if kind == "skeleton" or kind == "golem":
		game.add_corpse(position)
	queue_free()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if dead or game.state != "playing":
		return
	var p = game.player
	if p == null or p.dead:
		rig.animate(delta, "idle")
		return
	flash = maxf(0.0, flash - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	atk_anim = maxf(0.0, atk_anim - delta)
	rig.set_flash(flash > 0.0)
	if _dist(position, p.position) > 19.0:
		position = game.dungeon.ray_clip(p.position, p.position + Vector3(cos(randf() * TAU) * 2.2, 0.0, sin(randf() * TAU) * 2.2), radius)
	_separate(delta)
	var tgt = _find_target(p)
	var moving: bool = false
	if tgt != null:
		var d: float = _dist(position, tgt.position)
		var rng: float = (8.5 if is_ranged else 1.45) + tgt.radius + radius
		var to := Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z)
		if to.length_squared() > 0.001:
			face = to.normalized()
		if d <= rng and (not is_ranged or game.dungeon.has_los(position, tgt.position, 0.2)):
			if atk_cd <= 0.0:
				_attack(tgt)
				atk_cd = float(def["cd"])
				atk_anim = 0.35
		else:
			position = game.dungeon.move_entity(position, face * speed * delta, radius)
			moving = true
	else:
		var a: float = float(get_instance_id() % 360) * 0.01745
		var goal: Vector3 = p.position + Vector3(cos(a) * 2.5, 0.0, sin(a) * 2.5)
		var dist: float = _dist(position, goal)
		if dist > 0.8:
			var dir := Vector3(goal.x - position.x, 0.0, goal.z - position.z).normalized()
			face = dir
			position = game.dungeon.move_entity(position, dir * minf(speed * delta, dist), radius)
			moving = true
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(face.x, face.z), minf(1.0, delta * 14.0))
	if atk_anim > 0.0:
		rig.animate(delta, "cast_proj" if is_ranged else "melee", 1.0 - atk_anim / 0.35)
	elif moving:
		rig.animate(delta, "run", 0.0, 1.0)
	else:
		rig.animate(delta, "idle")


func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _separate(delta: float) -> void:
	var push := Vector3.ZERO
	for m in game.minions:
		if m == self or not is_instance_valid(m) or m.dead:
			continue
		var off := Vector3(position.x - m.position.x, 0.0, position.z - m.position.z)
		var l: float = off.length()
		var min_d: float = radius + m.radius + 0.3
		if l < min_d and l > 0.01:
			push += off / l * (min_d - l)
	if push.length_squared() > 0.001:
		position = game.dungeon.move_entity(position, push * 5.0 * delta, radius)


func _find_target(p):
	var best = null
	var bd: float = 14.5
	for e in game.enemies:
		if not is_instance_valid(e) or e.dead or e.is_prop:
			continue
		if _dist(e.position, p.position) > 15.5:
			continue
		var md: float = _dist(e.position, position)
		if e.aggro:
			md *= 0.7
		if md < bd:
			bd = md
			best = e
	return best


func _attack(tgt) -> void:
	var p = game.player
	var r: Array = p.roll(float(def["dmg_mult"]) * p.minion_dmg_mult())
	if is_ranged:
		var d := Vector3(tgt.position.x - position.x, 0.0, tgt.position.z - position.z).normalized()
		game.spawn_proj({
			"pos": rig.get_weapon_tip_pos(), "dir": d, "speed": 17.0, "dmg": r[0], "crit": r[1],
			"friendly": true, "radius": 0.28, "color": def["color"], "kind": "shadow", "life": 1.1,
		})
		game.sfx.play("shoot", -12.0, 1.3)
	else:
		if taunt:
			game.vfx.ring(tgt.position, 0.3, 2.4, 0.25, def["color"])
			for e in game.enemies_in_radius(tgt.position, 2.4):
				if not e.is_prop:
					game.hit_enemy(e, r[0], r[1], position, 5.5)
			game.sfx.play("hit", -8.0, 0.7)
		else:
			game.vfx.slash(position, atan2(face.x, face.z), 1.4, 1.8, 0.18, def["color"])
			game.hit_enemy(tgt, r[0], r[1], position, 3.5)
