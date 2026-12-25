extends "res://scripts/core/apartment_atmosphere.gd"

const Foley = preload("res://scripts/narrative/PropAudio.gd")
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	super._ready()
	$SanityController.manager.automatic = false
	await get_tree().physics_frame
	var sound: Node = $HouseAudio
	check(sound.music.playing and sound.music.stream.loop and sound.music.bus==&"Music","Music loop")
	check(sound.panes.size()==4 and sound.rugs.size()==5,"Windows and rugs")
	for rug in sound.rugs:
		check(sound.surface(rug.global_position)=="felt","Carpet")
	check(sound.surface(Vector3(0,0,-2))=="oak","Parquet")
	check(sound.surface(Vector3(3,0,3))=="tile","Ceramic")
	for i in 6:
		var old:int=sound.previous
		$Player.footstep_triggered.emit()
		check(old!=sound.previous,"Repeated footstep")
	for i in 4:
		sound._outside(i)
		check(sound.distant.playing and sound.distant.bus==&"Ambience","Outside event")
	check(Foley.contact("cup")!=Foley.contact("wine"),"Porcelain and glass")
	var story:OfficeStory=$OfficeStory
	var dialogue:=preload("res://resources/dialogue/office.tres")
	var count_before:=get_child_count()
	for voice:AudioStream in dialogue.voices.values():
		Foley.play(self,voice,-12.)
	check(get_child_count()==count_before,"No dialogue allowed through inspection audio")
	var objects:=story.items.duplicate()
	for id:String in preload("res://scripts/narrative/HouseholdItems.gd").PLACES:
		objects.append(get_node(id))
	for item:OfficeClue in objects:
		story._inspect(null,item)
		check(story.speech==null,"Unexpected speech on pickup "+item.target_id)
		check(Foley.is_effect(Foley.contact(item.target_id)),"Pickup sound "+item.target_id)
		for part:String in story.view.prop.joints:
			for opening:bool in [true,false]:
				check(Foley.is_effect(Foley.motion(item.target_id,part,opening)),"Mechanism sound "+part)
		story._close()
		await get_tree().process_frame
	print("Inspection audio checked: ",objects.size()," props, ",dialogue.voices.size()," excluded voices")
	story._inspect(null,$locket)
	story.view.prop.activate("lid")
	await get_tree().create_timer(.1).timeout
	var clips:=story.view.find_children("*","AudioStreamPlayer",false,false)
	check(not clips.is_empty(),"Locket sound")
	for clip in clips:
		check(clip.stream.resource_path.begins_with("res://assets/audio/house/") and clip.bus==&"SFX","Foley routing")
	story._close()
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	print("STEP 5.6 PASS" if failures==0 else "STEP 5.6 FAIL")
	get_tree().quit(failures)
