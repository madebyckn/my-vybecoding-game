class_name GameConfig
extends Resource

## Inclusive upper bounds. Keep these in descending order.
@export_group("Sanity")
@export_range(0.0, 100.0) var uneasy_threshold: float = 75.0
@export_range(0.0, 100.0) var fracturing_threshold: float = 50.0
@export_range(0.0, 100.0) var breakdown_threshold: float = 25.0

## Visual targets only. No shader globals are changed here.
@export_group("Fog")
@export var lucid_fog_color: Color = Color("9da7ad")
@export var breakdown_fog_color: Color = Color("351f28")
@export_range(0.0, 1.0, 0.001) var lucid_fog_density: float = 0.012
@export_range(0.0, 1.0, 0.001) var breakdown_fog_density: float = 0.08

## Step 2 starting values in metres, seconds and radians per mouse pixel.
@export_group("Movement and interaction")
@export var walk_speed: float = 2.4
@export var sprint_speed: float = 4.2
@export var mouse_sensitivity: float = 0.002
@export var interaction_distance: float = 2.0

## First sanity value below each boundary enters the next apartment stage.
@export_group("Reality")
@export var reality_boundaries: Array[float] = [100.0, 80.0, 60.0, 40.0, 20.0]
@export_range(0.0, 1.0) var reality_strength: float = 1.0
@export_range(0.1, 10.0) var reality_transition_seconds: float = 2.8


func stage_for(value: float) -> int:
	var result: int = 0
	for boundary: float in reality_boundaries:
		if value < boundary:
			result += 1
	return mini(5, result)
