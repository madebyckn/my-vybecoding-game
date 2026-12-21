class_name ClueData
extends Resource

@export var id: String
@export var title: String
@export_multiline var surface_description: String
## Revealed while holding Focus.
@export_multiline var true_description: String
@export var patient_id: String
@export var sanity_delta: float
@export var suspicion_delta: float
@export var is_secret_evidence: bool
