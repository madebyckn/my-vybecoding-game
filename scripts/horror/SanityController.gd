class_name SanityController
extends Node
## GameState owns the story. Only the interpolated presentation lives here.
signal stage_changed(stage: int)
signal sanity_changed(value: float, previous: float)
signal controls_changed
signal reset_debug_overrides

const Lighting=preload("res://scripts/horror/ApartmentLighting.gd")
var lights: Lighting
const CONFIG := GameState.CONFIG
const PROFILES: Array[Vector4] = [
	Vector4.ZERO, Vector4(0.,.055,0.,0.), Vector4(0.,.21,.31,.045),
	Vector4(.32,.38,.56,.25), Vector4(.71,.66,.81,.55), Vector4(.99,.95,1.,1.)
]
var state: ApartmentStateController
var manager: RealityEventManager
var gradual: bool = true
var amounts: Vector4
var transition: Tween
var _setting: bool
var time: float

func _ready() -> void:
	state = ApartmentStateController.new(get_parent())
	state.low_motion = GameState.reduce_distortion
	manager = RealityEventManager.new(state)
	lights=Lighting.new(state.home)
	GameState.sanity_changed.connect(_on_sanity)
	GameState.blood_amount_changed.connect(_on_blood)
	GameState.motion_changed.connect(_motion)
	_set_profile(GameState.apartment_stage,true)
	if OS.is_debug_build():
		var panel := RealityDebugPanel.new()
		panel.name = "RealityDebugPanel"
		add_child(panel)


func _motion(value: bool) -> void:
	state.low_motion = value
	state.refresh()


func _on_sanity(value: float, previous: float) -> void:
	sanity_changed.emit(value,previous)
	if CONFIG.stage_for(previous)!=GameState.apartment_stage:
		_set_profile(GameState.apartment_stage,not gradual)
		stage_changed.emit(GameState.apartment_stage)
	controls_changed.emit()


func _set_profile(stage: int, instant: bool) -> void:
	manager.reconcile(stage)
	state.architecture.follow_stage(stage,0. if instant else CONFIG.reality_transition_seconds)
	amounts = PROFILES[stage] * CONFIG.reality_strength
	_sync_blood()
	_present(stage,instant)


func _sync_blood() -> void:
	_setting = true
	GameState.blood_amount = amounts.x
	_setting = false


func _on_blood(value: float) -> void:
	if not _setting:
		set_amount(0,value)


func set_amount(index: int, value: float) -> void:
	amounts[index] = clampf(value,0.,1.)
	if index==0:
		_sync_blood()
	_present(GameState.apartment_stage,true)
	controls_changed.emit()


func _present(stage: int, instant: bool) -> void:
	if transition:
		transition.kill()
	if instant:
		state.apply(stage,amounts)
		return
	var origin: float = state.last_level
	var start: Vector4 = state.last_amounts
	var target: Vector4 = amounts
	transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var blend: Callable = func(t: float) -> void:
		state.apply(lerpf(origin,stage,t),start.lerp(target,t))
	transition.tween_method(blend,0.,1.,CONFIG.reality_transition_seconds)
	transition.tween_callback(state.apply.bind(float(stage),target))


func select_stage(stage: int) -> void:
	var level: int = clampi(stage,0,5)
	if level==GameState.apartment_stage:
		_set_profile(level,not gradual)
	GameState.sanity = 100. if level==0 else CONFIG.reality_boundaries[level-1]-1.
	controls_changed.emit()


func collapse() -> void:
	lights.restore()
	reset_debug_overrides.emit()
	manager.reconcile(0)
	state.scale_all = 1.
	state.architecture_gain = 1.
	state.exterior_gain = 1.
	state.camera_gain = 1.
	GameState.sanity = 0.
	_set_profile(5,true)
	for id: String in ["stairs","door","steps","glyph","pattern","spin","swing","rug","trace"]:
		manager.force_trigger_event(id)
	controls_changed.emit()


func restore() -> void:
	lights.restore()
	reset_debug_overrides.emit()
	state.scale_all = 1.
	state.architecture_gain = 1.
	state.exterior_gain = 1.
	state.camera_gain = 1.
	state.player.perception_fov = 0.
	state.camera.fov = state.player._base_fov
	manager.reconcile(0)
	GameState.reality_changes.clear()
	GameState.sanity = 100.
	_set_profile(0,true)
	controls_changed.emit()


func serialize() -> Dictionary:
	return {"sanity":GameState.sanity,"patients":GameState.completed_patients,
		"changes":GameState.reality_changes.duplicate(),"blood":amounts.x}


func deserialize(data: Dictionary) -> void:
	restore()
	GameState.completed_patients = int(data.get("patients",0))
	GameState.sanity = float(data.get("sanity",100.))
	set_amount(0,float(data.get("blood",amounts.x)))
	for event: RealityEvent in manager.events:
		if event.persistent and event.id in data.get("changes",[]):
			manager.replay(event)
	controls_changed.emit()


func _exit_tree() -> void:
	if manager:
		manager.detach()


func _process(delta: float) -> void:
	time += delta
	lights.release_energy()
	manager.tick(delta)
	var automatic:=manager.automatic and not GameState.is_player_input_locked and not GameState.is_in_cutscene and not GameState.is_in_dialogue
	lights.tick(delta,automatic and manager.frequency>0.,state.camera)
	state.perceive(time,delta)
