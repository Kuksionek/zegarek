## Dźwięki: kilka odtwarzaczy na efekty i pętla wiatru.
class_name Sfx
extends Node

const NAMES := ["roll", "place", "hit", "big", "block", "hurt", "heal", "coin", "tick", "click", "win", "lose", "bark"]

var enabled := true
var _streams := {}
var _players: Array = []
var _next := 0
var _wind: AudioStreamPlayer


func _ready() -> void:
	for name_ in NAMES:
		_streams[name_] = load("res://sfx/%s.wav" % name_)
	for i in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_wind = AudioStreamPlayer.new()
	_wind.stream = load("res://sfx/wind.wav")
	_wind.volume_db = -14.0
	_wind.finished.connect(_wind.play)
	add_child(_wind)
	set_enabled(enabled)


func set_enabled(value: bool) -> void:
	enabled = value
	if _wind == null:
		return
	if enabled and not _wind.playing:
		_wind.play()
	elif not enabled:
		_wind.stop()


func play(name_: String) -> void:
	if not enabled or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[name_]
	player.pitch_scale = randf_range(0.93, 1.07)
	player.play()
