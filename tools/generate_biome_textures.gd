extends SceneTree
## Headless procedural PBR texture generator for the 8 expanded Ashfall 3D biomes.
## Generates seamless 512x512 diffuse + Sobel normal maps matching assets/textures/ conventions.

const OUT_DIR: String = "res://assets/textures"
const SIZE: int = 512

const SPECS: Array = [
	{
		"name": "floor_forsaken_forest",
		"seed": 1401,
		"base": Color(0.16, 0.21, 0.13),
		"alt": Color(0.24, 0.20, 0.14),
		"accent": Color(0.11, 0.29, 0.16),
		"cracks": Color(0.08, 0.09, 0.07),
		"pattern": "forest_moss",
		"normal_str": 3.4,
	},
	{
		"name": "floor_frozen_highlands",
		"seed": 1502,
		"base": Color(0.56, 0.65, 0.76),
		"alt": Color(0.32, 0.42, 0.56),
		"accent": Color(0.78, 0.86, 0.94),
		"cracks": Color(0.18, 0.26, 0.38),
		"pattern": "frozen_slate",
		"normal_str": 3.2,
	},
	{
		"name": "floor_forgotten_sands",
		"seed": 1603,
		"base": Color(0.60, 0.49, 0.33),
		"alt": Color(0.49, 0.38, 0.24),
		"accent": Color(0.72, 0.61, 0.42),
		"cracks": Color(0.30, 0.22, 0.14),
		"pattern": "desert_dunes",
		"normal_str": 2.9,
	},
	{
		"name": "floor_ashen_badlands",
		"seed": 1704,
		"base": Color(0.22, 0.19, 0.18),
		"alt": Color(0.14, 0.12, 0.13),
		"accent": Color(0.76, 0.30, 0.10),
		"cracks": Color(0.07, 0.06, 0.06),
		"pattern": "ashen_cracks",
		"normal_str": 3.8,
	},
	{
		"name": "floor_rotting_marshlands",
		"seed": 1805,
		"base": Color(0.17, 0.20, 0.14),
		"alt": Color(0.22, 0.18, 0.12),
		"accent": Color(0.24, 0.36, 0.18),
		"cracks": Color(0.08, 0.10, 0.07),
		"pattern": "marsh_mire",
		"normal_str": 3.3,
	},
	{
		"name": "floor_crimson_kingdom",
		"seed": 1906,
		"base": Color(0.28, 0.13, 0.15),
		"alt": Color(0.19, 0.11, 0.13),
		"accent": Color(0.52, 0.16, 0.16),
		"cracks": Color(0.09, 0.05, 0.06),
		"pattern": "gothic_flagstone",
		"normal_str": 3.7,
	},
	{
		"name": "floor_shattered_void",
		"seed": 2007,
		"base": Color(0.15, 0.12, 0.24),
		"alt": Color(0.10, 0.08, 0.18),
		"accent": Color(0.48, 0.24, 0.72),
		"cracks": Color(0.05, 0.04, 0.09),
		"pattern": "void_fracture",
		"normal_str": 3.9,
	},
	{
		"name": "floor_drowned_coast",
		"seed": 2108,
		"base": Color(0.22, 0.29, 0.32),
		"alt": Color(0.32, 0.31, 0.27),
		"accent": Color(0.16, 0.42, 0.44),
		"cracks": Color(0.10, 0.14, 0.16),
		"pattern": "coastal_cobble",
		"normal_str": 3.4,
	},
]


func _init() -> void:
	var abs_out: String = ProjectSettings.globalize_path(OUT_DIR)
	for sp in SPECS:
		var img: Image = _synthesize_tile(sp)
		var seamless: Image = _make_seamless(img, int(SIZE * 0.12))
		var diff_path: String = abs_out + "/" + String(sp["name"]) + ".png"
		var norm_path: String = abs_out + "/" + String(sp["name"]) + "_n.png"
		seamless.save_png(diff_path)
		var norm: Image = _make_normal_map(seamless, float(sp["normal_str"]))
		norm.save_png(norm_path)
		print("Generated PBR tile: ", sp["name"])
	print("ALL_BIOME_TEXTURES_OK")
	quit(0)


func _synthesize_tile(sp: Dictionary) -> Image:
	var n1 := FastNoiseLite.new()
	n1.seed = int(sp["seed"])
	n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n1.fractal_octaves = 4
	n1.frequency = 0.015

	var n2 := FastNoiseLite.new()
	n2.seed = int(sp["seed"]) + 77
	n2.noise_type = FastNoiseLite.TYPE_CELLULAR
	n2.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n2.frequency = 0.028

	var n3 := FastNoiseLite.new()
	n3.seed = int(sp["seed"]) + 193
	n3.noise_type = FastNoiseLite.TYPE_PERLIN
	n3.fractal_octaves = 3
	n3.frequency = 0.055

	var base: Color = sp["base"]
	var alt: Color = sp["alt"]
	var accent: Color = sp["accent"]
	var cracks: Color = sp["cracks"]
	var pat: String = String(sp["pattern"])

	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var f1: float = n1.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var f2: float = clampf(n2.get_noise_2d(float(x), float(y)) * 0.5 + 0.5, 0.0, 1.0)
			var f3: float = n3.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var c: Color = base.lerp(alt, clampf(f1 * 0.85 + f3 * 0.25, 0.0, 1.0))

			match pat:
				"forest_moss":
					if f1 > 0.56:
						c = c.lerp(accent, clampf((f1 - 0.56) * 2.1, 0.0, 0.85))
					if f2 < 0.14:
						c = c.lerp(cracks, 0.55)
				"frozen_slate":
					if f1 > 0.48:
						c = c.lerp(accent, clampf((f1 - 0.48) * 1.9, 0.0, 0.9))
					if f2 < 0.13:
						c = c.lerp(cracks, 0.65)
				"desert_dunes":
					var ripple: float = sin(float(y) * 0.095 + f1 * 5.2 + float(x) * 0.02) * 0.5 + 0.5
					c = base.lerp(alt, ripple * 0.65).lerp(accent, clampf(f3 * 0.45, 0.0, 0.4))
					if f2 < 0.08:
						c = c.lerp(cracks, 0.35)
				"ashen_cracks":
					c = base.lerp(alt, f3)
					if f2 < 0.11:
						c = c.lerp(cracks, 0.85)
					elif f2 < 0.17 and f1 > 0.55:
						c = c.lerp(accent, clampf((f1 - 0.55) * 2.2, 0.0, 0.85))
				"marsh_mire":
					if f1 < 0.42:
						c = c.lerp(accent, clampf((0.42 - f1) * 1.9, 0.0, 0.85))
					if f2 < 0.15:
						c = c.lerp(cracks, 0.55)
				"gothic_flagstone":
					var gx: int = (x + int(f3 * 8.0)) % 64
					var gy: int = (y + int((x / 64) % 2) * 32 + int(f1 * 6.0)) % 64
					var mortar: bool = gx < 4 or gy < 4
					c = c.lerp(accent, clampf((f1 - 0.58) * 1.5, 0.0, 0.55))
					if mortar:
						c = c.lerp(cracks, 0.82)
				"void_fracture":
					c = base.lerp(alt, f1)
					if f2 < 0.12:
						c = c.lerp(accent, 0.82)
					elif f2 < 0.18:
						c = c.lerp(cracks, 0.85)
				"coastal_cobble":
					if f2 < 0.16:
						c = c.lerp(cracks, 0.62)
					elif f1 > 0.58:
						c = c.lerp(accent, clampf((f1 - 0.58) * 1.8, 0.0, 0.68))

			var grain: float = (f3 - 0.5) * 0.09
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0))
	return img


func _make_seamless(src: Image, band: int) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var out := src.duplicate() as Image
	for y in h:
		for dx in band:
			var t: float = float(dx) / float(band)
			var k: float = 0.5 * (1.0 - t)
			var c_l: Color = src.get_pixel(dx, y)
			var c_r: Color = src.get_pixel(w - 1 - dx, y)
			out.set_pixel(dx, y, c_l.lerp(c_r, k))
			out.set_pixel(w - 1 - dx, y, c_r.lerp(c_l, k))
	var tmp := out.duplicate() as Image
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
