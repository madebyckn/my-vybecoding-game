extends RefCounted

const TICK = preload("res://assets/audio/flat/tick.ogg")
const SWING = preload("res://assets/audio/flat/swing.ogg")
const SHUT = preload("res://assets/audio/flat/shut.ogg")


static func source(at: Node3D, clip: AudioStream, level: float, reach: float = 8.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = clip
	player.bus = &"SFX"
	player.volume_db = level
	player.max_db = level + 2.0
	player.max_distance = reach
	player.unit_size = 1.6
	at.add_child(player)
	return player


static func play(at: Node3D, clip: AudioStream, level: float, pitch: float = 1.0) -> void:
	var player := source(at, clip, level)
	player.pitch_scale = pitch * randf_range(.97, 1.03)
	player.finished.connect(player.queue_free)
	player.play()


static func ambience(home: Node3D) -> void:
	var room := AudioStreamPlayer.new()
	room.name = "Evening"
	room.stream = preload("res://assets/audio/flat/evening.ogg")
	room.bus = &"Ambience"
	room.volume_db = -19.0
	home.add_child(room)
	room.play()
	for child in home.get_children():
		if child is MeshInstance3D and child.name.begins_with("Rain"):
			var rain := source(child, preload("res://assets/audio/flat/pane.ogg"), -11.0, 6.0)
			rain.bus = &"Ambience"
			rain.play(randf_range(0.0, rain.stream.get_length()))
