@tool
extends RefCounted
## Only these GLB surfaces store the pigment in linear COLOR_0.
## The other surfaces use their authored base factor (gold, lace, etc.).
const PAINT := {
	"Atelier": "Dress", "Train": "Dress", "Coiffure": "Hair",
	"ElenaPortrait": "Skin", "GlovesOff": "Skin", "IrisAndDrops": "Eye",
}

static func apply(model: Node) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var pigment: String = PAINT.get(String(part.name), "")
		if pigment.is_empty():
			continue
		for surface in part.mesh.get_surface_count():
			var mat := part.get_active_material(surface) as BaseMaterial3D
			if not mat or mat.resource_name != pigment:
				continue
			if not (part.mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR):
				push_error("Elena: missing COLOR_0 on %s" % part.name)
				continue
			# 4.7.2 imports the array but leaves the material flag off.
			# White is the neutral multiplier. Never replace the fabric maps.
			if not mat.vertex_color_use_as_albedo or mat.vertex_color_is_srgb or mat.albedo_color != Color.WHITE:
				mat = mat.duplicate() as BaseMaterial3D
				mat.resource_name = pigment
				mat.vertex_color_use_as_albedo = true
				mat.vertex_color_is_srgb = false
				mat.albedo_color = Color.WHITE
				part.set_surface_override_material(surface, mat)

			# Never bake the importing machine's renderer into the packed scene.
			if model.is_inside_tree() and RenderingServer.get_current_rendering_method() == "gl_compatibility":
				var display := ShaderMaterial.new()
				display.shader = preload("res://shaders/elena_compat.gdshader")
				display.resource_name = pigment
				display.set_shader_parameter("finish", mat.roughness)
				display.set_shader_parameter("velvet", pigment == "Dress")
				if pigment == "Dress":
					display.set_shader_parameter("weave", mat.normal_texture)
					display.set_shader_parameter("grain", mat.roughness_texture)
				part.set_surface_override_material(surface, display)
