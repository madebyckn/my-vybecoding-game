class_name RealityDebugPanel
extends CanvasLayer
## Constructed only by debug builds. The apartment continues to animate while testing.
var logic: SanityController
var page: VBoxContainer
var sliders: Array[HSlider] = []
var values: Array[Label] = []
var stages: OptionButton
var patients: SpinBox
var choices: OptionButton
var status: Label
var reduced: CheckBox
var previous_mouse: Input.MouseMode
var previous_input: bool
var previous_physics: bool


func _ready() -> void:
	logic = get_parent()
	layer = 60
	hide()
	var panel := PanelContainer.new()
	add_child(panel)
	panel.position = Vector2(12,12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("15151bf5")
	style.set_border_width_all(1)
	style.border_color = Color("9c7c53")
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",style)
	var theme := Theme.new()
	theme.default_font = preload("res://assets/fonts/Serif.ttf")
	theme.default_font_size = 16
	panel.theme = theme
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	scroll.custom_minimum_size = Vector2(410, minf(625.,get_viewport().get_visible_rect().size.y-60.))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",5)
	scroll.add_child(page)
	var title := _label(page,"REALITY_TITLE")
	title.add_theme_font_size_override("font_size",23)
	title.modulate = Color("efd39f")
	_slider("SANITY",100.,func(v: float) -> void: GameState.sanity=v)
	stages = OptionButton.new()
	_row("STAGE").add_child(stages)
	for i: int in 6:
		stages.add_item("STAGE_"+str(i))
	stages.item_selected.connect(logic.select_stage)
	patients = SpinBox.new()
	patients.max_value = 5
	_row("PATIENTS").add_child(patients)
	patients.value_changed.connect(func(v: float) -> void: GameState.completed_patients=int(v))
	for key: String in ["BLOOD","DIRT","CRACKS","DISTORT"]:
		var index: int = sliders.size()-1
		_slider(key,1.,func(v: float) -> void: logic.set_amount(index,v))
	_check("GRADUAL",logic.gradual,func(v: bool) -> void: logic.gradual=v)
	_check("AUTO",logic.manager.automatic,func(v: bool) -> void: logic.manager.automatic=v)
	reduced = _check("REALITY_REDUCE",GameState.reduce_distortion,func(v: bool) -> void: GameState.reduce_distortion=v)
	choices = OptionButton.new()
	page.add_child(choices)
	for event: RealityEvent in logic.manager.events:
		choices.add_item("EVENT_"+event.id)
	_button("TRIGGER",func() -> void: _result(logic.manager.trigger(logic.manager.events[choices.selected],true)))
	_button("RANDOM",func() -> void: _result(logic.manager.random_event(true)))
	_button("CLEAR_TEMP",func() -> void:
		logic.manager.reset_temporary()
		status.text = "CLEARED")
	_button("RESTORE",func() -> void:
		logic.restore()
		status.text = "CLEARED")
	status = _label(page,"DEBUG_HINT")
	status.modulate = Color("dfc59b")
	logic.controls_changed.connect(sync)
	EventBus.reality_event_started.connect(_started)
	sync()


func _started(id: String, _persistent: bool) -> void:
	status.text = "EVENT_"+id


func _result(ok: bool) -> void:
	if not ok:
		status.text = "UNAVAILABLE"


func _label(parent: Control, key: String) -> Label:
	var label := Label.new()
	label.text = key
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _row(key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	page.add_child(row)
	_label(row,key)
	return row


func _slider(key: String, maximum: float, callback: Callable) -> void:
	var row := _row(key)
	var slider := HSlider.new()
	slider.custom_minimum_size.x = 126.
	slider.max_value = maximum
	slider.step = maximum/100.
	slider.value_changed.connect(callback)
	row.add_child(slider)
	sliders.append(slider)
	var number := _label(row,"")
	number.custom_minimum_size.x = 43.
	number.size_flags_horizontal = Control.SIZE_SHRINK_END
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	values.append(number)


func _button(key: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = key
	button.pressed.connect(callback)
	page.add_child(button)


func _check(key: String, value: bool, callback: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = key
	check.button_pressed = value
	check.toggled.connect(callback)
	page.add_child(check)
	return check


func sync() -> void:
	stages.select(GameState.apartment_stage)
	patients.set_value_no_signal(GameState.completed_patients)
	reduced.set_pressed_no_signal(GameState.reduce_distortion)
	for i: int in sliders.size():
		var value: float = GameState.sanity if i==0 else logic.amounts[i-1]
		sliders[i].set_value_no_signal(value)
		values[i].text = str(roundi(value)) if i==0 else "%.2f"%value


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode!=KEY_F3 and not (visible and event.keycode==KEY_ESCAPE):
		return
	get_viewport().set_input_as_handled()
	var player: FirstPersonPlayer = logic.state.player
	if visible:
		hide()
		player.set_process_unhandled_input(previous_input)
		player.set_physics_process(previous_physics)
		Input.mouse_mode = previous_mouse
	else:
		previous_mouse = Input.mouse_mode
		previous_physics = player.is_physics_processing()
		previous_input = player.is_processing_unhandled_input()
		player.set_process_unhandled_input(false)
		player.set_physics_process(false)
		player._update_interaction(0.,false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		sync()
		show()
