extends Node3D
## The apartment remains loaded. Only move the player while the eyelids are closed.
const Hall=preload("res://scripts/session/ConcertHall.gd")
const MUSIC=preload("res://assets/audio/session/threshold.ogg")
const DRONE=preload("res://assets/audio/session/resonance.ogg")
var visit:Node
var home:Node3D
var player:FirstPersonPlayer
var camera:Camera3D
var arch:DreamArchitecture
var hall:Hall
var cover:=CanvasLayer.new()
var petals: Node3D
var veil:=TextureRect.new()
var blend:=ShaderMaterial.new()
var outside:Dictionary={}
var paper:Dictionary={}
var filter:=AudioEffectLowPassFilter.new()
var amb_bus:=-1
var keys:Array[Node3D]=[]
var lifted:Dictionary={}
var violet:OmniLight3D
var origin:Transform3D
var pitch:float
var override_height:float
var initial_height:float
var old_env:Environment
var old_far:float
var old_freeze:bool
var exterior:bool
var house_running:bool
var old_volume:float
var music_volume:float
var elapsed:=0.
var quiet:=false
var crossed:=false
var ready_to_walk:=false
var restored:=false

func play(clip:AudioStream,level:float,bus:String)->void:
	var audio:=AudioStreamPlayer.new()
	audio.stream=clip
	audio.volume_db=level
	audio.bus=bus
	add_child(audio)
	audio.play()

func begin(arrival:Node,resume:bool)->void:
	visit=arrival
	home=visit.home
	player=visit.player
	camera=player.get_node("Head/Camera3D")
	arch=home.get_node("SanityController").state.architecture
	old_env=camera.environment
	old_far=camera.far
	origin=player.transform
	pitch=player.get_node("Head").rotation.x
	initial_height=arch.rise
	override_height=arch.ceiling_override
	old_freeze=home.get("freeze_clocks")
	exterior=home.get_node("Exterior").visible
	old_volume=home.get_node("Evening").volume_db
	music_volume=home.get_node("HouseAudio").music.volume_db
	quiet=GameState.reduce_distortion
	GameState.is_in_cutscene=true
	player.velocity=Vector3.ZERO
	player._update_interaction(0.,false)
	home.set("freeze_clocks",old_freeze)
	house_running=home.get_node("HouseAudio").is_processing()
	home.get_node("HouseAudio").set_process(false)
	visit._quiet(true)
	hall=Hall.new()
	hall.position=Vector3(0,180,0)
	add_child(hall)
	hall.hide()
	cover.layer=8
	add_child(cover)
	veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.material=blend
	blend.shader=preload("res://shaders/threshold_veil.gdshader")
	cover.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.hide()
	if visit.preview: add_to_group("dream_preview")
	configure()
	if resume:
		_cross()
		_release()
		return
	if visit.preview:
		var seat:Vector3=visit.seat
		player.position=seat+visit.actor.basis.z*1.45+Vector3.UP*.05
		player.look_at(seat+Vector3.UP*.05)
		player.get_node("Head").rotation.x=-.29
		player.reset_physics_interpolation()
	_prepare()
	visit.story._notify("e63_close")
	play(MUSIC,-7.,"Music")

func _prepare()->void:
	var seat:Vector3=visit.seat
	violet=OmniLight3D.new()
	add_child(violet)
	violet.position=seat+Vector3(0,2.3,0)
	violet.light_color=Color("ad65ff")
	violet.light_energy=0.
	violet.omni_range=7.
	for id in ["Armchair848","Desk846","RotaryPhone847","Armchair849"]:
		var item:Node3D=home.get_node(id)
		lifted[item]=item.transform
	violet.shadow_enabled=true
	violet.light_color=Color("8758e3")
	petals=preload("res://scripts/session/PetalVeil.gd").new()
	add_child(petals)
	petals.prepare(visit.actor)
	amb_bus=AudioServer.get_bus_index("Ambience")
	if amb_bus>=0:
		AudioServer.add_bus_effect(amb_bus,filter)
	var ivory:=Hall.Piano.key_mesh(false)
	var ebony:=Hall.Piano.key_mesh(true)
	for i in 15:
		var key:=MeshInstance3D.new()
		key.mesh=ivory
		add_child(key)
		key.transform=Transform3D(visit.chair.basis,seat)
		key.translate_object_local(Vector3((i-7)*.31,-.46,1.04+.17*sin(i*.4)))
		key.rotate_object_local(Vector3.UP,PI*.5)
		key.scale=Vector3(.18,.73,.46)
		keys.append(key)
		if i%7 not in [2,6]:
			var black:=MeshInstance3D.new()
			black.mesh=ebony
			key.add_child(black)
			black.position=Vector3(2.06,.16,.33)
	for child:Node in home.get_node("Exterior").find_children("*","GeometryInstance3D",true,false):
		if child.visible: outside[child]=child.transparency
	for wall:Node in home.get_children():
		if wall is MeshInstance3D and wall.name.begins_with("Partition") and wall.position.z<0. and wall.position.x<0.:
			var material:=wall.get_active_material(0) as BaseMaterial3D
			if material and material.albedo_texture:
				paper[wall]=wall.get_surface_override_material(0)
				wall.set_surface_override_material(0,material.duplicate())

func configure()->void:
	hall.light_gain=visit.dream_controls.light
	hall.density=visit.dream_controls.density
	hall.fog_gain=visit.dream_controls.fog
	hall.stopped=visit.dream_controls.paused
	hall.apply_settings()

func _process(delta:float)->void:
	if restored or ready_to_walk or visit.dream_controls.paused: return
	var dt:float=delta*visit.dream_controls.speed
	elapsed+=dt
	var t:=elapsed
	if not crossed:
		quiet=GameState.reduce_distortion or GameState.dream.stillness
		var still:=smoothstep(0.,3.6,t)
		var fade:=smoothstep(.3,10.,t)
		home.clock_speed=1.-still
		home.freeze_clocks=old_freeze or still>=1.
		if still<1.: visit.rig.animate(dt*(1.-still),0.,1.,0.)
		filter.cutoff_hz=lerpf(18000.,580.,smoothstep(0.,4.,t))
		home.get_node("Evening").volume_db=old_volume-60.*fade
		home.get_node("HouseAudio").music.volume_db=music_volume-60.*fade
		var loss:=smoothstep(3.,9.,t)
		violet.position=visit.seat+Vector3(1.7*loss,2.5-loss*.94,.2)
		var gain:=1.3 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 3.1
		violet.light_energy=gain*(.63 if GameState.dream.less_flash else 1.)*loss*(1.-.42*smoothstep(9.,11.7,t))
		var dark:=smoothstep(3.2,8.,t)
		for mesh:GeometryInstance3D in outside:
			mesh.transparency=lerpf(outside[mesh],1.,dark)
		if dark==1.: home.get_node("Exterior").hide()
		if not quiet:
			arch.ceiling_override=lerpf(initial_height,DreamArchitecture.MAX_RISE,smoothstep(2.3,10.,t))
			arch.pose_ceiling()
			for wall:MeshInstance3D in paper:
				wall.get_surface_override_material(0).uv1_offset=Vector3(.035*loss*sin(t*.73),loss*.11,0.)
			var index:=0
			for item:Node3D in lifted:
				var start:=11.7 if item==visit.chair else (3.2 if index==2 else 5.1+.48*index)
				var rise:=smoothstep(start,13.7,t)
				var original:Transform3D=lifted[item]
				item.position=original.origin+Vector3(0,rise*(.61 if item==visit.chair else 2.17),0)
				if item!=visit.chair:
					item.position-=visit.actor.basis.x*rise*.79
				item.basis=Basis.from_euler(Vector3(.14,.27*sin(index+1.),.13*cos(index))*rise)*original.basis
				index+=1
		for i in keys.size():
			var start:=4.4+.37*i
			var height:=smoothstep(start,start+1.44,t)
			keys[i].visible=not quiet and height>0.
			keys[i].position.y=-.46+(.67+.058*sin(i*.46))*height
			if height>.6 and not keys[i].has_meta("heard"):
				keys[i].set_meta("heard",true)
				_resonate(i,0)
			if height>.89 and keys[i].get_child_count() and not keys[i].has_meta("sharp"):
				keys[i].set_meta("sharp",true)
				_resonate(i,1)
		var amount:float=GameState.dream.motes*.01*hall.density
		if quiet or GameState.dream.less_dust: amount*=.2
		petals.pose((t-7.1)/4.5,amount,quiet)
		if t>=13.35:
			if DisplayServer.get_name()!="headless":
				veil.texture=ImageTexture.create_from_image(get_viewport().get_texture().get_image())
				blend.set_shader_parameter("still",quiet)
				veil.show()
			_cross()
	if crossed:
		blend.set_shader_parameter("travel",smoothstep(13.35,16.85,t))
	if t>=16.9: _release()

func _resonate(i:int,sharp:int)->void:
	var note:int=48+floori(i/7.)*12+Hall.Piano.NATURALS[i%7]+sharp
	var sample:=3*roundi(note/3.)
	hall.piano.voice(Hall.Piano.BANK[sample][0],hall.to_local(keys[i].global_position),-24.-sharp*5.,pow(2.,(note-sample)/12.))

func _unfilter()->void:
	if amb_bus<0: return
	for i in AudioServer.get_bus_effect_count(amb_bus):
		if AudioServer.get_bus_effect(amb_bus,i)==filter:
			AudioServer.remove_bus_effect(amb_bus,i)
			break
	amb_bus=-1

func _cross()->void:
	crossed=true
	if violet: violet.hide()
	for key in keys: key.hide()
	if petals: petals.hide()
	home.freeze_clocks=true
	_unfilter()
	visit.actor.hide()
	home.get_node("Exterior").hide()
	home.get_node("Evening").volume_db=-80.
	home.get_node("HouseAudio").music.volume_db=-80.
	hall.show()
	camera.environment=hall.environment
	camera.far=78.
	player.transform=Transform3D(Basis.IDENTITY,hall.position+Vector3(0,.05,1.8))
	player.get_node("Head").rotation.x=.0
	player.velocity=Vector3.ZERO
	player.reset_physics_interpolation()
	play(DRONE,-16.,"DreamAir")

func _release()->void:
	ready_to_walk=true
	hall.piano.player=player
	veil.texture=null
	GameState.is_in_cutscene=false
	cover.hide()
	visit.story._notify("e63_return")

func finish()->void:
	if restored: return
	restored=true
	GameState.is_in_cutscene=false
	visit._quiet(false)
	_unfilter()
	if petals: petals.restore()
	visit.actor.show()
	home.clock_speed=1.
	for mesh:GeometryInstance3D in outside: mesh.transparency=outside[mesh]
	for wall:MeshInstance3D in paper: wall.set_surface_override_material(0,paper[wall])
	for item:Node3D in lifted: item.transform=lifted[item]
	arch.ceiling_override=override_height
	arch.pose_ceiling()
	home.set("freeze_clocks",old_freeze)
	home.get_node("Exterior").visible=exterior
	home.get_node("Evening").volume_db=old_volume
	home.get_node("HouseAudio").music.volume_db=music_volume
	home.get_node("HouseAudio").set_process(house_running)
	player.transform=origin
	player.velocity=Vector3.ZERO
	player.get_node("Head").rotation.x=pitch
	camera.environment=old_env
	camera.far=old_far
	player.reset_physics_interpolation()
	hide()
	cover.hide()
	for child in get_children():
		if child is AudioStreamPlayer: child.stop()
	queue_free()

func _exit_tree()->void:
	_unfilter()
	if not restored and not ready_to_walk: GameState.is_in_cutscene=false
