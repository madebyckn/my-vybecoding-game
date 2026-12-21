class_name Interactable3D
extends StaticBody3D

signal interacted(interactor: Node)
signal focused()
signal unfocused()
signal focus_progress_changed(progress: float)
signal focus_completed(interactor: Node)
signal prompt_changed(text: String)

@export var target_id: String = ""
@export var prompt_text: String = "[E] Interact"
@export var focus_prompt_text: String = ""
@export var can_interact: bool = true
@export var supports_focus: bool = false
@export var focus_hold_duration: float = 1.2

var _progress: float = 0.0


func get_display_prompt() -> String:
	if supports_focus and not focus_prompt_text.is_empty():
		return prompt_text + "    " + focus_prompt_text
	return prompt_text


func on_focused() -> void:
	focused.emit()
	EventBus.interactable_focused.emit(get_display_prompt())


func on_unfocused() -> void:
	set_focus_held(false, 0.0, null)
	unfocused.emit()
	EventBus.interactable_unfocused.emit()


func interact(interactor: Node) -> void:
	if can_interact:
		interacted.emit(interactor)
		EventBus.interaction_triggered.emit(target_id)


func set_focus_held(held: bool, delta: float, interactor: Node) -> void:
	var next: float = 0.0
	if held and supports_focus and can_interact:
		next = minf(1.0, _progress + delta / maxf(0.001, focus_hold_duration))
	if next == _progress:
		return
	_progress = next
	focus_progress_changed.emit(next)
	if next == 1.0:
		focus_completed.emit(interactor)
