extends "res://scripts/core/apartment_atmosphere.gd"
## Test-only observer camera and player placement. Episode code never touches them.
var failures:=0
var visit:Node
var story:OfficeStory
var camera:=Camera3D.new()
var knocks:=0
const SAVE:="user://step61_test.json"

func check(ok:bool,key:String)->void:
	if not ok:
		failures+=1
		push_error(key)

func shot(id:String,offset:Vector3,height:float,fov:float=54.)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("SHOT57")=="": return
	var hud_visible:bool=story.hud.visible
	story.hud.hide()
	camera.current=true
	camera.fov=fov
	camera.position=visit.actor.position+offset
	camera.look_at(visit.actor.position+Vector3(0,height,0))
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT57")+"/"+id+".png")==OK,id)
	story.hud.visible=hud_visible

func tick(seconds:float)->void:
	await get_tree().create_timer(seconds).timeout

func debug(key:String)->void:
	var panel:=story.panel
	if not panel.visible: panel.open_panel()
	for i in panel.category.item_count:
		if panel.category.get_item_text(i)=="e61_section": panel.category.select(i)
	panel.category.item_selected.emit(panel.category.selected)
	panel.find_child("e61_"+key,true,false).pressed.emit()

func advance()->void:
	if not story.speech: return
	var key:=InputEventKey.new()
	key.keycode=KEY_E
	key.pressed=true
	story.speech.handle(key)
	await tick(.14)

func talk(index:int)->void:
	for i in 14:
		if not story.speech or not story.speech.answers.is_empty(): break
		await advance()
	check(story.speech!=null and story.speech.answers.size()==3,"Three choices")
	if not story.speech or story.speech.answers.size()!=3: return
	if index==0: await shot("conversation",Vector3(.11,1.58,-1.97),1.27,52.)
	story.speech.answers[index].pressed.emit()
	await tick(.27)
	var id:String=["e61_welcome","e61_health","e61_address"][index]
	check(story.speech.line.character=="s5_andrey" and story.speech.line.text==id,"Selected reply")
	check(story.speech.voice.stream==story.speech.source.voices[id],"Reply audio")
	await advance()
	if story.speech.line.text==id: await advance()
	check(story.speech.line.text==["e61_thanks","e61_stairs","e61_referral"][index],"Reaction")
	await advance()
	if story.speech: await advance()
	check(visit.trust==[1,2,-1][index] and not story.modal and not GameState.is_player_input_locked,"Trust and release")

func checkpoint()->void:
	var before:Dictionary=visit.snapshot()
	check(OfficeStory.Slots.save_slot(SAVE,story),"Save")
	check(OfficeStory.Slots.load_slot(SAVE,story),"Load")
	check(before.phase==visit.phase and before.choice==visit.choice and before.open==$FrontDoor._open,"Checkpoint")
	check(find_children("Visitor","CharacterBody3D",false,false).size()==1,"Unique actor")

func _ready()->void:
	_setup_apartment()
	await _run_arrival()

func _setup_apartment()->void:
	super._ready()

func _run_arrival()->void:
	await get_tree().physics_frame
	story=$OfficeStory
	visit=story.get_node("Arrival")
	add_child(camera)
	$SanityController.manager.automatic=false
	$Player.position=Vector3(-4.37,.04,3.91)
	$Player.rotation.y=PI
	var locale:=TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	var prior:=story.serialize()
	var saved:Dictionary=visit.snapshot()
	EventBus.door_knocked.connect(func(source:String)->void:
		if source=="FrontDoor": knocks+=1)
	for key:String in ["start","knock","spawn","seat","walk"]:
		debug(key)
		await tick(.21)
		check(visit.preview and visit.snapshot()==saved,"Preview "+key)
		if key=="seat": await shot("chair",Vector3(1.48,1.44,-.78),.81,62.)
		debug("reset")
		check(not visit.preview and visit.actor==null and $FrontDoor.is_locked,"Reset")
		story.panel.close_panel()
	for i in [1,2]:
		TranslationServer.set_locale("en" if i==1 else "ru")
		debug("intro")
		await tick(.33)
		await talk(i)
		debug("reset")
		story.panel.close_panel()
		check(prior==story.serialize(),"Preview stored history")
	check(visit.phase==visit.Phase.WAITING_FOR_VISITOR,"Wait for prologue")
	story._inspect(null,story.items[0])
	Input.action_press("focus")
	await tick(2.2)
	Input.action_release("focus")
	check(story.speech!=null and GameState.get_flag("memory/ledger_trace"),"Ledger unlock")
	if story.speech: story.speech.end(false)
	story._close()
	await tick(.2)
	check(visit.countdown<38. and visit.countdown>37.,"Exploration delay")
	visit.countdown=.13
	await tick(1.65)
	check(knocks==3 and not $FrontDoor.is_locked,"Three knocks")
	await checkpoint()
	visit.countdown=.02
	await tick(.3)
	visit.countdown=.02
	await tick(1.25)
	check(knocks==6,"Knock again")
	check($Player._find_target()==$FrontDoor,"Door ray")
	$Player._pending_interact=true
	$Player._update_interaction(0.,true)
	$FrontDoor.interact($Player)
	await tick(.86)
	await shot("entrance",Vector3(0,1.57,-2.74),1.04,52.)
	await shot("face",Vector3(.26,1.6,-.77),1.485,40.)
	await tick(.48)
	check(visit.phase==visit.Phase.INTRODUCTION,"Manual entry")
	if story.speech: story.speech.end(false)
	await tick(.15)
	check(not story.modal and visit.phase==visit.Phase.DOOR_OPENED,"Dismiss")
	check($Player._find_target()==visit.prompt,"Speak through door")
	$Player._pending_interact=true
	$Player._update_interaction(0.,true)
	await tick(.28)
	await talk(0)
	await checkpoint()
	$Study.restore_pose(false)
	await tick(4.65)
	check(visit.waiting and visit.actor.position.z>4.3,"Wait for player")
	$Player.position=Vector3(-5.66,.04,2.93)
	var walked:=false
	for i in 230:
		await tick(.1)
		if visit.phase==visit.Phase.WALKING_TO_OFFICE and not walked:
			walked=true
			await shot("walk",Vector3(-.58,1.42,-2.22),.91,57.)
			await checkpoint()
		if visit.phase==visit.Phase.READY_FOR_CONSULTATION: break
	print("Route ",visit.phase," waypoint ",visit.waypoint," position ",visit.actor.position)
	check(walked and visit.phase==visit.Phase.READY_FOR_CONSULTATION,"Route complete")
	check($FrontDoor.is_locked and not $FrontDoor._open and $Study._open,"Doors")
	await checkpoint()
	debug("knock")
	await tick(.2)
	debug("reset")
	story.panel.close_panel()
	check(visit.phase==visit.Phase.READY_FOR_CONSULTATION and visit.trust==1,"Restore seated preview")
	await tick(.22)
	await shot("seated",Vector3(.93,1.31,-1.29),.83,57.)
	check(not story.modal and not GameState.is_player_input_locked and not GameState.is_in_dialogue,"Released")
	visit.restore({})
	check(visit.actor==null and $FrontDoor.is_locked,"Legacy reset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	TranslationServer.set_locale(locale)
	print("STEP 6.1 PASS" if failures==0 else "STEP 6.1 FAIL"," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
