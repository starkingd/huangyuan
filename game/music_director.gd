extends Node

const SCORE := {
	"warehouse": preload("res://music/warehouse.wav"),
	"expedition": preload("res://music/expedition.wav"),
	"lord": preload("res://music/lord.wav")
}
const FADE_SECONDS := 1.25
var current := "warehouse"
var voices := {}
var gains := {}

func _ready() -> void:
	for cue in SCORE:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Score"
		voice.stream = SCORE[cue]
		voice.volume_db = -80.0
		add_child(voice)
		voices[cue] = voice
		gains[cue] = 0.0

func update_music(delta: float, state: String, position_on_map: Vector2, enemies: Array, enabled: bool) -> void:
	var paused := state in ["pause", "abandon"]
	if state == "play":
		var radius := 195.0 if current == "lord" else 145.0
		current = "expedition"
		for enemy in enemies:
			if enemy.get("boss", false) and enemy.hp > 0 and position_on_map.distance_to(enemy.p) < radius and position_on_map.distance_to(enemy.home) < 235.0:
				current = "lord"
				break
	elif not paused:
		current = "warehouse"
	for cue in voices:
		var voice: AudioStreamPlayer = voices[cue]
		var target := (0.32 if paused else 1.0) if enabled and cue == current else 0.0
		var gain := move_toward(float(gains[cue]), target, delta / FADE_SECONDS)
		if target > 0.0 and not voice.playing:
			voice.play()
		voice.volume_db = linear_to_db(maxf(gain * 0.48, 0.0001))
		if gain == 0.0 and target == 0.0 and voice.playing:
			voice.stop()
		gains[cue] = gain
