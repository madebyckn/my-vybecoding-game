extends Node
var dream := {"motes":80., "detail":100., "volumes":true, "atmosphere":true,
	"stillness":false, "less_dust":false, "less_flash":false}
## Run state survives scene changes. Only endless progression survives a restart.

enum GameMode { STORY, ENDLESS }
enum RealityState { APARTMENT, SURREAL_SESSION, TRANSITIONING }

signal motion_changed(reduced: bool)
signal sanity_changed(new_value: float, old_value: float)
signal suspicion_changed(new_value: float, old_value: float)
signal blood_amount_changed(new_value: float)
signal clue_added(clue_id: String)
signal flag_changed(key: String, value: Variant)
signal reality_state_changed(new_state: RealityState)
signal patient_changed(patient_id: String, act: int)

const META_PATH: String = "user://save_meta.cfg"
const CONFIG: GameConfig = preload("res://resources/config/default_game_config.tres")

var mode: GameMode = GameMode.STORY
var reality_state: RealityState = RealityState.APARTMENT:
	set(value):
		if reality_state != value:
			reality_state = value
			reality_state_changed.emit(value)

## Prologue, five story patients, then finale.
var current_act: int = 0:
	set(value):
		var next: int = clampi(value, 0, 6)
		if current_act != next:
			current_act = next
			patient_changed.emit(current_patient_id, current_act)
var current_patient_id: String = "":
	set(value):
		if current_patient_id != value:
			current_patient_id = value
			patient_changed.emit(value, current_act)

var sanity: float = 100.0:
	set(value):
		var next: float = clampf(value, 0.0, 100.0)
		if not is_nan(next) and next != sanity:
			var old: float = sanity
			sanity = next
			apartment_stage = CONFIG.stage_for(next)
			sanity_changed.emit(next, old)

var suspicion: float = 0.0:
	set(value):
		var next: float = clampf(value, 0.0, 100.0)
		if not is_nan(next) and next != suspicion:
			var old: float = suspicion
			suspicion = next
			suspicion_changed.emit(next, old)

var blood_amount: float = 0.0:
	set(value):
		var next: float = clampf(value, 0.0, 1.0)
		if not is_nan(next) and next != blood_amount:
			blood_amount = next
			blood_amount_changed.emit(next)

var auto_flicker: bool = true
var reduce_distortion: bool = false:
	set(value):
		reduce_distortion = value
		motion_changed.emit(value)
var completed_patients: int = 0:
	set(value):
		completed_patients = clampi(value, 0, 5)
var reality_changes: Array[String] = []
var apartment_stage: int = 0:
	set(value):
		var next: int = clampi(value, 0, 5)
		if apartment_stage != next:
			apartment_stage = next
			EventBus.apartment_state_changed.emit(next)

var clues_found: Array[String] = []
var flags: Dictionary[String, Variant] = {}
var endless_unlocked: bool = false
var endless_streak: int = 0:
	set(value):
		endless_streak = maxi(0, value)
		endless_best_streak = maxi(endless_best_streak, endless_streak)
var endless_best_streak: int = 0:
	set(value):
		endless_best_streak = maxi(endless_streak, value)
var is_in_cutscene: bool = false
var is_in_dialogue: bool = false
var is_player_input_locked: bool = false


var art := preload("res://scripts/core/ArtDirection.gd").new()

func _ready() -> void:
	add_child(art)
	load_meta()


func reset_new_game(start_mode: GameMode = GameMode.STORY) -> void:
	mode = start_mode
	completed_patients = 0
	reality_changes.clear()
	clues_found.clear()
	flags.clear()
	endless_streak = 0
	is_in_cutscene = false
	is_in_dialogue = false
	is_player_input_locked = false
	current_patient_id = ""
	current_act = 0
	reality_state = RealityState.APARTMENT
	apartment_stage = 0
	sanity = 100.0
	suspicion = 0.0
	blood_amount = 0.0


func add_sanity(delta: float) -> void:
	sanity += delta


func add_suspicion(delta: float) -> void:
	suspicion += delta


func set_blood_amount(value: float) -> void:
	blood_amount = value


func discover_clue(clue_id: String) -> bool:
	if clue_id.strip_edges().is_empty() or has_clue(clue_id):
		return false
	clues_found.append(clue_id)
	clue_added.emit(clue_id)
	EventBus.clue_discovered.emit(clue_id)
	return true


func has_clue(clue_id: String) -> bool:
	return clue_id in clues_found


func set_flag(key: String, value: Variant = true) -> void:
	if flags.has(key) and is_same(flags[key], value):
		return
	flags[key] = value
	flag_changed.emit(key, value)


func get_flag(key: String, default_value: Variant = false) -> Variant:
	return flags.get(key, default_value)


func get_sanity_ratio() -> float:
	return sanity / 100.0


func get_sanity_tier() -> int:
	if sanity <= CONFIG.breakdown_threshold:
		return 3
	if sanity <= CONFIG.fracturing_threshold:
		return 2
	if sanity <= CONFIG.uneasy_threshold:
		return 1
	return 0


## Call after unlocking endless mode or recording a new best.
func save_meta() -> void:
	var data: ConfigFile = ConfigFile.new()
	data.set_value("endless", "unlocked", endless_unlocked)
	data.set_value("endless", "best_streak", endless_best_streak)
	var error: Error = data.save(META_PATH)
	if error != OK:
		push_error("Cannot save progression: " + error_string(error))


func load_meta() -> void:
	var data: ConfigFile = ConfigFile.new()
	var error: Error = data.load(META_PATH)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_warning("Cannot load progression: " + error_string(error))
		return
	var unlocked: Variant = data.get_value("endless", "unlocked", false)
	var best: Variant = data.get_value("endless", "best_streak", 0)
	endless_unlocked = unlocked is bool and unlocked
	endless_best_streak = best if best is int else 0

# Local debug convenience only. Never serialized.
var debug_pin:String:
	get:
		if debug_pin.is_empty():
			debug_pin="%06d" % (Crypto.new().generate_random_bytes(4).decode_u32(0)%1000000)
		return debug_pin
