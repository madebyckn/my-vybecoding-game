class_name Door3D
extends Interactable3D
## The body origin is the hinge, so the collision and handle follow the leaf.

const FlatAudio = preload("res://scripts/core/flat_audio.gd")

@export var is_locked: bool = false
@export var locked_message: String = "ACT_LOCKED"
@export var open_angle_deg: float = 95.0
@export var open_duration: float = 0.65
@export var paired_leaf: Door3D
@export var starts_open: bool = false

var _closed_y: float
var _open: bool
var _moving: bool = false
var _idle_prompt: String
var _feedback: Tween


func _ready() -> void:
	_closed_y = rotation.y
	_idle_prompt = prompt_text
	_open = starts_open
	if _open:
		rotation.y += deg_to_rad(open_angle_deg)
	_update_prompt()


func interact(interactor: Node) -> void:
	if not can_interact or _moving:
		return
	super.interact(interactor)
	if is_locked:
		FlatAudio.play(self, preload("res://assets/audio/flat/lock.ogg"), -7.0)
		if _feedback != null:
			_feedback.kill()
		prompt_text = locked_message
		prompt_changed.emit(prompt_text)
		_feedback = create_tween()
		_feedback.tween_interval(2.5)
		_feedback.tween_callback(_update_prompt)
		return
	FlatAudio.play(self, FlatAudio.SWING if _open else preload("res://assets/audio/flat/open.ogg"), -10.0, .65 / maxf(.1, open_duration))
	_swing(not _open, true)
	if paired_leaf != null:
		paired_leaf._swing(_open)


func _swing(open: bool, primary: bool = false) -> void:
	_moving = true
	_open = open
	var angle: float = _closed_y + (deg_to_rad(open_angle_deg) if open else 0.0)
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", angle, open_duration)
	if primary and not open:
		tween.tween_callback(FlatAudio.play.bind(self, FlatAudio.SHUT, -5.0))
	tween.tween_callback(_finish)


func _finish() -> void:
	_moving = false
	_update_prompt()


func _update_prompt() -> void:
	prompt_text = _idle_prompt if is_locked else ("ACT_CLOSE" if _open else "ACT_OPEN")
	prompt_changed.emit(prompt_text)
