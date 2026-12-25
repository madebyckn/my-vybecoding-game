extends "res://scripts/core/apartment_atmosphere.gd"
## F6 regression test. Run with the default 1280x720 canvas in a debug build.
var panel: RealityDebugPanel
var failures: int = 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		failures += 1


func _click(key: String) -> void:
	var button := panel.find_child(key,true,false) as Button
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
	_check(panel.visible,"F3")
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
