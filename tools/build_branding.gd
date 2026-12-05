extends SceneTree
## Processes the generated official Ashfall & DCQuijano Studio logos into transparent PNGs,
## multi-size icon PNGs, and the 1280x720 Godot boot splash.

func _init() -> void:
	var out_dir: String = ProjectSettings.globalize_path("res://assets/branding")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var ash_src := "C:/Users/Dendo.KAZ/.gemini/antigravity/brain/4f34f864-383c-4705-bc9d-ea51c634936b/ashfall_icon_clean_1796450050253.jpg"
	var stu_src := "C:/Users/Dendo.KAZ/.gemini/antigravity/brain/4f34f864-383c-4705-bc9d-ea51c634936b/dcquijano_studios_crest_1796450035849.jpg"

	var ash: Image = _load_cutout(ash_src, 512, 0.105)
	var stu: Image = _load_cutout(stu_src, 512, 0.085)
	ash.save_png(out_dir.path_join("ashfall_logo.png"))
	stu.save_png(out_dir.path_join("studio_logo.png"))

	# Multi-resolution PNGs for Windows .ico packing + Godot window icon
	for sz in [256, 64, 48, 32, 16]:
		var ic: Image = ash.duplicate()
		ic.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
		ic.save_png(out_dir.path_join("_ico_%d.png" % sz))
		if sz == 256:
			ic.save_png(out_dir.path_join("ashfall_icon.png"))

	# 1280x720 dark-fantasy boot splash with centered official Ashfall Shield Emblem
	var sp := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	sp.fill(Color(0.025, 0.02, 0.032, 1.0))
	var emb: Image = ash.duplicate()
	emb.resize(340, 340, Image.INTERPOLATE_LANCZOS)
	sp.blend_rect(emb, Rect2i(0, 0, 340, 340), Vector2i(1280 / 2 - 170, 720 / 2 - 170))
	sp.save_png(out_dir.path_join("ashfall_splash.png"))
	print("BRANDING_PNGS_OK")
	quit()


func _load_cutout(path: String, sz: int, thresh: float) -> Image:
	var img := Image.new()
	img.load(path)
	img.convert(Image.FORMAT_RGBA8)
	img.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
	# Edge flood-fill to cleanly remove outer pitch-black background while keeping dark iron interior solid!
	var visited := PackedByteArray()
	visited.resize(sz * sz)
	visited.fill(0)
	var q := PackedInt32Array()
	for x in sz:
		q.append(x)
		q.append((sz - 1) * sz + x)
	for y in sz:
		q.append(y * sz)
		q.append(y * sz + sz - 1)
	var head: int = 0
	while head < q.size():
		var idx: int = q[head]
		head += 1
		if visited[idx] == 1:
			continue
		visited[idx] = 1
		var x: int = idx % sz
		var y: int = idx / sz
		var c: Color = img.get_pixel(x, y)
		var lum: float = maxf(c.r, maxf(c.g, c.b))
		if lum < thresh:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
			if x > 0 and visited[idx - 1] == 0: q.append(idx - 1)
			if x + 1 < sz and visited[idx + 1] == 0: q.append(idx + 1)
			if y > 0 and visited[idx - sz] == 0: q.append(idx - sz)
			if y + 1 < sz and visited[idx + sz] == 0: q.append(idx + sz)
		elif lum < thresh + 0.08:
			# Soft anti-aliased edge feather
			var a: float = clampf((lum - thresh) / 0.08, 0.0, 1.0)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	return img
