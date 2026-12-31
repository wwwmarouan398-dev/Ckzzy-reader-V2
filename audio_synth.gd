extends Node
class_name AudioSynth

var wind_player: AudioStreamPlayer
var flip_player: AudioStreamPlayer

func setup() -> void:
	wind_player = AudioStreamPlayer.new()
	wind_player.volume_db = -18.0
	add_child(wind_player)
	flip_player = AudioStreamPlayer.new()
	flip_player.volume_db = -10.0
	add_child(flip_player)

func play_flip() -> void:
	if flip_player and flip_player.stream:
		flip_player.play()
