class_name Settings
extends RefCounted
## Persistent graphics, audio, gameplay settings + hardware auto-detection for
## NVIDIA RTX, NVIDIA GTX, AMD, and Dell / integrated laptops, plus hero Save/Load.

const CFG_PATH: String = "user://settings.cfg"
const SAVE_PATH: String = "user://savegame.json"
const SAVE_BAK_PATH: String = "user://savegame.bak.json"
const SAVE_TMP_PATH: String = "user://savegame.tmp.json"
const ROSTER_PATH: String = "user://roster.json"
const GH_SECRET_PATH: String = "user://github_sync.cfg"
const MAX_HERO_SLOTS: int = 10
const MAX_IMPORT_BYTES: int = 2097152
const SAVE_SCHEMA: int = 10
const BUILD_CHANNEL: String = "Release"

static var test_mode: bool = false
static var _applied_window_mode: int = -1
static var game_version: String = "3.0.0"
static var active_slot: int = 0
static var _roster_inited: bool = false


static func _cfg_path() -> String:
	return "user://autotest_settings.cfg" if test_mode else CFG_PATH


static func _save_path() -> String:
	return "user://autotest_save.json" if test_mode else SAVE_PATH


static func _save_bak_path() -> String:
	return "user://autotest_save.bak.json" if test_mode else SAVE_BAK_PATH


static func _save_tmp_path() -> String:
	return "user://autotest_save.tmp.json" if test_mode else SAVE_TMP_PATH


static func _roster_path() -> String:
	return "user://autotest_roster.json" if test_mode else ROSTER_PATH


static func _gh_secret_path() -> String:
	return "user://autotest_github_sync.cfg" if test_mode else GH_SECRET_PATH


static func _slot_path(idx: int) -> String:
	var si: int = clampi(idx, 0, MAX_HERO_SLOTS - 1)
	return ("user://autotest_hero_slot_%d.json" if test_mode else "user://hero_slot_%d.json") % si


static func _slot_bak_path(idx: int) -> String:
	var si: int = clampi(idx, 0, MAX_HERO_SLOTS - 1)
	return ("user://autotest_hero_slot_%d.bak.json" if test_mode else "user://hero_slot_%d.bak.json") % si


static func _slot_tmp_path(idx: int) -> String:
	var si: int = clampi(idx, 0, MAX_HERO_SLOTS - 1)
	return ("user://autotest_hero_slot_%d.tmp.json" if test_mode else "user://hero_slot_%d.tmp.json") % si


static func cleanup_autotest_files() -> void:
	var paths: Array = [
		"user://autotest_save.json", "user://autotest_save.bak.json", "user://autotest_save.tmp.json",
		"user://autotest_settings.cfg", "user://autotest_roster.json", "user://autotest_github_sync.cfg",
		"user://autotest_rankings.json", "user://autotest_export_bundle.ashfall.json",
		"user://autotest_account_meta.json", "user://autotest_season_history.json", "user://autotest_archived_heroes.json",
	]
	for si in MAX_HERO_SLOTS:
		paths.append("user://autotest_hero_slot_%d.json" % si)
		paths.append("user://autotest_hero_slot_%d.bak.json" % si)
		paths.append("user://autotest_hero_slot_%d.tmp.json" % si)
	for p in paths:
		var ap: String = ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ap)
	_roster_inited = false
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
	"cam_mode": 0,             # 0 Free 3D (Mouse), 1 3D Isometric, 2 2D Top-Down
	"cam_mouse_sens": 1.0,     # 0.5 | 1.0 | 1.5
	"cam_zoom": 1,             # 0 Close, 1 Standard, 2 Far
	"master_vol": 0.85,        # 0.0..1.0
	"show_fps": true,
	"github_repo": "dcquijano/ashfall-3d-story",
	"github_branch": "main",
	"github_auto_sync": true,
	"rankings_relay_url": "",
	"weather_enabled": true,
	"day_night_enabled": true,
	"env_season_mode": "auto", # auto | spring | summer | autumn | winter
	"particle_quality": 2,     # 0 Low, 1 Medium, 2 High
	"lighting_quality": 2,     # 0 Low, 1 Medium, 2 High
	"high_contrast_ui": false,
	"ui_scale": 1.0,
}


static func get_github_token() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(_gh_secret_path()) == OK:
		return String(cfg.get_value("github", "token", "")).strip_edges()
	return ""


static func set_github_token(tok: String) -> bool:
	var clean: String = tok.strip_edges()
	var cfg := ConfigFile.new()
	cfg.set_value("github", "token", clean)
	return cfg.save(_gh_secret_path()) == OK


static func generate_hero_id(cls_id: String, hero_name: String) -> String:
	var seed_str: String = "%s|%s|%d|%d" % [cls_id, hero_name, Time.get_unix_time_from_system(), randi()]
	return "hero_" + seed_str.sha256_text().substr(0, 16)


static func _load_version() -> void:
	if FileAccess.file_exists("res://version.txt"):
		var v: String = FileAccess.get_file_as_string("res://version.txt").strip_edges()
		if v != "":
			game_version = v


static func cam_mode_label(m: int = -1) -> String:
	var idx: int = int(data.get("cam_mode", 0)) if m < 0 else m
	match idx:
		0: return "Free 3D (Mouse)"
		1: return "3D Isometric"
		2: return "2D Top-Down"
		_: return "Free 3D (Mouse)"


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	_load_version()
	detect_hardware()
	var cfg := ConfigFile.new()
	if cfg.load(_cfg_path()) == OK:
		for k in data.keys():
			if cfg.has_section_key("settings", k):
				data[k] = cfg.get_value("settings", k, data[k])
		var raw_relay: String = String(data.get("rankings_relay_url", "")).strip_edges().to_lower()
		if raw_relay != "" and (raw_relay.contains("://github.com") or raw_relay.contains("://raw.githubusercontent.com") or raw_relay.ends_with(".git")):
			data["rankings_relay_url"] = ""
			save_settings()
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
			data["msaa"] = 1
			data["shadows"] = 1
			data["bloom"] = true
			data["fog"] = true
			data["vsync"] = true
			data["fps_cap"] = 144
			data["blood_level"] = 2
			data["particle_quality"] = 2
			data["lighting_quality"] = 2
		"gtx_high":
			data["render_scale"] = 1.0
			data["msaa"] = 1
			data["shadows"] = 1
			data["bloom"] = true
			data["fog"] = true
			data["vsync"] = true
			data["fps_cap"] = 120
			data["blood_level"] = 2
			data["particle_quality"] = 2
			data["lighting_quality"] = 2
		"laptop_balanced":
			data["render_scale"] = 0.85
			data["msaa"] = 0
			data["shadows"] = 1
			data["bloom"] = true
			data["fog"] = false
			data["vsync"] = true
			data["fps_cap"] = 60
			data["blood_level"] = 1
			data["particle_quality"] = 1
			data["lighting_quality"] = 1
		"low_perf":
			data["render_scale"] = 0.75
			data["msaa"] = 0
			data["shadows"] = 0
			data["bloom"] = false
			data["fog"] = false
			data["vsync"] = true
			data["fps_cap"] = 60
			data["blood_level"] = 0
			data["particle_quality"] = 0
			data["lighting_quality"] = 0
	if do_save:
		save_settings()


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in data.keys():
		cfg.set_value("settings", k, data[k])
	cfg.save(_cfg_path())


static func apply_to_engine(game) -> void:
	if DisplayServer.get_name() != "headless":
		var want_wm: int = int(data["window_mode"])
		# Only alter Win32 window mode/borderless flags when the mode actually changes (prevents focus/context glitches!)
		if want_wm != _applied_window_mode:
			_applied_window_mode = want_wm
			match want_wm:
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


# ------------------------------------------------------------------ Patch-Safe Multi-Character Roster (Up to 10 Hero Slots!)
static func _write_atomic(sp: String, bp: String, tp: String, json_str: String) -> bool:
	if FileAccess.file_exists(sp):
		var prev_txt: String = FileAccess.get_file_as_string(sp)
		if prev_txt.strip_edges() != "":
			var bf := FileAccess.open(bp, FileAccess.WRITE)
			if bf != null:
				bf.store_string(prev_txt)
				bf.close()
	var tf := FileAccess.open(tp, FileAccess.WRITE)
	if tf == null:
		return false
	tf.store_string(json_str)
	tf.close()
	var err: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(tp), ProjectSettings.globalize_path(sp))
	if err != OK:
		var f := FileAccess.open(sp, FileAccess.WRITE)
		if f == null:
			return false
		f.store_string(json_str)
		f.close()
	return true


static func write_json_atomic(sp: String, json_str: String) -> bool:
	return _write_atomic(sp, sp + ".bak", sp + ".tmp", json_str)


static func _save_roster_meta() -> void:
	var rf := FileAccess.open(_roster_path(), FileAccess.WRITE)
	if rf != null:
		rf.store_string(JSON.stringify({"active_slot": active_slot, "max_slots": MAX_HERO_SLOTS, "version": game_version}, "\t"))
		rf.close()


static func _ensure_roster_ready() -> void:
	if _roster_inited:
		return
	_roster_inited = true
	var rmeta: Dictionary = _read_json_dict(_roster_path())
	if not rmeta.is_empty():
		active_slot = clampi(int(rmeta.get("active_slot", 0)), 0, MAX_HERO_SLOTS - 1)
	# One-time non-destructive migration of legacy savegame.json -> Slot 1 (hero_slot_0.json) so Darius is NEVER lost!
	var any_slot: bool = false
	for si in MAX_HERO_SLOTS:
		if not _read_json_dict(_slot_path(si)).is_empty():
			any_slot = true
			break
	if not any_slot:
		var legacy: Dictionary = _read_json_dict(_save_path())
		if legacy.is_empty():
			legacy = _read_json_dict(_save_bak_path())
		if not legacy.is_empty():
			var json_s: String = JSON.stringify(legacy, "\t")
			_write_atomic(_slot_path(0), _slot_bak_path(0), _slot_tmp_path(0), json_s)
			active_slot = 0
			_save_roster_meta()


static func peek_slot(idx: int) -> Dictionary:
	_ensure_roster_ready()
	var si: int = clampi(idx, 0, MAX_HERO_SLOTS - 1)
	var s: Dictionary = _read_json_dict(_slot_path(si))
	if s.is_empty():
		s = _read_json_dict(_slot_bak_path(si))
	return s


static func list_hero_slots() -> Array:
	_ensure_roster_ready()
	var out: Array = []
	for si in MAX_HERO_SLOTS:
		var d: Dictionary = peek_slot(si)
		out.append({
			"slot": si,
			"empty": d.is_empty(),
			"active": si == active_slot,
			"data": d,
		})
	return out


static func saved_hero_count() -> int:
	_ensure_roster_ready()
	var n: int = 0
	for si in MAX_HERO_SLOTS:
		if not peek_slot(si).is_empty():
			n += 1
	return n


static func first_empty_slot() -> int:
	_ensure_roster_ready()
	for si in MAX_HERO_SLOTS:
		if peek_slot(si).is_empty():
			return si
	return -1


static func select_slot(idx: int) -> void:
	_ensure_roster_ready()
	active_slot = clampi(idx, 0, MAX_HERO_SLOTS - 1)
	_save_roster_meta()


static func delete_slot(idx: int) -> bool:
	_ensure_roster_ready()
	var si: int = clampi(idx, 0, MAX_HERO_SLOTS - 1)
	for p in [_slot_path(si), _slot_bak_path(si), _slot_tmp_path(si)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if active_slot == si:
		var next_s: int = 0
		for j in MAX_HERO_SLOTS:
			if not peek_slot(j).is_empty():
				next_s = j
				break
		active_slot = next_s
	_save_roster_meta()
	return true


static func has_save() -> bool:
	return not peek_save().is_empty()


static func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt: String = FileAccess.get_file_as_string(path)
	if txt.strip_edges() == "":
		return {}
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


static func peek_save() -> Dictionary:
	_ensure_roster_ready()
	var s: Dictionary = peek_slot(active_slot)
	if not s.is_empty():
		return s
	for si in MAX_HERO_SLOTS:
		var alt: Dictionary = peek_slot(si)
		if not alt.is_empty():
			active_slot = si
			return alt
	s = _read_json_dict(_save_path())
	if s.is_empty():
		s = _read_json_dict(_save_bak_path())
	return s


static func _sanitize_saved_item(raw, fallback_slot: String = "") -> Dictionary:
	## Preserves EVERY existing item stat/affix from older patches and only adds missing new fields.
	if not (raw is Dictionary) or raw.is_empty():
		return {}
	var it: Dictionary = raw.duplicate(true)
	if not it.has("slot") or String(it["slot"]) == "":
		it["slot"] = fallback_slot if fallback_slot != "" else "weapon"
	if not it.has("name"):
		it["name"] = "Relic " + String(it["slot"]).capitalize()
	if not it.has("rarity"):
		it["rarity"] = 1
	if not it.has("ilvl"):
		it["ilvl"] = 1
	if not it.has("affixes") or not (it["affixes"] is Array):
		it["affixes"] = []
	return it


static func _migrate_save_additive(raw: Dictionary, cls_id: String) -> Dictionary:
	## Forward-compatible additive migration: NEVER resets characters, items, gold, or stats across patches.
	## Only adds newly introduced patch fields with safe defaults while preserving every existing value.
	var s: Dictionary = raw.duplicate(true)
	var old_ver: String = String(s.get("game_version", "1.0.0"))
	var old_schema: int = int(s.get("save_schema", 1))
	if not test_mode and (old_ver != game_version or old_schema < SAVE_SCHEMA):
		# Archive a non-destructive pre-patch backup once per version upgrade!
		var ver_safe: String = old_ver.replace(".", "_")
		var pre_path: String = "user://savegame_backup_v%s.json" % ver_safe
		if not FileAccess.file_exists(pre_path):
			var bf := FileAccess.open(pre_path, FileAccess.WRITE)
			if bf != null:
				bf.store_string(JSON.stringify(raw, "\t"))
				bf.close()
	# Additively ensure all new patch containers exist without erasing older entries
	if not s.has("created_version"):
		s["created_version"] = old_ver
	s["game_version"] = game_version
	s["save_schema"] = SAVE_SCHEMA
	if not s.has("patch_history") or not (s["patch_history"] is Array):
		s["patch_history"] = [old_ver]
	if not (s["patch_history"] as Array).has(game_version):
		(s["patch_history"] as Array).append(game_version)
	# Additive PvP Deathmatch & Auto-Ranking identity fields (Schema v9)
	if String(s.get("hero_id", "")).strip_edges() == "":
		s["hero_id"] = generate_hero_id(cls_id, String(s.get("hero_name", "Hero")))
	s["duel_wins"] = maxi(0, int(s.get("duel_wins", 0)))
	s["duel_losses"] = maxi(0, int(s.get("duel_losses", 0)))
	s["duel_streak"] = maxi(0, int(s.get("duel_streak", 0)))
	s["duel_best_streak"] = maxi(int(s["duel_streak"]), int(s.get("duel_best_streak", 0)))
	s["elo_rating"] = clampi(int(s.get("elo_rating", 1000)), 100, 4000)

	# Additive Schema v10: Eternal/Seasonal Realms, Biomes, Materials, Quests, Adventures, Codex & Endgame
	var rtype: String = String(s.get("realm_type", "eternal"))
	if rtype != "seasonal":
		rtype = "eternal"
	s["realm_type"] = rtype
	s["season_id"] = String(s.get("season_id", "")) if rtype == "seasonal" else ""
	s["campaign_skipped"] = bool(s.get("campaign_skipped", false))
	if not (s.get("discovered_biomes") is Array):
		var db_init: Array = ["crypt"]
		var cur_fl_m: int = maxi(1, int(s.get("floor_n", 1)))
		if cur_fl_m <= Data.CAMPAIGN_THEME_COUNT:
			var cur_bid_m: String = String(Data.THEMES[cur_fl_m - 1]["id"])
			if not db_init.has(cur_bid_m):
				db_init.append(cur_bid_m)
		if s.get("completed_acts") is Array:
			for ca_m in s["completed_acts"]:
				var ci_m: int = int(ca_m) - 1
				if ci_m >= 0 and ci_m < Data.CAMPAIGN_THEME_COUNT:
					var cb_m: String = String(Data.THEMES[ci_m]["id"])
					if not db_init.has(cb_m):
						db_init.append(cb_m)
		s["discovered_biomes"] = db_init
	if not (s.get("biome_exploration") is Dictionary):
		s["biome_exploration"] = {"crypt": 10}
	if not (s.get("materials") is Dictionary):
		s["materials"] = {"iron_ore": 2}
	if not (s.get("quest_state") is Dictionary):
		s["quest_state"] = {}
	if not (s.get("adventure_state") is Dictionary):
		s["adventure_state"] = {"claimed_events": [], "completed_bounties": [], "completed_hunts": [], "pois": []}
	if not (s.get("seasonal_data") is Dictionary):
		s["seasonal_data"] = SeasonMgr.default_seasonal_data(rtype, String(s["season_id"]))
	if not (s.get("endgame_data") is Dictionary):
		s["endgame_data"] = {"abyss_floor": 1, "nightmare_tier": 1, "ascension_rank": 0, "contracts_done": 0, "regional_bosses_slain": []}
	if not (s.get("unlocked_titles") is Array):
		s["unlocked_titles"] = ["Survivor of Ashfall"]
	s["active_title"] = String(s.get("active_title", "Survivor of Ashfall"))
	if not (s.get("unlocked_cosmetics") is Array):
		s["unlocked_cosmetics"] = []
	if not (s.get("achievements") is Array):
		s["achievements"] = []
	if not (s.get("codex_unlocked") is Array):
		s["codex_unlocked"] = ["lore_black_star"]

	# Additive custom stats merge (keeps all existing stats, adds any newly added stat keys at 0)
	var cs_merged: Dictionary = HeroCustom.sanitize_stats(s.get("custom_stats", {}))
	if s.get("custom_stats") is Dictionary:
		for k in (s["custom_stats"] as Dictionary).keys():
			if not cs_merged.has(k):
				cs_merged[k] = s["custom_stats"][k]
	s["custom_stats"] = cs_merged

	# Additive skill ranks merge (keeps all existing skill ranks, adds newly added class skills at Rank 1)
	var sr_merged: Dictionary = {}
	if s.get("skill_ranks") is Dictionary:
		for k in (s["skill_ranks"] as Dictionary).keys():
			sr_merged[k] = clampi(int(s["skill_ranks"][k]), 1, 5)
	for sid_p in Data.CLASS_SKILL_POOLS.get(cls_id, []):
		if not sr_merged.has(sid_p):
			sr_merged[sid_p] = 1
	s["skill_ranks"] = sr_merged

	# Additive appearance merge (keeps existing look/costume/name, adds new appearance keys with defaults)
	var app_def: Dictionary = HeroCustom.default_for(cls_id)
	var app_merged: Dictionary = app_def.duplicate(true)
	if s.get("appearance") is Dictionary:
		for k in (s["appearance"] as Dictionary).keys():
			app_merged[k] = s["appearance"][k]
	elif s.has("hero_name"):
		app_merged["hero_name"] = String(s["hero_name"])
	s["appearance"] = HeroCustom.sanitize(app_merged, cls_id)

	# Additive equipment & bag merge (never drops items; fills missing item fields safely)
	var eq_merged: Dictionary = {}
	var raw_eq: Dictionary = s.get("equipment", {}) if s.get("equipment") is Dictionary else {}
	for slot in Items.SLOTS:
		var raw_it = raw_eq.get(slot, null)
		eq_merged[slot] = _sanitize_saved_item(raw_it, slot) if raw_it is Dictionary else null
	for extra_slot in raw_eq.keys():
		if not eq_merged.has(extra_slot):
			eq_merged[extra_slot] = raw_eq[extra_slot]
	s["equipment"] = eq_merged

	var bag_merged: Array = []
	if s.get("bag") is Array:
		for it_r in s["bag"]:
			if it_r is Dictionary and not it_r.is_empty():
				bag_merged.append(_sanitize_saved_item(it_r))
	s["bag"] = bag_merged
	return s


static func save_hero(game) -> bool:
	if game == null or game.player == null:
		return false
	_ensure_roster_ready()
	var p = game.player
	# Start from existing slot save dictionary so any future/extra keys are preserved additively!
	var existing: Dictionary = peek_slot(active_slot)
	var same_hero: bool = (not existing.is_empty() and String(existing.get("cls_id", "")) == p.cls_id)
	var payload: Dictionary = existing.duplicate(true) if same_hero else {}
	if not payload.has("created_version"):
		payload["created_version"] = game_version
	var hist: Array = payload.get("patch_history", []) if payload.get("patch_history") is Array else []
	if not hist.has(game_version):
		hist.append(game_version)
	payload["save_schema"] = SAVE_SCHEMA
	payload["game_version"] = game_version
	payload["patch_history"] = hist
	payload["slot_idx"] = active_slot
	if p.hero_id.strip_edges() == "":
		p.hero_id = String(existing.get("hero_id", "")) if same_hero else ""
	if p.hero_id.strip_edges() == "":
		p.hero_id = generate_hero_id(p.cls_id, p.hero_name)
	payload["hero_id"] = p.hero_id
	payload["duel_wins"] = maxi(0, p.duel_wins)
	payload["duel_losses"] = maxi(0, p.duel_losses)
	payload["duel_streak"] = maxi(0, p.duel_streak)
	payload["duel_best_streak"] = maxi(p.duel_streak, p.duel_best_streak)
	payload["elo_rating"] = clampi(p.elo_rating, 100, 4000)
	payload["cls_id"] = p.cls_id
	payload["hero_name"] = p.hero_name
	payload["appearance"] = p.appearance.duplicate(true)
	payload["custom_stats"] = p.custom_stats.duplicate(true)
	payload["stat_points"] = p.stat_points
	payload["skill_points"] = p.skill_points
	payload["skill_ranks"] = p.skill_ranks.duplicate(true)
	payload["skill_ids"] = p.skill_ids.duplicate()
	payload["build_idx"] = p.build_idx
	payload["level"] = p.level
	payload["xp"] = p.xp
	payload["xp_next"] = p.xp_next
	payload["gold"] = p.gold
	payload["crystals"] = p.crystals
	payload["crystal_bonuses"] = p.crystal_bonuses.duplicate(true)
	payload["crystal_rolls"] = p.crystal_rolls
	payload["owned_mounts"] = p.owned_mounts.duplicate()
	payload["equipped_mount"] = p.equipped_mount
	payload["mounted"] = p.mounted
	payload["owned_pets"] = p.owned_pets.duplicate()
	payload["equipped_pet"] = p.equipped_pet
	payload["potions"] = p.potions
	payload["floor_n"] = game.floor_n
	payload["biome_override"] = game.biome_override
	payload["story_difficulty"] = game.story_difficulty
	payload["highest_floor"] = maxi(game.highest_floor, maxi(game.floor_n, int(existing.get("highest_floor", 1)) if same_hero else 1))
	payload["completed_acts"] = game.completed_acts.duplicate()
	payload["shrines_done"] = game.shrines_done
	payload["boss_slain"] = game.boss_slain
	payload["story_seen_floors"] = game.story_seen_floors.duplicate()
	payload["mayor_grant_claimed"] = game.mayor_grant_claimed
	payload["kills"] = game.kills
	payload["bounty_claimed_kills"] = game.bounty_claimed_kills
	payload["town_rank"] = game.town_rank
	payload["world_boss_kills"] = game.world_boss_kills
	payload["world_boss_idx"] = game.world_boss_idx
	payload["realm_type"] = game.realm_type
	payload["season_id"] = game.active_season_id
	payload["campaign_skipped"] = game.campaign_skipped
	payload["discovered_biomes"] = game.discovered_biomes.duplicate()
	payload["biome_exploration"] = game.biome_exploration.duplicate(true)
	payload["materials"] = game.materials.duplicate(true)
	payload["quest_state"] = game.quest_mgr.serialize_state() if game.quest_mgr != null else {}
	payload["adventure_state"] = game.adventure_state.duplicate(true)
	payload["seasonal_data"] = game.seasonal_data.duplicate(true)
	payload["endgame_data"] = game.endgame_data.duplicate(true)
	payload["unlocked_titles"] = game.unlocked_titles.duplicate()
	payload["active_title"] = game.active_title
	payload["unlocked_cosmetics"] = game.unlocked_cosmetics.duplicate()
	payload["achievements"] = game.achievements.duplicate()
	payload["codex_unlocked"] = game.codex_unlocked.duplicate()
	payload["equipment"] = p.equipment.duplicate(true)
	payload["bag"] = p.bag.duplicate(true)

	var json_str: String = JSON.stringify(payload, "\t")
	var ok_slot: bool = _write_atomic(_slot_path(active_slot), _slot_bak_path(active_slot), _slot_tmp_path(active_slot), json_str)
	_save_roster_meta()
	# Keep legacy savegame.json synced with the currently active hero for backwards compatibility
	_write_atomic(_save_path(), _save_bak_path(), _save_tmp_path(), json_str)
	return ok_slot


static func load_hero_into(game, p, slot_idx: int = -1) -> Dictionary:
	_ensure_roster_ready()
	if slot_idx >= 0:
		select_slot(slot_idx)
	var raw: Dictionary = peek_slot(active_slot)
	if raw.is_empty():
		raw = peek_save()
	if raw.is_empty():
		return {}
	var s: Dictionary = _migrate_save_additive(raw, p.cls_id)
	p.hero_id = String(s.get("hero_id", generate_hero_id(p.cls_id, p.hero_name)))
	p.duel_wins = maxi(0, int(s.get("duel_wins", 0)))
	p.duel_losses = maxi(0, int(s.get("duel_losses", 0)))
	p.duel_streak = maxi(0, int(s.get("duel_streak", 0)))
	p.duel_best_streak = maxi(p.duel_streak, int(s.get("duel_best_streak", 0)))
	p.elo_rating = clampi(int(s.get("elo_rating", 1000)), 100, 4000)
	p.level = maxi(1, int(s.get("level", 1)))
	p.xp = maxf(0.0, float(s.get("xp", 0.0)))
	p.xp_next = maxf(60.0, float(s.get("xp_next", 60.0 * pow(p.level, 1.4))))
	p.gold = maxi(0, int(s.get("gold", 0)))
	# Additive v1.6.0 Mounts, Pets & Arcane Crystal Random Stats (never wipes existing saves; grants 1 welcome Crystal on first upgrade!)
	p.crystals = maxi(0, int(s.get("crystals", 1)))
	p.crystal_bonuses = {}
	if s.get("crystal_bonuses") is Dictionary:
		for ck in (s["crystal_bonuses"] as Dictionary).keys():
			p.crystal_bonuses[String(ck)] = float(s["crystal_bonuses"][ck])
	p.crystal_rolls = maxi(0, int(s.get("crystal_rolls", 0)))
	p.owned_mounts = []
	if s.get("owned_mounts") is Array:
		for mid_s in s["owned_mounts"]:
			var ms: String = String(mid_s)
			if Data.MOUNTS.has(ms) and not p.owned_mounts.has(ms):
				p.owned_mounts.append(ms)
	var eq_m: String = String(s.get("equipped_mount", ""))
	p.equipped_mount = eq_m if Data.MOUNTS.has(eq_m) else ""
	p.mounted = bool(s.get("mounted", false)) and p.equipped_mount != ""
	p.owned_pets = []
	if s.get("owned_pets") is Array:
		for pid_s in s["owned_pets"]:
			var ps: String = String(pid_s)
			if Data.PETS.has(ps) and not p.owned_pets.has(ps):
				p.owned_pets.append(ps)
	var eq_p: String = String(s.get("equipped_pet", ""))
	p.equipped_pet = eq_p if Data.PETS.has(eq_p) else ""
	p.potions = clampi(int(s.get("potions", 3)), 0, 9)
	p.custom_stats = s["custom_stats"]
	var expected_pts: int = HeroCustom.STARTING_STAT_POINTS + maxi(0, p.level - 1) * HeroCustom.LEVEL_STAT_POINTS
	var min_pts: int = maxi(0, expected_pts - HeroCustom.total_spent(p.custom_stats))
	p.stat_points = maxi(min_pts, int(s.get("stat_points", min_pts)))
	p.skill_ranks = s["skill_ranks"]
	var spent_sk: int = 0
	for k in p.skill_ranks.keys():
		spent_sk += maxi(0, int(p.skill_ranks[k]) - 1)
	var min_skp: int = maxi(0, (3 + maxi(0, p.level - 1)) - spent_sk)
	p.skill_points = maxi(min_skp, int(s.get("skill_points", min_skp)))
	var sids = s.get("skill_ids", [])
	if sids is Array and sids.size() == 4:
		var ok_ids: bool = true
		for sid_c in sids:
			if not Data.SKILLS.has(sid_c):
				ok_ids = false
		if ok_ids:
			p.skill_ids = sids.duplicate()
	p.apply_appearance(s["appearance"])
	var eq: Dictionary = s["equipment"]
	for slot in Items.SLOTS:
		var it = eq.get(slot, null)
		if it is Dictionary and not it.is_empty():
			p.equipment[slot] = it
	var bg: Array = s["bag"]
	if not bg.is_empty() or raw.has("bag"):
		p.bag = bg
	p.recalc()
	p.hp = p.max_hp
	p.res = 0.0 if p.cls_id == "barbarian" else p.max_res * 0.6
	game.floor_n = maxi(1, int(s.get("floor_n", 1)))
	game.biome_override = int(s.get("biome_override", -1))
	var d_id: String = String(s.get("story_difficulty", "normal"))
	game.story_difficulty = d_id if Data.DIFFICULTIES.has(d_id) else "normal"
	game.highest_floor = maxi(game.floor_n, int(s.get("highest_floor", game.floor_n)))
	game.completed_acts = []
	if s.get("completed_acts") is Array:
		for a_id in s["completed_acts"]:
			var ai: int = int(a_id)
			if not game.completed_acts.has(ai):
				game.completed_acts.append(ai)
	elif game.highest_floor > 1:
		# Backfill cleared acts for saves created before v1.5.1 so higher-floor heroes keep their story progress
		for prev_f in range(1, mini(game.highest_floor, Story.ACTS.size() + 1)):
			if not game.completed_acts.has(prev_f):
				game.completed_acts.append(prev_f)
	game.story_seen_floors = []
	if s.get("story_seen_floors") is Array:
		for f_id in s["story_seen_floors"]:
			var fi: int = int(f_id)
			if not game.story_seen_floors.has(fi):
				game.story_seen_floors.append(fi)
	game.shrines_done = maxi(0, int(s.get("shrines_done", 0)))
	game.boss_slain = bool(s.get("boss_slain", false))
	game.mayor_grant_claimed = maxi(0, int(s.get("mayor_grant_claimed", 0)))
	game.kills = maxi(0, int(s.get("kills", 0)))
	game.bounty_claimed_kills = maxi(0, int(s.get("bounty_claimed_kills", game.kills)))
	game.town_rank = clampi(int(s.get("town_rank", 1)), 1, 5)
	game.world_boss_kills = maxi(0, int(s.get("world_boss_kills", 0)))
	game.world_boss_idx = posmod(int(s.get("world_boss_idx", 0)), Data.WORLD_BOSSES.size())
	game.realm_type = String(s.get("realm_type", "eternal"))
	game.active_season_id = String(s.get("season_id", "")) if game.realm_type == "seasonal" else ""
	game.campaign_skipped = bool(s.get("campaign_skipped", false))
	game.discovered_biomes = s.get("discovered_biomes", ["crypt"]).duplicate()
	game.biome_exploration = s.get("biome_exploration", {"crypt": 10}).duplicate(true)
	game.materials = s.get("materials", {"iron_ore": 2}).duplicate(true)
	game.adventure_state = s.get("adventure_state", {"claimed_events": [], "completed_bounties": [], "completed_hunts": [], "pois": []}).duplicate(true)
	game.seasonal_data = s.get("seasonal_data", SeasonMgr.default_seasonal_data(game.realm_type, game.active_season_id)).duplicate(true)
	game.endgame_data = s.get("endgame_data", {"abyss_floor": 1, "nightmare_tier": 1, "ascension_rank": 0, "contracts_done": 0, "regional_bosses_slain": []}).duplicate(true)
	game.unlocked_titles = s.get("unlocked_titles", ["Survivor of Ashfall"]).duplicate()
	game.active_title = String(s.get("active_title", "Survivor of Ashfall"))
	game.unlocked_cosmetics = s.get("unlocked_cosmetics", []).duplicate()
	game.achievements = s.get("achievements", []).duplicate()
	game.codex_unlocked = s.get("codex_unlocked", ["lore_black_star"]).duplicate()
	# Merge account-wide permanent unlocks (titles/cosmetics/mounts/pets earned in prior seasons)
	var acc_meta: Dictionary = SeasonMgr.load_account_meta()
	for t_acc in acc_meta.get("titles", []):
		if not game.unlocked_titles.has(String(t_acc)):
			game.unlocked_titles.append(String(t_acc))
	for c_acc in acc_meta.get("cosmetics", []):
		if not game.unlocked_cosmetics.has(String(c_acc)):
			game.unlocked_cosmetics.append(String(c_acc))
	for m_acc in acc_meta.get("mounts", []):
		if Data.MOUNTS.has(String(m_acc)) and not p.owned_mounts.has(String(m_acc)):
			p.owned_mounts.append(String(m_acc))
	for p_acc in acc_meta.get("pets", []):
		if Data.PETS.has(String(p_acc)) and not p.owned_pets.has(String(p_acc)):
			p.owned_pets.append(String(p_acc))
	if game.quest_mgr != null:
		game.quest_mgr.load_state(s.get("quest_state", {}), game.completed_acts, game.realm_type, game.active_season_id)
	if game.completed_acts.size() >= Story.ACTS.size():
		SeasonMgr.mark_campaign_completed()
	return s


# ------------------------------------------------------------------ Portable Save Export & Import (Cross-PC Safety!)
static func _canonical_json(val) -> String:
	# Normalize through JSON round-trip so GDScript int vs parsed JSON float always hash identically!
	var norm = JSON.parse_string(JSON.stringify(val, "", true))
	return JSON.stringify(norm if norm != null else val, "", true)


static func _sanitize_import_hero(raw: Dictionary) -> Dictionary:
	var cid: String = String(raw.get("cls_id", "")).strip_edges()
	if not Data.CLASSES.has(cid):
		return {}
	var s: Dictionary = _migrate_save_additive(raw, cid)
	s["cls_id"] = cid
	var hname: String = String(s.get("hero_name", Data.CLASSES[cid]["name"])).strip_edges().substr(0, 28)
	if hname == "":
		hname = String(Data.CLASSES[cid]["name"])
	s["hero_name"] = hname
	s["level"] = clampi(int(s.get("level", 1)), 1, 200)
	s["xp"] = maxf(0.0, float(s.get("xp", 0.0)))
	s["xp_next"] = maxf(60.0, float(s.get("xp_next", 60.0 * pow(int(s["level"]), 1.4))))
	s["gold"] = clampi(int(s.get("gold", 0)), 0, 99999999)
	s["crystals"] = clampi(int(s.get("crystals", 0)), 0, 99999)
	s["potions"] = clampi(int(s.get("potions", 3)), 0, 9)
	s["floor_n"] = clampi(int(s.get("floor_n", 1)), 1, 999)
	s["highest_floor"] = clampi(maxi(int(s["floor_n"]), int(s.get("highest_floor", 1))), 1, 999)
	s["kills"] = clampi(int(s.get("kills", 0)), 0, 99999999)
	s["world_boss_kills"] = clampi(int(s.get("world_boss_kills", 0)), 0, 999999)
	s["town_rank"] = clampi(int(s.get("town_rank", 1)), 1, 5)
	if s.get("bag") is Array and (s["bag"] as Array).size() > Player3D.BAG_SIZE:
		s["bag"] = (s["bag"] as Array).slice(0, Player3D.BAG_SIZE)
	return s


static func default_export_path() -> String:
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var stamp: String = "%04d%02d%02d_%02d%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1)), int(dt.get("hour", 0)), int(dt.get("minute", 0))]
	var base_dir: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if base_dir.strip_edges() == "" or not DirAccess.dir_exists_absolute(base_dir):
		base_dir = ProjectSettings.globalize_path("user://")
	return base_dir.path_join("Ashfall_SaveBackup_%s.ashfall.json" % stamp)


static func export_save_bundle(target_path: String, game = null) -> Dictionary:
	_ensure_roster_ready()
	if game != null and game.player != null and game.state == "playing":
		save_hero(game)
	var clean_path: String = target_path.strip_edges()
	if clean_path == "":
		return {"ok": false, "path": "", "heroes": 0, "error": "No destination file path selected."}
	var slots_out: Dictionary = {}
	var count: int = 0
	for si in MAX_HERO_SLOTS:
		var d: Dictionary = peek_slot(si)
		if not d.is_empty():
			slots_out[str(si)] = d
			count += 1
	if count == 0:
		return {"ok": false, "path": clean_path, "heroes": 0, "error": "No saved characters found to export yet."}
	var payload: Dictionary = {
		"active_slot": active_slot,
		"game_version": game_version,
		"save_schema": SAVE_SCHEMA,
		"slots": slots_out,
	}
	var bundle: Dictionary = {
		"format": "ashfall_save_bundle",
		"bundle_version": 1,
		"game": "Ashfall 3D",
		"exported_at_utc": Time.get_datetime_string_from_system(true),
		"checksum_sha256": _canonical_json(payload).sha256_text(),
		"payload": payload,
	}
	var out_str: String = JSON.stringify(bundle, "\t")
	var f := FileAccess.open(clean_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "path": clean_path, "heroes": 0, "error": "Could not write file (check folder permissions)."}
	f.store_string(out_str)
	f.close()
	return {"ok": true, "path": clean_path, "heroes": count, "error": ""}


static func _backup_local_roster_before_import() -> String:
	var bak_slots: Dictionary = {}
	for si in MAX_HERO_SLOTS:
		var d: Dictionary = peek_slot(si)
		if not d.is_empty():
			bak_slots[str(si)] = d
	if bak_slots.is_empty():
		return ""
	var bp: String = ("user://autotest_pre_import_bak.json" if test_mode else "user://pre_import_backup_%d.json" % Time.get_unix_time_from_system())
	var f := FileAccess.open(bp, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify({"active_slot": active_slot, "slots": bak_slots}, "\t"))
	f.close()
	return bp


static func import_save_bundle(source_path: String) -> Dictionary:
	_ensure_roster_ready()
	var clean_path: String = source_path.strip_edges()
	if clean_path == "" or not FileAccess.file_exists(clean_path):
		return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Save file not found."}
	var rf := FileAccess.open(clean_path, FileAccess.READ)
	if rf == null:
		return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Could not open save file."}
	var f_len: int = rf.get_length()
	if f_len <= 2 or f_len > MAX_IMPORT_BYTES:
		rf.close()
		return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Save file size is invalid (max 2 MB)."}
	var txt: String = rf.get_as_text()
	rf.close()
	var parsed = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Invalid JSON format — not an Ashfall save file."}
	var root: Dictionary = parsed
	var incoming_slots: Array = [] # Array of {slot_hint: int, data: Dictionary}
	var want_active: int = -1
	if String(root.get("format", "")) == "ashfall_save_bundle":
		var payload_raw = root.get("payload", null)
		if not (payload_raw is Dictionary):
			return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Corrupted backup bundle (missing payload)."}
		var given_sum: String = String(root.get("checksum_sha256", "")).strip_edges().to_lower()
		if given_sum != "":
			var calc_sum: String = _canonical_json(payload_raw).sha256_text().to_lower()
			if calc_sum != given_sum:
				return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Checksum mismatch — save file was modified or corrupted!"}
		var slots_dict = (payload_raw as Dictionary).get("slots", {})
		if not (slots_dict is Dictionary) or (slots_dict as Dictionary).is_empty():
			return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Backup bundle contains no hero characters."}
		want_active = clampi(int((payload_raw as Dictionary).get("active_slot", 0)), 0, MAX_HERO_SLOTS - 1)
		for k in (slots_dict as Dictionary).keys():
			var raw_h = (slots_dict as Dictionary)[k]
			if raw_h is Dictionary:
				var san: Dictionary = _sanitize_import_hero(raw_h)
				if not san.is_empty():
					var shint: int = clampi(int(str(k)), 0, MAX_HERO_SLOTS - 1) if str(k).is_valid_int() else -1
					incoming_slots.append({"slot_hint": shint, "data": san})
	elif root.has("cls_id"):
		# Single raw hero save file (e.g. hero_slot_0.json or savegame.json)
		var san_single: Dictionary = _sanitize_import_hero(root)
		if san_single.is_empty():
			return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "Unrecognized hero class in save file."}
		incoming_slots.append({"slot_hint": -1, "data": san_single})
	else:
		return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "File is not a valid Ashfall save backup."}
	if incoming_slots.is_empty():
		return {"ok": false, "imported": 0, "active_slot": active_slot, "backup_path": "", "error": "No valid characters found in save file."}
	var backup_path: String = _backup_local_roster_before_import()
	var imported_n: int = 0
	var first_imported_slot: int = -1
	var active_target_slot: int = -1
	for entry in incoming_slots:
		var shint: int = int(entry["slot_hint"])
		var hdata: Dictionary = entry["data"]
		var hid: String = String(hdata.get("hero_id", ""))
		var hname: String = String(hdata.get("hero_name", ""))
		var hcls: String = String(hdata.get("cls_id", ""))
		var dst: int = -1
		# 1. Update matching hero_id if already present locally
		for si in MAX_HERO_SLOTS:
			var ex: Dictionary = peek_slot(si)
			if not ex.is_empty() and hid != "" and String(ex.get("hero_id", "")) == hid:
				dst = si
				break
		# 2. Otherwise update same hero_name + cls_id if present
		if dst < 0:
			for si in MAX_HERO_SLOTS:
				var ex2: Dictionary = peek_slot(si)
				if not ex2.is_empty() and String(ex2.get("hero_name", "")) == hname and String(ex2.get("cls_id", "")) == hcls:
					dst = si
					break
		# 3. Otherwise prefer original slot_hint if empty
		if dst < 0 and shint >= 0 and peek_slot(shint).is_empty():
			dst = shint
		# 4. Otherwise pick first empty slot so existing local heroes are NEVER overwritten!
		if dst < 0:
			dst = first_empty_slot()
		# 5. Only overwrite slot_hint / active_slot if all 10 slots are occupied
		if dst < 0:
			dst = shint if shint >= 0 else active_slot
		hdata["slot_idx"] = dst
		var jstr: String = JSON.stringify(hdata, "\t")
		if _write_atomic(_slot_path(dst), _slot_bak_path(dst), _slot_tmp_path(dst), jstr):
			imported_n += 1
			if first_imported_slot < 0:
				first_imported_slot = dst
			if shint == want_active:
				active_target_slot = dst
	if active_target_slot < 0 and first_imported_slot >= 0:
		active_target_slot = first_imported_slot
	if active_target_slot >= 0:
		active_slot = active_target_slot
		_save_roster_meta()
		var act_d: Dictionary = peek_slot(active_slot)
		if not act_d.is_empty():
			_write_atomic(_save_path(), _save_bak_path(), _save_tmp_path(), JSON.stringify(act_d, "\t"))
	return {"ok": imported_n > 0, "imported": imported_n, "active_slot": active_slot, "backup_path": backup_path, "error": "" if imported_n > 0 else "Failed to write imported slots."}
