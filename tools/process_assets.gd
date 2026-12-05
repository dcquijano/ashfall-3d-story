extends SceneTree
## Headless asset processor: slices generated sheets, chroma-keys magenta sprites,
## makes floor/wall textures seamless, and computes Sobel normal maps for dynamic 2D lighting.

const ARTIFACT_DIR: String = "C:/Users/Dendo.KAZ/.gemini/antigravity/brain/4f34f864-383c-4705-bc9d-ea51c634936b"
const OUT: String = "c:/Users/Dendo.KAZ/Desktop/New folder/ashfall/assets"


func _init() -> void:
	print("Processing generated assets...")
	_proc_tile("floor_crypt", "textures/floor_crypt", 512, 3.0)
	_proc_tile("floor_catacombs", "textures/floor_catacombs", 512, 3.0)
	_proc_tile("floor_hell", "textures/floor_hell", 512, 3.2)
	_proc_tile("wall_stone", "textures/wall_stone", 512, 3.6)

	var tbg := _load_prefix("title_bg")
	if tbg != null:
		tbg.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		tbg.save_png(OUT + "/textures/title_bg.png")

	_slice_grid("portraits_a", 2, 2, 0.03, 256, [
		"portraits/sorcerer", "portraits/rogue", "portraits/druid", "portraits/warlock",
	])
	_slice_grid("portraits_b", 2, 2, 0.03, 256, [
		"portraits/paladin", "portraits/spiritborn", "portraits/necromancer", "portraits/barbarian",
	])
	_slice_grid("icons_skills", 4, 4, 0.035, 128, [
		"icons/sk_lightning_orb", "icons/sk_fireball", "icons/sk_frost_nova", "icons/sk_teleport",
		"icons/sk_daggers", "icons/sk_arrows", "icons/sk_bear_claw", "icons/sk_boulder",
		"icons/sk_storm", "icons/sk_abyss_claw", "icons/sk_apocalypse", "icons/sk_demon_summon",
		"icons/sk_shield", "icons/sk_holy_lance", "icons/sk_feathers", "icons/sk_scythe_blood",
	])
	_slice_grid("icons_gear", 3, 3, 0.035, 128, [
		"icons/gear_weapon", "icons/gear_helm", "icons/gear_chest",
		"icons/gear_boots", "icons/gear_ring", "icons/gear_amulet",
		"icons/ui_potion", "icons/ui_dodge", "icons/sk_axe",
	])

	_slice_sprites("sprites_enemies", [
		["sprites/enemy_skeleton", 160], ["sprites/enemy_ghoul", 160],
		["sprites/enemy_brute", 192], ["sprites/enemy_cultist", 160],
	])
	_slice_sprites("sprites_boss_props", [
		["sprites/enemy_boss", 240], ["sprites/prop_barrel", 128],
		["sprites/prop_chest", 144], ["sprites/prop_brazier", 144],
	])
	_slice_sprites("sprites_heroes_a", [
		["sprites/hero_sorcerer", 168], ["sprites/hero_rogue", 168],
		["sprites/hero_druid", 168], ["sprites/hero_warlock", 168],
	])
	_slice_sprites("sprites_heroes_b", [
		["sprites/hero_paladin", 168], ["sprites/hero_spiritborn", 168],
		["sprites/hero_necromancer", 168], ["sprites/hero_barbarian", 168],
	])
	print("ALL ASSETS PROCESSED OK")
	quit()


func _find_prefix(prefix: String) -> String:
	var dir := DirAccess.open(ARTIFACT_DIR)
	if dir == null:
		return ""
	var best: String = ""
	dir.list_dir_begin()
	var fn: String = dir.get_next()
	while fn != "":
		if not dir.current_is_dir() and fn.begins_with(prefix) and (fn.ends_with(".jpg") or fn.ends_with(".png")):
			if fn > best:
				best = fn
		fn = dir.get_next()
	dir.list_dir_end()
	return (ARTIFACT_DIR + "/" + best) if best != "" else ""


func _load_prefix(prefix: String) -> Image:
	var p: String = _find_prefix(prefix)
	if p == "":
		push_error("Missing generated asset for prefix: " + prefix)
		return null
	var img := Image.load_from_file(p)
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _proc_tile(prefix: String, out_rel: String, sz: int, strength: float) -> void:
	var img := _load_prefix(prefix)
	if img == null:
		return
	img.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
	# gentle seamless wrap blend on outer 10% border
	var seamless := _make_seamless(img, int(sz * 0.1))
	seamless.save_png(OUT + "/" + out_rel + ".png")
	var norm := _make_normal_map(seamless, strength)
	norm.save_png(OUT + "/" + out_rel + "_n.png")


func _make_seamless(src: Image, band: int) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var out := src.duplicate() as Image
	# Blend horizontal wrap
	for y in h:
		for dx in band:
			var t: float = float(dx) / float(band)
			var k: float = 0.5 * (1.0 - t)
			var c_l: Color = src.get_pixel(dx, y)
			var c_r: Color = src.get_pixel(w - 1 - dx, y)
			out.set_pixel(dx, y, c_l.lerp(c_r, k))
			out.set_pixel(w - 1 - dx, y, c_r.lerp(c_l, k))
	var tmp := out.duplicate() as Image
	# Blend vertical wrap
	for x in w:
		for dy in band:
			var t: float = float(dy) / float(band)
			var k: float = 0.5 * (1.0 - t)
			var c_t: Color = tmp.get_pixel(x, dy)
			var c_b: Color = tmp.get_pixel(x, h - 1 - dy)
			out.set_pixel(x, dy, c_t.lerp(c_b, k))
			out.set_pixel(x, h - 1 - dy, c_b.lerp(c_t, k))
	return out


func _make_normal_map(src: Image, strength: float) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var lum := PackedFloat32Array()
	lum.resize(w * h)
	for y in h:
		for x in w:
			var c: Color = src.get_pixel(x, y)
			lum[y * w + x] = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var ym: int = (y - 1 + h) % h
		var yp: int = (y + 1) % h
		for x in w:
			var xm: int = (x - 1 + w) % w
			var xp: int = (x + 1) % w
			var tl: float = lum[ym * w + xm]
			var t: float = lum[ym * w + x]
			var tr: float = lum[ym * w + xp]
			var l: float = lum[y * w + xm]
			var r: float = lum[y * w + xp]
			var bl: float = lum[yp * w + xm]
			var b: float = lum[yp * w + x]
			var br: float = lum[yp * w + xp]
			var gx: float = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl)
			var gy: float = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr)
			var n := Vector3(-gx * strength, -gy * strength, 1.0).normalized()
			out.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	return out


func _slice_grid(prefix: String, cols: int, rows: int, inset: float, out_sz: int, names: Array) -> void:
	var img := _load_prefix(prefix)
	if img == null:
		return
	var cw: float = float(img.get_width()) / float(cols)
	var ch: float = float(img.get_height()) / float(rows)
	var pad_x: int = int(cw * inset)
	var pad_y: int = int(ch * inset)
	var idx: int = 0
	for r in rows:
		for c in cols:
			if idx >= names.size():
				return
			var rect := Rect2i(int(c * cw) + pad_x, int(r * ch) + pad_y, int(cw) - pad_x * 2, int(ch) - pad_y * 2)
			var sub := img.get_region(rect)
			sub.resize(out_sz, out_sz, Image.INTERPOLATE_LANCZOS)
			sub.save_png(OUT + "/" + names[idx] + ".png")
			idx += 1


func _slice_sprites(prefix: String, specs: Array) -> void:
	var img := _load_prefix(prefix)
	if img == null:
		return
	var cw: int = img.get_width() / 2
	var ch: int = img.get_height() / 2
	var idx: int = 0
	for r in 2:
		for c in 2:
			if idx >= specs.size():
				return
			var pad: int = int(cw * 0.025)
			var sub := img.get_region(Rect2i(c * cw + pad, r * ch + pad, cw - pad * 2, ch - pad * 2))
			var cleaned := _chroma_key_magenta(sub, int(specs[idx][1]))
			cleaned.save_png(OUT + "/" + String(specs[idx][0]) + ".png")
			idx += 1


func _is_magenta_bg(c: Color) -> bool:
	var rb_min: float = minf(c.r, c.b)
	var excess: float = rb_min - c.g
	# Bright magenta or pinkish-magenta background (tolerant of JPEG compression)
	return excess > 0.14 and c.r > 0.42 and c.b > 0.42 and absf(c.r - c.b) < 0.28


func _chroma_key_magenta(src: Image, target_sz: int) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var img := src.duplicate() as Image
	var visited := PackedByteArray()
	visited.resize(w * h)
	visited.fill(0)
	var queue := PackedInt32Array()
	# Seed flood-fill from all border pixels
	for x in w:
		for y in [0, h - 1]:
			var i: int = y * w + x
			if visited[i] == 0 and _is_magenta_bg(img.get_pixel(x, y)):
				visited[i] = 1
				queue.append(i)
	for y in h:
		for x in [0, w - 1]:
			var i: int = y * w + x
			if visited[i] == 0 and _is_magenta_bg(img.get_pixel(x, y)):
				visited[i] = 1
				queue.append(i)
	var head: int = 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var cx: int = cur % w
		var cy: int = cur / w
		img.set_pixel(cx, cy, Color(0, 0, 0, 0))
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cx + d.x
			var ny: int = cy + d.y
			if nx >= 0 and ny >= 0 and nx < w and ny < h:
				var ni: int = ny * w + nx
				if visited[ni] == 0 and _is_magenta_bg(img.get_pixel(nx, ny)):
					visited[ni] = 1
					queue.append(ni)
	# Also punch out pure interior magenta holes (between legs/weapons) & soft-despill edge pixels
	for y in h:
		for x in w:
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.01:
				continue
			var rb_min: float = minf(c.r, c.b)
			var excess: float = rb_min - c.g
			if excess > 0.28 and c.r > 0.65 and c.b > 0.65 and c.g < 0.42:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# Check if touching transparent pixel -> edge anti-alias + despill
			var near_bg: bool = false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var nx: int = clampi(x + dx, 0, w - 1)
					var ny: int = clampi(y + dy, 0, h - 1)
					if img.get_pixel(nx, ny).a < 0.05:
						near_bg = true
			if near_bg and excess > 0.04:
				var new_a: float = clampf(1.0 - (excess - 0.04) / 0.16, 0.0, 1.0)
				# Despill magenta fringe by pulling r & b down to max(g, avg)
				var cap: float = minf(c.g + 0.06, 1.0)
				img.set_pixel(x, y, Color(minf(c.r, cap), c.g, minf(c.b, cap), new_a))
			elif excess > 0.09 and c.r > 0.4 and c.b > 0.4:
				var cap2: float = c.g + 0.08
				img.set_pixel(x, y, Color(minf(c.r, cap2), c.g, minf(c.b, cap2), c.a))
	# Auto-crop to tight bounding box of opaque pixels
	var min_x: int = w
	var min_y: int = h
	var max_x: int = 0
	var max_y: int = 0
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.15:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x <= min_x or max_y <= min_y:
		img.resize(target_sz, target_sz, Image.INTERPOLATE_LANCZOS)
		return img
	var bw: int = max_x - min_x + 1
	var bh: int = max_y - min_y + 1
	var cropped := img.get_region(Rect2i(min_x, min_y, bw, bh))
	var side: int = maxi(bw, bh)
	var pad_px: int = int(side * 0.06)
	var canvas_side: int = side + pad_px * 2
	var sq := Image.create(canvas_side, canvas_side, false, Image.FORMAT_RGBA8)
	sq.fill(Color(0, 0, 0, 0))
	var ox: int = (canvas_side - bw) / 2
	var oy: int = canvas_side - pad_px - bh # bottom-aligned so feet sit consistently!
	sq.blit_rect(cropped, Rect2i(0, 0, bw, bh), Vector2i(ox, oy))
	sq.resize(target_sz, target_sz, Image.INTERPOLATE_LANCZOS)
	return sq
