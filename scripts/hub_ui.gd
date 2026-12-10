class_name HubUI
extends Control
## Native Dark-Fantasy AAA Game Hub for Ashfall 3D.
## Connects directly to live gameplay state across 4 Primary Modes (RPG, Adventures, Main Quest, Story)
## plus the Season 1 Dashboard, Biome Browser, Crafting Workbench, Story Codex, and 3D Hero Preview.
## Zero hardcoded demo counters, zero pay-to-win mechanics, responsive across 720p to 4K/ultrawide.

var game

var primary_tab: int = 0 # 0 RPG, 1 Adventures, 2 Main Quest, 3 Story, 4 Season
var adv_sub: int = 0 # 0 World Events, 1 Dungeons, 2 Bounties, 3 Elite Hunts, 4 World Bosses, 5 Biomes
var quest_cat: int = 0 # 0 All, 1 Main, 2 Seasonal, 3 Regional, 4 Class, 5 Bounties, 6 Endgame
var story_sub: int = 0 # 0 14-Act Timeline, 1 Season 1 Story, 2 Story Codex
var season_sub: int = 0 # 0 Overview & Relics, 1 7-Chapter Journey, 2 100-Tier Track, 3 Objectives, 4 Roadmap & Archive
var rpg_sub: int = 0 # 0 Hero & Gear, 1 Crafting, 2 Cosmetics & Titles, 3 Endgame

var selected_act: int = 1
var selected_quest_id: String = ""
var track_page: int = 0 # 0..9 (10 tiers per page across 100 free tiers)
var scroll_off: int = 0
var status_banner: String = ""
var status_col: Color = UITheme.GOLD_HI
var _hover_pos: Vector2 = Vector2.ZERO
var _click_zones: Array = [] # [{rect: Rect2, action: String, arg: Variant}]

# Embedded live 3D Character Preview stage (shown on RPG tab)
var _vp_box: SubViewportContainer = null
var _vp: SubViewport = null
var _stage_root: Node3D = null
var _preview_rig: Rig3D = null
var _preview_sig: String = ""
var _spin_t: float = 0.0

const PRIMARY_LABELS: Array = ["RPG", "ADVENTURES", "MAIN QUEST", "STORY", "SEASON"]
const LEFT_ITEMS: Array = [
	{"id": "home", "label": "Hub Home"},
	{"id": "character", "label": "Character [U]"},
	{"id": "inventory", "label": "Inventory [I]"},
	{"id": "skills", "label": "Skills [J]"},
	{"id": "builds", "label": "Swap Build [T]"},
	{"id": "crafting", "label": "Crafting"},
	{"id": "trade", "label": "Co-Op / Trade [N]"},
	{"id": "rankings", "label": "Rankings [L]"},
	{"id": "season", "label": "Season 1"},
]


func _ready() -> void:
	Art.ensure_loaded()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_3d_preview()


func _build_3d_preview() -> void:
	_vp_box = SubViewportContainer.new()
	_vp_box.stretch = true
	_vp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp_box.visible = false
	add_child(_vp_box)

	_vp = SubViewport.new()
	_vp.size = Vector2i(260, 320)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vp_box.add_child(_vp)

	_stage_root = Node3D.new()
	_vp.add_child(_stage_root)
	var env_n := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.07, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.40, 0.48)
	env.ambient_light_energy = 1.2
	env_n.environment = env
	_stage_root.add_child(env_n)

	var cam := Camera3D.new()
	cam.fov = 38.0
	_stage_root.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.65, 3.8), Vector3(0.0, 1.05, 0.0), Vector3.UP)

	var key_l := OmniLight3D.new()
	key_l.position = Vector3(2.4, 3.2, 3.0)
	key_l.light_color = Color(1.0, 0.86, 0.66)
	key_l.light_energy = 2.6
	key_l.omni_range = 12.0
	_stage_root.add_child(key_l)

	var rim_l := OmniLight3D.new()
	rim_l.position = Vector3(-2.6, 2.2, -1.8)
	rim_l.light_color = Color(0.95, 0.36, 0.16)
	rim_l.light_energy = 2.2
	rim_l.omni_range = 10.0
	_stage_root.add_child(rim_l)

	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 1.15; pm.bottom_radius = 1.32; pm.height = 0.24
	ped.mesh = pm; ped.position = Vector3(0.0, -0.12, 0.0)
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.16, 0.14, 0.19); pmat.metallic = 0.45; pmat.roughness = 0.55
	ped.material_override = pmat
	_stage_root.add_child(ped)


func _sync_preview_rig() -> void:
	if _stage_root == null or game == null or game.player == null:
		return
	var p = game.player
	var sig: String = "%s|%s|%s|%s" % [p.cls_id, str(p.appearance), p.equipped_mount if p.mounted else "", str(p.equipment.get("weapon", {}))]
	if sig == _preview_sig and _preview_rig != null:
		return
	_preview_sig = sig
	if _preview_rig != null and is_instance_valid(_preview_rig):
		_preview_rig.queue_free()
	_preview_rig = Rig3D.new()
	_preview_rig.build_hero(p.cls_id, p.appearance)
	if p.mounted and p.equipped_mount != "":
		_preview_rig.set_mount(p.equipped_mount)
	_preview_rig.apply_equipment_visuals(p.equipment)
	_stage_root.add_child(_preview_rig)


func open(start_tab: int = -1) -> void:
	if game == null or game.player == null:
		return
	if start_tab >= 0:
		primary_tab = clampi(start_tab, 0, PRIMARY_LABELS.size() - 1)
	if game.has_method("close_all_modals"):
		game.close_all_modals(self)
	game.stop_player_move()
	selected_act = clampi(game.floor_n, 1, Story.ACTS.size())
	if game.quest_mgr != null and selected_quest_id == "":
		selected_quest_id = game.quest_mgr.tracked_quest_id
	if game.event_mgr != null:
		game.event_mgr.refresh_schedule()
	status_banner = ""
	scroll_off = 0
	visible = true
	_sync_preview_rig()
	queue_redraw()


func close() -> void:
	visible = false
	if _vp_box != null:
		_vp_box.visible = false


func toggle(start_tab: int = -1) -> void:
	if visible and (start_tab < 0 or start_tab == primary_tab):
		close()
	else:
		open(start_tab)


func _frame_rect() -> Rect2:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = clampf(vp.x - 44.0, 960.0, 1460.0)
	var h: float = clampf(vp.y - 36.0, 620.0, 880.0)
	if vp.x < 1004.0:
		w = vp.x - 16.0
	if vp.y < 656.0:
		h = vp.y - 16.0
	return Rect2(((vp - Vector2(w, h)) * 0.5).floor(), Vector2(w, h))


func _process(delta: float) -> void:
	if not visible:
		if _vp_box != null:
			_vp_box.visible = false
		return
	_spin_t += delta
	if _preview_rig != null and is_instance_valid(_preview_rig):
		_preview_rig.rotation.y = sin(_spin_t * 0.65) * 0.55
		_preview_rig.animate(delta, "idle", 0.0, 0.0)
	var show_3d: bool = (primary_tab == 0 and rpg_sub == 0 and game != null and game.player != null)
	if _vp_box != null:
		_vp_box.visible = show_3d
		if show_3d:
			var fr: Rect2 = _frame_rect()
			var cx: float = fr.position.x + 172.0 + 14.0
			var cy: float = fr.position.y + 114.0 + 44.0
			var pw: float = clampf((fr.size.x - 200.0) * 0.28, 200.0, 290.0)
			var ph: float = clampf(fr.size.y - 250.0, 240.0, 390.0)
			_vp_box.position = Vector2(cx, cy)
			_vp_box.size = Vector2(pw, ph)
	queue_redraw()


func _add_click(r: Rect2, action: String, arg = null) -> void:
	_click_zones.append({"rect": r, "action": action, "arg": arg})


func _set_status(msg: String, ok: bool = true) -> void:
	status_banner = msg
	status_col = UITheme.EMERALD if ok else UITheme.EMBER_RED
	if game != null and game.sfx != null:
		game.sfx.play("click" if ok else "hurt", -4.0)
	if game != null and game.hud != null:
		game.hud.log_msg(msg, status_col)


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_hover_pos = event.position
		return
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_off = mini(scroll_off + 1, 20)
			queue_redraw()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_off = maxi(scroll_off - 1, 0)
			queue_redraw()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			for i in range(_click_zones.size() - 1, -1, -1):
				var cz: Dictionary = _click_zones[i]
				if (cz["rect"] as Rect2).has_point(event.position):
					_exec_action(String(cz["action"]), cz["arg"])
					queue_redraw()
					return


func _exec_action(act: String, arg) -> void:
	if game == null:
		return
	match act:
		"close":
			close()
		"primary_tab":
			primary_tab = int(arg)
			scroll_off = 0
			_sync_preview_rig()
		"left_nav":
			match String(arg):
				"home":
					primary_tab = 0; rpg_sub = 0
				"character":
					close(); game.stats_ui.toggle()
				"inventory":
					close(); game.inv.toggle()
				"skills":
					close(); game.skills_ui.toggle()
				"builds":
					if game.player != null:
						game.player.swap_build()
						_set_status("Swapped build to %s!" % game.player.build["name"], true)
				"crafting":
					primary_tab = 0; rpg_sub = 1
				"trade":
					close(); game.mp_ui.open()
				"rankings":
					close(); game.rankings_ui.open()
				"season":
					primary_tab = 4; season_sub = 0
		"top_mp":
			close(); game.mp_ui.open()
		"top_rank":
			close(); game.rankings_ui.open()
		"top_settings":
			close(); game.settings_ui.toggle()
		"rpg_sub":
			rpg_sub = int(arg); scroll_off = 0
		"open_wardrobe":
			close(); game.creator_ui.open_wardrobe()
		"swap_build_idx":
			if game.player != null:
				game.player.apply_build(int(arg), true)
				_set_status("Active Build: %s" % game.player.build["name"], true)
		"craft_recipe":
			var res_c: Dictionary = game.craft_recipe(String(arg))
			_set_status(String(res_c["msg"]), bool(res_c["ok"]))
		"equip_title":
			game.active_title = String(arg)
			game.save_all(false)
			_set_status("Active Title: %s" % game.active_title, true)
		"equip_mount":
			if game.player != null:
				game.player.equip_mount(String(arg), true)
				_sync_preview_rig()
				_set_status("Mounted %s!" % Data.MOUNTS[String(arg)]["name"], true)
		"equip_pet":
			if game.player != null:
				game.player.equip_pet(String(arg))
				_set_status("Companion Pet: %s!" % Data.PETS[String(arg)]["name"], true)
		"adv_sub":
			adv_sub = int(arg); scroll_off = 0
		"join_event":
			if game.event_mgr != null:
				var er: Dictionary = game.event_mgr.join_event(String(arg))
				_set_status(String(er["msg"]), bool(er["ok"]))
				if bool(er["ok"]):
					close()
		"launch_adv":
			var ar: Dictionary = AdventureMgr.launch_activity(arg, game)
			_set_status(String(ar["msg"]), bool(ar["ok"]))
			if bool(ar["ok"]):
				close()
		"travel_biome":
			var b: BiomeDef = Biomes.get_by_id(String(arg))
			if b != null:
				if not Biomes.is_unlocked(b, game.completed_acts, game.campaign_skipped, game.player.level):
					_set_status("Locked: %s" % b.discovery_req, false)
				else:
					close()
					game.warp_to_biome(b.id, maxi(game.floor_n, b.min_level / 2 + 1))
		"quest_cat":
			quest_cat = int(arg); scroll_off = 0
		"select_quest":
			selected_quest_id = String(arg)
		"accept_quest":
			if game.quest_mgr != null and game.quest_mgr.accept_quest(String(arg), true):
				selected_quest_id = String(arg)
				_set_status("Quest accepted and tracked.", true)
		"track_quest":
			if game.quest_mgr != null:
				game.quest_mgr.tracked_quest_id = String(arg)
				selected_quest_id = String(arg)
				_set_status("Now tracking quest.", true)
		"abandon_quest":
			if game.quest_mgr != null and game.quest_mgr.abandon_quest(String(arg)):
				_set_status("Quest abandoned.", true)
		"claim_quest":
			if game.quest_mgr != null:
				var qr: Dictionary = game.quest_mgr.claim_reward(String(arg))
				_set_status(String(qr["msg"]), bool(qr["ok"]))
		"continue_quest":
			var qd: Dictionary = game.quest_mgr.definitions.get(String(arg), {}) if game.quest_mgr != null else {}
			if not qd.is_empty():
				game.quest_mgr.tracked_quest_id = String(arg)
				var bid_q: String = String(qd.get("biome_id", "crypt"))
				var act_n: int = int(qd.get("act_id", 0))
				close()
				if act_n > 0:
					game.warp_to_floor(act_n, int(qd.get("biome_idx", act_n - 1)))
				else:
					game.warp_to_biome(bid_q, maxi(game.floor_n, int(qd.get("rec_level", 1)) / 2 + 1))
		"story_sub":
			story_sub = int(arg); scroll_off = 0
		"select_act":
			selected_act = int(arg)
		"play_act":
			var an: int = int(arg)
			if an > 1 and not game.campaign_skipped and not game.completed_acts.has(an - 1) and game.highest_floor < an:
				_set_status("Complete Act %d first to unlock Act %d." % [an - 1, an], false)
			else:
				close()
				game.warp_to_floor(an, an - 1)
		"replay_cinematic":
			var an2: int = int(arg)
			close()
			if game.cinematic_mgr != null:
				game.cinematic_mgr.play_act_cinematic(an2, "intro", true)
		"season_sub":
			season_sub = int(arg); scroll_off = 0
		"vaelkor_fight":
			if game.realm_type != "seasonal":
				_set_status("Create a Season 1 Hero to challenge Vaelkor, the Ashen Sovereign!", false)
			else:
				close()
				game.enter_vaelkor_arena()
		"upgrade_relic":
			if game.season_mgr != null:
				var rr: Dictionary = game.season_mgr.upgrade_relic(String(arg))
				_set_status(String(rr["msg"]), bool(rr["ok"]))
		"equip_relic":
			if game.season_mgr != null:
				var er2: Dictionary = game.season_mgr.equip_relic(String(arg))
				_set_status(String(er2["msg"]), bool(er2["ok"]))
		"claim_chapter":
			if game.season_mgr != null:
				var cr: Dictionary = game.season_mgr.claim_journey_chapter(int(arg))
				_set_status(String(cr["msg"]), bool(cr["ok"]))
		"track_page":
			track_page = clampi(int(arg), 0, 9)
		"claim_tier":
			if game.season_mgr != null:
				var tr: Dictionary = game.season_mgr.claim_track_tier(int(arg))
				_set_status(String(tr["msg"]), bool(tr["ok"]))
		"claim_obj":
			if game.season_mgr != null:
				var pair: Array = arg
				var or2: Dictionary = game.season_mgr.claim_objective(String(pair[0]), pair[1])
				_set_status(String(or2["msg"]), bool(or2["ok"]))
		"rollover_season":
			if game.season_mgr != null:
				var ror: Dictionary = game.season_mgr.execute_season_rollover(SeasonMgr.ACTIVE_SEASON_ID, false)
				_set_status(String(ror["msg"]), bool(ror["ok"]))
		"restore_archived":
			var res_a: Dictionary = SeasonMgr.restore_archived_hero(int(arg))
			_set_status(String(res_a["msg"]), bool(res_a["ok"]))


func _draw() -> void:
	if not visible or game == null or game.player == null:
		return
	_click_zones.clear()
	var vp: Vector2 = get_viewport_rect().size
	# Full-screen gothic scrim
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.015, 0.012, 0.022, 0.80))
	var fr: Rect2 = _frame_rect()
	UITheme.panel(self, fr, UITheme.BG_VOID, UITheme.GOLD_DIM, UITheme.GOLD_HI)

	_draw_top_bar(fr)
	_draw_left_nav(fr)
	_draw_primary_tabs(fr)

	var content := Rect2(fr.position.x + 172.0, fr.position.y + 114.0, fr.size.x - 186.0, fr.size.y - 146.0)
	match primary_tab:
		0: _draw_rpg_tab(content)
		1: _draw_adventures_tab(content)
		2: _draw_main_quest_tab(content)
		3: _draw_story_tab(content)
		4: _draw_season_tab(content)

	# Bottom live status feedback bar
	var bot := Rect2(fr.position.x + 172.0, fr.end.y - 26.0, fr.size.x - 186.0, 20.0)
	var btxt: String = status_banner if status_banner != "" else "ASHFALL 3D v%s · Realm: %s · Weather: %s (%s %s) · Scroll wheel to browse lists" % [
		Settings.game_version,
		"SEASON 1 (THE ASHEN CURSE)" if game.realm_type == "seasonal" else "ETERNAL REALM",
		game.weather_mgr.get_weather_def()["name"] if game.weather_mgr != null else "Clear",
		game.weather_mgr.time_of_day_string() if game.weather_mgr != null else "12:00",
		WeatherMgr.ENV_SEASON_NAMES.get(game.weather_mgr.env_season, "Autumn") if game.weather_mgr != null else "Autumn",
	]
	UITheme.text(self, Vector2(bot.position.x + 4, bot.position.y + 14), btxt, 12, status_col if status_banner != "" else UITheme.TEXT_MUTED)


func _draw_top_bar(fr: Rect2) -> void:
	var p = game.player
	var bar_r := Rect2(fr.position.x + 6, fr.position.y + 6, fr.size.x - 12, 62.0)
	draw_rect(bar_r, Color(0.06, 0.052, 0.075, 0.96))
	draw_line(Vector2(bar_r.position.x, bar_r.end.y), Vector2(bar_r.end.x, bar_r.end.y), UITheme.GOLD_DIM, 1.5)

	# Portrait
	var pr := Rect2(bar_r.position.x + 8, bar_r.position.y + 6, 50, 50)
	draw_rect(pr.grow(1.5), UITheme.GOLD_HI)
	var ptex: Texture2D = Art.portraits.get(p.cls_id, null)
	if ptex != null:
		draw_texture_rect(ptex, pr, false)
	else:
		draw_rect(pr, Data.CLASSES[p.cls_id]["color"])

	# Hero Identity, Title & Live XP
	var hx: float = pr.end.x + 12.0
	var cname: String = String(Data.CLASSES[p.cls_id]["name"])
	UITheme.text(self, Vector2(hx, bar_r.position.y + 22), "%s  ·  Lv %d %s" % [p.hero_name, p.level, cname], 16, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true, true)
	UITheme.text(self, Vector2(hx, bar_r.position.y + 39), "<%s>  ·  DPS %.0f · HP %.0f · Armor %.0f" % [game.active_title, p.avg_damage() * p.aspd_mult(), p.max_hp, p.armor()], 12, UITheme.TEXT_MUTED)
	UITheme.bar(self, Rect2(hx, bar_r.position.y + 45, 220, 12), p.xp / maxf(1.0, p.xp_next), Color(0.76, 0.56, 0.20), "XP %d / %d" % [int(p.xp), int(p.xp_next)], 10)

	# Live Currencies & Realm Pill
	var cx: float = hx + 238.0
	var is_s: bool = game.realm_type == "seasonal"
	UITheme.pill(self, Rect2(cx, bar_r.position.y + 8, 128, 22), "S1 · ASHEN CURSE" if is_s else "ETERNAL REALM", UITheme.EMBER_RED if is_s else UITheme.GOLD_HI, 10)
	if game.season_mgr != null:
		UITheme.text(self, Vector2(cx, bar_r.position.y + 48), "Season Ends: %s" % game.season_mgr.countdown_text(), 11, UITheme.TEXT_MUTED)

	var cur_x: float = cx + 142.0
	UITheme.text(self, Vector2(cur_x, bar_r.position.y + 24), "Gold: %d" % p.gold, 13, Color(1.0, 0.84, 0.34), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	UITheme.text(self, Vector2(cur_x, bar_r.position.y + 44), "Crystals: %d" % p.crystals, 13, UITheme.CYAN_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	if is_s:
		UITheme.text(self, Vector2(cur_x + 108, bar_r.position.y + 24), "Cinders: %d" % int(game.seasonal_data.get("ashen_cinders", 0)), 13, UITheme.EMBER_RED, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		UITheme.text(self, Vector2(cur_x + 108, bar_r.position.y + 44), "Shards: %d" % int(game.seasonal_data.get("scorched_shards", 0)), 13, Color(1.0, 0.66, 0.24), HORIZONTAL_ALIGNMENT_LEFT, -1, true)

	# Right Utility Buttons (MP, Rankings, Settings, Close)
	var bx: float = bar_r.end.x - 40.0
	var close_r := Rect2(bx, bar_r.position.y + 14, 34, 34)
	UITheme.button(self, close_r, "X", false, close_r.has_point(_hover_pos), UITheme.EMBER_RED, false, 15)
	_add_click(close_r, "close")

	var set_r := Rect2(bx - 76, bar_r.position.y + 16, 70, 30)
	UITheme.button(self, set_r, "Opts [O]", false, set_r.has_point(_hover_pos), UITheme.GOLD_HI, false, 11)
	_add_click(set_r, "top_settings")

	var rnk_r := Rect2(bx - 152, bar_r.position.y + 16, 70, 30)
	UITheme.button(self, rnk_r, "Rank [L]", false, rnk_r.has_point(_hover_pos), UITheme.GOLD_HI, false, 11)
	_add_click(rnk_r, "top_rank")

	var mp_r := Rect2(bx - 228, bar_r.position.y + 16, 70, 30)
	UITheme.button(self, mp_r, "Co-Op", false, mp_r.has_point(_hover_pos), UITheme.CYAN_HI, false, 11)
	_add_click(mp_r, "top_mp")


func _draw_left_nav(fr: Rect2) -> void:
	var nav_r := Rect2(fr.position.x + 8, fr.position.y + 74, 154.0, fr.size.y - 84.0)
	draw_rect(nav_r, Color(0.042, 0.036, 0.055, 0.96))
	draw_line(Vector2(nav_r.end.x, nav_r.position.y), Vector2(nav_r.end.x, nav_r.end.y), UITheme.GOLD_DIM, 1.2)
	UITheme.text(self, Vector2(nav_r.position.x + 12, nav_r.position.y + 22), "SANCTUARY", 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true, true)

	var y: float = nav_r.position.y + 34.0
	for item in LEFT_ITEMS:
		var br := Rect2(nav_r.position.x + 8, y, nav_r.size.x - 16, 34.0)
		var is_act: bool = (item["id"] == "home" and primary_tab == 0 and rpg_sub == 0) or (item["id"] == "crafting" and primary_tab == 0 and rpg_sub == 1) or (item["id"] == "season" and primary_tab == 4)
		UITheme.button(self, br, String(item["label"]), is_act, br.has_point(_hover_pos), UITheme.EMBER_RED if item["id"] == "season" else UITheme.GOLD_HI, false, 12)
		_add_click(br, "left_nav", item["id"])
		y += 40.0

	# Current Biome & Difficulty Summary at bottom-left
	var by: float = nav_r.end.y - 84.0
	draw_line(Vector2(nav_r.position.x + 8, by), Vector2(nav_r.end.x - 8, by), UITheme.BORDER_IRON, 1.0)
	var bdef: BiomeDef = Biomes.get_by_theme_idx(game.dungeon.theme_idx) if game.dungeon != null else Biomes.get_by_id("crypt")
	UITheme.text(self, Vector2(nav_r.position.x + 10, by + 18), "CURRENT REGION", 10, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	UITheme.text(self, Vector2(nav_r.position.x + 10, by + 35), bdef.name if bdef != null else "Sanctuary", 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, nav_r.size.x - 18, true)
	var dif: Dictionary = Data.get_difficulty(game.story_difficulty)
	UITheme.text(self, Vector2(nav_r.position.x + 10, by + 53), "Diff: %s · Fl %d" % [dif["name"], game.floor_n], 11, dif["color"])
	UITheme.text(self, Vector2(nav_r.position.x + 10, by + 70), "Acts: %d / %d" % [game.completed_acts.size(), Story.ACTS.size()], 11, UITheme.EMERALD)


func _draw_primary_tabs(fr: Rect2) -> void:
	var tx: float = fr.position.x + 172.0
	var ty: float = fr.position.y + 74.0
	var tw: float = (fr.size.x - 186.0 - 24.0) / float(PRIMARY_LABELS.size())
	for i in PRIMARY_LABELS.size():
		var r := Rect2(tx + i * (tw + 6.0), ty, tw, 32.0)
		var acc: Color = UITheme.EMBER_RED if i == 4 else UITheme.GOLD_HI
		UITheme.button(self, r, PRIMARY_LABELS[i], primary_tab == i, r.has_point(_hover_pos), acc, false, 13)
		_add_click(r, "primary_tab", i)


# ------------------------------------------------------------------ TAB 0: RPG HUB
func _draw_rpg_tab(c: Rect2) -> void:
	var subs: Array = ["Hero & Build", "Regional Crafting", "Mounts, Pets & Titles", "Endgame Progress"]
	for i in subs.size():
		var sr := Rect2(c.position.x + i * 166.0, c.position.y + 2, 160.0, 28.0)
		UITheme.button(self, sr, subs[i], rpg_sub == i, sr.has_point(_hover_pos), UITheme.GOLD_HI, false, 12)
		_add_click(sr, "rpg_sub", i)
	var body := Rect2(c.position.x, c.position.y + 38.0, c.size.x, c.size.y - 40.0)
	match rpg_sub:
		0: _draw_rpg_hero(body)
		1: _draw_rpg_crafting(body)
		2: _draw_rpg_cosmetics(body)
		3: _draw_rpg_endgame(body)


func _draw_rpg_hero(body: Rect2) -> void:
	var p = game.player
	var pw: float = clampf(body.size.x * 0.28, 200.0, 290.0)
	# Left 3D turntable frame (SubViewport renders directly over this rect!)
	var stage_r := Rect2(body.position.x + 8, body.position.y + 4, pw + 12, body.size.y - 54)
	UITheme.panel(self, stage_r, Color(0.04, 0.035, 0.06, 0.96), UITheme.GOLD_DIM, UITheme.GOLD_HI)
	var wr_btn := Rect2(stage_r.position.x + 8, stage_r.end.y + 8, stage_r.size.x - 16, 32)
	UITheme.button(self, wr_btn, "3D Wardrobe & Appearance [K]", false, wr_btn.has_point(_hover_pos), UITheme.GOLD_HI, false, 12)
	_add_click(wr_btn, "open_wardrobe")

	# Right: Character Stats, Builds & Equipment Overview
	var rx: float = stage_r.end.x + 14.0
	var rw: float = body.end.x - rx - 6.0
	var stat_r := Rect2(rx, body.position.y + 4, rw, 148.0)
	UITheme.panel(self, stat_r, UITheme.BG_CARD)
	UITheme.text(self, Vector2(stat_r.position.x + 14, stat_r.position.y + 22), "LIVE COMBAT PROFILE · %s" % Data.CLASSES[p.cls_id]["name"].to_upper(), 14, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true, true)
	var power_sc: int = Rankings.compute_score({
		"level": p.level, "highest_floor": game.highest_floor, "acts_cleared": game.completed_acts.size(),
		"world_boss_kills": game.world_boss_kills, "kills": game.kills, "difficulty": game.story_difficulty,
		"duel_wins": p.duel_wins, "elo": p.elo_rating, "duel_best_streak": p.duel_best_streak,
	})
	var stats_lines: Array = [
		"Power Score: %d  ·  Kills: %d  ·  World Bosses: %d" % [power_sc, game.kills, game.world_boss_kills],
		"Damage: %.0f (x%.2f)  ·  Crit: %.1f%% (x%.2f)  ·  Atk Spd: x%.2f" % [p.avg_damage(), p.dmg_mult(), p.crit_chance() * 100.0, p.crit_mult(), p.aspd_mult()],
		"Max Life: %.0f  ·  Armor: %.0f  ·  Move Spd: %.1f  ·  %s: %.0f" % [p.max_hp, p.armor(), p.move_speed(), Data.CLASSES[p.cls_id]["res_name"], p.max_res],
		"Unspent Points: %d Attribute Pts · %d Skill Pts  ·  Strict Legendary Drop Rate: 1.0%%" % [p.stat_points, p.skill_points],
	]
	for si in stats_lines.size():
		UITheme.text(self, Vector2(stat_r.position.x + 14, stat_r.position.y + 48 + si * 22), stats_lines[si], 13, UITheme.TEXT_MAIN if si < 2 else UITheme.TEXT_MUTED)

	# Build Selector (live swap between both Meta Builds)
	var bld_r := Rect2(rx, stat_r.end.y + 10, rw, 118.0)
	UITheme.panel(self, bld_r, UITheme.BG_CARD)
	UITheme.text(self, Vector2(bld_r.position.x + 14, bld_r.position.y + 22), "CLASS META BUILDS (INSTANT SWAP)", 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var builds: Array = Data.CLASSES[p.cls_id]["builds"]
	var bw: float = (bld_r.size.x - 36.0) * 0.5
	for bi in builds.size():
		var bd: Dictionary = builds[bi]
		var br := Rect2(bld_r.position.x + 14 + bi * (bw + 8.0), bld_r.position.y + 32, bw, 74.0)
		var is_cur: bool = (p.build_idx == bi)
		UITheme.button(self, br, "", is_cur, br.has_point(_hover_pos), UITheme.EMBER_RED if is_cur else UITheme.GOLD_HI)
		UITheme.text(self, Vector2(br.position.x + 10, br.position.y + 22), "%s [%s]%s" % [bd["name"], bd["tier"], " · ACTIVE" if is_cur else ""], 13, UITheme.GOLD_HI if is_cur else UITheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 16, true)
		UITheme.multiline(self, Vector2(br.position.x + 10, br.position.y + 42), String(bd["passive"]), 11, UITheme.TEXT_MUTED, br.size.x - 18, 2)
		_add_click(br, "swap_build_idx", bi)

	# Equipped Gear Summary + Direct Launchers
	var eq_r := Rect2(rx, bld_r.end.y + 10, rw, body.end.y - bld_r.end.y - 16)
	UITheme.panel(self, eq_r, UITheme.BG_CARD)
	UITheme.text(self, Vector2(eq_r.position.x + 14, eq_r.position.y + 22), "EQUIPPED GEAR (%d / %d BAG)" % [p.bag.size(), Player3D.BAG_SIZE], 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var gx: float = eq_r.position.x + 14.0
	var gy: float = eq_r.position.y + 34.0
	var col_w: float = (eq_r.size.x - 36.0) * 0.5
	for si in Items.SLOTS.size():
		var sl: String = Items.SLOTS[si]
		var it = p.equipment.get(sl, null)
		var row_r := Rect2(gx + (si % 2) * (col_w + 8.0), gy + int(si / 2) * 32.0, col_w, 28.0)
		draw_rect(row_r, Color(0.05, 0.045, 0.068, 0.92))
		var rcol: Color = Items.RARITY_COLORS[int(it["rarity"])] if it is Dictionary else UITheme.TEXT_MUTED
		var nm: String = "%s: %s (iLv %d)" % [Items.SLOT_LABEL[sl], it["name"], int(it["ilvl"])] if it is Dictionary else "%s: Empty" % Items.SLOT_LABEL[sl]
		UITheme.text(self, Vector2(row_r.position.x + 8, row_r.position.y + 19), nm, 12, rcol, HORIZONTAL_ALIGNMENT_LEFT, row_r.size.x - 12, it is Dictionary)


func _draw_rpg_crafting(body: Rect2) -> void:
	# Left: Regional Material Stockpile; Right: Working Crafting Recipes
	var lw: float = body.size.x * 0.34
	var mat_r := Rect2(body.position.x + 4, body.position.y + 4, lw, body.size.y - 8)
	UITheme.panel(self, mat_r, UITheme.BG_CARD)
	UITheme.text(self, Vector2(mat_r.position.x + 14, mat_r.position.y + 24), "REGIONAL & SEASONAL MATERIALS", 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var my: float = mat_r.position.y + 40.0
	for mid in Biomes.MATERIALS.keys():
		if my + 24 > mat_r.end.y - 8:
			break
		var md: Dictionary = Biomes.MATERIALS[mid]
		var amt: int = int(game.materials.get(mid, 0))
		UITheme.text(self, Vector2(mat_r.position.x + 14, my + 16), "%s" % md["name"], 12, md["col"], HORIZONTAL_ALIGNMENT_LEFT, mat_r.size.x - 74, true)
		UITheme.text(self, Vector2(mat_r.end.x - 56, my + 16), "x%d" % amt, 12, UITheme.TEXT_MAIN if amt > 0 else UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 44, true)
		my += 27.0

	var rec_r := Rect2(mat_r.end.x + 12, body.position.y + 4, body.end.x - mat_r.end.x - 16, body.size.y - 8)
	UITheme.panel(self, rec_r, UITheme.BG_CARD)
	UITheme.text(self, Vector2(rec_r.position.x + 14, rec_r.position.y + 24), "SANCTUARY WORKBENCH & MASTERWORK CRAFTING", 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var ry: float = rec_r.position.y + 40.0
	for rec in Biomes.CRAFT_RECIPES:
		if ry + 78 > rec_r.end.y - 6:
			break
		var rr := Rect2(rec_r.position.x + 12, ry, rec_r.size.x - 24, 72.0)
		draw_rect(rr, Color(0.055, 0.048, 0.072, 0.94))
		draw_rect(rr, UITheme.BORDER_IRON, false, 1.0)
		UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 20), String(rec["name"]), 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 150, true)
		UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 39), String(rec["desc"]), 11, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 150)
		var cost_parts: Array = ["%dg" % int(rec["gold"])]
		var can_craft: bool = game.player.gold >= int(rec["gold"])
		for mk in (rec["mats"] as Dictionary).keys():
			var need: int = int(rec["mats"][mk])
			var have: int = int(game.materials.get(mk, 0))
			if have < need:
				can_craft = false
			cost_parts.append("%s %d/%d" % [Biomes.material_name(String(mk)), have, need])
		UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 58), "Cost: " + " · ".join(cost_parts), 11, UITheme.EMERALD if can_craft else UITheme.EMBER_RED)
		var cb := Rect2(rr.end.x - 118, rr.position.y + 18, 106, 34)
		UITheme.button(self, cb, "CRAFT", false, cb.has_point(_hover_pos), UITheme.GOLD_HI, not can_craft, 12)
		if can_craft:
			_add_click(cb, "craft_recipe", rec["id"])
		ry += 80.0


func _draw_rpg_cosmetics(body: Rect2) -> void:
	var p = game.player
	var cw: float = (body.size.x - 20.0) / 3.0
	# Col 1: Titles
	var r1 := Rect2(body.position.x + 4, body.position.y + 4, cw, body.size.y - 8)
	UITheme.panel(self, r1, UITheme.BG_CARD)
	UITheme.text(self, Vector2(r1.position.x + 12, r1.position.y + 24), "UNLOCKED TITLES (%d)" % game.unlocked_titles.size(), 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var ty: float = r1.position.y + 38.0
	for t_s in game.unlocked_titles:
		if ty + 32 > r1.end.y - 8:
			break
		var br := Rect2(r1.position.x + 10, ty, r1.size.x - 20, 28)
		UITheme.button(self, br, String(t_s), game.active_title == String(t_s), br.has_point(_hover_pos), UITheme.GOLD_HI, false, 12)
		_add_click(br, "equip_title", String(t_s))
		ty += 33.0

	# Col 2: Owned Mounts
	var r2 := Rect2(r1.end.x + 6, body.position.y + 4, cw, body.size.y - 8)
	UITheme.panel(self, r2, UITheme.BG_CARD)
	UITheme.text(self, Vector2(r2.position.x + 12, r2.position.y + 24), "MOUNTS (%d / %d)" % [p.owned_mounts.size(), Data.MOUNT_ORDER.size()], 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var my: float = r2.position.y + 38.0
	for mid in Data.MOUNT_ORDER:
		if my + 36 > r2.end.y - 8:
			break
		var owned: bool = p.owned_mounts.has(mid)
		var br := Rect2(r2.position.x + 10, my, r2.size.x - 20, 32)
		var lbl: String = Data.MOUNTS[mid]["name"] + (" [EQUIPPED]" if p.equipped_mount == mid else (" [RIDE]" if owned else " [LOCKED]"))
		UITheme.button(self, br, lbl, p.equipped_mount == mid, br.has_point(_hover_pos), UITheme.GOLD_HI, not owned, 11)
		if owned:
			_add_click(br, "equip_mount", mid)
		my += 38.0

	# Col 3: Owned Pets & Seasonal Cosmetics
	var r3 := Rect2(r2.end.x + 6, body.position.y + 4, cw, body.size.y - 8)
	UITheme.panel(self, r3, UITheme.BG_CARD)
	UITheme.text(self, Vector2(r3.position.x + 12, r3.position.y + 24), "PETS & COSMETICS (%d)" % (p.owned_pets.size() + game.unlocked_cosmetics.size()), 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var py: float = r3.position.y + 38.0
	for pid in Data.PET_ORDER:
		if py + 32 > r3.end.y - 90:
			break
		var owned_p: bool = p.owned_pets.has(pid)
		var br := Rect2(r3.position.x + 10, py, r3.size.x - 20, 28)
		var lbl: String = Data.PETS[pid]["name"] + (" [ACTIVE]" if p.equipped_pet == pid else (" [SUMMON]" if owned_p else " [LOCKED]"))
		UITheme.button(self, br, lbl, p.equipped_pet == pid, br.has_point(_hover_pos), UITheme.CYAN_HI, not owned_p, 11)
		if owned_p:
			_add_click(br, "equip_pet", pid)
		py += 33.0
	UITheme.text(self, Vector2(r3.position.x + 12, r3.end.y - 68), "Seasonal Cosmetics Unlocked: %d" % game.unlocked_cosmetics.size(), 12, UITheme.EMBER_RED, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	UITheme.text(self, Vector2(r3.position.x + 12, r3.end.y - 46), "Earned via Free 100-Tier Season Track.", 11, UITheme.TEXT_MUTED)


func _draw_rpg_endgame(body: Rect2) -> void:
	var eg: Dictionary = game.endgame_data
	var r := Rect2(body.position.x + 4, body.position.y + 4, body.size.x - 8, body.size.y - 8)
	UITheme.panel(self, r, UITheme.BG_CARD)
	UITheme.text(self, Vector2(r.position.x + 16, r.position.y + 26), "ENDGAME PROGRESSION & CHALLENGES", 15, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true, true)
	var rows: Array = [
		["Highest Dungeon / Abyss Floor", "Floor %d (Endless Abyss Tier %d)" % [game.highest_floor, int(eg.get("abyss_floor", 1))]],
		["Seasonal Nightmare Dungeon Tier", "Tier %d" % int(eg.get("nightmare_tier", 1))],
		["Ascension Trial Rank", "Rank %d" % int(eg.get("ascension_rank", 0))],
		["Colossal World Boss Titans Slain", "%d Titans defeated" % game.world_boss_kills],
		["Regional Expanded Bosses Slain", "%d / 8 Unique Regional Bosses" % (eg.get("regional_bosses_slain", []) as Array).size()],
		["Campaign Skip Eligibility (Account)", "UNLOCKED (All 14 Acts cleared)" if SeasonMgr.is_campaign_skip_unlocked() else "Clear all 14 Campaign Acts (%d/14)" % game.completed_acts.size()],
		["Loot Integrity Policy", "Strict 1.0% Legendary Drop Chance · Zero Pay-to-Win"],
	]
	for i in rows.size():
		var rr := Rect2(r.position.x + 16, r.position.y + 46 + i * 44, r.size.x - 32, 38)
		draw_rect(rr, Color(0.05, 0.045, 0.068, 0.92))
		UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 24), String(rows[i][0]), 13, UITheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 24), String(rows[i][1]), 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 24, true)


# ------------------------------------------------------------------ TAB 1: ADVENTURES & BIOMES
func _draw_adventures_tab(c: Rect2) -> void:
	# Top Featured Adventure Banner (driven live by EventMgr — Ashen Invasion when active!)
	var feat_h: float = 118.0
	var feat_r := Rect2(c.position.x + 2, c.position.y + 2, c.size.x - 4, feat_h)
	var fev: Dictionary = game.event_mgr.get_featured_event() if game.event_mgr != null else {}
	UITheme.panel(self, feat_r, Color(0.11, 0.048, 0.045, 0.96), UITheme.EMBER_RED, UITheme.GOLD_HI)
	if not fev.is_empty():
		var cd_s: String = game.event_mgr.format_countdown(fev)
		var elig: Dictionary = game.event_mgr.can_join_event(fev)
		var claimed_ev: bool = game.event_mgr.is_event_claimed(String(fev["instance_id"]))
		UITheme.pill(self, Rect2(feat_r.position.x + 14, feat_r.position.y + 10, 146, 22), "FEATURED ADVENTURE", UITheme.EMBER_RED, 10)
		UITheme.pill(self, Rect2(feat_r.position.x + 168, feat_r.position.y + 10, 126, 22), "ENDS IN " + cd_s, UITheme.GOLD_HI, 10)
		UITheme.text(self, Vector2(feat_r.position.x + 14, feat_r.position.y + 52), "%s  ·  %s (Lv %d+)" % [fev["name"], fev["biome_name"], int(fev["min_level"])], 17, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, feat_r.size.x - 210, true, true)
		UITheme.multiline(self, Vector2(feat_r.position.x + 14, feat_r.position.y + 74), String(fev["desc"]), 12, UITheme.TEXT_MAIN, feat_r.size.x - 210, 2)
		var jbtn := Rect2(feat_r.end.x - 178, feat_r.position.y + 38, 162, 42)
		var jlbl: String = "JOIN EVENT" if bool(elig["ok"]) else "LOCKED"
		if claimed_ev:
			jlbl = "REPLAY EVENT"
		UITheme.button(self, jbtn, jlbl, bool(elig["ok"]), jbtn.has_point(_hover_pos), UITheme.EMBER_RED, not bool(elig["ok"]), 14)
		if bool(elig["ok"]):
			_add_click(jbtn, "join_event", fev["instance_id"])
		else:
			UITheme.text(self, Vector2(jbtn.position.x, jbtn.end.y + 16), String(elig["reason"]), 10, UITheme.EMBER_RED, HORIZONTAL_ALIGNMENT_CENTER, jbtn.size.x)

	# Sub-navigation for Adventures
	var subs: Array = ["World Events", "Dungeons & Endgame", "Bounties", "Elite Hunts", "World Bosses", "Biomes & Regions"]
	var sw: float = (c.size.x - 30.0) / float(subs.size())
	for i in subs.size():
		var sr := Rect2(c.position.x + 2 + i * (sw + 5.0), feat_r.end.y + 8, sw, 28.0)
		UITheme.button(self, sr, subs[i], adv_sub == i, sr.has_point(_hover_pos), UITheme.GOLD_HI, false, 11)
		_add_click(sr, "adv_sub", i)

	var list_r := Rect2(c.position.x + 2, feat_r.end.y + 44, c.size.x - 4, c.end.y - feat_r.end.y - 48)
	UITheme.panel(self, list_r, UITheme.BG_CARD)

	if adv_sub == 0:
		# Live World Events from EventMgr
		var evs: Array = game.event_mgr.active_events if game.event_mgr != null else []
		var y: float = list_r.position.y + 12.0
		for ev in evs:
			if y + 72 > list_r.end.y - 6:
				break
			var er := Rect2(list_r.position.x + 12, y, list_r.size.x - 24, 66)
			draw_rect(er, Color(0.055, 0.048, 0.072, 0.94))
			draw_rect(er, ev["col"], false, 1.3)
			var el: Dictionary = game.event_mgr.can_join_event(ev)
			var cl: bool = game.event_mgr.is_event_claimed(String(ev["instance_id"]))
			UITheme.text(self, Vector2(er.position.x + 12, er.position.y + 22), "%s  ·  %s  ·  Timer %s" % [ev["name"], ev["biome_name"], game.event_mgr.format_countdown(ev)], 14, ev["col"], HORIZONTAL_ALIGNMENT_LEFT, er.size.x - 160, true)
			UITheme.text(self, Vector2(er.position.x + 12, er.position.y + 42), String(ev["desc"]), 11, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, er.size.x - 160)
			UITheme.text(self, Vector2(er.position.x + 12, er.position.y + 58), "Req: Lv %d+ %s · Status: %s" % [int(ev["min_level"]), "(Seasonal)" if ev["seasonal_only"] else "(All Realms)", "REWARD CLAIMED" if cl else String(el["reason"])], 10, UITheme.EMERALD if cl else UITheme.TEXT_MUTED)
			var jb := Rect2(er.end.x - 128, er.position.y + 16, 114, 34)
			UITheme.button(self, jb, "JOIN" if not cl else "REPLAY", false, jb.has_point(_hover_pos), ev["col"], not bool(el["ok"]), 12)
			if bool(el["ok"]):
				_add_click(jb, "join_event", ev["instance_id"])
			y += 74.0
	elif adv_sub == 5:
		# All 22 Biomes Browser (8 Expanded Regions shown first, then 14 Campaign Realms)
		var all_b: Array = Biomes.expanded_only() + Biomes.campaign_only()
		var cols: int = 2
		var cw: float = (list_r.size.x - 34.0) * 0.5
		var per_page: int = maxi(2, int((list_r.size.y - 24.0) / 76.0) * cols)
		var start_i: int = clampi(scroll_off * 2, 0, maxi(0, all_b.size() - per_page))
		for k in mini(per_page, all_b.size() - start_i):
			var b: BiomeDef = all_b[start_i + k]
			var bx: float = list_r.position.x + 12 + (k % cols) * (cw + 10.0)
			var by: float = list_r.position.y + 12 + int(k / cols) * 76.0
			var br := Rect2(bx, by, cw, 68.0)
			var unl: bool = Biomes.is_unlocked(b, game.completed_acts, game.campaign_skipped, game.player.level)
			var disc: bool = game.discovered_biomes.has(b.id)
			var corr: bool = game.season_mgr != null and game.season_mgr.is_biome_corrupted(b.id)
			var ev_cnt: int = game.event_mgr.get_events_for_biome(b.id).size() if game.event_mgr != null else 0
			draw_rect(br, Color(0.055, 0.048, 0.072, 0.95))
			draw_rect(br, UITheme.EMBER_RED if corr else (b.map_color if unl else UITheme.BORDER_IRON), false, 1.4)
			var tag: String = ("EXPANDED" if b.is_expanded else "CAMPAIGN") + (" · CORRUPTED" if corr else "") + (" · EVENT!" if ev_cnt > 0 else "")
			UITheme.text(self, Vector2(br.position.x + 10, br.position.y + 20), "%s (Lv %d+)" % [b.name, b.min_level], 13, b.map_color if unl else UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 110, true)
			UITheme.text(self, Vector2(br.position.x + 10, br.position.y + 38), "%s · %s · Exp %d%%" % [tag, "Discovered" if disc else "Unexplored", int(game.biome_exploration.get(b.id, 0))], 10, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 110)
			UITheme.text(self, Vector2(br.position.x + 10, br.position.y + 56), "Boss: %s" % String(b.regional_boss.get("name", "")), 11, UITheme.GOLD_HI if unl else UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 110)
			var tb := Rect2(br.end.x - 94, br.position.y + 17, 84, 34)
			UITheme.button(self, tb, "TRAVEL" if unl else "LOCKED", false, tb.has_point(_hover_pos), UITheme.GOLD_HI, not unl, 11)
			if unl:
				_add_click(tb, "travel_biome", b.id)
	else:
		var tab_map: Array = ["events", "dungeons", "bounties", "hunts", "bosses"]
		var items: Array = AdventureMgr.list_tab(tab_map[adv_sub])
		var y2: float = list_r.position.y + 12.0
		var start_j: int = clampi(scroll_off, 0, maxi(0, items.size() - 4))
		for idx in range(start_j, items.size()):
			if y2 + 72 > list_r.end.y - 6:
				break
			var act: Dictionary = items[idx]
			var ar := Rect2(list_r.position.x + 12, y2, list_r.size.x - 24, 66)
			var chk: Dictionary = AdventureMgr.check_eligibility(act, game)
			draw_rect(ar, Color(0.055, 0.048, 0.072, 0.94))
			draw_rect(ar, UITheme.GOLD_DIM if bool(chk["ok"]) else UITheme.BORDER_IRON, false, 1.2)
			UITheme.text(self, Vector2(ar.position.x + 12, ar.position.y + 22), "%s  (Lv %d+ · %s)" % [act["name"], int(act["rec_level"]), String(act["repeat"]).to_upper()], 13, UITheme.GOLD_HI if bool(chk["ok"]) else UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, ar.size.x - 150, true)
			UITheme.text(self, Vector2(ar.position.x + 12, ar.position.y + 41), String(act["desc"]), 11, UITheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_LEFT, ar.size.x - 150)
			UITheme.text(self, Vector2(ar.position.x + 12, ar.position.y + 57), "Rewards: %s" % act["rewards"], 10, UITheme.EMERALD if bool(chk["ok"]) else UITheme.EMBER_RED)
			var lb := Rect2(ar.end.x - 122, ar.position.y + 16, 110, 34)
			UITheme.button(self, lb, "ENTER" if bool(chk["ok"]) else "LOCKED", false, lb.has_point(_hover_pos), UITheme.EMBER_RED if act["mode"] == "vaelkor_boss" else UITheme.GOLD_HI, not bool(chk["ok"]), 12)
			if bool(chk["ok"]):
				_add_click(lb, "launch_adv", act)
			y2 += 74.0


# ------------------------------------------------------------------ TAB 2: MAIN QUEST & QUEST JOURNAL
func _draw_main_quest_tab(c: Rect2) -> void:
	if game.quest_mgr == null:
		return
	var cats: Array = [["all", "All"], ["main", "Main (14)"], ["seasonal", "Season 1"], ["regional", "Regional"], ["class", "Class"], ["bounty", "Bounties"], ["endgame", "Endgame"]]
	var cw: float = (c.size.x - 36.0) / float(cats.size())
	for i in cats.size():
		var cr := Rect2(c.position.x + 2 + i * (cw + 5.0), c.position.y + 2, cw, 28.0)
		UITheme.button(self, cr, String(cats[i][1]), quest_cat == i, cr.has_point(_hover_pos), UITheme.GOLD_HI, false, 11)
		_add_click(cr, "quest_cat", i)

	var left_r := Rect2(c.position.x + 2, c.position.y + 38, c.size.x * 0.42, c.size.y - 42)
	var right_r := Rect2(left_r.end.x + 10, c.position.y + 38, c.size.x - left_r.size.x - 14, c.size.y - 42)
	UITheme.panel(self, left_r, UITheme.BG_CARD)
	UITheme.panel(self, right_r, UITheme.BG_CARD)

	var qlist: Array = game.quest_mgr.list_by_category(String(cats[quest_cat][0]))
	var visible_rows: int = maxi(4, int((left_r.size.y - 20.0) / 48.0))
	var start_q: int = clampi(scroll_off, 0, maxi(0, qlist.size() - visible_rows))
	var qy: float = left_r.position.y + 10.0
	for i in range(start_q, mini(qlist.size(), start_q + visible_rows)):
		var qd: Dictionary = qlist[i]
		var qid: String = String(qd["id"])
		var qst: String = game.quest_mgr.get_state(qid)
		var is_sel: bool = (qid == selected_quest_id)
		var qr := Rect2(left_r.position.x + 8, qy, left_r.size.x - 16, 42)
		var scol: Color = UITheme.EMERALD if qst == "completed" else (UITheme.GOLD_HI if qst in ["accepted", "in_progress"] else (UITheme.CYAN_HI if qst == "available" else UITheme.TEXT_MUTED))
		UITheme.button(self, qr, "", is_sel, qr.has_point(_hover_pos), scol)
		var trk: String = " [TRACKED]" if game.quest_mgr.tracked_quest_id == qid else ""
		UITheme.text(self, Vector2(qr.position.x + 8, qr.position.y + 18), String(qd["title"]) + trk, 12, scol, HORIZONTAL_ALIGNMENT_LEFT, qr.size.x - 16, true)
		UITheme.text(self, Vector2(qr.position.x + 8, qr.position.y + 34), "%s · Lv %d · %s" % [String(qd["category"]).to_upper(), int(qd["rec_level"]), qst.to_upper()], 10, UITheme.TEXT_MUTED)
		_add_click(qr, "select_quest", qid)
		qy += 46.0

	# Selected Quest Detail Panel
	var det: Dictionary = game.quest_mgr.definitions.get(selected_quest_id, game.quest_mgr.get_tracked_def())
	if det.is_empty():
		return
	var dqid: String = String(det["id"])
	var dst: String = game.quest_mgr.get_state(dqid)
	var bdef: BiomeDef = Biomes.get_by_id(String(det.get("biome_id", "crypt")))
	UITheme.pill(self, Rect2(right_r.position.x + 14, right_r.position.y + 12, 118, 22), dst.to_upper(), UITheme.EMERALD if dst == "completed" else UITheme.GOLD_HI, 10)
	UITheme.pill(self, Rect2(right_r.position.x + 138, right_r.position.y + 12, 180, 22), bdef.name if bdef != null else "Ashfall", bdef.map_color if bdef != null else UITheme.GOLD_HI, 10)
	UITheme.text(self, Vector2(right_r.position.x + 14, right_r.position.y + 56), String(det["title"]), 18, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, right_r.size.x - 28, true, true)
	UITheme.text(self, Vector2(right_r.position.x + 14, right_r.position.y + 76), "Quest Giver: %s  ·  Recommended Level %d" % [det["giver"], int(det["rec_level"])], 12, UITheme.TEXT_MUTED)
	UITheme.multiline(self, Vector2(right_r.position.x + 14, right_r.position.y + 100), String(det["summary"]), 13, UITheme.TEXT_MAIN, right_r.size.x - 28, 4)

	# Tracked Objectives with Live Counters
	var oy: float = right_r.position.y + 184.0
	UITheme.text(self, Vector2(right_r.position.x + 14, oy), "OBJECTIVES (LIVE PROGRESS)", 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	oy += 14.0
	for ob in det["objectives"]:
		var cur_v: int = game.quest_mgr.get_progress(dqid, String(ob["id"]))
		var goal_v: int = int(ob["goal"])
		var done_ob: bool = cur_v >= goal_v or dst == "rewarded"
		var obr := Rect2(right_r.position.x + 14, oy, right_r.size.x - 28, 30)
		UITheme.bar(self, obr, float(goal_v if done_ob else cur_v) / maxf(1.0, float(goal_v)), UITheme.EMERALD if done_ob else UITheme.EMBER_RED, "%s  (%d / %d)" % [ob["label"], goal_v if done_ob else cur_v, goal_v], 12)
		oy += 36.0

	# Rewards Summary
	var rw: Dictionary = det.get("rewards", {})
	var rparts: Array = []
	if int(rw.get("xp", 0)) > 0: rparts.append("+%d XP" % int(rw["xp"]))
	if int(rw.get("gold", 0)) > 0: rparts.append("+%d Gold" % int(rw["gold"]))
	if int(rw.get("crystals", 0)) > 0: rparts.append("+%d Crystal" % int(rw["crystals"]))
	if int(rw.get("cinders", 0)) > 0: rparts.append("+%d Cinders" % int(rw["cinders"]))
	if String(rw.get("material", "")) != "": rparts.append("+%d %s" % [int(rw.get("mat_amt", 1)), Biomes.material_name(String(rw["material"]))])
	if String(rw.get("title", "")) != "": rparts.append("Title: %s" % rw["title"])
	UITheme.text(self, Vector2(right_r.position.x + 14, oy + 14), "REWARDS: " + " · ".join(rparts), 12, UITheme.EMERALD, HORIZONTAL_ALIGNMENT_LEFT, right_r.size.x - 28, true)

	# Action Buttons at bottom
	var aby: float = right_r.end.y - 48.0
	if dst == "available":
		var ab := Rect2(right_r.position.x + 14, aby, 168, 36)
		UITheme.button(self, ab, "ACCEPT QUEST", true, ab.has_point(_hover_pos), UITheme.GOLD_HI, false, 13)
		_add_click(ab, "accept_quest", dqid)
	elif dst == "completed":
		var cb := Rect2(right_r.position.x + 14, aby, 190, 36)
		UITheme.button(self, cb, "CLAIM REWARDS", true, cb.has_point(_hover_pos), UITheme.EMERALD, false, 13)
		_add_click(cb, "claim_quest", dqid)
	elif dst in ["accepted", "in_progress"]:
		var cont_b := Rect2(right_r.position.x + 14, aby, 190, 36)
		UITheme.button(self, cont_b, "CONTINUE QUEST", true, cont_b.has_point(_hover_pos), UITheme.EMBER_RED, false, 13)
		_add_click(cont_b, "continue_quest", dqid)
		var trk_b := Rect2(cont_b.end.x + 10, aby, 120, 36)
		UITheme.button(self, trk_b, "TRACK", game.quest_mgr.tracked_quest_id == dqid, trk_b.has_point(_hover_pos), UITheme.GOLD_HI, false, 12)
		_add_click(trk_b, "track_quest", dqid)
		if String(det["category"]) != "main":
			var abn := Rect2(trk_b.end.x + 10, aby, 110, 36)
			UITheme.button(self, abn, "ABANDON", false, abn.has_point(_hover_pos), UITheme.EMBER_RED, false, 12)
			_add_click(abn, "abandon_quest", dqid)


# ------------------------------------------------------------------ TAB 3: 14-ACT STORY & CODEX
func _draw_story_tab(c: Rect2) -> void:
	var subs: Array = ["14-Act Story Campaign", "Season 1: The Ashen Curse", "Story Codex (Lore & NPCs)"]
	for i in subs.size():
		var sr := Rect2(c.position.x + 2 + i * 218.0, c.position.y + 2, 212.0, 28.0)
		UITheme.button(self, sr, subs[i], story_sub == i, sr.has_point(_hover_pos), UITheme.GOLD_HI, false, 12)
		_add_click(sr, "story_sub", i)
	var body := Rect2(c.position.x + 2, c.position.y + 38, c.size.x - 4, c.size.y - 42)
	if story_sub == 0:
		var lr := Rect2(body.position.x, body.position.y, body.size.x * 0.42, body.size.y)
		var rr := Rect2(lr.end.x + 10, body.position.y, body.size.x - lr.size.x - 10, body.size.y)
		UITheme.panel(self, lr, UITheme.BG_CARD)
		UITheme.panel(self, rr, UITheme.BG_CARD)
		var vis_n: int = maxi(5, int((lr.size.y - 16.0) / 34.0))
		var st_i: int = clampi(scroll_off, 0, maxi(0, Story.ACTS.size() - vis_n))
		var y: float = lr.position.y + 8.0
		for ai in range(st_i, mini(Story.ACTS.size(), st_i + vis_n)):
			var act_n: int = ai + 1
			var ad: Dictionary = Story.ACTS[ai]
			var done_a: bool = game.completed_acts.has(act_n)
			var unl_a: bool = act_n == 1 or game.campaign_skipped or game.completed_acts.has(act_n - 1) or game.highest_floor >= act_n
			var is_cur: bool = (act_n == game.floor_n and not game.world_boss_mode)
			var st_lbl: String = "DONE ✓" if done_a else ("ACTIVE" if is_cur else ("OPEN" if unl_a else "LOCKED"))
			var col_a: Color = UITheme.EMERALD if done_a else (UITheme.EMBER_RED if is_cur else (UITheme.GOLD_HI if unl_a else UITheme.TEXT_MUTED))
			var ar := Rect2(lr.position.x + 8, y, lr.size.x - 16, 30)
			UITheme.button(self, ar, "%s: %s  [%s]" % [ad["act"], ad["title"], st_lbl], selected_act == act_n, ar.has_point(_hover_pos), col_a, false, 11)
			_add_click(ar, "select_act", act_n)
			y += 33.0
		# Selected Act Details & Cinematic Replay
		var sad: Dictionary = Story.ACTS[clampi(selected_act - 1, 0, Story.ACTS.size() - 1)]
		var sth: Dictionary = Data.THEMES[clampi(selected_act - 1, 0, Data.CAMPAIGN_THEME_COUNT - 1)]
		var done_sel: bool = game.completed_acts.has(selected_act)
		var unl_sel: bool = selected_act == 1 or game.campaign_skipped or game.completed_acts.has(selected_act - 1) or game.highest_floor >= selected_act
		UITheme.pill(self, Rect2(rr.position.x + 14, rr.position.y + 12, 160, 22), String(sad["zone"]), sth["torch"], 10)
		UITheme.text(self, Vector2(rr.position.x + 14, rr.position.y + 56), "%s — %s" % [sad["act"], sad["title"]], 18, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 28, true, true)
		UITheme.text(self, Vector2(rr.position.x + 14, rr.position.y + 78), "Boss: %s  ·  Shrine: %s (%d)" % [sth["boss"], sad["shrine_name"], int(sad["shrine_count"])], 12, sth["torch"], HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		UITheme.multiline(self, Vector2(rr.position.x + 14, rr.position.y + 102), String(sad["intro_text"]), 13, UITheme.TEXT_MAIN, rr.size.x - 28, 4)
		var lores: Array = sad.get("lore", [])
		if not lores.is_empty():
			UITheme.text(self, Vector2(rr.position.x + 14, rr.position.y + 204), "CANONICAL CHRONICLE", 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			UITheme.multiline(self, Vector2(rr.position.x + 14, rr.position.y + 224), String(lores[0]), 12, UITheme.TEXT_MUTED, rr.size.x - 28, 4)
		var b_play := Rect2(rr.position.x + 14, rr.end.y - 48, 185, 36)
		UITheme.button(self, b_play, "REPLAY ACT" if done_sel else ("RESUME ACT" if unl_sel else "LOCKED"), unl_sel, b_play.has_point(_hover_pos), UITheme.EMBER_RED, not unl_sel, 13)
		if unl_sel:
			_add_click(b_play, "play_act", selected_act)
		var b_cin := Rect2(b_play.end.x + 12, rr.end.y - 48, 210, 36)
		UITheme.button(self, b_cin, "PLAY 3D CINEMATIC (NO REWARDS)", false, b_cin.has_point(_hover_pos), UITheme.GOLD_HI, not unl_sel, 11)
		if unl_sel:
			_add_click(b_cin, "replay_cinematic", selected_act)
	elif story_sub == 1:
		UITheme.panel(self, body, UITheme.BG_CARD)
		UITheme.text(self, Vector2(body.position.x + 16, body.position.y + 26), "SEASON 1 NARRATIVE — THE ASHEN CURSE", 16, UITheme.EMBER_RED, HORIZONTAL_ALIGNMENT_LEFT, -1, true, true)
		var sy: float = body.position.y + 46.0
		for ch in Story.SEASON1_STORY:
			var cr := Rect2(body.position.x + 14, sy, body.size.x - 28, 86)
			draw_rect(cr, Color(0.06, 0.042, 0.055, 0.95))
			draw_rect(cr, UITheme.EMBER_RED, false, 1.0)
			UITheme.text(self, Vector2(cr.position.x + 12, cr.position.y + 22), "Part %s — %s" % [ch["chapter"], ch["title"]], 14, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			UITheme.multiline(self, Vector2(cr.position.x + 12, cr.position.y + 42), String(ch["text"]), 12, UITheme.TEXT_MAIN, cr.size.x - 24, 3)
			sy += 94.0
	else:
		# Interactive Story Codex (Lore + Sanctuary Characters)
		var lr2 := Rect2(body.position.x, body.position.y, body.size.x * 0.48, body.size.y)
		var rr2 := Rect2(lr2.end.x + 10, body.position.y, body.size.x - lr2.size.x - 10, body.size.y)
		UITheme.panel(self, lr2, UITheme.BG_CARD)
		UITheme.panel(self, rr2, UITheme.BG_CARD)
		UITheme.text(self, Vector2(lr2.position.x + 14, lr2.position.y + 24), "CHRONICLES OF ASHFALL", 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var ly: float = lr2.position.y + 40.0
		for le in Story.CODEX_LORE:
			UITheme.text(self, Vector2(lr2.position.x + 14, ly + 14), String(le["title"]), 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			UITheme.multiline(self, Vector2(lr2.position.x + 14, ly + 32), String(le["text"]), 11, UITheme.TEXT_MAIN, lr2.size.x - 28, 3)
			ly += 94.0
		UITheme.text(self, Vector2(rr2.position.x + 14, rr2.position.y + 24), "SANCTUARY CHARACTERS & BESTIARY", 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var ry: float = rr2.position.y + 40.0
		for npc in Story.CODEX_CHARACTERS:
			if ry + 48 > rr2.end.y - 8:
				break
			UITheme.text(self, Vector2(rr2.position.x + 14, ry + 14), "%s — %s" % [npc["name"], npc["role"]], 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			UITheme.text(self, Vector2(rr2.position.x + 14, ry + 32), String(npc["bio"]), 11, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, rr2.size.x - 28)
			ry += 48.0


# ------------------------------------------------------------------ TAB 4: SEASON DASHBOARD
func _draw_season_tab(c: Rect2) -> void:
	if game.season_mgr == null:
		return
	var subs: Array = ["Overview & Relics", "7-Chapter Journey", "100-Tier Free Track", "Daily/Weekly/Seasonal", "Roadmap & Archive"]
	var sw: float = (c.size.x - 24.0) / float(subs.size())
	for i in subs.size():
		var sr := Rect2(c.position.x + 2 + i * (sw + 5.0), c.position.y + 2, sw, 28.0)
		UITheme.button(self, sr, subs[i], season_sub == i, sr.has_point(_hover_pos), UITheme.EMBER_RED, false, 11)
		_add_click(sr, "season_sub", i)
	var body := Rect2(c.position.x + 2, c.position.y + 38, c.size.x - 4, c.size.y - 42)
	var sd: Dictionary = game.seasonal_data
	var is_s: bool = (game.realm_type == "seasonal")

	if season_sub == 0:
		# Overview + Vaelkor + 5 Temporary Ashen Relics
		var top_r := Rect2(body.position.x, body.position.y, body.size.x, 126.0)
		UITheme.panel(self, top_r, Color(0.11, 0.045, 0.042, 0.96), UITheme.EMBER_RED, UITheme.GOLD_HI)
		UITheme.text(self, Vector2(top_r.position.x + 16, top_r.position.y + 26), "SEASON 1 — THE ASHEN CURSE   ·   ENDS IN %s" % game.season_mgr.countdown_text(), 16, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, top_r.size.x - 220, true, true)
		UITheme.multiline(self, Vector2(top_r.position.x + 16, top_r.position.y + 46), game.season_mgr.active_season.description, 12, UITheme.TEXT_MAIN, top_r.size.x - 220, 2)
		var tier_n: int = game.season_mgr.current_track_tier(sd)
		UITheme.text(self, Vector2(top_r.position.x + 16, top_r.position.y + 98), "Hero Realm: %s · Track Tier %d/100 · Cinders: %d · Shards: %d · Vaelkor Kills: %d" % [
			"SEASONAL" if is_s else "ETERNAL (Create Seasonal Hero to participate)", tier_n, int(sd.get("ashen_cinders", 0)), int(sd.get("scorched_shards", 0)), game.season_mgr.get_metric_value("vaelkor_kills")
		], 12, UITheme.EMERALD if is_s else UITheme.EMBER_RED, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var vb := Rect2(top_r.end.x - 196, top_r.position.y + 36, 180, 48)
		UITheme.button(self, vb, "CHALLENGE VAELKOR", is_s, vb.has_point(_hover_pos), UITheme.EMBER_RED, not is_s, 13)
		_add_click(vb, "vaelkor_fight")

		# 5 Upgradable Temporary Ashen Relics
		var rel_r := Rect2(body.position.x, top_r.end.y + 8, body.size.x, body.size.y - top_r.size.y - 8)
		UITheme.panel(self, rel_r, UITheme.BG_CARD)
		UITheme.text(self, Vector2(rel_r.position.x + 14, rel_r.position.y + 22), "TEMPORARY ASHEN RELICS (SEASON 1 ONLY · STRIPPED ON ROLLOVER)", 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var ry: float = rel_r.position.y + 36.0
		var active_rel: String = String(sd.get("active_relic", ""))
		var ranks: Dictionary = sd.get("relic_ranks", {})
		for rdef in SeasonMgr.ASHEN_RELICS:
			var rid: String = String(rdef["id"])
			var rk: int = int(ranks.get(rid, 0))
			var rr := Rect2(rel_r.position.x + 12, ry, rel_r.size.x - 24, 52)
			draw_rect(rr, Color(0.055, 0.045, 0.068, 0.94))
			draw_rect(rr, rdef["col"] if active_rel == rid else UITheme.BORDER_IRON, false, 1.5 if active_rel == rid else 1.0)
			UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 20), "%s  [Rank %d / %d]%s" % [rdef["name"], rk, int(rdef["max_rank"]), " · EQUIPPED" if active_rel == rid else ""], 13, rdef["col"], HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 240, true)
			UITheme.text(self, Vector2(rr.position.x + 12, rr.position.y + 39), String(rdef["desc"]), 11, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 240)
			var up_b := Rect2(rr.end.x - 216, rr.position.y + 10, 114, 32)
			var cost_lbl: String = "MAX" if rk >= int(rdef["max_rank"]) else "UP (%dC/%dS)" % [int(rdef["cost_cinders"]) * (rk + 1), int(rdef["cost_shards"]) * (rk + 1)]
			UITheme.button(self, up_b, cost_lbl, false, up_b.has_point(_hover_pos), UITheme.EMBER_RED, (not is_s) or rk >= int(rdef["max_rank"]), 10)
			if is_s and rk < int(rdef["max_rank"]):
				_add_click(up_b, "upgrade_relic", rid)
			var eq_b := Rect2(rr.end.x - 96, rr.position.y + 10, 86, 32)
			UITheme.button(self, eq_b, "ACTIVE" if active_rel == rid else "EQUIP", active_rel == rid, eq_b.has_point(_hover_pos), UITheme.GOLD_HI, (not is_s) or rk <= 0, 11)
			if is_s and rk > 0:
				_add_click(eq_b, "equip_relic", rid)
			ry += 58.0

	elif season_sub == 1:
		# 7-Chapter Seasonal Journey
		UITheme.panel(self, body, UITheme.BG_CARD)
		var claimed_c: Array = sd.get("claimed_chapters", [])
		var cy: float = body.position.y + 10.0
		var st_c: int = clampi(scroll_off, 0, maxi(0, SeasonMgr.JOURNEY_CHAPTERS.size() - 5))
		for i in range(st_c, SeasonMgr.JOURNEY_CHAPTERS.size()):
			if cy + 78 > body.end.y - 6:
				break
			var ch: Dictionary = SeasonMgr.JOURNEY_CHAPTERS[i]
			var cnum: int = int(ch["chapter"])
			var comp: bool = game.season_mgr.is_chapter_complete(ch)
			var clm: bool = claimed_c.has(cnum)
			var cr := Rect2(body.position.x + 12, cy, body.size.x - 24, 72)
			draw_rect(cr, Color(0.055, 0.048, 0.072, 0.94))
			draw_rect(cr, UITheme.EMERALD if clm else (UITheme.GOLD_HI if comp else UITheme.BORDER_IRON), false, 1.3)
			UITheme.text(self, Vector2(cr.position.x + 12, cr.position.y + 20), "%s  ·  Reward: +%d Track XP, +%d Cinders, Title '%s'" % [ch["title"], int(ch["reward_xp"]), int(ch["reward_cinders"]), ch["reward_title"]], 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 130, true)
			var obj_parts: Array = []
			for ob in ch["objectives"]:
				var cur_v: int = game.season_mgr.get_metric_value(String(ob["metric"]))
				obj_parts.append("%s (%d/%d)" % [ob["label"], mini(cur_v, int(ob["goal"])), int(ob["goal"])])
			UITheme.multiline(self, Vector2(cr.position.x + 12, cr.position.y + 38), "  ·  ".join(obj_parts), 11, UITheme.TEXT_MAIN, cr.size.x - 140, 2)
			var cb := Rect2(cr.end.x - 116, cr.position.y + 18, 104, 34)
			UITheme.button(self, cb, "CLAIMED ✓" if clm else ("CLAIM" if comp else "IN PROG"), comp and not clm, cb.has_point(_hover_pos), UITheme.EMERALD, clm or not comp or not is_s, 11)
			if is_s and comp and not clm:
				_add_click(cb, "claim_chapter", cnum)
			cy += 78.0

	elif season_sub == 2:
		# 100-Tier Free Seasonal Reward Track (10 pages x 10 tiers)
		UITheme.panel(self, body, UITheme.BG_CARD)
		var cur_tier: int = game.season_mgr.current_track_tier(sd)
		var claimed_t: Array = sd.get("claimed_tiers", [])
		UITheme.text(self, Vector2(body.position.x + 14, body.position.y + 24), "100-TIER FREE SEASONAL REWARD TRACK (ZERO PAY-TO-WIN)  ·  YOUR TIER: %d / 100" % cur_tier, 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		# Page buttons (1-10 .. 91-100)
		var pbw: float = (body.size.x - 28.0 - 36.0) / 10.0
		for pg in 10:
			var pbr := Rect2(body.position.x + 14 + pg * (pbw + 4.0), body.position.y + 34, pbw, 24)
			UITheme.button(self, pbr, "%d-%d" % [pg * 10 + 1, (pg + 1) * 10], track_page == pg, pbr.has_point(_hover_pos), UITheme.EMBER_RED, false, 10)
			_add_click(pbr, "track_page", pg)
		# 2x5 Grid of 10 tiers on this page
		var cols_t: int = 5
		var tw: float = (body.size.x - 28.0 - 32.0) / float(cols_t)
		var th_c: float = (body.size.y - 84.0) * 0.5 - 8.0
		for k in 10:
			var t_idx: int = track_page * 10 + k
			if t_idx >= game.season_mgr.reward_track.size():
				break
			var rw: Dictionary = game.season_mgr.reward_track[t_idx]
			var tn: int = int(rw["tier"])
			var unl_t: bool = cur_tier >= tn
			var clm_t: bool = claimed_t.has(tn)
			var tx: float = body.position.x + 14 + (k % cols_t) * (tw + 8.0)
			var ty: float = body.position.y + 68 + int(k / cols_t) * (th_c + 8.0)
			var tr := Rect2(tx, ty, tw, th_c)
			var bcol: Color = UITheme.EMERALD if clm_t else (UITheme.GOLD_HI if bool(rw["rare"]) else (UITheme.EMBER_RED if unl_t else UITheme.BORDER_IRON))
			draw_rect(tr, Color(0.06, 0.048, 0.078, 0.95))
			draw_rect(tr, bcol, false, 1.8 if bool(rw["rare"]) else 1.2)
			UITheme.text(self, Vector2(tr.position.x + 8, tr.position.y + 20), "TIER %d %s" % [tn, "★" if bool(rw["rare"]) else ""], 12, bcol, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			UITheme.multiline(self, Vector2(tr.position.x + 8, tr.position.y + 38), String(rw["name"]), 11, UITheme.TEXT_MAIN, tr.size.x - 16, 3)
			var cb := Rect2(tr.position.x + 8, tr.end.y - 32, tr.size.x - 16, 24)
			UITheme.button(self, cb, "CLAIMED" if clm_t else ("CLAIM FREE" if unl_t else "LOCKED"), unl_t and not clm_t, cb.has_point(_hover_pos), UITheme.EMERALD, (not is_s) or (not unl_t) or clm_t, 10)
			if is_s and unl_t and not clm_t:
				_add_click(cb, "claim_tier", tn)

	elif season_sub == 3:
		# Daily, Weekly & Seasonal Objectives
		UITheme.panel(self, body, UITheme.BG_CARD)
		var groups: Array = [["DAILY", "daily", SeasonMgr.DAILY_OBJECTIVES], ["WEEKLY", "weekly", SeasonMgr.WEEKLY_OBJECTIVES], ["SEASONAL CHALLENGES", "seasonal", SeasonMgr.SEASONAL_CHALLENGES]]
		var gx_w: float = (body.size.x - 36.0) / 3.0
		var claimed_o: Array = sd.get("claimed_objectives", [])
		for gi in groups.size():
			var gr := Rect2(body.position.x + 10 + gi * (gx_w + 8.0), body.position.y + 10, gx_w, body.size.y - 20)
			draw_rect(gr, Color(0.05, 0.044, 0.068, 0.92))
			draw_rect(gr, UITheme.BORDER_IRON, false, 1.0)
			UITheme.text(self, Vector2(gr.position.x + 10, gr.position.y + 22), String(groups[gi][0]), 13, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
			var oy: float = gr.position.y + 36.0
			for ob in groups[gi][2]:
				var key: String = game.season_mgr.objective_claim_key(String(groups[gi][1]), String(ob["id"]))
				var clm_o: bool = claimed_o.has(key)
				var cur_v: int = game.season_mgr.get_metric_value(String(ob["metric"]))
				var goal_v: int = int(ob["goal"])
				var done_o: bool = cur_v >= goal_v
				var obr := Rect2(gr.position.x + 8, oy, gr.size.x - 16, 102)
				draw_rect(obr, Color(0.07, 0.06, 0.09, 0.94))
				UITheme.text(self, Vector2(obr.position.x + 8, obr.position.y + 18), String(ob["name"]), 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, obr.size.x - 16, true)
				UITheme.text(self, Vector2(obr.position.x + 8, obr.position.y + 36), "%s (%d/%d)" % [ob["desc"], mini(cur_v, goal_v), goal_v], 10, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, obr.size.x - 16)
				UITheme.bar(self, Rect2(obr.position.x + 8, obr.position.y + 44, obr.size.x - 16, 12), float(cur_v) / maxf(1.0, float(goal_v)), UITheme.EMERALD if done_o else UITheme.EMBER_RED)
				var cb := Rect2(obr.position.x + 8, obr.position.y + 64, obr.size.x - 16, 28)
				UITheme.button(self, cb, "CLAIMED ✓" if clm_o else ("CLAIM (+%d XP)" % int(ob["track_xp"]) if done_o else "IN PROGRESS"), done_o and not clm_o, cb.has_point(_hover_pos), UITheme.EMERALD, (not is_s) or (not done_o) or clm_o, 10)
				if is_s and done_o and not clm_o:
					_add_click(cb, "claim_obj", [groups[gi][1], ob])
				oy += 110.0

	else:
		# Roadmap (S2-S10 clearly marked UPCOMING) + Season Archive & Rollover Recovery
		var lr3 := Rect2(body.position.x, body.position.y, body.size.x * 0.58, body.size.y)
		var rr3 := Rect2(lr3.end.x + 10, body.position.y, body.size.x - lr3.size.x - 10, body.size.y)
		UITheme.panel(self, lr3, UITheme.BG_CARD)
		UITheme.panel(self, rr3, UITheme.BG_CARD)
		UITheme.text(self, Vector2(lr3.position.x + 12, lr3.position.y + 22), "SEASONAL ROADMAP (ONLY SEASON 1 IS CURRENTLY PLAYABLE)", 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var ry: float = lr3.position.y + 34.0
		var st_s: int = clampi(scroll_off, 0, maxi(0, game.season_mgr.seasons.size() - 7))
		for i in range(st_s, game.season_mgr.seasons.size()):
			if ry + 50 > lr3.end.y - 6:
				break
			var sd_i: SeasonDef = game.season_mgr.seasons[i]
			var sr := Rect2(lr3.position.x + 10, ry, lr3.size.x - 20, 44)
			draw_rect(sr, Color(0.055, 0.048, 0.072, 0.94))
			draw_rect(sr, sd_i.accent_color if sd_i.playable else UITheme.BORDER_IRON, false, 1.3)
			var st_tag: String = "ACTIVE · PLAYABLE" if sd_i.playable else "UPCOMING (CONFIGURED · NOT ACTIVE)"
			UITheme.text(self, Vector2(sr.position.x + 10, sr.position.y + 18), "%s  [%s]" % [sd_i.title, st_tag], 11, sd_i.accent_color if sd_i.playable else UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, sr.size.x - 20, true)
			UITheme.text(self, Vector2(sr.position.x + 10, sr.position.y + 35), "Boss: %s · %s" % [String(sd_i.boss_def.get("name", "TBA")), sd_i.description], 10, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT, sr.size.x - 20)
			ry += 48.0

		UITheme.text(self, Vector2(rr3.position.x + 12, rr3.position.y + 22), "SEASON ARCHIVE, ROLLOVER & HERO VAULT", 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var hist: Array = SeasonMgr.load_season_history()
		UITheme.text(self, Vector2(rr3.position.x + 12, rr3.position.y + 44), "Archived Past Seasons: %d" % hist.size(), 12, UITheme.TEXT_MAIN)
		var rb := Rect2(rr3.position.x + 12, rr3.position.y + 58, rr3.size.x - 24, 34)
		UITheme.button(self, rb, "END SEASON 1 & TRANSFER HEROES -> ETERNAL", false, rb.has_point(_hover_pos), UITheme.EMBER_RED, false, 11)
		_add_click(rb, "rollover_season")
		UITheme.text(self, Vector2(rr3.position.x + 12, rb.end.y + 18), "Safe Rollover backs up saves, preserves levels/gear/cosmetics,", 10, UITheme.TEXT_MUTED)
		UITheme.text(self, Vector2(rr3.position.x + 12, rb.end.y + 32), "converts Cinders to Gold, and strips temporary Ashen Relics.", 10, UITheme.TEXT_MUTED)

		var arch_h: Array = SeasonMgr.load_archived_heroes()
		UITheme.text(self, Vector2(rr3.position.x + 12, rb.end.y + 60), "OVERFLOW HERO ARCHIVE VAULT (%d)" % arch_h.size(), 12, UITheme.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var ay: float = rb.end.y + 72.0
		for ai in mini(arch_h.size(), 5):
			var ah: Dictionary = arch_h[ai]
			var ar2 := Rect2(rr3.position.x + 12, ay, rr3.size.x - 24, 30)
			UITheme.button(self, ar2, "Restore %s (Lv %d %s)" % [ah.get("hero_name", "Hero"), int(ah.get("level", 1)), ah.get("cls_id", "")], false, ar2.has_point(_hover_pos), UITheme.EMERALD, false, 11)
			_add_click(ar2, "restore_archived", ai)
			ay += 34.0
