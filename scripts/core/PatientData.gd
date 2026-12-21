class_name PatientData
extends Resource

@export var id: String
@export var display_name: String
@export_range(1, 5) var act_number: int = 1
@export var phobia_theme: String
@export_multiline var surreal_metaphor: String
@export_file("*.dialogue") var dialogue_resource_path: String
@export var clue_ids: Array[String] = []
@export var voice_tag: String
@export_range(0.0, 3600.0, 1.0, "or_greater") var time_limit_seconds: float
@export var base_suspicion_gain: float
@export_range(0.0, 1.0) var blood_amount_on_finish: float
