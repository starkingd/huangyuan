extends Node

const LEGACY := {
	"warehouse": "res://music/warehouse.wav",
	"expedition": "res://music/expedition.wav",
	"lord": "res://music/lord.wav"
}
const INK := "res://music/ink/%s.ogg"
const MAPS := ["moss", "dune", "frost"]
const FADE_SECONDS := 1.25
const RETIRE_SECONDS := 0.12
const COMBAT_HOLD := 3.0
const FLIGHT_HOLD := 0.8
const FINAL_SECONDS := 30.0
const LEASH := 235.0

# Keep the old score inspection API without preloading three unused WAVs.
var SCORE: Dictionary:
	get:
		var score := {}
		for cue in LEGACY:
			var key:String = {"warehouse":"home","expedition":"moss","lord":"lord"}[cue]
			score[cue] = load(INK % key if OS.has_feature("bili_toy") else LEGACY[cue])
		return score

# The HUD uses current for boss targeting even when flight overrides the music.
var current := "warehouse"
var track := "home"
var voices := {}
var gains := {}
var _playlist: Array[String] = []
var _next_home := 0
var _paths := {}
var _keys := {}
var _map := -1
var _combat_left := 0.0
var _flight_left := 0.0
var _last_position := 0.0
var _lead := ""
var _tail := ""

func _ready() -> void:
	for song in ["home", "study"]:
		if _available(INK % song):
			_playlist.append(song)
			_paths[song] = INK % song
	if _playlist.is_empty():
		_playlist.append("home")
		_paths.home = _fallback("home")
	track = _playlist[0]
	for song in MAPS + ["siege", "lord", "flight"]:
		var path := INK % song
		_paths[song] = path if _available(path) else _fallback(song)
	# Reserve the original three voice names. Missing songs sharing a WAV
	# share one playback too, so a change of intent need not restart the music.
	_register("warehouse", _paths[track])
	_register("expedition", _paths.moss)
	_register("lord", _paths.lord)

func _available(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)

func _fallback(song: String) -> String:
	if OS.has_feature("bili_toy"):
		for backup in ["moss","study","home"]:
			if backup != song and _available(INK % backup):
				return INK % backup
	if song in ["home", "study"]:
		return LEGACY.warehouse
	return LEGACY.lord if song == "lord" else LEGACY.expedition

func _register(key: String, path: String) -> void:
	var voice := AudioStreamPlayer.new()
	voice.bus = &"Score"
	voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	voice.volume_db = -80.0
	add_child(voice)
	voices[key] = voice
	gains[key] = 0.0
	_keys[path] = key

func _load_stream(path: String) -> AudioStream:
	if path.ends_with(".wav"):
		return load(path)
	# Imported resources (including PCKs) and loose tracks before editor import.
	var stream: AudioStreamOggVorbis
	if ResourceLoader.exists(path):
		stream = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	else:
		stream = AudioStreamOggVorbis.load_from_file(path)
	if stream != null:
		stream.loop = true
	return stream

func update_music(delta: float, state: String, position_on_map: Vector2, enemies: Array, enabled: bool,
		active_map := 0, remaining := INF, extraction := 0.0) -> void:
	var paused := state in ["pause", "abandon"]
	if state == "play":
		_field(delta, position_on_map, enemies, active_map, remaining, extraction)
	elif not paused:
		if current != "warehouse" or (enabled and _playlist.size() > 1 and _near_end()):
			_map = -1
			track = _playlist[_next_home]
		current = "warehouse"
	var level := (0.32 if paused else 1.0) if enabled else 0.0
	_mix(delta, level)

func _field(delta: float, player: Vector2, enemies: Array, active_map: int, remaining: float, extraction: float) -> void:
	if active_map < 0 or active_map >= MAPS.size():
		active_map = 0
	if active_map != _map:
		_map = active_map
		_combat_left = 0.0
		_flight_left = 0.0
		current = "expedition"
	var boss_radius := 195.0 if current == "lord" else 145.0
	var near_radius := 138.0 if _combat_left > 0.0 else 105.0
	_combat_left = maxf(0.0, _combat_left - delta)
	current = "expedition"
	for enemy in enemies:
		if enemy.hp <= 0:
			continue
		var boss: bool = enemy.get("boss", false)
		var radius := boss_radius if boss else near_radius
		if player.distance_squared_to(enemy.p) >= radius * radius:
			continue
		if player.distance_squared_to(enemy.get("home", enemy.p)) >= LEASH * LEASH:
			continue
		if boss:
			current = "lord"
		else:
			_combat_left = COMBAT_HOLD
	# Briefly bridge interrupted gate channels without masking a new raid.
	_flight_left = FLIGHT_HOLD if extraction > 0.0 or remaining <= FINAL_SECONDS else maxf(0.0, _flight_left - delta)
	if _flight_left > 0.0:
		track = "flight"
	elif current == "lord":
		track = "lord"
	elif _combat_left > 0.0:
		track = "siege"
	else:
		track = MAPS[_map]

func _near_end() -> bool:
	if _lead == "" or _keys.get(_paths[track]) != _lead:
		return false
	var voice: AudioStreamPlayer = voices[_lead]
	if not voice.playing:
		return false
	# Some streams report zero loops even after wrapping during a long frame.
	var position := voice.get_playback_position()
	var wrapped := position + 0.05 < _last_position
	_last_position = position
	var length := voice.stream.get_length()
	return wrapped or (length > 0.0 and position >= length - minf(FADE_SECONDS, length * 0.5))

func _mix(delta: float, level: float) -> void:
	var step := delta / FADE_SECONDS
	if level > 0.0 and not _start(_paths[track], delta):
		return
	_tail = _fade(_tail, 0.0, step)
	_lead = _fade(_lead, level, step)
	if _lead == "" and _tail != "":
		_lead = _tail
		_tail = ""

func _start(path: String, delta: float) -> bool:
	if not _keys.has(path):
		_register(track, path)
	var key: String = _keys[path]
	if key == _lead and voices[key].playing:
		return true
	# Reverse an existing fade in place. A third request briefly retires
	# the quieter side before we start another decoder.
	if _tail != "" and key != _tail and key != _lead:
		if gains[_tail] > gains[_lead]:
			var swap := _lead
			_lead = _tail
			_tail = swap
		var transfer := minf(gains[_tail], delta / RETIRE_SECONDS)
		_tail = _fade(_tail, 0.0, transfer)
		_fade(_lead, 1.0, transfer)
		if _tail != "":
			return false
	var voice: AudioStreamPlayer = voices[key]
	if not voice.playing:
		var stream := _load_stream(path)
		if stream == null:
			var fallback := _fallback(track)
			_paths[track] = fallback
			if not _keys.has(fallback):
				_keys[fallback] = key
			return false
		voice.stream = stream
		voice.play()
	if key != _lead:
		_tail = _lead
		_lead = key
	# Short warehouse visits should hear both songs too. Only advance on play.
	if current == "warehouse":
		_next_home = (_playlist.find(track) + 1) % _playlist.size()
	_last_position = 0.0
	return true

func _fade(key: String, target: float, step: float) -> String:
	if key == "" or (target > 0.0 and gains[key] == target):
		return key
	var voice: AudioStreamPlayer = voices[key]
	var gain := move_toward(float(gains[key]), target, step)
	gains[key] = gain
	voice.volume_db = linear_to_db(maxf(gain * 0.48, 0.0001))
	if gain == 0.0 and target == 0.0:
		voice.stop()
		voice.stream = null
		return ""
	return key
