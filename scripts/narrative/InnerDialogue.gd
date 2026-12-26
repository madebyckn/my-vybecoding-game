class_name InnerDialogue
extends PaperUI
signal finished(completed: bool)
signal response_chosen(id:String)
const Office=preload("res://resources/dialogue/office.gd")
var resource: DialogueResource
var source: Office=preload("res://resources/dialogue/office.tres")
var voice:=AudioStreamPlayer.new()
var speed:=34.
var auto:=false
var cue: String
var line: DialogueLine
var speaker: Label
var subtitle: Label
var hint: Label
var answers: Array[Button]=[]
var transcript: Array[String]=[]
var archive: PanelContainer
var history_text: RichTextLabel
var elapsed:=0.
var waiting:=false
var mentor:=false
var panel_top:=530.
var closed:=false
var seen_watch: bool
var memory_audio: AudioStream

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	add_child(voice)
	speaker=label_at("",Rect2(240,0,800,30),20,GOLD,true)
	subtitle=label_at("",Rect2(224,0,832,66),24,IVORY,true)
	hint=label_at("",Rect2(220,654,840,32),16,IVORY,true)
	archive=PanelContainer.new()
	put(archive,Rect2(160,78,960,540))
	archive.mouse_filter=MOUSE_FILTER_STOP
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("171313fa")
	style.set_content_margin_all(34.)
	archive.add_theme_stylebox_override("panel",style)
	history_text=RichTextLabel.new()
	history_text.add_theme_font_override("normal_font",FONT)
	history_text.add_theme_font_size_override("normal_font_size",22)
	history_text.add_theme_color_override("default_color",IVORY)
	archive.add_child(history_text)
	archive.hide()

func start(key: String) -> void:
	cue=key
	EventBus.dialogue_requested.emit(source.get_script().resource_path,key)
	_read(key)

func _read(key: String) -> void:
	if waiting or closed: return
	waiting=true
	for b: Button in answers: b.queue_free()
	answers.clear()
	voice.stop()
	line=await DialogueManager.get_next_dialogue_line(resource,key,[{"seen_watch":seen_watch}])
	if closed: return
	waiting=false
	if not line:
		end(true)
		return
	mentor=line.character=="s5_mentor"
	speaker.text=line.character
	speaker.add_theme_color_override("font_color",GOLD if mentor else Color("aec6cf"))
	subtitle.add_theme_color_override("font_color",Color("f4d99d") if mentor else IVORY)
	subtitle.text=tr(line.text)
	var width:=FONT.get_string_size(subtitle.text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	var rows:=1 if width<825. else 2
	var extra:=144 if line.responses.size()>2 else (48 if not line.responses.is_empty() else 0)
	subtitle.size.y=34.*rows
	subtitle.position.y=649.-extra-subtitle.size.y
	speaker.position.y=subtitle.position.y-34.
	panel_top=speaker.position.y-10.
	subtitle.visible_characters=0
	elapsed=0.
	hint.text=tr("s5_next")+("   ✓" if auto else "")
	var clip: AudioStream=source.voices.get(line.text,memory_audio)
	memory_audio=null
	if clip:
		voice.bus=&"Mentor" if mentor else &"Voices"
		voice.stream=clip
		voice.play()
	transcript.append(line.character+"\t"+line.text)
	queue_redraw()

func _answer_rect(i:int)->Rect2:
	if line.responses.size()>2: return Rect2(221,510+i*48,838,44)
	return Rect2(221+i*424,606,414,44)

func _draw() -> void:
	if not line: return
	var accent:=GOLD if mentor else Color("aec6cf")
	var panel:=Rect2(198,panel_top,884,692.-panel_top)
	draw_rect(panel,Color("160f10e0"))
	draw_rect(panel,Color(accent,.42),false,1.)
	for x in [452.,730.]:
		draw_line(Vector2(x,panel_top+25),Vector2(x+98,panel_top+25),Color(accent,.6),1.)
	if not line.responses.is_empty():
		for x in line.responses.size():
			draw_rect(_answer_rect(x),Color(accent,.10))
			draw_rect(_answer_rect(x),Color(accent,.36),false,1.)

func _process(delta: float) -> void:
	if not line or waiting or closed or archive.visible: return
	elapsed+=delta
	if mentor and not GameState.reduce_distortion:
		subtitle.position.x=224.+sin(elapsed*2.)*.85
	else: subtitle.position.x=224.
	var length:=tr(line.text).length()
	var rate:=speed*(.84 if mentor else 1.)
	subtitle.visible_characters=mini(length,int(elapsed*rate))
	if subtitle.visible_characters<length: return
	if not line.responses.is_empty():
		if answers.is_empty():
			for response: DialogueResponse in line.responses:
				if not response.is_allowed: continue
				var rect:=_answer_rect(answers.size())
				var b:=button_at("◇   "+tr(response.text),rect,_choose.bind(response))
				answers.append(b)
				hint.text="Tab   "+tr("s5_history")
		return
	if auto and not voice.playing and elapsed>length/rate+1.65: _read(line.next_id)

func _choose(response: DialogueResponse) -> void:
	if waiting or closed or archive.visible: return
	response_chosen.emit(response.text)
	# Each branch starts with the selected line, recorded once by _read.
	_read(response.next_id)

func handle(event: InputEventKey) -> void:
	if event.keycode==KEY_TAB or (archive.visible and event.keycode==KEY_ESCAPE):
		archive.visible=not archive.visible
		voice.stream_paused=archive.visible
		for b: Button in answers: b.visible=not archive.visible
		var rows:=PackedStringArray()
		for entry: String in transcript:
			var parts:=entry.split("\t",true,1)
			if parts.size()==2: rows.append(tr(parts[0])+"   ·   "+tr(parts[1]))
		history_text.text=tr("s5_history")+"     ·     "+tr("s5_back")+"\n\n"+"\n\n".join(rows)
		return
	if archive.visible: return
	if event.keycode==KEY_ESCAPE:
		end(false)
		return
	if waiting or not line: return
	var key:=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
	if event.is_action_pressed("interact"): key=KEY_E
	elif event.is_action_pressed("dialogue_advance") and key!=KEY_SPACE: key=KEY_ENTER
	match key:
		KEY_A:
			auto=not auto
			hint.text=tr("s5_next")+("   ✓" if auto else "")
		KEY_SPACE,KEY_E,KEY_ENTER:
			if subtitle.visible_characters<tr(line.text).length() or key==KEY_SPACE:
				elapsed=(tr(line.text).length()+.01)/(speed*(.84 if mentor else 1.))
				subtitle.visible_characters=tr(line.text).length()
			elif line.responses.is_empty(): _read(line.next_id)

func end(completed: bool) -> void:
	if closed: return
	closed=true
	voice.stop()
	EventBus.dialogue_finished.emit(source.get_script().resource_path,cue)
	finished.emit(completed)
