class_name TestInteractableProp
extends Interactable3D

enum Mode { SWITCH, CLUE }

@export var mode: Mode = Mode.SWITCH
@export var light: OmniLight3D
@export var clue_id: String = ""


func _ready() -> void:
	interacted.connect(_on_interacted)
	focus_completed.connect(_on_focus_completed)
	if mode == Mode.SWITCH:
		_update_switch()
	elif GameState.has_clue(clue_id):
		_mark_found()


func _on_interacted(_interactor: Node) -> void:
	if mode == Mode.SWITCH:
		light.visible = not light.visible
		_update_switch()
	elif supports_focus:
		print("Inspect: faint markings. Hold RMB to reveal them.")
	else:
		_discover()


func _update_switch() -> void:
	prompt_text = "[E] Turn lamp off" if light.visible else "[E] Turn lamp on"
	prompt_changed.emit(get_display_prompt())


func _on_focus_completed(_interactor: Node) -> void:
	if mode == Mode.CLUE:
		_discover()


func _discover() -> void:
	if GameState.discover_clue(clue_id):
		print("Clue discovered: ", clue_id)
		_mark_found()
	elif GameState.has_clue(clue_id):
		print("Inspect: ", clue_id, " already recorded.")


func _mark_found() -> void:
	supports_focus = false
	prompt_text = "[E] Inspect  ·  Clue recorded"
	prompt_changed.emit(get_display_prompt())
