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
	preload("res://scripts/ui/Preferences.gd").restore.call_deferred(get_parent())


var settings:Control


func _menu(open:bool)->void:
	in_settings=open
	art_open=false
	page.get_parent().visible=not open
	if settings:
		settings.free()
	panel.color=Color("100f12dc")
	if open:
		panel.color=Color("0e1015f6")
		settings=preload("res://scripts/ui/Preferences.gd").new()
		settings.back.connect(_menu.bind(false),CONNECT_DEFERRED)
		settings.changed_language.connect(func(): language_changed.emit())
		panel.add_child(settings)
		return
	while page.get_child_count()>2:
		page.get_child(2).free()
	title.text="UI_PAUSE"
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
	settings.select_tab(2)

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


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if panel.visible and in_settings:
			_menu(false)
		else:
			_pause(not panel.visible)


func _pause(value: bool) -> void:
	panel.visible = value
	get_tree().paused = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	if value:
		_menu(false)
