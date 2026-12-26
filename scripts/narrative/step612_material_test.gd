extends Node
## Check imported resources before the runtime fallback can mask importer regressions.
const MODEL := preload("res://assets/models/elena.glb")
const PARTS := {
	"Atelier": "Dress", "Train": "Dress", "Coiffure": "Hair",
	"ElenaPortrait": "Skin", "GlovesOff": "Skin", "IrisAndDrops": "Eye",
}
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func verify(model: Node, phase: String) -> void:
	for key: String in PARTS:
		var part := model.find_child(key, true, false) as MeshInstance3D
		var label := phase + " " + key
		if not part or not part.mesh:
			check(false, label + " missing mesh")
			continue
		var found := false
		for i in part.mesh.get_surface_count():
			var mat := part.get_active_material(i) as BaseMaterial3D
			if not mat or mat.resource_name != PARTS[key]:
				continue
			found = true
			check(mat.vertex_color_use_as_albedo and not mat.vertex_color_is_srgb, label + " linear COLOR_0")
			check(mat.albedo_color == Color.WHITE and not mat.albedo_texture, label + " albedo multiplier")
			if mat.resource_name == "Dress":
				check(mat.normal_enabled and mat.normal_texture != null and mat.normal_texture.get_width() > 1, label + " normal")
				check(mat.roughness_texture != null and mat.roughness_texture.get_width() > 1, label + " roughness")
			var arrays := part.mesh.surface_get_arrays(i)
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			check(colors.size() == arrays[Mesh.ARRAY_VERTEX].size(), label + " color count")
			var pigment := false
			for c in colors:
				match PARTS[key]:
					"Dress": pigment = c.g > c.r and c.g > c.b and c.g < .3
					"Hair": pigment = c.r > c.g and c.r < .25
					"Skin": pigment = c.r > c.g and c.r > .25 and c.r < .9
					"Eye": pigment = c.g > c.r and c.b > c.r
				if pigment:
					break
			check(pigment, label + " missing pigment")
		check(found, label + " missing " + PARTS[key])

func _ready() -> void:
	var model := MODEL.instantiate()
	verify(model, "import")
	# Simulate 4.7.2 on a private surface, leaving the packed asset intact.
	var face := model.find_child("ElenaPortrait", true, false) as MeshInstance3D
	if face and face.get_active_material(0) is BaseMaterial3D:
		var broken := face.get_active_material(0).duplicate() as BaseMaterial3D
		broken.resource_name = "Skin"
		broken.vertex_color_use_as_albedo = false
		face.set_surface_override_material(0, broken)
		preload("res://scripts/narrative/ElenaMaterials.gd").apply(model)
		verify(model, "recovery")
	model.free()
	var actor := preload("res://scenes/characters/elena.tscn").instantiate()
	add_child(actor)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		for key: String in PARTS:
			var part := actor.find_child(key, true, false) as MeshInstance3D
			if not part:
				check(false, key + " missing in game")
				continue
			var found := false
			for i in part.mesh.get_surface_count():
				var display := part.get_active_material(i) as ShaderMaterial
				if not display or display.resource_name != PARTS[key]:
					continue
				found = true
				check(display.shader == preload("res://shaders/elena_compat.gdshader"), key + " display shader")
				if PARTS[key] == "Dress":
					check(display.get_shader_parameter("weave") != null and display.get_shader_parameter("grain") != null, key + " display maps")
			check(found, key + " missing display material")
	else:
		verify(actor, "runtime")
	actor.free()
	print("STEP 6.1.2 ", "PASS" if failures == 0 else "FAIL", " failures ", failures)
	get_tree().quit(failures)
