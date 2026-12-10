class_name WeatherMgr
extends Node
## Dynamic World Weather, Configurable Day/Night Cycle & Environmental Seasons.
## Independent of the Seasonal Campaign system.
## Synchronizes authoritative weather and world time across multiplayer sessions.

var game

const WEATHER_ORDER: Array = [
	"sunny", "cloudy", "rain_storm", "blizzard", "sandstorm",
	"ashfall_storm", "heavy_fog", "blood_moon", "cosmic_storm",
]

const WEATHERS: Dictionary = {
	"sunny": {
		"name": "Clear Skies", "short": "Sunny", "col": Color(1.0, 0.88, 0.56),
		"fog_mult": 0.72, "dir_mult": 1.18, "amb_mult": 1.12, "sky_tint": Color(1.05, 1.02, 0.96),
		"particle": "none", "count": 0, "hazard": "", "sfx": "", "desc": "Clear visibility and bright sunlight.",
	},
	"cloudy": {
		"name": "Overcast Gloom", "short": "Cloudy", "col": Color(0.72, 0.76, 0.84),
		"fog_mult": 1.05, "dir_mult": 0.86, "amb_mult": 0.96, "sky_tint": Color(0.84, 0.86, 0.92),
		"particle": "none", "count": 0, "hazard": "", "sfx": "", "desc": "Heavy dark clouds drape the horizon.",
	},
	"rain_storm": {
		"name": "Thunderstorm", "short": "Storm", "col": Color(0.46, 0.72, 1.0),
		"fog_mult": 1.28, "dir_mult": 0.72, "amb_mult": 0.84, "sky_tint": Color(0.62, 0.70, 0.86),
		"particle": "rain", "count": 180, "hazard": "lightning", "sfx": "rain", "desc": "Driving rainfall and crackling thunderbolts.",
	},
	"blizzard": {
		"name": "Howling Blizzard", "short": "Blizzard", "col": Color(0.68, 0.92, 1.0),
		"fog_mult": 1.48, "dir_mult": 0.84, "amb_mult": 0.98, "sky_tint": Color(0.76, 0.88, 1.0),
		"particle": "snow", "count": 170, "hazard": "frost_gust", "sfx": "wind", "desc": "Swirling snowfall and biting frost squalls.",
	},
	"sandstorm": {
		"name": "Scorching Sandstorm", "short": "Sandstorm", "col": Color(0.96, 0.76, 0.42),
		"fog_mult": 1.52, "dir_mult": 0.92, "amb_mult": 0.96, "sky_tint": Color(1.06, 0.84, 0.56),
		"particle": "sand", "count": 160, "hazard": "sand_vortex", "sfx": "wind", "desc": "Choking desert gusts sweep across the dunes.",
	},
	"ashfall_storm": {
		"name": "Ashfall Storm", "short": "Ash Storm", "col": Color(1.0, 0.48, 0.18),
		"fog_mult": 1.42, "dir_mult": 0.80, "amb_mult": 0.88, "sky_tint": Color(1.02, 0.64, 0.46),
		"particle": "ash", "count": 165, "hazard": "ash_ember", "sfx": "ash_wind", "desc": "Smoldering volcanic ash and drifting cinder embers.",
	},
	"heavy_fog": {
		"name": "Creeping Fog", "short": "Heavy Fog", "col": Color(0.68, 0.74, 0.72),
		"fog_mult": 1.72, "dir_mult": 0.74, "amb_mult": 0.88, "sky_tint": Color(0.76, 0.80, 0.82),
		"particle": "mist", "count": 75, "hazard": "", "sfx": "", "desc": "Dense ground mist shrouds distant ruins.",
	},
	"blood_moon": {
		"name": "Blood Moon Eclipse", "short": "Blood Moon", "col": Color(1.0, 0.24, 0.28),
		"fog_mult": 1.24, "dir_mult": 0.76, "amb_mult": 0.82, "sky_tint": Color(1.16, 0.46, 0.46),
		"particle": "blood_ash", "count": 120, "hazard": "blood_bolt", "sfx": "ash_wind", "desc": "A scarlet moon empowers foes and boosts loot.",
	},
	"cosmic_storm": {
		"name": "Cosmic Rift Storm", "short": "Cosmic", "col": Color(0.78, 0.48, 1.0),
		"fog_mult": 1.30, "dir_mult": 0.84, "amb_mult": 0.90, "sky_tint": Color(0.84, 0.60, 1.12),
		"particle": "cosmic", "count": 140, "hazard": "cosmic_arc", "sfx": "ash_wind", "desc": "Astral lightning fractures the sky above.",
	},
}

const ENV_SEASONS: Array = ["spring", "summer", "autumn", "winter"]
const ENV_SEASON_NAMES: Dictionary = {
	"spring": "Spring", "summer": "Summer", "autumn": "Autumn", "winter": "Winter",
}

var weather_id: String = "cloudy"
var weather_timer: float = 95.0
var weather_duration: float = 120.0
var weather_intensity: float = 1.0
var time_of_day: float = 15.5 # 0.0..24.0 hours
var cycle_speed: float = 0.16 # hours per real second (~150s full day cycle)
var env_season: String = "autumn"
var env_season_day: int = 0
var _lightning_flash: float = 0.0
var _next_lightning: float = 8.0
var _hazard_cd: float = 9.0
var _sync_t: float = 0.0

# 3D pooled MultiMesh particle system
var _mm_node: MultiMeshInstance3D = null
var _mm: MultiMesh = null
var _mm_mat: StandardMaterial3D = null
var _p_pos: PackedVector3Array = PackedVector3Array()
var _p_vel: PackedVector3Array = PackedVector3Array()
var _p_count: int = 0
var _max_pool: int = 180
var _cur_particle_kind: String = "none"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_init_particle_pool()


func _init_particle_pool() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var qm := BoxMesh.new()
	qm.size = Vector3(0.055, 0.55, 0.055)
	_mm.mesh = qm
	_mm.instance_count = _max_pool
	_mm.visible_instance_count = 0
	_mm_mat = StandardMaterial3D.new()
	_mm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mm_mat.albedo_color = Color(0.75, 0.85, 1.0, 0.52)
	_mm_node = MultiMeshInstance3D.new()
	_mm_node.multimesh = _mm
	_mm_node.material_override = _mm_mat
	_mm_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm_node.visible = false
	_p_pos.resize(_max_pool)
	_p_vel.resize(_max_pool)
	for i in _max_pool:
		_p_pos[i] = Vector3(randf_range(-20.0, 20.0), randf_range(0.5, 14.0), randf_range(-20.0, 20.0))
		_p_vel[i] = Vector3(0.0, -9.0, 0.0)


func attach_to_world(world_node: Node3D) -> void:
	if _mm_node != null and _mm_node.get_parent() != world_node:
		if _mm_node.get_parent() != null:
			_mm_node.get_parent().remove_child(_mm_node)
		world_node.add_child(_mm_node)


func on_biome_loaded(biome: BiomeDef, force_weather: String = "") -> void:
	# Honor environmental season preference from Settings
	var smode: String = String(Settings.data.get("env_season_mode", "auto"))
	if smode in ENV_SEASONS:
		env_season = smode
	else:
		var day_bucket: int = int(Time.get_unix_time_from_system() / 86400.0)
		env_season = ENV_SEASONS[posmod(day_bucket + env_season_day, ENV_SEASONS.size())]

	if force_weather != "" and WEATHERS.has(force_weather):
		set_weather(force_weather, 120.0, 1.0, false)
	elif game != null and game.season_mgr != null and game.season_mgr.is_biome_corrupted(biome.id if biome != null else ""):
		set_weather("ashfall_storm", 150.0, 1.0, false)
	else:
		var rolled: String = Biomes.roll_weather_for(biome, env_season)
		set_weather(rolled, randf_range(95.0, 155.0), 1.0, false)
	_apply_lighting_now()


func set_weather(wid: String, dur: float = 120.0, inten: float = 1.0, broadcast: bool = true) -> void:
	if not WEATHERS.has(wid):
		wid = "cloudy"
	weather_id = wid
	weather_duration = maxf(25.0, dur)
	weather_timer = weather_duration
	weather_intensity = clampf(inten, 0.25, 1.25)
	_configure_particles()
	if game != null and game.sfx != null and game.sfx.has_method("set_weather_ambient"):
		var wd: Dictionary = WEATHERS[weather_id]
		game.sfx.set_weather_ambient(String(wd.get("sfx", "")))
	if broadcast and game != null and game.net != null and game.net.is_host() and game.net.has_method("broadcast_weather_sync"):
		game.net.broadcast_weather_sync(weather_id, weather_intensity, weather_timer, time_of_day, env_season)


func apply_network_weather(wid: String, inten: float, rem_dur: float, tod: float, es: String) -> void:
	time_of_day = fposmod(tod, 24.0)
	if es in ENV_SEASONS:
		env_season = es
	set_weather(wid, rem_dur, inten, false)
	_apply_lighting_now()


func cycle_weather() -> void:
	var idx: int = WEATHER_ORDER.find(weather_id)
	var nxt: String = WEATHER_ORDER[(idx + 1) % WEATHER_ORDER.size()]
	set_weather(nxt, 120.0, 1.0, true)


func set_env_season(es: String) -> void:
	if es in ENV_SEASONS:
		env_season = es
		_apply_lighting_now()


func get_weather_def() -> Dictionary:
	return WEATHERS.get(weather_id, WEATHERS["cloudy"])


func time_of_day_string() -> String:
	var h: int = int(floor(time_of_day)) % 24
	var m: int = int(floor((time_of_day - floor(time_of_day)) * 60.0)) % 60
	return "%02d:%02d" % [h, m]


func time_phase_name() -> String:
	if time_of_day >= 5.5 and time_of_day < 8.5:
		return "Dawn"
	if time_of_day >= 8.5 and time_of_day < 17.0:
		return "Day"
	if time_of_day >= 17.0 and time_of_day < 20.5:
		return "Dusk"
	return "Night"


func _particle_quality_mult() -> float:
	var pq: int = int(Settings.data.get("particle_quality", 2))
	if pq <= 0:
		return 0.25
	if pq == 1:
		return 0.55
	return 1.0


func _configure_particles() -> void:
	if _mm == null or _mm_node == null:
		return
	var enabled: bool = bool(Settings.data.get("weather_enabled", true))
	var wd: Dictionary = get_weather_def()
	var kind: String = String(wd.get("particle", "none")) if enabled else "none"
	_cur_particle_kind = kind
	if kind == "none":
		_p_count = 0
		_mm.visible_instance_count = 0
		_mm_node.visible = false
		return
	_p_count = clampi(int(round(float(wd.get("count", 0)) * _particle_quality_mult() * weather_intensity)), 0, _max_pool)
	_mm.visible_instance_count = _p_count
	_mm_node.visible = _p_count > 0
	var bm: BoxMesh = _mm.mesh as BoxMesh
	match kind:
		"rain":
			bm.size = Vector3(0.032, 0.72, 0.032)
			_mm_mat.albedo_color = Color(0.68, 0.82, 1.0, 0.44)
		"snow":
			bm.size = Vector3(0.11, 0.11, 0.11)
			_mm_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.68)
		"sand":
			bm.size = Vector3(0.28, 0.05, 0.05)
			_mm_mat.albedo_color = Color(0.92, 0.74, 0.42, 0.42)
		"ash":
			bm.size = Vector3(0.11, 0.09, 0.11)
			_mm_mat.albedo_color = Color(1.0, 0.54, 0.22, 0.66)
		"blood_ash":
			bm.size = Vector3(0.10, 0.10, 0.10)
			_mm_mat.albedo_color = Color(1.0, 0.24, 0.28, 0.62)
		"cosmic":
			bm.size = Vector3(0.09, 0.16, 0.09)
			_mm_mat.albedo_color = Color(0.76, 0.48, 1.0, 0.66)
		_:
			bm.size = Vector3(0.32, 0.12, 0.32)
			_mm_mat.albedo_color = Color(0.74, 0.78, 0.80, 0.24)
	for i in _p_count:
		match kind:
			"rain":
				_p_vel[i] = Vector3(randf_range(1.2, 2.2), randf_range(-19.0, -14.0), randf_range(0.6, 1.4))
			"snow":
				_p_vel[i] = Vector3(randf_range(-2.6, 2.6), randf_range(-3.8, -2.0), randf_range(-1.8, 1.8))
			"sand":
				_p_vel[i] = Vector3(randf_range(10.0, 15.0), randf_range(-1.5, -0.4), randf_range(2.0, 4.5))
			"ash", "blood_ash":
				_p_vel[i] = Vector3(randf_range(-1.8, 2.6), randf_range(-2.8, -1.0), randf_range(-1.4, 1.4))
			"cosmic":
				_p_vel[i] = Vector3(randf_range(-1.5, 1.5), randf_range(1.6, 3.8), randf_range(-1.5, 1.5))
			_:
				_p_vel[i] = Vector3(randf_range(-1.2, 1.2), randf_range(-0.4, 0.4), randf_range(-1.2, 1.2))


func _process(delta: float) -> void:
	if game == null:
		return
	var enabled: bool = bool(Settings.data.get("weather_enabled", true))
	# Day/night progression
	if bool(Settings.data.get("day_night_enabled", true)):
		time_of_day += delta * cycle_speed
		if time_of_day >= 24.0:
			time_of_day -= 24.0
			env_season_day += 1
			if String(Settings.data.get("env_season_mode", "auto")) == "auto":
				env_season = ENV_SEASONS[posmod(env_season_day, ENV_SEASONS.size())]

	# Weather rotation (Host or Solo only)
	if enabled and (game.net == null or not game.net.is_client()):
		weather_timer -= delta
		if weather_timer <= 0.0 and game.dungeon != null:
			var b: BiomeDef = Biomes.get_by_theme_idx(game.dungeon.theme_idx)
			var nxt: String = Biomes.roll_weather_for(b, env_season)
			set_weather(nxt, randf_range(95.0, 155.0), 1.0, true)

	# Periodic multiplayer sync from Host
	if game.net != null and game.net.is_host():
		_sync_t -= delta
		if _sync_t <= 0.0:
			_sync_t = 12.0
			if game.net.has_method("broadcast_weather_sync"):
				game.net.broadcast_weather_sync(weather_id, weather_intensity, weather_timer, time_of_day, env_season)

	# Lightning & storm flash
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 3.8)
	if enabled and weather_id in ["rain_storm", "cosmic_storm"] and game.state == "playing":
		_next_lightning -= delta
		if _next_lightning <= 0.0:
			_next_lightning = randf_range(7.0, 16.0)
			_lightning_flash = 0.85
			if game.sfx != null:
				game.sfx.play("boom", -10.0, randf_range(0.55, 0.78))

	_apply_lighting_now()
	_update_particles(delta)
	_update_weather_hazards(delta)


func _apply_lighting_now() -> void:
	if game == null or game.env_node == null or game.env_node.environment == null or game.dungeon == null:
		return
	var th: Dictionary = game.dungeon.theme
	var b: BiomeDef = Biomes.get_by_theme_idx(game.dungeon.theme_idx)
	var wd: Dictionary = get_weather_def()
	var weather_on: bool = bool(Settings.data.get("weather_enabled", true))
	var dn_on: bool = bool(Settings.data.get("day_night_enabled", true))

	# Day/night factor: 1.0 at noon, 0.56 at midnight (kept readable so combat telegraphs never disappear!)
	var sun_phase: float = sin((time_of_day - 6.0) / 24.0 * TAU) # -1..1
	var day_k: float = lerpf(0.62, 1.12, sun_phase * 0.5 + 0.5) if dn_on else 1.0
	var night_tint: Color = Color(0.76, 0.82, 1.08) if (dn_on and sun_phase < -0.15) else (Color(1.08, 0.88, 0.74) if (dn_on and absf(sun_phase) < 0.25) else Color(1.0, 1.0, 1.0))

	# Environmental season color tint (for season-compatible biomes)
	var s_tint: Color = Color.WHITE
	if b != null and b.supports_env_seasons and b.env_season_tints.has(env_season):
		s_tint = b.env_season_tints[env_season]

	var w_sky: Color = wd.get("sky_tint", Color.WHITE) if weather_on else Color.WHITE
	var w_dir_m: float = float(wd.get("dir_mult", 1.0)) if weather_on else 1.0
	var w_amb_m: float = float(wd.get("amb_mult", 1.0)) if weather_on else 1.0
	var w_fog_m: float = float(wd.get("fog_mult", 1.0)) if weather_on else 1.0

	var amb: Color = th.get("ambient", Color(0.24, 0.24, 0.30))
	var dcol: Color = th.get("dir_col", Color(0.76, 0.80, 0.94))
	var env: Environment = game.env_node.environment

	var final_amb: Color = Color(
		clampf(amb.r * 1.24 * day_k * w_amb_m * night_tint.r * s_tint.r, 0.08, 0.95),
		clampf(amb.g * 1.24 * day_k * w_amb_m * night_tint.g * s_tint.g, 0.08, 0.95),
		clampf(amb.b * 1.24 * day_k * w_amb_m * night_tint.b * s_tint.b, 0.10, 0.98),
		1.0
	)
	env.ambient_light_color = final_amb
	env.fog_light_color = final_amb.lerp(dcol, 0.32).darkened(0.24)
	# Cap fog density so combat telegraphs remain crisp and readable in every weather
	env.fog_density = clampf(0.0085 * w_fog_m, 0.0045, 0.0145)

	if game.sky_mat != null:
		var sk: Color = Color(
			clampf(amb.r * w_sky.r * night_tint.r * day_k, 0.03, 0.85),
			clampf(amb.g * w_sky.g * night_tint.g * day_k, 0.03, 0.85),
			clampf(amb.b * w_sky.b * night_tint.b * day_k, 0.04, 0.92),
			1.0
		)
		game.sky_mat.sky_top_color = sk.darkened(0.55)
		game.sky_mat.sky_horizon_color = sk.lerp(dcol * w_sky, 0.35).darkened(0.15)
		game.sky_mat.ground_horizon_color = sk.darkened(0.28)
		game.sky_mat.ground_bottom_color = sk.darkened(0.68)

	if game.dir_light != null:
		var base_e: float = float(th.get("dir_e", 0.52))
		var flash_add: float = _lightning_flash * 0.85
		game.dir_light.light_color = Color(
			clampf(dcol.r * w_sky.r * night_tint.r * s_tint.r, 0.15, 1.0),
			clampf(dcol.g * w_sky.g * night_tint.g * s_tint.g, 0.15, 1.0),
			clampf(dcol.b * w_sky.b * night_tint.b * s_tint.b, 0.18, 1.0),
			1.0
		)
		game.dir_light.light_energy = clampf(base_e * day_k * w_dir_m + flash_add, 0.26, 1.45)
		if dn_on:
			var yaw_deg: float = lerpf(-40.0, 85.0, (time_of_day / 24.0))
			var pitch_deg: float = lerpf(-38.0, -68.0, sun_phase * 0.5 + 0.5)
			game.dir_light.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)


func _update_particles(delta: float) -> void:
	if _mm == null or _mm_node == null or _p_count <= 0 or not _mm_node.visible:
		return
	var focus: Vector3 = Vector3.ZERO
	if game.player != null:
		focus = game.player.position
	elif game.camera != null:
		focus = game.camera.position
	var span: float = 19.0
	for i in _p_count:
		var p: Vector3 = _p_pos[i] + _p_vel[i] * delta
		if _cur_particle_kind == "cosmic":
			if p.y > 13.0:
				p = Vector3(focus.x + randf_range(-span, span), 0.2, focus.z + randf_range(-span, span))
		else:
			if p.y < 0.05 or absf(p.x - focus.x) > span + 3.0 or absf(p.z - focus.z) > span + 3.0:
				p = Vector3(focus.x + randf_range(-span, span), randf_range(9.5, 14.5), focus.z + randf_range(-span, span))
		_p_pos[i] = p
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))


func _update_weather_hazards(delta: float) -> void:
	if game.state != "playing" or game.player == null or game.player.dead:
		return
	if not bool(Settings.data.get("weather_enabled", true)):
		return
	if game.duel_arena_mode or game.modal_open():
		return
	# Never spawn hazards inside Sanctuary safe town (Room 0)
	if game.dungeon != null and game.dungeon.rooms.size() > 0:
		var town_c: Vector3 = game.dungeon.room_center_3d(game.dungeon.start_room)
		if game.player.position.distance_to(town_c) < 16.0:
			return
	var wd: Dictionary = get_weather_def()
	var haz: String = String(wd.get("hazard", ""))
	if haz == "":
		return
	_hazard_cd -= delta
	if _hazard_cd > 0.0:
		return
	_hazard_cd = randf_range(11.0, 18.0)
	# Spawn a clearly telegraphed environmental hazard near (not directly unavoidable on) the player
	var ang: float = randf() * TAU
	var dist: float = randf_range(3.2, 7.5)
	var pos: Vector3 = game.player.position + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
	if game.dungeon != null and not game.dungeon.can_stand(pos, 0.6):
		return
	var dmg: float = (8.0 + float(game.area_level) * 2.2) * float(Data.get_difficulty(game.story_difficulty)["dmg"])
	var col: Color = wd.get("col", Color(1.0, 0.45, 0.18))
	game.spawn_hazard(pos, 2.6, 1.45, dmg, col)
