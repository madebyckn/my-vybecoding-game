class_name OfficeStory
extends CanvasLayer
## Ownership of input is shared by the inspection and its nested conversation.
const ENTRIES: Array[MemoryData]=[
	preload("res://resources/clues/ledger.tres"),
	preload("res://resources/clues/photo.tres"),
	preload("res://resources/clues/letter.tres"),
	preload("res://resources/clues/notes.tres"),
	preload("res://resources/clues/watch.tres")
]
const Office=preload("res://resources/dialogue/office.gd")
const Slots = preload("res://scripts/narrative/StorySlots.gd")
var notice := Label.new()
var fade_notice: Tween
var before_inspection: Dictionary
var items: Array[OfficeClue]=[]
var root:=Control.new()
var panel: RealityDebugPanel
var player: FirstPersonPlayer
var hud: CanvasLayer
var book: Casebook
var view: InspectionView
var distortions:=preload("res://scripts/horror/ObjectDistortions.gd").new()
var speech: InnerDialogue
var script_data: DialogueResource
var speed:=34.
var preview:=false
var modal:=false
var original_mouse: Input.MouseMode
var hud_visible:=true
var history: Array[String]=[]
var details:Array[String]=[]
const DISCOVERY:Dictionary[String,String]={
	"watch":"lid","locket":"lid","box":"floor","ledger":"leaf","letter":"fold","notes":"leaf"
}
var preview_history: Array[String]=[]
var _shown:=false
var _restore_f3:=false

func _ready() -> void:
	layer=52
	name="OfficeStory"
	player=get_parent().get_node("Player")
	hud=get_parent().get_node("DebugPromptHUD")
	panel=get_parent().get_node_or_null("SanityController/RealityDebugPanel")
	for entry: MemoryData in ENTRIES:
		var obj:=OfficeClue.new()
		obj.install(entry)
		get_parent().get_node("Desk846").add_child(obj)
		obj.interacted.connect(_inspect.bind(obj))
		items.append(obj)
	preload("res://scripts/narrative/HouseholdItems.gd").install(get_parent(),_inspect)
	player._ray.collision_mask|=8
	add_child(root)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.size=Vector2(1280,720)
	root.add_child(notice)
	notice.position=Vector2(250,36)
	notice.size=Vector2(780,42)
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_override("font",PaperUI.FONT)
	notice.add_theme_font_size_override("font_size",22)
	notice.add_theme_color_override("font_color",PaperUI.IVORY)
	notice.add_theme_constant_override("outline_size",6)
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_resize()
	get_viewport().size_changed.connect(_resize)
	history.assign(GameState.get_flag("office/history",[]))
	script_data=DialogueManager.create_resource_from_text(Office.TEXT) as DialogueResource
	if panel: _debug_menu()
	add_child(distortions)
	distortions.setup(self,get_parent().get_node("SanityController"))
	var arrival:=preload("res://scripts/narrative/ElenaArrival.gd").new()
	arrival.name="Arrival"
	add_child(arrival)

func _resize() -> void:
	var area:=get_viewport().get_visible_rect().size
	root.scale=Vector2.ONE*minf(area.x/1280.,area.y/720.)
	root.position=(area-root.size*root.scale)*.5

func _begin(debug: bool=false) -> bool:
	if modal or GameState.is_in_dialogue or GameState.is_player_input_locked or GameState.is_in_cutscene: return false
	preview=debug
	preview_history.clear()
	_restore_f3=panel!=null and panel.visible
	if _restore_f3: panel.close_panel()
	modal=true
	player.velocity=Vector3.ZERO
	original_mouse=Input.mouse_mode
	hud_visible=hud.visible
	hud.hide()
	GameState.is_player_input_locked=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	return true

func _inspect(_who: Node, obj: OfficeClue, debug: bool=false) -> void:
	if not _begin(debug): return
	before_inspection=serialize()
	obj.inspecting=true
	obj.model.hide()
	if not preview and obj.supports_focus: GameState.discover_clue(obj.target_id)
	view=InspectionView.new()
	root.add_child(view)
	view.present(obj,obj.memory.discovered() and not preview)
	distortions.attach(view,preview)
	if DISCOVERY.has(obj.target_id):
		if not preview and obj.target_id in details: view.discovery.text="detail_"+obj.target_id
		view.prop.settled.connect(_detail.bind(view))
	_shown=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _detail(part:String,opened:bool,source:InspectionView)->void:
	if not opened or source!=view: return
	var id:=source.target.target_id
	if DISCOVERY.get(id)!=part: return
	source.discovery.text="detail_"+id
	if not preview and id not in details: details.append(id)

func _close() -> void:
	if not modal: return
	if view and is_instance_valid(view.target):
		distortions.clear_effect()
		InspectionView.Foley.play(self, InspectionView.Foley.contact(view.target.target_id), -10., .9)
	var changed:=view!=null and not preview and before_inspection!=serialize()
	_restore_control()
	if changed and get_parent().scene_file_path=="res://scenes/apartment/apartment.tscn":
		_notify("S51_AUTO" if Slots.save_slot(Slots.AUTO,self) else "S51_WRITE_ERROR")
	if _restore_f3 and panel and is_inside_tree(): panel.open_panel()

func _restore_control() -> void:
	modal=false
	if speech:
		speech.queue_free()
		speech=null
	if view:
		distortions.detach()
		var obj:=view.target
		if is_instance_valid(obj):
			obj.inspecting=false
			obj.model.show()
			obj.set_focus_held(false,0.,player)
		view.queue_free()
		view=null
	if book:
		book.queue_free()
		book=null
	GameState.is_in_dialogue=false
	GameState.is_player_input_locked=false
	if is_instance_valid(hud): hud.visible=hud_visible
	Input.mouse_mode=original_mouse
	preview=false

func _exit_tree() -> void:
	if modal: _restore_control()

func _process(delta: float) -> void:
	if not view or speech or distortions.manual: return
	var obj:=view.target
	if not is_instance_valid(obj):
		_close()
		return
	if not obj.supports_focus: return
	var held:=Input.is_action_pressed("focus") and (preview or obj.memory.available())
	var amount:=obj.concentrate(held,delta,player)
	view.update_focus(amount)
	if amount<1. or _shown: return
	var m:=obj.memory
	_shown=true
	view.revealed=true
	view.update_focus(1.)
	# The inscription is discovered at full focus. Dismissing the voice
	# cannot consume a second introduction on a later visit.
	if not preview:
		if m.discovered(): return
		GameState.set_flag("memory/"+m.id)
		if m.dialogue=="intro": GameState.set_flag("office/notes",[m.text_key])
	_talk(m.dialogue,m.audio)

func _talk(key: String, clip: AudioStream=null) -> void:
	if speech: return
	if view: view.conversation(true)
	GameState.is_in_dialogue=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	speech=InnerDialogue.new()
	speech.resource=script_data
	speech.speed=speed
	speech.memory_audio=clip
	speech.seen_watch=GameState.has_clue("watch")
	speech.transcript=preview_history if preview else history
	root.add_child(speech)
	speech.finished.connect(_end_dialogue)
	speech.start(key)

func _end_dialogue(_completed: bool) -> void:
	if not preview: GameState.set_flag("office/history",history.duplicate())
	GameState.is_in_dialogue=false
	speech.queue_free()
	speech=null
	if view:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		view.conversation(false)
		view.target.concentrate(false,1.,player)
	else: _close()

func _notify(key: String) -> void:
	if fade_notice: fade_notice.kill()
	notice.text=key
	notice.modulate.a=1.
	fade_notice=create_tween()
	fade_notice.tween_interval(2.)
	fade_notice.tween_property(notice,"modulate:a",0.,.35)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo: return
	if view and not speech and distortions.handle(event):
		get_viewport().set_input_as_handled()
		return
	if not modal:
		if panel and panel.visible: return
		if GameState.is_player_input_locked or GameState.is_in_cutscene or GameState.is_in_dialogue: return
		if event is InputEventKey and event.pressed and event.keycode in [KEY_F5,KEY_F8,KEY_F9]:
			get_viewport().set_input_as_handled()
			if event.keycode==KEY_F5:
				_notify("S51_SAVED" if Slots.save_slot(Slots.MANUAL,self) else "S51_WRITE_ERROR")
			else:
				var slot:=Slots.AUTO if event.keycode==KEY_F8 else Slots.MANUAL
				_notify("S51_LOADED" if Slots.load_slot(slot,self) else "S51_READ_ERROR")
			return
		if event is InputEventKey and event.pressed and (event.keycode==KEY_J or event.physical_keycode==KEY_J) and _begin():
			get_viewport().set_input_as_handled()
			book=Casebook.new()
			book.entries=ENTRIES
			root.add_child(book)
		return
	if view and not speech and view.handle_parts(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if speech: speech.handle(event)
		elif event.is_action_pressed("pause") or (view and event.is_action_pressed("interact")) or (book and (event.keycode==KEY_J or event.physical_keycode==KEY_J)):
			_close()
	elif view and not speech:
		if event is InputEventMouseMotion:
			view.turn(event.relative)
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: view.zoom=minf(2.,view.zoom+.12)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: view.zoom=maxf(.6,view.zoom-.12)

func serialize() -> Dictionary:
	var memories: Array[String]=[]
	var found: Array[String]=[]
	for m: MemoryData in ENTRIES:
		if m.discovered(): memories.append(m.id)
		if GameState.has_clue(m.clue.id): found.append(m.clue.id)
	return {"details":details.duplicate(),"found":found,"memories":memories,"history":history.duplicate(),"notes":GameState.get_flag("office/notes",[]).duplicate()}

func deserialize(data: Dictionary) -> void:
	if modal: return
	_reset(true)
	for m: MemoryData in ENTRIES:
		if m.clue.id in data.get("found",[]): GameState.discover_clue(m.clue.id)
		if m.id in data.get("memories",[]): GameState.set_flag("memory/"+m.id)
	for id:String in data.get("details",[]):
		if DISCOVERY.has(id) and id not in details: details.append(id)
	history.assign(data.get("history",[]))
	GameState.set_flag("office/history",history.duplicate())
	GameState.set_flag("office/notes",data.get("notes",[]))

func _reset(story: bool) -> void:
	for m: MemoryData in ENTRIES:
		GameState.clues_found.erase(m.clue.id)
		if story: GameState.flags.erase("memory/"+m.id)
	if story:
		history.clear()
		details.clear()
		GameState.flags.erase("office/history")
		GameState.flags.erase("office/notes")
	if panel: panel.status.text="s5_done"

func _choose(section: int) -> OptionButton:
	panel.section=section
	var menu:=OptionButton.new()
	panel._line().add_child(menu)
	menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for m: MemoryData in ENTRIES: menu.add_item(m.clue.title)
	return menu

func _action(key: String, callback: Callable) -> void:
	panel.controls=panel._line()
	panel._button("s5_"+key,callback)
	panel.controls=null

func _preview_line(menu: OptionButton) -> void:
	if not _begin(true): return
	if menu.selected==ENTRIES.size(): _talk("mentor")
	else: _talk(ENTRIES[menu.selected].dialogue,ENTRIES[menu.selected].audio)

func _debug_menu() -> void:
	for i: int in range(13,17): panel.category.add_item("CAT"+str(i))
	panel.section=13
	panel._label(panel._line(),"s5_list")
	var clues:=_choose(13)
	_action("unlock",func() -> void:
		GameState.discover_clue(ENTRIES[clues.selected].clue.id)
		panel.status.text="s5_done")
	_action("view",func() -> void: _inspect(player,items[clues.selected],true))
	_action("forget",_reset.bind(false))
	_action("reset",_reset.bind(true))
	var lines:=_choose(14)
	lines.set_item_text(0,"s5_intro")
	lines.add_item("s5_mentor")
	_action("play",_preview_line.bind(lines))
	_action("replay",func() -> void: _inspect(player,items[0],true))
	panel._range("s5_speed",10.,85.,1.,speed,func(v: float) -> void: speed=v)
	var memories:=_choose(15)
	_action("recall",func() -> void:
		if not _begin(true): return
		var data:=ENTRIES[memories.selected]
		_talk(data.clue.id,data.audio))
	panel.section=16
	_action("summon",func() -> void:
		if _begin(true): _talk("mentor"))
	var bus:=AudioServer.get_bus_index("Mentor")
	panel._range("s5_volume",-50.,6.,1.,AudioServer.get_bus_volume_db(bus),func(v: float) -> void: AudioServer.set_bus_volume_db(bus,v))
	panel.section=-1
	panel._filter(0)
