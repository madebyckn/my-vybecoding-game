class_name RealityEventManager
extends RefCounted
## Each effect owns its undo operation. Only persistent event IDs leave the scene.
var events: Array[RealityEvent] = [
	RealityEvent.new("chair",1,"Armchair849"),
	RealityEvent.new("tilt",1,"FramedPainting853"),
	RealityEvent.new("book",1,"Detail941"),
	RealityEvent.new("light",1,"BedsideLamp",0.,.8),
	RealityEvent.new("delay",1,"GrandfatherClock925",36.,.7,110.),
	RealityEvent.new("drawer",2,"Desk846/EastDrawer"),
	RealityEvent.new("missing",2,"Edge1376",32.),
	RealityEvent.new("trace",2,"Armchair849",26.),
	RealityEvent.new("shadow",2,"Pendant875",9.,.5,96.,false),
	RealityEvent.new("stop",3,"GrandfatherClock862",19.),
	RealityEvent.new("photo",3,"Detail1286",30.),
	RealityEvent.new("seat",3,"Armchair855",42.),
	RealityEvent.new("periphery",3,"Player",4.,.48,120.,false),
	RealityEvent.new("outside",3,"Exterior/CloudLight",17.,.5,132.,false),
	RealityEvent.new("dim",4,"FloorLamp",24.,.62,125.),
	RealityEvent.new("ornament",4,"FramedPainting860",45.)
]
var automatic: bool = true
var state: ApartmentStateController
var active: Dictionary[String, Callable] = {}
var until: Dictionary[String, float] = {}
var available: Dictionary[String, float] = {}
var elapsed: float
var next: float = 14.
var rng := RandomNumberGenerator.new()



func _init(owner: ApartmentStateController) -> void:
	state = owner
	for event: RealityEvent in events:
		if event.id in GameState.reality_changes and event.minimum_stage <= GameState.apartment_stage:
			replay(event)


## A saved lamp event means the lamp was off before it was affected.
func replay(event: RealityEvent) -> void:
	if event.minimum_stage > GameState.apartment_stage:
		return
	if event.id == "light":
		var lamp: HouseholdControl = state.home.get_node(event.target)
		lamp.set_active(false,true)
	if trigger(event,true) and event.id in ["light","drawer"]:
		var control: HouseholdControl = state.home.get_node(event.target)
		control.set_active(true,true)


func _visible(point: Vector3, target: Node3D) -> bool:
	var cam: Camera3D = state.camera
	if not cam.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(cam.global_position,point,3,[state.player.get_rid()])
	var hit: Dictionary = cam.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target or target.is_ancestor_of(hit.collider) or hit.position.distance_to(point)<.19


func observed(event: RealityEvent) -> bool:
	var node: Node3D = state.home.get_node(event.target)
	if event.id == "book" and (_visible(Vector3(-5.59,.76,-5.1),node) or _visible(Vector3(-6.69,.88,4.49),node)):
		return true
	if event.id == "trace" and _visible(Vector3(-4.21,.06,-3.28),node):
		return true
	if node is MeshInstance3D and _visible(node.global_position,node):
		return true
	for child: Node in node.get_children():
		if child is MeshInstance3D and _visible(child.to_global(child.get_aabb().get_center()),node):
			return true
	return _visible(node.global_position + Vector3.UP*.1,node)


func tick(delta: float) -> void:
	elapsed += delta
	for event: RealityEvent in events:
		if not until.has(event.id):
			continue
		var remaining: float = until[event.id]-elapsed
		if event.id in ["shadow","outside","periphery"]:
			var fade: float = smoothstep(0.,1.5,minf(remaining,event.duration-remaining))
			if event.id == "periphery":
				state.peripheral = fade
			else:
				var lamp: Light3D = state.home.get_node(event.target)
				lamp.light_energy = lamp.get_meta("steady") * (1.-.47*fade)
		if remaining<=0. and (not event.require_hidden or not observed(event)) and _safe_to_move(event):
			end(event.id)
	if not automatic or GameState.apartment_stage==0 or elapsed<next or GameState.is_player_input_locked or GameState.is_in_cutscene or GameState.is_in_dialogue:
		return
	next = elapsed + rng.randf_range(21.,48.)
	# Story changes have fixed priority, positions and destinations. Only fleeting
	# perceptions are drawn from the weighted pool in normal play.
	for event: RealityEvent in events:
		if event.persistent and trigger(event):
			return
	random_event(false)


func random_event(manual: bool) -> bool:
	var choices: Array[RealityEvent] = events.duplicate()
	while not choices.is_empty():
		var event: RealityEvent = choices.pop_at(rng.randi_range(0,choices.size()-1))
		if (manual or (not event.persistent and rng.randf() < event.probability)) and trigger(event, manual):
			return true
	return false


func _safe_to_move(event: RealityEvent) -> bool:
	if event.id not in ["chair","seat","drawer"]:
		return true
	var target: Node3D = state.home.get_node(event.target)
	var distance: Vector3 = state.player.global_position - target.global_position
	return Vector2(distance.x,distance.z).length() > (0.81 if event.id == "drawer" else 1.26)


func trigger(event: RealityEvent, manual: bool = false) -> bool:
	var key: String = event.id
	if active.has(key) or GameState.apartment_stage < event.minimum_stage:
		return false
	if not _safe_to_move(event) or (not manual and (elapsed < available.get(key,0.) or (event.require_hidden and observed(event)))):
		return false
	var node: Node3D = state.home.get_node(event.target)
	var t: Transform3D = node.transform
	var undo: Callable = func() -> void: node.transform = t
	match key:
		"chair","seat":
			node.position += Vector3(-.103,0.,.073) if key=="chair" else Vector3(.18,0.,.12)
			node.rotate_y(.071 if key=="chair" else -.13)
		"tilt","ornament":
			node.rotate_object_local(Vector3.BACK,.052 if key=="tilt" else -.13)
		"book":
			node.position = Vector3(-6.69,.878,4.49)
			node.rotation.y = -.44
		"drawer","light","dim":
			var control := node as HouseholdControl
			var desired: bool = key != "dim"
			if control.active==desired or (control._tween and control._tween.is_running()):
				return false
			control.set_active(desired)
			undo = func() -> void: control.set_active(not desired,true)
		"delay":
			node.set("delay",7.)
			undo = func() -> void: node.set("delay",0.)
		"stop":
			node.set("stopped",true)
			undo = func() -> void: node.set("stopped",false)
		"missing":
			var shown: bool = node.visible
			node.hide()
			undo = func() -> void: node.visible = shown
		"trace":
			state.stain = .78
			state.refresh()
			undo = func() -> void:
				state.stain = 0.
				state.refresh()
		"photo":
			state.photo = .88
			state.refresh()
			undo = func() -> void:
				state.photo = 0.
				state.refresh()
		"periphery":
			undo = func() -> void: state.peripheral = 0.
		"shadow","outside":
			var lamp := node as Light3D
			var initial: float = lamp.light_energy
			lamp.set_meta("steady",initial)
			undo = func() -> void:
				lamp.light_energy = initial
				lamp.remove_meta("steady")
		_: return false
	active[key] = undo
	available[key] = elapsed + event.cooldown
	if event.persistent:
		if key not in GameState.reality_changes:
			GameState.reality_changes.append(key)
	else:
		until[key] = elapsed+event.duration
	EventBus.reality_event_started.emit(key,event.persistent)
	return true


## Drop scene-bound callbacks on exit without discarding the story record.
func detach() -> void:
	active.clear()
	until.clear()


func end(key: String) -> void:
	if active.has(key):
		active[key].call()
		active.erase(key)
		until.erase(key)
		GameState.reality_changes.erase(key)
		EventBus.reality_event_ended.emit(key)


func reset_temporary() -> void:
	for key: String in until.keys():
		end(key)
	next = elapsed + 22.


func reconcile(stage: int) -> void:
	for event: RealityEvent in events:
		if event.minimum_stage>stage:
			end(event.id)
	if stage==0:
		available.clear()
		next = elapsed + 14.
