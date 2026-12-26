extends "res://scripts/narrative/step61_test.gd"

func _ready()->void:
	_setup_apartment()
	add_child(camera)
	story=$OfficeStory
	visit=story.get_node("Arrival")
	await get_tree().physics_frame
	var found:=false
	for ui in story.hud.get_children():
		if not ui.has_method("_art"): continue
		ui._pause(true)
		ui._menu(true)
		ui._art()
		found=ui.art_open and ui.settings.find_child("SAVE",true,false)!=null
		ui._menu(true)
		ui._pause(false)
	check(found,"Art settings without F3")
	var initial:Dictionary=visit.snapshot()
	for route in 3:
		visit.restore({"phase":7,"choice":["e61_health","e61_address","e61_welcome"][route]})
		await tick(.2)
		var baseline:int=visit.trust
		var pos:Vector3=visit.actor.position
		$Player.position=pos+visit.actor.basis.z*1.32+Vector3.UP*.05
		$Player.look_at(pos+Vector3.UP*.05)
		$Player/Head.rotation.x=-.38
		await tick(.2)
		check($Player._find_target()==visit.conversation,"Chair interaction")
		visit.conversation.interact($Player)
		await tick(.2)
		if not story.speech:
			check(false,"Start")
			break
		check(story.speech.line.text==["e62_warm","e62_wary","e62_night"][route],"Greeting")
		story.speech.end(false)
		check(not visit.consulted and visit.trust==baseline,"Cancel")
		visit.conversation.interact($Player)
		await tick(.2)
		var count:=0
		for i in 75:
			if not story.speech: break
			if story.speech.answers.is_empty():
				await advance()
			else:
				var index:int=route if count==0 else route%2
				var id:String=["e62_listen","e62_room","e62_doubt"][index] if count==0 else ["e62_gift","e62_pincheck"][index]
				story.speech.answers[index].pressed.emit()
				count+=1
				await tick(.25)
				check(story.speech.line.character=="s5_andrey" and story.speech.line.text==id,"Selected reply")
				check(story.speech.voice.stream==story.speech.source.voices[id],"Reply audio")
				check(story.history.count("s5_andrey\t"+id)>=1 and not story.history.has("◇\t"+id),"Reply transcript")
		check(count==2 and visit.consulted and not story.modal,"Completion")
		check(visit.session!=null and GameState.is_in_cutscene,"Automatic session start")
		var expected:int=baseline+[2,0,0][route]
		check(visit.trust==expected,"Trust")
		var slot:="user://test62.json"
		check(story.Slots.save_slot(slot,story),"Save")
		visit.restore(initial)
		check(story.Slots.load_slot(slot,story),"Load")
		check(visit.consulted and visit.trust==expected and not visit.conversation.can_interact,"Persistence")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
		await tick(.2)
	print("STEP 6.2 PASS" if failures==0 else "STEP 6.2 FAIL"," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
