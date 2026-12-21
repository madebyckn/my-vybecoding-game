extends Node
## The overlay can fade out on started and back in on midpoint.
## Duration covers both halves, excluding the actual scene load.

signal transition_started(target_path: String, fade_duration: float)
signal transition_midpoint(target_path: String)
signal transition_finished(target_path: String)
signal transition_failed(target_path: String, error: Error)

var is_transitioning: bool = false
var current_scene_path: String:
	get:
		var scene: Node = get_tree().current_scene
		return scene.scene_file_path if scene != null else ""


func change_scene(target_path: String, fade_duration: float = 0.6) -> void:
	await _transition(target_path, fade_duration, false, false)


func request_reality_shift(target_path: String, is_surreal: bool, fade_duration: float = 0.8) -> void:
	await _transition(target_path, fade_duration, true, is_surreal)


func _transition(path: String, duration: float, shift: bool, surreal: bool) -> void:
	if is_transitioning:
		return
	if not ResourceLoader.exists(path, "PackedScene"):
		transition_failed.emit(path, ERR_FILE_NOT_FOUND)
		return

	is_transitioning = true
	var previous: GameState.RealityState = GameState.reality_state
	var seconds: float = maxf(0.0, duration) if is_finite(duration) else 0.0
	if shift:
		GameState.reality_state = GameState.RealityState.TRANSITIONING
		EventBus.reality_shift_requested.emit(surreal, seconds)
	transition_started.emit(path, seconds)
	if seconds > 0.0:
		await get_tree().create_timer(seconds * 0.5, true, false, true).timeout

	var error: Error = get_tree().change_scene_to_file(path)
	if error != OK:
		if shift:
			GameState.reality_state = previous
		is_transitioning = false
		transition_failed.emit(path, error)
		return

	await get_tree().scene_changed
	if shift:
		GameState.reality_state = (
			GameState.RealityState.SURREAL_SESSION if surreal else GameState.RealityState.APARTMENT
		)
	transition_midpoint.emit(path)
	if seconds > 0.0:
		await get_tree().create_timer(seconds * 0.5, true, false, true).timeout
	is_transitioning = false
	transition_finished.emit(path)
