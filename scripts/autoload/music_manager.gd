extends Node

## Autoload music manager — plays and loops background music from assets/music/.

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = "Master"
	add_child(_player)

	# Load and loop background music
	var path := "res://assets/music/bgm.mp3"
	if FileAccess.file_exists(path):
		var stream := load(path) as AudioStream
		if stream:
			_player.stream = stream
			_player.play()
			_player.finished.connect(_on_finished)
		else:
			push_warning("MusicManager: failed to load — %s" % path)
	else:
		push_warning("MusicManager: file not found — %s" % path)


func _on_finished() -> void:
	_player.play()


func set_volume_db(db: float) -> void:
	if _player:
		_player.volume_db = db


func stop() -> void:
	if _player:
		_player.stop()


func play() -> void:
	if _player and _player.stream:
		_player.play()
