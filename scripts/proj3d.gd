class_name Proj3D
extends Node3D
## 3D spell projectiles, orbiting spheres/swarms, shattering bone spears, rolling boulders, and fireballs.

var game
var dir: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var dmg: float = 10.0
var crit: bool = false
var friendly: bool = true
var hit_r: float = 0.35
var color: Color = Color.WHITE
var pierce: int = 0
var explode: float = 0.0
var kind: String = "orb"
var life: float = 1.6
var slow: float = 0.0
var kb_force: float = 5.0
var burn_dps: float = 0.0
var poison_dps: float = 0.0
var lifesteal: float = 0.0
var shatter: bool = false
var orbit: bool = false
var orbit_angle: float = 0.0
var orbit_r: float = 3.2
var orbit_spd: float = 4.5
var hit_list: Array = []
var orbit_cds: Dictionary = {}
var trail_t: float = 0.0
var mesh_node: MeshInstance3D


func setup(g, o: Dictionary) -> void:
	game = g
	position = o["pos"]
	dir = o.get("dir", Vector3.FORWARD)
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	speed = float(o.get("speed", 18.0))
	dmg = float(o.get("dmg", 10.0))
	crit = bool(o.get("crit", false))
	friendly = bool(o.get("friendly", true))
	hit_r = float(o.get("radius", 0.35))
	color = o.get("color", Color.WHITE)
	pierce = int(o.get("pierce", 0))
	explode = float(o.get("explode", 0.0))
	kind = o.get("kind", "orb")
	life = float(o.get("life", 1.6))
	slow = float(o.get("slow", 0.0))
	kb_force = float(o.get("kb", 5.0))
	burn_dps = float(o.get("burn_dps", 0.0))
	poison_dps = float(o.get("poison_dps", 0.0))
	lifesteal = float(o.get("lifesteal", 0.0))
	shatter = bool(o.get("shatter", false))
	orbit = bool(o.get("orbit", false))
	orbit_angle = float(o.get("orbit_angle", 0.0))
	orbit_r = float(o.get("orbit_r", 3.2))
	orbit_spd = float(o.get("orbit_spd", 4.5))
	_build_visual()
	if not orbit:
		rotation.y = atan2(dir.x, dir.z)


func _build_visual() -> void:
	mesh_node = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.8 if kind != "boulder" else 0.25
	if kind == "boulder":
		var sp := SphereMesh.new()
		sp.radius = 0.62
		sp.height = 1.24
		mesh_node.mesh = sp
		mat.albedo_color = Color(0.42, 0.36, 0.3)
		mat.roughness = 0.92
	elif kind in ["lance", "arrow", "feather", "dagger"]:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.02
		cyl.bottom_radius = 0.11 if kind == "lance" else 0.06
		cyl.height = 1.55 if kind == "lance" else 0.85
		mesh_node.mesh = cyl
		mesh_node.rotation.x = PI * 0.5
	elif kind == "claw":
		var box := BoxMesh.new()
		box.size = Vector3(1.15, 0.14, 0.36)
		mesh_node.mesh = box
	elif kind == "bone":
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.12, 0.12)
		mesh_node.mesh = box
	else:
		var sp2 := SphereMesh.new()
		var rr: float = 0.36 if kind in ["fire", "ball_lightning"] else 0.24
		sp2.radius = rr
		sp2.height = rr * 2.0
		mesh_node.mesh = sp2
	mesh_node.material_override = mat
	add_child(mesh_node)
	if kind in ["fire", "ball_lightning", "lance", "orb", "shadow", "claw", "swarm"]:
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 2.6 if kind in ["fire", "ball_lightning"] else 1.5
		l.omni_range = 7.5 if kind in ["fire", "ball_lightning"] else 5.0
		add_child(l)


func _process(delta: float) -> void:
	life -= delta
	if orbit:
		_process_orbit(delta)
		return
	var steps: int = maxi(1, ceili(speed * delta / 0.45))
	var sd: float = delta / float(steps)
	for _s in steps:
		position += dir * speed * sd
		if game.dungeon.is_wall_pos(position):
			_impact(null)
			return
		if friendly:
			for e in game.enemies:
				if e.dead or hit_list.has(e):
					continue
				if _dist_xz(position, e.position) < e.radius + hit_r:
					hit_list.append(e)
					_impact(e)
					if is_queued_for_deletion():
						return
		else:
			for m in game.minions:
				if is_instance_valid(m) and not m.dead and _dist_xz(position, m.position) < m.radius + hit_r:
					m.take_damage(dmg, position - dir)
					_impact(null)
					return
			var p = game.player
			if p != null and not p.dead and _dist_xz(position, p.position) < p.radius + hit_r:
				if not p.is_untouchable():
					p.take_damage(dmg, position - dir)
					_impact(null)
					return
	trail_t -= delta
	if trail_t <= 0.0:
		trail_t = 0.045
		if kind == "boulder":
			game.vfx.dust(Vector3(position.x, 0.0, position.z), 1)
		else:
			game.vfx.burst(Vector3(position.x, position.y - 0.8, position.z), color, 1, 1.2, 0.55, 0.22)
	if kind == "boulder" or kind == "bone" or kind == "dagger":
		mesh_node.rotation.x += delta * 12.0
	if life <= 0.0:
		_impact(null)


func _dist_xz(a: Vector3, b: Vector3) -> float:
	var dx: float = a.x - b.x
	var dz: float = a.z - b.z
	return sqrt(dx * dx + dz * dz)


func _process_orbit(delta: float) -> void:
	var p = game.player
	if p == null or p.dead or life <= 0.0:
		queue_free()
		return
	orbit_angle += orbit_spd * delta
	position = Vector3(p.position.x + cos(orbit_angle) * orbit_r, 1.15 + sin(orbit_angle * 2.0) * 0.16, p.position.z + sin(orbit_angle) * orbit_r)
	for k in orbit_cds.keys():
		orbit_cds[k] -= delta
		if orbit_cds[k] <= 0.0:
			orbit_cds.erase(k)
	var zap_r: float = hit_r + (1.6 if kind == "ball_lightning" else 1.2)
	for e in game.enemies:
		if e.dead:
			continue
		var eid: int = e.get_instance_id()
		if orbit_cds.has(eid):
			continue
		if _dist_xz(position, e.position) < e.radius + zap_r:
			orbit_cds[eid] = 0.32 if kind == "ball_lightning" else 0.4
			var r: Array = p.roll(dmg)
			game.hit_enemy(e, r[0], r[1], position, 2.0)
			if kind == "ball_lightning":
				game.vfx.bolt(position, e.position + Vector3(0, 1.0, 0), color, 0.14)
			elif poison_dps > 0.0 and not e.is_prop:
				e.apply_dot("poison", poison_dps * p.dmg_mult(), 3.5)


func _impact(target) -> void:
	if friendly:
		if target != null:
			if explode > 0.0:
				_explode(target)
				queue_free()
				return
			game.hit_enemy(target, dmg, crit, position - dir, kb_force)
			if slow > 0.0 and not target.is_prop:
				target.apply_slow(slow, 2.5)
			if burn_dps > 0.0 and not target.is_prop:
				target.apply_dot("burn", burn_dps, 3.0)
			if poison_dps > 0.0 and not target.is_prop:
				target.apply_dot("poison", poison_dps, 3.5)
			if lifesteal > 0.0 and not target.is_prop and game.player != null:
				game.player.hp = minf(game.player.max_hp, game.player.hp + game.player.max_hp * lifesteal)
			game.vfx.burst(position, color, 5, 4.5, 0.7, 0.3)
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
				game.vfx.burst(position, color, 4, 3.8, 0.6, 0.25)
			queue_free()
	else:
		game.vfx.burst(position, color, 6, 4.0, 0.7, 0.32)
		queue_free()


func _do_shatter() -> void:
	shatter = false
	game.vfx.ring(position, 0.3, 2.4, 0.25, color)
	for i in 5:
		var a: float = atan2(-dir.x, -dir.z) + (i - 2) * 0.42
		var d := Vector3(sin(a), 0.0, cos(a))
		game.spawn_proj({
			"pos": position + d * 0.4, "dir": d, "speed": 22.0, "dmg": dmg * 0.55, "crit": crit,
			"friendly": true, "radius": 0.25, "color": color, "kind": "bone", "life": 0.45,
		})


func _explode(primary) -> void:
	game.sfx.play("boom", -4.0, 1.2)
	game.vfx.ring(position, 0.4, explode, 0.38, Color(1.0, 0.6, 0.18))
	game.vfx.burst(position, Color(1.0, 0.55, 0.15), 18, 9.0, 1.2, 0.55)
	game.vfx.add_scorch(position, explode * 0.75, Color(1.0, 0.42, 0.12))
	game.shake(0.35)
	for e in game.enemies_in_radius(position, explode):
		var mult: float = 1.0 if e == primary else 0.75
		game.hit_enemy(e, dmg * mult, crit, position, 7.5)
		if not e.is_prop and burn_dps > 0.0:
			e.apply_dot("burn", burn_dps, 3.5)
