class_name DeteriorationMaterial
extends ShaderMaterial
## Shared within one apartment and surface family, never written to a base asset.
enum Surface { WALL, FLOOR, CARPET, CLOTH, DOOR, BATH }

func _init(kind: int = 0) -> void:
	shader = preload("res://shaders/deterioration.gdshader")
	set_shader_parameter("masks", preload("res://assets/textures/atelier/patina.png"))
	set_shader_parameter("surface", kind)


func apply(level: float, amounts: Vector4, stain: float) -> void:
	set_shader_parameter("blood_amount", amounts.x)
	set_shader_parameter("dirt_amount", amounts.y)
	set_shader_parameter("crack_amount", amounts.z)
	set_shader_parameter("distortion_intensity", amounts.w)
	set_shader_parameter("moisture_amount", amounts.y * 0.87)
	set_shader_parameter("discoloration", level * 0.16)
	set_shader_parameter("wallpaper_damage", smoothstep(2.0, 5.0, level))
	set_shader_parameter("memory", maxf(stain, smoothstep(1.0, 4.0, level) * 0.68))
