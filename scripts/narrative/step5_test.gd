extends "res://scripts/core/apartment_atmosphere.gd"
## F6 in a debug build. Aim from walkable positions, then use the real input path.
var failures: int
var story: OfficeStory
var player: FirstPersonPlayer

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		await wait_seconds(.045)

func focus(held: bool) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=held
	Input.parse_input_event(e)
	await wait_seconds(.05)

func aim(obj: OfficeClue) -> void:
	var x: float=-2.59
	if obj.target_id in ["watch","letter"]: x=-3.85
	if obj.target_id=="ledger": x=-4.29
	player.global_position=Vector3(x,.01,-4.24)
	var d:=obj.global_position-player._camera.global_position
	player.rotation.y=atan2(-d.x,-d.z)
	player._head.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
	await wait_seconds(.18)
	check(player._find_target()==obj,"Target "+obj.target_id)

func inspect() -> void:
	# The headless display driver cannot capture a mouse. Use the same ray
	# and interaction path with an explicit active frame in that driver only.
	if DisplayServer.get_name()=="headless":
		player._pending_interact=true
		player._update_interaction(0.,true)
		await wait_seconds(.1)
	else: await key(KEY_E)

func _ready() -> void:
	super._ready()
	story=$OfficeStory
	player=$Player
	await wait_seconds(.2)
	var logic: SanityController=$SanityController
	logic.gradual=false
	logic.manager.next=INF
	for i: int in [1,2,3,4,0]:
		logic.select_stage([3,0,1,4,5][i])
		var obj:=story.items[i]
		var origin:=obj.global_transform
		await aim(obj)
		await inspect()
		if not story.view:
			check(false,"Inspect "+obj.target_id)
			continue
		await focus(true)
		await wait_seconds(.32)
		await focus(false)
		await wait_seconds(.3)
		check(story.view.progress==0. and not story.speech,"Cancel focus")
		await focus(true)
		await wait_seconds(2.)
		await focus(false)
		check(story.speech!=null and GameState.is_in_dialogue,"Memory")
		if story.speech:
			var is_intro:=story.speech.subtitle.text==tr("s5_small")
			check(is_intro==(obj.target_id=="ledger"),"Mentor introduction belongs to ledger")
			if is_intro: check(story.speech.voice.bus==&"Mentor","Mentor voice routing")
		await key(KEY_SPACE)
		if i==0 and story.speech:
			await key(KEY_TAB)
			check(story.speech.archive.visible,"History")
			await key(KEY_TAB)
			for j: int in 2:
				await key(KEY_E)
				await key(KEY_SPACE)
			check(story.speech.answers.size()==2,"Choices")
			if story.speech.answers.size()==2:
				story.speech.answers[1].pressed.emit()
				await key(KEY_SPACE)
				check(story.speech.subtitle.text==tr("s5_verify"),"Selected reply")
				await key(KEY_E)
				await key(KEY_SPACE)
				check(story.speech.subtitle.text==tr("s5_compare"),"Watch branch")
		await key(KEY_E)
		await key(KEY_ESCAPE)
		check(not story.modal and not GameState.is_player_input_locked and not GameState.is_in_dialogue,"Release")
		check(obj.model.visible and obj.global_transform==origin and obj.memory.discovered(),"Restoration")
		await inspect()
		check(story.view!=null and story.view.revealed,"Repeat")
		if obj.target_id=="ledger":
			await focus(true)
			await wait_seconds(2.)
			await focus(false)
			check(not story.speech,"Do not replay Mentor introduction")
		await key(KEY_E)
	check(GameState.clues_found.size()==5,"Deduplication")
	var data:=story.serialize()
	story.deserialize(JSON.parse_string(JSON.stringify(data)))
	check(data==story.serialize(),"Save round trip")
	# Keep acceptance checks isolated from player slots.
	var slot:="user://test51_%s.json"%OS.get_process_id()
	check(OfficeStory.Slots.save_slot(slot,story),"Write checkpoint")
	story._reset(true)
	check(OfficeStory.Slots.load_slot(slot,story) and story.serialize()==data,"Load checkpoint")
	var bad:=FileAccess.open(slot,FileAccess.WRITE)
	bad.store_string('{"version":1}')
	bad.close()
	check(not OfficeStory.Slots.load_slot(slot,story) and story.serialize()==data,"Invalid checkpoint")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	var lines:=preload("res://resources/dialogue/office.tres")
	check(lines.voices.size()==48,"Dialogue coverage")
	for stream: AudioStream in lines.voices.values():
		check(stream!=null and stream.get_length()>.5,"Voice asset")
	await key(KEY_J)
	if story.book:
		story.book.section(2)
		check(story.book.headings.size()==5,"Journal memories")
		await key(KEY_J)
	else: check(false,"Journal failed to open")
	if story.panel:
		story.panel.open_panel()
		story.panel.find_child("s5_replay",true,false).pressed.emit()
		await key(KEY_ESCAPE)
		check(story.panel.visible and data==story.serialize(),"F3 preview")
		await key(KEY_F3)
	check(player.is_physics_processing() and (DisplayServer.get_name()=="headless" or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED),"Player restored")
	await wait_seconds(.35)
	print("STEP 5 PASS" if failures==0 else "STEP 5 FAIL")
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
