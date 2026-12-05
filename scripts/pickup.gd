class_name Pickup
extends Node2D
## Loot on the ground: gold, potions and items. Auto-collected when the player walks close.

var game
var type: String = "gold" # gold | potion | item
var item: Dictionary = {}
var amount: int = 0
var t: float = 0.0
var z_h: float = 0.0
var vz: float = 260.0
var vel: Vector2 = Vector2.ZERO
var light: PointLight2D
var font: Font
var full_msg_t: float = 0.0


func _ready() -> void:
	font = ThemeDB.fallback_font
	vel = Vector2.from_angle(randf() * TAU) * randf_range(70.0, 190.0)
	if type == "item" and int(item["rarity"]) >= 2:
		var c: Color = Items.RARITY_COLORS[item["rarity"]]
		light = Data.make_light(c, 150.0, 0.8)
		add_child(light)
	elif type == "gold":
		light = Data.make_light(Color(1, 0.85, 0.3), 70.0, 0.4)
		add_child(light)


func _process(delta: float) -> void:
	t += delta
	full_msg_t -= delta
	if vz != 0.0 or z_h > 0.0:
		z_h += vz * delta
		vz -= 900.0 * delta
		if z_h <= 0.0:
			z_h = 0.0
			vz = 0.0
		var np: Vector2 = game.dungeon.move_entity(position, vel * delta, 8.0)
		position = np
		vel *= maxf(0.0, 1.0 - 4.0 * delta)
	var p: Player = game.player
	if p == null or p.dead:
		queue_redraw()
		return
	var d: float = position.distance_to(p.position)
	if type != "item" and d < 150.0 and t > 0.4:
		position = position.move_toward(p.position, (260.0 + (150.0 - d) * 4.0) * delta)
		d = position.distance_to(p.position)
	var reach: float = 24.0 if type != "item" else 40.0
	if d < reach and t > 0.45:
		_collect(p)
	queue_redraw()


func _collect(p: Player) -> void:
	match type:
		"gold":
			p.gold += amount
			game.sfx.play("coin", -6.0)
			game.fx.text(position + Vector2(0, -20), "+%d gold" % amount, Color(1, 0.88, 0.3), 15)
			queue_free()
		"potion":
			p.potions = mini(p.potions + 1, 9)
			game.sfx.play("pickup", -4.0)
			game.fx.text(position + Vector2(0, -20), "+1 Potion", Color(1, 0.4, 0.4), 16)
			queue_free()
		"item":
			if int(item["rarity"]) == 0:
				var v: int = Items.value(item)
				p.gold += v
				game.sfx.play("coin", -6.0)
				game.fx.text(position + Vector2(0, -20), "+%d gold (salvaged)" % v, Color(0.8, 0.8, 0.8), 14)
				queue_free()
			elif p.add_item(item):
				game.sfx.play("pickup")
				var c: Color = Items.RARITY_COLORS[item["rarity"]]
				game.hud.log_msg("Picked up: %s" % item["name"], c)
				queue_free()
			elif full_msg_t <= 0.0:
				full_msg_t = 2.0
				game.hud.log_msg("Your bag is full! (I to open inventory)", Color(1, 0.4, 0.4))


func _draw() -> void:
	var bob: float = sin(t * 4.0) * 2.0
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.48))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var o: Vector2 = Vector2(0, -z_h - 6.0 + bob)
	var f_lbl: Font = Art.font_bold if Art.font_bold != null else font
	match type:
		"gold":
			draw_circle(o, 6.0, Color(0.95, 0.75, 0.18))
			draw_circle(o, 3.2, Color(1.0, 0.92, 0.48))
			draw_circle(o + Vector2(7, 3), 4.5, Color(0.92, 0.72, 0.16))
			draw_circle(o + Vector2(7, 3), 2.4, Color(1.0, 0.9, 0.45))
		"potion":
			var ptex: Texture2D = Art.ui_icons.get("potion", null)
			if ptex != null:
				draw_texture_rect(ptex, Rect2(o + Vector2(-11, -13), Vector2(22, 22)), false)
			else:
				draw_circle(o + Vector2(0, 2), 8.0, Color(0.8, 0.1, 0.12))
		"item":
			var r: int = item["rarity"]
			var c: Color = Items.RARITY_COLORS[r]
			if r >= 2:
				var h: float = 125.0 if r == 3 else 78.0
				for i in 7:
					draw_line(Vector2(0, -z_h), Vector2(0, -z_h - h + i * 5), Color(c.r, c.g, c.b, 0.06 + 0.025 * i), 18 - i * 2)
			var ir := Rect2(o + Vector2(-11, -11), Vector2(22, 22))
			draw_rect(ir, Color(0.05, 0.04, 0.06, 0.95))
			var gtex: Texture2D = Art.gear_icons.get(item["slot"], null)
			if gtex != null:
				draw_texture_rect(gtex, ir.grow(-2.0), false)
			draw_rect(ir, c, false, 1.8)
			if r >= 1:
				var nm: String = item["name"]
				var tw: float = f_lbl.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
				var pr := Rect2(o.x - tw * 0.5, o.y - 32.0, tw, 18.0)
				draw_rect(pr, Color(0.03, 0.025, 0.04, 0.86))
				draw_rect(pr, Color(c.r, c.g, c.b, 0.72), false, 1.2)
				draw_string(f_lbl, Vector2(pr.position.x, pr.position.y + 13), nm, HORIZONTAL_ALIGNMENT_CENTER, tw, 13, c)
