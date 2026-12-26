@tool
extends EditorScenePostImport

func _post_import(scene: Node) -> Object:
	preload("res://scripts/narrative/ElenaMaterials.gd").apply(scene)
	return scene
