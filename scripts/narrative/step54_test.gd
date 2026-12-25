extends "res://scripts/core/apartment_atmosphere.gd"
## F6 regression: use the player ray from the floor in each furnished room.
var failures:=0

func check(ok:bool, what:String)->void:
	if not ok:
		failures+=1
		push_error(what)

func _ready()->void:
	super._ready()
	await get_tree().physics_frame
	$SanityController.manager.next=INF
	var story:OfficeStory=$OfficeStory
	var pl:FirstPersonPlayer=$Player
	var base:=story.serialize()
	var places:=preload("res://scripts/narrative/HouseholdItems.gd").PLACES
	var count:=0
	for id:String in places:
		var obj:=get_node(id) as OfficeClue
		var original:=obj.global_transform
		var p:=obj.global_position
		var spot:=Vector3(p.x,.04,-4.15)
		if p.x< -7:spot=Vector3(-8.51,.04,-.89)
		elif p.x< -6:spot=Vector3(-5.83,.04,3.9)
		elif p.x<0 and p.z>0:spot=Vector3(-1.58,.04,2.6)
		elif p.z>0:spot=Vector3(4.64,.04,3.86)
		elif p.x>6:spot=Vector3(6.04,.04,-5.42)
		elif p.x>0:spot=Vector3(4.02,.04,-4.28)
		if id=="pen" or id=="ink" :spot=Vector3(-4.9,.04,-5.)
		if id=="spec":spot=Vector3(-3.99,.04,-6.08)
		if id=="fork":spot=Vector3(-2.45,.04,-4.23)
		pl.global_position=spot
		for j in 4:await get_tree().physics_frame
		var d:=p-pl._camera.global_position
		pl.rotation.y=atan2(-d.x,-d.z)
		pl._head.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
		pl.reset_physics_interpolation()
		for j in 5:await get_tree().physics_frame
		check(pl._find_target()==obj,"Ray missed "+id)
		if DisplayServer.get_name()=="headless":
			pl._pending_interact=true
			pl._update_interaction(0.,true)
		else: await press()
		check(story.view!=null,"Cannot inspect "+id)
		if not story.view: continue
		var view:=story.view
		for locale:String in ["ru","en"]:
			TranslationServer.set_locale(locale)
			for key:String in [view.title.text,view.caption.text,"object_controls"]:
				check(tr(key)!=key,locale+" translation "+key)
		var start:=view.pivot.basis
		var move:=InputEventMouseMotion.new()
		move.relative=Vector2(349,0)
		get_viewport().push_input(move,true)
		var wheel:=InputEventMouseButton.new()
		wheel.button_index=MOUSE_BUTTON_WHEEL_UP
		wheel.pressed=true
		get_viewport().push_input(wheel,true)
		check(view.zoom>1. and start.z.dot(view.pivot.basis.z)<-.8,"Turn / zoom "+id)
		await press()
		check(not story.modal and not GameState.is_player_input_locked and obj.model.visible and obj.global_transform==original,"Restore "+id)
		count+=1
	check(story.serialize()==base,"Changed story state")
	print("STEP 5.4 PASS" if failures==0 else "STEP 5.4 FAIL"," objects ",count," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)

func press()->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=KEY_E
		e.physical_keycode=KEY_E
		e.pressed=down
		Input.parse_input_event(e)
		for j in 3:await get_tree().process_frame
