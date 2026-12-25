extends Node
## One scheduler per apartment. Debug stage is local and never changes GameState.
const Effect=preload("res://scripts/horror/InspectionDistortion.gd")
const CHANCE:=[0.,.15,.30,.55,.80,1.]
const DELAYS:=[Vector2.ZERO,Vector2(8,15),Vector2(8,15),Vector2(5,10),Vector2(3,6),Vector2(0,3)]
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
var no_delay:=false
var guaranteed:=false
var seen:Dictionary[String,bool]={}
var operated:=false
var fallback:=0.
var earliest:=0.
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
		if view and not preview_only: _schedule(true)

func _reset()->void:
	_clear_glint()
	clear_effect()
	cooldown.clear()
	seen.clear()
	glint_time=0.
	if freeze: freeze.set_pressed_no_signal(false)

func attach(v:InspectionView,debug:bool)->void:
	_clear_glint()
	view=v
	preview_only=debug
	stage=GameState.apartment_stage
	v.prop.operated.connect(_mute)
	operated=false
	if not debug:
		_schedule()
		seen[v.prop.kind]=true

func _mute(_part:String,_opening:bool)->void:
	operated=true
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
		view.prop.set_process(true)
		active.clear()
		active=null

func choose_trigger(id:String,mechanical:bool,reopened:bool)->String:
	var options:=["wait","turn","zoom","return"]
	var weights:=PackedFloat32Array([30.,18.,15.,11.])
	if OPEN.has(id):
		options.append("open")
		weights.append(24.)
	if mechanical:
		options.append("part")
		weights.append(16.)
	if reopened:
		options.append("reopen")
		weights.append(19.)
	return options[rng.rand_weighted(weights)]

func _schedule(changed:bool=false)->void:
	var id:=view.prop.kind
	if not automatic or stage==0 or id not in Effect.IDS: return
	earliest=clock
	if not changed and not no_delay:
		earliest=maxf(clock,cooldown.get(id,0.))
		if stage==5: earliest=minf(earliest,clock+3.)
		elif earliest>clock: return
	if not guaranteed and stage<5 and rng.randf()>=CHANCE[stage]: return
	away=false
	trigger=choose_trigger(id,not view.prop.joints.is_empty(),not changed and seen.has(id))
	wait=.14 if trigger=="reopen" else rng.randf_range(.35,1.15)
	fallback=.52 if stage==5 else rng.randf_range(1.65,3.15)

func _ready_to_play()->bool:
	var facing:=view.pivot.basis.z.z
	if facing<-.35: away=true
	if clock<earliest: return false
	if fallback<=0.: return true
	match trigger:
		"open": return view.prop.amounts[OPEN[view.prop.kind][0]]>.8
		"part": return operated or view.dragging
		"return": return away and facing>.81
		"zoom": return view.zoom>1.15
		"turn": return facing<.8
	return wait<=0.

func _start(level:int,variant:int)->void:
	clear_effect()
	if level==0: return
	active=Effect.new()
	active.start(view,level,variant)
	limit=INF if manual or level==5 or rng.randf()<.23 else rng.randf_range(3.9,7.8)
	retreat=not manual and level<5 and rng.randf()<.32
	if manual:
		active.update(1.6,1.)
		active.frozen=freeze.button_pressed
		if active.frozen:
			view.prop.set_process(false)
			active.sound.stop()

func _process(delta:float)->void:
	clock+=delta
	if is_instance_valid(glint) and (glint_time-clock<8.46 or GameState.reduce_distortion): _clear_glint()
	if not view: return
	if story.speech:
		if active:
			clear_effect()
			if stage==5 and not preview_only: _schedule(true)
		return
	if active and active.low!=GameState.reduce_distortion:
		_start(active.stage,active.mode)
	if not manual and (stage==0 or not automatic or preview_only): return
	if not active:
		if trigger=="" or manual: return
		wait-=delta
		fallback-=delta
		if not _ready_to_play(): return
		var duration:Vector2=DELAYS[stage]
		if not no_delay: cooldown[view.prop.kind]=clock+rng.randf_range(duration.x,duration.y)
		_start(stage,0)
	if active.frozen: return
	var t:=active.elapsed
	if retreat and view.zoom>active.start_zoom+.23: limit=minf(limit,t+.7)
	if t>=limit:
		clear_effect()
		return
	var gain:=1. if manual else smoothstep(0.,.36 if stage==5 else .75,t+delta)*smoothstep(0.,.73,limit-t)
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
	panel._check("D571_delay",false,func(on:bool)->void:
		no_delay=on
		if on:
			cooldown.clear()
			earliest=clock)
	panel._check("D571_force",false,func(on:bool)->void: guaranteed=on)
	var help:=panel._label(panel._line(),"D57_keys")
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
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
	repeat()

func repeat()->void:
	last=Vector3i(selected.selected,levels.selected,variants.selected)
	if not manual:
		if story.modal: return
		story._inspect(null,objects[Effect.IDS[last.x]],true)
		if not view: return
		manual=true
		banner=view.label_at("",Rect2(25,2,1230,64),17,view.GOLD,true)
		view._outlined(banner)
	if not active: _pose()
	_start(last.y,last.z)
	_status()

func _pose()->void:
	if view.prop.moving!="" or view.dragging: return
	var id:=view.prop.kind
	var show_detail:=last.y>0
	if not show_detail:
		for key:String in ["floor","ring","leaf","page"]:
			if view.prop.joints.has(key): view.prop.pose(0.,key)
	for part:String in OPEN.get(id,[]): view.prop.pose(float(show_detail),part)
	if id=="watch": view.pivot.rotation.y=PI if show_detail else 0.
	if id=="cup": view.pivot.rotation.x=.83 if show_detail else .16

func reset_preview()->void:
	clear_effect()
	freeze.set_pressed_no_signal(false)
	_status()
	if not manual: panel.status.text="D571_reset"

func _freeze(value:bool)->void:
	if active:
		active.frozen=value
		view.prop.set_process(not value)
		if value: active.sound.stop()
	_status()

func _status()->void:
	if not is_instance_valid(banner): return
	var state:="normal" if not active else ("frozen" if active.frozen else "active")
	banner.text="%s   ·   %s %d   ·   %s   ·   %s\n%s"%[
		tr(selected.get_item_text(last.x)),tr("D57_stage"),last.y,
		tr(variants.get_item_text(last.z)),tr("D571_"+state),tr("D57_keys")]

func handle(event:InputEvent)->bool:
	if not manual or not event is InputEventKey or not event.pressed: return false
	var code:int=event.physical_keycode if event.physical_keycode else event.keycode
	match code:
		KEY_R: repeat()
		KEY_T: freeze.button_pressed=not freeze.button_pressed
		KEY_X: reset_preview()
		KEY_F3: story._close()
		KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
			levels.select(code-KEY_0)
			clear_effect()
			last.y=levels.selected
			repeat()
		KEY_TAB:
			variants.select((variants.selected+1)%variants.item_count)
			repeat()
		_: return false
	return true
