class_name HouseholdControl
extends Interactable3D

const FlatAudio = preload("res://scripts/core/flat_audio.gd")
var _water: AudioStreamPlayer3D

enum Kind { LIGHT, TAP, DRAWER, CUPBOARD }

@export var kind: Kind
@export var active: bool = false
@export var lamp_path: NodePath
@export var shade_path: NodePath
@export var travel: float = 0.28
var _rest: Vector3
var _tween: Tween
var _lamp: Light3D
var _shade: StandardMaterial3D
var _energy: float
var _lit: Color
var _emission: float
var switch_revision: int = 0


func _ready() -> void:
	_rest = position
	if kind == Kind.TAP:
		_water = FlatAudio.source(self, preload("res://assets/audio/flat/water.ogg"), -12.0, 6.0)
		if active:
			_water.play()
	if kind == Kind.LIGHT:
		_lamp = get_node(lamp_path) as Light3D
		_energy = _lamp.light_energy
		if not shade_path.is_empty():
			var mesh: MeshInstance3D = get_node(shade_path) as MeshInstance3D
			_shade = mesh.get_active_material(0).duplicate() as StandardMaterial3D
			mesh.material_override = _shade
			_lit = _shade.albedo_color
			_emission = _shade.emission_energy_multiplier
	_update_text()


func _update_text() -> void:
	match kind:
		Kind.LIGHT: prompt_text = "POWER_OFF" if active else "POWER_ON"
		Kind.TAP: prompt_text = "TAP_OFF" if active else "TAP_ON"
		Kind.DRAWER: prompt_text = "DRAWER_CLOSE" if active else "DRAWER_OPEN"
		Kind.CUPBOARD: prompt_text = "ACT_CLOSE" if active else "ACT_OPEN"
	prompt_changed.emit(prompt_text)


func interact(interactor: Node) -> void:
	if not can_interact or (_tween != null and _tween.is_running()):
		return
	super.interact(interactor)
	if kind==Kind.LIGHT:
		switch_revision+=1
	set_active(not active)


## Environmental changes never emit player interaction signals.
func set_active(value: bool, immediate: bool = false) -> void:
	if _tween and _tween.is_running():
		_tween.kill()
	if kind == Kind.TAP and active != value:
		if value:
			_water.play()
		else:
			_water.stop()
	var audible := not immediate and active != value
	if audible:
		match kind:
			Kind.LIGHT, Kind.TAP:
				FlatAudio.play(self, preload("res://assets/audio/flat/switch.ogg"), -9.0, 1.1 if value else .88)
			Kind.DRAWER:
				var slide := preload("res://assets/audio/flat/drawer.ogg") if value else preload("res://assets/audio/flat/drawer_back.ogg")
				FlatAudio.play(self, slide, -13.)
			Kind.CUPBOARD:
				var hinge := preload("res://assets/audio/flat/cabinet_open.ogg") if value else preload("res://assets/audio/flat/cabinet_swing.ogg")
				FlatAudio.play(self, hinge, -11. if value else -16.)
	active = value
	_update_text()
	_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	match kind:
		Kind.LIGHT:
			_tween.tween_property(_lamp, "light_energy", _energy if active else 0.0, 0.18)
			if _shade:
				_tween.tween_property(_shade, "emission_energy_multiplier", _emission if active else 0.0, 0.18)
				_tween.tween_property(_shade, "albedo_color", _lit if active else _lit.darkened(0.55), 0.18)
		Kind.TAP:
			_tween.tween_property($Stream, "scale:x", 1.0 if active else 0.001, 0.2)
			_tween.tween_property($Stream, "scale:z", 1.0 if active else 0.001, 0.2)
			_tween.tween_property($Valve, "rotation:y", 1.57 if active else 0.0, 0.22)
		Kind.DRAWER:
			_tween.tween_property(self, "position", _rest + Vector3.BACK * travel if active else _rest, 0.46)
		Kind.CUPBOARD:
			_tween.tween_property(self, "rotation:y", deg_to_rad(travel) if active else 0.0, 0.53)
			if audible and not active:
				_tween.chain().tween_callback(FlatAudio.play.bind(self, preload("res://assets/audio/flat/cabinet_shut.ogg"), -12.))
	if immediate:
		_tween.custom_step(1.0)
