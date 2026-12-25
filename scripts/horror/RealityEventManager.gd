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
	RealityEvent.new("ornament",4,"FramedPainting860",45.),
	RealityEvent.new("tea",2,"TeaSteam1558",19.,.48,67.,true),
	RealityEvent.new("spoon",1,"Velvet1128",16.,.54,69.,true),
	RealityEvent.new("stack",1,"Detail940",22.,.60,71.,true),
	RealityEvent.new("titles",2,"Bookshelf851/Print420",31.,.66,73.,true),
	RealityEvent.new("note",2,"Desk846/Print87",28.,.72,75.,true),
	RealityEvent.new("reverse",2,"GrandfatherClock925",17.,.78,77.,false),
	RealityEvent.new("spin",3,"GrandfatherClock858",12.,.84,79.,false),
	RealityEvent.new("still",3,"Hour",23.,.48,81.,false),
	RealityEvent.new("ajar",2,"LarderLeft",17.,.54,83.,true),
	RealityEvent.new("shut",2,"Desk846/WestDrawer",14.,.60,85.,true),
	RealityEvent.new("empty",2,"ConsoleLamp",21.,.66,87.,true),
	RealityEvent.new("echo",3,"Armchair849",18.,.72,89.,true),
	RealityEvent.new("steps",3,"HallGlow",24.,.78,91.,false),
	RealityEvent.new("phantom",3,"Drape381",11.,.84,93.,true),
	RealityEvent.new("rug",3,"Rug850/Detail1",21.,.48,95.,true),
	RealityEvent.new("glyph",2,"Rain368",25.,.54,97.,false),
	RealityEvent.new("blank",3,"FramedPainting861/Detail1",24.,.60,99.,true),
	RealityEvent.new("swing",3,"interior10",17.,.66,101.,false),
	RealityEvent.new("door",3,"HallGlow",36.,.72,103.,true),
	RealityEvent.new("stairs",4,"HallGlow",44.,.78,105.,true),
	RealityEvent.new("china",3,"Basin1088",28.,.84,107.,false),
	RealityEvent.new("library",4,"Desk846",37.,.48,109.,false),
	RealityEvent.new("machine",4,"GrandfatherClock925",45.,.54,111.,false),
	RealityEvent.new("roots",4,"Desk846",40.,.60,113.,false),
	RealityEvent.new("blackout",1,"Exterior",15.,.66,115.,false),
	RealityEvent.new("pattern",3,"Exterior",27.,.72,117.,false),
	RealityEvent.new("freeze",5,"Rain368",13.,.78,119.,false),
	RealityEvent.new("upward",4,"Rain368",17.,.84,121.,false),
	RealityEvent.new("double",3,"Player",7.,.48,123.,false),
	RealityEvent.new("prism",3,"Player",8.,.54,125.,false),
	RealityEvent.new("bend",4,"Player",10.,.60,127.,false),
	RealityEvent.new("steam",1,"TeaSteam1558",20.,.66,129.,true),
	RealityEvent.new("lift",3,"Edge1376",15.,.72,131.,false),
	RealityEvent.new("expand",4,"FramedPainting860/Detail1",21.,.78,133.,false),
	RealityEvent.new("bleach",2,"Detail1283",24.,.84,135.,true)
]
var frequency: float = 1.
var last_id: String
var history: Array[String] = []
const CONFLICTS := [["missing","lift"],["ornament","expand"],["periphery","double","prism","bend"],["freeze","upward"],["blackout","pattern"],["still","reverse","spin","stop","delay"]]
var manual_timers: Dictionary[String,bool] = {}
var force_mode: bool
var error: String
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
		var age: float = event.duration-remaining
		var intensity: float = smoothstep(0.,.85,minf(remaining,age))*state.scale_all
		if state.forced.has(event.id):
			_animate(event.id,age,intensity)
		if event.id in ["shadow","outside","periphery"]:
			var fade: float = smoothstep(0.,1.5,minf(remaining,event.duration-remaining))
			if event.id == "periphery":
				state.peripheral = fade
			else:
				var lamp: Light3D = state.home.get_node(event.target)
				lamp.light_energy = lamp.get_meta("steady") * (1.-.47*fade)
		if remaining<=0. and (manual_timers.has(event.id) or not event.require_hidden or not observed(event)) and _safe_to_move(event):
			end(event.id)
	if until.size()>=3 or not automatic or frequency<=0. or GameState.apartment_stage==0 or elapsed<next or GameState.is_player_input_locked or GameState.is_in_cutscene or GameState.is_in_dialogue:
		return
	next = elapsed + rng.randf_range(21.,48.)/frequency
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
	if event.id not in ["chair","seat","drawer","ajar","shut"]:
		return true
	var target: Node3D = state.home.get_node(event.target)
	var distance: Vector3 = state.player.global_position - target.global_position
	return Vector2(distance.x,distance.z).length() > (0.81 if event.id == "drawer" else 1.26)


func _valid_target(event: RealityEvent) -> bool:
	if not state.home.has_node(event.target): return false
	match event.id:
		"spoon": return state.home.has_node("Supper10")
		"stack": return state.home.has_node("Detail939")
		"blackout","pattern": return not state.city.lit.is_empty()
	return true


func trigger(event: RealityEvent, manual: bool = false) -> bool:
	var key: String = event.id
	if not _valid_target(event):
		error = "NO_OBJECT"
		return false
	if active.has(key) or (not force_mode and GameState.apartment_stage < event.minimum_stage):
		return false
	if not _safe_to_move(event) or (not manual and (elapsed < available.get(key,0.) or (event.require_hidden and observed(event)))):
		return false
	for group: Array in CONFLICTS:
		if key not in group: continue
		for other: String in group:
			if not active.has(other): continue
			if not manual: return false
			end(other)
	var node: Node3D = state.home.get_node(event.target)
	if not manual and node is HouseholdControl and node.kind==HouseholdControl.Kind.LIGHT:
		if node.switch_revision>0 and not node.active: return false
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
			var initial_active := control.active
			var revision:=control.switch_revision
			if force_mode and control.active==desired:
				control.set_active(not desired,true)
			if control.active==desired or (not force_mode and control._tween and control._tween.is_running()):
				return false
			control.set_active(desired)
			undo = func() -> void:
				if control.switch_revision==revision: control.set_active(initial_active,true)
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
		_:
			undo = _start_extra(key,node)
			if not undo.is_valid(): return false
	state.forced[key] = true
	if key in ["periphery","double","prism","bend"]: state.refresh()
	history.push_front(key)
	if history.size()>15: history.pop_back()
	last_id=key
	active[key] = undo
	available[key] = elapsed + event.cooldown
	if event.persistent:
		if key not in GameState.reality_changes:
			GameState.reality_changes.append(key)
	else:
		until[key] = elapsed+event.duration
		if force_mode: manual_timers[key]=true
	EventBus.reality_event_started.emit(key,event.persistent)
	return true


## Drop scene-bound callbacks on exit without discarding the story record.
func detach() -> void:
	state.forced.clear()
	active.clear()
	until.clear()


func end(key: String) -> void:
	if active.has(key):
		state.forced.erase(key)
		active[key].call()
		active.erase(key)
		until.erase(key)
		manual_timers.erase(key)
		GameState.reality_changes.erase(key)
		if state.forced.is_empty() or key in ["periphery","double","prism","bend"]: state.refresh()
		EventBus.reality_event_ended.emit(key)


func reset_temporary() -> void:
	for key: String in until.keys():
		end(key)
	next = elapsed + 22.


func reconcile(stage: int) -> void:
	for event: RealityEvent in events:
		if event.minimum_stage>stage or (event.id=="machine" and manual_timers.has(event.id)):
			end(event.id)
	if stage==0:
		available.clear()
		next = elapsed + 14.

## The F3 route deliberately ignores eligibility, scheduling and prior activations.
## Physics clearance and object validity are still mandatory.
func force_trigger_event(id: String) -> bool:
	error = "FAILED_EVENT"
	for event: RealityEvent in events:
		if event.id != id: continue
		if not _valid_target(event):
			error = "NO_OBJECT"
			return false
		if not _safe_to_move(event): return false
		end(id)
		force_mode=true
		var ok:=trigger(event,true)
		force_mode=false
		return ok
	error="NO_OBJECT"
	return false


func _start_extra(key: String,node: Node3D) -> Callable:
	var home:=state.home
	var arch:=state.architecture
	var city:=state.city
	var initial:=node.transform
	var shown:=node.visible
	match key:
		"door","stairs","machine","roots","library","china","steps","phantom","echo","tea":
			var group: Node3D = arch.groups[{"echo":"shadow","tea":"teacup"}.get(key,key)]
			arch.overrides[key]=true
			group.show()
			group.scale=Vector3.ONE
			if key=="machine": arch.preview_on_wall=arch.weight<.54
			if key=="steps": group.position.y=-.05
			arch.apply(arch.weight,arch.low)
			return func() -> void:
				arch.overrides.erase(key)
				if key=="machine": arch.preview_on_wall=false
				group.hide()
				arch.apply(arch.weight,arch.low)
		"spoon":
			arch.overrides[key]=true
			home.get_node("Supper10").material_override=arch.cutlery
			return func() -> void:
				arch.overrides.erase(key)
				arch.cutlery.set_shader_parameter("turn",0.)
				node.transform=initial
				state.refresh()
		"expand":
			return func() -> void:
				arch.expansion=0.
				arch.pose_paintings()
		"lift":
			return func() -> void: node.transform=initial
		"stack":
			var second: Node3D=home.get_node("Detail939")
			var prior:=second.transform
			node.rotation.y+=.85
			node.position.x-=.058
			second.rotation.y-=.41
			return func() -> void:
				node.transform=initial
				second.transform=prior
		"titles","note":
			var old: Dictionary[Label3D,String]={}
			for label: Node in node.get_parent().get_children():
				if label is Label3D and (key=="titles" or label==node):
					old[label as Label3D]=label.text
					label.text="Уже завтра?" if key=="note" else ["Поздно","Ещё раз","Вчера","Тише","Дежавю"][old.size()-1]
			return func() -> void:
				for label: Label3D in old: label.text=old[label]
		"spin","reverse":
			var rate:=124. if key=="spin" else -6.
			node.set("rate",rate)
			node.set("offset",(71280.+float(home.get("_elapsed"))*12.)*(1.-rate))
			return func() -> void:
				node.set("rate",1.)
				node.set("offset",0.)
		"still":
			home.set("freeze_clocks",true)
			return func() -> void: home.set("freeze_clocks",false)
		"ajar","shut","empty":
			var control:=node as HouseholdControl
			var saved:=control.active
			var revision:=control.switch_revision
			if key=="ajar":
				control.set_active(false,true)
				control.rotation.y=-.151
			elif key=="shut":
				control.set_active(true,true)
				control.set_active(false)
			else:
				control.set_active(false,true)
				control.set_active(true)
			return func() -> void:
				if control.switch_revision==revision: control.set_active(saved,true)
		"rug":
			var carpet:=node as MeshInstance3D
			var previous:=carpet.material_override
			var mat:=carpet.get_active_material(0).duplicate() as StandardMaterial3D
			carpet.material_override=mat
			return func() -> void: carpet.material_override=previous
		"glyph":
			var glass: ShaderMaterial=node.get("material_override")
			glass.set_shader_parameter("glyph",1.)
			return func() -> void: glass.set_shader_parameter("glyph",0.)
		"blank","bleach":
			var picture:=node as MeshInstance3D
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color("180d14") if key=="blank" else Color("ede1c8")
			picture.material_override=mat
			return func() -> void:
				picture.material_override=state.original_prints[picture]
				state.refresh()
		"swing":
			arch.swing=0.
			return func() -> void:
				arch.swing=0.
				arch.pose_lights()
		"blackout","pattern":
			city.set(key,true)
			city.update_lights()
			return func() -> void:
				city.set(key,false)
				city.update_lights()
		"freeze","upward":
			var flag: String="freeze" if key=="freeze" else "reverse"
			city.set(flag,true)
			return func() -> void: city.set(flag,false)
		"double","prism","bend":
			var idx:=["double","prism","bend"].find(key)
			return func() -> void: state.extra_vision[idx]=0.
		"steam":
			node.hide()
			return func() -> void: node.visible=shown
	return Callable()


func _animate(key: String,age: float,intensity: float) -> void:
	var h:=state.home
	match key:
		"spoon":
			var bowl: Node3D=h.get_node("Velvet1128")
			var angle:=intensity*.75
			state.architecture.cutlery.set_shader_parameter("turn",angle)
			bowl.rotation.y=angle
			bowl.position=Vector3(6.09,.843+.112*intensity,3.855)+Vector3.FORWARD.rotated(Vector3.UP,angle)*.289
		"lift":
			var lid: Node3D=h.get_node("Edge1376")
			lid.position.y=1.026+intensity*(.29+.065*cos(age*1.5))
			lid.rotation.y=age*.52
		"expand":
			state.architecture.expansion=intensity
			state.architecture.pose_paintings()
		"rug": h.get_node("Rug850/Detail1").material_override.uv1_offset.x=sin(age*.46)*.11
		"double","prism","bend": state.extra_vision[["double","prism","bend"].find(key)]=intensity
		"steps": state.architecture.groups.steps.position.y=lerpf(-.05,0.,intensity)
		"swing": state.architecture.swing=intensity
