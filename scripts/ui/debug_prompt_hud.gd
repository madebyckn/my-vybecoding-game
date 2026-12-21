extends CanvasLayer

@export var player: FirstPersonPlayer

@onready var _dot: Panel = $Dot
@onready var _prompt: Label = $Prompt
@onready var _bar: ProgressBar = $Progress
@onready var _status: Label = $Status
@onready var _notice: Label = $Notice
@onready var _timer: Timer = $NoticeTimer

var _target: Interactable3D


func _ready() -> void:
	EventBus.interactable_focused.connect(_show_prompt)
	EventBus.interactable_unfocused.connect(_clear_prompt)
	EventBus.clue_discovered.connect(_show_clue)
	player.target_changed.connect(_bind_target)
	player.flashlight_changed.connect(_refresh.unbind(1))
	GameState.sanity_changed.connect(_refresh.unbind(2))
	_timer.timeout.connect(_notice.hide)
	_refresh()


func _bind_target(target: Interactable3D) -> void:
	if is_instance_valid(_target):
		_target.focus_progress_changed.disconnect(_set_progress)
		_target.prompt_changed.disconnect(_show_prompt)
	_target = target
	if target != null:
		target.focus_progress_changed.connect(_set_progress)
		target.prompt_changed.connect(_show_prompt)


func _show_prompt(text: String) -> void:
	_prompt.text = text
	_dot.scale = Vector2.ONE * 1.6


func _clear_prompt() -> void:
	_prompt.text = ""
	_dot.scale = Vector2.ONE
	_set_progress(0.0)


func _set_progress(progress: float) -> void:
	_bar.visible = progress > 0.0
	_bar.value = progress


func _refresh() -> void:
	_status.text = "Flashlight: %s  |  Sanity: %.0f  |  Clues: %d" % [
		"ON" if player.flashlight.visible else "OFF", GameState.sanity, GameState.clues_found.size()
	]


func _show_clue(clue_id: String) -> void:
	_refresh()
	_notice.text = "Clue discovered: " + clue_id
	_notice.show()
	_timer.start()
