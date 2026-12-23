extends Node3D
## Keep the original rendering path available to the earlier test rooms.
var _overlay: CanvasLayer
var _was_visible: bool
var _aa: Viewport.MSAA


func _enter_tree() -> void:
	_aa = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_overlay = get_node_or_null("/root/PsxVisualsGd4AutoLoad") as CanvasLayer
	if _overlay:
		_was_visible = _overlay.visible
		_overlay.hide()


func _ready() -> void:
	var torch: SpotLight3D = $Player/Head/Camera3D/Flashlight
	torch.light_energy = 1.35


func _exit_tree() -> void:
	get_viewport().msaa_3d = _aa
	if is_instance_valid(_overlay):
		_overlay.visible = _was_visible
