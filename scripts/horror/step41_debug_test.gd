extends "res://scripts/core/apartment_atmosphere.gd"
## F6 regression test. Run with the default 1280x720 canvas in a debug build.
var panel: RealityDebugPanel
var failures: int = 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		failures += 1


func _click(key: String) -> void:
	var button := panel.find_child(key,true,false) as Control
	var center := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	get_viewport().push_input(motion,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event,true)
	await get_tree().process_frame


func _ready() -> void:
	super._ready()
	if not OS.is_debug_build():
		get_tree().quit()
		return
	_next_light = INF # Isolate event-driven lighting from ordinary neighbours.
	var logic: SanityController = $SanityController
	var manager := logic.manager
	panel = logic.get_node("RealityDebugPanel")
	TranslationServer.set_locale("ru")
	GameState.reduce_distortion = false
	await get_tree().create_timer(.25).timeout
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().create_timer(.15).timeout
	_check(not panel.visible and panel.gate.visible,"PIN required")
	panel.pin.text="x"
	panel._submit()
	_check(not panel.visible,"Wrong PIN")
	panel.pin.text=GameState.debug_pin
	panel._submit()
	_check(panel.visible,"F3")
	await get_tree().create_timer(.15).timeout
	await _click("PAUSE41")
	_check(not manager.automatic,"Pause automatic events")
	var snapshot: Dictionary[MeshInstance3D,Array] = {}
	for n: Node in find_children("*","MeshInstance3D",true,false):
		var mesh := n as MeshInstance3D
		if mesh==logic.state.city.moon or mesh in logic.state.city.fragments or logic.state.architecture.root.is_ancestor_of(mesh):
			continue
		snapshot[mesh]=[mesh.transform,mesh.mesh,mesh.material_overlay,mesh.material_override,mesh.visible]
	var count := get_child_count(true)
	panel.sliders[0].value=37.
	_check(GameState.apartment_stage==4 and panel.stages.selected==4,"Sanity slider")
	panel.patients.value=3.
	_check(GameState.completed_patients==3,"Patient count")
	panel.patients.value=0.
	for i: int in 4:
		panel.sliders[i+1].value=.18+i*.12
		_check(is_equal_approx(logic.amounts[i],.18+i*.12),"Profile slider "+str(i))
	await _click("REALITY_REDUCE")
	_check(logic.state.low_motion,"Reduce distortion")
	await _click("REALITY_REDUCE")
	_check(not logic.state.low_motion,"Restore optics")
	await _click("NORMAL41")
	for i: int in range(5,10):
		panel.sliders[i].value=.42
		var knobs: Array[float]=[logic.state.scale_all,logic.state.architecture_gain,logic.state.exterior_gain,logic.state.camera_gain,manager.frequency]
		_check(is_equal_approx(knobs[i-5],.42),"Intensity "+str(i))
		panel.sliders[i].value=1.
	panel.category.select(1)
	panel.category.item_selected.emit(1)
	await get_tree().create_timer(.1).timeout
	await _click("SLOW41")
	panel.stages.select(3)
	panel.stages.item_selected.emit(3)
	_check(logic.state.last_level==3.,"Instant switch")
	await _click("SLOW41")
	await _click("NORMAL41")
	panel.category.select(0)
	panel.category.item_selected.emit(0)
	await get_tree().create_timer(.1).timeout
	_check(not manager.force_trigger_event("unknown") and manager.error=="NO_OBJECT","Missing target")
	for i: int in manager.events.size():
		var id := manager.events[i].id
		panel.choices.select(i)
		panel.choices.item_selected.emit(i)
		_check(panel._selected()==id and panel.description.text=="DESC_"+id,"Select "+id)
		await _click("RUN41")
		_check(manager.active.has(id) and manager.last_id==id and panel.status.text.contains(tr("START41")),"Run "+id)
		await _click("LAST41")
		_check(manager.active.size()==1 and manager.history.size()>1 and manager.history[1]==id,"Replay "+id)
		await _click("ONE41")
		_check(manager.active.is_empty() and GameState.apartment_stage==0 and not manager.automatic,"End "+id)
	panel.history.select(1)
	panel.history.item_selected.emit(1)
	_check(panel._selected()==manager.last_id,"History")
	for i: int in 11:
		panel.category.select(i)
		panel.category.item_selected.emit(i)
		_check(panel.choices.item_count>0,"Category "+str(i))
	panel.search.text="фарфор"
	panel.search.text_changed.emit("фарфор")
	_check(panel._selected()=="china","Search")
	await _click("RND41")
	_check(manager.active.size()==1,"Random")
	await _click("TEMP41")
	_check(manager.until.is_empty(),"Temporary reset")
	for i: int in 3:
		await _click("ENDWORLD41")
		_check(manager.active.size()==9 and GameState.apartment_stage==5,"Collapse")
		await _click("NORMAL41")
		_check(manager.active.is_empty() and GameState.apartment_stage==0,"Restore")
	await _environment_controls(logic)
	_check_combinations(logic)
	logic.select_stage(4)
	await get_tree().create_timer(.32).timeout
	await _click("NORMAL41")
	_check(logic.state.architecture.weight==0. and get_child_count(true)==count and logic.state.city.lights.is_empty(),"Interrupted blend")
	for mesh: MeshInstance3D in snapshot:
		var prior: Array=snapshot[mesh]
		_check(mesh.transform.is_equal_approx(prior[0]) and mesh.mesh==prior[1] and mesh.material_overlay==prior[2]
			and mesh.material_override==prior[3] and mesh.visible==prior[4],str(mesh.get_path()))
	Input.parse_input_event(key)
	await get_tree().create_timer(.1).timeout
	_check(not panel.visible and logic.state.player.is_physics_processing(),"Return to player")
	print("F3 events ",manager.events.size()," • meshes ",snapshot.size()," • failures ",failures)
	print("STEP 4.1 PASS" if failures==0 else "STEP 4.1 FAIL")
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)


func _check_combinations(logic: SanityController) -> void:
	var manager:=logic.manager
	var architecture:=logic.state.architecture
	var gradual:=logic.gradual
	logic.gradual=false
	# Try both orders. A manual replacement must run its predecessor's undo first.
	for group: Array in RealityEventManager.CONFLICTS:
		for first: String in group:
			for second: String in group:
				if first==second: continue
				_check(manager.force_trigger_event(first),"Conflict start "+first)
				manager.tick(.25)
				_check(manager.force_trigger_event(second),"Conflict replace "+second)
				_check(not manager.active.has(first) and manager.active.size()==1,"Conflict "+first+" / "+second)
				manager.end(second)
	# Run every event alongside other owners and refresh profiles mid-animation.
	for pass_index: int in 2:
		logic.select_stage(5)
		for event: RealityEvent in manager.events:
			_check(manager.force_trigger_event(event.id),"Combined "+event.id)
			manager.tick(.024)
			logic.state.refresh()
		_check(architecture.expansion>0.,"Picture lost on profile refresh")
		logic.select_stage(2)
		for event: RealityEvent in manager.events:
			_check(event.minimum_stage<=2 or not manager.active.has(event.id),"Stage removal "+event.id)
		logic.select_stage(4)
		logic.restore()
		_check(manager.active.is_empty() and manager.until.is_empty() and manager.manual_timers.is_empty(),"Timer residue")
		_check(architecture.overrides.is_empty() and architecture.expansion==0. and architecture.swing==0.,"Architecture residue")
		_check(logic.state.extra_vision==Vector3.ZERO and logic.state.player.perception_fov==0.,"Camera residue")
		for part: Node3D in architecture.groups.values():
			_check(not part.visible,"Visible after reset "+str(part.name))
	logic.gradual=gradual


func _pick(menu: OptionButton,index: int) -> void:
	menu.select(index)
	menu.item_selected.emit(index)
	for i: int in 3: await get_tree().process_frame


func _environment_controls(logic: SanityController) -> void:
	var arch:=logic.state.architecture
	var lights:=panel.lights
	var start_colors: Dictionary[String,Color]={}
	for id: String in lights.sources: start_colors[id]=lights.sources[id].light_color
	var old_gradual:=logic.gradual
	logic.gradual=false
	for i: int in 6:
		logic.select_stage(i)
		var height: float=[4.,4.2,4.6,5.2,6.2,7.4][i]
		_check(is_equal_approx($Slab4.position.y-.1,height),"Ceiling stage "+str(i))
		_check(is_equal_approx($Trim17.position.y+.06,height),"Cornice stage "+str(i))
		for top: MeshInstance3D in arch.tops:
			if i>0: _check(is_equal_approx(top.position.y+top.scale.y*.5,height),"Wall extension")
	for stage: int in [0,5]:
		TranslationServer.set_locale("ru" if stage==0 else "en")
		logic.select_stage(stage)
		if stage==5:
			await _pick(panel.category,0)
			await _click("PAUSE41")
		_check(logic.manager.automatic==(stage==5),"Scheduler state")
		await _pick(panel.category,11)
		var automatic_rise:=DreamArchitecture.CEILING_HEIGHTS[stage]-4.
		_check(not panel.manual_ceiling.button_pressed and not panel.ceiling.editable,"Ceiling defaults to automatic")
		await _click("MAX43")
		_check(arch.ceiling_override<0. and is_equal_approx(arch.rise,automatic_rise),"Disabled manual ceiling")
		await _click("MANUAL_CEILING43")
		_check(panel.ceiling.editable and panel.speed_slider.editable,"Enable manual ceiling")
		await _click("HEIGHT43")
		await _click("SPEED43")
		_check(arch.rise>1. and arch.rise<2. and panel.speed>1.3,"Height and speed")
		var initial:=arch.rise
		await _click("UP43")
		await _click("UP43")
		await get_tree().create_timer(.18).timeout
		_check(arch.rise>initial and arch.rose.visible,"Raise")
		for item: Node3D in arch.roofs:
			_check(is_equal_approx(item.position.y,arch.roofs[item].y+arch.rise),"Detached "+str(item.name))
		_check(is_equal_approx(arch.rose.position.y,arch.rise) and arch.fixture.mesh==arch.hanging,"Fixture")
		var peak:=arch.rise
		await _click("DOWN43")
		await get_tree().create_timer(.16).timeout
		_check(arch.rise<peak,"Lower")
		await _click("MAX43")
		_check(is_equal_approx(arch.rise,3.4) and panel.direction==0.,"Maximum height")
		_check(is_equal_approx(arch.ceiling_batch.get_blend_shape_value(0),1.),"Ceiling filigree")
		if stage==5: await _click("HEIGHT43")
		await _click("MANUAL_CEILING43")
		await get_tree().create_timer(.32).timeout
		_check(arch.rise>0. and arch.rise<3.4,"Smooth release")
		await get_tree().create_timer(.56).timeout
		_check(arch.ceiling_override<0. and is_equal_approx(arch.rise,automatic_rise),"Automatic profile resumed")
		await _click("MANUAL_CEILING43")
		await _click("MAX43")
		await _click("RESET_HEIGHT43")
		await get_tree().create_timer(.9).timeout
		_check(not panel.manual_ceiling.button_pressed and arch.ceiling_override<0. and is_equal_approx(arch.rise,automatic_rise),"Stage-aware reset")
		_check(GameState.apartment_stage==stage,"Ceiling reset kept stage")
		await _click("MANUAL_CEILING43")
		await _click("MAX43")
		logic.select_stage(3)
		await get_tree().create_timer(.9).timeout
		_check(panel.manual_ceiling.button_pressed and is_equal_approx(arch.rise,3.4),"Stage preserves manual override")
		await _click("MANUAL_CEILING43")
		await get_tree().create_timer(.9).timeout
		_check(is_equal_approx(arch.rise,1.2),"Return to current stage")
		logic.select_stage(stage)
		await _pick(panel.category,12)
		_check(panel.light_info.text.contains("Текущая стадия" if stage==0 else "Current stage"),"Flicker diagnostics")
		await _click("AUTO_LIGHT43")
		_check(not GameState.auto_flicker,"Disable automatic flicker")
		await _click("AUTO_LIGHT43")
		_check(GameState.auto_flicker,"Enable automatic flicker")
		for key: String in ["FREQ_LIGHT43","POWER43","DURATION43"]:
			await _click(key)
		_check(lights.duration>3.9 and lights.intensity<.6 and lights.frequency>1.2,"Flicker settings")
		await _pick(panel.rooms,0)
		await _pick(panel.lamps,2)
		var desk_energy: float=$Desk846/DeskGlow.light_energy
		var pendant_energy: float=$Pendant875.light_energy
		for repeat: int in 2:
			await _click("FAULT43")
			_check($Desk846/DeskGlow.light_energy<desk_energy and $Pendant875.light_energy==pendant_energy,"Fault selection")
			lights.tick(3.9)
			_check($Desk846/DeskGlow.light_energy==desk_energy,"Fault recovery")
		await _pick(panel.lamps,0)
		await _click("FAULT43")
		_check($Desk846/DeskGlow.light_energy<desk_energy and $Pendant875.light_energy<pendant_energy,"Room fault")
		$Desk846/DeskLamp.set_active(false,true)
		await _click("FAULT43")
		_check($Desk846/DeskGlow.light_energy==0. and $Pendant875.light_energy<pendant_energy,"Off lamp excluded")
		await _click("RESTORE_LIGHT43")
		_check($Desk846/DeskGlow.light_energy==0. and $Pendant875.light_energy==pendant_energy,"Reset during fault")
		$Desk846/DeskLamp.set_active(true,true)
		await _pick(panel.lamps,2)
		await _click("FLICKER43")
		await get_tree().create_timer(.15).timeout
		_check(lights.enabled and lights.colors.size()==1 and lights.colors.has("Desk846/DeskGlow"),"Flicker target")
		await _click("FLICKER43")
		_check(not lights.enabled and lights.colors.is_empty(),"Stop flicker")
		$Desk846/DeskLamp.set_active(false,true)
		await _click("SINGLE43")
		lights.tick(.4)
		_check($Desk846/DeskGlow.light_energy>0. and not $Desk846/DeskLamp.active,"Unlit lamp preview")
		lights.tick(lights.duration)
		_check($Desk846/DeskGlow.light_energy==0. and lights.borrowed.is_empty(),"Unlit lamp recovery")
		$Desk846/DeskLamp.set_active(true,true)
		for i: int in panel.rooms.item_count:
			await _pick(panel.rooms,i)
			for j: int in range(1,panel.lamps.item_count):
				await _pick(panel.lamps,j)
				await _click("SINGLE43")
				lights.tick(.4)
				var id:=lights.selected()[0]
				_check(lights.pulse==[id] and lights.sources[id].light_color!=start_colors[id],"Single "+id)
			await _click("RANDOM43")
			_check(lights.pulse.size()==1 and lights.pulse[0] in lights.sources,"Random")
			await _click("ROOM_OFF43")
			_check(lights.dark.size()==panel.lamps.item_count-1,"Room blackout")
			await _click("RESTORE_LIGHT43")
		await _click("ALL_OFF43")
		for id: String in lights.sources:
			_check(lights.sources[id].light_color==Color.BLACK,"Blackout "+id)
		await _click("HALL_OFF43")
		for i: int in 3:
			lights.tick(.52)
			_check(lights.dark.size()==lights.sources.size()-2+i,"Corridor "+str(i))
		await _click("HALL_OFF43")
		_check(not lights.dark.has("Sconce974"),"Restart sequence")
		await _click("RESTORE_LIGHT43")
		_check(lights.dark.is_empty() and lights.colors.is_empty(),"Restore lights")
		await _click("ALL_OFF43")
		await _click("FLICKER43")
		await _pick(panel.category,11)
		await _click("MANUAL_CEILING43")
		await _click("MAX43")
		await _click("DOWN43")
		await _click("NORMAL41")
		_check(arch.rise==0. and panel.direction==0. and not lights.enabled and not panel.flicker.button_pressed,"Global reset")
		for id: String in lights.sources:
			_check(lights.sources[id].light_color==start_colors[id],"Restored "+id)
		if stage==5:
			await _pick(panel.category,0)
			await _click("PAUSE41")
		print("F3 ceiling and lighting • stage ",stage," • ",lights.sources.size()," lamps • failures ",failures)
	TranslationServer.set_locale("ru")
	logic.gradual=old_gradual
	await _pick(panel.category,0)
