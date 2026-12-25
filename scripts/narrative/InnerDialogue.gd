class_name InnerDialogue
extends PaperUI
signal finished(completed: bool)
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
var closed:=false
var seen_watch: bool
var memory_audio: AudioStream

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	add_child(voice)
	speaker=label_at("",Rect2(200,435,880,38),23,GOLD,true)
	subtitle=label_at("",Rect2(115,490,1050,102),29,IVORY,true)
	hint=label_at("",Rect2(40,659,1200,40),17,IVORY,true)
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

func _draw() -> void:
	draw_rect(Rect2(0,414,1280,306),Color("100e11"))
	rule(336,424,608,GOLD if mentor else IVORY)
	if mentor:
		for side: float in [-1.,1.]:
			var p:=Vector2(640+side*120,451)
			draw_arc(p,7.,0.,TAU,32,GOLD,1.,true)
			draw_circle(p,2.,GOLD)

func _process(delta: float) -> void:
	if not line or waiting or closed or archive.visible: return
	elapsed+=delta
	if mentor and not GameState.reduce_distortion:
		subtitle.position.x=115.+sin(elapsed*2.)*.85
	else: subtitle.position.x=115.
	var length:=tr(line.text).length()
	var rate:=speed*(.84 if mentor else 1.)
	subtitle.visible_characters=mini(length,int(elapsed*rate))
	if subtitle.visible_characters<length: return
	if not line.responses.is_empty():
		if answers.is_empty():
			for response: DialogueResponse in line.responses:
				if not response.is_allowed: continue
				var rect:=Rect2(134+answers.size()*523,587,489,49)
				var b:=button_at("◇   "+tr(response.text),rect,_choose.bind(response))
				answers.append(b)
				hint.text="Tab   "+tr("s5_history")
		return
	if auto and not voice.playing and elapsed>length/rate+1.65: _read(line.next_id)

func _choose(response: DialogueResponse) -> void:
	if waiting or closed or archive.visible: return
	transcript.append("◇\t"+response.text)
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
