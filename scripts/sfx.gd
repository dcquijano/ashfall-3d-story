class_name Sfx
extends Node
## Fully procedural sound effects and ambient drone (no audio assets needed).

const RATE: int = 22050
var sounds: Dictionary = {}
var players: Array = []
var idx: int = 0
var ambient: AudioStreamPlayer
var weather_amb: AudioStreamPlayer
var _cur_weather_sfx: String = ""
var muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		players.append(p)
	ambient = AudioStreamPlayer.new()
	ambient.stream = sounds["ambient"]
	ambient.volume_db = -16.0
	add_child(ambient)
	ambient.play()
	weather_amb = AudioStreamPlayer.new()
	weather_amb.bus = &"Master"
	weather_amb.volume_db = -20.0
	add_child(weather_amb)


func set_weather_ambient(kind: String) -> void:
	if kind == _cur_weather_sfx:
		return
	_cur_weather_sfx = kind
	if weather_amb == null:
		return
	var key: String = "w_" + kind
	if kind == "" or not sounds.has(key):
		weather_amb.stop()
		return
	weather_amb.stream = sounds[key]
	if not muted:
		weather_amb.play()


func play(sound: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if muted or not sounds.has(sound):
		return
	var p: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	p.stream = sounds[sound]
	p.volume_db = vol_db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.play()


func toggle_mute() -> void:
	muted = not muted
	ambient.stream_paused = muted
	if weather_amb != null:
		weather_amb.stream_paused = muted


static func _to_stream(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


static func _tone(f0: float, f1: float, dur: float, vol: float, wave: int = 0, decay: float = 4.0) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in n:
		var t: float = float(i) / n
		ph += lerpf(f0, f1, t) / RATE
		var s: float = 0.0
		if wave == 0:
			s = sin(TAU * ph)
		elif wave == 1:
			s = 1.0 if fposmod(ph, 1.0) < 0.5 else -1.0
		else:
			s = fposmod(ph, 1.0) * 2.0 - 1.0
		out[i] = s * vol * exp(-decay * t) * minf(1.0, float(i) / 60.0)
	return out


static func _noise(dur: float, vol: float, decay: float, lp: float = 1.0) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y: float = 0.0
	for i in n:
		var t: float = float(i) / n
		y += (randf_range(-1.0, 1.0) - y) * lp
		out[i] = y * vol * exp(-decay * t) * minf(1.0, float(i) / 40.0)
	return out


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n: int = maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var s: float = 0.0
		if i < a.size():
			s += a[i]
		if i < b.size():
			s += b[i]
		out[i] = s
	return out


static func _cat(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate()
	out.append_array(b)
	return out


func _build() -> void:
	sounds["swing"] = _to_stream(_mix(_noise(0.18, 0.35, 5.0, 0.22), _tone(300, 120, 0.15, 0.12, 2, 6.0)))
	sounds["hit"] = _to_stream(_mix(_noise(0.12, 0.6, 9.0, 0.5), _tone(190, 60, 0.12, 0.5, 0, 6.0)))
	sounds["crit"] = _to_stream(_mix(_mix(_noise(0.16, 0.7, 7.0, 0.6), _tone(200, 50, 0.16, 0.6, 0, 5.0)), _tone(1000, 300, 0.12, 0.2, 2, 6.0)))
	sounds["shoot"] = _to_stream(_mix(_tone(750, 260, 0.14, 0.22, 2, 5.0), _noise(0.1, 0.18, 8.0, 0.4)))
	sounds["fire"] = _to_stream(_mix(_noise(0.4, 0.4, 3.5, 0.14), _tone(140, 60, 0.35, 0.35, 0, 3.0)))
	sounds["boom"] = _to_stream(_mix(_noise(0.65, 0.9, 3.0, 0.08), _tone(80, 28, 0.6, 0.8, 0, 3.0)))
	sounds["nova"] = _to_stream(_mix(_noise(0.45, 0.4, 4.0, 0.12), _tone(500, 90, 0.4, 0.3, 0, 4.0)))
	sounds["teleport"] = _to_stream(_mix(_tone(200, 1300, 0.22, 0.28, 0, 3.0), _noise(0.2, 0.2, 5.0, 0.5)))
	sounds["dodge"] = _to_stream(_noise(0.16, 0.35, 7.0, 0.3))
	sounds["hurt"] = _to_stream(_mix(_tone(220, 70, 0.22, 0.4, 2, 4.0), _noise(0.15, 0.3, 8.0, 0.4)))
	sounds["die"] = _to_stream(_mix(_noise(0.3, 0.45, 4.0, 0.2), _tone(160, 40, 0.3, 0.35, 0, 4.0)))
	sounds["pickup"] = _to_stream(_cat(_tone(700, 900, 0.07, 0.25, 0, 3.0), _tone(1000, 1300, 0.09, 0.25, 0, 4.0)))
	sounds["coin"] = _to_stream(_cat(_tone(1400, 1400, 0.05, 0.2, 1, 5.0), _tone(1900, 1900, 0.09, 0.2, 1, 5.0)))
	sounds["potion"] = _to_stream(_mix(_tone(280, 620, 0.35, 0.35, 0, 2.0), _noise(0.3, 0.15, 3.0, 0.3)))
	sounds["levelup"] = _to_stream(_cat(_cat(_tone(440, 440, 0.12, 0.3, 0, 3.0), _tone(554, 554, 0.12, 0.3, 0, 3.0)), _cat(_tone(659, 659, 0.12, 0.3, 0, 3.0), _tone(880, 880, 0.5, 0.3, 0, 2.5))))
	sounds["legendary"] = _to_stream(_mix(_mix(_tone(440, 440, 1.1, 0.25, 0, 2.5), _tone(660, 660, 1.1, 0.2, 0, 2.5)), _mix(_tone(880, 880, 1.1, 0.18, 0, 2.5), _tone(1320, 1320, 1.1, 0.12, 0, 2.5))))
	sounds["buff"] = _to_stream(_mix(_tone(200, 500, 0.4, 0.3, 2, 2.5), _tone(300, 750, 0.4, 0.2, 0, 2.5)))
	sounds["roar"] = _to_stream(_mix(_tone(95, 45, 1.1, 0.5, 2, 1.8), _noise(1.0, 0.35, 2.0, 0.1)))
	sounds["click"] = _to_stream(_tone(520, 520, 0.04, 0.2, 1, 5.0))
	sounds["telegraph"] = _to_stream(_tone(160, 240, 0.3, 0.2, 2, 2.0))
	sounds["portal"] = _to_stream(_mix(_tone(100, 600, 0.9, 0.3, 0, 1.5), _noise(0.9, 0.2, 2.0, 0.2)))
	# seamless ambient drone: frequencies that fit a whole number of cycles in the loop length
	var dur: float = 6.0
	var n: int = int(dur * RATE)
	var amb := PackedFloat32Array()
	amb.resize(n)
	for i in n:
		var t: float = float(i) / RATE
		var s: float = sin(TAU * 54.0 * t) * 0.5 + sin(TAU * 81.0 * t + sin(TAU * t / dur) * 2.0) * 0.35 + sin(TAU * 108.0 * t) * 0.2
		var lfo: float = 0.6 + 0.4 * sin(TAU * t / dur * 2.0)
		amb[i] = s * lfo * 0.35
	sounds["ambient"] = _to_stream(amb, true)
	# Procedural weather ambience loops (rain, wind/blizzard, ash/cosmic storm)
	var wdur: float = 4.0
	var wn: int = int(wdur * RATE)
	var rain_a := PackedFloat32Array(); rain_a.resize(wn)
	var wind_a := PackedFloat32Array(); wind_a.resize(wn)
	var ash_a := PackedFloat32Array(); ash_a.resize(wn)
	var yr: float = 0.0
	var yw: float = 0.0
	var ya: float = 0.0
	for i in wn:
		var t: float = float(i) / RATE
		var rnd: float = randf_range(-1.0, 1.0)
		yr += (rnd - yr) * 0.24
		rain_a[i] = yr * 0.28 * (0.85 + 0.15 * sin(TAU * t / wdur))
		yw += (rnd - yw) * 0.055
		var howl: float = sin(TAU * (160.0 + 45.0 * sin(TAU * t / wdur)) * t) * 0.08
		wind_a[i] = (yw * 0.42 + howl) * (0.7 + 0.3 * sin(TAU * t / wdur * 2.0))
		ya += (rnd - ya) * 0.09
		var rumble: float = sin(TAU * 48.0 * t) * 0.14
		ash_a[i] = (ya * 0.34 + rumble) * (0.75 + 0.25 * sin(TAU * t / wdur))
	sounds["w_rain"] = _to_stream(rain_a, true)
	sounds["w_wind"] = _to_stream(wind_a, true)
	sounds["w_ash_wind"] = _to_stream(ash_a, true)
