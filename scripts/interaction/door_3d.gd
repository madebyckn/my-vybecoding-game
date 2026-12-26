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

var visitor_action:Callable
var _motion:Tween
var _closed_y: float
var _open: bool
var _moving: bool = false
var _idle_prompt: String
var _feedback: Tween
var _lock_sound: AudioStreamPlayer3D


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
	if visitor_action.is_valid():
		visitor_action.call()
		return
	super.interact(interactor)
	if is_locked:
		if not is_instance_valid(_lock_sound):
			_lock_sound = FlatAudio.source(self, preload("res://assets/audio/flat/lock.ogg"), -6.)
			_lock_sound.position.y = 1.1
		if not _lock_sound.playing:
			_lock_sound.pitch_scale = randf_range(.96, 1.04)
			_lock_sound.play()
		if _feedback != null:
			_feedback.kill()
		prompt_text = locked_message
		prompt_changed.emit(prompt_text)
		_feedback = create_tween()
		_feedback.tween_interval(2.5)
		_feedback.tween_callback(_update_prompt)
		return
	var motion := FlatAudio.SWING if _open else preload("res://assets/audio/flat/open.ogg")
	FlatAudio.play(self, motion, -14. if _open else -7., .65 / maxf(.1, open_duration))
	_swing(not _open, true)
	if paired_leaf != null:
		paired_leaf._swing(_open)


func _swing(open: bool, primary: bool = false) -> void:
	_moving = true
	_open = open
	var angle: float = _closed_y + (deg_to_rad(open_angle_deg) if open else 0.0)
	if _motion: _motion.kill()
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_motion=tween
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", angle, open_duration)
	if primary and not open:
		tween.tween_callback(FlatAudio.play.bind(self, FlatAudio.SHUT, -7.0))
	tween.tween_callback(_finish)


func restore_pose(open:bool)->void:
	if _motion: _motion.kill()
	if _feedback: _feedback.kill()
	_open=open
	rotation.y=_closed_y+(deg_to_rad(open_angle_deg) if open else 0.)
	_finish()

func _finish() -> void:
	_moving = false
	_update_prompt()


func _update_prompt() -> void:
	prompt_text = _idle_prompt if is_locked else ("ACT_CLOSE" if _open else "ACT_OPEN")
	prompt_changed.emit(prompt_text)
