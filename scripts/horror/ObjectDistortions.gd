extends Node
## One scheduler per apartment. Debug stage is local and never changes GameState.
const Effect=preload("res://scripts/horror/InspectionDistortion.gd")
const CHANCE:=[0.,.12,.24,.39,.58,.76]
const OPEN:={"watch":["lid"],"locket":["lid"],"box":["lid"],"matches":["tray"],"book":["cover"],"notes":["cover"],"pen":["cap"],"razor":["blade"],"letter":["fold"],"recipe":["fold"]}
var objects:Dictionary[String,OfficeClue]={}
var logic:SanityController
var story:Node
var panel:RealityDebugPanel
var active:Effect
var view:InspectionView
var rng:=RandomNumberGenerator.new()
var cooldown:Dictionary[String,float]={}
var automatic:=true
var manual:=false
var preview_only:=false
var stage:=0
var clock:=0.
var wait:=0.
var limit:=0.
var trigger:=""
var away:=false
var retreat:=false
var selected:=OptionButton.new()
var levels:=OptionButton.new()
var variants:=OptionButton.new()
var last:=Vector3i(0,5,0)
var freeze:CheckBox
var off:CheckBox
var banner:Label
var glint:MeshInstance3D
var glint_time:=0.

func setup(owner_story:Node,controller:SanityController)->void:
	story=owner_story
	logic=controller
	panel=story.panel
	for item:OfficeClue in story.items: objects[item.target_id]=item
	for id:String in Effect.IDS:
		if not objects.has(id): objects[id]=story.get_parent().get_node(id)
		if id in ["watch","locket","mirror","clock"]:
			objects[id].focused.connect(_glimpse.bind(objects[id]))
			objects[id].unfocused.connect(_clear_glint)
	logic.stage_changed.connect(_stage)
	logic.reset_debug_overrides.connect(_reset)
	stage=GameState.apartment_stage
	if panel: _menu()
	else:
		for menu:OptionButton in [selected,levels,variants]: menu.free()

func _glimpse(obj:OfficeClue)->void:
	if not automatic or story.modal or stage<2 or GameState.reduce_distortion or clock<glint_time: return
	if rng.randf()>.055*stage: return
	for n in obj.model.get_children():
		if n is MeshInstance3D and n.material_overlay==null:
			glint=n
			var patina:=StandardMaterial3D.new()
			patina.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			patina.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			patina.albedo_color=Color(.37,.036,.011,.14)
			glint.material_overlay=patina
			glint_time=clock+9.
			return

func _clear_glint()->void:
	if is_instance_valid(glint): glint.material_overlay=null
	glint=null

func _stage(value:int)->void:
	stage=value
	_clear_glint()
	if not manual:
		clear_effect()
		if view and not preview_only: _schedule()

func _reset()->void:
	_clear_glint()
	clear_effect()
	cooldown.clear()
	glint_time=0.
	if freeze: freeze.set_pressed_no_signal(false)

func attach(v:InspectionView,debug:bool)->void:
	_clear_glint()
	view=v
	preview_only=debug
	stage=GameState.apartment_stage
	v.prop.operated.connect(_mute)
	if not debug: _schedule()

func _mute(_part:String,_opening:bool)->void:
	if active: active.sound.stop()

func detach()->void:
	clear_effect()
	view=null
	manual=false
	preview_only=false
	banner=null

func clear_effect()->void:
	trigger=""
	if active:
		active.clear()
		active=null

func _schedule()->void:
	var id:=view.prop.kind
	if not automatic or stage==0 or id not in objects or clock<cooldown.get(id,0.): return
	cooldown[id]=clock+rng.randf_range(5.,11.)
	var weight:=1.17 if id in ["watch","ledger","locket","box"] else .92
	if rng.randf()>CHANCE[stage]*weight: return
	wait=rng.randf_range(.63,1.72)
	away=false
	var pick:=rng.randf()
	trigger="wait"
	if OPEN.has(id) and pick<.53: trigger="open"
	elif pick<.19: trigger="return"
	elif pick<.34: trigger="zoom"
	elif pick<.56: trigger="turn"

func _ready_to_play()->bool:
	var facing:=view.pivot.basis.z.z
	if facing<-.35: away=true
	match trigger:
		"open": return view.prop.amounts[OPEN[view.prop.kind][0]]>.8
		"return": return away and facing>.81
		"zoom": return view.zoom>1.21
		"turn": return facing<.68
	return true

func _start(level:int,variant:int)->void:
	clear_effect()
	if level==0: return
	active=Effect.new()
	active.start(view,level,variant)
	limit=INF if manual or rng.randf()<.23 else rng.randf_range(3.9,7.8)
	retreat=not manual and rng.randf()<.32
	if manual:
		active.update(1.6,1.)
		active.frozen=freeze.button_pressed
		if active.frozen: active.sound.stop()

func _process(delta:float)->void:
	clock+=delta
	if is_instance_valid(glint) and (glint_time-clock<8.46 or GameState.reduce_distortion): _clear_glint()
	if not view: return
	if story.speech:
		if active: clear_effect()
		return
	if active and active.low!=GameState.reduce_distortion: clear_effect()
	if not manual and (stage==0 or not automatic or preview_only): return
	if not active:
		if trigger=="" or manual: return
		wait-=delta
		if wait>0. or not _ready_to_play(): return
		cooldown[view.prop.kind]=clock+rng.randf_range(18.,38.)
		_start(stage,0 if stage>=3 and rng.randf()<.74 else 1)
	if active.frozen: return
	var t:=active.elapsed
	if retreat and view.zoom>active.start_zoom+.23: limit=minf(limit,t+.7)
	if t>=limit:
		clear_effect()
		return
	var gain:=1. if manual else smoothstep(0.,.89,t)*smoothstep(0.,.73,limit-t)
	active.update(delta,gain)

func _menu()->void:
	panel.section=panel.category.item_count
	panel.category.add_item("D57_title")
	for menu:OptionButton in [selected,levels,variants]:
		menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		menu.fit_to_longest_item=false
	panel._row("D57_object").add_child(selected)
	panel._row("D57_stage").add_child(levels)
	panel._row("D57_effect").add_child(variants)
	for id:String in Effect.IDS: selected.add_item(objects[id].memory.clue.title)
	for i in 6: levels.add_item(str(i))
	levels.select(5)
	selected.item_selected.connect(_variant_names)
	_variant_names(0)
	panel.controls=panel._line()
	panel._button("D57_force",force)
	panel._button("D57_repeat",repeat)
	panel.controls=panel._line()
	panel._button("D57_reset",reset_preview)
	panel.controls=null
	freeze=panel._check("D57_freeze",false,_freeze)
	off=panel._check("D57_disable",false,_disable)
	panel._label(panel._line(),"D57_keys")
	panel.section=-1
	panel._filter(panel.category.selected)

func _variant_names(index:int)->void:
	var choice:=maxi(0,variants.selected)
	variants.clear()
	variants.add_item("D57_both")
	variants.add_item("D57_"+Effect.IDS[index])
	variants.add_item("D57_stain")
	variants.select(choice)

func _disable(disabled:bool)->void:
	automatic=not disabled
	if disabled:
		_clear_glint()
		if not manual: clear_effect()

func force()->void:
	last=Vector3i(selected.selected,levels.selected,variants.selected)
	repeat()

func repeat()->void:
	if not manual: _open_preview()
	if not manual: return
	_start(last.y,last.z)
	_status()

func _open_preview()->void:
	if not manual:
		if story.modal: return
		var id:String=Effect.IDS[last.x]
		story._inspect(null,objects[id],true)
		if not view: return
		manual=true
		banner=view.label_at("D57_keys",Rect2(50,14,1180,40),18,view.GOLD,true)
		view._outlined(banner)
		for part:String in OPEN.get(id,[]): view.prop.pose(1.,part)
		if id=="watch": view.pivot.rotation.y=PI
		if id=="cup": view.pivot.rotation.x=.83

func reset_preview()->void:
	if not manual:
		last=Vector3i(selected.selected,levels.selected,variants.selected)
		_open_preview()
		_status()
	else:
		clear_effect()
		_status()

func _freeze(value:bool)->void:
	if active:
		active.frozen=value
		if value: active.sound.stop()
	_status()

func _status()->void:
	if is_instance_valid(banner): banner.text="D57_normal" if not active else ("D57_frozen" if active.frozen else "D57_keys")

func handle(event:InputEvent)->bool:
	if not manual or not event is InputEventKey or not event.pressed: return false
	var code:int=event.physical_keycode if event.physical_keycode else event.keycode
	match code:
		KEY_R: repeat()
		KEY_T: freeze.button_pressed=not freeze.button_pressed
		KEY_X: reset_preview()
		KEY_F3: story._close()
		_: return false
	return true
