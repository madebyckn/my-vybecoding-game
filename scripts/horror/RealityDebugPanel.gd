class_name RealityDebugPanel
extends CanvasLayer
## Constructed only by debug builds. The apartment continues to animate while testing.
const Lighting=preload("res://scripts/horror/ApartmentLighting.gd")
var lights: Lighting
var rooms:=OptionButton.new()
var lamps:=OptionButton.new()
var flicker: CheckBox
var auto_light: CheckBox
var light_info: Label
var manual_ceiling: CheckBox
var ceiling: HSlider
var speed_slider: HSlider
var ceiling_buttons: Array[Button]=[]
var height_text: Label
var direction: float
var speed: float=1.2
var event_controls: Array[Control]=[]
var logic: SanityController
var page: VBoxContainer
var sliders: Array[HSlider] = []
var values: Array[Label] = []
var stages: OptionButton
var patients: SpinBox
var choices := OptionButton.new()
var status: Label
var reduced: CheckBox
var previous_mouse: Input.MouseMode
var previous_input: bool
var previous_physics: bool
var category := OptionButton.new()
var art_editor := preload("res://scripts/horror/ArtEditor.gd").new()
var art_section := -1
var standard_rows: Array[Control] = []
var panel := PanelContainer.new()
var scroll := ScrollContainer.new()
var search := LineEdit.new()
var description: Label
var count: Label
var history := OptionButton.new()
var sections: Dictionary[Control,int] = {}
var section: int
var controls: HBoxContainer
const CATEGORIES := {
	2: ["swing"],
	3: ["door","stairs","machine","roots"],
	4: ["steps","phantom"],
	5: ["chair","book","delay","drawer","missing","stop","seat","tea","spoon","stack","titles","note","reverse","spin","still","ajar","shut","rug","china","library","steam","lift"],
	6: ["tilt","photo","ornament","blank","expand","bleach"],
	7: ["light","shadow","dim","empty","echo"],
	8: ["trace"],
	9: ["outside","glyph","blackout","pattern","freeze","upward"],
	10: ["periphery","double","prism","bend"]
}


var unlocked:=false
var gate:AcceptDialog
var pin:LineEdit
var saved_mouse:int

func _request_access()->void:
	if unlocked:
		open_panel()
		return
	if gate and gate.visible: return
	if not gate:
		gate=AcceptDialog.new()
		add_child(gate)
		gate.title="e62_admin"
		gate.dialog_hide_on_ok=false
		pin=LineEdit.new()
		pin.secret=true
		pin.max_length=6
		pin.placeholder_text="e62_pin"
		gate.add_child(pin)
		gate.register_text_enter(pin)
		gate.confirmed.connect(_submit)
		gate.canceled.connect(_cancel_access)
		print("F3 PIN ",GameState.debug_pin)
	saved_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	gate.popup_centered(Vector2i(360,115))
	pin.grab_focus()

func _cancel_access()->void:
	pin.clear()
	gate.hide()
	Input.mouse_mode=saved_mouse as Input.MouseMode

func _submit()->void:
	if pin.text!=GameState.debug_pin:
		pin.clear()
		pin.placeholder_text="e62_wrong"
		pin.grab_focus()
		return
	unlocked=true
	_cancel_access()
	open_panel()

func _ready() -> void:
	logic = get_parent()
	layer = 60
	hide()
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
	panel.add_child(scroll)
	scroll.custom_minimum_size = Vector2(508, minf(632.,get_viewport().get_visible_rect().size.y-60.))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",3)
	scroll.add_child(page)
	var title := _label(page,"REALITY_TITLE")
	title.add_theme_font_size_override("font_size",23)
	title.modulate = Color("efd39f")
	page.add_child(category)
	for i: int in 13:
		category.add_item("CAT"+str(i))
	category.item_selected.connect(_filter)
	_slider("SANITY",100.,func(v: float) -> void: GameState.sanity=v)
	section=1
	stages = OptionButton.new()
	_row("STAGE").add_child(stages)
	for i: int in 6:
		stages.add_item("STAGE_"+str(i))
	stages.item_selected.connect(logic.select_stage)
	patients = SpinBox.new()
	patients.max_value = 5
	_row("PATIENTS").add_child(patients)
	patients.value_changed.connect(func(v: float) -> void: GameState.completed_patients=int(v))
	_check("SLOW41",logic.gradual,func(v: bool) -> void: logic.gradual=v)
	section=8
	for key: String in ["BLOOD","DIRT","CRACKS","DISTORT"]:
		if key=="DISTORT": section=2
		var index: int = sliders.size()-1
		_slider(key,1.,func(v: float) -> void: logic.set_amount(index,v))
	for item: Array in [[0,"TOTAL41","scale_all"],[3,"ARCH41","architecture_gain"],[9,"CITY41","exterior_gain"],[10,"LENS41","camera_gain"]]:
		section=item[0]
		var prop: String=item[2]
		_slider(item[1],1.,func(v: float) -> void:
			logic.state.set(prop,v)
			logic.state.refresh()
			sync())
	section=4
	_slider("FREQ41",2.,func(v: float) -> void:
		logic.manager.frequency=v
		sync())
	_build_ceiling()
	_build_lights()
	section=-1
	var event_start:=page.get_child_count()
	controls=_line()
	_check("PAUSE41",not logic.manager.automatic,func(v: bool) -> void: logic.manager.automatic=not v)
	reduced = _check("REALITY_REDUCE",GameState.reduce_distortion,func(v: bool) -> void: GameState.reduce_distortion=v)
	page.add_child(search)
	search.placeholder_text="FIND_EVENT"
	search.clear_button_enabled=true
	search.text_changed.connect(_search)
	page.add_child(choices)
	choices.item_selected.connect(_describe)
	description=_label(page,"")
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y=48.
	controls=_line()
	_button("RUN41",func() -> void: _run(_selected()))
	_button("ONE41",_reset_one)
	_button("LAST41",func() -> void: _run(logic.manager.last_id))
	controls=_line()
	_button("RND41",func() -> void: _run(logic.manager.events.pick_random().id))
	_button("TEMP41",func() -> void:
		logic.manager.reset_temporary()
		status.text = "CLEARED")
	count=_label(controls,"")
	for i: int in range(event_start,page.get_child_count()): event_controls.append(page.get_child(i))
	status = _label(page,"DEBUG_HINT")
	status.modulate = Color("dfc59b")
	page.add_child(history)
	event_controls.append(history)
	history.item_selected.connect(_recall)
	controls=null
	_button("ENDWORLD41",logic.collapse)
	_button("NORMAL41",func() -> void:
		logic.restore()
		status.text = "CLEARED")
	for row: Control in page.get_children():
		if row != category and not sections.has(row) and row not in event_controls:
			standard_rows.append(row)
	# OfficeStory registers fixed legacy sections during the same ready cycle.
	_add_art.call_deferred()
	logic.controls_changed.connect(sync)
	logic.reset_debug_overrides.connect(_reset_overrides)
	EventBus.reality_event_started.connect(_started)
	EventBus.reality_event_ended.connect(_ended)
	_filter(0)
	sync()
	_log()


func _add_art() -> void:
	art_section = category.item_count
	category.add_item("ART_CATEGORY")
	page.add_child(art_editor)
	sections[art_editor] = art_section
	art_editor.hide()


func _build_ceiling() -> void:
	section=11
	manual_ceiling=_check("MANUAL_CEILING43",false,_toggle_ceiling)
	ceiling=_range("HEIGHT43",4.,7.4,.01,4.,_set_height)
	speed_slider=_range("SPEED43",.1,3.,.1,speed,func(v: float) -> void: speed=v)
	controls=_line()
	ceiling_buttons.append(_button("UP43",func() -> void: direction=1.))
	ceiling_buttons.append(_button("DOWN43",func() -> void: direction=-1.))
	controls=_line()
	ceiling_buttons.append(_button("MAX43",_set_height.bind(7.4)))
	_button("RESET_HEIGHT43",_release_ceiling)
	_ceiling_controls(false)
	controls=null


func _build_lights() -> void:
	section=12
	lights=logic.lights
	flicker=_check("FLICKER43",false,func(v: bool) -> void:
		lights.enabled=v
		lights.cycle=0.
		lights.tick(0.))
	_range("FREQ_LIGHT43",.2,2.5,.1,lights.frequency,func(v: float) -> void: lights.frequency=v)
	_range("POWER43",.05,1.,.01,lights.intensity,func(v: float) -> void: lights.intensity=v)
	_range("DURATION43",.3,8.,.1,lights.duration,func(v: float) -> void: lights.duration=v)
	_row("ROOM43").add_child(rooms)
	_row("LAMP43").add_child(lamps)
	for key: String in Lighting.ROOMS: rooms.add_item(key)
	rooms.item_selected.connect(_choose_room)
	lamps.item_selected.connect(func(i: int) -> void: lights.lamp=i)
	_choose_room(0)
	for key: String in ["FAULT43","SINGLE43","RANDOM43","ROOM_OFF43","ALL_OFF43","HALL_OFF43","RESTORE_LIGHT43"]:
		if key!="RANDOM43": controls=_line()
		_button(key,_lighting_action.bind(key))
	controls=null
	auto_light=_check("AUTO_LIGHT43",GameState.auto_flicker,func(v: bool) -> void: GameState.auto_flicker=v)
	light_info=_label(_line(),"")


func _light_status() -> void:
	auto_light.set_pressed_no_signal(GameState.auto_flicker)
	var previous: String="—"
	if not lights.last_lamp.is_empty(): previous=tr(lights.last_room)+" / "+tr(lights.last_lamp)
	var wait_text: String="—"
	if is_finite(lights.next_in) and GameState.auto_flicker and logic.manager.automatic and logic.manager.frequency>0.:
		wait_text=tr("LIGHT_WAIT43")%ceili(lights.next_in)
	light_info.text=tr("LIGHT_INFO43")%[GameState.apartment_stage,tr(lights.current_room),previous,wait_text]


func _range(key: String, low: float, high: float, step: float, start: float, change: Callable) -> HSlider:
	var row:=_row(key)
	var slider:=HSlider.new()
	slider.name=key
	slider.custom_minimum_size.x=132.
	slider.min_value=low
	slider.max_value=high
	slider.step=step
	slider.value=start
	row.add_child(slider)
	var number:=_label(row,"%.2f"%start)
	number.custom_minimum_size.x=54.
	number.size_flags_horizontal=Control.SIZE_SHRINK_END
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if key=="HEIGHT43": height_text=number
	slider.value_changed.connect(func(v: float) -> void:
		number.text="%.2f"%v
		change.call(v))
	return slider


func _ceiling_controls(active: bool) -> void:
	manual_ceiling.set_pressed_no_signal(active)
	ceiling.editable=active
	speed_slider.editable=active
	for button: Button in ceiling_buttons:
		button.disabled=not active


func _release_ceiling() -> void:
	if manual_ceiling.button_pressed:
		_toggle_ceiling(false)


func _toggle_ceiling(active: bool) -> void:
	direction=0.
	_ceiling_controls(active)
	var arch:=logic.state.architecture
	var start:=arch.rise
	if active:
		arch.ceiling_override=start
		return
	arch.automatic_rise=start
	arch.ceiling_override=-1.
	arch.follow_stage(GameState.apartment_stage,.8)


func _set_height(metres: float) -> void:
	if not manual_ceiling.button_pressed: return
	direction=0.
	var arch:=logic.state.architecture
	arch.ceiling_override=metres-DreamArchitecture.BASE_HEIGHT
	arch.pose_ceiling()
	_sync_height()


func _sync_height() -> void:
	var height:=DreamArchitecture.BASE_HEIGHT+logic.state.architecture.rise
	ceiling.set_value_no_signal(height)
	height_text.text="%.2f"%height


func _choose_room(index: int) -> void:
	lights.room=Lighting.ROOMS.keys()[index]
	lights.lamp=0
	lamps.clear()
	lamps.add_item("ALL_LAMPS43")
	for row: Array in Lighting.ROOMS[lights.room]: lamps.add_item(row[1])
	lamps.select(0)


func _lighting_action(key: String) -> void:
	match key:
		"FAULT43":
			flicker.set_pressed_no_signal(false)
			lights.preview_fault()
		"SINGLE43","RANDOM43": lights.trigger(key=="RANDOM43")
		"ROOM_OFF43","ALL_OFF43": lights.blackout(key=="ALL_OFF43")
		"HALL_OFF43": lights.corridor()
		"RESTORE_LIGHT43":
			lights.restore()
			flicker.set_pressed_no_signal(false)
	status.text=key


func _reset_overrides() -> void:
	_ceiling_controls(false)
	direction=0.
	logic.state.architecture.ceiling_override=-1.
	flicker.set_pressed_no_signal(false)


func _process(delta: float) -> void:
	# Keep previews running after F3 closes, independently of the event scheduler.
	if direction!=0.:
		var arch:=logic.state.architecture
		var target:=DreamArchitecture.MAX_RISE if direction>0. else 0.
		arch.ceiling_override=move_toward(arch.rise,target,delta*speed)
		arch.pose_ceiling()
		if arch.rise==target: direction=0.
	if visible and category.selected==11: _sync_height()
	if visible and category.selected==12: _light_status()


func _line() -> HBoxContainer:
	var row:=HBoxContainer.new()
	page.add_child(row)
	if section>=0: sections[row]=section
	return row


func _filter(index: int) -> void:
	for row in standard_rows:
		row.visible = index != art_section
	scroll.custom_minimum_size.x = 416 if index == art_section else 508
	scroll.scroll_vertical = 0
	panel.reset_size.call_deferred()
	search.clear()
	for row: Control in sections:
		row.visible=sections[row]==index
	for row: Control in event_controls: row.visible=index<11
	if index<11: _search("")
	else: status.text="DEBUG_HINT"
	_sync_height()


func _search(query: String) -> void:
	choices.clear()
	var group: int=category.selected
	for event: RealityEvent in logic.manager.events:
		var id:=event.id
		if query.is_empty():
			if CATEGORIES.has(group) and id not in CATEGORIES[group]: continue
		elif (tr("EVENT_"+id)+" "+tr("DESC_"+id)+" "+id).findn(query)<0:
			continue
		choices.add_item("EVENT_"+id)
		choices.set_item_metadata(choices.item_count-1,id)
	_describe(choices.selected)


func _selected() -> String:
	return choices.get_item_metadata(choices.selected) if choices.selected>=0 else ""


func _describe(index: int) -> void:
	description.text="DESC_"+_selected() if index>=0 else "NONE41"


func _run(id: String) -> void:
	if id in ["periphery","double","prism","bend"] and (GameState.reduce_distortion or logic.state.camera_gain==0.):
		status.text="OPTICS41"
		return
	if not logic.manager.force_trigger_event(id):
		status.text=logic.manager.error


func _reset_one() -> void:
	var id:=_selected()
	if not logic.manager.active.has(id):
		status.text="END41" if id!="" else "NO_OBJECT"
		return
	logic.manager.end(id)


func _recall(index: int) -> void:
	if index==0: return
	var id:String=logic.manager.history[index-1]
	category.select(0)
	_filter(0)
	for i: int in choices.item_count:
		if choices.get_item_metadata(i)==id:
			choices.select(i)
			_describe(i)
			break


func _log() -> void:
	count.text=tr("ACTIVE41")+"  "+str(logic.manager.active.size())
	history.clear()
	history.add_item("LOG41")
	for id: String in logic.manager.history:
		history.add_item("EVENT_"+id)


func _started(id: String, _persistent: bool) -> void:
	status.text = tr("START41")+"  "+tr("EVENT_"+id)
	_log()


func _ended(id: String) -> void:
	status.text = tr("END41")+"  "+tr("EVENT_"+id)
	_log()


func _label(parent: Control, key: String) -> Label:
	var label := Label.new()
	label.text = key
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _row(key: String) -> HBoxContainer:
	var row := _line()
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


func _button(key: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = key
	button.pressed.connect(callback)
	button.name=key
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	(controls if controls else page).add_child(button)
	return button


func _check(key: String, value: bool, callback: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = key
	check.button_pressed = value
	check.toggled.connect(callback)
	check.name=key
	(controls if controls else page).add_child(check)
	if section>=0: sections[check]=section
	return check


func sync() -> void:
	_sync_height()
	stages.select(GameState.apartment_stage)
	patients.set_value_no_signal(GameState.completed_patients)
	reduced.set_pressed_no_signal(GameState.reduce_distortion)
	var data: Array[float]=[GameState.sanity,logic.amounts.x,logic.amounts.y,logic.amounts.z,logic.amounts.w,
		logic.state.scale_all,logic.state.architecture_gain,logic.state.exterior_gain,logic.state.camera_gain,logic.manager.frequency]
	for i: int in sliders.size():
		var value: float = data[i]
		sliders[i].set_value_no_signal(value)
		values[i].text = str(roundi(value)) if i==0 else "%.2f"%value


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode!=KEY_F3 and not (visible and event.keycode==KEY_ESCAPE):
		return
	get_viewport().set_input_as_handled()
	if visible: close_panel()
	elif (not GameState.is_in_cutscene or get_tree().get_first_node_in_group("dream_preview")!=null) and not GameState.is_player_input_locked and not get_tree().paused: _request_access()


func close_panel() -> void:
	GameState.art.compare(false)
	var player: FirstPersonPlayer = logic.state.player
	hide()
	player.set_process_unhandled_input(previous_input)
	player.set_physics_process(previous_physics)
	Input.mouse_mode = previous_mouse


func open_panel() -> void:
	var player: FirstPersonPlayer = logic.state.player
	previous_mouse = Input.mouse_mode
	previous_physics = player.is_physics_processing()
	previous_input = player.is_processing_unhandled_input()
	player.set_process_unhandled_input(false)
	player.set_physics_process(false)
	player._update_interaction(0.,false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if art_editor.is_node_ready(): art_editor._sync()
	sync()
	show()
