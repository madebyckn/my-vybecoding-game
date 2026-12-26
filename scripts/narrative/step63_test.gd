extends "res://scripts/narrative/step61_test.gd"

func capture(id:String)->void:
	var path:=OS.get_environment("SHOT63")
	if path=="" or DisplayServer.get_name()=="headless": return
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	check(get_viewport().get_texture().get_image().save_png(path+"/"+id+".png")==OK,id)

func _ready()->void:
	_setup_apartment()
	add_child(camera)
	story=$OfficeStory
	visit=story.get_node("Arrival")
	await tick(.3)
	TranslationServer.set_locale("ru")
	var saved:Dictionary=visit.snapshot()
	var low:=GameState.reduce_distortion
	GameState.reduce_distortion=false
	visit.restore({"phase":7,"consulted":true,"choice":"e61_health"})
	var pos:Vector3=visit.seat
	$Player.position=pos+visit.actor.basis.z*1.45+Vector3.UP*.05
	$Player.look_at(pos+Vector3.UP*.05)
	$Player/Head.rotation.x=-.29
	await tick(.35)
	var origin:Vector3=$Player.position
	var old_height:float=$SanityController.state.architecture.ceiling_override
	visit.conversation.interact($Player)
	await tick(1.)
	check(GameState.is_in_cutscene and clock_speed<1.,"Start")
	await capture("listen")
	await tick(8.4)
	await capture("petals")
	await tick(2.5)
	check(not visit.actor.visible and not $Exterior.visible,"Vanish")
	await tick(5.4)
	check(visit.session.ready_to_walk and not GameState.is_in_cutscene,"Walk")
	check($Player.is_on_floor() and $Player.position.y>179.,"Platform")
	await capture("hall")
	$Player/Head.rotation.x=-.38
	await capture("keys")
	$Player.rotation.y=PI
	$Player/Head.rotation.x=.08
	await capture("organ")
	check($Player.test_move($Player.global_transform,Vector3(0,0,-15)),"Far railing")
	check($Player.test_move($Player.global_transform,Vector3(5,0,0)),"Side railing")
	var snapshot:Dictionary=visit.snapshot()
	check(snapshot.hall,"Save hall")
	var key:=InputEventKey.new()
	key.keycode=KEY_R
	key.pressed=true
	get_viewport().push_input(key,true)
	await tick(.2)
	check(not visit.session and visit.actor.visible and visit.conversation.can_interact,"Return")
	check(origin.distance_to($Player.position)<.1 and not freeze_clocks,"Player")
	check($SanityController.state.architecture.ceiling_override==old_height,"Ceiling")
	visit.restore(snapshot)
	await tick(.2)
	check(visit.session.ready_to_walk and $Player.is_on_floor(),"Restore")
	visit.restore(saved)
	GameState.reduce_distortion=true
	visit.debug_action("vision")
	await tick(5.)
	check(visit.actor.visible and visit.snapshot()==saved,"Reduced preview")
	visit.debug_action("reset")
	check(not GameState.is_in_cutscene and not visit.session and visit.snapshot()==saved,"Reset")
	GameState.reduce_distortion=low
	print("STEP 6.3 PASS" if failures==0 else "STEP 6.3 FAIL"," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
