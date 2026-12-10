class_name CreatorUI
extends Control
## Interactive 3D Hero Creator & Costume Wardrobe Studio.
## Features custom Hero Name + presets, Hero Class/Build switcher, Body/Muscle/Height/Skin/Hair/Beard/Eyes,
## 8 collectible 3D Costumes + Dye palettes + Show/Hide Helm, and a live rotatable 3D preview turntable!

var game
var mode: String = "create" # create | wardrobe
var realm_choice: String = "eternal" # eternal | seasonal
var skip_campaign_choice: bool = false
var cls_id: String = "sorcerer"
var build_idx: int = 0
var app: Dictionary = {}
var custom_stats: Dictionary = {}
var stat_points: int = HeroCustom.STARTING_STAT_POINTS
var tab: int = 0 # 0 = Hero & Body | 1 = Costumes & Preview | 2 = Custom Stats

var name_edit: LineEdit
var vp_box: SubViewportContainer
var vp: SubViewport
var stage: Node3D
var preview_rig: Rig3D
var preview_aura: Vfx3D.Aura3D
var preview_yaw: float = 0.25
var auto_spin: bool = true
var dragging: bool = false
var drag_last_x: float = 0.0
var preview_anim: String = "idle"
var preview_anim_t: float = 0.0

const IRON_DARK := Color(0.05, 0.044, 0.058, 0.96)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.88, 0.74, 0.44, 0.98)


func _ready() -> void:
	Art.ensure_loaded()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# Real 3D Turntable SubViewport with isolated World3D
	vp_box = SubViewportContainer.new()
	vp_box.stretch = true
	vp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp_box)

	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp_box.add_child(vp)

	stage = Node3D.new()
	vp.add_child(stage)

	var env_n := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.028, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.34, 0.44)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.4
	env_n.environment = env
	stage.add_child(env_n)

	var cam := Camera3D.new()
	cam.fov = 34.0
	stage.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.52, 4.35), Vector3(0.0, 1.08, 0.0), Vector3.UP)
	cam.make_current()

	var key_l := OmniLight3D.new()
	key_l.light_color = Color(1.0, 0.86, 0.68)
	key_l.light_energy = 4.2
	key_l.omni_range = 14.0
	key_l.position = Vector3(-2.4, 3.2, 2.8)
	stage.add_child(key_l)

	var rim_l := OmniLight3D.new()
	rim_l.light_color = Color(0.55, 0.72, 1.0)
	rim_l.light_energy = 2.8
	rim_l.omni_range = 14.0
	rim_l.position = Vector3(2.8, 2.6, -2.2)
	stage.add_child(rim_l)

	# Carved stone display pedestal
	var ped := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.05
	cy.bottom_radius = 1.25
	cy.height = 0.28
	cy.radial_segments = 24
	ped.mesh = cy
	ped.position = Vector3(0.0, -0.14, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.18, 0.16, 0.2)
	pmat.roughness = 0.78
	pmat.metallic = 0.15
	ped.material_override = pmat
	stage.add_child(ped)

	# Styled gothic Hero Name LineEdit
	name_edit = LineEdit.new()
	name_edit.max_length = 18
	name_edit.placeholder_text = "Enter Hero Name..."
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.085, 0.96)
	sb.border_color = GOLD_HI
	sb.set_border_width_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	name_edit.add_theme_stylebox_override("normal", sb)
	name_edit.add_theme_stylebox_override("focus", sb)
	name_edit.add_theme_color_override("font_color", Color(0.98, 0.92, 0.74))
	name_edit.add_theme_font_size_override("font_size", 16)
	if Art.font_bold != null:
		name_edit.add_theme_font_override("font", Art.font_bold)
	name_edit.text_changed.connect(_on_name_changed)
	add_child(name_edit)


func open_creator(c_id: String, b_idx: int) -> void:
	mode = "create"
	cls_id = c_id
	build_idx = b_idx
	app = HeroCustom.default_for(cls_id)
	custom_stats = HeroCustom.preset_stats(0, HeroCustom.STARTING_STAT_POINTS)
	stat_points = maxi(0, HeroCustom.STARTING_STAT_POINTS - HeroCustom.total_spent(custom_stats))
	tab = 0
	preview_yaw = 0.28
	auto_spin = true
	preview_anim = "idle"
	name_edit.text = String(app["hero_name"])
	visible = true
	_layout_children()
	_rebuild_preview()
	queue_redraw()


func open_wardrobe() -> void:
	if game == null or game.player == null:
		return
	mode = "wardrobe"
	cls_id = game.player.cls_id
	build_idx = game.player.build_idx
	app = game.player.appearance.duplicate(true)
	if app.is_empty():
		app = HeroCustom.default_for(cls_id)
	custom_stats = game.player.custom_stats.duplicate(true)
	stat_points = game.player.stat_points
	tab = 1 # Open straight onto Costumes & Preview when visiting Wardrobe!
	preview_yaw = 0.28
	auto_spin = true
	preview_anim = "idle"
	name_edit.text = String(app["hero_name"])
	visible = true
	if game.inv != null:
		game.inv.visible = false
	if game.settings_ui != null:
		game.settings_ui.visible = false
	if game.shop != null:
		game.shop.visible = false
	_layout_children()
	_rebuild_preview()
	game.sfx.play("click")
	queue_redraw()


func close_wardrobe() -> void:
	visible = false
	if game != null and game.sfx != null:
		game.sfx.play("click")


func _on_name_changed(new_text: String) -> void:
	app["hero_name"] = new_text.strip_edges().substr(0, 18)
	queue_redraw()


func _rebuild_preview() -> void:
	if preview_rig != null and is_instance_valid(preview_rig):
		preview_rig.queue_free()
	if preview_aura != null and is_instance_valid(preview_aura):
		preview_aura.queue_free()
	preview_rig = Rig3D.new()
	preview_rig.build_hero(cls_id, app)
	preview_rig.rotation.y = preview_yaw
	stage.add_child(preview_rig)

	var cost: Dictionary = HeroCustom.COSTUMES[int(app["costume"])]
	var glow_c: Color = Data.CLASSES[cls_id]["res_color"] if (cost["glow"] as Color).a < 0.01 else (cost["glow"] as Color)
	preview_aura = Vfx3D.Aura3D.new()
	preview_aura.setup(1.0, glow_c, 0.9, 0.32)
	preview_aura.position.y = 0.02
	stage.add_child(preview_aura)


# ------------------------------------------------------------------ layout geometry
func _left_panel() -> Rect2:
	return Rect2(26.0, 82.0, minf(590.0, size.x * 0.47), size.y - 148.0)


func _right_panel() -> Rect2:
	var lp: Rect2 = _left_panel()
	var rx: float = lp.end.x + 18.0
	return Rect2(rx, 82.0, size.x - rx - 26.0, size.y - 148.0)


func _preview_vp_rect() -> Rect2:
	var rp: Rect2 = _right_panel()
	return Rect2(rp.position.x + 10.0, rp.position.y + 62.0, rp.size.x - 20.0, rp.size.y - 122.0)


func _rand_name_rect() -> Rect2:
	var lp: Rect2 = _left_panel()
	return Rect2(lp.end.x - 134.0, lp.position.y + 34.0, 118.0, 34.0)


func _preset_chip_rect(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	var w: float = (lp.size.x - 32.0 - 24.0) / 4.0
	return Rect2(lp.position.x + 16.0 + i * (w + 8.0), lp.position.y + 74.0, w, 24.0)


func _tab_rect(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	var w: float = (lp.size.x - 48.0) / 3.0
	return Rect2(lp.position.x + 16.0 + i * (w + 8.0), lp.position.y + 108.0, w, 34.0)


func _creator_stat_row(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	return Rect2(lp.position.x + 16.0, lp.position.y + 186.0 + i * 48.0, lp.size.x - 32.0, 42.0)


func _creator_stat_btn(i: int, plus: bool) -> Rect2:
	var r: Rect2 = _creator_stat_row(i)
	return Rect2(r.end.x - (44.0 if plus else 118.0), r.position.y + 6.0, 34.0, 30.0)


func _creator_stat_preset(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	var w: float = (lp.size.x - 32.0 - 24.0) / 5.0
	return Rect2(lp.position.x + 16.0 + i * (w + 6.0), lp.position.y + 482.0, w, 28.0)


func _body_row_rect(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	return Rect2(lp.position.x + 16.0, lp.position.y + 152.0 + i * 38.0, lp.size.x - 32.0, 33.0)


func _costume_card_rect(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	var col: int = i % 2
	var row: int = i / 2
	var w: float = (lp.size.x - 42.0) * 0.5
	return Rect2(lp.position.x + 16.0 + col * (w + 10.0), lp.position.y + 152.0 + row * 72.0, w, 64.0)


func _costume_extra_rect(i: int) -> Rect2:
	var lp: Rect2 = _left_panel()
	return Rect2(lp.position.x + 16.0, lp.position.y + 448.0 + i * 42.0, lp.size.x - 32.0, 36.0)


func _vp_ctrl_rect(i: int) -> Rect2:
	var rp: Rect2 = _right_panel()
	var w: float = (rp.size.x - 52.0) / 5.0
	return Rect2(rp.position.x + 10.0 + i * (w + 8.0), rp.end.y - 48.0, w, 36.0)


func _footer_btn_rect(i: int) -> Rect2:
	var y: float = size.y - 54.0
	match i:
		0: return Rect2(26.0, y, 180.0, 40.0) # Back / Cancel
		1: return Rect2(220.0, y, 196.0, 40.0) # Randomize Look
		_: return Rect2(size.x - 286.0, y, 260.0, 42.0) # Enter Sanctuary / Apply & Save


func _layout_children() -> void:
	var lp: Rect2 = _left_panel()
	name_edit.position = Vector2(lp.position.x + 16.0, lp.position.y + 34.0)
	name_edit.size = Vector2(lp.size.x - 160.0, 34.0)
	var vpr: Rect2 = _preview_vp_rect()
	vp_box.position = vpr.position
	vp_box.size = vpr.size


func _process(delta: float) -> void:
	if not visible:
		return
	_layout_children()
	if auto_spin and not dragging:
		preview_yaw += delta * 0.65
	if preview_rig != null and is_instance_valid(preview_rig):
		preview_rig.rotation.y = preview_yaw
		if preview_anim != "idle":
			preview_anim_t += delta
			var dur: float = 0.55 if preview_anim == "melee" else 0.7
			var prog: float = clampf(preview_anim_t / dur, 0.0, 1.0)
			preview_rig.animate(delta, preview_anim, prog)
			if preview_anim_t >= dur:
				preview_anim = "idle"
				preview_anim_t = 0.0
		else:
			preview_rig.animate(delta, "idle")
	queue_redraw()


# ------------------------------------------------------------------ input handling
func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			dragging = false
		if not event.pressed:
			return
		var pos: Vector2 = event.position
		var step_dir: int = -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1
		if event.button_index == MOUSE_BUTTON_LEFT and _preview_vp_rect().has_point(pos):
			dragging = true
			drag_last_x = pos.x
			auto_spin = false
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if mode == "create":
				var r_et := Rect2(428.0, size.y - 54.0, 146.0, 40.0)
				var r_se := Rect2(580.0, size.y - 54.0, 174.0, 40.0)
				var r_sk := Rect2(760.0, size.y - 54.0, 162.0, 40.0)
				if r_et.has_point(pos):
					realm_choice = "eternal"
					skip_campaign_choice = false
					game.sfx.play("click")
					accept_event()
					return
				if r_se.has_point(pos):
					realm_choice = "seasonal"
					game.sfx.play("click")
					accept_event()
					return
				if r_sk.has_point(pos) and realm_choice == "seasonal" and SeasonMgr.is_campaign_skip_unlocked():
					skip_campaign_choice = not skip_campaign_choice
					game.sfx.play("click")
					accept_event()
					return
			if _rand_name_rect().has_point(pos):
				var nm: String = HeroCustom.random_name(cls_id)
				app["hero_name"] = nm
				name_edit.text = nm
				game.sfx.play("click")
				accept_event()
				return
			var presets: Array = HeroCustom.presets_for(cls_id)
			for ci in mini(4, presets.size()):
				if _preset_chip_rect(ci).has_point(pos):
					app["hero_name"] = presets[ci]
					name_edit.text = presets[ci]
					game.sfx.play("click")
					accept_event()
					return
			for ti in 3:
				if _tab_rect(ti).has_point(pos):
					tab = ti
					game.sfx.play("click")
					accept_event()
					return
			for vi in 5:
				if _vp_ctrl_rect(vi).has_point(pos):
					match vi:
						0: auto_spin = false; preview_yaw -= 0.55
						1: auto_spin = false; preview_yaw += 0.55
						2: auto_spin = not auto_spin
						3: preview_anim = "melee"; preview_anim_t = 0.0; game.sfx.play("swing", -5.0)
						4: preview_anim = "cast"; preview_anim_t = 0.0; game.sfx.play("cast", -5.0)
					game.sfx.play("click")
					accept_event()
					return
			for fi in 3:
				if _footer_btn_rect(fi).has_point(pos):
					_handle_footer(fi)
					accept_event()
					return
		# Tab-specific rows & costume cards
		if tab == 0:
			for ri in 10:
				var rr: Rect2 = _body_row_rect(ri)
				if rr.has_point(pos):
					if event.button_index == MOUSE_BUTTON_LEFT and pos.x < rr.position.x + rr.size.x * 0.65:
						step_dir = -1
					_cycle_body_row(ri, step_dir)
					accept_event()
					return
		elif tab == 1:
			if event.button_index == MOUSE_BUTTON_LEFT:
				for ci in HeroCustom.COSTUMES.size():
					if _costume_card_rect(ci).has_point(pos):
						app["costume"] = ci
						if ci in [1, 3, 4, 5]:
							app["show_helm"] = true
						_rebuild_preview()
						game.sfx.play("buff", -6.0)
						accept_event()
						return
			for ei in 2:
				var er: Rect2 = _costume_extra_rect(ei)
				if er.has_point(pos):
					if event.button_index == MOUSE_BUTTON_LEFT and pos.x < er.position.x + er.size.x * 0.65:
						step_dir = -1
					if ei == 0:
						app["dye"] = posmod(int(app["dye"]) + step_dir, HeroCustom.DYES.size())
					else:
						app["show_helm"] = not bool(app["show_helm"])
					_rebuild_preview()
					game.sfx.play("click")
					accept_event()
					return
		else:
			if event.button_index == MOUSE_BUTTON_LEFT:
				for si in HeroCustom.STAT_ORDER.size():
					var sk: String = HeroCustom.STAT_ORDER[si]
					if _creator_stat_btn(si, false).has_point(pos):
						if int(custom_stats.get(sk, 0)) > 0:
							custom_stats[sk] -= 1
							stat_points += 1
							game.sfx.play("click")
						accept_event(); return
					if _creator_stat_btn(si, true).has_point(pos):
						if stat_points > 0:
							custom_stats[sk] = int(custom_stats.get(sk, 0)) + 1
							stat_points -= 1
							game.sfx.play("buff", -8.0)
						accept_event(); return
				for pi in HeroCustom.STAT_PRESETS.size():
					if _creator_stat_preset(pi).has_point(pos):
						var tot: int = stat_points + HeroCustom.total_spent(custom_stats)
						custom_stats = HeroCustom.preset_stats(pi, tot)
						stat_points = maxi(0, tot - HeroCustom.total_spent(custom_stats))
						game.sfx.play("buff", -6.0)
						accept_event(); return
	elif event is InputEventMouseMotion and dragging:
		preview_yaw += (event.position.x - drag_last_x) * 0.015
		drag_last_x = event.position.x
		accept_event()


func _cycle_body_row(ri: int, d: int) -> void:
	match ri:
		0: # Hero Class (create mode only)
			if mode != "create":
				return
			var idx: int = Data.CLASS_ORDER.find(cls_id)
			cls_id = Data.CLASS_ORDER[posmod(idx + d, Data.CLASS_ORDER.size())]
			build_idx = 0
			var cur_nm: String = String(app["hero_name"])
			var new_def: Dictionary = HeroCustom.default_for(cls_id)
			if cur_nm == "" or HeroCustom.NAME_POOLS.values().any(func(arr): return (arr as Array).has(cur_nm)):
				app["hero_name"] = new_def["hero_name"]
				name_edit.text = String(app["hero_name"])
		1: # Season 16 Build
			var builds: Array = Data.CLASSES[cls_id]["builds"]
			build_idx = posmod(build_idx + d, builds.size())
		2: app["body_type"] = posmod(int(app["body_type"]) + d, HeroCustom.BODY_TYPES.size())
		3: app["muscle"] = posmod(int(app["muscle"]) + d, HeroCustom.MUSCLES.size())
		4: app["height"] = posmod(int(app["height"]) + d, HeroCustom.HEIGHTS.size())
		5: app["skin"] = posmod(int(app["skin"]) + d, HeroCustom.SKINS.size())
		6:
			app["hair_style"] = posmod(int(app["hair_style"]) + d, HeroCustom.HAIR_STYLES.size())
			app["show_helm"] = false # Auto-reveal hair when cycling hairstyles!
		7:
			app["hair_color"] = posmod(int(app["hair_color"]) + d, HeroCustom.HAIR_COLORS.size())
		8: app["beard"] = posmod(int(app["beard"]) + d, HeroCustom.BEARDS.size())
		9: app["eye_glow"] = posmod(int(app["eye_glow"]) + d, HeroCustom.EYE_GLOWS.size())
	_rebuild_preview()
	game.sfx.play("click")


func _handle_footer(fi: int) -> void:
	match fi:
		0: # Back / Cancel
			if mode == "create":
				visible = false
				game.state = "build_select"
				game.selected_cls = cls_id
				game.sfx.play("click")
			else:
				close_wardrobe()
		1: # Randomize Look
			app = HeroCustom.randomize_for(cls_id, String(app["hero_name"]))
			_rebuild_preview()
			game.sfx.play("buff", -6.0)
		2: # Confirm: Enter Sanctuary or Apply Wardrobe!
			app = HeroCustom.sanitize(app, cls_id)
			if mode == "create":
				visible = false
				game.pending_realm_type = realm_choice
				game.pending_campaign_skip = skip_campaign_choice and realm_choice == "seasonal"
				game.start_game(cls_id, build_idx, app, custom_stats)
			else:
				game.player.apply_appearance(app)
				game.player.custom_stats = HeroCustom.sanitize_stats(custom_stats)
				game.player.stat_points = stat_points
				game.player.recalc()
				if build_idx != game.player.build_idx:
					game.player.apply_build(build_idx, true)
				game.save_all(true)
				close_wardrobe()


# ------------------------------------------------------------------ drawing
func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _panel(r: Rect2, border: Color = GOLD_DIM) -> void:
	draw_rect(r, IRON_DARK)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 28.0)), Color(1, 0.94, 0.82, 0.04))
	draw_rect(r, border, false, 2.0)
	draw_rect(r.grow(-3.0), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.2), false, 1.0)


func _draw() -> void:
	if not visible or game == null:
		return
	var mp: Vector2 = get_local_mouse_position()
	# Dark gothic studio backdrop
	if Art.title_bg != null:
		draw_texture_rect(Art.title_bg, Rect2(Vector2.ZERO, size), false, Color(0.4, 0.38, 0.4, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.028, 0.78))

	var cls: Dictionary = Data.CLASSES[cls_id]
	var bd: Dictionary = cls["builds"][build_idx]
	var cost: Dictionary = HeroCustom.COSTUMES[int(app["costume"])]

	# Top Title Bar
	var hdr: String = "HERO CREATOR  &  COSTUME STUDIO" if mode == "create" else "SANCTUARY WARDROBE  &  COSTUMES"
	_t(Vector2(0, 42), hdr, 32, Color(0.98, 0.88, 0.64), HORIZONTAL_ALIGNMENT_CENTER, size.x, false, true)
	draw_line(Vector2(size.x * 0.5 - 260, 52), Vector2(size.x * 0.5 + 260, 52), GOLD_DIM, 1.5)
	_t(Vector2(0, 70), "%s  ·  %s [%s]  ·  Wearing: %s" % [cls["name"], bd["name"], bd["tier"], cost["name"]], 13, Color(0.84, 0.8, 0.74), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
	if mode == "create":
		# Realm Selector Pills in Footer: Eternal Realm vs Season 1 (The Ashen Curse) + Optional Campaign Skip
		var r_et := Rect2(428.0, size.y - 54.0, 146.0, 40.0)
		var r_se := Rect2(580.0, size.y - 54.0, 174.0, 40.0)
		var r_sk := Rect2(760.0, size.y - 54.0, 162.0, 40.0)
		UITheme.button(self, r_et, "ETERNAL REALM", realm_choice == "eternal", r_et.has_point(mp), GOLD_HI, false, 11)
		UITheme.button(self, r_se, "SEASON 1 · ASHEN", realm_choice == "seasonal", r_se.has_point(mp), UITheme.EMBER_RED, false, 11)
		var can_skip: bool = SeasonMgr.is_campaign_skip_unlocked() and realm_choice == "seasonal"
		var sk_lbl: String = ("Skip Story: ON" if skip_campaign_choice else "Skip Story: OFF") if can_skip else ("Skip: Clear 14 Acts" if realm_choice == "seasonal" else "Eternal Story")
		UITheme.button(self, r_sk, sk_lbl, skip_campaign_choice and can_skip, r_sk.has_point(mp), UITheme.EMERALD, not can_skip, 10)

	# Left Customization Panel
	var lp: Rect2 = _left_panel()
	_panel(lp, GOLD_HI)
	_t(lp.position + Vector2(16, 24), "HERO NAME", 12, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

	# Random Name button
	var rnr: Rect2 = _rand_name_rect()
	var rnh: bool = rnr.has_point(mp)
	draw_rect(rnr, Color(0.18, 0.14, 0.2, 0.96) if rnh else Color(0.09, 0.08, 0.11, 0.94))
	draw_rect(rnr, GOLD_HI if rnh else GOLD_DIM, false, 1.5)
	_t(rnr.position + Vector2(0, 22), "Random Name", 12, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, rnr.size.x, true)

	# 4 Quick-Pick Name Chips
	var presets: Array = HeroCustom.presets_for(cls_id)
	for ci in mini(4, presets.size()):
		var cr: Rect2 = _preset_chip_rect(ci)
		var ch: bool = cr.has_point(mp)
		var sel: bool = String(app["hero_name"]) == presets[ci]
		draw_rect(cr, Color(0.18, 0.14, 0.08, 0.95) if sel else (Color(0.14, 0.12, 0.17, 0.94) if ch else Color(0.07, 0.06, 0.085, 0.9)))
		draw_rect(cr, GOLD_HI if (sel or ch) else GOLD_DIM, false, 1.2)
		_t(cr.position + Vector2(0, 17), presets[ci], 11, GOLD_HI if sel else Color(0.88, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)

	# 3 Tabs: Hero & Body | Costumes (8) | Custom Stats
	var tnames: Array = ["1. Hero & Body", "2. Costumes (8)", "3. Custom Stats"]
	for ti in 3:
		var tr: Rect2 = _tab_rect(ti)
		var active: bool = tab == ti
		var thov: bool = tr.has_point(mp)
		draw_rect(tr, Color(0.2, 0.15, 0.1, 0.98) if active else (Color(0.14, 0.12, 0.17, 0.94) if thov else Color(0.07, 0.06, 0.085, 0.9)))
		draw_rect(tr, GOLD_HI if (active or thov) else GOLD_DIM, false, 2.0 if active else 1.2)
		_t(tr.position + Vector2(0, 22), tnames[ti], 12, GOLD_HI if active else Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)

	if tab == 0:
		var rows: Array = [
			["Hero Class", cls["name"] + (" (Locked)" if mode == "wardrobe" else ""), cls["color"]],
			["Season 16 Build", "%s [%s]" % [bd["name"], bd["tier"]], Data.TIER_COLORS.get(bd["tier"], GOLD_HI)],
			["Body Type", HeroCustom.BODY_TYPES[int(app["body_type"])]["name"], Color(0.92, 0.88, 0.8)],
			["Muscle & Bulk", HeroCustom.MUSCLES[int(app["muscle"])]["name"], Color(1.0, 0.78, 0.45)],
			["Height / Stature", HeroCustom.HEIGHTS[int(app["height"])]["name"], Color(0.88, 0.86, 0.82)],
			["Skin Tone", HeroCustom.SKINS[int(app["skin"])]["name"], HeroCustom.SKINS[int(app["skin"])]["col"]],
			["Hair Style", HeroCustom.HAIR_STYLES[int(app["hair_style"])], Color(0.92, 0.88, 0.82)],
			["Hair Color", HeroCustom.HAIR_COLORS[int(app["hair_color"])]["name"], HeroCustom.HAIR_COLORS[int(app["hair_color"])]["col"]],
			["Facial Hair", HeroCustom.BEARDS[int(app["beard"])], Color(0.88, 0.85, 0.8)],
			["Eye Glow", HeroCustom.EYE_GLOWS[int(app["eye_glow"])]["name"], HeroCustom.EYE_GLOWS[int(app["eye_glow"])]["col"] if (HeroCustom.EYE_GLOWS[int(app["eye_glow"])]["col"] as Color).a > 0.01 else cls["res_color"]],
		]
		for ri in rows.size():
			var rr: Rect2 = _body_row_rect(ri)
			var rh: bool = rr.has_point(mp)
			draw_rect(rr, Color(0.15, 0.12, 0.18, 0.94) if rh else Color(0.075, 0.068, 0.09, 0.86))
			draw_rect(rr, GOLD_HI if rh else Color(GOLD_DIM.r, GOLD_DIM.g, GOLD_DIM.b, 0.5), false, 1.3)
			_t(rr.position + Vector2(14, 22), rows[ri][0], 13, Color(0.86, 0.84, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			# Color swatch pip for Skin / Hair Color / Class / Eye Glow
			var sw_c: Color = rows[ri][2]
			if ri in [0, 5, 7, 9]:
				draw_rect(Rect2(rr.end.x - 216, rr.position.y + 8, 16, 16), sw_c)
				draw_rect(Rect2(rr.end.x - 216, rr.position.y + 8, 16, 16), GOLD_HI, false, 1.0)
			_t(rr.position + Vector2(0, 22), "◀  %s  ▶" % rows[ri][1], 13, GOLD_HI if rh else Color(0.98, 0.92, 0.76), HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 14, true)
	elif tab == 1:
		# 8 Collectible 3D Costume Cards
		for ci in HeroCustom.COSTUMES.size():
			var cd: Dictionary = HeroCustom.COSTUMES[ci]
			var cr: Rect2 = _costume_card_rect(ci)
			var sel: bool = int(app["costume"]) == ci
			var ch: bool = cr.has_point(mp)
			var sw: Color = cls["color"] if (cd["armor"] as Color).a < 0.01 else (cd["armor"] as Color)
			var gl: Color = cls["res_color"] if (cd["glow"] as Color).a < 0.01 else (cd["glow"] as Color)
			draw_rect(cr, Color(0.18, 0.14, 0.1, 0.96) if sel else (Color(0.14, 0.12, 0.18, 0.94) if ch else Color(0.075, 0.066, 0.09, 0.9)))
			draw_rect(Rect2(cr.position, Vector2(6.0, cr.size.y)), gl if sel else sw)
			draw_rect(cr, GOLD_HI if (sel or ch) else GOLD_DIM, false, 2.0 if sel else 1.2)
			_t(cr.position + Vector2(14, 21), cd["name"] + ("  ✓" if sel else ""), 13, GOLD_HI if sel else Color(0.96, 0.93, 0.86), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 20, true)
			draw_multiline_string(Art.font_ui, cr.position + Vector2(14, 37), cd["desc"], HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 22, 11, 2, Color(0.76, 0.75, 0.76))
		# Dye & Show Helm toggles below costume grid
		var dye_nm: String = HeroCustom.DYES[int(app["dye"])]["name"]
		var helm_nm: String = "ON (Costume Helm)" if bool(app["show_helm"]) else "OFF (Show Custom Hair)"
		var extras: Array = [["Costume Dye & Trim", dye_nm], ["Headgear / Helm", helm_nm]]
		for ei in 2:
			var er: Rect2 = _costume_extra_rect(ei)
			var eh: bool = er.has_point(mp)
			draw_rect(er, Color(0.16, 0.13, 0.19, 0.94) if eh else Color(0.08, 0.07, 0.095, 0.9))
			draw_rect(er, GOLD_HI if eh else GOLD_DIM, false, 1.4)
			_t(er.position + Vector2(14, 23), extras[ei][0], 13, Color(0.88, 0.85, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			_t(er.position + Vector2(0, 23), "◀  %s  ▶" % extras[ei][1], 13, GOLD_HI, HORIZONTAL_ALIGNMENT_RIGHT, er.size.x - 14, true)
	else:
		# Tab 3: Custom Hero Starting Attributes + Presets
		var pt_c: Color = Color(0.45, 1.0, 0.58) if stat_points > 0 else Color(0.82, 0.8, 0.76)
		_t(lp.position + Vector2(16, 172), "CUSTOM ATTRIBUTES   ·   Unspent Points: %d" % stat_points, 13, pt_c, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		for si in HeroCustom.STAT_ORDER.size():
			var sk: String = HeroCustom.STAT_ORDER[si]
			var sd: Dictionary = HeroCustom.STAT_DEFS[sk]
			var sr: Rect2 = _creator_stat_row(si)
			var col: Color = sd["col"]
			var sval: int = int(custom_stats.get(sk, 0))
			draw_rect(sr, Color(0.075, 0.068, 0.095, 0.92))
			draw_rect(Rect2(sr.position, Vector2(5.0, sr.size.y)), col)
			draw_rect(sr, Color(col.r, col.g, col.b, 0.55), false, 1.2)
			_t(sr.position + Vector2(14, 18), "%s (%s)" % [sd["name"], sd["tag"]], 13, col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			_t(sr.position + Vector2(14, 34), sd["desc"], 10, Color(0.76, 0.76, 0.78))
			var bm: Rect2 = _creator_stat_btn(si, false)
			var bp: Rect2 = _creator_stat_btn(si, true)
			draw_rect(bm, Color(0.16, 0.12, 0.18, 0.94) if bm.has_point(mp) else Color(0.09, 0.08, 0.11, 0.92))
			draw_rect(bm, GOLD_HI if bm.has_point(mp) else GOLD_DIM, false, 1.2)
			_t(bm.position + Vector2(0, 20), "-", 14, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, bm.size.x, true)
			_t(Vector2(bm.end.x, sr.position.y + 26), "%d" % sval, 15, Color(1, 0.98, 0.92), HORIZONTAL_ALIGNMENT_CENTER, bp.position.x - bm.end.x, true)
			draw_rect(bp, Color(0.16, 0.12, 0.18, 0.94) if bp.has_point(mp) else Color(0.09, 0.08, 0.11, 0.92))
			draw_rect(bp, GOLD_HI if bp.has_point(mp) else GOLD_DIM, false, 1.2)
			_t(bp.position + Vector2(0, 20), "+", 14, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, bp.size.x, true)
		_t(lp.position + Vector2(16, 476), "STAT PRESETS:", 11, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		for pi in HeroCustom.STAT_PRESETS.size():
			var pr: Rect2 = _creator_stat_preset(pi)
			var ph: bool = pr.has_point(mp)
			draw_rect(pr, Color(0.18, 0.14, 0.22, 0.96) if ph else Color(0.08, 0.07, 0.1, 0.92))
			draw_rect(pr, GOLD_HI if ph else GOLD_DIM, false, 1.2)
			_t(pr.position + Vector2(0, 19), HeroCustom.STAT_PRESETS[pi]["name"], 10, GOLD_HI if ph else Color(0.88, 0.86, 0.82), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, true)

	# Right 3D Live Turntable Panel
	var rp: Rect2 = _right_panel()
	_panel(rp, GOLD_HI)
	var disp_nm: String = String(app.get("hero_name", "")).strip_edges()
	if disp_nm == "":
		disp_nm = cls["name"]
	_t(rp.position + Vector2(0, 30), disp_nm, 24, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, rp.size.x, false, true)
	_t(rp.position + Vector2(0, 50), "%s  ·  %s  ·  Drag 3D Hero to Rotate 360°" % [cost["name"], HeroCustom.BODY_TYPES[int(app["body_type"])]["name"] + " / " + HeroCustom.MUSCLES[int(app["muscle"])]["name"]], 12, Color(0.82, 0.8, 0.76), HORIZONTAL_ALIGNMENT_CENTER, rp.size.x)
	draw_rect(_preview_vp_rect().grow(1.5), GOLD_DIM, false, 1.8)

	# 5 Live 3D Turntable Controls
	var vbtns: Array = ["◀ Rotate", "Rotate ▶", "Spin: " + ("ON" if auto_spin else "OFF"), "⚔ Attack", "✦ Cast"]
	for vi in 5:
		var vr: Rect2 = _vp_ctrl_rect(vi)
		var vh: bool = vr.has_point(mp)
		draw_rect(vr, Color(0.18, 0.15, 0.22, 0.96) if vh else Color(0.08, 0.07, 0.1, 0.92))
		draw_rect(vr, GOLD_HI if vh else GOLD_DIM, false, 1.4)
		_t(vr.position + Vector2(0, 23), vbtns[vi], 12, GOLD_HI if vh else Color(0.92, 0.9, 0.85), HORIZONTAL_ALIGNMENT_CENTER, vr.size.x, true)

	# Footer Action Buttons
	var fbtns: Array = [
		["◀ Back" if mode == "create" else "Cancel [ESC]", GOLD_DIM],
		["Randomize Look", Color(0.65, 0.82, 1.0)],
		["⚔ Enter Sanctuary" if mode == "create" else "✓ Apply & Save Look", GOLD_HI],
	]
	for fi in 3:
		var fr: Rect2 = _footer_btn_rect(fi)
		var fh: bool = fr.has_point(mp)
		var primary: bool = (fi == 2)
		var bg: Color = (Color(0.26, 0.17, 0.08, 0.98) if fh else Color(0.16, 0.11, 0.06, 0.96)) if primary else (Color(0.16, 0.13, 0.2, 0.96) if fh else IRON_DARK)
		draw_rect(fr, bg)
		draw_rect(fr, GOLD_HI if (fh or primary) else fbtns[fi][1], false, 2.2 if primary else 1.5)
		_t(fr.position + Vector2(0, fr.size.y * 0.5 + 6), fbtns[fi][0], 15 if primary else 13, GOLD_HI if (fh or primary) else Color(0.92, 0.89, 0.84), HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, true)
