extends SceneTree

const Director = preload("res://music_director.gd")
const ORIGIN := Vector2.ZERO
var failures := 0
var checks := 0

# Exercise real players and their audio clocks even before the Oggs arrive.
class Bank:
	extends "res://music_director.gd"
	var missing := []
	var loads := []

	func _available(path: String) -> bool:
		return path.get_file().get_basename() not in missing

	func _load_stream(path: String) -> AudioStream:
		loads.append(path)
		var clip := AudioStreamWAV.new()
		clip.mix_rate = 8000
		clip.format = AudioStreamWAV.FORMAT_8_BITS
		var samples := PackedByteArray()
		samples.resize(8 * clip.mix_rate)
		clip.data = samples
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = samples.size()
		return clip

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr(message)

func bank(missing := []) -> Bank:
	var music := Bank.new()
	music.missing = missing
	root.add_child(music)
	return music

func playing(music: Node) -> int:
	var count := 0
	for voice in music.voices.values():
		if voice.playing:
			count += 1
	return count

func run() -> void:
	await warehouse()
	field()
	transitions()
	fallbacks()
	await installed()
	print("Ink music: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))

func warehouse() -> void:
	var music := bank()
	music.update_music(2, "roles", ORIGIN, [], false)
	check(music.loads.is_empty() and playing(music) == 0, "Muted startup loads nothing")
	music.update_music(2, "logistics", ORIGIN, [], true)
	check(music.loads == ["res://music/ink/home.ogg"] and music.voices.warehouse.bus == &"Score", "Home alone on Score")
	var home: AudioStreamPlayer = music.voices.warehouse
	home.seek(7.0)
	await create_timer(0.08).timeout
	music.update_music(0.2, "logistics", ORIGIN, [], true)
	check(music.track == "study" and playing(music) == 2 and music.loads.size() == 2, "Crossfade before forced loop")
	music.update_music(2, "logistics", ORIGIN, [], true)
	check(home.stream == null and playing(music) == 1, "Retire and release finished home")
	var study: AudioStreamPlayer = music.voices[music._lead]
	study.seek(5.0)
	await create_timer(0.08).timeout
	music.update_music(0.1, "logistics", ORIGIN, [], true)
	check(music.track == "study", "The second song keeps its own playback clock")
	study.seek(7.98)
	await create_timer(0.15).timeout
	music.update_music(0.2, "logistics", ORIGIN, [], true)
	check(music.track == "home" and home.playing and playing(music) == 2, "A skipped loop boundary still rotates back")
	music.update_music(2, "play", ORIGIN, [], true)
	music.update_music(2, "logistics", ORIGIN, [], false)
	music.update_music(2, "play", ORIGIN, [], true)
	music.update_music(2, "logistics", ORIGIN, [], true)
	check(music.track == "study" and study.playing, "Return visits rotate even after a short stay; muted visits do not skip a song")
	music.free()

func field() -> void:
	var music := bank()
	for i in 3:
		music.update_music(2, "play", ORIGIN, [], true, i)
		var name: String = ["moss", "dune", "frost"][i]
		check(music.track == name and music.loads.back() == "res://music/ink/%s.ogg" % name and playing(music) == 1, "Map: " + name)
	var foe := {"p": Vector2(120, 0), "hp": 5}
	var boss := {"boss": true, "p": ORIGIN, "home": ORIGIN, "hp": 20}
	music.update_music(2, "play", ORIGIN, [foe], true, 2)
	check(music.track == "frost", "A distant patrol does not start combat")
	foe.p.x = 80
	music.update_music(2, "play", ORIGIN, [foe], true, 2)
	check(music.track == "siege" and music.loads.back().ends_with("/siege.ogg"), "A close enemy starts combat")
	foe.p.x = 120
	music.update_music(5, "play", ORIGIN, [foe], true, 2)
	check(music.track == "siege", "Combat exit radius exceeds entry radius")
	foe.hp = 0
	music.update_music(1, "play", ORIGIN, [foe], true, 2)
	music.update_music(10, "abandon", ORIGIN, [], true)
	check(music.track == "siege" and is_equal_approx(music.gains[music._lead], 0.32), "Abandon ducks and freezes the combat hold")
	music.update_music(1, "play", ORIGIN, [], true, 2)
	check(music.track == "siege", "Brief disengagement keeps siege")
	music.update_music(2, "play", ORIGIN, [foe], true, 2)
	check(music.track == "frost", "Dead enemies cannot refresh combat")
	foe.hp = 5
	foe.p.x = 30
	music.update_music(2, "play", ORIGIN, [foe, boss], true, 2)
	check(music.current == "lord" and music.track == "lord" and music.voices.lord.playing, "Boss wins regardless of enemy order")
	boss.p.x = 160
	music.update_music(2, "play", ORIGIN, [boss, foe], true, 2, 30)
	check(music.current == "lord" and music.track == "flight" and music.loads.back().ends_with("/flight.ogg"), "Final countdown overrides music but keeps boss HUD")
	music.update_music(2, "pause", ORIGIN, [], true)
	check(music.track == "flight" and is_equal_approx(music.gains[music._lead], 0.32), "Pause keeps flight")
	music.update_music(2, "play", ORIGIN, [boss], true, 2, 90, 2.6)
	check(music.track == "flight", "Early extraction also overrides boss")
	music.update_music(0.3, "play", ORIGIN, [boss], true, 2, 90)
	check(music.track == "flight", "A brief channel interruption keeps flight")
	music.update_music(2, "play", ORIGIN, [boss], true, 2, 90)
	check(music.track == "lord", "Cancel restores boss inside exit radius")
	boss.home.x = 250
	music.update_music(4, "play", ORIGIN, [boss], true, 2)
	check(music.track == "frost", "Boss outside its leash cannot trigger combat")
	music.update_music(1, "play", ORIGIN, [foe], true, 2)
	music.update_music(2, "play", ORIGIN, [], true, 1)
	check(music.track == "dune", "No combat hold leaks across maps")
	music.update_music(2, "play", ORIGIN, [], true, 1, 1)
	music.update_music(2, "logistics", ORIGIN, [boss], true, 2, 1, 2)
	check(music.track == "home" and music.current == "warehouse", "Settlement ignores stale raid data")
	music.update_music(0.1, "play", ORIGIN, [], true, 1)
	check(music.track == "dune", "No flight hold leaks into a new raid on the same map")
	music.free()

func transitions() -> void:
	var music := bank()
	var boss := {"boss": true, "p": ORIGIN, "hp": 1}
	music.update_music(2, "play", ORIGIN, [], true)
	var original: AudioStreamPlayback = music.voices.expedition.get_stream_playback()
	music.update_music(0.25, "play", ORIGIN, [boss], true)
	check(playing(music) == 2 and is_equal_approx(music.gains.expedition, 0.8) and is_equal_approx(music.gains.lord, 0.2), "Linear crossfade")
	music.update_music(0.1, "play", ORIGIN, [], true)
	check(music.voices.expedition.get_stream_playback() == original and music.loads.size() == 2, "Reverse without restarting")
	music.update_music(0.02, "play", ORIGIN, [], false)
	music.update_music(0.2, "play", ORIGIN, [boss], false)
	music.update_music(0.01, "play", ORIGIN, [boss], true)
	check(music.current == "lord" and music.voices.lord.playing, "Re-enable during mute fade")
	music.update_music(2, "play", ORIGIN, [], true)
	music.update_music(0.625, "play", ORIGIN, [boss], true)
	var peak := 0
	var minimum := 1.0
	for frame in 90:
		music.update_music(0.02, "play", ORIGIN, [boss], true, 0, 15)
		peak = maxi(peak, playing(music))
		var total := 0.0
		for gain in music.gains.values():
			total += gain
		minimum = minf(minimum, total)
	check(peak <= 2 and playing(music) == 1 and music.track == "flight" and music.loads.back().ends_with("/flight.ogg"), "Third request stays bounded and converges")
	check(is_equal_approx(minimum, 1.0), "A third track does not punch a hole in a half-finished fade")
	music.update_music(2, "play", ORIGIN, [], false)
	check(playing(music) == 0 and music.voices.values().all(func(v): return v.stream == null), "Mute releases all streams")
	music.free()

func fallbacks() -> void:
	for absent in [["home"], ["study"], ["home", "study"]]:
		var music := bank(absent)
		music.update_music(2, "logistics", ORIGIN, [], true)
		var expected := "warehouse.wav" if absent.size() == 2 else ("study.ogg" if absent.has("home") else "home.ogg")
		check(music._playlist.size() == 1 and music.loads[0].get_file() == expected, "Solo fallback: " + expected)
		music.free()
	var music := bank(["dune", "siege", "flight", "lord"])
	music.update_music(2, "play", ORIGIN, [], true, 1)
	music.update_music(2, "play", ORIGIN, [{"p": ORIGIN, "hp": 1}], true, 1)
	music.update_music(2, "play", ORIGIN, [], true, 1, 20)
	check(music.loads == ["res://music/expedition.wav"], "Shared expedition fallback never restarts")
	music.update_music(2, "play", ORIGIN, [{"boss": true, "p": ORIGIN, "hp": 1}], true, 1)
	check(music.loads.back() == "res://music/lord.wav", "Missing lord uses legacy boss score")
	music.update_music(2, "play", ORIGIN, [], true, 2)
	check(music.loads.back() == "res://music/ink/frost.ogg", "One missing cue does not disable other Oggs")
	music.free()

func installed() -> void:
	var music := Director.new()
	root.add_child(music)
	var count := 0
	for path in music._paths.values():
		if not path.ends_with(".ogg"):
			continue
		var clip := music._load_stream(path)
		check(clip is AudioStreamOggVorbis and clip.loop and clip.get_length() > 0, "Loopable installed track: " + path)
		count += 1
	music.update_music(2, "logistics", ORIGIN, [], true)
	if music._playlist.size() == 2:
		var home: AudioStreamPlayer = music.voices.warehouse
		home.seek(home.stream.get_length() - 0.8)
		await create_timer(0.1).timeout
		music.update_music(0.2, "logistics", ORIGIN, [], true)
		check(music.track == "study" and playing(music) == 2, "Installed Oggs crossfade before the first loop")
	music.update_music(2, "play", ORIGIN, [], true)
	music.update_music(0.3, "play", ORIGIN, [{"boss": true, "p": ORIGIN, "hp": 1}], true)
	check(music.voices.expedition.playing and music.voices.lord.playing, "Installed streams support old five-argument calls")
	var retiring := []
	for voice in music.voices.values():
		if voice.playing:
			retiring.append(weakref(voice.get_stream_playback()))
	music.update_music(2, "play", ORIGIN, [], false)
	music.free()
	for frame in 30:
		if retiring.all(func(ref): return ref.get_ref() == null):
			break
		await create_timer(0.02, true, false, true).timeout
	print("Installed Oggs: ", count)
