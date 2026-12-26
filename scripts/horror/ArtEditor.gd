extends VBoxContainer

var art := GameState.art
var storage: String = GameState.art.PATH
var presets := OptionButton.new()
var knobs: Dictionary = {}
var numbers: Dictionary = {}
var toggles: Dictionary = {}
var message := Label.new()
var compare_button := Button.new()

func _ready() -> void:
	add_child(presets)
	for i in 5:
		presets.add_item("ART_PRESET_" + str(i))
	presets.add_item("ART_CUSTOM")
	presets.set_item_disabled(5,true)
	presets.item_selected.connect(_select)
	for key: String in art.RANGES:
		var row := HBoxContainer.new()
		add_child(row)
		var caption := "ART_" + key.to_upper()
		if key in art.EFFECTS:
			var toggle := CheckBox.new()
			row.add_child(toggle)
			toggle.text = caption
			toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			toggle.toggled.connect(_toggle.bind(key))
			toggles[key] = toggle
		else:
			var label := Label.new()
			row.add_child(label)
			label.text = caption
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var slider := HSlider.new()
		row.add_child(slider)
		var spec: Array = art.RANGES[key]
		slider.min_value = spec[0]
		slider.max_value = spec[1]
		slider.step = spec[2]
		slider.custom_minimum_size.x = 135
		knobs[key] = slider
		var number := Label.new()
		row.add_child(number)
		number.custom_minimum_size.x = 54
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		numbers[key] = number
		slider.value_changed.connect(_change.bind(key))
	var actions := HBoxContainer.new()
	add_child(actions)
	for action: String in ["RESET","SAVE","LOAD"]:
		var button := Button.new()
		button.text = "ART_" + action
		button.name = action
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
		button.pressed.connect(_action.bind(action))
	add_child(compare_button)
	compare_button.text = "ART_COMPARE"
	compare_button.button_down.connect(art.compare.bind(true))
	compare_button.button_up.connect(art.compare.bind(false))
	visibility_changed.connect(_release)
	add_child(message)
	_sync()

func _release() -> void:
	if not is_visible_in_tree():
		art.compare(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		art.compare(false)

func _select(index: int) -> void:
	art.choose(index)
	_sync()

func _action(action: String) -> void:
	match action:
		"RESET": _select(2)
		"SAVE": message.text = "ART_SAVED" if art.save_settings(storage) else "ART_ERROR"
		"LOAD":
			if art.load_settings(storage):
				_sync()
				message.text = "ART_LOADED"
			else:
				message.text = "ART_ERROR"

func _toggle(value: bool, key: String) -> void:
	art.enabled[key] = value
	_custom()

func _change(value: float, key: String) -> void:
	art.baseline[key] = value
	_number(key)
	_custom()

func _custom() -> void:
	art.preset = -1
	presets.select(5)
	message.text = ""
	art.refresh()

func _number(key: String) -> void:
	var v: float = art.baseline[key]
	numbers[key].text = "%d×%d" % [v,v] if key == "matrix_size" else String.num(v,3)

func _sync() -> void:
	message.text = ""
	presets.select(art.preset if art.preset >= 0 else 5)
	for key: String in knobs:
		knobs[key].set_value_no_signal(art.baseline[key])
		_number(key)
	for key: String in toggles:
		toggles[key].set_pressed_no_signal(art.enabled[key])
