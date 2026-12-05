class_name Settings
extends RefCounted
## Persistent graphics, audio, gameplay settings + hardware auto-detection for
## NVIDIA RTX, NVIDIA GTX, AMD, and Dell / integrated laptops, plus hero Save/Load.

const CFG_PATH: String = "user://settings.cfg"
const SAVE_PATH: String = "user://savegame.json"

static var loaded: bool = false
static var gpu_name: String = "Unknown GPU"
static var gpu_vendor: String = "Unknown"
static var cpu_cores: int = 4
static var detected_tier: String = "gtx_high"

# Live configurable settings
static var data: Dictionary = {
	"preset": "auto",          # auto | rtx_ultra | gtx_high | laptop_balanced | low_perf
	"window_mode": 0,          # 0 Windowed, 1 Borderless, 2 Fullscreen
	"render_scale": 1.0,       # 0.75 | 0.85 | 1.0
	"msaa": 2,                 # 0 Off, 1 2x, 2 4x
	"shadows": 2,              # 0 Off, 1 Player Only, 2 Full
	"bloom": true,
	"fog": true,
	"vsync": true,
	"fps_cap": 120,            # 30 | 60 | 120 | 144 | 0 (Uncapped)
	"blood_level": 2,          # 0 Low, 1 Medium, 2 High
	"cam_zoom": 1,             # 0 Close, 1 Standard, 2 Far
	"master_vol": 0.85,        # 0.0..1.0
	"show_fps": true,
}


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	detect_hardware()
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		for k in data.keys():
			if cfg.has_section_key("settings", k):
				data[k] = cfg.get_value("settings", k, data[k])
	else:
		apply_preset(detected_tier, false)
		data["preset"] = detected_tier
		save_settings()


static func detect_hardware() -> String:
	gpu_name = RenderingServer.get_video_adapter_name()
	gpu_vendor = RenderingServer.get_video_adapter_vendor()
	cpu_cores = OS.get_processor_count()
	var u: String = (gpu_name + " " + gpu_vendor).to_upper()
	if u.contains("RTX") or u.contains("RX 7") or u.contains("RX 68") or u.contains("RX 69") or u.contains("RX 9"):
		detected_tier = "rtx_ultra"
	elif u.contains("GTX") or u.contains("QUADRO") or u.contains("RX 5") or u.contains("RX 6") or u.contains("ARC "):
		detected_tier = "gtx_high"
	elif u.contains("INTEL") or u.contains("UHD") or u.contains("IRIS") or u.contains("VEGA") or u.contains("MX") or u.contains("RADEON(TM) GRAPHICS"):
		detected_tier = "laptop_balanced"
	elif u.contains("NVIDIA"):
		detected_tier = "gtx_high"
	else:
		detected_tier = "laptop_balanced"
	return detected_tier


static func preset_label(id: String) -> String:
	match id:
		"rtx_ultra": return "NVIDIA RTX (Ultra)"
		"gtx_high": return "NVIDIA GTX (High)"
		"laptop_balanced": return "Dell / Laptop (Balanced)"
		"low_perf": return "Low / Power Saver"
		_: return "Auto (" + preset_label(detected_tier) + ")"


static func apply_preset(preset_id: String, do_save: bool = true) -> void:
	var p: String = detected_tier if preset_id == "auto" else preset_id
	data["preset"] = preset_id
	match p:
		"rtx_ultra":
			data["render_scale"] = 1.0
			data["msaa"] = 2
			data["shadows"] = 2
			data["bloom"] = true
			data["fog"] = true
			data["vsync"] = true
			data["fps_cap"] = 144
			data["blood_level"] = 2
		"gtx_high":
			data["render_scale"] = 1.0
			data["msaa"] = 1
			data["shadows"] = 1
			data["bloom"] = true
			data["fog"] = true
			data["vsync"] = true
			data["fps_cap"] = 120
			data["blood_level"] = 2
		"laptop_balanced":
			data["render_scale"] = 0.85
			data["msaa"] = 0
			data["shadows"] = 1
			data["bloom"] = true
			data["fog"] = false
			data["vsync"] = true
			data["fps_cap"] = 60
			data["blood_level"] = 1
		"low_perf":
			data["render_scale"] = 0.75
			data["msaa"] = 0
			data["shadows"] = 0
			data["bloom"] = false
			data["fog"] = false
			data["vsync"] = true
			data["fps_cap"] = 60
			data["blood_level"] = 0
	if do_save:
		save_settings()


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in data.keys():
		cfg.set_value("settings", k, data[k])
	cfg.save(CFG_PATH)


static func apply_to_engine(game) -> void:
	if DisplayServer.get_name() != "headless":
		match int(data["window_mode"]):
			0:
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(data["vsync"]) else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(data["fps_cap"])
	var vp: Viewport = game.get_viewport()
	if vp != null:
		vp.scaling_3d_scale = float(data["render_scale"])
		match int(data["msaa"]):
			0: vp.msaa_3d = Viewport.MSAA_DISABLED
			1: vp.msaa_3d = Viewport.MSAA_2X
			_: vp.msaa_3d = Viewport.MSAA_4X
	# Audio volume
	var vol: float = clampf(float(data["master_vol"]), 0.0, 1.0)
	AudioServer.set_bus_mute(0, vol <= 0.005)
	if vol > 0.005:
		AudioServer.set_bus_volume_db(0, linear_to_db(vol))
	# Environment (Bloom & Fog)
	if game.env_node != null and game.env_node.environment != null:
		var env: Environment = game.env_node.environment
		env.glow_enabled = bool(data["bloom"])
		env.fog_enabled = bool(data["fog"])
	# Live shadow toggle on player & dungeon braziers
	var sh_mode: int = int(data["shadows"])
	if game.player != null and game.player.light != null:
		game.player.light.shadow_enabled = sh_mode >= 1
	if game.dungeon != null:
		game.dungeon.apply_shadow_quality(sh_mode)


static func blood_mult() -> float:
	return [0.35, 0.7, 1.0][clampi(int(data["blood_level"]), 0, 2)]


static func max_decals() -> int:
	return [45, 95, 160][clampi(int(data["blood_level"]), 0, 2)]


static func cam_offset() -> Vector3:
	match int(data["cam_zoom"]):
		0: return Vector3(0, 11.8, 9.4)
		2: return Vector3(0, 17.6, 14.0)
		_: return Vector3(0, 14.4, 11.4)


# ------------------------------------------------------------------ Hero Save / Load
static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func peek_save() -> Dictionary:
	if not has_save():
		return {}
	var txt: String = FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


static func save_hero(game) -> bool:
	if game == null or game.player == null:
		return false
	var p = game.player
	var payload: Dictionary = {
		"cls_id": p.cls_id,
		"hero_name": p.hero_name,
		"appearance": p.appearance,
		"custom_stats": p.custom_stats,
		"stat_points": p.stat_points,
		"skill_points": p.skill_points,
		"skill_ranks": p.skill_ranks,
		"skill_ids": p.skill_ids,
		"build_idx": p.build_idx,
		"level": p.level,
		"xp": p.xp,
		"xp_next": p.xp_next,
		"gold": p.gold,
		"potions": p.potions,
		"floor_n": game.floor_n,
		"kills": game.kills,
		"town_rank": game.town_rank,
		"equipment": p.equipment,
		"bag": p.bag,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


static func load_hero_into(game, p) -> Dictionary:
	var s: Dictionary = peek_save()
	if s.is_empty():
		return {}
	p.level = int(s.get("level", 1))
	p.xp = float(s.get("xp", 0.0))
	p.xp_next = float(s.get("xp_next", 60.0))
	p.gold = int(s.get("gold", 0))
	p.potions = int(s.get("potions", 3))
	p.custom_stats = HeroCustom.sanitize_stats(s.get("custom_stats", {}))
	var expected_pts: int = HeroCustom.STARTING_STAT_POINTS + maxi(0, p.level - 1) * HeroCustom.LEVEL_STAT_POINTS
	p.stat_points = maxi(0, int(s.get("stat_points", maxi(0, expected_pts - HeroCustom.total_spent(p.custom_stats)))))
	var sr_raw = s.get("skill_ranks", {})
	if sr_raw is Dictionary:
		for k in sr_raw.keys():
			if Data.SKILLS.has(k):
				p.skill_ranks[k] = clampi(int(sr_raw[k]), 1, 5)
	var spent_sk: int = 0
	for k in p.skill_ranks.keys():
		spent_sk += maxi(0, int(p.skill_ranks[k]) - 1)
	p.skill_points = maxi(0, int(s.get("skill_points", maxi(0, (3 + maxi(0, p.level - 1)) - spent_sk))))
	var sids = s.get("skill_ids", [])
	if sids is Array and sids.size() == 4:
		var ok_ids: bool = true
		for sid_c in sids:
			if not Data.SKILLS.has(sid_c):
				ok_ids = false
		if ok_ids:
			p.skill_ids = sids.duplicate()
	var app_s = s.get("appearance", {})
	if app_s is Dictionary and not app_s.is_empty():
		p.apply_appearance(app_s)
	elif s.has("hero_name"):
		var a0: Dictionary = HeroCustom.default_for(p.cls_id)
		a0["hero_name"] = String(s["hero_name"])
		p.apply_appearance(a0)
	var eq = s.get("equipment", {})
	if eq is Dictionary:
		for slot in Items.SLOTS:
			p.equipment[slot] = eq.get(slot, null)
	var bg = s.get("bag", [])
	if bg is Array:
		p.bag = bg
	p.recalc()
	p.hp = p.max_hp
	p.res = 0.0 if p.cls_id == "barbarian" else p.max_res * 0.6
	game.floor_n = maxi(1, int(s.get("floor_n", 1)))
	game.kills = int(s.get("kills", 0))
	game.town_rank = clampi(int(s.get("town_rank", 1)), 1, 5)
	return s
