class_name Art
extends RefCounted
## Central asset registry: loads painted textures, normal-mapped CanvasTextures,
## class portraits, skill & gear icons, top-down sprites, and gothic serif fonts.

static var _loaded: bool = false
static var font_title: Font
static var font_ui: Font
static var font_bold: Font
static var title_bg: Texture2D
static var game_logo: Texture2D
static var studio_logo: Texture2D
static var floors: Array = [] # Array of CanvasTexture (crypt, catacombs, hell)
static var wall_tex: CanvasTexture
static var portraits: Dictionary = {} # cls_id -> Texture2D
static var skill_icons: Dictionary = {} # skill_id -> Texture2D
static var gear_icons: Dictionary = {} # slot -> Texture2D
static var ui_icons: Dictionary = {} # potion | dodge
static var sprites: Dictionary = {} # id -> Texture2D

const SKILL_ICON_MAP: Dictionary = {
	"bash": "sk_axe", "cleave": "sk_axe", "whirlwind": "sk_axe", "leap": "sk_boulder", "leap_quake": "sk_apocalypse", "warcry": "sk_shield",
	"spark": "sk_storm", "ball_lightning": "sk_lightning_orb", "fireball": "sk_fireball", "frost_nova": "sk_frost_nova", "teleport": "sk_teleport",
	"heartseeker": "sk_arrows", "dance_knives": "sk_daggers", "shadow_step": "sk_teleport", "rapid_fire": "sk_arrows", "volley": "sk_arrows", "haste": "ui_dodge",
	"claw": "sk_daggers", "storm_strike": "sk_storm", "trample": "sk_bear_claw", "boulder_toss": "sk_boulder", "lightning_storm": "sk_storm", "earthen_bulwark": "sk_shield",
	"abyss_bolt": "sk_abyss_claw", "dread_claws": "sk_abyss_claw", "apocalypse": "sk_apocalypse", "summon_imp": "sk_demon_summon", "summon_colossus": "sk_demon_summon",
	"holy_strike": "sk_holy_lance", "retribution": "sk_shield", "divine_lance": "sk_holy_lance", "consecration": "sk_apocalypse", "aegis_charge": "sk_shield", "zeal": "sk_holy_lance",
	"thrash": "sk_feathers", "quill_volley": "sk_feathers", "evade_storm": "sk_feathers", "pestilent_swarm": "sk_demon_summon", "payback": "sk_bear_claw", "gorilla_guard": "sk_shield",
	"reap": "sk_scythe_blood", "bone_splinters": "sk_arrows", "raise_skeleton": "sk_demon_summon", "bone_spear": "sk_holy_lance", "corpse_explosion": "sk_apocalypse", "blood_mist": "sk_scythe_blood",
	# 16 New Selectable Class Skills
	"meteor_shower": "sk_fireball", "chain_lightning": "sk_lightning_orb",
	"shadow_trap": "sk_apocalypse", "rain_of_arrows": "sk_arrows",
	"cataclysm": "sk_storm", "hurricane": "sk_frost_nova",
	"hellfire_rain": "sk_apocalypse", "soul_nova": "sk_demon_summon",
	"heavens_fury": "sk_holy_lance", "blessed_hammer": "sk_shield",
	"jaguar_rush": "sk_bear_claw", "vortex_strike": "sk_feathers",
	"blight_storm": "sk_apocalypse", "blood_wave": "sk_scythe_blood",
	"hammer_ancients": "sk_boulder", "iron_maelstrom": "sk_axe",
	# 28 New Hero Class Skills (Monk, Demon Hunter, Blood Knight, Ronin)
	"crippling_wave": "sk_holy_lance", "seven_sided": "sk_storm", "wave_of_light": "sk_apocalypse", "dashing_strike": "ui_dodge",
	"cyclone_strike": "sk_frost_nova", "mantra_light": "sk_shield", "sweeping_wind": "sk_lightning_orb",
	"hungering_bolt": "sk_arrows", "multishot": "sk_arrows", "cluster_arrow": "sk_fireball", "vault_dash": "ui_dodge",
	"rain_vengeance": "sk_apocalypse", "vengeance_mode": "sk_abyss_claw", "strafe_storm": "sk_daggers",
	"shadow_edge": "sk_scythe_blood", "skewer_lance": "sk_holy_lance", "whirling_strike": "sk_axe", "siphon_blood": "sk_scythe_blood",
	"blood_tendrils": "sk_abyss_claw", "swarm_of_bats": "sk_demon_summon", "transfusion": "sk_shield",
	"katana_draw": "sk_daggers", "moonlight_slash": "sk_frost_nova", "flash_step": "sk_teleport", "blade_focus": "ui_dodge",
	"dragon_fang": "sk_storm", "blossom_storm": "sk_apocalypse", "phantom_blades": "sk_holy_lance",
}


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	var abs_p: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	var abs_p: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var ff := FontFile.new()
		ff.load_dynamic_font(abs_p)
		return ff
	return ThemeDB.fallback_font


static func _make_canvas_tex(diff_path: String, norm_path: String) -> CanvasTexture:
	var ct := CanvasTexture.new()
	ct.diffuse_texture = _load_tex(diff_path)
	ct.normal_texture = _load_tex(norm_path)
	ct.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return ct


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	font_title = _load_font("res://assets/fonts/palab.ttf")
	font_bold = _load_font("res://assets/fonts/constanb.ttf")
	font_ui = _load_font("res://assets/fonts/constan.ttf")
	title_bg = _load_tex("res://assets/textures/title_bg.png")
	game_logo = _load_tex("res://assets/branding/ashfall_logo.png")
	studio_logo = _load_tex("res://assets/branding/studio_logo.png")
	floors = [
		_make_canvas_tex("res://assets/textures/floor_crypt.png", "res://assets/textures/floor_crypt_n.png"),
		_make_canvas_tex("res://assets/textures/floor_jungle.png", "res://assets/textures/floor_jungle_n.png"),
		_make_canvas_tex("res://assets/textures/floor_desert.png", "res://assets/textures/floor_desert_n.png"),
		_make_canvas_tex("res://assets/textures/floor_catacombs.png", "res://assets/textures/floor_catacombs_n.png"),
		_make_canvas_tex("res://assets/textures/floor_frost.png", "res://assets/textures/floor_frost_n.png"),
		_make_canvas_tex("res://assets/textures/floor_hell.png", "res://assets/textures/floor_hell_n.png"),
		_make_canvas_tex("res://assets/textures/floor_reef.png", "res://assets/textures/floor_reef_n.png"),
		_make_canvas_tex("res://assets/textures/floor_void.png", "res://assets/textures/floor_void_n.png"),
		_make_canvas_tex("res://assets/textures/floor_crimson.png", "res://assets/textures/floor_crimson_n.png"),
		_make_canvas_tex("res://assets/textures/floor_celestial.png", "res://assets/textures/floor_celestial_n.png"),
		_make_canvas_tex("res://assets/textures/floor_obsidian.png", "res://assets/textures/floor_obsidian_n.png"),
		_make_canvas_tex("res://assets/textures/floor_witchwood.png", "res://assets/textures/floor_witchwood_n.png"),
		_make_canvas_tex("res://assets/textures/floor_clockwork.png", "res://assets/textures/floor_clockwork_n.png"),
		_make_canvas_tex("res://assets/textures/floor_eclipse.png", "res://assets/textures/floor_eclipse_n.png"),
		_make_canvas_tex("res://assets/textures/floor_forsaken_forest.png", "res://assets/textures/floor_forsaken_forest_n.png"),
		_make_canvas_tex("res://assets/textures/floor_frozen_highlands.png", "res://assets/textures/floor_frozen_highlands_n.png"),
		_make_canvas_tex("res://assets/textures/floor_forgotten_sands.png", "res://assets/textures/floor_forgotten_sands_n.png"),
		_make_canvas_tex("res://assets/textures/floor_ashen_badlands.png", "res://assets/textures/floor_ashen_badlands_n.png"),
		_make_canvas_tex("res://assets/textures/floor_rotting_marshlands.png", "res://assets/textures/floor_rotting_marshlands_n.png"),
		_make_canvas_tex("res://assets/textures/floor_crimson_kingdom.png", "res://assets/textures/floor_crimson_kingdom_n.png"),
		_make_canvas_tex("res://assets/textures/floor_shattered_void.png", "res://assets/textures/floor_shattered_void_n.png"),
		_make_canvas_tex("res://assets/textures/floor_drowned_coast.png", "res://assets/textures/floor_drowned_coast_n.png"),
	]
	wall_tex = _make_canvas_tex("res://assets/textures/wall_stone.png", "res://assets/textures/wall_stone_n.png")
	for cid in Data.CLASS_ORDER:
		portraits[cid] = _load_tex("res://assets/portraits/%s.png" % cid)
	var raw_icons: Dictionary = {}
	for k in [
		"sk_lightning_orb", "sk_fireball", "sk_frost_nova", "sk_teleport",
		"sk_daggers", "sk_arrows", "sk_bear_claw", "sk_boulder",
		"sk_storm", "sk_abyss_claw", "sk_apocalypse", "sk_demon_summon",
		"sk_shield", "sk_holy_lance", "sk_feathers", "sk_scythe_blood",
		"sk_axe", "ui_potion", "ui_dodge",
	]:
		raw_icons[k] = _load_tex("res://assets/icons/%s.png" % k)
	for sid in SKILL_ICON_MAP.keys():
		skill_icons[sid] = raw_icons.get(SKILL_ICON_MAP[sid], null)
	ui_icons["potion"] = raw_icons.get("ui_potion", null)
	ui_icons["dodge"] = raw_icons.get("ui_dodge", null)
	for slot in Items.SLOTS:
		gear_icons[slot] = _load_tex("res://assets/icons/gear_%s.png" % slot)
	for sname in [
		"hero_sorcerer", "hero_rogue", "hero_druid", "hero_warlock",
		"hero_paladin", "hero_spiritborn", "hero_necromancer", "hero_barbarian",
		"enemy_skeleton", "enemy_ghoul", "enemy_brute", "enemy_cultist",
		"enemy_boss", "prop_barrel", "prop_chest", "prop_brazier",
	]:
		sprites[sname] = _load_tex("res://assets/sprites/%s.png" % sname)
