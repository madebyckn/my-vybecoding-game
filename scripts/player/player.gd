class_name FirstPersonPlayer
extends CharacterBody3D

signal footstep_triggered()
signal flashlight_changed(enabled: bool)
signal target_changed(target: Interactable3D)

@export var walk_speed: float = 2.4
@export var sprint_speed: float = 3.8
@export var acceleration: float = 10.0
@export var deceleration: float = 12.0
@export var mouse_sensitivity: float = 0.0022
@export var max_pitch_deg: float = 80.0
@export var head_bob_enabled: bool = true
@export var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var _base_fov: float = _camera.fov

var _current_target: Interactable3D
var perception_fov: float = 0.0
var _pending_interact: bool = false
var _step_distance: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	_ray.add_exception(self)
	if not _locked():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _locked() -> bool:
	return GameState.is_player_input_locked or GameState.is_in_cutscene or GameState.is_in_dialogue


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not _locked():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if _locked():
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		var limit: float = deg_to_rad(max_pitch_deg)
		_head.rotation.x = clampf(_head.rotation.x - event.screen_relative.y * mouse_sensitivity, -limit, limit)
	elif event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		flashlight_changed.emit(flashlight.visible)
	elif event.is_action_pressed("interact"):
		_pending_interact = true


func _physics_process(delta: float) -> void:
	var active: bool = not _locked() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var input: Vector2 = Vector2.ZERO
	if active:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = basis * Vector3(input.x, 0.0, input.y)
	var speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var rate: float = deceleration if input.is_zero_approx() else acceleration
	var planar: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * speed, rate * delta)
	velocity.x = planar.x
	velocity.z = planar.z
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()
	_update_steps(delta, active)
	_update_interaction(delta, active)


func _update_steps(delta: float, active: bool) -> void:
	# Actual travel prevents footsteps while pushing against a wall.
	var travel: Vector3 = get_position_delta()
	var distance: float = Vector2(travel.x, travel.z).length()
	var offset: Vector3 = Vector3.ZERO
	if active and is_on_floor() and distance > 0.05 * delta:
		_step_distance += distance
		_phase += distance * PI / 1.25
		if _step_distance >= 1.25:
			_step_distance -= 1.25
			footstep_triggered.emit()
		if head_bob_enabled:
			var strength: float = minf(distance / delta / walk_speed, 1.4)
			offset = Vector3(sin(_phase) * 0.012, sin(2.0 * _phase) * 0.018, 0.0) * strength
	else:
		_step_distance = 0.0
	_camera.position = _camera.position.lerp(offset, 1.0 - exp(-14.0 * delta))


func _find_target() -> Interactable3D:
	# Include scenery so solid walls occlude targets.
	_ray.force_raycast_update()
	var hit: Node = _ray.get_collider() as Node
	if hit == null:
		return null
	var target: Interactable3D = hit as Interactable3D
	if hit is CharacterBody3D:
		target=hit.get_node_or_null("Consultation") as Interactable3D
	if target == null:
		target = hit.get_parent() as Interactable3D
	return target if target != null and target.can_interact else null


func _update_interaction(delta: float, active: bool) -> void:
	var target: Interactable3D = _find_target() if active else null
	if target != _current_target:
		if is_instance_valid(_current_target):
			_current_target.on_unfocused()
		_current_target = target
		target_changed.emit(target)
		if target != null:
			target.on_focused()
	var focusing: bool = target != null and target.supports_focus and Input.is_action_pressed("focus")
	if target != null:
		target.set_focus_held(focusing, delta, self)
		if _pending_interact:
			target.interact(self)
	_pending_interact = false
	var goal: float = _base_fov - 5.0 if focusing else _base_fov
	_camera.fov = lerpf(_camera.fov, goal + perception_fov, 1.0 - exp(-9.0 * delta))
