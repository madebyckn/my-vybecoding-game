class_name MemoryData
extends Resource
## Definitions are shared. A save owns discovery, never the resource on disk.
@export var id: String
@export var clue: ClueData
@export var text_key: String
@export var dialogue: String
@export var audio: AudioStream
@export var tint: Color = Color("e8c995")
@export var required_flags: Array[String] = []
@export var desk_position: Vector3
@export var width: float
@export var angle: float

func available() -> bool:
	for key: String in required_flags:
		if not GameState.get_flag(key): return false
	return GameState.has_clue(clue.id)

func discovered() -> bool:
	return GameState.get_flag("memory/"+id) == true
