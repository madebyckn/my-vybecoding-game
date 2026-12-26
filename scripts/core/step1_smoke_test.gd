extends Node
## Run this scene directly with F6. No save files are written.

const BINDINGS: Dictionary = {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"sprint": [KEY_SHIFT],
	"interact": [KEY_E, -MOUSE_BUTTON_LEFT],
	"focus": [-MOUSE_BUTTON_RIGHT],
	"flashlight": [KEY_F],
	"dialogue_advance": [KEY_SPACE, KEY_ENTER, -MOUSE_BUTTON_LEFT],
	"pause": [KEY_ESCAPE],
}

var _failures: int = 0
var _events: Array[String] = []
var _clues: Array[String] = []


func _ready() -> void:
	for setting: Dictionary in ProjectSettings.get_property_list():
		var key: String = setting.name
		if key.begins_with("autoload/"):
			var singleton: String = key.trim_prefix("autoload/")
			_check(has_node("/root/" + singleton), "Autoload " + singleton)

	var buses: Array[String] = []
	for index: int in range(AudioServer.bus_count):
		buses.append(AudioServer.get_bus_name(index))
	_check(buses == ["Master", "Ambience", "SFX", "Voices", "Music", "Mental", "Mentor", "DreamPiano", "DreamAir"],
			"Audio " + ", ".join(buses))
	for action: String in BINDINGS:
		_check(_matches_bindings(action), "Input " + action)

	var config: GameConfig = load("res://resources/config/default_game_config.tres") as GameConfig
	_check(config != null, "Default GameConfig")
	if config != null:
		_verify_state(config)
	print("STEP 1 PASS" if _failures == 0 else "STEP 1 FAIL (%d)" % _failures)


func _matches_bindings(action: String) -> bool:
	if not InputMap.has_action(action):
		return false
	var actual: Array[int] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			actual.append(event.physical_keycode)
		elif event is InputEventMouseButton:
			actual.append(-event.button_index)
	return actual == BINDINGS[action]


func _verify_state(config: GameConfig) -> void:
	GameState.reset_new_game()
	GameState.add_sanity(30.0)
	_check(GameState.sanity == 100.0 and GameState.get_sanity_tier() == 0, "Lucid / upper clamp")
	GameState.sanity = config.uneasy_threshold
	_check(GameState.get_sanity_tier() == 1, "Uneasy")
	GameState.sanity = config.fracturing_threshold
	_check(GameState.get_sanity_tier() == 2, "Fracturing")
	GameState.sanity = config.breakdown_threshold
	_check(GameState.get_sanity_tier() == 3, "Breakdown")
	GameState.add_sanity(-200.0)
	_check(GameState.get_sanity_ratio() == 0.0, "Lower clamp")
	GameState.add_suspicion(120.0)
	GameState.set_blood_amount(2.0)
	_check(GameState.suspicion == 100.0 and GameState.blood_amount == 1.0, "Suspicion and blood")

	EventBus.clue_discovered.connect(_on_event)
	GameState.clue_added.connect(_on_clue)
	var first: bool = GameState.discover_clue("probe")
	var duplicate: bool = GameState.discover_clue("probe")
	EventBus.clue_discovered.disconnect(_on_event)
	GameState.clue_added.disconnect(_on_clue)
	_check(first and not duplicate and GameState.has_clue("probe"), "Clue deduplication")
	_check(_events == ["probe"] and _clues == ["probe"], "EventBus and local clue delivery")
	GameState.set_flag("probe")
	var enabled: bool = GameState.get_flag("probe")
	GameState.set_flag("probe", false)
	_check(enabled and not GameState.get_flag("probe"), "Flag toggle")
	GameState.reset_new_game()


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL " + label)
	else:
		print("OK ", label)


func _on_event(clue_id: String) -> void:
	_events.append(clue_id)


func _on_clue(clue_id: String) -> void:
	_clues.append(clue_id)
