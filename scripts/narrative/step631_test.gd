extends "res://scripts/narrative/step61_test.gd"
const FILE := "user://concert_test631.json"
const Piano=preload("res://scripts/session/DreamPiano.gd")
var panel:RealityDebugPanel

func command(key:String)->void:
	if not panel.visible: panel.open_panel()
	for i in panel.category.item_count:
		if panel.category.get_item_text(i)=="dream_section":
			panel.category.select(i)
			panel.category.item_selected.emit(i)
	var button:=panel.find_child("dream_"+key,true,false) as Button
	check(button!=null and button.is_visible_in_tree(),key)
	if button: button.pressed.emit()

func traverse(piano:Piano,fast:bool)->void:
	var player:FirstPersonPlayer=$Player
	player.position=piano.global_position+Vector3(1.65 if fast else 0.,.002,2.8)
	player.velocity=Vector3.ZERO
	player.rotation.y=0.
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	await tick(.16)
	var start:=player.position
	var count:=piano.struck
	Input.action_press("move_forward")
	if fast: Input.action_press("sprint")
	var floor_ok:=true
	for i in 90:
		await get_tree().physics_frame
		if DisplayServer.get_name()=="headless" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			player.velocity.z=-player.sprint_speed if fast else -player.walk_speed
		floor_ok=floor_ok and player.is_on_floor() and absf(player.position.y-180.)<.02
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("Travel ",fast," ",start.z-player.position.z," notes ",piano.struck-count)
	check(floor_ok and start.z-player.position.z>(4.8 if fast else 3.) and piano.struck-count>=4,"Stable travel")
	player.velocity=Vector3.ZERO

func _ready()->void:
	_setup_apartment()
	add_child(camera)
	await tick(.32)
	story=$OfficeStory
	panel=story.panel
	visit=story.get_node("Arrival")
	var saved:Dictionary=visit.snapshot()
	var low:=GameState.reduce_distortion
	GameState.reduce_distortion=false
	var locale:=TranslationServer.get_locale()
	for lang in ["ru","en"]:
		TranslationServer.set_locale(lang)
		for key in ["dream_section","dream_repeat","opt_DreamPiano","opt_less_flash"]:
			check(tr(key)!=key,"Translation "+key)
	TranslationServer.set_locale(locale)
	command("begin")
	await tick(.15)
	command("repeat")
	command("dissolve")
	await tick(.4)
	check(visit.actor.visible and visit.session.petals.coats.size()>=20,"Coordinated materials")
	command("stop")
	var frozen:float=visit.session.elapsed
	await tick(.15)
	check(visit.session.elapsed==frozen,"Pause")
	command("stop")
	for key in ["speed","light","fog","density"]:
		panel.find_child("dream_"+key,true,false).value=.55
		check(is_equal_approx(visit.dream_controls[key],.55),key)
	command("petals")
	await tick(.15)
	check(visit.session.petals.petals[0].multimesh.visible_instance_count>0,"Petals")
	command("reset")
	check(visit.snapshot()==saved and not visit.session,"Preview reset")
	command("skip")
	await tick(.34)
	var piano:Piano=visit.session.hall.piano
	check(piano.levers.size()==41 and piano.black.count(true)==17,"Range C2-E5")
	var white:=0
	for i in piano.levers.size():
		var sharp:=piano.black[i]
		check(sharp==((36+i)%12 in [1,3,6,8,10]),"Semitone "+str(i))
		var z:=4.-(white+(0. if sharp else .5))*Piano.WIDTH
		if not sharp: white+=1
		$Player.position=piano.global_position+Vector3(1.48 if sharp else .1,.001,z)
		$Player.velocity=Vector3.ZERO
		await tick(.17)
		check(piano.held==i and piano.action[i]>.98,"Hold "+str(i))
		var count:=piano.struck
		await tick(.09)
		check(piano.struck==count,"No reattack "+str(i))
		if i>1: check(piano.action[i-2]<.01,"Recovery "+str(i-2))
	var active:=0
	for voice in piano.voices:
		if voice.playing: active+=1
	check(active>=2,"Polyphony")
	await traverse(piano,false)
	await traverse(piano,true)
	command("keys")
	await tick(.2)
	command("scale")
	await tick(.48)
	check(piano.demo>0,"Audition")
	command("return")
	check(visit.snapshot()==saved and not visit.session,"Return preview")
	visit.restore({"phase":7,"consulted":true,"choice":"e61_health"})
	var part:MeshInstance3D=visit.rig.face
	var original:=part.get_active_material(0)
	visit._begin_session(false)
	visit.session.elapsed=11.8
	await tick(.12)
	check(not visit.actor.visible and visit.session.petals.progress==1.,"Complete dissolve")
	visit.session.elapsed=16.95
	await tick(.3)
	check(visit.snapshot().hall and OfficeStory.Slots.save_slot(FILE,story),"Save")
	visit._end_session()
	check(part.get_active_material(0)==original and visit.actor.visible,"Material restoration")
	check(OfficeStory.Slots.load_slot(FILE,story),"Load")
	await tick(.2)
	check(visit.session!=null and visit.session.ready_to_walk and $Player.is_on_floor(),"Reload hall")
	visit._end_session()
	GameState.reduce_distortion=true
	visit._begin_session(false)
	visit.session.elapsed=8.
	await tick(.15)
	check(visit.session.quiet and not visit.session.keys[0].visible,"Reduced movement")
	visit.restore(saved)
	GameState.reduce_distortion=low
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	print("STEP 6.3.1 ", "PASS" if failures==0 else "FAIL"," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
