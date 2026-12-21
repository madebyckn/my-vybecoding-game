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
