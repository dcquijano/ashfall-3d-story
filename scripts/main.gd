extends Node2D
## Game controller: owns the world, spawns things, routes combat events.

var state: String = "title" # title | build_select | playing | transition | dead
var selected_cls: String = "sorcerer"
var world: Node2D
var cm: CanvasModulate
var dungeon: Dungeon
var decals: Decals
var entities: Node2D
var fx_layer: CanvasLayer
var fx: Fx
var camera: Camera2D
var ui_layer: CanvasLayer
var atmo_layer: CanvasLayer
var atmo: Atmosphere
var hud: Hud
var inv: InventoryUI
var sfx: Sfx
var player: Player = null
var enemies: Array = []
var minions: Array = []
var floor_n: int = 1
var area_level: int = 1
var kills: int = 0
var shake_amt: float = 0.0
var boss: Enemy = null
var portal: Portal = null
var last_target: Enemy = null
var last_target_t: float = 0.0
var fade: float = 1.0
var fade_target: float = 0.0
var pending_floor: bool = false
var minimap_t: float = 0.0
var title_t: float = 0.0
var title_room: int = 0
var _guard: bool = false
var hitstop_t: float = 0.0


func _ready() -> void:
	randomize()
	Art.ensure_loaded()
	process_mode = Node.PROCESS_MODE_ALWAYS
	sfx = Sfx.new()
	add_child(sfx)
	world = Node2D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	cm = CanvasModulate.new()
	world.add_child(cm)
	dungeon = Dungeon.new()
	world.add_child(dungeon)
	decals = Decals.new()
	world.add_child(decals)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	world.add_child(entities)
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 2
	fx_layer.follow_viewport_enabled = true
	world.add_child(fx_layer)
	fx = Fx.new()
	fx.game = self
	fx_layer.add_child(fx)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.22, 1.22)
	world.add_child(camera)
	camera.make_current()
	atmo_layer = CanvasLayer.new()
	atmo_layer.layer = 5
	add_child(atmo_layer)
	atmo = Atmosphere.new()
	atmo.game = self
	atmo_layer.add_child(atmo)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	hud = Hud.new()
	hud.game = self
	ui_layer.add_child(hud)
	inv = InventoryUI.new()
	inv.game = self
	ui_layer.add_child(inv)
	_start_title()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--autotest"):
		var idx: int = args.find("--autotest")
		var cls_arg: String = args[idx + 1] if args.size() > idx + 1 else "druid"
		var b_arg: int = int(args[idx + 2]) if args.size() > idx + 2 and args[idx + 2].is_valid_int() else 0
		_autotest(cls_arg, b_arg)


# ------------------------------------------------------------------ flow
func _start_title() -> void:
	get_tree().paused = false
	inv.visible = false
	for e in enemies.duplicate():
		e.queue_free()
	enemies.clear()
	for m in minions.duplicate():
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	for c in entities.get_children():
		c.queue_free()
	player = null
	boss = null
	portal = null
	last_target = null
	decals.clear_all()
	state = "title"
	floor_n = 1
	area_level = 1
	dungeon.generate(1)
	cm.color = dungeon.theme["ambient"]
	title_room = 0
	camera.position = dungeon.room_center_px(0)
	fade = 1.0
	fade_target = 0.0


func select_class(cls_id: String) -> void:
	selected_cls = cls_id
	state = "build_select"
	sfx.play("click")


func start_game(cls_id: String, build_idx: int = 0) -> void:
	if player != null:
		player.queue_free()
	for m in minions.duplicate():
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	player = Player.new()
	player.setup(self, cls_id, build_idx)
	entities.add_child(player)
	kills = 0
	floor_n = 1
	state = "playing"
	hud.help_t = 40.0
	build_floor()
	sfx.play("click")


func build_floor() -> void:
	for e in enemies.duplicate():
		e.queue_free()
	enemies.clear()
	var keep_minions: Array = []
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			keep_minions.append(m)
	for c in entities.get_children():
		if c != player and not keep_minions.has(c):
			c.queue_free()
	minions = keep_minions
	decals.clear_all()
	portal = null
	boss = null
	last_target = null
	area_level = 1 + (floor_n - 1) * 2
	dungeon.generate(floor_n)
	cm.color = dungeon.theme["ambient"]
	player.position = dungeon.room_center_px(dungeon.start_room)
	player.path = PackedVector2Array()
	player.target = null
	player.lmb = false
	for m in minions:
		m.position = dungeon.ray_clip(player.position, player.position + Vector2.from_angle(randf() * TAU) * 56.0, m.radius)
		m.heal_full()
	camera.position = player.position
	_populate()
	hud.show_banner("Floor %d  -  %s" % [floor_n, dungeon.theme["name"]], "%s (%s [%s-TIER])" % [player.cls["name"], player.build["name"], player.build["tier"]])
	dungeon.reveal(player.position, 7)
	dungeon.flush_minimap()


func _pick_kind() -> String:
	var total: float = 0.0
	for row in Data.SPAWN_TABLE:
		if row[1] <= floor_n:
			total += row[2]
	var r: float = randf() * total
	for row in Data.SPAWN_TABLE:
		if row[1] <= floor_n:
			r -= row[2]
			if r <= 0.0:
				return row[0]
	return "skeleton"


func _populate() -> void:
	for i in dungeon.rooms.size():
		if i == dungeon.start_room:
			continue
		if i == dungeon.boss_room:
			boss = spawn_enemy("boss", dungeon.room_center_px(i), false)
			for k in 3:
				spawn_enemy("barrel", dungeon.random_pos_in_room(i, 1, 16.0), false)
			continue
		var n: int = randi_range(3, 5) + int(floor_n / 2.0)
		for k in n:
			spawn_enemy(_pick_kind(), dungeon.random_pos_in_room(i, 1, 20.0), false)
		if randf() < 0.45 + 0.05 * floor_n:
			var kind: String = _pick_kind()
			var base: Vector2 = dungeon.random_pos_in_room(i, 2, 24.0)
			spawn_enemy(kind, base, true)
			for k in randi_range(2, 3):
				spawn_enemy(kind, dungeon.ray_clip(base, base + Vector2.from_angle(randf() * TAU) * 90.0, 16.0), false)
		for k in randi_range(0, 3):
			spawn_enemy("barrel", dungeon.random_pos_in_room(i, 1, 16.0), false)
		if randf() < 0.4:
			spawn_enemy("chest", dungeon.random_pos_in_room(i, 1, 20.0), false)


func spawn_enemy(kind: String, pos: Vector2, elite: bool, minion_flag: bool = false) -> Enemy:
	var e := Enemy.new()
	e.setup(self, kind, area_level, elite)
	e.position = pos
	e.minion = minion_flag
	if minion_flag:
		e.aggro = true
	entities.add_child(e)
	enemies.append(e)
	return e


func spawn_minion(kind: String, pos: Vector2) -> Minion:
	var m := Minion.new()
	m.setup(self, kind)
	m.position = pos
	entities.add_child(m)
	minions.append(m)
	fx.ring(pos, 6.0, 36.0, 0.3, Data.MINIONS[kind]["color"], 3.0)
	fx.burst(pos, Data.MINIONS[kind]["color"], 10, 120.0, 3.0, 0.45)
	return m


func count_player_minions(kind: String = "") -> int:
	var n: int = 0
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			if kind == "" or m.kind == kind:
				n += 1
	return n


func add_corpse(pos: Vector2) -> void:
	if player != null and player.cls_id == "necromancer":
		decals.add_corpse(pos)


func spawn_proj(o: Dictionary) -> void:
	var pr := Projectile.new()
	pr.setup(self, o)
	entities.add_child(pr)


func spawn_hazard(pos: Vector2, radius: float, delay: float, dmg: float, color: Color, is_line: bool = false, line_to: Vector2 = Vector2.ZERO, width: float = 60.0) -> void:
	var h := Hazard.new()
	h.game = self
	h.position = pos
	h.radius = radius
	h.delay = delay
	h.dmg = dmg
	h.color = color
	if is_line:
		h.kind = "line"
		h.line_to = line_to
		h.width = width
		h.silent = dmg <= 0.0
	decals.add_child(h)


func next_floor() -> void:
	if state != "playing":
		return
	state = "transition"
	pending_floor = true
	fade_target = 1.0
	sfx.play("portal")


func on_player_died() -> void:
	state = "dead"
	hud.hurt = 0.0


func respawn() -> void:
	player.gold = int(player.gold * 0.9)
	player.revive(dungeon.room_center_px(dungeon.start_room))
	camera.position = player.position
	state = "playing"
	hud.show_banner("You rise again", "Floor %d" % floor_n)
	sfx.play("levelup", -6.0)


func ui_hover() -> bool:
	return get_viewport().gui_get_hovered_control() != null


# ------------------------------------------------------------------ combat helpers
func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)


func hitstop(dur: float) -> void:
	hitstop_t = maxf(hitstop_t, dur)


func enemy_near(pos: Vector2, r: float) -> Enemy:
	var best: Enemy = null
	var bd: float = r
	for e in enemies:
		var en: Enemy = e
		if en.dead:
			continue
		var d: float = en.position.distance_to(pos) - en.radius
		if d < bd:
			bd = d
			best = en
	return best


func enemies_in_radius(pos: Vector2, r: float) -> Array:
	var out: Array = []
	for e in enemies:
		var en: Enemy = e
		if not en.dead and en.position.distance_to(pos) < r + en.radius:
			out.append(en)
	return out


func count_minions() -> int:
	var n: int = 0
	for e in enemies:
		var en: Enemy = e
		if en.minion and not en.dead:
			n += 1
	return n


func player_burn_fx(en: Enemy) -> void:
	fx.burst(en.position, Color(1.0, 0.6, 0.2), 5, 100.0, 3.0, 0.4)


func hit_enemy(e: Enemy, dmg: float, crit: bool, from: Vector2, kb: float) -> void:
	if e.dead:
		return
	var epos: Vector2 = e.position
	e.take_damage(dmg, crit, from, kb)
	if e.is_prop or _guard:
		return
	_guard = true
	if player.has_aspect("vampiric"):
		player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.015)
	if player.has_aspect("explosive"):
		fx.ring(epos, 8.0, 85.0, 0.25, Color(1.0, 0.6, 0.2), 4.0)
		for o in enemies_in_radius(epos, 85.0):
			var oe: Enemy = o
			if oe != e:
				hit_enemy(oe, dmg * 0.4, false, epos, 120.0)
	if player.has_aspect("lightning") and randf() < 0.25:
		var prev: Vector2 = epos
		var cands: Array = enemies_in_radius(epos, 230.0)
		cands.sort_custom(func(a, b): return a.position.distance_squared_to(epos) < b.position.distance_squared_to(epos))
		var n: int = 0
		for o in cands:
			var oe: Enemy = o
			if oe == e or oe.dead or oe.is_prop:
				continue
			fx.bolt(prev, oe.position, Color(0.6, 0.8, 1.0))
			hit_enemy(oe, dmg * 0.6, false, prev, 80.0)
			prev = oe.position
			n += 1
			if n >= 3:
				break
		sfx.play("nova", -10.0, 1.8)
	_guard = false


func on_enemy_killed(e: Enemy) -> void:
	if last_target == e:
		last_target = null
	if player != null and player.target == e:
		player.target = null
	if boss == e:
		boss = null
	if not e.is_prop and player != null:
		kills += 1
		player.add_xp(e.xp_value)
		var lk: float = float(player.stats["lifekill"]) + player._b("lifekill")
		if lk > 0.0:
			player.hp = minf(player.max_hp, player.hp + lk)
		if player.has_aspect("mortacrux") and not _guard and randf() < 0.25:
			_guard = true
			fx.ring(e.position, 10.0, 130.0, 0.35, Color(0.6, 0.25, 0.95), 5.0)
			for o in enemies_in_radius(e.position, 130.0):
				if not o.is_prop:
					var r: Array = player.roll(1.2)
					hit_enemy(o, r[0], r[1], e.position, 120.0)
			_guard = false
	_drop_loot(e)
	if e.is_boss:
		hud.show_banner("%s has fallen" % e.display_name, "A portal to the depths opens")
		shake(10.0)
		sfx.play("boom")
		portal = Portal.new()
		portal.game = self
		portal.position = e.position
		entities.add_child(portal)


func _drop_loot(e: Enemy) -> void:
	var pos: Vector2 = e.position
	var al: int = area_level
	if e.is_prop:
		if e.kind == "chest":
			_spawn_item(pos, Items.generate(al, 0.7))
			if randf() < 0.5:
				_spawn_item(pos, Items.generate(al, 0.4))
			for i in 4:
				_spawn_gold(pos, randi_range(3, 7) * al)
			if randf() < 0.4:
				_spawn_potion(pos)
		else:
			if randf() < 0.5:
				_spawn_gold(pos, randi_range(1, 4) * al)
			if randf() < 0.08:
				_spawn_potion(pos)
			if randf() < 0.04:
				_spawn_item(pos, Items.generate(al, 0.0))
		return
	if e.minion:
		if randf() < 0.25:
			_spawn_gold(pos, randi_range(1, 3) * al)
		return
	if e.is_boss:
		for i in 8:
			_spawn_gold(pos, randi_range(8, 16) * al)
		for i in 2:
			_spawn_potion(pos)
		_spawn_item(pos, Items.generate(al, 1.5, 3 if randf() < 0.5 else 2))
		_spawn_item(pos, Items.generate(al, 1.5, 2))
		_spawn_item(pos, Items.generate(al, 1.5))
		return
	if e.is_elite:
		for i in 3:
			_spawn_gold(pos, randi_range(3, 7) * al)
		_spawn_item(pos, Items.generate(al, 1.0, -1 if randf() < 0.5 else 1))
		if randf() < 0.4:
			_spawn_item(pos, Items.generate(al, 1.0))
		if randf() < 0.3:
			_spawn_potion(pos)
		return
	if randf() < 0.6:
		_spawn_gold(pos, randi_range(1, 5) * al)
	if randf() < 0.13:
		_spawn_item(pos, Items.generate(al, 0.0))
	if randf() < 0.07:
		_spawn_potion(pos)


func _spawn_item(pos: Vector2, item: Dictionary) -> void:
	var p := Pickup.new()
	p.game = self
	p.type = "item"
	p.item = item
	p.position = pos
	entities.add_child(p)
	if int(item["rarity"]) == 3:
		fx.ring(pos, 10.0, 90.0, 0.8, Color(1.0, 0.5, 0.1), 5.0)


func _spawn_gold(pos: Vector2, amount: int) -> void:
	var p := Pickup.new()
	p.game = self
	p.type = "gold"
	p.amount = maxi(1, amount)
	p.position = pos
	entities.add_child(p)


func _spawn_potion(pos: Vector2) -> void:
	var p := Pickup.new()
	p.game = self
	p.type = "potion"
	p.position = pos
	entities.add_child(p)


# ------------------------------------------------------------------ loop / input
func _process(delta: float) -> void:
	if hitstop_t > 0.0:
		var real_dt: float = delta / maxf(Engine.time_scale, 0.01)
		hitstop_t -= real_dt
		Engine.time_scale = 0.08 if hitstop_t > 0.0 else 1.0
	elif Engine.time_scale < 0.99:
		Engine.time_scale = 1.0
	last_target_t -= delta
	fade = move_toward(fade, fade_target, delta * 2.2)
	if pending_floor and fade >= 1.0:
		pending_floor = false
		floor_n += 1
		build_floor()
		fade_target = 0.0
		state = "playing"
	shake_amt = move_toward(shake_amt, 0.0, delta * 28.0)
	if state == "title" or state == "build_select":
		title_t += delta
		if title_t > 7.0:
			title_t = 0.0
			title_room = (title_room + 1) % dungeon.rooms.size()
		camera.position = camera.position.lerp(dungeon.room_center_px(title_room), 1.0 - exp(-0.8 * delta))
	elif player != null:
		camera.position = camera.position.lerp(player.position + Vector2(0, -8), 1.0 - exp(-9.0 * delta))
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amt
	minimap_t -= delta
	if minimap_t <= 0.0:
		minimap_t = 0.1
		dungeon.flush_minimap()


func _unhandled_input(event: InputEvent) -> void:
	if state == "title":
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in Data.CLASS_ORDER.size():
				if hud.class_card_rect(i).has_point(event.position):
					select_class(Data.CLASS_ORDER[i])
					return
		elif event is InputEventKey and event.pressed and not event.echo:
			var idx: int = event.keycode - KEY_1
			if idx >= 0 and idx < Data.CLASS_ORDER.size():
				select_class(Data.CLASS_ORDER[idx])
				return
	elif state == "build_select":
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				state = "title"
				sfx.play("click")
				return
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if hud.back_button_rect().has_point(event.position):
					state = "title"
					sfx.play("click")
					return
				for i in 2:
					if hud.build_card_rect(i).has_point(event.position):
						start_game(selected_cls, i)
						return
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_1:
				start_game(selected_cls, 0)
				return
			elif event.keycode == KEY_2:
				start_game(selected_cls, 1)
				return
			elif event.keycode == KEY_ESCAPE or event.keycode == KEY_BACKSPACE:
				state = "title"
				sfx.play("click")
				return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_M:
				sfx.toggle_mute()
			KEY_F11:
				var fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if state == "playing":
			if get_tree().paused:
				if event.keycode == KEY_C:
					_start_title()
					return
				elif event.keycode == KEY_T and player != null:
					player.swap_build()
					return
			match event.keycode:
				KEY_I, KEY_B:
					inv.toggle()
				KEY_ESCAPE, KEY_P:
					if inv.visible and event.keycode == KEY_ESCAPE:
						inv.toggle()
					else:
						get_tree().paused = not get_tree().paused
		elif state == "dead":
			if event.keycode == KEY_R or event.keycode == KEY_ENTER:
				respawn()
			elif event.keycode == KEY_C:
				_start_title()


# ------------------------------------------------------------------ automated smoke test
func _autotest(cls_id: String, b_idx: int) -> void:
	await get_tree().create_timer(0.4).timeout
	var shots: String = ProjectSettings.globalize_path("res://").path_join("shots")
	DirAccess.make_dir_recursive_absolute(shots)
	_shot(shots.path_join("title.png"))
	select_class(cls_id)
	await get_tree().create_timer(0.3).timeout
	_shot(shots.path_join("build_%s.png" % cls_id))
	start_game(cls_id, b_idx)
	await get_tree().create_timer(0.25).timeout
	# move near an enemy room and test all skills + build swap
	var target_e: Enemy = null
	for e in enemies:
		if not e.is_prop and not e.is_boss and not e.dead:
			target_e = e
			break
	if target_e != null:
		player.position = dungeon.ray_clip(target_e.position, target_e.position + Vector2(-110, 0), 14.0)
	for i in 5:
		player.add_item(Items.generate(3, 1.2))
	player.add_item(Items.generate(3, 0.0, 3))
	player.equip_from_bag(0)
	var t: float = 0.0
	var swapped: bool = false
	var inv_shot: bool = false
	var step: int = 0
	while t < 12.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		if state != "playing":
			continue
		player.hp = player.max_hp * 0.78
		player.res = player.max_res * 0.85
		if t > 7.0 and not swapped:
			swapped = true
			player.swap_build()
		if t > 10.5 and not inv_shot:
			inv_shot = true
			inv.toggle()
			await get_tree().create_timer(0.25).timeout
			_shot(shots.path_join("inv_%s.png" % cls_id))
			inv.toggle()
		var best: Enemy = null
		var bd: float = 1.0e9
		for e in enemies:
			if e.is_prop or e.dead:
				continue
			var d: float = e.position.distance_to(player.position)
			if d < bd:
				bd = d
				best = e
		if best != null:
			player.target = best
			player._use(1, best.position)
			player._use(2, best.position)
			player._use(3, best.position)
		if int(t * 10) % 35 == 0:
			step += 1
			_shot(shots.path_join("play_%s_%02d.png" % [cls_id, step]))
	print("AUTOTEST DONE cls=%s build=%s kills=%d level=%d minions=%d enemies_left=%d" % [cls_id, player.build["name"], kills, player.level, minions.size(), enemies.size()])
	get_tree().quit()


func _shot(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img != null:
		img.save_png(path)
