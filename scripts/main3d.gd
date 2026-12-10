extends Node3D
## Ashfall 3D Game Controller: manages the 3D PBR world, isometric Camera3D,
## WorldEnvironment (ACES bloom + fog), 3-Act Story Campaign, combat, and UI.

const RosterUIScript = preload("res://scripts/roster_ui.gd")
const NetCoopScript = preload("res://scripts/net_coop.gd")
const MultiplayerUIScript = preload("res://scripts/multiplayer_ui.gd")
const RankingsScript = preload("res://scripts/rankings.gd")
const RankingsUIScript = preload("res://scripts/rankings_ui.gd")
const TradeUIScript = preload("res://scripts/trade_ui.gd")
const ChatHudScript = preload("res://scripts/chat_hud.gd")

var state: String = "splash" # splash | title | build_select | hero_create | playing | transition | dead
var selected_cls: String = "sorcerer"
var splash_t: float = 0.0
var credits_open: bool = false

var world: Node3D
var env_node: WorldEnvironment
var dir_light: DirectionalLight3D
var dungeon: Dungeon3D
var vfx: Vfx3D
var entities: Node3D
var camera: Camera3D
var atmo_layer: CanvasLayer
var atmo: Atmosphere
var ui_layer: CanvasLayer
var overlay: Overlay3D
var hud: Hud
var inv: InventoryUI
var settings_ui: SettingsUI
var shop: ShopUI
var creator_ui: CreatorUI
var waypoint_ui: WaypointUI
var world_map_ui: WorldMapUI
var stats_ui: StatsUI
var skills_ui: SkillsUI
var roster_ui: Control
var mp_ui: Control
var rankings_ui: Control
var trade_ui: Control
var chat_hud: Control
var hub_ui: HubUI
var weather_mgr: WeatherMgr
var season_mgr: SeasonMgr
var quest_mgr: QuestMgr
var event_mgr: EventMgr
var cinematic_mgr: CinematicMgr
var net: Node
var rankings: Node
var pending_new_slot: int = -1
var sky_mat: ProceduralSkyMaterial
var sfx: Sfx

var player: Player3D = null
var enemies: Array = []
var minions: Array = []
var shrines: Array = []
var npcs: Array = []
var guards: Array = []
var pet_companion = null
var item_pickups: Array = []
var _title_cleaned: bool = false
var waypoint = null
var town_portal = null
var dungeon_portal = null
var boss = null
var portal = null
var last_target = null
var last_target_t: float = 0.0
var cull_t: float = 0.0

var floor_n: int = 1
var highest_floor: int = 1
var story_difficulty: String = "normal" # easy | normal | hard | hell | nightmare
var _user_picked_diff: bool = false
var completed_acts: Array = []
var story_seen_floors: Array = []
var area_level: int = 1
var kills: int = 0
var bounty_claimed_kills: int = 0
var town_rank: int = 1
var mayor_grant_claimed: int = 0
var _window_focused: bool = true
var _focus_guard_t: float = 0.0
var _autosave_dirty: bool = false
var _autosave_cd: float = 0.0
var kill_streak: int = 0
var kill_streak_t: float = 0.0
var last_saved_time: String = ""
var shrines_done: int = 0
var shrines_total: int = 2
var boss_slain: bool = false
var world_boss_mode: bool = false
var vaelkor_mode: bool = false
var activity_mode: String = "" # "" | nightmare_dungeon | corrupted_dungeon | endless_abyss | ascension_trial | regional_boss
var duel_arena_mode: bool = false
var _pre_duel_snapshot: Dictionary = {}
var world_boss_idx: int = 0
var world_boss_kills: int = 0
var realm_type: String = "eternal" # eternal | seasonal
var active_season_id: String = ""
var campaign_skipped: bool = false
var discovered_biomes: Array = ["crypt"]
var biome_exploration: Dictionary = {"crypt": 10}
var materials: Dictionary = {"iron_ore": 2}
var adventure_state: Dictionary = {"claimed_events": [], "completed_bounties": [], "completed_hunts": [], "pois": []}
var seasonal_data: Dictionary = {}
var endgame_data: Dictionary = {"abyss_floor": 1, "nightmare_tier": 1, "ascension_rank": 0, "contracts_done": 0, "regional_bosses_slain": []}
var unlocked_titles: Array = ["Survivor of Ashfall"]
var active_title: String = "Survivor of Ashfall"
var unlocked_cosmetics: Array = []
var achievements: Array = []
var codex_unlocked: Array = ["lore_black_star"]
var pending_realm_type: String = "eternal"
var pending_campaign_skip: bool = false
var cur_act: Dictionary = {}
var cur_mod: Dictionary = {}
var cur_mod_idx: int = 0
var _next_enemy_net_id: int = 1
var enemies_by_net_id: Dictionary = {}
var dialogue: Dictionary = {} # {speaker, title, text, portrait} when open

var shake_amt: float = 0.0
var _cam_look: Vector3 = Vector3.ZERO
var cam_yaw: float = 0.0
var cam_yaw_cur: float = 0.0
var cam_pitch: float = 0.0
var cam_pitch_cur: float = 0.0
var cam_zoom_mult: float = 1.0
var cam_zoom_cur: float = 1.0
var _cam_dragging: bool = false
var _cam_fov_cur: float = 38.0
var biome_override: int = -1
var hitstop_t: float = 0.0
var fade: float = 1.0
var fade_target: float = 0.0
var pending_floor: bool = false
var minimap_t: float = 0.0
var title_t: float = 0.0
var title_room: int = 0
var _guard: bool = false


class Overlay3D extends Control:
	## Projects 3D floating damage numbers, enemy health bars, loot names, and NPC/Shrine labels cleanly to 2D.
	var game
	var texts: Array = []

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func add_text(wpos: Vector3, s: String, col: Color, sz: int) -> void:
		texts.append({
			"p": wpos + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3)),
			"s": s, "c": col, "sz": sz, "t": 0.0, "life": 1.25 if sz >= 24 else 0.9,
		})

	func _process(delta: float) -> void:
		for i in range(texts.size() - 1, -1, -1):
			texts[i]["t"] += delta
			texts[i]["p"].y += delta * 1.45
			if texts[i]["t"] >= texts[i]["life"]:
				texts.remove_at(i)
		queue_redraw()

	func _draw() -> void:
		if game == null or game.camera == null or game.state in ["splash", "title", "build_select", "hero_create"]:
			return
		var cam: Camera3D = game.camera
		var f: Font = Art.font_bold if Art.font_bold != null else ThemeDB.fallback_font
		# Enemy mini health bars & elite names
		for e in game.enemies:
			if not is_instance_valid(e) or e.dead or e.is_prop or not e.visible:
				continue
			if e.hp >= e.max_hp and not e.is_elite and not (e.is_boss and e.aggro):
				continue
			var wp: Vector3 = e.position + Vector3(0, 4.6 if e.is_world_boss else (3.6 if e.is_boss else 2.25), 0)
			if cam.is_position_behind(wp):
				continue
			var sp: Vector2 = cam.unproject_position(wp)
			var w: float = 52.0 if e.is_elite else 38.0
			if e.is_boss:
				w = 72.0
			draw_rect(Rect2(sp.x - w * 0.5 - 1, sp.y - 1, w + 2, 6), Color(0, 0, 0, 0.85))
			var bc: Color = Color(0.95, 0.72, 0.18) if e.is_elite else Color(0.84, 0.14, 0.1)
			draw_rect(Rect2(sp.x - w * 0.5, sp.y, w * clampf(e.hp / maxf(e.max_hp, 1.0), 0.0, 1.0), 4), bc)
			if e.is_elite:
				draw_string_outline(f, Vector2(sp.x - 110, sp.y - 5), e.display_name, HORIZONTAL_ALIGNMENT_CENTER, 220, 13, 4, Color(0, 0, 0, 0.92))
				draw_string(f, Vector2(sp.x - 110, sp.y - 5), e.display_name, HORIZONTAL_ALIGNMENT_CENTER, 220, 13, Color(1.0, 0.85, 0.35))
		# Sanctuary Camp NPC labels (Rowan, Varek, Lyra)
		for npc in game.npcs:
			if is_instance_valid(npc):
				var rp: Vector3 = npc.position + Vector3(0, 2.35, 0)
				if not cam.is_position_behind(rp):
					var rsp: Vector2 = cam.unproject_position(rp)
					draw_string_outline(f, Vector2(rsp.x - 110, rsp.y), npc.display_name, HORIZONTAL_ALIGNMENT_CENTER, 220, 14, 4, Color(0, 0, 0, 0.92))
					draw_string(f, Vector2(rsp.x - 110, rsp.y), npc.display_name, HORIZONTAL_ALIGNMENT_CENTER, 220, 14, npc.accent)
					var sub_f: Font = Art.font_ui if Art.font_ui != null else f
					draw_string_outline(sub_f, Vector2(rsp.x - 110, rsp.y + 15), "<%s>" % npc.subtitle, HORIZONTAL_ALIGNMENT_CENTER, 220, 11, 3, Color(0, 0, 0, 0.9))
					draw_string(sub_f, Vector2(rsp.x - 110, rsp.y + 15), "<%s>" % npc.subtitle, HORIZONTAL_ALIGNMENT_CENTER, 220, 11, Color(0.84, 0.82, 0.78))
		# Town Guards (Gate Standby Sentinels & Roving Patrols)
		for g in game.guards:
			if is_instance_valid(g):
				var gp: Vector3 = g.position + Vector3(0, 2.3, 0)
				if not cam.is_position_behind(gp):
					var gsp: Vector2 = cam.unproject_position(gp)
					draw_string_outline(f, Vector2(gsp.x - 90, gsp.y), g.display_name, HORIZONTAL_ALIGNMENT_CENTER, 180, 12, 3, Color(0, 0, 0, 0.9))
					draw_string(f, Vector2(gsp.x - 90, gsp.y), g.display_name, HORIZONTAL_ALIGNMENT_CENTER, 180, 12, g.accent)
					var sf_g: Font = Art.font_ui if Art.font_ui != null else f
					draw_string_outline(sf_g, Vector2(gsp.x - 90, gsp.y + 13), "<%s>" % g.subtitle, HORIZONTAL_ALIGNMENT_CENTER, 180, 10, 3, Color(0, 0, 0, 0.88))
					draw_string(sf_g, Vector2(gsp.x - 90, gsp.y + 13), "<%s>" % g.subtitle, HORIZONTAL_ALIGNMENT_CENTER, 180, 10, Color(0.8, 0.84, 0.9))
		for sh in game.shrines:
			if is_instance_valid(sh) and not sh.activated:
				var shp: Vector3 = sh.position + Vector3(0, 2.5, 0)
				if not cam.is_position_behind(shp):
					var ssp: Vector2 = cam.unproject_position(shp)
					draw_string_outline(f, Vector2(ssp.x - 110, ssp.y), sh.shrine_name, HORIZONTAL_ALIGNMENT_CENTER, 220, 13, 4, Color(0, 0, 0, 0.92))
					draw_string(f, Vector2(ssp.x - 110, ssp.y), sh.shrine_name, HORIZONTAL_ALIGNMENT_CENTER, 220, 13, sh.color)
		# Active 3D Companion Pet Label
		if game.pet_companion != null and is_instance_valid(game.pet_companion):
			var petp: Vector3 = game.pet_companion.position + Vector3(0, 1.55, 0)
			if not cam.is_position_behind(petp):
				var psp_c: Vector2 = cam.unproject_position(petp)
				draw_string_outline(f, Vector2(psp_c.x - 90, psp_c.y), game.pet_companion.display_name, HORIZONTAL_ALIGNMENT_CENTER, 180, 11, 3, Color(0, 0, 0, 0.9))
				draw_string(f, Vector2(psp_c.x - 90, psp_c.y), game.pet_companion.display_name, HORIZONTAL_ALIGNMENT_CENTER, 180, 11, game.pet_companion.accent)
		# Co-Op Party Remote 3D Hero Nameplates & Live HP Bars!
		if game.net != null and game.net.is_multiplayer():
			for rh in game.net.remote_heroes.values():
				if not is_instance_valid(rh) or rh.dead:
					continue
				var rhp_w: Vector3 = rh.position + Vector3(0, 2.45, 0)
				if cam.is_position_behind(rhp_w):
					continue
				var rsp_h: Vector2 = cam.unproject_position(rhp_w)
				var rcn: String = Data.CLASSES.get(rh.cls_id, {}).get("name", "Hero")
				var is_riv: bool = game.net.is_dueling_peer(rh.peer_id)
				var rlbl: String = ("%s  [DUEL · Lv %d %s]" % [rh.hero_name, rh.level, rcn]) if is_riv else ("%s  [Lv %d %s]" % [rh.hero_name, rh.level, rcn])
				draw_string_outline(f, Vector2(rsp_h.x - 115, rsp_h.y - 8), rlbl, HORIZONTAL_ALIGNMENT_CENTER, 230, 13, 4, Color(0, 0, 0, 0.94))
				draw_string(f, Vector2(rsp_h.x - 115, rsp_h.y - 8), rlbl, HORIZONTAL_ALIGNMENT_CENTER, 230, 13, Color(1.0, 0.36, 0.32) if is_riv else Color(0.45, 1.0, 0.72))
				var rbw: float = 54.0
				draw_rect(Rect2(rsp_h.x - rbw * 0.5 - 1, rsp_h.y - 1, rbw + 2, 6), Color(0, 0, 0, 0.88))
				draw_rect(Rect2(rsp_h.x - rbw * 0.5, rsp_h.y, rbw * clampf(rh.hp / maxf(rh.max_hp, 1.0), 0.0, 1.0), 4), Color(0.94, 0.22, 0.18) if is_riv else Color(0.32, 0.96, 0.56))
		# Loot labels on ground (clear Rarity prefix: [Uncommon], [Rare], [LEGENDARY]!)
		var p_pos_ov: Vector3 = game.player.position if game.player != null else Vector3.ZERO
		for i in range(game.item_pickups.size() - 1, -1, -1):
			var c = game.item_pickups[i]
			if not is_instance_valid(c):
				game.item_pickups.remove_at(i)
				continue
			if c.position.distance_squared_to(p_pos_ov) > 676.0:
				continue
			var r_lv: int = int(c.item.get("rarity", 0))
			if r_lv >= 1:
				var lp: Vector3 = c.position + Vector3(0, 1.42 if r_lv < 3 else 1.72, 0)
				if cam.is_position_behind(lp):
					continue
				var lsp: Vector2 = cam.unproject_position(lp)
				var col: Color = Items.RARITY_COLORS[r_lv]
				var rtag: String = "LEGENDARY" if r_lv == 3 else Items.RARITY_NAMES[r_lv]
				var nm: String = "[%s] %s" % [rtag, c.item["name"]]
				var fsz: int = 14 if r_lv == 3 else 13
				var tw: float = f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 18.0
				var pr := Rect2(lsp.x - tw * 0.5, lsp.y - 18, tw, 21 if r_lv == 3 else 19)
				draw_rect(pr, Color(0.06, 0.03, 0.015, 0.92) if r_lv == 3 else Color(0.025, 0.035, 0.035, 0.88))
				draw_rect(Rect2(pr.position, Vector2(4.0, pr.size.y)), col)
				draw_rect(pr, Color(col.r, col.g, col.b, 0.92 if r_lv == 3 else 0.82), false, 1.8 if r_lv == 3 else 1.3)
				draw_string(f, Vector2(pr.position.x + 2, pr.position.y + (15 if r_lv == 3 else 14)), nm, HORIZONTAL_ALIGNMENT_CENTER, tw, fsz, col.lightened(0.12))
		# Waypoint & Town Portal world labels
		if game.waypoint != null and is_instance_valid(game.waypoint):
			var wpp: Vector3 = game.waypoint.position + Vector3(0, 2.35, 0)
			if not cam.is_position_behind(wpp):
				var wsp: Vector2 = cam.unproject_position(wpp)
				draw_string_outline(f, Vector2(wsp.x - 110, wsp.y), "Ashfall Waypoint", HORIZONTAL_ALIGNMENT_CENTER, 220, 14, 4, Color(0, 0, 0, 0.92))
				draw_string(f, Vector2(wsp.x - 110, wsp.y), "Ashfall Waypoint", HORIZONTAL_ALIGNMENT_CENTER, 220, 14, Color(0.38, 0.9, 1.0))
				var sf2: Font = Art.font_ui if Art.font_ui != null else f
				draw_string_outline(sf2, Vector2(wsp.x - 110, wsp.y + 15), "<Fast-Travel · Click or [E]>", HORIZONTAL_ALIGNMENT_CENTER, 220, 11, 3, Color(0, 0, 0, 0.9))
				draw_string(sf2, Vector2(wsp.x - 110, wsp.y + 15), "<Fast-Travel · Click or [E]>", HORIZONTAL_ALIGNMENT_CENTER, 220, 11, Color(0.84, 0.92, 0.96))
		for tp in [game.town_portal, game.dungeon_portal]:
			if tp != null and is_instance_valid(tp):
				var tpp: Vector3 = tp.position + Vector3(0, 2.65, 0)
				if not cam.is_position_behind(tpp):
					var tsp: Vector2 = cam.unproject_position(tpp)
					draw_string_outline(f, Vector2(tsp.x - 110, tsp.y), tp.label, HORIZONTAL_ALIGNMENT_CENTER, 220, 14, 4, Color(0, 0, 0, 0.92))
					draw_string(f, Vector2(tsp.x - 110, tsp.y), tp.label, HORIZONTAL_ALIGNMENT_CENTER, 220, 14, Color(0.42, 0.94, 1.0))
		# Portal label
		if game.portal != null and is_instance_valid(game.portal):
			var pp: Vector3 = game.portal.position + Vector3(0, 3.2, 0)
			if not cam.is_position_behind(pp):
				var psp: Vector2 = cam.unproject_position(pp)
				draw_string_outline(f, Vector2(psp.x - 100, psp.y), "Descend to Next Act", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, 4, Color(0, 0, 0, 0.92))
				draw_string(f, Vector2(psp.x - 100, psp.y), "Descend to Next Act", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color(0.86, 0.72, 1.0))
		# Floating damage numbers
		for t in texts:
			var wp2: Vector3 = t["p"]
			if cam.is_position_behind(wp2):
				continue
			var sp2: Vector2 = cam.unproject_position(wp2)
			var k: float = t["t"] / t["life"]
			var c: Color = t["c"]
			c.a = 1.0 - maxf(0.0, (k - 0.62) / 0.38)
			var pop: float = 1.0 + sin(minf(k * 4.5, 1.0) * PI) * 0.35
			var sz: int = int(t["sz"] * pop)
			draw_string_outline(f, Vector2(sp2.x - 100, sp2.y), t["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, sz, maxi(4, sz / 4), Color(0, 0, 0, c.a * 0.95))
			draw_string(f, Vector2(sp2.x - 100, sp2.y), t["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, sz, c)


func _clean_window_title() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var w := get_window()
	if w != null:
		w.title = "Ashfall 3D"
	DisplayServer.window_set_title("Ashfall 3D")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			# Always save Hero, Story, Level, Gold & Stats cleanly when closing via [X] or Alt+F4!
			save_all(false)
			get_tree().quit()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			# Clicking Chrome or any app outside Ashfall 3D keeps the game open & stable, pauses camera/movement, and auto-saves!
			_window_focused = false
			_cam_dragging = false
			stop_player_move()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			if state == "playing" and player != null:
				save_all(false)
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_window_focused = true
			_focus_guard_t = 0.25
			_cam_dragging = false
			_clean_window_title()


func _ready() -> void:
	randomize()
	var early_args: PackedStringArray = OS.get_cmdline_user_args()
	if early_args.has("--autotest") or early_args.has("--autotest-mp-host") or early_args.has("--autotest-mp-client"):
		Settings.test_mode = true
	get_tree().set_auto_accept_quit(false)
	_clean_window_title()
	call_deferred("_clean_window_title")
	Art.ensure_loaded()
	Settings.ensure_loaded()
	process_mode = Node.PROCESS_MODE_ALWAYS
	sfx = Sfx.new()
	add_child(sfx)

	world = Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)

	# 3D Environment: Procedural Biome Sky Horizon + ACES Filmic Tonemapping + Real HDR Bloom + Mountain Mist
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.06, 0.12)
	sky_mat.sky_horizon_color = Color(0.18, 0.20, 0.30)
	sky_mat.ground_horizon_color = Color(0.12, 0.13, 0.20)
	sky_mat.ground_bottom_color = Color(0.04, 0.04, 0.06)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.27, 0.36)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.11
	env.glow_hdr_threshold = 1.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.08, 0.13)
	env.fog_density = 0.0085
	env_node.environment = env
	world.add_child(env_node)

	# Subtle cool moonlit overhead fill directional light (cast_shadow = false so torches/player cast primary shadows)
	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(0.68, 0.74, 0.92)
	dir_light.light_energy = 0.42
	dir_light.rotation_degrees = Vector3(-58, 32, 0)
	world.add_child(dir_light)

	dungeon = Dungeon3D.new()
	world.add_child(dungeon)

	vfx = Vfx3D.new()
	vfx.game = self
	world.add_child(vfx)

	entities = Node3D.new()
	world.add_child(entities)

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 0.5
	camera.far = 260.0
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

	overlay = Overlay3D.new()
	overlay.game = self
	ui_layer.add_child(overlay)

	hud = Hud.new()
	hud.game = self
	ui_layer.add_child(hud)

	inv = InventoryUI.new()
	inv.game = self
	ui_layer.add_child(inv)

	settings_ui = SettingsUI.new()
	settings_ui.game = self
	ui_layer.add_child(settings_ui)

	shop = ShopUI.new()
	shop.game = self
	ui_layer.add_child(shop)

	creator_ui = CreatorUI.new()
	creator_ui.game = self
	ui_layer.add_child(creator_ui)

	waypoint_ui = WaypointUI.new()
	waypoint_ui.game = self
	ui_layer.add_child(waypoint_ui)

	world_map_ui = WorldMapUI.new()
	world_map_ui.game = self
	ui_layer.add_child(world_map_ui)

	stats_ui = StatsUI.new()
	stats_ui.game = self
	ui_layer.add_child(stats_ui)

	skills_ui = SkillsUI.new()
	skills_ui.game = self
	ui_layer.add_child(skills_ui)

	roster_ui = RosterUIScript.new()
	roster_ui.game = self
	ui_layer.add_child(roster_ui)

	mp_ui = MultiplayerUIScript.new()
	mp_ui.game = self
	ui_layer.add_child(mp_ui)

	rankings_ui = RankingsUIScript.new()
	rankings_ui.game = self
	ui_layer.add_child(rankings_ui)

	trade_ui = TradeUIScript.new()
	trade_ui.game = self
	ui_layer.add_child(trade_ui)

	chat_hud = ChatHudScript.new()
	chat_hud.game = self
	ui_layer.add_child(chat_hud)

	hub_ui = HubUI.new()
	hub_ui.game = self
	ui_layer.add_child(hub_ui)

	Biomes.ensure_loaded()
	weather_mgr = WeatherMgr.new()
	weather_mgr.game = self
	add_child(weather_mgr)
	weather_mgr.attach_to_world(world)

	season_mgr = SeasonMgr.new()
	season_mgr.game = self
	add_child(season_mgr)
	seasonal_data = SeasonMgr.default_seasonal_data("eternal", "")

	quest_mgr = QuestMgr.new()
	quest_mgr.game = self
	add_child(quest_mgr)

	event_mgr = EventMgr.new()
	event_mgr.game = self
	add_child(event_mgr)

	cinematic_mgr = CinematicMgr.new()
	cinematic_mgr.game = self
	add_child(cinematic_mgr)

	net = NetCoopScript.new()
	net.game = self
	net.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(net)

	rankings = RankingsScript.new()
	rankings.game = self
	rankings.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(rankings)

	Settings.apply_to_engine(self)
	_start_title()
	state = "splash"
	splash_t = 0.0
	fade = 0.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--autotest-mp-host"):
		_autotest_mp_host()
	elif args.has("--autotest-mp-client"):
		_autotest_mp_client()
	elif args.has("--autotest"):
		var idx: int = args.find("--autotest")
		var cls_arg: String = args[idx + 1] if args.size() > idx + 1 else "sorcerer"
		var b_arg: int = int(args[idx + 2]) if args.size() > idx + 2 and args[idx + 2].is_valid_int() else 0
		_autotest(cls_arg, b_arg)


# ------------------------------------------------------------------ camera & input raycast
func mouse_ground_pos() -> Vector3:
	var mp: Vector2 = get_viewport().get_mouse_position()
	var orig: Vector3 = camera.project_ray_origin(mp)
	var dir: Vector3 = camera.project_ray_normal(mp)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(orig, dir)
	if hit != null:
		return hit
	return player.position + player.facing * 4.0 if player != null else Vector3.ZERO


func float_text(wpos: Vector3, s: String, col: Color = Color.WHITE, sz: int = 18) -> void:
	overlay.add_text(wpos, s, col, sz)


# ------------------------------------------------------------------ story & flow
func dialogue_active() -> bool:
	return not dialogue.is_empty()


func open_dialogue(speaker: String, title: String, text: String, portrait_id: String = "") -> void:
	dialogue = {"speaker": speaker, "title": title, "text": text, "portrait": portrait_id}
	if player != null:
		player.lmb = false
		player.path.clear()
	sfx.play("click")


func close_dialogue() -> void:
	dialogue.clear()
	sfx.play("click")


func modal_open() -> bool:
	return (inv != null and inv.visible) or (settings_ui != null and settings_ui.visible) or (shop != null and shop.visible) or (creator_ui != null and creator_ui.visible) or (waypoint_ui != null and waypoint_ui.visible) or (world_map_ui != null and world_map_ui.visible) or (stats_ui != null and stats_ui.visible) or (skills_ui != null and skills_ui.visible) or (roster_ui != null and roster_ui.visible) or (mp_ui != null and mp_ui.visible) or (rankings_ui != null and rankings_ui.visible) or (trade_ui != null and trade_ui.visible) or (hub_ui != null and hub_ui.visible) or (cinematic_mgr != null and cinematic_mgr.active)


func close_all_modals(except_ui = null) -> void:
	for ui_n in [inv, settings_ui, shop, creator_ui, waypoint_ui, world_map_ui, stats_ui, skills_ui, roster_ui, mp_ui, rankings_ui, hub_ui]:
		if ui_n != null and ui_n != except_ui and ui_n.visible:
			if ui_n.has_method("close"):
				ui_n.close()
			else:
				ui_n.visible = false
	if trade_ui != null and trade_ui != except_ui and trade_ui.visible:
		trade_ui.close_cancel()


func is_chat_typing() -> bool:
	return chat_hud != null and chat_hud.is_typing()


func refresh_rankings(push_now: bool = false) -> void:
	if rankings == null:
		return
	rankings.record_all_local_roster(self)
	if player != null and state == "playing":
		rankings.record_local_hero(self, push_now)


func stop_player_move() -> void:
	if player != null:
		player.lmb = false
		player.path.clear()
		player.target = null


func request_autosave() -> void:
	_autosave_dirty = true


func save_all(notify: bool = true) -> bool:
	_autosave_dirty = false
	Settings.save_settings()
	var ok: bool = true
	if player != null and state != "title" and state != "build_select" and state != "splash" and state != "hero_create":
		ok = Settings.save_hero(self)
		if rankings != null:
			rankings.record_local_hero(self, false)
	if ok:
		var dt: Dictionary = Time.get_time_dict_from_system()
		last_saved_time = "%02d:%02d:%02d" % [int(dt.get("hour", 0)), int(dt.get("minute", 0)), int(dt.get("second", 0))]
		if notify and hud != null:
			sfx.play("buff", -4.0)
			hud.log_msg("Hero, Story & Stats Saved (%s)" % last_saved_time, Color(0.45, 1.0, 0.58))
	return ok


func save_and_title() -> void:
	save_all(false)
	if net != null and net.is_multiplayer():
		net.disconnect_to_solo(false)
	sfx.play("click")
	_start_title()


func save_and_quit() -> void:
	save_all(false)
	if net != null and net.is_multiplayer():
		net.disconnect_to_solo(false)
	sfx.play("click")
	get_tree().quit()


func town_waypoint_pos() -> Vector3:
	if dungeon == null or dungeon.rooms.is_empty():
		return Vector3.ZERO
	return dungeon.room_center_3d(dungeon.start_room) + Vector3(0.0, 0.0, 3.2)


func teleport_player_to(dest: Vector3, label: String = "") -> void:
	if player == null or player.dead:
		return
	vfx.ring(player.position, 0.35, 3.8, 0.45, Color(0.35, 0.88, 1.0))
	vfx.burst(player.position, Color(0.38, 0.9, 1.0), 18, 7.0, 0.9, 0.5)
	player.position = Vector3(dest.x, 0.0, dest.z)
	player.path.clear()
	player.target = null
	player.lmb = false
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			var a: float = randf() * TAU
			m.position = dungeon.ray_clip(player.position, player.position + Vector3(cos(a) * 2.0, 0.0, sin(a) * 2.0), m.radius)
	vfx.ring(player.position, 0.4, 4.4, 0.55, Color(0.38, 0.9, 1.0))
	vfx.burst(player.position, Color(0.45, 0.95, 1.0), 22, 8.0, 1.0, 0.6)
	sfx.play("portal", -4.0)
	dungeon.reveal(player.position, 6)
	if label != "":
		hud.log_msg("Teleported to %s" % label, Color(0.42, 0.92, 1.0))


func warp_to_floor(target_floor: int, b_idx: int = -1) -> void:
	var want_b: int = b_idx
	if not world_boss_mode and not duel_arena_mode and target_floor == floor_n and (want_b < 0 or want_b == dungeon.theme_idx):
		teleport_player_to(town_waypoint_pos() + Vector3(0, 0, -1.6), "Ashfall Town")
		return
	world_boss_mode = false
	vaelkor_mode = false
	activity_mode = ""
	duel_arena_mode = false
	floor_n = maxi(1, target_floor)
	biome_override = want_b
	sfx.play("portal")
	build_floor(false, -1, -1, false, false)


func warp_to_biome(biome_id: String, target_floor: int = -1, force_weather: String = "", act_mode: String = "") -> void:
	var b: BiomeDef = Biomes.get_by_id(biome_id)
	if b == null:
		return
	world_boss_mode = false
	vaelkor_mode = false
	duel_arena_mode = false
	activity_mode = act_mode
	floor_n = maxi(1, target_floor) if target_floor > 0 else maxi(1, floor_n)
	biome_override = b.theme_idx
	sfx.play("portal")
	build_floor(false, -1, -1, false, false)
	if weather_mgr != null and force_weather != "":
		weather_mgr.set_weather(force_weather, 140.0, 1.0, true)


func enter_vaelkor_arena() -> void:
	if player == null or state != "playing":
		return
	vaelkor_mode = true
	activity_mode = "vaelkor"
	biome_override = 17 # Ashen Badlands
	sfx.play("roar", -2.0, 0.80)
	build_floor(false, -1, -1, true, false)
	if weather_mgr != null:
		weather_mgr.set_weather("ashfall_storm", 180.0, 1.15, true)
	var arena_c: Vector3 = dungeon.room_center_3d(dungeon.boss_room)
	var entry_p: Vector3 = dungeon.ray_clip(arena_c, arena_c + Vector3(-4.4, 0.0, 1.4), 0.7)
	teleport_player_to(entry_p, "Caldera of the Ashen Sovereign")
	if cinematic_mgr != null and not Settings.test_mode:
		cinematic_mgr.play_vaelkor_intro(arena_c, false)
	else:
		hud.show_banner("VAELKOR, THE ASHEN SOVEREIGN", "Season 1 Pinnacle Boss · 3 Escalating Phases!", true)


func craft_recipe(recipe_id: String) -> Dictionary:
	if player == null:
		return {"ok": false, "msg": "No active hero."}
	var rec: Dictionary = {}
	for r in Biomes.CRAFT_RECIPES:
		if String(r["id"]) == recipe_id:
			rec = r
			break
	if rec.is_empty():
		return {"ok": false, "msg": "Unknown recipe."}
	var g_cost: int = int(rec["gold"])
	if player.gold < g_cost:
		return {"ok": false, "msg": "Need %d Gold." % g_cost}
	var mats_req: Dictionary = rec.get("mats", {})
	for mk in mats_req.keys():
		if int(materials.get(mk, 0)) < int(mats_req[mk]):
			return {"ok": false, "msg": "Missing %s." % Biomes.material_name(String(mk))}
	# Deduct costs cleanly
	player.gold -= g_cost
	for mk in mats_req.keys():
		materials[mk] = maxi(0, int(materials.get(mk, 0)) - int(mats_req[mk]))
	var out_msg: String = "Crafted %s!" % rec["name"]
	match recipe_id:
		"temper_weapon_mat":
			var wp = player.equipment.get("weapon", null)
			if wp is Dictionary:
				wp["dmin"] = int(round(float(wp["dmin"]) * 1.10))
				wp["dmax"] = int(round(float(wp["dmax"]) * 1.10))
				player.recalc()
				out_msg = "Tempered %s (+10%% Damage)!" % wp["name"]
		"reinforce_armor_mat":
			var ch = player.equipment.get("chest", null)
			if ch is Dictionary:
				ch["armor"] = int(ch.get("armor", 0)) + 18
				player.recalc()
				out_msg = "Reinforced %s (+18 Armor)!" % ch["name"]
		"forge_regional_cache":
			# Preserves strict 1.0% Legendary loot policy!
			var it: Dictionary = Items.generate(area_level + 1, 0.9)
			player.add_item(it)
			out_msg = "Forged %s (iLv %d)!" % [it["name"], int(it["ilvl"])]
		"void_transmute_crystal":
			player.crystals += 1
			out_msg = "Transmuted +1 Arcane Crystal!"
		"brew_ashen_ward":
			player.buffs["ashen_ward"] = 600.0
			player.recalc()
			out_msg = "Activated Ward of the Badlands (+15% Dmg, +20 Armor for 10m)!"
	if season_mgr != null:
		season_mgr.record_metric("crafts_done", 1)
	if quest_mgr != null:
		quest_mgr.on_item_crafted()
	save_all(false)
	return {"ok": true, "msg": out_msg}


func enter_duel_arena(fixed_seed: int = 777001, save_return: bool = true) -> Vector3:
	if player == null or state != "playing":
		return Vector3.ZERO
	if save_return and not duel_arena_mode and dungeon != null:
		_pre_duel_snapshot = {
			"floor_n": floor_n,
			"biome_override": biome_override,
			"world_boss_mode": world_boss_mode,
			"seed": dungeon.last_seed,
			"mod_idx": cur_mod_idx,
			"shrines_done": shrines_done,
			"boss_slain": boss_slain,
		}
	sfx.play("roar", -4.0, 1.05)
	build_floor(false, fixed_seed, 0, false, true)
	return dungeon.room_center_3d(dungeon.start_room)


func leave_duel_arena() -> void:
	if not duel_arena_mode:
		return
	if net != null and net.is_duel_active():
		net.forfeit_duel()
	duel_arena_mode = false
	var snap: Dictionary = _pre_duel_snapshot.duplicate(true)
	_pre_duel_snapshot.clear()
	if not snap.is_empty():
		floor_n = maxi(1, int(snap.get("floor_n", 1)))
		biome_override = int(snap.get("biome_override", -1))
		shrines_done = maxi(0, int(snap.get("shrines_done", 0)))
		boss_slain = bool(snap.get("boss_slain", false))
		build_floor(true, int(snap.get("seed", -1)), int(snap.get("mod_idx", -1)), bool(snap.get("world_boss_mode", false)), false)
	else:
		build_floor(true, -1, -1, false, false)
	if hud != null:
		hud.log_msg("Returned from Duel Colosseum to Ashfall Sanctuary", Color(0.55, 0.92, 1.0))


func warp_random_biome() -> void:
	world_boss_mode = false
	var pool: Array = []
	for i in Data.THEMES.size():
		if dungeon == null or i != dungeon.theme_idx:
			pool.append(i)
	var pick: int = int(pool[randi() % pool.size()]) if not pool.is_empty() else (randi() % Data.THEMES.size())
	biome_override = pick
	sfx.play("portal")
	build_floor(false, -1, -1, false)
	hud.log_msg("Rolled Random Realm: %s (%s)!" % [dungeon.theme["name"], dungeon.layout_name], dungeon.theme["torch"])


func active_world_boss() -> Dictionary:
	return Data.WORLD_BOSSES[posmod(world_boss_idx, Data.WORLD_BOSSES.size())]


func enter_world_boss_raid(wb_i: int = -1) -> void:
	if player == null or state != "playing":
		return
	if wb_i >= 0:
		world_boss_idx = posmod(wb_i, Data.WORLD_BOSSES.size())
	var wb: Dictionary = active_world_boss()
	biome_override = int(wb["biome_idx"])
	sfx.play("roar", -3.0, 0.85)
	build_floor(false, -1, -1, true)
	# Position hero right at the Colosseum entrance facing the colossal Titan!
	var arena_c: Vector3 = dungeon.room_center_3d(dungeon.boss_room)
	var entry_p: Vector3 = dungeon.ray_clip(arena_c, arena_c + Vector3(-3.8, 0.0, 1.4), 0.7)
	teleport_player_to(entry_p, "World Boss Colosseum")
	hud.show_banner("WORLD BOSS AWAKENED!", "%s  ·  %s" % [wb["name"], wb["title"]], true)
	hud.log_msg("WORLD BOSS RAID: %s (%s)" % [wb["name"], wb["title"]], wb.get("aura", Color(1.0, 0.45, 0.2)))


func _cam_orbit_offset() -> Vector3:
	var cmode: int = int(Settings.data.get("cam_mode", 0))
	var base: Vector3 = Settings.cam_offset() * cam_zoom_cur
	if cmode == 2:
		# 2D Top-Down View: steep overhead flat vantage (classic 2D ARPG perspective)
		var vert2d: float = base.y * 1.72
		var horiz2d: float = maxf(2.0, base.z * 0.22)
		return Vector3(sin(cam_yaw_cur) * horiz2d, vert2d, cos(cam_yaw_cur) * horiz2d)
	var horiz: float = base.z * (1.0 - cam_pitch_cur * 0.35)
	var vert: float = base.y * (1.0 + cam_pitch_cur * 0.55)
	return Vector3(sin(cam_yaw_cur) * horiz, vert, cos(cam_yaw_cur) * horiz)


func cycle_cam_mode() -> void:
	var next_m: int = (int(Settings.data.get("cam_mode", 0)) + 1) % 3
	Settings.data["cam_mode"] = next_m
	Settings.save_settings()
	if next_m == 2:
		cam_pitch = 0.0
	if sfx != null:
		sfx.play("click", -6.0)
	if hud != null:
		hud.log_msg("Camera View: %s  ([TAB] to switch)" % Settings.cam_mode_label(next_m), Color(0.55, 0.92, 1.0))


func _mouse_over_hud_chrome(mp: Vector2) -> bool:
	if hud == null:
		return false
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if hud.bottom_console_rect().grow(68.0).has_point(mp):
		return true
	if Rect2(0, 0, 380, 145).has_point(mp):
		return true
	if Rect2(vp.x - 275, 0, 275, 620).has_point(mp):
		return true
	if chat_hud != null and chat_hud.visible and Rect2(chat_hud.position, chat_hud.size).has_point(mp):
		return true
	return false


func reset_camera() -> void:
	cam_yaw = 0.0
	cam_pitch = 0.0
	cam_zoom_mult = 1.0
	if sfx != null:
		sfx.play("click", -8.0)


func toggle_town_portal() -> void:
	if player == null or player.dead or state != "playing":
		return
	if duel_arena_mode:
		if net != null and net.is_duel_active():
			hud.log_msg("Finish or Forfeit the active Deathmatch Duel before leaving the Arena!", Color(1.0, 0.45, 0.35))
			return
		leave_duel_arena()
		return
	var wp: Vector3 = town_waypoint_pos()
	var in_town: bool = Vector2(player.position.x - wp.x, player.position.z - wp.z).length() < 12.5
	if not in_town:
		# Open bi-directional Town Portal from dungeon -> Ashfall Town!
		if dungeon_portal != null and is_instance_valid(dungeon_portal):
			dungeon_portal.queue_free()
		if town_portal != null and is_instance_valid(town_portal):
			town_portal.queue_free()
		dungeon_portal = WorldObjs3D.TownPortal3D.new()
		dungeon_portal.setup(self, player.position, "town")
		entities.add_child(dungeon_portal)
		town_portal = WorldObjs3D.TownPortal3D.new()
		town_portal.setup(self, wp + Vector3(2.3, 0.0, 0.0), "dungeon")
		entities.add_child(town_portal)
		teleport_player_to(wp + Vector3(0.0, 0.0, -1.5), "Ashfall Walled Town")
	else:
		if dungeon_portal != null and is_instance_valid(dungeon_portal):
			var back_pos: Vector3 = dungeon_portal.position
			teleport_player_to(back_pos, "Dungeon Return Portal")
		else:
			waypoint_ui.open()


func nearest_interactable() -> Dictionary:
	if player == null or state != "playing" or player.dead:
		return {}
	var best_d: float = 3.4
	var out: Dictionary = {}
	if waypoint != null and is_instance_valid(waypoint):
		var dw: float = Vector2(waypoint.position.x - player.position.x, waypoint.position.z - player.position.z).length()
		if dw < best_d:
			best_d = dw
			out = {"kind": "waypoint", "obj": waypoint, "label": "Ashfall Waypoint", "sub": "Fast-Travel Teleportation Map", "color": Color(0.38, 0.9, 1.0)}
	for tp in [town_portal, dungeon_portal]:
		if tp != null and is_instance_valid(tp):
			var dt: float = Vector2(tp.position.x - player.position.x, tp.position.z - player.position.z).length()
			if dt < best_d:
				best_d = dt
				out = {"kind": "town_portal", "obj": tp, "label": tp.label, "sub": "Teleport instantly", "color": Color(0.42, 0.94, 1.0)}
	for n in npcs:
		if is_instance_valid(n):
			var d: float = Vector2(n.position.x - player.position.x, n.position.z - player.position.z).length()
			if d < best_d:
				best_d = d
				out = {"kind": "npc", "obj": n, "label": n.display_name, "sub": n.subtitle, "color": n.accent}
	for g in guards:
		if is_instance_valid(g):
			var dg: float = Vector2(g.position.x - player.position.x, g.position.z - player.position.z).length()
			if dg < best_d:
				best_d = dg
				out = {"kind": "guard", "obj": g, "label": g.display_name, "sub": "Toggle Roving / Standby", "color": g.accent}
	for sh in shrines:
		if is_instance_valid(sh) and not sh.activated:
			var d2: float = Vector2(sh.position.x - player.position.x, sh.position.z - player.position.z).length()
			if d2 < best_d:
				best_d = d2
				out = {"kind": "shrine", "obj": sh, "label": sh.shrine_name, "sub": "Activate Relic Shrine", "color": sh.color}
	if portal != null and is_instance_valid(portal):
		var d3: float = Vector2(portal.position.x - player.position.x, portal.position.z - player.position.z).length()
		if d3 < 3.6:
			out = {"kind": "portal", "obj": portal, "label": "Descent Portal", "sub": "Enter Next Act", "color": Color(0.84, 0.68, 1.0)}
	return out


func handle_hud_click(pos: Vector2) -> bool:
	# Incoming Duel / Trade Invite Accept & Decline buttons
	if net != null and (not net.pending_duel_invite.is_empty() or not net.pending_trade_invite.is_empty()):
		if hud.invite_accept_rect().has_point(pos):
			stop_player_move()
			if not net.pending_duel_invite.is_empty():
				net.accept_duel_invite()
			else:
				net.accept_trade_invite()
			return true
		if hud.invite_decline_rect().has_point(pos):
			stop_player_move()
			if not net.pending_duel_invite.is_empty():
				net.decline_duel_invite()
			else:
				net.decline_trade_invite()
			return true
	# Active Deathmatch Duel Forfeit button
	if net != null and net.is_duel_active() and hud.duel_forfeit_rect().has_point(pos):
		stop_player_move()
		net.forfeit_duel()
		return true
	# Active Co-Op Party Frame [Duel] & [Trade] buttons
	if net != null and net.is_multiplayer():
		var ri_c: int = 0
		for pid_k in net.remote_heroes.keys():
			var rh_c = net.remote_heroes[pid_k]
			if not is_instance_valid(rh_c):
				continue
			if hud.party_duel_rect(ri_c).has_point(pos):
				stop_player_move()
				net.send_duel_invite(int(pid_k), 3)
				sfx.play("roar", -6.0, 1.15)
				return true
			if hud.party_trade_rect(ri_c).has_point(pos):
				stop_player_move()
				net.send_trade_invite(int(pid_k))
				sfx.play("coin", -6.0)
				return true
			ri_c += 1
	if hud.hud_rankings_rect().has_point(pos):
		stop_player_move()
		rankings_ui.toggle()
		return true
	if hud.has_method("hud_hub_rect") and hud.hud_hub_rect().has_point(pos):
		stop_player_move()
		hub_ui.toggle(0)
		return true
	if hud.hud_wb_rect().has_point(pos):
		stop_player_move()
		enter_world_boss_raid()
		return true
	if hud.hud_coop_rect().has_point(pos):
		stop_player_move()
		mp_ui.open()
		return true
	if hud.hud_mount_rect().has_point(pos):
		stop_player_move()
		if player != null and player.equipped_mount != "":
			player.toggle_mount()
		else:
			shop.return_mode = "torin"
			shop.open_for("mounts")
		return true
	if hud.hud_map_rect().has_point(pos):
		stop_player_move()
		world_map_ui.toggle()
		return true
	if hud.hud_cam_mode_rect().has_point(pos):
		cycle_cam_mode()
		return true
	if hud.hud_cam_left_rect().has_point(pos):
		cam_yaw -= PI * 0.25
		sfx.play("click", -10.0)
		return true
	if hud.hud_cam_reset_rect().has_point(pos):
		reset_camera()
		return true
	if hud.hud_cam_right_rect().has_point(pos):
		cam_yaw += PI * 0.25
		sfx.play("click", -10.0)
		return true
	if hud.hud_tp_rect().has_point(pos):
		toggle_town_portal()
		return true
	if hud.hud_skills_rect().has_point(pos):
		stop_player_move()
		skills_ui.toggle()
		return true
	for i in 7:
		if hud.hud_btn_rect(i).has_point(pos):
			match i:
				0:
					stop_player_move()
					inv.toggle()
				1:
					stop_player_move()
					stats_ui.toggle()
				2: player.swap_build()
				3:
					stop_player_move()
					creator_ui.open_wardrobe()
				4: save_all(true)
				5:
					stop_player_move()
					settings_ui.toggle()
				6:
					stop_player_move()
					get_tree().paused = true
					sfx.play("click")
			return true
	# Action bar slot clicks (prevent moving behind the bottom console)
	if hud.bottom_console_rect().has_point(pos):
		for si in 6:
			if hud.skill_slot_rect(si).has_point(pos):
				if si == 4:
					player._dodge()
				elif si == 5:
					player.drink_potion()
				elif si < 4:
					player._use(si, player.position + player.facing * 5.0)
				return true
		return true
	return false


func npc_near(pos: Vector3, r: float):
	for n in npcs:
		if is_instance_valid(n) and Vector2(n.position.x - pos.x, n.position.z - pos.z).length() < r:
			return n
	return null


func guard_near(pos: Vector3, r: float):
	for g in guards:
		if is_instance_valid(g) and Vector2(g.position.x - pos.x, g.position.z - pos.z).length() < r:
			return g
	return null


func interact_npc(npc) -> void:
	if npc == null:
		return
	npc.talked = true
	if quest_mgr != null:
		quest_mgr.on_npc_talked(npc.role)
	if npc.role == "rowan":
		open_dialogue(cur_act["intro_speaker"], "%s — %s" % [cur_act["act"], cur_act["title"]], cur_act["intro_text"], player.cls_id)
	else:
		shop.open_for(npc.role)


func on_shrine_activated(sh, from_net: bool = false) -> void:
	shrines_done += 1
	if not from_net and net != null and net.is_multiplayer():
		var sh_i: int = shrines.find(sh)
		if sh_i >= 0:
			net.broadcast_shrine_activated(sh_i)
	var cur_bid: String = String(dungeon.theme.get("id", "crypt")) if dungeon != null else "crypt"
	if quest_mgr != null:
		quest_mgr.on_shrine_activated(cur_bid)
	if season_mgr != null:
		season_mgr.record_metric("shrines", 1)
	if event_mgr != null:
		event_mgr.on_gameplay_progress("shrines", 1)
	sfx.play("levelup", -3.0)
	vfx.ring(sh.position, 0.5, 6.5, 0.65, sh.color)
	vfx.burst(sh.position, sh.color, 26, 9.0, 1.1, 0.75)
	shake(0.35)
	player.add_xp(38.0 * floor_n)
	player.gold += 6 + 2 * area_level
	_spawn_item(sh.position, Items.generate(area_level, 0.95))
	# Weaken the floor boss!
	if boss != null and is_instance_valid(boss) and not boss.dead:
		boss.max_hp *= 0.88
		boss.hp = minf(boss.hp, boss.max_hp)
	var lore_arr: Array = cur_act.get("lore", [])
	var lore_txt: String = lore_arr[(shrines_done - 1) % lore_arr.size()] if lore_arr.size() > 0 else ""
	hud.show_banner("%s %s (%d/%d)" % [cur_act["shrine_name"], cur_act["shrine_verb"], shrines_done, shrines_total], "Boss weakened!  +Bonus Loot")
	if lore_txt != "":
		hud.log_msg(lore_txt, Color(0.95, 0.88, 0.68))
	save_all(false)


func _start_title() -> void:
	get_tree().paused = false
	if pet_companion != null and is_instance_valid(pet_companion):
		pet_companion.queue_free()
		pet_companion = null
	inv.visible = false
	if settings_ui != null:
		settings_ui.visible = false
	if shop != null:
		shop.visible = false
	if creator_ui != null:
		creator_ui.visible = false
	if waypoint_ui != null:
		waypoint_ui.visible = false
	if world_map_ui != null:
		world_map_ui.visible = false
	if stats_ui != null:
		stats_ui.visible = false
	if skills_ui != null:
		skills_ui.visible = false
	if roster_ui != null:
		roster_ui.visible = false
	if mp_ui != null:
		mp_ui.visible = false
	if rankings_ui != null:
		rankings_ui.visible = false
	if trade_ui != null:
		trade_ui.visible = false
	if chat_hud != null:
		chat_hud.visible = false
	if hub_ui != null:
		hub_ui.close()
	if cinematic_mgr != null:
		cinematic_mgr.stop_cinematic()
	pending_new_slot = -1
	dialogue.clear()
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for m in minions.duplicate():
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	shrines.clear()
	npcs.clear()
	guards.clear()
	item_pickups.clear()
	for c in entities.get_children():
		c.queue_free()
	player = null
	boss = null
	portal = null
	last_target = null
	vfx.clear_all()
	state = "title"
	_user_picked_diff = false
	if Settings.has_save():
		var sv_t: Dictionary = Settings.peek_save()
		var d_sv: String = String(sv_t.get("story_difficulty", "normal"))
		if Data.DIFFICULTIES.has(d_sv):
			story_difficulty = d_sv
	floor_n = 1
	area_level = 1
	dungeon.generate(1)
	title_room = 0
	var c0: Vector3 = dungeon.room_center_3d(0)
	camera.position = c0 + Vector3(0, 14.5, 11.5)
	camera.look_at(c0 + Vector3(0, 0.8, 0), Vector3.UP)
	fade = 1.0
	fade_target = 0.0


func select_class(cls_id: String) -> void:
	selected_cls = cls_id
	state = "build_select"
	sfx.play("click")


func start_game(cls_id: String, build_idx: int = 0, app_override: Dictionary = {}, stats_override: Dictionary = {}, skip_build: bool = false) -> void:
	# Assign a fresh open character slot automatically so creating a new hero NEVER overwrites existing characters!
	if pending_new_slot >= 0:
		Settings.select_slot(pending_new_slot)
		pending_new_slot = -1
	else:
		var emp_slot: int = Settings.first_empty_slot()
		if emp_slot >= 0:
			Settings.select_slot(emp_slot)
	if player != null:
		player.queue_free()
	for m in minions.duplicate():
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	player = Player3D.new()
	player.setup(self, cls_id, build_idx, app_override, stats_override)
	entities.add_child(player)
	kills = 0
	bounty_claimed_kills = 0
	town_rank = 1
	mayor_grant_claimed = 0
	floor_n = 1
	highest_floor = 1
	completed_acts = []
	story_seen_floors = []
	shrines_done = 0
	boss_slain = false
	world_boss_mode = false
	vaelkor_mode = false
	activity_mode = ""
	world_boss_kills = 0
	world_boss_idx = 0
	biome_override = -1
	realm_type = pending_realm_type if pending_realm_type in ["eternal", "seasonal"] else "eternal"
	active_season_id = SeasonMgr.ACTIVE_SEASON_ID if realm_type == "seasonal" else ""
	campaign_skipped = pending_campaign_skip and SeasonMgr.is_campaign_skip_unlocked()
	pending_realm_type = "eternal"
	pending_campaign_skip = false
	discovered_biomes = ["crypt"]
	biome_exploration = {"crypt": 10}
	materials = {"iron_ore": 2}
	adventure_state = {"claimed_events": [], "completed_bounties": [], "completed_hunts": [], "pois": []}
	seasonal_data = SeasonMgr.default_seasonal_data(realm_type, active_season_id)
	endgame_data = {"abyss_floor": 1, "nightmare_tier": 1, "ascension_rank": 0, "contracts_done": 0, "regional_bosses_slain": []}
	unlocked_titles = ["Survivor of Ashfall"]
	active_title = "Survivor of Ashfall"
	unlocked_cosmetics = []
	achievements = []
	codex_unlocked = ["lore_black_star"]
	if campaign_skipped:
		for ai_skip in range(1, Story.ACTS.size() + 1):
			completed_acts.append(ai_skip)
	# Merge account-wide permanent cosmetics/titles/mounts/pets onto new seasonal/eternal hero
	var acc_m: Dictionary = SeasonMgr.load_account_meta()
	for t_a in acc_m.get("titles", []):
		if not unlocked_titles.has(String(t_a)):
			unlocked_titles.append(String(t_a))
	for c_a in acc_m.get("cosmetics", []):
		if not unlocked_cosmetics.has(String(c_a)):
			unlocked_cosmetics.append(String(c_a))
	for m_a in acc_m.get("mounts", []):
		if Data.MOUNTS.has(String(m_a)) and not player.owned_mounts.has(String(m_a)):
			player.owned_mounts.append(String(m_a))
	for p_a in acc_m.get("pets", []):
		if Data.PETS.has(String(p_a)) and not player.owned_pets.has(String(p_a)):
			player.owned_pets.append(String(p_a))
	if quest_mgr != null:
		quest_mgr.reset_for_new_hero(realm_type, active_season_id, completed_acts, cls_id)
	state = "playing"
	hud.help_t = 30.0
	if not skip_build:
		build_floor(false)
	sfx.play("click")


func continue_saved_hero(slot_idx: int = -1, skip_build: bool = false) -> void:
	if slot_idx >= 0:
		Settings.select_slot(slot_idx)
	var sv: Dictionary = Settings.peek_slot(Settings.active_slot) if slot_idx >= 0 else Settings.peek_save()
	if sv.is_empty():
		return
	var cid: String = String(sv.get("cls_id", "sorcerer"))
	if not Data.CLASSES.has(cid):
		cid = "sorcerer"
	var bidx: int = int(sv.get("build_idx", 0))
	if player != null:
		player.queue_free()
	for m in minions.duplicate():
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	player = Player3D.new()
	player.setup(self, cid, bidx)
	entities.add_child(player)
	var chosen_diff: String = story_difficulty
	var picked_override: bool = _user_picked_diff
	Settings.load_hero_into(self, player, Settings.active_slot)
	if picked_override and Data.DIFFICULTIES.has(chosen_diff):
		story_difficulty = chosen_diff
	_user_picked_diff = false
	state = "playing"
	hud.help_t = 20.0
	if not skip_build:
		build_floor(true)
	var d_lbl: String = String(Data.get_difficulty(story_difficulty)["name"])
	hud.log_msg("Welcome back, %s! (Slot #%d · Lv %d %s · %s · %d/14 Acts)" % [player.hero_name, Settings.active_slot + 1, player.level, player.cls["name"], d_lbl, completed_acts.size()], Color(0.55, 0.95, 0.65))
	sfx.play("levelup", -5.0)


func apply_network_realm(payload: Dictionary) -> void:
	## Synchronizes a joining Co-Op Client to the Host's exact deterministic 3D Realm!
	floor_n = maxi(1, int(payload.get("floor_n", 1)))
	biome_override = int(payload.get("biome_idx", -1))
	var d_net: String = String(payload.get("story_difficulty", "normal"))
	if Data.DIFFICULTIES.has(d_net):
		story_difficulty = d_net
	shrines_done = maxi(0, int(payload.get("shrines_done", 0)))
	boss_slain = bool(payload.get("boss_slain", false))
	var f_seed: int = int(payload.get("seed", -1))
	var f_mod: int = int(payload.get("mod_idx", 0))
	var wb_m: bool = bool(payload.get("world_boss_mode", false))
	var da_m: bool = bool(payload.get("duel_arena_mode", false))
	if payload.has("world_boss_idx"):
		world_boss_idx = posmod(int(payload["world_boss_idx"]), Data.WORLD_BOSSES.size())
	build_floor(true, f_seed, f_mod, wb_m, da_m)
	if weather_mgr != null and payload.has("weather_id"):
		weather_mgr.apply_network_weather(
			String(payload.get("weather_id", "cloudy")),
			float(payload.get("weather_intensity", 1.0)),
			float(payload.get("weather_timer", 120.0)),
			float(payload.get("time_of_day", 15.0)),
			String(payload.get("env_season", "autumn"))
		)
	close_dialogue()


func sync_pet_companion() -> void:
	if pet_companion != null and is_instance_valid(pet_companion):
		pet_companion.queue_free()
		pet_companion = null
	if player == null or player.equipped_pet == "" or not Data.PETS.has(player.equipped_pet):
		return
	pet_companion = WorldObjs3D.PetCompanion3D.new()
	pet_companion.setup(self, player.equipped_pet, player.position + Vector3(1.2, 0.0, -0.8))
	entities.add_child(pet_companion)


func build_floor(restoring_save: bool = false, fixed_seed: int = -1, fixed_mod_idx: int = -1, is_wb_arena: bool = false, is_duel_arena: bool = false) -> void:
	duel_arena_mode = is_duel_arena
	world_boss_mode = is_wb_arena and not is_duel_arena
	var saved_shrines: int = shrines_done if restoring_save else 0
	var saved_boss_slain: bool = boss_slain if restoring_save else false
	var saved_grant: int = mayor_grant_claimed if restoring_save else 0
	_next_enemy_net_id = 1
	enemies_by_net_id.clear()
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	shrines.clear()
	npcs.clear()
	guards.clear()
	item_pickups.clear()
	var keep_minions: Array = []
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			keep_minions.append(m)
	for c in entities.get_children():
		if c != player and not keep_minions.has(c):
			c.queue_free()
	minions = keep_minions
	vfx.clear_all()
	portal = null
	waypoint = null
	town_portal = null
	dungeon_portal = null
	boss = null
	last_target = null
	shrines_done = saved_shrines
	boss_slain = saved_boss_slain
	if not duel_arena_mode:
		highest_floor = maxi(highest_floor, floor_n)
	area_level = 1 + (floor_n - 1) * 2
	dungeon.generate(floor_n, biome_override, fixed_seed, world_boss_mode, duel_arena_mode)
	cur_act = Story.get_act(floor_n, biome_override if biome_override >= 0 else (dungeon.theme_idx if floor_n > Story.ACTS.size() else -1))
	cur_mod_idx = clampi(fixed_mod_idx, 0, Data.DUNGEON_MODS.size() - 1) if fixed_mod_idx >= 0 else (randi() % Data.DUNGEON_MODS.size())
	cur_mod = Data.DUNGEON_MODS[cur_mod_idx]
	shrines_total = int(cur_act["shrine_count"])
	Settings.apply_to_engine(self)
	var th: Dictionary = dungeon.theme
	var amb: Color = th["ambient"]
	env_node.environment.ambient_light_color = amb.lightened(0.28)
	env_node.environment.fog_light_color = amb.lerp(th.get("dir_col", amb), 0.35).darkened(0.28)
	if sky_mat != null:
		var dc: Color = th.get("dir_col", Color(0.68, 0.74, 0.92))
		sky_mat.sky_top_color = amb.darkened(0.62)
		sky_mat.sky_horizon_color = dc.lerp(amb, 0.45).darkened(0.18)
		sky_mat.ground_horizon_color = amb.darkened(0.32)
		sky_mat.ground_bottom_color = amb.darkened(0.75)
	if dir_light != null:
		dir_light.light_color = th.get("dir_col", Color(0.68, 0.74, 0.92))
		dir_light.light_energy = float(th.get("dir_e", 0.45))

	# Dynamic Biome discovery, exploration progress, weather & Quest/Season notifications (never in PvP Duel Arena!)
	var bdef: BiomeDef = Biomes.get_by_theme_idx(dungeon.theme_idx)
	if bdef != null and not duel_arena_mode:
		if not discovered_biomes.has(bdef.id):
			discovered_biomes.append(bdef.id)
			var er: Dictionary = bdef.exploration_rewards
			if player != null and int(er.get("xp", 0)) > 0:
				player.add_xp(float(er["xp"]))
				player.gold += int(er.get("gold", 0))
				var rmat: String = String(er.get("material", ""))
				if rmat != "":
					materials[rmat] = int(materials.get(rmat, 0)) + int(er.get("mat_amt", 3))
				var rtit: String = String(er.get("title", ""))
				if rtit != "" and not unlocked_titles.has(rtit):
					unlocked_titles.append(rtit)
				if hud != null:
					hud.log_msg("DISCOVERED %s! (+%d XP, +%dg)" % [bdef.name.to_upper(), int(er["xp"]), int(er.get("gold", 0))], bdef.map_color)
		biome_exploration[bdef.id] = mini(100, int(biome_exploration.get(bdef.id, 0)) + 15)
		if bdef.id == "ashen_badlands" and season_mgr != null:
			season_mgr.record_metric("visited_badlands", 1)
		if quest_mgr != null:
			quest_mgr.on_biome_entered(bdef.id)
		if weather_mgr != null:
			weather_mgr.on_biome_loaded(bdef)

	player.position = dungeon.room_center_3d(dungeon.start_room) + Vector3(0.0, 0.0, 0.6)
	player.path.clear()
	player.target = null
	player.lmb = false
	player.reset_reveal_cache()
	if player.rig != null:
		player.rig.set_mount(player.equipped_mount if (player.mounted and player.equipped_mount != "") else "")
		player.rig.apply_equipment_visuals(player.equipment)
	sync_pet_companion()
	mayor_grant_claimed = saved_grant
	for m in minions:
		var a: float = randf() * TAU
		m.position = dungeon.ray_clip(player.position, player.position + Vector3(cos(a) * 2.2, 0.0, sin(a) * 2.2), m.radius)
		m.heal_full()
	var coff: Vector3 = _cam_orbit_offset()
	_cam_look = player.position + Vector3(0, 0.85, 0)
	camera.position = player.position + coff
	camera.look_at(_cam_look, Vector3.UP)

	# Dedicated Blood-Moon Duel Colosseum skips Town NPCs, Guards, and PvE monsters!
	if duel_arena_mode:
		player.position = dungeon.room_center_3d(dungeon.start_room) + Vector3(-9.2, 0.0, 0.0)
		player.facing = Vector3(1.0, 0.0, 0.0)
		_cam_look = player.position + Vector3(0, 0.85, 0)
		camera.position = player.position + _cam_orbit_offset()
		camera.look_at(_cam_look, Vector3.UP)
		if net != null and net.is_multiplayer():
			net.rebuild_remote_heroes_in_world()
			if net.is_host() and fixed_seed < 0:
				net.broadcast_realm_sync()
		if hud != null:
			hud.show_banner("BLOOD-MOON DUEL ARENA", "Gladiator Colosseum  ·  Pure PvP Battleground  ·  [H] Exit Arena", true)
		dungeon.reveal(dungeon.room_center_3d(dungeon.start_room), 22)
		dungeon.flush_minimap()
		dungeon.update_light_culling(player.position)
		cull_t = 0.2
		return

	# 3D Ashfall Town Waypoint Pedestal & 8 Fortified Town NPCs (Houses + Watchtower & Walls!)
	var camp_c: Vector3 = dungeon.room_center_3d(dungeon.start_room)
	waypoint = WorldObjs3D.Waypoint3D.new()
	waypoint.setup(self, town_waypoint_pos())
	entities.add_child(waypoint)
	var npc_specs: Array = [
		["mayor", Vector3(0.0, 0.0, -6.3), 0.0],
		["garrick", Vector3(-6.8, 0.0, -4.8), 0.45],
		["rowan", Vector3(6.6, 0.0, -4.8), -0.45],
		["varek", Vector3(-8.4, 0.0, 0.8), PI * 0.5],
		["isolde", Vector3(8.2, 0.0, 1.4), -PI * 0.5],
		["seraphina", Vector3(-5.8, 0.0, 5.2), PI - 0.35],
		["lyra", Vector3(5.8, 0.0, 5.2), -PI + 0.35],
		["torin", Vector3(0.0, 0.0, 8.0), PI],
	]
	for sp in npc_specs:
		var n := WorldObjs3D.SanctuaryNpc3D.new()
		var np: Vector3 = dungeon.ray_clip(camp_c, camp_c + (sp[1] as Vector3), 0.75)
		n.setup(self, np, sp[0], float(sp[2]))
		entities.add_child(n)
		npcs.append(n)

	# Standby Gate Sentinels flanking EVERY City Gate + 4 Roving Town Patrol Guards!
	var patrol_loop: Array = [
		camp_c + Vector3(-11.5, 0.0, -8.5),
		camp_c + Vector3(11.5, 0.0, -8.5),
		camp_c + Vector3(11.5, 0.0, 8.5),
		camp_c + Vector3(-11.5, 0.0, 8.5),
	]
	for pi in 4:
		var rg := WorldObjs3D.TownGuard3D.new()
		var start_p: Vector3 = dungeon.ray_clip(camp_c, patrol_loop[pi], 0.65)
		var rot_route: Array = []
		for k in 4:
			rot_route.append(dungeon.ray_clip(camp_c, patrol_loop[(pi + k) % 4], 0.65))
		rg.setup(self, start_p, "roving", 0.0, rot_route)
		entities.add_child(rg)
		guards.append(rg)
	for gt in dungeon.town_gates:
		var gpos: Vector3 = gt["pos"]
		var gyaw: float = float(gt["yaw"])
		var gspan: float = float(gt["span"])
		var right_v := Vector3(cos(gyaw), 0.0, -sin(gyaw))
		var inward: Vector3 = (camp_c - gpos)
		inward.y = 0.0
		inward = inward.normalized() if inward.length_squared() > 0.01 else Vector3.FORWARD
		var out_yaw: float = atan2(-inward.x, -inward.z)
		for side in [-1.0, 1.0]:
			var post: Vector3 = gpos + inward * 1.65 + right_v * (side * minf(gspan * 0.42, 2.2))
			var safe_post: Vector3 = dungeon.ray_clip(camp_c, post, 0.65)
			var sg := WorldObjs3D.TownGuard3D.new()
			sg.setup(self, safe_post, "standby", out_yaw, patrol_loop)
			entities.add_child(sg)
			guards.append(sg)

	seed(dungeon.last_seed ^ 0x5A3C91)
	_populate()
	randomize()
	if net != null and net.is_multiplayer():
		net.rebuild_remote_heroes_in_world()
		if net.is_host() and fixed_seed < 0:
			net.broadcast_realm_sync()
	# Restore persisted floor story progress (shrines & slain boss portal!) so reloading NEVER resets your Act!
	if restoring_save:
		for si in mini(shrines_done, shrines.size()):
			shrines[si].activated = true
		if boss_slain:
			if boss != null and is_instance_valid(boss):
				var bpos: Vector3 = boss.position
				enemies.erase(boss)
				boss.queue_free()
				boss = null
				portal = WorldObjs3D.Portal3D.new()
				portal.setup(self, bpos)
				entities.add_child(portal)
	if not world_boss_mode:
		hud.show_banner("%s  ·  %s" % [cur_act["act"], cur_act["title"]], "%s · %s · %s" % [cur_act["zone"], dungeon.layout_name, cur_mod.get("name", "")], true)
		var act_already_done: bool = (floor_n <= Story.ACTS.size() and completed_acts.has(floor_n))
		if not act_already_done and not story_seen_floors.has(floor_n):
			story_seen_floors.append(floor_n)
			open_dialogue(cur_act["intro_speaker"], "%s — %s" % [cur_act["act"], cur_act["title"]], cur_act["intro_text"], player.cls_id)
	dungeon.reveal(player.position, 7)
	dungeon.flush_minimap()
	dungeon.update_light_culling(player.position)
	cull_t = 0.2
	save_all(false)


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
	if duel_arena_mode:
		return
	if world_boss_mode:
		var ac: Vector3 = dungeon.room_center_3d(dungeon.boss_room)
		if vaelkor_mode:
			boss = spawn_vaelkor(ac)
			for si in dungeon.shrine_rooms.size():
				var ri_s: int = dungeon.shrine_rooms[si]
				var sh := WorldObjs3D.Shrine3D.new()
				sh.setup(self, dungeon.room_center_3d(ri_s), si, "Awakened Ashen Shrine", Color(1.0, 0.40, 0.12))
				entities.add_child(sh)
				shrines.append(sh)
				var eg = spawn_enemy(_pick_kind(), dungeon.random_pos_in_room(ri_s, 1, 0.9), true)
				if eg != null:
					eg.apply_cursed_variant()
		else:
			var wb: Dictionary = active_world_boss()
			boss = spawn_world_boss(wb, ac)
			# Place 2 Power Shrines in the North & South alcoves + 2 Elite Honor Guards flanking the arena
			for si in dungeon.shrine_rooms.size():
				var ri_s: int = dungeon.shrine_rooms[si]
				var sh := WorldObjs3D.Shrine3D.new()
				sh.setup(self, dungeon.room_center_3d(ri_s), si, "Titan Power Shrine", wb.get("aura", Color(1.0, 0.5, 0.2)))
				entities.add_child(sh)
				shrines.append(sh)
				spawn_enemy(_pick_kind(), dungeon.random_pos_in_room(ri_s, 1, 0.9), true)
		for _k in 4:
			spawn_enemy("barrel", dungeon.random_pos_in_room(dungeon.boss_room, 2, 0.7), false)
		return
	var cur_bdef: BiomeDef = Biomes.get_by_theme_idx(dungeon.theme_idx)
	var is_corr_zone: bool = (activity_mode == "corrupted_dungeon") or (season_mgr != null and cur_bdef != null and season_mgr.is_biome_corrupted(cur_bdef.id))
	for i in dungeon.rooms.size():
		if i == dungeon.start_room:
			continue
		if i == dungeon.boss_room:
			if cur_bdef != null and cur_bdef.is_expanded and not cur_bdef.regional_boss.is_empty():
				boss = spawn_regional_boss(cur_bdef.regional_boss, dungeon.room_center_3d(i))
			else:
				boss = spawn_enemy("boss", dungeon.room_center_3d(i), false)
			for _k in 3:
				spawn_enemy("barrel", dungeon.random_pos_in_room(i, 1, 0.7), false)
			continue
		if dungeon.shrine_rooms.has(i):
			var s_idx: int = dungeon.shrine_rooms.find(i)
			var sh := WorldObjs3D.Shrine3D.new()
			sh.setup(self, dungeon.room_center_3d(i), s_idx, cur_act["shrine_name"], cur_act["shrine_color"])
			entities.add_child(sh)
			shrines.append(sh)
		if i == dungeon.treasure_room:
			# Hidden Golden Treasure Vault Room: 2 Golden Chests + 1 Guaranteed Arcane Crystal!
			var tc: Vector3 = dungeon.room_center_3d(i)
			spawn_enemy("chest", tc + Vector3(-1.4, 0.0, 0.0), false)
			spawn_enemy("chest", tc + Vector3(1.4, 0.0, 0.0), false)
			_spawn_crystal(tc + Vector3(0.0, 0.0, 1.2), 1)
		var diff: Dictionary = Data.get_difficulty(story_difficulty)
		var extra_m: int = int(cur_mod.get("extra_mobs", 0)) + int(diff.get("extra_mobs", 0))
		# Performance cap: floor mob growth caps cleanly so Floor 25-100 runs at locked smooth FPS!
		var floor_add: int = mini(int(floor_n / 2.0), 4)
		var n: int = clampi(randi_range(3, 5) + floor_add + extra_m, 2, 9)
		for _k in n:
			var kind_m: String = Biomes.pick_enemy_for(cur_bdef, floor_n)
			var em = spawn_enemy(kind_m, dungeon.random_pos_in_room(i, 1, 0.75), false)
			if is_corr_zone and em != null and randf() < 0.38:
				em.apply_cursed_variant()
		var elite_ch: float = clampf(0.5 + 0.05 * floor_n + float(diff.get("elite_bonus", 0.0)), 0.22, 0.95)
		if randf() < elite_ch:
			var kind: String = Biomes.pick_enemy_for(cur_bdef, floor_n)
			var base: Vector3 = dungeon.random_pos_in_room(i, 2, 0.9)
			var eel = spawn_enemy(kind, base, true)
			if is_corr_zone and eel != null and randf() < 0.55:
				eel.apply_cursed_variant()
			for _k in 2:
				var a: float = randf() * TAU
				spawn_enemy(kind, dungeon.ray_clip(base, base + Vector3(cos(a) * 3.0, 0.0, sin(a) * 3.0), 0.7), false)
		for _k in randi_range(0, 2):
			spawn_enemy("barrel", dungeon.random_pos_in_room(i, 1, 0.7), false)
		if randf() < 0.42:
			spawn_enemy("chest", dungeon.random_pos_in_room(i, 1, 0.8), false)
	# Apply extra modifier chests across random dungeon rooms
	var ec: int = int(cur_mod.get("extra_chests", 0))
	for _ci in ec:
		if dungeon.rooms.size() > 2:
			var ri: int = randi_range(1, dungeon.rooms.size() - 1)
			if ri != dungeon.boss_room:
				spawn_enemy("chest", dungeon.random_pos_in_room(ri, 1, 0.8), false)


func spawn_world_boss(wb_def: Dictionary, pos: Vector3) -> Enemy3D:
	var e := Enemy3D.new()
	e.setup_world_boss(self, wb_def, area_level)
	e.net_id = _next_enemy_net_id
	_next_enemy_net_id += 1
	enemies_by_net_id[e.net_id] = e
	e.position = Vector3(pos.x, 0.0, pos.z)
	entities.add_child(e)
	enemies.append(e)
	return e


func spawn_vaelkor(pos: Vector3) -> Enemy3D:
	var e := Enemy3D.new()
	e.setup_vaelkor(self, maxi(area_level, 10))
	e.net_id = _next_enemy_net_id
	_next_enemy_net_id += 1
	enemies_by_net_id[e.net_id] = e
	e.position = Vector3(pos.x, 0.0, pos.z)
	entities.add_child(e)
	enemies.append(e)
	return e


func spawn_regional_boss(rb_def: Dictionary, pos: Vector3) -> Enemy3D:
	var e := Enemy3D.new()
	e.setup_regional_boss(self, rb_def, area_level)
	e.net_id = _next_enemy_net_id
	_next_enemy_net_id += 1
	enemies_by_net_id[e.net_id] = e
	e.position = Vector3(pos.x, 0.0, pos.z)
	entities.add_child(e)
	enemies.append(e)
	return e


func spawn_enemy(kind: String, pos: Vector3, elite: bool, minion_flag: bool = false) -> Enemy3D:
	var e := Enemy3D.new()
	e.setup(self, kind, area_level, elite)
	e.net_id = _next_enemy_net_id
	_next_enemy_net_id += 1
	enemies_by_net_id[e.net_id] = e
	e.position = Vector3(pos.x, 0.0, pos.z)
	e.minion = minion_flag
	if minion_flag:
		e.aggro = true
	entities.add_child(e)
	enemies.append(e)
	return e


func get_enemy_by_net_id(nid: int):
	return enemies_by_net_id.get(nid, null)


func spawn_minion(kind: String, pos: Vector3) -> Minion3D:
	var m := Minion3D.new()
	m.setup(self, kind)
	m.position = Vector3(pos.x, 0.0, pos.z)
	entities.add_child(m)
	minions.append(m)
	vfx.ring(pos, 0.25, 1.5, 0.3, Data.MINIONS[kind]["color"])
	vfx.burst(pos, Data.MINIONS[kind]["color"], 10, 5.0, 0.8, 0.4)
	return m


func count_player_minions(kind: String = "") -> int:
	var n: int = 0
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			if kind == "" or m.kind == kind:
				n += 1
	return n


func count_enemy_minions() -> int:
	var n: int = 0
	for e in enemies:
		if is_instance_valid(e) and e.minion and not e.dead:
			n += 1
	return n


func add_corpse(pos: Vector3) -> void:
	if player != null and player.cls_id == "necromancer":
		vfx.add_corpse(pos)


func spawn_proj(o: Dictionary) -> void:
	var pr := Proj3D.new()
	pr.setup(self, o)
	entities.add_child(pr)


func spawn_hazard(pos: Vector3, radius: float, delay: float, dmg: float, color: Color) -> void:
	var h := WorldObjs3D.Hazard3D.new()
	h.setup(self, pos, radius, delay, dmg, color)
	entities.add_child(h)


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
	player.revive(dungeon.room_center_3d(dungeon.start_room))
	state = "playing"
	hud.show_banner("You rise again", cur_act["zone"])
	sfx.play("levelup", -6.0)


func ui_hover() -> bool:
	return get_viewport().gui_get_hovered_control() != null


# ------------------------------------------------------------------ combat helpers
func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)


func hitstop(dur: float) -> void:
	hitstop_t = maxf(hitstop_t, dur)


func enemy_near(pos: Vector3, r: float):
	var best = null
	var bd: float = r
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = Vector2(e.position.x - pos.x, e.position.z - pos.z).length() - e.radius
		if d < bd:
			bd = d
			best = e
	return best


func enemies_in_radius(pos: Vector3, r: float) -> Array:
	var out: Array = []
	for e in enemies:
		if is_instance_valid(e) and not e.dead and Vector2(e.position.x - pos.x, e.position.z - pos.z).length() < r + e.radius:
			out.append(e)
	return out


func duel_opponent_near(pos: Vector3, r: float):
	if net == null or not net.is_duel_fighting():
		return null
	var rh = net.get_duel_opponent_hero()
	if rh == null or rh.dead:
		return null
	if Vector2(rh.position.x - pos.x, rh.position.z - pos.z).length() - rh.radius < r:
		return rh
	return null


func duel_opponent_if_hit(pos: Vector3, r: float):
	if net == null or not net.is_duel_fighting():
		return null
	var rh = net.get_duel_opponent_hero()
	if rh == null or rh.dead:
		return null
	if Vector2(rh.position.x - pos.x, rh.position.z - pos.z).length() < r + rh.radius:
		return rh
	return null


func hit_duel_opponent(rh, dmg: float, crit: bool, from: Vector3, kb: float) -> void:
	if rh == null or not is_instance_valid(rh) or net == null or not net.is_duel_fighting():
		return
	net.send_duel_damage(rh.peer_id, dmg, crit, from, kb)
	if vfx != null:
		vfx.blood_spray(rh.position, (rh.position - from).normalized(), 6, 4.8, Color(0.55, 0.02, 0.03, 0.95), 0.3)
	if sfx != null:
		sfx.play("hit", -5.0, 1.15 if crit else 1.0)


func hit_duel_opponent_if_in_radius(pos: Vector3, r: float, dmg: float, crit: bool, kb: float) -> void:
	var rh = duel_opponent_if_hit(pos, r)
	if rh != null:
		hit_duel_opponent(rh, dmg, crit, pos, kb)


func hit_enemy(e, dmg: float, crit: bool, from: Vector3, kb: float, from_net: bool = false) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var epos: Vector3 = e.position
	if net != null and net.is_client() and not from_net and not e.is_prop and e.net_id > 0:
		# Client sends damage authoritatively to Host & shows instant local hit feedback!
		net.send_client_damage(e.net_id, dmg, crit, from, kb)
		var local_dmg: float = minf(dmg, maxf(0.0, e.hp - 1.0))
		e.take_damage(local_dmg, crit, from, kb)
	else:
		e.take_damage(dmg, crit, from, kb)
	if e.is_prop or _guard:
		return
	_guard = true
	if player.has_aspect("vampiric"):
		player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.015)
	if player.has_aspect("explosive"):
		vfx.ring(epos, 0.3, 3.4, 0.25, Color(1.0, 0.6, 0.2))
		for o in enemies_in_radius(epos, 3.4):
			if o != e:
				hit_enemy(o, dmg * 0.4, false, epos, 4.5)
	if player.has_aspect("lightning") and randf() < 0.25:
		var prev: Vector3 = epos + Vector3(0, 1.1, 0)
		var cands: Array = enemies_in_radius(epos, 9.5)
		var n: int = 0
		for o in cands:
			if o == e or o.dead or o.is_prop:
				continue
			vfx.bolt(prev, o.position + Vector3(0, 1.1, 0), Color(0.6, 0.85, 1.0))
			hit_enemy(o, dmg * 0.6, false, prev, 3.0)
			prev = o.position + Vector3(0, 1.1, 0)
			n += 1
			if n >= 3:
				break
		sfx.play("nova", -10.0, 1.8)
	_guard = false


func on_enemy_killed(e) -> void:
	if net != null and net.is_host() and e.net_id > 0:
		net.broadcast_enemy_killed(e.net_id)
	if last_target == e:
		last_target = null
	if player != null and player.target == e:
		player.target = null
	if boss == e:
		boss = null
	if not e.is_prop and player != null:
		kills += 1
		kill_streak += 1
		kill_streak_t = 4.6
		if kill_streak == 5 or kill_streak == 10 or kill_streak == 20 or kill_streak == 35:
			var bonus_xp: float = kill_streak * 5.0 * floor_n
			player.add_xp(bonus_xp)
			hud.log_msg("MASSACRE x%d!  +%d Bonus XP" % [kill_streak, int(bonus_xp)], Color(1.0, 0.72, 0.28))
		player.add_xp(e.xp_value)
		var lk: float = player.life_on_kill_total()
		if lk > 0.0:
			player.hp = minf(player.max_hp, player.hp + lk)
		if player.has_aspect("mortacrux") and not _guard and randf() < 0.25:
			_guard = true
			vfx.ring(e.position, 0.4, 5.2, 0.35, Color(0.65, 0.25, 0.95))
			for o in enemies_in_radius(e.position, 5.2):
				if not o.is_prop:
					var r: Array = player.roll(1.2)
					hit_enemy(o, r[0], r[1], e.position, 4.5)
			_guard = false
	_drop_loot(e)
	# Global live gameplay hooks: Quests, Seasonal Journey/Track, World Events, Regional Materials & Endgame!
	var cur_bid_k: String = String(dungeon.theme.get("id", "crypt")) if dungeon != null else "crypt"
	if not e.is_prop and player != null:
		if quest_mgr != null:
			quest_mgr.on_enemy_killed(e, cur_bid_k)
		if season_mgr != null:
			season_mgr.record_metric("kills", 1)
			if e.is_elite:
				season_mgr.record_metric("elite_kills", 1)
			if e.is_cursed:
				season_mgr.record_metric("cursed_kills", 1)
				season_mgr.add_seasonal_currency("ashen_cinders", randi_range(3, 7))
				if randf() < 0.35:
					season_mgr.add_seasonal_currency("scorched_shards", 1)
		if event_mgr != null:
			event_mgr.on_gameplay_progress("kills", 1)
			if e.is_elite:
				event_mgr.on_gameplay_progress("elites", 1)
			if e.is_world_boss:
				event_mgr.on_gameplay_progress("world_boss", 1)
			elif e.is_boss:
				event_mgr.on_gameplay_progress("boss", 1)
		# Regional crafting material drops (biome-authentic)
		var b_cur: BiomeDef = Biomes.get_by_id(cur_bid_k)
		if b_cur != null and not b_cur.resources.is_empty():
			var drop_ch: float = 1.0 if (e.is_boss or e.is_elite) else 0.16
			if randf() < drop_ch:
				var m_id: String = String(b_cur.resources[randi() % b_cur.resources.size()])
				materials[m_id] = int(materials.get(m_id, 0)) + (2 if e.is_boss else 1)
		biome_exploration[cur_bid_k] = mini(100, int(biome_exploration.get(cur_bid_k, 0)) + (12 if e.is_boss else 2))
	if e.is_vaelkor:
		boss_slain = true
		vaelkor_mode = false
		if season_mgr != null:
			season_mgr.record_metric("vaelkor_kills", 1)
			season_mgr.add_seasonal_currency("ashen_cinders", 95)
			season_mgr.add_seasonal_currency("scorched_shards", 6)
			season_mgr.add_seasonal_currency("sovereign_embers", 2)
		hud.show_banner("VAELKOR VANQUISHED!", "The Ashen Sovereign falls! +95 Cinders, +6 Shards & Sovereign's Embers!", true)
		shake(0.85)
		sfx.play("legendary", -1.0)
		portal = WorldObjs3D.Portal3D.new()
		portal.setup(self, e.position)
		entities.add_child(portal)
		save_all(false)
	elif e.is_world_boss:
		boss_slain = true
		world_boss_kills += 1
		world_boss_idx = (world_boss_idx + 1) % Data.WORLD_BOSSES.size()
		if player != null:
			player.buffs["world_slayer"] = 180.0
		var next_wb: Dictionary = active_world_boss()
		hud.show_banner("WORLD BOSS VANQUISHED!", "%s Slain!  +World Slayer Buff (+12%% Dmg, +25 Armor)" % e.display_name, true)
		hud.log_msg("World Boss Kills: %d  ·  Next Rotating Titan: %s" % [world_boss_kills, next_wb["name"]], Color(1.0, 0.82, 0.32))
		shake(0.75)
		sfx.play("legendary", -2.0)
		portal = WorldObjs3D.Portal3D.new()
		portal.setup(self, e.position)
		entities.add_child(portal)
		save_all(false)
	elif e.is_boss:
		boss_slain = true
		if season_mgr != null:
			season_mgr.record_metric("bosses_slain", 1)
		if not e.regional_boss_def.is_empty():
			var rbid: String = String(e.regional_boss_def.get("id", ""))
			var rblist: Array = endgame_data.get("regional_bosses_slain", [])
			if rbid != "" and not rblist.has(rbid):
				rblist.append(rbid)
				endgame_data["regional_bosses_slain"] = rblist
		if activity_mode == "nightmare_dungeon":
			endgame_data["nightmare_tier"] = int(endgame_data.get("nightmare_tier", 1)) + 1
		elif activity_mode == "endless_abyss":
			endgame_data["abyss_floor"] = maxi(int(endgame_data.get("abyss_floor", 1)) + 1, floor_n - 13)
		elif activity_mode == "ascension_trial":
			endgame_data["ascension_rank"] = int(endgame_data.get("ascension_rank", 0)) + 1
		var cleared_act: int = (dungeon.theme_idx + 1) if (dungeon != null and dungeon.theme_idx >= 0 and dungeon.theme_idx < Story.ACTS.size()) else -1
		if cleared_act > 0 and not completed_acts.has(cleared_act):
			completed_acts.append(cleared_act)
		if dungeon != null and dungeon.theme_idx < Story.ACTS.size() and floor_n <= Story.ACTS.size() and not completed_acts.has(floor_n):
			completed_acts.append(floor_n)
		if completed_acts.size() >= Story.ACTS.size():
			SeasonMgr.mark_campaign_completed()
		hud.show_banner("%s Has Fallen!" % e.display_name, "Boss Defeated! Portal to the next Realm is open", true)
		shake(0.55)
		sfx.play("boom")
		portal = WorldObjs3D.Portal3D.new()
		portal.setup(self, e.position)
		entities.add_child(portal)
		open_dialogue(cur_act["outro_speaker"], "%s COMPLETE" % cur_act["act"], cur_act["outro_text"], player.cls_id)
		save_all(false)
	elif not e.is_prop:
		request_autosave()


func _drop_loot(e) -> void:
	var pos: Vector3 = e.position
	var al: int = area_level
	if e.is_prop:
		if e.kind == "chest":
			_spawn_item(pos, Items.generate(al, 0.7))
			if randf() < 0.5:
				_spawn_item(pos, Items.generate(al, 0.4))
			for _i in 2:
				_spawn_gold(pos, randi_range(2, 4) + int(al / 2))
			if randf() < 0.4:
				_spawn_potion(pos)
		else:
			if randf() < 0.18:
				_spawn_gold(pos, randi_range(1, 2))
			if randf() < 0.08:
				_spawn_potion(pos)
		return
	if e.minion:
		if randf() < 0.10:
			_spawn_gold(pos, randi_range(1, 2))
		return
	if e.is_world_boss:
		for _i in 5:
			_spawn_gold(pos, randi_range(6, 10) + al)
		for _i in 2:
			_spawn_potion(pos)
		_spawn_crystal(pos, randi_range(2, 3))
		# Fair World Boss Raid Cache: 2 high-tier gear rolls (15% Legendary each, otherwise Rare)
		for _ri in 2:
			var r_wb: int = 3 if randf() < 0.15 else 2
			_spawn_item(pos, Items.generate(al + 2, 1.2, r_wb))
		return
	if e.is_boss:
		for _i in 4:
			_spawn_gold(pos, randi_range(4, 7) + al)
		for _i in 2:
			_spawn_potion(pos)
		_spawn_crystal(pos, randi_range(1, 2))
		_spawn_item(pos, Items.generate(al, 1.4))
		_spawn_item(pos, Items.generate(al, 1.2))
		_spawn_item(pos, Items.generate(al, 1.0))
		return
	if e.is_elite:
		for _i in 2:
			_spawn_gold(pos, randi_range(2, 4) + int(al / 2))
		_spawn_item(pos, Items.generate(al, 0.9))
		if randf() < 0.25:
			_spawn_crystal(pos, 1)
		if randf() < 0.35:
			_spawn_potion(pos)
		return
	# Normal monster kill drop table: low 25% Gold drop, exact 1.0% Legendary, 10% Rare, 27% Uncommon, 4% Crystal!
	if randf() < 0.25:
		_spawn_gold(pos, randi_range(1, 2) * maxi(1, int(ceil(float(al) * 0.45))))
	var r_loot: float = randf()
	if r_loot < Items.MONSTER_LEGENDARY_RATE:
		_spawn_item(pos, Items.generate(al, 1.0, 3))
		hud.show_banner("LEGENDARY DROP! (1.0%)", "A mythic relic fell from a slain foe!", true)
	elif r_loot < Items.MONSTER_LEGENDARY_RATE + Items.MONSTER_RARE_RATE:
		_spawn_item(pos, Items.generate(al, 0.5, 2))
	elif r_loot < Items.MONSTER_LEGENDARY_RATE + Items.MONSTER_RARE_RATE + Items.MONSTER_UNCOMMON_RATE:
		_spawn_item(pos, Items.generate(al, 0.0, 1))
	var cry_mult: float = float(cur_mod.get("crystal_mult", 1.0))
	if randf() < Items.MONSTER_CRYSTAL_RATE * cry_mult:
		_spawn_crystal(pos, 1)
	if randf() < 0.09:
		_spawn_potion(pos)


func _spawn_crystal(pos: Vector3, amount: int = 1) -> void:
	var p := WorldObjs3D.Pickup3D.new()
	p.setup(self, pos, "crystal", maxi(1, amount))
	entities.add_child(p)


func _spawn_item(pos: Vector3, item: Dictionary) -> void:
	var p := WorldObjs3D.Pickup3D.new()
	p.setup(self, pos, "item", 0, item)
	entities.add_child(p)
	item_pickups.append(p)
	if int(item["rarity"]) == 3:
		vfx.ring(pos, 0.4, 4.2, 0.85, Color(1.0, 0.48, 0.1))
		sfx.play("legendary", -2.0)
	elif int(item["rarity"]) == 1:
		vfx.ring(pos, 0.2, 2.0, 0.35, Items.RARITY_COLORS[1])


func _spawn_gold(pos: Vector3, amount: int) -> void:
	var p := WorldObjs3D.Pickup3D.new()
	var mod_g: float = float(cur_mod.get("gold_mult", 1.0))
	var diff_g: float = float(Data.get_difficulty(story_difficulty).get("gold", 1.0))
	var gmult: float = (1.25 if (player != null and player.buffs.has("town_decree")) else 1.0) * (player.gold_xp_mult() if player != null else 1.0) * mod_g * diff_g
	p.setup(self, pos, "gold", maxi(1, int(roundf(float(amount) * gmult))))
	entities.add_child(p)


func _spawn_potion(pos: Vector3) -> void:
	var p := WorldObjs3D.Pickup3D.new()
	p.setup(self, pos, "potion")
	entities.add_child(p)


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	if not _title_cleaned:
		_title_cleaned = true
		_clean_window_title()
	if _focus_guard_t > 0.0:
		_focus_guard_t = maxf(0.0, _focus_guard_t - delta)
	if _autosave_dirty and state == "playing" and player != null:
		_autosave_cd -= delta
		if _autosave_cd <= 0.0:
			_autosave_cd = 2.0
			save_all(false)
	if hitstop_t > 0.0:
		var real_dt: float = delta / maxf(Engine.time_scale, 0.01)
		hitstop_t -= real_dt
		Engine.time_scale = 0.08 if hitstop_t > 0.0 else 1.0
	elif Engine.time_scale < 0.99:
		Engine.time_scale = 1.0

	last_target_t -= delta
	if kill_streak_t > 0.0:
		kill_streak_t -= delta
		if kill_streak_t <= 0.0:
			kill_streak = 0
	fade = move_toward(fade, fade_target, delta * 2.2)
	if pending_floor and fade >= 1.0:
		pending_floor = false
		if world_boss_mode:
			world_boss_mode = false
			biome_override = -1
		else:
			floor_n += 1
			biome_override = -1
		build_floor(false, -1, -1, false)
		fade_target = 0.0
		state = "playing"

	shake_amt = move_toward(shake_amt, 0.0, delta * 2.4)
	var shk := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0)) * shake_amt
	if state == "splash":
		splash_t += delta
		if splash_t >= 4.2:
			state = "title"
			fade = 0.65
			fade_target = 0.0
		return
	if state == "title" or state == "build_select" or state == "hero_create":
		title_t += delta
		if title_t > 7.0:
			title_t = 0.0
			title_room = (title_room + 1) % dungeon.rooms.size()
		var goal: Vector3 = dungeon.room_center_3d(title_room)
		camera.position = camera.position.lerp(goal + Vector3(0, 14.5, 11.5), 1.0 - exp(-0.8 * delta))
		camera.look_at(camera.position - Vector3(0, 13.7, 11.5), Vector3.UP)
	elif player != null:
		var dt_c: float = minf(delta, 0.05) # clamp frame spikes for silky-smooth camera motion
		var cmode: int = int(Settings.data.get("cam_mode", 0))
		# Smooth continuous 360° rotation via Free-Mouse Edge Orbit (no click needed!) + [Z]/[C] or Arrows
		if _window_focused and state == "playing" and not get_tree().paused and not modal_open() and not dialogue_active():
			if Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_LEFT):
				cam_yaw -= 2.1 * dt_c
			if Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_RIGHT):
				cam_yaw += 2.1 * dt_c
			if cmode == 0 and not _cam_dragging:
				var vp_sz: Vector2 = get_viewport().get_visible_rect().size
				var mp_c: Vector2 = get_viewport().get_mouse_position()
				if vp_sz.x > 100.0 and mp_c.x >= 0.0 and mp_c.x <= vp_sz.x and mp_c.y >= 0.0 and mp_c.y <= vp_sz.y and not _mouse_over_hud_chrome(mp_c):
					var sens: float = float(Settings.data.get("cam_mouse_sens", 1.0))
					var nx: float = (mp_c.x / vp_sz.x) * 2.0 - 1.0
					if absf(nx) > 0.72:
						var edge_f: float = (absf(nx) - 0.72) / 0.28
						cam_yaw -= signf(nx) * edge_f * edge_f * 1.85 * sens * dt_c
					var ny: float = (mp_c.y / vp_sz.y) * 2.0 - 1.0
					var target_p: float = clampf(-ny * 0.16, -0.22, 0.22)
					cam_pitch = lerpf(cam_pitch, target_p, 1.0 - exp(-3.5 * dt_c))
		var target_fov: float = 25.0 if cmode == 2 else 38.0
		_cam_fov_cur = lerpf(_cam_fov_cur, target_fov, 1.0 - exp(-8.0 * dt_c))
		camera.fov = _cam_fov_cur
		cam_yaw_cur = lerp_angle(cam_yaw_cur, cam_yaw, 1.0 - exp(-12.0 * dt_c))
		cam_pitch_cur = lerpf(cam_pitch_cur, cam_pitch, 1.0 - exp(-10.0 * dt_c))
		cam_zoom_cur = lerpf(cam_zoom_cur, cam_zoom_mult, 1.0 - exp(-11.0 * dt_c))
		var coff: Vector3 = _cam_orbit_offset()
		var target_cam: Vector3 = player.position + coff
		var desired_look: Vector3 = player.position + Vector3(0, 0.85, 0)
		_cam_look = _cam_look.lerp(desired_look, 1.0 - exp(-12.0 * dt_c))
		camera.position = camera.position.lerp(target_cam, 1.0 - exp(-10.5 * dt_c)) + shk
		camera.look_at(_cam_look, Vector3.UP)
		cull_t -= delta
		if cull_t <= 0.0:
			cull_t = 0.2
			dungeon.update_light_culling(player.position)

	minimap_t -= delta
	if minimap_t <= 0.0:
		minimap_t = 0.1
		dungeon.flush_minimap()


func _unhandled_input(event: InputEvent) -> void:
	if state == "splash":
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			state = "title"
			fade = 0.45
			fade_target = 0.0
			sfx.play("click")
		return
	if credits_open:
		if (event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)) or (event is InputEventMouseButton and event.pressed):
			credits_open = false
			sfx.play("click")
		return
	if cinematic_mgr != null and cinematic_mgr.active:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				cinematic_mgr.stop_cinematic()
			elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
				cinematic_mgr.advance_shot()
		return
	if hub_ui != null and hub_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_G):
			hub_ui.close()
		return
	if creator_ui != null and creator_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			var was_w: bool = creator_ui.mode == "wardrobe"
			creator_ui.close_wardrobe()
			if not was_w:
				state = "build_select"
		return
	if mp_ui != null and mp_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			var typing_mp: bool = (mp_ui.ip_edit.has_focus() or mp_ui.port_edit.has_focus() or mp_ui.chat_edit.has_focus())
			if event.keycode == KEY_ESCAPE or (event.keycode == KEY_N and not typing_mp):
				mp_ui.close()
		return
	if rankings_ui != null and rankings_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_L):
			rankings_ui.close()
		return
	if trade_ui != null and trade_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			trade_ui.close_cancel()
		return
	if is_chat_typing():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			chat_hud.unfocus_chat()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_O and not settings_ui.is_typing():
		settings_ui.toggle()
		return
	if settings_ui.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			settings_ui.toggle()
		return
	if shop.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			shop.close()
		return
	if waypoint_ui != null and waypoint_ui.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_H):
			waypoint_ui.close()
		return
	if world_map_ui != null and world_map_ui.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_M):
			world_map_ui.close()
		return
	if stats_ui != null and stats_ui.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_U):
			stats_ui.close()
		return
	if skills_ui != null and skills_ui.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_J):
			skills_ui.close()
		return
	if roster_ui != null and roster_ui.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_H):
			roster_ui.close()
		return
	if dialogue_active():
		if (event is InputEventKey and event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_ESCAPE)) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			close_dialogue()
			return
	if state == "title":
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if hud.title_credits_rect().has_point(event.position):
				credits_open = true
				sfx.play("click")
				return
			if _focus_guard_t <= 0.0 and hud.title_exit_rect().has_point(event.position):
				save_and_quit()
				return
			if hud.title_settings_rect().has_point(event.position):
				settings_ui.toggle()
				return
			if hud.title_mp_rect().has_point(event.position):
				mp_ui.open()
				return
			if hud.title_rankings_rect().has_point(event.position):
				rankings_ui.open()
				return
			if Settings.has_save() and hud.title_continue_rect().has_point(event.position):
				continue_saved_hero()
				return
			if hud.title_roster_rect().has_point(event.position):
				roster_ui.open()
				return
			for di in Data.DIFFICULTY_ORDER.size():
				if hud.title_diff_rect(di).has_point(event.position):
					story_difficulty = String(Data.DIFFICULTY_ORDER[di])
					_user_picked_diff = true
					sfx.play("click")
					return
			for i in Data.CLASS_ORDER.size():
				if hud.class_card_rect(i).has_point(event.position):
					select_class(Data.CLASS_ORDER[i])
					return
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_C and Settings.has_save():
				continue_saved_hero()
				return
			if event.keycode == KEY_N:
				mp_ui.open()
				return
			if event.keycode == KEY_L:
				rankings_ui.open()
				return
			if event.keycode == KEY_H or event.keycode == KEY_R:
				roster_ui.open()
				return
			if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
				var cur_i: int = Data.DIFFICULTY_ORDER.find(story_difficulty)
				if cur_i < 0:
					cur_i = 1
				var step_d: int = -1 if event.keycode == KEY_LEFT else 1
				story_difficulty = String(Data.DIFFICULTY_ORDER[posmod(cur_i + step_d, Data.DIFFICULTY_ORDER.size())])
				_user_picked_diff = true
				sfx.play("click")
				return
			var idx: int = -1
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				idx = event.keycode - KEY_1
			elif event.keycode == KEY_0:
				idx = 9
			elif event.keycode == KEY_MINUS:
				idx = 10
			elif event.keycode == KEY_EQUAL:
				idx = 11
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
						state = "hero_create"
						creator_ui.open_creator(selected_cls, i)
						return
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_1:
				state = "hero_create"
				creator_ui.open_creator(selected_cls, 0)
				return
			elif event.keycode == KEY_2:
				state = "hero_create"
				creator_ui.open_creator(selected_cls, 1)
				return
			elif event.keycode == KEY_ESCAPE or event.keycode == KEY_BACKSPACE:
				state = "title"
				sfx.play("click")
				return
	# Mouse clicks on Pause Game Menu or Death Screen buttons
	if state == "playing" and get_tree().paused and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for pi in 5:
			if hud.pause_btn_rect(pi).has_point(event.position):
				match pi:
					0:
						get_tree().paused = false
						sfx.play("click")
					1:
						save_all(true)
					2:
						settings_ui.toggle()
					3:
						save_and_title()
					4:
						if _focus_guard_t <= 0.0:
							save_and_quit()
				return
	if state == "dead" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for di in 3:
			if hud.death_btn_rect(di).has_point(event.position):
				match di:
					0: respawn()
					1: save_and_title()
					2: save_and_quit()
				return
	# Free-Will Mouse Camera (only while game window is focused — clicking Chrome outside NEVER spins or closes the game!)
	if _window_focused and state == "playing" and not get_tree().paused and not modal_open() and not dialogue_active():
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_MIDDLE or (event.button_index == MOUSE_BUTTON_RIGHT and Input.is_key_pressed(KEY_ALT)):
				_cam_dragging = event.pressed
				return
			elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
				cam_zoom_mult = clampf(cam_zoom_mult - 0.09, 0.56, 1.50)
				return
			elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				cam_zoom_mult = clampf(cam_zoom_mult + 0.09, 0.56, 1.50)
				return
		elif event is InputEventMouseMotion:
			if _cam_dragging:
				cam_yaw -= event.relative.x * 0.0085
				cam_pitch = clampf(cam_pitch + event.relative.y * 0.0032, -0.26, 0.28)
				return
			elif int(Settings.data.get("cam_mode", 0)) == 0 and not _mouse_over_hud_chrome(event.position):
				# Free-will mouse glide: moving the cursor rotates the 3D view smoothly without clicking!
				var sens: float = float(Settings.data.get("cam_mouse_sens", 1.0))
				cam_yaw -= event.relative.x * 0.0022 * sens
	else:
		_cam_dragging = false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F9:
				sfx.toggle_mute()
			KEY_F11:
				var fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if state == "playing":
			if event.keycode == KEY_F5:
				save_all(true)
				return
			if get_tree().paused:
				if event.keycode == KEY_C:
					save_and_title()
					return
				elif event.keycode == KEY_X:
					save_and_quit()
					return
				elif event.keycode == KEY_T and player != null:
					player.swap_build()
					return
			match event.keycode:
				KEY_G:
					stop_player_move()
					hub_ui.toggle(0)
				KEY_F2:
					stop_player_move()
					hub_ui.toggle(4)
				KEY_F3:
					stop_player_move()
					hub_ui.toggle(2)
				KEY_F4:
					if weather_mgr != null:
						weather_mgr.cycle_weather()
						hud.log_msg("Weather shifted: %s" % weather_mgr.get_weather_def()["name"], weather_mgr.get_weather_def()["col"])
				KEY_M:
					stop_player_move()
					world_map_ui.toggle()
				KEY_I, KEY_B:
					stop_player_move()
					inv.toggle()
				KEY_U:
					stop_player_move()
					stats_ui.toggle()
				KEY_J:
					stop_player_move()
					skills_ui.toggle()
				KEY_K:
					stop_player_move()
					creator_ui.open_wardrobe()
				KEY_H:
					toggle_town_portal()
				KEY_R:
					if player != null:
						player.toggle_mount()
				KEY_N:
					stop_player_move()
					mp_ui.open()
				KEY_L:
					stop_player_move()
					rankings_ui.toggle()
				KEY_ENTER, KEY_KP_ENTER:
					if net != null and net.is_multiplayer() and chat_hud != null and chat_hud.visible:
						chat_hud.focus_chat()
				KEY_W:
					stop_player_move()
					enter_world_boss_raid()
				KEY_TAB:
					cycle_cam_mode()
				KEY_V, KEY_HOME:
					reset_camera()
				KEY_ESCAPE, KEY_P:
					if inv.visible and event.keycode == KEY_ESCAPE:
						inv.toggle()
					else:
						stop_player_move()
						get_tree().paused = not get_tree().paused
						sfx.play("click")
		elif state == "dead":
			if event.keycode == KEY_R or event.keycode == KEY_ENTER:
				respawn()
			elif event.keycode == KEY_C:
				save_and_title()
			elif event.keycode == KEY_X:
				save_and_quit()


# ------------------------------------------------------------------ automated smoke test
func _autotest(cls_id: String, b_idx: int) -> void:
	var shots: String = ProjectSettings.globalize_path("res://").path_join("shots")
	DirAccess.make_dir_recursive_absolute(shots)
	# Capture official DCQuijano Studios & Ashfall 3D Logo Intro + Credits Modal
	state = "splash"
	splash_t = 0.9
	await get_tree().create_timer(0.15).timeout
	_shot(shots.path_join("splash_studio.png"))
	splash_t = 2.9
	await get_tree().create_timer(0.15).timeout
	_shot(shots.path_join("splash_game.png"))
	state = "title"
	fade = 0.0
	credits_open = true
	await get_tree().create_timer(0.15).timeout
	_shot(shots.path_join("credits.png"))
	credits_open = false
	story_difficulty = "hard"
	await get_tree().create_timer(0.15).timeout
	_shot(shots.path_join("title_official.png"))
	# Verify Hero Creator & Live 3D Costume Preview (Body/Hair tab + Costumes tab with Archangel Wings!)
	state = "hero_create"
	creator_ui.open_creator(cls_id, b_idx)
	creator_ui.app["hero_name"] = "Torvald"
	creator_ui.name_edit.text = "Torvald"
	creator_ui.app["muscle"] = 3
	creator_ui.app["hair_style"] = 3
	creator_ui.app["hair_color"] = 1
	creator_ui.app["beard"] = 2
	creator_ui._rebuild_preview()
	await get_tree().create_timer(0.35).timeout
	_shot(shots.path_join("creator_body.png"))
	creator_ui.tab = 1
	creator_ui.app["costume"] = 2 # Celestial Archangel with 3D Wings!
	creator_ui._rebuild_preview()
	await get_tree().create_timer(0.35).timeout
	_shot(shots.path_join("creator_costumes.png"))
	var test_app: Dictionary = creator_ui.app.duplicate(true)
	creator_ui.visible = false

	start_game(cls_id, b_idx, test_app)
	await get_tree().create_timer(0.35).timeout
	close_dialogue()
	await get_tree().create_timer(0.25).timeout
	_shot(shots.path_join("camp_%s.png" % cls_id))
	# Verify 5 Story Difficulties scale enemy HP strictly (easy < normal < hard < hell < nightmare)
	var diff_hps: Array = []
	var prev_diff: String = story_difficulty
	for did in Data.DIFFICULTY_ORDER:
		story_difficulty = did
		var probe := Enemy3D.new()
		probe.setup(self, "skeleton", 3, false)
		diff_hps.append(int(probe.max_hp))
		probe.free()
	story_difficulty = prev_diff
	var diff_scaling_ok: bool = (diff_hps[0] < diff_hps[1] and diff_hps[1] < diff_hps[2] and diff_hps[2] < diff_hps[3] and diff_hps[3] < diff_hps[4])
	# Verify Quest Tracker is visible BEFORE Act I boss is killed
	var quest_vis_before: bool = hud._quest_tracker_visible()
	stats_ui.toggle()
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("stats.png"))
	stats_ui.close()
	# Verify Skill Book "Auto Add Random Skills" button (give 8 skill points, screenshot before & after!)
	player.skill_points = 8
	skills_ui.toggle()
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("skills.png"))
	var auto_res: Dictionary = player.auto_spend_random_skills()
	var auto_skills_ok: bool = (int(auto_res.get("spent", 0)) == 8 and player.skill_points == 0)
	await get_tree().create_timer(0.18).timeout
	_shot(shots.path_join("skills_after_auto.png"))
	skills_ui.close()
	# Verify killing Act I Boss hides Quest Tracker AND marks Boss Lair + Act I as DONE in Waypoints & Story Atlas!
	if boss != null and is_instance_valid(boss):
		var b_ref = boss
		b_ref.dead = true
		enemies.erase(b_ref)
		on_enemy_killed(b_ref)
		b_ref.queue_free()
	await get_tree().create_timer(0.18).timeout
	close_dialogue()
	var quest_hidden_after_boss: bool = (not hud._quest_tracker_visible() and completed_acts.has(1) and boss_slain)
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("hud_act1_done.png"))
	waypoint_ui.open()
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("waypoints.png"))
	waypoint_ui.close()
	# Revisit Act I after warping away: verify Chapter 1 quest stays HIDDEN!
	warp_to_floor(2, 1)
	await get_tree().create_timer(0.15).timeout
	close_dialogue()
	warp_to_floor(1, 0)
	await get_tree().create_timer(0.15).timeout
	var quest_stays_hidden_revisit: bool = (not hud._quest_tracker_visible())
	# Verify Low Item Sell/Salvage Value (ilvl 7 Rare = 21 gold instead of 153 gold!) + Inventory screenshot!
	var rare7: Dictionary = Items.generate(7, 0.0, 2, "boots")
	var rare7_val: int = Items.value(rare7)
	var low_sell_ok: bool = (rare7_val > 0 and rare7_val <= 25)
	player.bag.insert(0, rare7)
	inv.visible = true
	inv.hover_bag = 0
	inv.queue_redraw()
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("inventory_low_sell.png"))
	inv.visible = false
	# Verify teleportation to boss threshold + [H] Town Portal back to Ashfall Walled Town!
	var b_room_c: Vector3 = dungeon.room_center_3d(dungeon.boss_room)
	teleport_player_to(b_room_c, "Boss Test")
	toggle_town_portal()
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("town_portal.png"))
	save_all(true)
	get_tree().paused = true
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("pause_menu.png"))
	get_tree().paused = false
	settings_ui.toggle()
	await get_tree().create_timer(0.25).timeout
	_shot(shots.path_join("settings.png"))
	settings_ui.toggle()
	shop.open_for("mayor")
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("mayor.png"))
	shop.close()
	# Statistical check of 1000 random loot drops (verify 0 Common/Normal and ~1% Legendary)
	var r_cnt := [0, 0, 0, 0]
	for _k in 1000:
		var it_t: Dictionary = Items.generate(3, 0.0)
		r_cnt[int(it_t["rarity"])] += 1
	# Verify Additive Multi-Character Save Roster (10 Slots, Schema v7 — Creating Hero #2 & #3 NEVER overwrites Slot #1!)
	player.level = 4
	player.gold = 777
	player.crystals = 3
	var cry_res: Dictionary = player.roll_crystal_stat()
	player.equip_mount("frost_wolf", true)
	player.equip_pet("mini_dragon")
	shrines_done = 1
	completed_acts = [1]
	player.bag.append(Items.generate(3, 1.0, 2, "ring"))
	var pre_bag_n: int = player.bag.size()
	Settings.save_hero(self)
	Settings.save_settings()
	# Create Hero #2 (Ronin on Nightmare) & Hero #3 (Blood Knight on Hell) in automatic new slots!
	story_difficulty = "nightmare"
	start_game("ronin", 0)
	await get_tree().create_timer(0.18).timeout
	close_dialogue()
	player.level = 6
	player.gold = 240
	Settings.save_hero(self)
	cam_zoom_mult = 0.58
	cam_yaw = 0.30
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("hero_ronin_3d.png"))
	story_difficulty = "hell"
	start_game("blood_knight", 0)
	await get_tree().create_timer(0.18).timeout
	close_dialogue()
	player.level = 5
	player.gold = 185
	Settings.save_hero(self)
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("hero_blood_knight_3d.png"))
	reset_camera()
	var roster_count_ok: bool = (Settings.saved_hero_count() == 3 and Data.CLASS_ORDER.size() == 12)
	_start_title()
	await get_tree().create_timer(0.25).timeout
	_shot(shots.path_join("title_saved.png"))
	roster_ui.open()
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("roster_10_slots.png"))
	roster_ui.close()
	mp_ui.open()
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("mp_lobby_solo.png"))
	mp_ui.close()
	# Verify switching back to Slot #1 (Torvald) preserves ALL stats/items without overwrite by Hero #2 & #3!
	continue_saved_hero(0)
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	var save_preserved: bool = (roster_count_ok and story_difficulty == "hard" and player.hero_name == "Torvald" and player.level == 4 and player.gold == 777 and player.crystals == 2 and player.crystal_rolls == 1 and not cry_res.is_empty() and player.equipped_mount == "frost_wolf" and player.equipped_pet == "mini_dragon" and shrines_done == 1 and completed_acts.has(1) and player.bag.size() == pre_bag_n)
	# Verify switching to Slot #2 loads Ronin on Nightmare cleanly!
	continue_saved_hero(1)
	await get_tree().create_timer(0.18).timeout
	close_dialogue()
	var slot2_ok: bool = (player.cls_id == "ronin" and player.level == 6 and player.gold == 240 and story_difficulty == "nightmare")
	continue_saved_hero(0)
	await get_tree().create_timer(0.18).timeout
	close_dialogue()
	# Verify Mount Stables, Pet Menagerie & Arcane Crystal Shop screens!
	shop.open_for("mounts")
	await get_tree().create_timer(0.18).timeout
	_shot(shots.path_join("shop_mounts.png"))
	shop.open_for("pets")
	await get_tree().create_timer(0.18).timeout
	_shot(shots.path_join("shop_pets.png"))
	shop.open_for("crystals")
	await get_tree().create_timer(0.18).timeout
	_shot(shots.path_join("shop_crystals.png"))
	shop.close()
	# Verify Fixed Frostborne Costume + Muscular Barbarian + Connected Battleaxe + Ground Uncommon/Legendary Drops + Mount & Pet!
	var frost_app: Dictionary = player.appearance.duplicate(true)
	frost_app["costume"] = 4 # Frostborne Warlord (formerly white cone bug!)
	frost_app["muscle"] = 3
	frost_app["show_helm"] = true
	player.cls_id = "barbarian"
	player.cls = Data.CLASSES["barbarian"]
	player.apply_appearance(frost_app)
	_spawn_item(player.position + Vector3(-1.8, 0.0, 1.4), Items.generate(3, 0.0, 1, "weapon"))
	_spawn_item(player.position + Vector3(1.8, 0.0, 1.4), Items.generate(3, 1.0, 3, "weapon"))
	cam_zoom_mult = 0.58
	cam_yaw = 0.25
	await get_tree().create_timer(0.35).timeout
	_shot(shots.path_join("hero_frostborne_mount_pet_loot.png"))
	player.toggle_mount()
	await get_tree().create_timer(0.25).timeout
	_shot(shots.path_join("hero_frostborne_fixed_axe.png"))
	reset_camera()
	# Verify Camera Mode cycling (Free 3D -> 3D Iso -> 2D Top-Down -> Free 3D)
	cycle_cam_mode() # 3D Iso
	cycle_cam_mode() # 2D Top-Down
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("cam_2d.png"))
	cycle_cam_mode() # back to Free 3D
	# Verify Full Story Map [M] (Floor Blueprint + 6-Realm Mountain Atlas) & Merchant Rings/Amulets/Weapons!
	world_map_ui.open(0)
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("full_map.png"))
	world_map_ui.open(1)
	await get_tree().create_timer(0.2).timeout
	_shot(shots.path_join("story_atlas.png"))
	world_map_ui.close()
	shop.open_for("lyra")
	await get_tree().create_timer(0.18).timeout
	_shot(shots.path_join("shop_jewelry.png"))
	shop.close()
	# Verify Biome Warps (Jungle Ruins + Desert Oasis + Frostpeak) & Camera 360° Rotation!
	warp_to_floor(2, 1) # Act II Emerald Ruin Jungle
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	cam_yaw = 0.85
	cam_zoom_mult = 0.72
	await get_tree().create_timer(0.25).timeout
	_shot(shots.path_join("biome_jungle.png"))
	warp_to_floor(3, 2) # Act III Sunscorch Desert Oasis
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	cam_yaw = -0.65
	cam_zoom_mult = 0.85
	await get_tree().create_timer(0.25).timeout
	_shot(shots.path_join("biome_desert.png"))
	warp_to_floor(7, 6) # Act VII Sunken Abyssal Reef!
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	_shot(shots.path_join("biome_reef.png"))
	warp_to_floor(11, 10) # Act XI Obsidian Ash Wastes!
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	_shot(shots.path_join("biome_obsidian.png"))
	warp_to_floor(13, 12) # Act XIII Clockwork Brass Bastion!
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	_shot(shots.path_join("biome_clockwork.png"))
	warp_to_floor(14, 13) # Act XIV Eclipse Throne of Eternity!
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	_shot(shots.path_join("biome_eclipse.png"))
	# Verify Colossal 3D World Boss Colosseum Raid + Titan Combat HUD + Victory Buff & Rotation!
	reset_camera()
	enter_world_boss_raid(1) # Valkorath, the Obsidian Colossal
	if boss != null and is_instance_valid(boss):
		boss.aggro = true
		last_target = boss
		last_target_t = 5.0
	await get_tree().create_timer(0.35).timeout
	_shot(shots.path_join("world_boss_arena.png"))
	var wb_spawned_ok: bool = (world_boss_mode and boss != null and is_instance_valid(boss) and boss.is_world_boss)
	if boss != null and is_instance_valid(boss):
		var wb_ref = boss
		wb_ref.dead = true
		enemies.erase(wb_ref)
		on_enemy_killed(wb_ref)
		wb_ref.queue_free()
	var wb_kill_ok: bool = (world_boss_kills == 1 and player.buffs.has("world_slayer") and world_boss_idx == 2)
	# Verify Fair Balance Caps + Raised Prices + 22 Biomes (14 Story Acts + 8 Expanded) + Owned Mount Preservation!
	var balance_ok: bool = (
		Data.THEMES.size() == 22 and Data.CAMPAIGN_THEME_COUNT == 14 and Story.ACTS.size() == 14 and Data.WORLD_BOSSES.size() == 4
		and int(Data.MOUNTS["celestial_pegasus"]["gold"]) >= 25000
		and int(Data.PETS["mini_dragon"]["gold"]) >= 20000
		and player.owned_mounts.has("frost_wolf") and player.equipped_mount == "frost_wolf"
		and player.crit_chance() <= 60.01 and player.crit_mult() <= 2.51 and player.dmg_mult() <= 4.21
	)
	# Verify Portable Save Export / Import Round-Trip + SHA-256 Tamper Rejection + Auto-Rankings UI!
	Settings.save_hero(self)
	var pre_exp_gold: int = int(Settings.peek_slot(0).get("gold", 0))
	var exp_path: String = ProjectSettings.globalize_path("user://autotest_export_bundle.ashfall.json")
	var exp_res: Dictionary = Settings.export_save_bundle(exp_path, self)
	var export_ok: bool = (bool(exp_res.get("ok", false)) and int(exp_res.get("heroes", 0)) >= 3)
	# Tampered file must be rejected by SHA-256 checksum!
	var orig_bundle_txt: String = FileAccess.get_file_as_string(exp_path)
	var tamper_path: String = ProjectSettings.globalize_path("user://autotest_tampered.ashfall.json")
	var tf_w := FileAccess.open(tamper_path, FileAccess.WRITE)
	if tf_w != null:
		tf_w.store_string(orig_bundle_txt.replace(str(pre_exp_gold), "999999"))
		tf_w.close()
	var tamper_res: Dictionary = Settings.import_save_bundle(tamper_path)
	var tamper_rejected_ok: bool = (not bool(tamper_res.get("ok", true)))
	if FileAccess.file_exists(tamper_path):
		DirAccess.remove_absolute(tamper_path)
	# Delete slots locally, then restore from portable bundle!
	Settings.delete_slot(0)
	Settings.delete_slot(1)
	var imp_res: Dictionary = Settings.import_save_bundle(exp_path)
	var import_ok: bool = (bool(imp_res.get("ok", false)) and int(imp_res.get("imported", 0)) >= 3 and int(Settings.peek_slot(0).get("gold", 0)) == pre_exp_gold)
	# Clean temporary pre-import backup
	var pre_bak: String = String(imp_res.get("backup_path", ""))
	if pre_bak != "" and FileAccess.file_exists(pre_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pre_bak))
	# Verify Settings Backup/GitHub Tab & Auto-Rankings Leaderboard UI!
	settings_ui.toggle(1)
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("settings_backup_github.png"))
	settings_ui.toggle()
	rankings.record_all_local_roster(self)
	var rk_list: Array = rankings.get_ranked_overall()
	var rankings_ok: bool = (rk_list.size() >= 3 and int(rk_list[0]["score"]) >= int(rk_list[1]["score"]))
	rankings_ui.open(0)
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("rankings_overall.png"))
	rankings_ui.open(1)
	await get_tree().create_timer(0.20).timeout
	_shot(shots.path_join("rankings_pvp.png"))
	rankings_ui.close()
	# Benchmark steady-state Floor 25 Nightmare FPS (outside Town so we measure pure combat dungeon FPS!)
	story_difficulty = "nightmare"
	warp_to_floor(25, 9)
	await get_tree().create_timer(0.15).timeout
	close_dialogue()
	if boss != null and is_instance_valid(boss):
		teleport_player_to(boss.position + Vector3(-2.5, 0.0, 2.5), "Floor 25 Boss Chamber")
	await get_tree().create_timer(2.0).timeout
	var f25_fps: int = Engine.get_frames_per_second()
	var f25_mobs: int = enemies.size()
	reset_camera()
	var win_title: String = get_window().title if get_window() != null else ""
	print("AUTOTEST_UI DONE cls=%s ver=%s classes=%d acts=%d wb_ok=%s wb_kill=%s bal_ok=%s save_preserved=%s exp_ok=%s imp_ok=%s tamper_rej=%s rk_ok=%s f25_fps=%d f25_mobs=%d" % [cls_id, Settings.game_version, Data.CLASS_ORDER.size(), Story.ACTS.size(), str(wb_spawned_ok), str(wb_kill_ok), str(balance_ok), str(save_preserved), str(export_ok), str(import_ok), str(tamper_rejected_ok), str(rankings_ok), f25_fps, f25_mobs])
	Settings.cleanup_autotest_files()
	get_tree().quit()


func _autotest_mp_host() -> void:
	## Real 2-process Co-Op Multiplayer + Live Chat + Safe Item Trade + Deathmatch Duel Host test on UDP 127.0.0.1:24567!
	var shots: String = ProjectSettings.globalize_path("res://").path_join("shots")
	DirAccess.make_dir_recursive_absolute(shots)
	story_difficulty = "hard"
	start_game("monk", 0)
	await get_tree().create_timer(0.25).timeout
	close_dialogue()
	player.hero_name = "ShenHost"
	player.level = 12
	player.gold = 200
	var host_blade: Dictionary = Items.generate(12, 1.0, 3, "weapon")
	host_blade["name"] = "Host Relic Blade"
	player.bag = [host_blade]
	var hosted: bool = net.host_game(24567)
	var wait_t: float = 0.0
	while net.remote_heroes.is_empty() and wait_t < 12.0:
		await get_tree().create_timer(0.2).timeout
		wait_t += 0.2
	await get_tree().create_timer(0.8).timeout
	net.send_chat("Welcome to Ashfall Co-Op!")
	await get_tree().create_timer(0.35).timeout
	_shot(shots.path_join("coop_host_2p.png"))
	mp_ui.open()
	await get_tree().create_timer(0.22).timeout
	_shot(shots.path_join("coop_lobby_live.png"))
	mp_ui.close()
	# --- Step A: Real 2-Player Safe Item Trade Test ---
	var peer_pid: int = 0
	for pid_k in net.remote_heroes.keys():
		peer_pid = int(pid_k)
		break
	var trade_ok: bool = false
	if peer_pid > 0:
		net.send_trade_invite(peer_pid)
		var tw: float = 0.0
		while net.trade_state != "active" and tw < 6.0:
			await get_tree().create_timer(0.1).timeout
			tw += 0.1
		if net.trade_state == "active":
			net.trade_toggle_bag_index(0)
			net.trade_set_currencies(50, 0)
			await get_tree().create_timer(0.4).timeout
			net.trade_toggle_lock()
			var lw: float = 0.0
			while not (net.trade_my_locked and net.trade_peer_locked) and lw < 5.0:
				await get_tree().create_timer(0.1).timeout
				lw += 0.1
			await get_tree().create_timer(0.2).timeout
			_shot(shots.path_join("trade_live.png"))
			net.trade_confirm()
			var ew: float = 0.0
			while net.trade_state == "active" and ew < 5.0:
				await get_tree().create_timer(0.1).timeout
				ew += 0.1
			var got_client_ring: bool = false
			var still_has_blade: bool = false
			for it_b in player.bag:
				if String(it_b.get("name", "")) == "Client Signet":
					got_client_ring = true
				if String(it_b.get("name", "")) == "Host Relic Blade":
					still_has_blade = true
			trade_ok = (got_client_ring and not still_has_blade and player.gold == 175)
	# --- Step B: Real 2-Player Deathmatch Duel Test (Best of 1) ---
	var duel_ok: bool = false
	if peer_pid > 0:
		await get_tree().create_timer(0.4).timeout
		net.send_duel_invite(peer_pid, 1)
		var dw: float = 0.0
		while not net.is_duel_fighting() and dw < 8.0:
			await get_tree().create_timer(0.15).timeout
			dw += 0.15
		if net.is_duel_fighting():
			cam_zoom_mult = 1.25
			await get_tree().create_timer(0.45).timeout
			_shot(shots.path_join("duel_live.png"))
			var arena_ok: bool = (duel_arena_mode and enemies.is_empty() and npcs.is_empty() and dungeon.is_duel_arena)
			var hits_sent: int = 0
			while net.is_duel_fighting() and hits_sent < 18:
				net.send_duel_damage(peer_pid, 900.0, true, player.position, 4.0)
				hits_sent += 1
				await get_tree().create_timer(0.18).timeout
			await get_tree().create_timer(0.5).timeout
			leave_duel_arena()
			var returned_ok: bool = (not duel_arena_mode and not npcs.is_empty())
			duel_ok = (arena_ok and returned_ok and player.duel_wins == 1 and player.elo_rating > 1000 and not net.is_duel_active())
	var rname: String = ""
	for rh in net.remote_heroes.values():
		rname = rh.hero_name
	print("AUTOTEST_MP_HOST hosted=%s peers=%d remote=%s seed=%d chat_n=%d trade_ok=%s duel_ok=%s elo=%d" % [str(hosted), net.remote_heroes.size(), rname, dungeon.last_seed, net.chat_history.size(), str(trade_ok), str(duel_ok), player.elo_rating])
	await get_tree().create_timer(0.8).timeout
	net.disconnect_to_solo(false)
	Settings.cleanup_autotest_files()
	get_tree().quit()


func _autotest_mp_client() -> void:
	## Real 2-process Co-Op Multiplayer + Live Chat + Safe Item Trade + Deathmatch Duel Client test!
	var shots: String = ProjectSettings.globalize_path("res://").path_join("shots")
	DirAccess.make_dir_recursive_absolute(shots)
	selected_cls = "ronin"
	start_game("ronin", 0, {}, {}, true)
	player.hero_name = "KenshinAlly"
	player.level = 14
	player.gold = 100
	var client_ring: Dictionary = Items.generate(14, 0.8, 2, "ring")
	client_ring["name"] = "Client Signet"
	player.bag = [client_ring]
	var joining: bool = net.join_game("127.0.0.1", 24567)
	var wait_t: float = 0.0
	while (net.connecting or net.remote_heroes.is_empty()) and wait_t < 12.0:
		await get_tree().create_timer(0.2).timeout
		wait_t += 0.2
	await get_tree().create_timer(0.7).timeout
	player.position = town_waypoint_pos() + Vector3(1.8, 0.0, -0.6)
	net.send_chat("Ready to trade and duel!")
	await get_tree().create_timer(0.6).timeout
	_shot(shots.path_join("coop_client_2p.png"))
	# --- Step A: Accept Host Trade & Execute Atomic Swap ---
	var tw: float = 0.0
	while net.pending_trade_invite.is_empty() and tw < 8.0:
		await get_tree().create_timer(0.1).timeout
		tw += 0.1
	var trade_ok: bool = false
	if not net.pending_trade_invite.is_empty():
		net.accept_trade_invite()
		await get_tree().create_timer(0.25).timeout
		net.trade_toggle_bag_index(0)
		net.trade_set_currencies(25, 0)
		await get_tree().create_timer(0.4).timeout
		net.trade_toggle_lock()
		var lw: float = 0.0
		while not (net.trade_my_locked and net.trade_peer_locked) and lw < 5.0:
			await get_tree().create_timer(0.1).timeout
			lw += 0.1
		net.trade_confirm()
		var ew: float = 0.0
		while net.trade_state == "active" and ew < 5.0:
			await get_tree().create_timer(0.1).timeout
			ew += 0.1
		var got_host_blade: bool = false
		var still_has_ring: bool = false
		for it_b in player.bag:
			if String(it_b.get("name", "")) == "Host Relic Blade":
				got_host_blade = true
			if String(it_b.get("name", "")) == "Client Signet":
				still_has_ring = true
		trade_ok = (got_host_blade and not still_has_ring and player.gold == 125)
	# --- Step B: Accept Host Deathmatch Duel & Fight ---
	var dw: float = 0.0
	while net.pending_duel_invite.is_empty() and dw < 8.0:
		await get_tree().create_timer(0.1).timeout
		dw += 0.1
	var duel_ok: bool = false
	if not net.pending_duel_invite.is_empty():
		net.accept_duel_invite()
		var fw: float = 0.0
		while (net.is_duel_active() or fw < 3.5) and fw < 10.0:
			await get_tree().create_timer(0.2).timeout
			fw += 0.2
		duel_ok = (player.duel_losses == 1 and player.elo_rating < 1000 and player.gold == 125)
	var hname: String = ""
	for rh in net.remote_heroes.values():
		hname = rh.hero_name
	print("AUTOTEST_MP_CLIENT joining=%s connected=%s peers=%d remote=%s seed=%d chat_n=%d trade_ok=%s duel_ok=%s elo=%d" % [str(joining), str(not net.connecting and net.is_client()), net.remote_heroes.size(), hname, dungeon.last_seed, net.chat_history.size(), str(trade_ok), str(duel_ok), player.elo_rating])
	await get_tree().create_timer(0.5).timeout
	net.disconnect_to_solo(false)
	Settings.cleanup_autotest_files()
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
