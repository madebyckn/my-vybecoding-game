extends MarginContainer

signal back
signal changed_language
const FILE:="user://preferences.cfg"
const BUSES:=["Master","Music","Ambience","SFX","Voices","Mentor","Mental","DreamPiano","DreamAir"]
const TABS:=["sound","video","art","controls","access"]
const CAPS:=[0,30,60,90,120,144,165,240]
const GOLD:=Color("e7c483")
const IVORY:=Color("efeadb")
const MUTED:=Color("b6aba0")
const FONT:=preload("res://assets/fonts/Serif.ttf")
var content:=VBoxContainer.new()
var scroll:=ScrollContainer.new()
var heading:Label
var buttons:Array[Button]=[]
var hud:Node
var cfg:=ConfigFile.new()
var status:=Label.new()
var section:=-1

static func restore(owner_hud:Node)->void:
	if not is_instance_valid(owner_hud): return
	var file:=ConfigFile.new()
	if file.load(FILE)!=OK: return
	for key in file.get_section_keys("play") if file.has_section("play") else []:
		apply(owner_hud,key,file.get_value("play",key))

static func apply(h:Node,key:String,v:Variant)->void:
	var player=h.get("player")
	match key:
		"window":
			if DisplayServer.get_name()!="headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
		"vsync":
			if DisplayServer.get_name()!="headless":
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v else DisplayServer.VSYNC_DISABLED)
		"fps": Engine.max_fps=int(v)
		"scale": h.get_viewport().scaling_3d_scale=clampf(float(v)/100.,.5,1.)
		"mouse":
			if player: player.mouse_sensitivity=float(v)*.000022
		"bob":
			if player: player.head_bob_enabled=v
		"speed":
			var story:=h.get_parent().get_node_or_null("OfficeStory")
			if story: story.speed=float(v)
		"reduce_distortion": GameState.reduce_distortion=v
		"auto_flicker": GameState.auto_flicker=v
		"language": TranslationServer.set_locale(v)
		_:
			if GameState.dream.has(key):
				GameState.dream[key]=v
				h.get_tree().call_group("living_hall","apply_settings")
			if key in BUSES:
				var index:=AudioServer.get_bus_index(key)
				if index>=0:
					AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.0001,float(v)/100.)))
					AudioServer.set_bus_mute(index,v==0)

func put(key:String,v:Variant)->void:
	apply(hud,key,v)
	cfg.set_value("ui" if key in ["reduce_distortion","auto_flicker","language"] else "play",key,v)
	status.text="ART_SAVED" if cfg.save(FILE)==OK else "ART_ERROR"
	if key=="language": changed_language.emit()

func skin(color:Color)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=color
	box.set_content_margin_all(12)
	box.set_corner_radius_all(4)
	return box

func caption(parent:Control,key:String,size:int,tint:Color)->Label:
	var label:=Label.new()
	label.text=key
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label

func _ready()->void:
	hud=get_parent().get_parent().get_parent()
	cfg.load(FILE)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=Theme.new()
	theme.default_font=FONT
	theme.default_font_size=20
	for side in ["left","right"]: add_theme_constant_override("margin_"+side,56)
	for side in ["top","bottom"]: add_theme_constant_override("margin_"+side,36)
	var body:=HBoxContainer.new()
	body.add_theme_constant_override("separation",42)
	add_child(body)
	var nav:=VBoxContainer.new()
	nav.custom_minimum_size.x=288
	nav.add_theme_constant_override("separation",9)
	body.add_child(nav)
	caption(nav,"UI_SETTINGS",42,GOLD)
	nav.add_child(HSeparator.new())
	for i in TABS.size():
		var btn:=Button.new()
		btn.text="opt_"+TABS[i]
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size.y=54
		btn.add_theme_stylebox_override("hover",skin(Color("33302e")))
		btn.pressed.connect(select_tab.bind(i))
		nav.add_child(btn)
		buttons.append(btn)
	nav.add_spacer(false)
	status.add_theme_color_override("font_color",MUTED)
	nav.add_child(status)
	var exit:=Button.new()
	exit.text="UI_BACK"
	exit.custom_minimum_size.y=46
	exit.pressed.connect(back.emit)
	nav.add_child(exit)
	body.add_child(VSeparator.new())
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",14)
	body.add_child(right)
	heading=caption(right,"",34,IVORY)
	right.add_child(HSeparator.new())
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	content.size_flags_horizontal=SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	scroll.add_child(content)
	select_tab(0)

func row(key:String)->HBoxContainer:
	var line:=HBoxContainer.new()
	line.custom_minimum_size.y=55
	line.add_theme_constant_override("separation",20)
	content.add_child(line)
	var title:=caption(line,key,21,IVORY)
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return line

func slider(key:String,value:float,low:int,high:int,suffix:String="%")->void:
	var line:=row("opt_"+key)
	var bar:=HSlider.new()
	bar.name=key
	bar.custom_minimum_size.x=315
	bar.size_flags_vertical=SIZE_SHRINK_CENTER
	bar.min_value=low
	bar.max_value=high
	bar.value=value
	bar.add_theme_stylebox_override("grabber_area",skin(GOLD))
	line.add_child(bar)
	var label:=caption(line,str(roundi(value))+suffix,20,GOLD)
	label.custom_minimum_size.x=70
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	bar.value_changed.connect(func(v:float):
		label.text=str(roundi(v))+suffix
		put(key,v))

func toggle(key:String,value:bool,label:String="")->void:
	var box:=CheckButton.new()
	box.button_pressed=value
	box.toggled.connect(func(v:bool): put(key,v))
	row(label if label!="" else "opt_"+key).add_child(box)

func pick(key:String,names:Array,values:Array,current:Variant)->void:
	var options:=OptionButton.new()
	options.custom_minimum_size.x=280
	for n in names: options.add_item(str(n))
	options.select(maxi(0,values.find(current)))
	options.item_selected.connect(func(i:int): put(key,values[i]))
	row("opt_"+key).add_child(options)

func select_tab(index:int)->void:
	if section==index: return
	section=index
	for child in content.get_children(): child.free()
	scroll.scroll_vertical=0
	heading.text="ART_CATEGORY" if index==2 else "opt_"+TABS[index]
	for i in buttons.size():
		var selected:=i==index
		var style:=skin(Color("51342e") if selected else Color.TRANSPARENT)
		style.border_width_left=3 if selected else 0
		style.border_color=GOLD
		buttons[i].add_theme_stylebox_override("normal",style)
		buttons[i].add_theme_color_override("font_color",GOLD if selected else MUTED)
	match index:
		0:
			for bus in BUSES:
				var b:=AudioServer.get_bus_index(bus)
				if b>=0: slider(bus,0. if AudioServer.is_bus_mute(b) else db_to_linear(AudioServer.get_bus_volume_db(b))*100.,0,100)
		1:
			pick("window",["opt_windowed","opt_full"],[false,true],DisplayServer.window_get_mode() in [3,4])
			toggle("vsync",DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED)
			var names:=CAPS.duplicate()
			names[0]="opt_free"
			pick("fps",names,CAPS,Engine.max_fps)
			slider("scale",get_viewport().scaling_3d_scale*100.,50,100)
			for key in ["motes","detail"]: slider(key,GameState.dream[key],0,100)
			for key in ["volumes","atmosphere"]: toggle(key,GameState.dream[key])
		2:
			var editor:=preload("res://scripts/horror/ArtEditor.gd").new()
			content.add_child(editor)
			for bar in editor.knobs.values(): bar.custom_minimum_size.x=310
			editor.add_theme_constant_override("separation",10)
			editor.compare_button.button_down.connect(func(): modulate.a=0.; get_parent().color.a=0.)
			editor.compare_button.button_up.connect(_reveal)
			editor.tree_exiting.connect(_reveal)
		3:
			var player=hud.get("player")
			if player:
				slider("mouse",player.mouse_sensitivity/.000022,10,300)
				toggle("bob",player.head_bob_enabled)
			var info:=caption(content,"UI_KEYS",18,MUTED)
			info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		4:
			pick("language",["Русский","English"],["ru","en"],TranslationServer.get_locale().left(2))
			var story:=hud.get_parent().get_node_or_null("OfficeStory")
			if story: slider("speed",story.speed,10,85,"")
			toggle("reduce_distortion",GameState.reduce_distortion,"REALITY_REDUCE")
			toggle("auto_flicker",GameState.auto_flicker,"AUTO_LIGHT43")
			for key in ["stillness","less_dust","less_flash"]: toggle(key,GameState.dream[key])

func _reveal()->void:
	modulate.a=1.
	if is_inside_tree(): get_parent().color=Color("0e1015f6")

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): _reveal()
