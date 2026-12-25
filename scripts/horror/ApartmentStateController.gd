class_name ApartmentStateController
extends RefCounted

var architecture: DreamArchitecture
var city: DreamCity
var scale_all: float = 1.
var architecture_gain: float = 1.
var exterior_gain: float = 1.
var camera_gain: float = 1.
var forced: Dictionary[String, bool] = {}
var extra_vision := Vector3.ZERO
var home: Node3D
var player: FirstPersonPlayer
var camera: Camera3D
var original: Environment
var env: Environment
var screen: ColorRect
var lens := ShaderMaterial.new()
var wear: Array[DeteriorationMaterial] = []
var surfaces: Dictionary[GeometryInstance3D, int] = {}
var prints: Dictionary[MeshInstance3D, ShaderMaterial] = {}
var original_prints: Dictionary[MeshInstance3D, Material] = {}
var windows: Array[ShaderMaterial] = []
var silhouettes: Dictionary[MeshInstance3D, Transform3D] = {}
var strength: float
var peripheral: float
var stain: float
var photo: float
var low_motion: bool
var last_level: float
var last_amounts: Vector4
var last_enabled: bool

func _init(apartment: Node3D) -> void:
	home = apartment
	player = home.get_node("Player")
	camera = player.get_node("Head/Camera3D")
	original = home.get_node("Twilight").environment
	env = original.duplicate() as Environment
	var layer := CanvasLayer.new()
	layer.layer = 4
	home.add_child(layer)
	screen = ColorRect.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	lens.shader = preload("res://shaders/perception.gdshader")
	screen.material = lens
	screen.hide()
	for kind: int in 6:
		wear.append(DeteriorationMaterial.new(kind))
	for child: Node in home.get_children():
		if child.name.begins_with("Partition") and child.position.y > 1.0:
			if child.position.z < 1.3 or child.position.x < -6.0:
				surfaces[child as GeometryInstance3D] = DeteriorationMaterial.Surface.WALL
		elif child.name.begins_with("Rain"):
			var glass := child as MeshInstance3D
			var mat := glass.get_active_material(0).duplicate() as ShaderMaterial
			glass.material_override = mat
			windows.append(mat)
		elif child.name.begins_with("FramedPainting"):
			_register_print(child.get_node("Detail1"))
	for path: String in ["Detail1279", "Detail1283", "Detail1286"]:
		_register_print(home.get_node(path))
	for path: String in ["Slab3", "Slab5", "Slab9"]:
		surfaces[home.get_node(path) as GeometryInstance3D] = DeteriorationMaterial.Surface.FLOOR
	for path: String in ["Rug850/Detail1", "Rug859/Detail1"]:
		surfaces[home.get_node(path) as GeometryInstance3D] = DeteriorationMaterial.Surface.CARPET
	for path: String in ["Armchair849", "Armchair848", "Couch854"]:
		for child: Node in home.get_node(path).get_children():
			if child is MeshInstance3D:
				if child.name.begins_with("Velvet") or child.name.ends_with("12"):
					surfaces[child as GeometryInstance3D] = DeteriorationMaterial.Surface.CLOTH
				silhouettes[child as MeshInstance3D] = child.transform
	for path: String in ["Study/Leaf", "Pantry/Leaf", "Bathroom/Leaf"]:
		for child: Node in home.get_node(path).get_children():
			if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.y > 0.4:
				surfaces[child as GeometryInstance3D] = DeteriorationMaterial.Surface.DOOR
	for path: String in ["Basin1083", "Basin1088"]:
		surfaces[home.get_node(path) as GeometryInstance3D] = DeteriorationMaterial.Surface.BATH


	architecture = DreamArchitecture.new(home)
	architecture.floor_skin.material_overlay=wear[DeteriorationMaterial.Surface.FLOOR]
	city = DreamCity.new(home,windows)


func _register_print(mesh: MeshInstance3D) -> void:
	var art := ShaderMaterial.new()
	art.shader = preload("res://shaders/unreliable_print.gdshader")
	art.set_shader_parameter("original", (mesh.get_active_material(0) as StandardMaterial3D).albedo_texture)
	original_prints[mesh] = mesh.material_override
	prints[mesh] = art


func apply(level: float, amounts: Vector4) -> void:
	last_level = level
	last_amounts = amounts
	level *= scale_all
	amounts *= scale_all
	var enabled: bool = level > 0. or amounts != Vector4.ZERO or stain > 0. or not forced.is_empty()
	if enabled != last_enabled:
		home.get_node("Twilight").environment = env if enabled else original
		for mesh: GeometryInstance3D in surfaces:
			mesh.material_overlay = wear[surfaces[mesh]] if enabled else null
		last_enabled = enabled
	for material: DeteriorationMaterial in wear:
		material.apply(level, amounts, stain)
	var loss: float = level / 5.0
	var growth := smoothstep(2.,5.,level) * architecture_gain * .78
	architecture.apply(growth,low_motion)
	city.apply(loss*exterior_gain,env,original,low_motion)
	var cold: float = smoothstep(1.0, 5.0, level)
	strength = amounts.w
	screen.visible = enabled
	lens.set_shader_parameter("loss", loss)
	env.ambient_light_energy = original.ambient_light_energy * (1.0 - cold * 0.56)
	env.ambient_light_color = original.ambient_light_color.lerp(Color("526594"), cold * 0.72)
	env.fog_density = original.fog_density + cold * 0.009 + smoothstep(3.,5.,level)*0.01
	env.volumetric_fog_density = original.volumetric_fog_density + cold * 0.002
	env.fog_light_energy = original.fog_light_energy * (1. - .32*cold)
	env.adjustment_contrast = original.adjustment_contrast + cold * 0.062
	env.adjustment_saturation = original.adjustment_saturation - cold * 0.09
	for glass: ShaderMaterial in windows:
		glass.set_shader_parameter("downpour", smoothstep(1.0, 4.0, level)*exterior_gain)
	for mirror: String in ["EntryMirror", "BedroomMirror", "BathMirror"]:
		home.get_node(mirror).material_override.set_shader_parameter("uncertainty", 0. if low_motion else smoothstep(3.,5.,level))
	for mesh: MeshInstance3D in prints:
		if (forced.has("blank") and mesh.get_parent().name==&"FramedPainting861") or (forced.has("bleach") and mesh.name==&"Detail1283"): continue
		var is_photo: bool = mesh.get_parent() == home
		var warp: float = maxf(photo if mesh.name == &"Detail1286" else 0., smoothstep(2. if is_photo else 1., 5., level))
		prints[mesh].set_shader_parameter("warp", warp)
		mesh.material_override = prints[mesh] if warp > 0. else original_prints[mesh]
	# Event-only overlays must work even without a stage profile.
	for mesh: MeshInstance3D in silhouettes:
		mesh.transform = silhouettes[mesh].scaled(Vector3(1.,1.+.22*growth,1.))
	if not enabled:
		player.perception_fov = 0.


func refresh() -> void:
	apply(last_level, last_amounts)


func perceive(time: float, delta: float) -> void:
	architecture.tick(delta,camera.global_position)
	city.tick(delta)
	if not screen.visible:
		return
	var pos: Vector3 = camera.global_position
	var corridor: float = (1. - smoothstep(.72,1.27,absf(pos.z))) * smoothstep(.6,.96,absf(camera.global_basis.z.x))
	if absf(pos.x) > 7.4:
		corridor = 0.
	var motion: float = 0. if low_motion else strength*camera_gain
	player.perception_fov = motion * (.17*sin(time*.54) + corridor*1.48)
	lens.set_shader_parameter("distortion_intensity", motion)
	lens.set_shader_parameter("extra", Vector3.ZERO if low_motion else extra_vision*camera_gain)
	lens.set_shader_parameter("architecture", 0. if low_motion else architecture.weight*camera_gain)
	lens.set_shader_parameter("corridor", corridor)
	lens.set_shader_parameter("peripheral", 0. if low_motion else peripheral*camera_gain)
