extends "res://scripts/core/apartment_atmosphere.gd"

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	super._ready()
	$SanityController.manager.automatic = false
	await get_tree().physics_frame
	check($Evening.playing and $Evening.stream.loop, "Room ambience")
	for pane in [$Rain368, $Rain408, $Rain450, $Rain464]:
		var rain: Array[Node] = pane.find_children("*", "AudioStreamPlayer3D", false, false)
		check(rain.size() == 1 and rain[0].stream.loop and rain[0].playing, "Window rain")
	$EnfiladeSouth.interact($Player)
	check($EnfiladeSouth.find_children("*", "AudioStreamPlayer3D", false, false).size() == 1, "Door hinge")
	check($EnfiladeNorth.find_children("*", "AudioStreamPlayer3D", false, false).is_empty(), "Duplicate hinge")
	await get_tree().create_timer(.72).timeout
	check(not $EnfiladeSouth._open and not $EnfiladeNorth._open, "Paired closure")
	$FrontDoor.interact($Player)
	check(not $FrontDoor._open and $FrontDoor.find_children("*", "AudioStreamPlayer3D", false, false).size() == 1, "Locked door")
	$FrontDoor.interact($Player)
	check($FrontDoor.find_children("*", "AudioStreamPlayer3D", false, false).size() == 1, "Locked handle spam")
	var drawer: HouseholdControl = $Desk846/EastDrawer
	drawer.set_active(false, true)
	drawer.set_active(true)
	var slide := drawer.find_children("*", "AudioStreamPlayer3D", false, false)
	check(slide.size()==1 and slide[0].stream.resource_path.ends_with("/drawer.ogg"), "Drawer opening")
	$LarderLeft.set_active(true, true)
	check($LarderLeft.find_children("*", "AudioStreamPlayer3D", false, false).is_empty(), "Silent cupboard reset")
	$LarderLeft.set_active(false)
	await get_tree().create_timer(.57).timeout
	var closed := $LarderLeft.find_children("*", "AudioStreamPlayer3D", false, false)
	check(closed.any(func(n:Node)->bool: return n.stream.resource_path.ends_with("/cabinet_shut.ogg")), "Cupboard stop")
	drawer.set_active(false)
	var slides := drawer.find_children("*", "AudioStreamPlayer3D", false, false)
	check(slides.any(func(n:Node)->bool: return n.stream.resource_path.ends_with("/drawer_back.ogg")), "Drawer closing")
	$KitchenTap.set_active(true)
	check($KitchenTap._water.playing and $KitchenTap._water.stream.loop, "Tap running")
	$KitchenTap.set_active(false, true)
	check(not $KitchenTap._water.playing, "Tap reset")
	freeze_clocks = true
	_wall_tick.stop()
	for clock in _clocks:
		clock._tick.stop()
	await get_tree().create_timer(1.2).timeout
	check(not _wall_tick.playing, "Frozen wall clock")
	for clock in _clocks:
		check(not clock._tick.playing, "Frozen pendulum")
	freeze_clocks = false
	$GrandfatherClock862.stopped = true
	var ticking := false
	for i in 85:
		await get_tree().physics_frame
		ticking = ticking or $GrandfatherClock858._tick.playing
		check(not $GrandfatherClock862._tick.playing, "Stopped clock")
	check(ticking, "Pendulum restarted")
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	print("STEP 5.3 PASS" if failures == 0 else "STEP 5.3 FAIL")
	get_tree().quit(failures)
