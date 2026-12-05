class_name Projectile
extends Node2D

var game
var dir: Vector2 = Vector2.RIGHT
var speed: float = 400.0
var dmg: float = 10.0
var crit: bool = false
var friendly: bool = true
var hit_r: float = 6.0
var color: Color = Color.WHITE
var pierce: int = 0
var explode: float = 0.0
var kind: String = "orb"
var life: float = 1.6
var slow: float = 0.0
var kb_force: float = 130.0
var burn_dps: float = 0.0
var poison_dps: float = 0.0
var lifesteal: float = 0.0
var shatter: bool = false
var orbit: bool = false
var orbit_angle: float = 0.0
var orbit_r: float = 96.0
var orbit_spd: float = 4.5
var hit_list: Array = []
var orbit_cds: Dictionary = {} # instance_id -> float
var anim: float = 0.0
var trail_t: float = 0.0
var trail_pts: Array = [] # world-space Vector2 ribbon trail
var light: PointLight2D


func setup(g, o: Dictionary) -> void:
	game = g
	position = o["pos"]
	dir = o.get("dir", Vector2.RIGHT)
	speed = o.get("speed", 400.0)
	dmg = o.get("dmg", 10.0)
	crit = o.get("crit", false)
	friendly = o.get("friendly", true)
	hit_r = o.get("radius", 6.0)
	color = o.get("color", Color.WHITE)
	pierce = o.get("pierce", 0)
	explode = o.get("explode", 0.0)
	kind = o.get("kind", "orb")
	life = o.get("life", 1.6)
	slow = o.get("slow", 0.0)
	kb_force = o.get("kb", 130.0)
	burn_dps = o.get("burn_dps", 0.0)
	poison_dps = o.get("poison_dps", 0.0)
	lifesteal = o.get("lifesteal", 0.0)
	shatter = o.get("shatter", false)
	orbit = o.get("orbit", false)
	orbit_angle = o.get("orbit_angle", 0.0)
	orbit_r = o.get("orbit_r", 96.0)
	orbit_spd = o.get("orbit_spd", 4.5)
	rotation = dir.angle()
	z_index = 5
	if kind in ["fire", "orb", "ball_lightning", "lance", "shadow", "claw", "swarm", "feather", "dagger"]:
		var lr: float = 175.0 if kind in ["fire", "ball_lightning"] else 110.0
		light = Data.make_light(color, lr, 0.95)
		light.height = 36.0
		add_child(light)
	trail_pts.append(position)


func _process(delta: float) -> void:
	anim += delta
	life -= delta
	if orbit:
		_process_orbit(delta)
		return
	var steps: int = maxi(1, ceili(speed * delta / 10.0))
	var sd: float = delta / steps
	for _s in steps:
		position += dir * speed * sd
		if game.dungeon.is_wall_px(position):
			_impact(null)
			return
		if friendly:
			for e in game.enemies:
				var en: Enemy = e
				if en.dead or hit_list.has(en):
					continue
				if position.distance_to(en.position) < en.radius + hit_r:
					hit_list.append(en)
					_impact(en)
					if is_queued_for_deletion():
						return
		else:
			# enemy projectile can hit minions or player
			for m in game.minions:
				if is_instance_valid(m) and not m.dead and position.distance_to(m.position) < m.radius + hit_r:
					m.take_damage(dmg, position - dir * 20.0)
					_impact(null)
					return
			var p: Player = game.player
			if not p.dead and position.distance_to(p.position) < p.radius + hit_r:
				if not p.is_untouchable():
					p.take_damage(dmg, position - dir * 30.0)
					_impact(null)
					return
	trail_t -= delta
	trail_pts.append(position)
	if trail_pts.size() > 9:
		trail_pts.pop_front()
	if trail_t <= 0.0:
		trail_t = 0.032
		if kind == "fire":
			game.fx.burst(position, Color(1.0, 0.55, 0.15, 0.85), 2, 48.0, 4.2, 0.42)
		elif kind in ["orb", "shadow", "claw", "lance", "feather", "dagger"]:
			game.fx.burst(position, color, 1, 28.0, 2.6, 0.28)
		elif kind == "boulder":
			game.fx.dust(position, dir, 2)
	if life <= 0.0:
		_impact(null)
		return
	if kind == "bone" or kind == "dagger" or kind == "boulder":
		rotation += delta * (14.0 if kind != "boulder" else 7.0)
	queue_redraw()


func _process_orbit(delta: float) -> void:
	var p: Player = game.player
	if p == null or p.dead or life <= 0.0:
		queue_free()
		return
	orbit_angle += orbit_spd * delta
	position = p.position + Vector2.from_angle(orbit_angle) * orbit_r
	trail_pts.append(position)
	if trail_pts.size() > 11:
		trail_pts.pop_front()
	for k in orbit_cds.keys():
		orbit_cds[k] -= delta
		if orbit_cds[k] <= 0.0:
			orbit_cds.erase(k)
	var zap_r: float = hit_r + (34.0 if kind == "ball_lightning" else 26.0)
	for e in game.enemies:
		var en: Enemy = e
		if en.dead:
			continue
		var eid: int = en.get_instance_id()
		if orbit_cds.has(eid):
			continue
		if position.distance_to(en.position) < en.radius + zap_r:
			orbit_cds[eid] = 0.32 if kind == "ball_lightning" else 0.4
			var r: Array = p.roll(dmg)
			game.hit_enemy(en, r[0], r[1], position, 50.0)
			if kind == "ball_lightning":
				game.fx.bolt(position, en.position, color, 0.14)
			elif poison_dps > 0.0 and not en.is_prop:
				en.apply_dot("poison", poison_dps * p.dmg_mult(), 3.5)
	trail_t -= delta
	if trail_t <= 0.0:
		trail_t = 0.05
		game.fx.burst(position, color, 1, 24.0, 2.5, 0.25)
	queue_redraw()


func _impact(target: Enemy) -> void:
	if friendly:
		if target != null:
			if explode > 0.0:
				_explode(target)
				queue_free()
				return
			game.hit_enemy(target, dmg, crit, position - dir * 20.0, kb_force)
			if slow > 0.0 and not target.is_prop:
				target.apply_slow(slow, 2.5)
			if burn_dps > 0.0 and not target.is_prop:
				target.apply_dot("burn", burn_dps, 3.0)
			if poison_dps > 0.0 and not target.is_prop:
				target.apply_dot("poison", poison_dps, 3.5)
			if lifesteal > 0.0 and not target.is_prop and game.player != null:
				game.player.hp = minf(game.player.max_hp, game.player.hp + game.player.max_hp * lifesteal)
			game.fx.spark_dir(position, -dir, color, 5)
			if pierce > 0:
				pierce -= 1
				return
			if shatter:
				_do_shatter()
			queue_free()
		else:
			if explode > 0.0:
				_explode(null)
			elif shatter:
				_do_shatter()
			else:
				game.fx.spark_dir(position, -dir, color, 4)
			queue_free()
	else:
		game.fx.burst(position, color, 8, 120.0, 3.0, 0.4)
		queue_free()


func _do_shatter() -> void:
	shatter = false
	game.fx.ring(position, 6.0, 60.0, 0.25, color, 3.0)
	game.fx.burst(position, color, 12, 180.0, 3.0, 0.4)
	for i in 5:
		var a: float = (-dir).angle() + (i - 2) * 0.42
		var d: Vector2 = Vector2.from_angle(a)
		game.spawn_proj({
			"pos": position + d * 10.0, "dir": d, "speed": 620.0, "dmg": dmg * 0.55, "crit": crit,
			"friendly": true, "radius": 5.0, "color": color, "kind": "bone", "life": 0.45,
		})


func _explode(primary: Enemy) -> void:
	game.sfx.play("boom", -4.0, 1.2)
	game.fx.ring(position, 10.0, explode, 0.36, Color(1.0, 0.62, 0.2), 6.0)
	game.fx.burst(position, Color(1.0, 0.55, 0.15), 24, 270.0, 4.5, 0.6)
	game.fx.burst(position, Color(1.0, 0.92, 0.55), 12, 175.0, 3.2, 0.4)
	game.decals.add_scorch(position, explode * 0.78, Color(1.0, 0.42, 0.12))
	game.fx.flash_light(position, Color(1.0, 0.58, 0.18), explode * 2.4, 2.2, 0.35)
	game.shake(4.5)
	for e in game.enemies_in_radius(position, explode):
		var en: Enemy = e
		var mult: float = 1.0 if en == primary else 0.75
		game.hit_enemy(en, dmg * mult, crit, position, 200.0)
		if not en.is_prop:
			game.player_burn_fx(en)
			if burn_dps > 0.0:
				en.apply_dot("burn", burn_dps, 3.5)


func _draw() -> void:
	# Smooth glowing ribbon trail behind projectile (transformed into local space)
	if trail_pts.size() >= 2:
		var inv: Transform2D = get_transform().affine_inverse()
		var n: int = trail_pts.size()
		for i in range(1, n):
			var u: float = float(i) / float(n)
			var p0: Vector2 = inv * (trail_pts[i - 1] as Vector2)
			var p1: Vector2 = inv * (trail_pts[i] as Vector2)
			var w: float = (10.0 if kind in ["fire", "lance", "ball_lightning", "claw"] else 5.0) * u
			draw_line(p0, p1, Color(color.r, color.g, color.b, u * 0.42), w)
			draw_line(p0, p1, Color(1.0, 0.96, 0.9, u * 0.28), w * 0.38)
	match kind:
		"arrow":
			draw_line(Vector2(-16, 0), Vector2(5, 0), color.darkened(0.2), 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(3, -3.5), Vector2(3, 3.5)]), Color(0.85, 0.85, 0.9))
			draw_line(Vector2(-16, 0), Vector2(-20, -3), color, 1.5)
			draw_line(Vector2(-16, 0), Vector2(-20, 3), color, 1.5)
		"dagger":
			draw_colored_polygon(PackedVector2Array([Vector2(11, 0), Vector2(-4, -4), Vector2(-9, 0), Vector2(-4, 4)]), color)
			draw_line(Vector2(-4, 0), Vector2(9, 0), Color.WHITE, 1.5)
		"feather":
			draw_colored_polygon(PackedVector2Array([Vector2(13, 0), Vector2(-2, -4.5), Vector2(-12, 0), Vector2(-2, 4.5)]), color)
			draw_line(Vector2(-10, 0), Vector2(12, 0), Color.WHITE, 1.4)
		"lance":
			draw_line(Vector2(-24, 0), Vector2(18, 0), Color(color.r, color.g, color.b, 0.45), 7.0)
			draw_colored_polygon(PackedVector2Array([Vector2(22, 0), Vector2(6, -5), Vector2(-20, 0), Vector2(6, 5)]), color)
			draw_line(Vector2(-18, 0), Vector2(20, 0), Color.WHITE, 2.0)
		"claw":
			draw_arc(Vector2(-6, 0), 14.0, -1.0, 1.0, 12, Color(color.r, color.g, color.b, 0.5), 7.0)
			draw_arc(Vector2(-4, 0), 14.0, -0.9, 0.9, 12, color, 3.5)
			draw_arc(Vector2(-2, 0), 14.0, -0.65, 0.65, 10, Color.WHITE, 1.5)
		"boulder":
			draw_circle(Vector2.ZERO, 17.0, color.darkened(0.25))
			draw_circle(Vector2(-3, -3), 13.0, color)
			draw_arc(Vector2.ZERO, 16.0, 0.4, 2.6, 10, color.darkened(0.45), 2.5)
		"fire":
			var f: float = 1.0 + sin(anim * 30.0) * 0.1
			draw_circle(Vector2.ZERO, 15 * f, Color(color.r, color.g, color.b, 0.25))
			draw_circle(Vector2.ZERO, 10 * f, Color(color.r, color.g, color.b, 0.7))
			draw_circle(Vector2.ZERO, 5.5, Color(1.0, 0.95, 0.65))
		"ball_lightning":
			var f2: float = 1.0 + sin(anim * 26.0) * 0.12
			draw_circle(Vector2.ZERO, 17 * f2, Color(color.r, color.g, color.b, 0.24))
			draw_arc(Vector2.ZERO, 13 * f2, anim * 8.0, anim * 8.0 + PI * 1.4, 16, color, 2.5)
			draw_circle(Vector2.ZERO, 8.5, color)
			draw_circle(Vector2.ZERO, 4.5, Color.WHITE)
		"swarm":
			for i in 4:
				var a: float = anim * 10.0 + i * PI * 0.5
				draw_circle(Vector2(cos(a), sin(a)) * 8.0, 4.5, Color(color.r, color.g, color.b, 0.75))
			draw_circle(Vector2.ZERO, 7.0, Color(0.2, 0.6, 0.12, 0.7))
		"shadow":
			draw_circle(Vector2.ZERO, 10, Color(color.r, color.g, color.b, 0.32))
			draw_circle(Vector2.ZERO, 6.0, color)
			draw_circle(Vector2.ZERO, 2.5, Color(1, 0.85, 1))
		"bone":
			draw_line(Vector2(-9, 0), Vector2(9, 0), Color(0.9, 0.88, 0.78), 3.0)
			draw_circle(Vector2(-9, 0), 3.5, Color(0.9, 0.88, 0.78))
			draw_circle(Vector2(9, 0), 3.5, Color(0.9, 0.88, 0.78))
		_:
			draw_circle(Vector2.ZERO, 9, Color(color.r, color.g, color.b, 0.3))
			draw_circle(Vector2.ZERO, 5.5, color)
			draw_circle(Vector2.ZERO, 2.5, Color.WHITE)
