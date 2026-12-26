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
var lids:Array[ColorRect]=[]
var petals:Array[MeshInstance3D]=[]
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
	home.set("freeze_clocks",true)
	house_running=home.get_node("HouseAudio").is_processing()
	home.get_node("HouseAudio").set_process(false)
	visit._quiet(true)
	hall=Hall.new()
	hall.position=Vector3(0,180,0)
	add_child(hall)
	hall.hide()
	cover.layer=8
	add_child(cover)
	for i in 2:
		var lid:=ColorRect.new()
		lid.mouse_filter=Control.MOUSE_FILTER_IGNORE
		lid.color=Color("0e081a")
		lid.anchor_right=1.
		lid.anchor_top=i
		lid.anchor_bottom=i
		cover.add_child(lid)
		lids.append(lid)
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
	var petal:=SphereMesh.new()
	petal.radial_segments=8
	petal.rings=4
	petal.material=StandardMaterial3D.new()
	petal.material.albedo_color=Color("bd78ff")
	petal.material.emission_enabled=true
	petal.material.emission=Color("643696")
	for i in 116:
		var n:=MeshInstance3D.new()
		n.mesh=petal
		n.hide()
		add_child(n)
		petals.append(n)
	for i in 15:
		var key:=MeshInstance3D.new()
		var ivory:=BoxMesh.new()
		ivory.size=Vector3(.29,.17,1.85)
		ivory.material=StandardMaterial3D.new()
		ivory.material.albedo_color=Color("f2dfc9")
		key.mesh=ivory
		add_child(key)
		key.transform=Transform3D(visit.chair.basis,seat)
		key.translate_object_local(Vector3((i-7)*.31,-.46,.76))
		keys.append(key)
		if i%7 not in [2,6]:
			var black:=MeshInstance3D.new()
			black.mesh=BoxMesh.new()
			black.scale=Vector3(.14,.11,.81)
			black.mesh.material=StandardMaterial3D.new()
			black.mesh.material.albedo_color=Color("170e23")
			key.add_child(black)
			black.position=Vector3(.15,.13,-.5)

func _process(delta:float)->void:
	if restored or ready_to_walk: return
	elapsed+=delta
	var t:=elapsed
	var blink:=smoothstep(5.55,6.55,t)*(1.-smoothstep(7.,8.55,t))
	lids[0].anchor_bottom=.501*blink
	lids[1].anchor_top=1.-.501*blink
	if not crossed:
		var fade:=smoothstep(.1,5.6,t)
		home.get_node("Evening").volume_db=old_volume-60.*fade
		home.get_node("HouseAudio").music.volume_db=music_volume-60.*fade
		violet.light_energy=fade*4.
		if t>2.: home.get_node("Exterior").hide()
		if not quiet:
			arch.ceiling_override=lerpf(initial_height,DreamArchitecture.MAX_RISE,smoothstep(1.,5.6,t))
			arch.pose_ceiling()
			for item:Node3D in lifted:
				var height:=smoothstep(4.67 if item==visit.chair else 2.,6.5,t)
				item.position=lifted[item].origin+Vector3.UP*height*(1.25 if item==visit.chair else 1.9)
			for i in keys.size():
				keys[i].position.y=-.46+.57*smoothstep(2.+i*.12,3.4+i*.12,t)
			if t>3.65:
				for i in petals.size():
					var f:=maxf(0.,t-3.65-float(i%17)*.045)
					var h:=float(i)/petals.size()
					var radius:=(.09 if h>.82 else .25)+f*f*.18
					var a:=i*2.4+f*2.
					var n:=petals[i]
					n.visible=f>0.
					n.position=visit.seat+Vector3(cos(a)*radius,.23+h*1.16+f*f*.29,sin(a)*radius)
					n.rotation=Vector3(a,f*3.,i+f)
					n.scale=Vector3(.086,.019,.14)*smoothstep(0.,.38,f)
				if t>4.65: visit.actor.hide()
		if t>=6.65: _cross()
	if t>=8.6: _release()

func _cross()->void:
	crossed=true
	if violet: violet.hide()
	for key in keys: key.hide()
	for petal in petals: petal.hide()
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
	play(DRONE,-16.,"Ambience")

func _release()->void:
	ready_to_walk=true
	GameState.is_in_cutscene=false
	cover.hide()
	visit.story._notify("e63_return")

func finish()->void:
	if restored: return
	restored=true
	GameState.is_in_cutscene=false
	visit._quiet(false)
	visit.actor.show()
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
	if not restored and not ready_to_walk: GameState.is_in_cutscene=false
