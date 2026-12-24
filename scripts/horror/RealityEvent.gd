class_name RealityEvent
extends Resource

@export var id: String
@export var minimum_stage: int
@export var target: NodePath
@export var duration: float
@export var probability: float
@export var cooldown: float
@export var persistent: bool
@export var require_hidden: bool


func _init(key: String = "", stage: int = 1, path: String = "", seconds: float = 0.,
		chance: float = .65, interval: float = 90., hidden: bool = true) -> void:
	id = key
	target = NodePath(path)
	minimum_stage = stage
	duration = seconds
	persistent = seconds == 0.
	probability = chance
	cooldown = interval
	require_hidden = hidden
