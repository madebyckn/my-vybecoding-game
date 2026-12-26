extends CanvasLayer

signal language_changed

const FONT: Font = preload("res://assets/fonts/Serif.ttf")
const OPTIONS: String = "user://preferences.cfg"

var panel: ColorRect
var page: VBoxContainer
var title: Label
var art_open:=false
var in_settings: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	for locale: String in ["ru", "en"]:
		var catalog: Translation = load("res://localization/%s.po" % locale) as Translation
		TranslationServer.add_translation(catalog)
	var config: ConfigFile = ConfigFile.new()
	config.load(OPTIONS)
	GameState.auto_flicker = config.get_value("ui","auto_flicker",true)
	GameState.reduce_distortion = config.get_value("ui","reduce_distortion",false)
	TranslationServer.set_locale("en" if config.get_value("ui", "language", "ru") == "en" else "ru")
	panel = ColorRect.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color = Color("100f12dc")
	panel.hide()
	var center: CenterContainer = CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page = VBoxContainer.new()
	center.add_child(page)
	page.add_theme_constant_override("separation", 14)
	page.custom_minimum_size.x = 430
	title = Label.new()
	page.add_child(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("dfbf83"))
	page.add_child(HSeparator.new())
	_menu(false)


func _menu(settings: bool) -> void:
	art_open=false
	title.add_theme_font_size_override("font_size",36)
	panel.color=Color("100f12dc")
	page.get_parent().set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	in_settings = settings
	while page.get_child_count() > 2:
		page.get_child(2).free()
	title.text = "UI_SETTINGS" if settings else "UI_PAUSE"
	if settings:
		_button("Русский", _select.bind("ru"))
		_button("English", _select.bind("en"))
		var reduce := CheckBox.new()
		reduce.text = "REALITY_REDUCE"
		reduce.button_pressed = GameState.reduce_distortion
		reduce.add_theme_font_override("font", FONT)
		reduce.toggled.connect(_reduce)
		page.add_child(reduce)
		var flicker := CheckBox.new()
		flicker.text = "AUTO_LIGHT43"
		flicker.button_pressed = GameState.auto_flicker
		flicker.add_theme_font_override("font", FONT)
		flicker.toggled.connect(_flicker)
		page.add_child(flicker)
		_button("ART_CATEGORY",_art)
		_button("UI_BACK", _menu.bind(false))
	else:
		_button("UI_RESUME", _pause.bind(false))
		_button("UI_SETTINGS", _menu.bind(true))
		_button("UI_EXIT", get_tree().quit)
		var hint: Label = Label.new()
		page.add_child(hint)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_override("font", FONT)
		hint.text = "UI_KEYS"


func _art()->void:
	art_open=true
	while page.get_child_count()>2: page.get_child(2).free()
	title.text="ART_CATEGORY"
	panel.color=Color.TRANSPARENT
	var center:Control=page.get_parent()
	center.anchor_right=0.
	center.offset_left=14.
	center.offset_right=484.
	title.add_theme_font_size_override("font_size",29)
	var frame:=PanelContainer.new()
	page.add_child(frame)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(450,clampf(get_viewport().get_visible_rect().size.y-175.,120.,590.))
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("171419f2")
	bg.set_content_margin_all(8)
	frame.add_theme_stylebox_override("panel",bg)
	frame.add_child(scroll)
	var editor:=preload("res://scripts/horror/ArtEditor.gd").new()
	editor.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(editor)
	_button("UI_BACK",_menu.bind(true))

func _button(key: String, action: Callable) -> void:
	var button: Button = Button.new()
	page.add_child(button)
	button.flat = true
	button.text = key
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", Color("f5e8cd"))
	button.add_theme_color_override("font_hover_color", Color("dbad61"))
	button.pressed.connect(action, CONNECT_DEFERRED)


func _flicker(value: bool) -> void:
	GameState.auto_flicker = value
	var data := ConfigFile.new()
	data.load(OPTIONS)
	data.set_value("ui","auto_flicker",value)
	if data.save(OPTIONS) != OK:
		push_warning("Cannot save flicker preference")


func _reduce(value: bool) -> void:
	GameState.reduce_distortion = value
	var data := ConfigFile.new()
	data.load(OPTIONS)
	data.set_value("ui","reduce_distortion",value)
	if data.save(OPTIONS) != OK:
		push_warning("Cannot save motion preference")


func _select(locale: String) -> void:
	TranslationServer.set_locale(locale)
	var data: ConfigFile = ConfigFile.new()
	data.load(OPTIONS)
	data.set_value("ui", "language", locale)
	if data.save(OPTIONS) != OK:
		push_warning("Cannot save language")
	language_changed.emit()
	_menu(false)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if panel.visible and art_open:
			_menu(true)
		elif panel.visible and in_settings:
			_menu(false)
		else:
			_pause(not panel.visible)


func _pause(value: bool) -> void:
	panel.visible = value
	get_tree().paused = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	if value:
		_menu(false)
