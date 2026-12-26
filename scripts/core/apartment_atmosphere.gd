extends Node3D
## Keep the original rendering path available to the earlier test rooms.
const FlatAudio = preload("res://scripts/core/flat_audio.gd")
var _wall_tick: AudioStreamPlayer3D
var _overlay: CanvasLayer
var _was_visible: bool
var _clocks: Array[Node] = []
var _windows: Array[MeshInstance3D] = []
var freeze_clocks: bool = false
var clock_speed := 1.0
var _elapsed: float = 0.0
var _next_light: float = 3.0
var _occlusion: bool
var _aa: Viewport.MSAA


func _enter_tree() -> void:
	_occlusion = get_viewport().use_occlusion_culling
	get_viewport().use_occlusion_culling = true
	_aa = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_overlay = get_node_or_null("/root/PsxVisualsGd4AutoLoad") as CanvasLayer
	if _overlay:
		_was_visible = _overlay.visible
		_overlay.hide()


func _ready() -> void:
	var torch: SpotLight3D = $Player/Head/Camera3D/Flashlight
	torch.light_energy = 1.35
	FlatAudio.ambience(self)
	add_child(preload("res://scripts/core/house_audio.gd").new())
	_wall_tick = FlatAudio.source($Minute, FlatAudio.TICK, -12.0, 5.0)
	_prepare_evening()
	var sanity := SanityController.new()
	sanity.name = "SanityController"
	add_child(sanity)
	add_child(preload("res://scripts/narrative/OfficeStory.gd").new())


func _exit_tree() -> void:
	get_viewport().use_occlusion_culling = _occlusion
	get_viewport().msaa_3d = _aa
	if is_instance_valid(_overlay):
		_overlay.visible = _was_visible


func _prepare_evening() -> void:
	var voile := ShaderMaterial.new()
	voile.shader = preload("res://shaders/voile.gdshader")
	$windows31.material_override = voile
	_motion($Exterior/Branches11, 2, Color("241c1b"))
	_motion($interior25, 3, Color("ffbd65"), 3.1)
	_motion($interior33, 4, Color("eee0c3"))
	for child: Node in get_children():
		if child.has_method("set_evening"):
			_clocks.append(child)
		elif child.name.begins_with("Drape"):
			_motion(child as MeshInstance3D, 0, Color.WHITE)
		elif child.name.begins_with("Flame"):
			_motion(child as MeshInstance3D, 5, Color("ffb453"), 4.0)
	for child: Node in $Exterior.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			var pane := child.mesh as BoxMesh
			if absf(child.position.z) > 12.0 and pane.size.z <= 0.081 and pane.size.x > 0.7 and pane.size.y > 1.2:
				_windows.append(child)
	var silver := ShaderMaterial.new()
	silver.shader = preload("res://shaders/misted_mirror.gdshader")
	silver.set_shader_parameter("patina", preload("res://assets/textures/atelier/plaster.png"))
	for mirror: MeshInstance3D in [$EntryMirror, $BedroomMirror, $BathMirror]:
		mirror.material_override = silver
		mirror.layers = 4
		# Capture the room once, excluding mirrors and the outdoor layer.
		var probe := ReflectionProbe.new()
		probe.cull_mask = 1
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.box_projection = true
		probe.size = Vector3(3.4, 3.9, 3.6)
		probe.max_distance = 6.0
		probe.position = mirror.position + (Vector3.FORWARD if mirror == $BedroomMirror else Vector3.RIGHT) * 0.7
		add_child(probe)
	_process(0.0)


func _motion(mesh: MeshInstance3D, mode: int, tint: Color, strength: float = 0.0) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/house_motion.gdshader")
	material.set_shader_parameter("mode", mode)
	material.set_shader_parameter("phase", randf_range(0.0, 41.0))
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("cloth", preload("res://assets/textures/atelier/wine.png"))
	mesh.material_override = material


func _process(delta: float) -> void:
	var clock_delta := 0. if freeze_clocks else delta*clock_speed
	_elapsed += clock_delta
	# All four dials share a 19:48 start. Pendulums keep real seconds.
	var seconds: float = 71280.0 + _elapsed * 12.0
	if not freeze_clocks:
		if int(_elapsed) != int(_elapsed - clock_delta):
			_wall_tick.pitch_scale = 1.24 if int(_elapsed) % 2 else 1.12
			_wall_tick.play()
		$Minute.rotation.z = -TAU * fmod(seconds, 3600.0) / 3600.0
		$Hour.rotation.z = -TAU * fmod(seconds, 43200.0) / 43200.0
		for clock: Node in _clocks:
			clock.call("set_evening", seconds, _elapsed)
	if _elapsed >= _next_light and not _windows.is_empty():
		_next_light = _elapsed + randf_range(3.5, 11.0)
		var window: MeshInstance3D = _windows.pick_random()
		const DARK := preload("res://scenes/apartment/materials/16_171921.tres")
		const LIT := preload("res://scenes/apartment/materials/25_ffbd65.tres")
		if window.has_meta("claimed"):
			return
		window.material_override = DARK if window.get_active_material(0) == LIT else LIT
