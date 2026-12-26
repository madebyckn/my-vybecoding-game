extends Node
## Session-only previews borrow the same actor and restore the interrupted visit.
enum Phase { WAITING_FOR_VISITOR, KNOCKING, DOOR_OPENED, INTRODUCTION, ENTERING,
	WALKING_TO_OFFICE, SEATED, READY_FOR_CONSULTATION }
const Cast=preload("res://scenes/characters/elena.tscn")
const Flat=preload("res://scripts/core/flat_audio.gd")
const House=preload("res://scripts/core/house_audio.gd")
const OUTSIDE:=Vector3(-4.43,0,6.65)
const PATH:=[Vector3(-4.43,0,4.15),Vector3(-4.51,0,1.85),Vector3(-4.49,0,.65),
	Vector3(-3.46,0,-.52),Vector3(-3.46,0,-2.84),Vector3(-3.46,0,-4.11)]
const TRUST:={"e61_welcome":1,"e61_health":2,"e61_address":-1}
const Threshold=preload("res://scripts/session/Threshold.gd")
var session:Threshold
var dream_controls:={"speed":1.,"fog":1.,"light":1.,"density":1.,"paused":false}
var phase:=Phase.WAITING_FOR_VISITOR
var trust:=0
var choice:=""
var consulted:=false
var answers:Array[String]=[]
var pending:Array[String]=[]
var conversation:Interactable3D
var countdown:=38.
var beats:=0
var waypoint:=0
var pause:=0.
var walked:=0.
var waiting:=false
var preview:=false
var previous:Dictionary={}
var auto_intro:=false
var actor:CharacterBody3D
var rig:Node3D
var landing:Node3D
var prompt:Interactable3D
var knock:AudioStreamPlayer3D
var panel:RealityDebugPanel
var story:Node
var home:Node3D
var door:Door3D
var study:Door3D
var chair:Node3D
var player:Node3D
var closing:=false
var stand:Vector3
var seat:Vector3
var manager:RealityEventManager
var held_events:=false
var prior_auto:=false

func _ready()->void:
	story=get_parent()
	home=story.get_parent()
	player=story.player
	panel=story.panel
	door=home.get_node("FrontDoor")
	study=home.get_node("Study")
	chair=home.get_node("Armchair849")
	stand=chair.to_global(Vector3(0,0,.79))
	seat=chair.to_global(Vector3(0,0,.055))
	manager=home.get_node("SanityController").manager
	if panel:
		panel.section=panel.category.item_count
		panel.category.add_item("e61_section")
		for key:String in ["start","knock","spawn","intro","walk","seat","vision","reset"]:
			panel.controls=panel._line()
			panel._button("e61_"+key,debug_action.bind(key))
		panel.controls=null
		panel._label(panel._line(),"e61_preview")
		panel.section=panel.category.item_count
		panel.category.add_item("dream_section")
		for pair in [["begin","repeat"],["skip","dissolve"],["petals","keys"],["scale","stop"],["return","reset"]]:
			panel.controls=panel._line()
			for action:String in pair:
				panel._button("dream_"+action,_dream_action.bind(action))
		panel.controls=null
		for key:String in ["speed","fog","light","density"]:
			panel._range("dream_"+key,.2 if key=="speed" else 0.,2.,.05,1.,_dream_value.bind(key))
		panel.section=-1
		panel._filter(panel.category.selected)

func _quiet(on:bool)->void:
	if held_events==on: return
	held_events=on
	if on:
		prior_auto=manager.automatic
		manager.automatic=false
	else: manager.automatic=prior_auto

func _spawn()->void:
	if actor: return
	_landing()
	actor=CharacterBody3D.new()
	actor.name="Visitor"
	actor.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	actor.position=OUTSIDE
	actor.rotation.y=PI
	home.add_child(actor)
	conversation=Interactable3D.new()
	conversation.name="Consultation"
	conversation.target_id="elena_consultation"
	conversation.prompt_text="e62_talk"
	conversation.can_interact=false
	actor.add_child(conversation)
	conversation.interacted.connect(_consult)
	actor.add_collision_exception_with(landing.get_node("Threshold"))
	var shape:=CollisionShape3D.new()
	var hull:=CapsuleShape3D.new()
	hull.radius=.28
	hull.height=1.6
	shape.shape=hull
	shape.position.y=.89
	actor.add_child(shape)
	rig=Cast.instantiate()
	actor.add_child(rig)
	_quiet(true)

func _landing()->void:
	if landing: return
	landing=Node3D.new()
	landing.name="StairLanding"
	landing.position=Vector3(-4.5,0,5.6)
	home.add_child(landing)
	# The landing is scenery beyond the playable boundary.
	var edge:=Interactable3D.new()
	prompt=edge
	edge.target_id="Elena"
	edge.prompt_text="e61_talk"
	edge.can_interact=false
	edge.interacted.connect(func(_who:Node)->void: _conversation())
	edge.name="Threshold"
	landing.add_child(edge)
	var limit:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(1.3,2.5,.055)
	limit.shape=box
	limit.position=Vector3(0,1.25,.19)
	edge.add_child(limit)
	_panel(Vector3(0,-.06,1.65),Vector3(5,.114,3.6),"583f34")
	_panel(Vector3(0,1.8,3.2),Vector3(5,3.6,.1),"606364")
	_panel(Vector3(0,3.5,1.6),Vector3(5,.1,3.5),"746653")
	for s:float in [-1.,1.]:
		_panel(Vector3(s*2.34,1.8,1.6),Vector3(.12,3.6,3.4),"665b51")
		_panel(Vector3(s*1.52,1.8,.04),Vector3(1.91,3.6,.1),"6a5744")
		_panel(Vector3(s*.58,1.25,0),Vector3(.075,2.5,.35),"4b3529")
	for i in 21:
		var x:float=(i-10)*.217
		_panel(Vector3(x,.465,2.31),Vector3(.023,.93,.023),"291f21")
		_panel(Vector3(x,.71,2.31),Vector3(.05,.054,.05),"ae8855")
	for y:float in [.1,.91,.97]:
		_panel(Vector3(0,y,2.31),Vector3(4.65,.044,.075),"4c3324")
	_panel(Vector3(0,3.,0),Vector3(1.2,1.,.28),"573f32")
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(.74,2.23,.34)
	lamp.light_color=Color("ffc690")
	lamp.light_energy=1.36
	lamp.omni_range=3.6
	landing.add_child(lamp)
	if not knock:
		knock=Flat.source(home,preload("res://assets/audio/house/wood.ogg"),-2.,25.)
		knock.position=landing.position+Vector3(.19,1.43,-.09)
		knock.unit_size=4.
		knock.max_polyphony=3

func _panel(p:Vector3,size:Vector3,color:String)->void:
	var tile:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	tile.mesh=mesh
	tile.position=p
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.albedo_texture=preload("res://assets/textures/atelier/plaster.png")
	m.uv1_triplanar=true
	tile.material_override=m
	landing.add_child(tile)

func _knocking()->void:
	_spawn()
	phase=Phase.KNOCKING
	door.is_locked=false
	door.restore_pose(false)
	beats=0
	countdown=0.

func _physics_process(delta:float)->void:
	if session or (panel and panel.visible): return
	if phase==Phase.WAITING_FOR_VISITOR:
		if story.modal or GameState.is_in_cutscene or GameState.is_in_dialogue or (not preview and not GameState.get_flag("memory/ledger_trace")): return
		countdown-=delta
		if countdown<=0.: _knocking()
		return
	if closing and not door._moving and (absf(player.position.x+4.5)>1.04 or player.position.z<4.02):
		closing=false
		door._swing(false,true)
		Flat.play(door,Flat.SWING,-15.)
		door.is_locked=true
		door.can_interact=true
	var before:=actor.position
	if not story.modal:
		pause=maxf(0.,pause-delta)
		match phase:
			Phase.KNOCKING:
				if door._open:
					knock.stop()
					phase=Phase.DOOR_OPENED
					pause=1.08
					auto_intro=true
					door.can_interact=false
				else: _knock(delta)
			Phase.DOOR_OPENED:
				if not door._moving:
					door.can_interact=true
					prompt.can_interact=true
					door.visitor_action=_conversation
					door.prompt_text="e61_talk"
					if auto_intro and pause<=0. and player.position.distance_to(OUTSIDE)<3.8:
						_conversation()
			Phase.ENTERING,Phase.WALKING_TO_OFFICE:
				if pause<=0.: _walk(delta)
			Phase.SEATED:
				if pause<=0.:
					phase=Phase.READY_FOR_CONSULTATION
					conversation.can_interact=true
					_quiet(false)
					_checkpoint()
	var distance:=actor.position.distance_to(before)
	var look:=actor.to_local(player.global_position)
	var angle:=atan2(look.x,look.z)
	if phase==Phase.ENTERING and pause>0.: angle=-.58
	elif phase==Phase.WALKING_TO_OFFICE and not waiting: angle=sin(rig.time*.91)*.24
	var seated:=0.
	if phase>=Phase.SEATED:
		seated=1.-smoothstep(0.,1.34,pause)
		actor.position=stand.lerp(seat,smoothstep(0.,.85,seated))
	rig.speaking=phase in [Phase.INTRODUCTION,Phase.READY_FOR_CONSULTATION] and story.speech!=null and story.speech.line!=null and story.speech.line.character=="e61_name" and story.speech.subtitle.visible_characters<story.speech.subtitle.text.length()
	rig.response=choice
	rig.animate(delta,distance if phase<Phase.SEATED else 0.,seated,angle)

func _knock(delta:float)->void:
	countdown-=delta
	if countdown>0.: return
	if beats==3:
		story._notify("e61_thought")
		countdown=16.
		beats+=1
		return
	var index:=(beats if beats<3 else beats-4)%3
	knock.pitch_scale=[.82,.88,.79][index]
	knock.play()
	if not preview: EventBus.door_knocked.emit("FrontDoor")
	beats+=1
	countdown=1.55 if beats==3 else (20. if index==2 else (.46 if index==0 else .57))

func _conversation()->void:
	if phase!=Phase.DOOR_OPENED or story.modal or not story._begin(preview): return
	auto_intro=false
	phase=Phase.INTRODUCTION
	prompt.can_interact=false
	door.can_interact=false
	story._talk("elena_arrival")
	story.speech.response_chosen.connect(_answer)
	story.speech.finished.connect(_finished)

func _answer(id:String)->void:
	if choice=="" and TRUST.has(id):
		choice=id
		trust=TRUST[id]

func _finished(completed:bool)->void:
	if phase!=Phase.INTRODUCTION: return
	if not completed and choice=="":
		phase=Phase.DOOR_OPENED
		door.can_interact=true
		return
	_enter()
	_checkpoint()

func _enter()->void:
	phase=Phase.ENTERING
	door.visitor_action=Callable()
	door.can_interact=false
	waypoint=0
	pause=1.32

func _checkpoint()->void:
	if not preview and home.scene_file_path=="res://scenes/apartment/apartment.tscn":
		if not story.Slots.save_slot(story.Slots.AUTO,story): story._notify("S51_WRITE_ERROR")

func _walk(delta:float)->void:
	waiting=false
	if waypoint in [3,4]:
		if not study._open and not study._moving:
			if player.position.distance_to(Vector3(-3.7,0,-1.88))<1.05:
				waiting=true
				return
			study.interact(actor)
		if study._moving or not study._open: return
	var goal:Vector3=PATH[waypoint] if waypoint<PATH.size() else stand
	var motion:=goal-actor.position
	if motion.length()<.013:
		if waypoint==0:
			phase=Phase.WALKING_TO_OFFICE
			closing=true
		if waypoint==PATH.size():
			actor.rotation.y=rotate_toward(actor.rotation.y,chair.rotation.y,delta*2.3)
			if absf(angle_difference(actor.rotation.y,chair.rotation.y))<.01:
				phase=Phase.SEATED
				pause=1.34
				Flat.play(actor,preload("res://assets/audio/house/cloth.ogg"),-15.)
			return
		waypoint+=1
		return
	var yaw:=atan2(motion.x,motion.z)
	actor.rotation.y=rotate_toward(actor.rotation.y,yaw,delta*2.8)
	if absf(angle_difference(actor.rotation.y,yaw))>.41: return
	var step:=motion.limit_length(delta*(.64 if waypoint==PATH.size() else .96))
	if actor.test_move(actor.global_transform,step):
		waiting=true
		return
	actor.move_and_collide(step)
	walked+=step.length()
	if walked>=.47:
		walked-=.47
		var floor_type:="felt" if actor.position.z< -2.8 else "oak"
		Flat.play(actor,House.FLOORS[floor_type].pick_random(),-14.,1.04)

const REPLIES:={"e62_listen":1,"e62_room":0,"e62_doubt":-1,"e62_gift":1,"e62_pincheck":0}

func _consult(_who:Node)->void:
	if phase!=Phase.READY_FOR_CONSULTATION or session or story.modal: return
	if consulted:
		_begin_session(false)
		return
	if not story._begin(preview): return
	pending.clear()
	_quiet(true)
	story._talk("elena_open" if trust>=2 else ("elena_wary" if trust<0 else "strings"))
	story.speech.response_chosen.connect(_record)
	story.speech.finished.connect(_finish_consultation)

func _record(id:String)->void:
	if REPLIES.has(id): pending.append(id)

func _finish_consultation(completed:bool)->void:
	_quiet(false)
	if not completed: return
	answers.assign(pending)
	for id in answers: trust+=REPLIES[id]
	consulted=true
	conversation.can_interact=false
	_begin_session(false)
	_checkpoint()

func _begin_session(resume:bool)->void:
	if session: return
	conversation.can_interact=false
	session=Threshold.new()
	home.add_child(session)
	session.begin(self,resume)

func _end_session()->void:
	if not session: return
	session.finish()
	session=null
	dream_controls.paused=false
	conversation.prompt_text="e63_retry"
	conversation.can_interact=true

func _input(event:InputEvent)->void:
	if not session or not session.ready_to_walk or story.modal or (panel and panel.visible): return
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_R or event.keycode==KEY_R):
		get_viewport().set_input_as_handled()
		if preview: debug_action("reset")
		else:
			_end_session()
			_checkpoint()

func snapshot()->Dictionary:
	if preview: return previous.duplicate(true)
	var data:={"phase":int(phase),"timer":countdown,"beats":beats,"choice":choice,
		"study":study._open,"open":door._open,"closing":closing,"auto":auto_intro,
		"hall":session!=null,"consulted":consulted,"answers":answers.duplicate(),"waypoint":waypoint,"pause":pause}
	if actor:
		data["x"]=actor.position.x
		data["z"]=actor.position.z
		data["yaw"]=actor.rotation.y
	return data

func _clear()->void:
	_end_session()
	_quiet(false)
	if actor:
		for sound in actor.find_children("*","AudioStreamPlayer3D",false,false): sound.stop()
		actor.free()
		actor=null
	if landing:
		knock.stop()
		landing.free()
		landing=null
	door.visitor_action=Callable()
	door.can_interact=true
	door.is_locked=true
	door.restore_pose(false)
	phase=Phase.WAITING_FOR_VISITOR
	choice=""
	trust=0
	consulted=false
	answers.clear()
	pause=0.
	beats=0
	walked=0.
	countdown=38.
	waypoint=0
	auto_intro=false
	closing=false
	waiting=false

func restore(raw:Variant)->void:
	if story.modal: return
	_clear()
	preview=false
	previous.clear()
	if not raw is Dictionary or not raw.has("phase"): return
	var data:Dictionary=raw
	phase=clampi(int(data.phase),0,Phase.READY_FOR_CONSULTATION) as Phase
	countdown=clampf(float(data.get("timer",38.)),0.,38.)
	beats=maxi(0,int(data.get("beats",0)))
	study.restore_pose(data.get("study",true))
	if phase==Phase.WAITING_FOR_VISITOR: return
	_spawn()
	waypoint=clampi(int(data.get("waypoint",0)),0,PATH.size())
	closing=data.get("closing",false)
	pause=clampf(float(data.get("pause",0.)),0.,1.34)
	auto_intro=data.get("auto",false)
	choice=data.get("choice","")
	trust=TRUST.get(choice,0)
	actor.position=Vector3(data.get("x",OUTSIDE.x),0,data.get("z",OUTSIDE.z))
	actor.rotation.y=data.get("yaw",PI)
	if phase==Phase.INTRODUCTION:
		phase=Phase.DOOR_OPENED
		auto_intro=true
	var opened:bool=data.get("open",false) or phase in [Phase.DOOR_OPENED,Phase.ENTERING]
	door.is_locked=phase>Phase.ENTERING and not opened
	door.can_interact=not opened or phase==Phase.DOOR_OPENED
	door.restore_pose(opened)
	if phase==Phase.READY_FOR_CONSULTATION:
		_quiet(false)
		consulted=data.get("consulted",false)==true
		if consulted and data.get("answers") is Array:
			for id in data.answers:
				if REPLIES.has(id) and answers.size()<2:
					answers.append(id)
					trust+=REPLIES[id]
		conversation.can_interact=true
		if consulted:
			conversation.prompt_text="e63_retry"
			if data.get("hall",false)==true: _begin_session(true)
	if phase>=Phase.SEATED: rig.animate(0.,0.,1.-smoothstep(0.,1.34,pause),0.)

func _dream_value(value:float,key:String)->void:
	dream_controls[key]=value
	if session: session.configure()

func _dream_action(key:String)->void:
	if story.modal: return
	if key in ["return","reset"]:
		if preview: debug_action("reset")
		elif session: _end_session()
		dream_controls.paused=false
		if key=="reset":
			for option:String in ["speed","fog","light","density"]:
				panel.find_child("dream_"+option,true,false).value=1.
		if panel.visible: panel.close_panel()
		return
	if key=="stop":
		dream_controls.paused=not dream_controls.paused
		if session: session.configure()
		return
	dream_controls.paused=false
	# Never overwrite a live visit for a developer audition.
	if not session or not session.ready_to_walk or key not in ["keys","scale"]:
		if session and not preview: return
		debug_action("vision")
		if not session: return
		if key in ["skip","keys","scale"]:
			session._cross()
			session._release()
		elif key in ["dissolve","petals"]:
			session.elapsed=6.95 if key=="dissolve" else 9.2
	if panel.visible: panel.close_panel()
	session.configure()
	if key=="scale": session.hall.piano.audition()
	if key=="keys":
		session.hall.piano.audition(5,10)
		player.get_node("Head").rotation.x=-.67

func debug_action(key:String)->void:
	if story.modal: return
	if key=="reset":
		if preview:
			if story.notice.text=="e61_thought": story.notice.modulate.a=0.
			restore(previous.duplicate(true))
		return
	if not preview: previous=snapshot()
	preview=true
	_clear()
	if panel.visible: panel.close_panel()
	if key=="start":
		countdown=5.
		return
	_knocking()
	if key=="knock": return
	door.restore_pose(true)
	phase=Phase.DOOR_OPENED
	if key=="intro": _conversation()
	if key=="walk": _enter()
	if key in ["seat","vision"]:
		door.is_locked=true
		door.restore_pose(false)
		actor.position=seat
		actor.rotation.y=chair.rotation.y
		phase=Phase.READY_FOR_CONSULTATION
		conversation.can_interact=true
		rig.animate(0.,0.,1.,0.)
		if key=="vision":
			consulted=true
			_begin_session(false)
