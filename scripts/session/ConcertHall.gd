extends Node3D
## Repeated architectural details are batched by primitive and finish.
const GOLD="c58544"
const IVORY="f4dfc7"
const INK="21172c"
const WINE="69183e"
const FLAME="ffd189"
const LILAC="b38dff"
var batches:Dictionary={}
var environment:=Environment.new()

func piece(kind:String,c:String,p:Vector3,size:Vector3,rot:=Basis.IDENTITY)->void:
	var k:=kind+c
	if not batches.has(k): batches[k]=[]
	batches[k].append(Transform3D(rot*Basis.from_scale(size),p))

func box(c:String,p:Vector3,size:Vector3)->void:
	piece("b",c,p,size)

func post(c:String,p:Vector3,r:float,h:float)->void:
	piece("c",c,p,Vector3(r,h,r))

func rod(c:String,a:Vector3,b:Vector3,w:float)->void:
	piece("c",c,(a+b)*.5,Vector3(w,a.distance_to(b),w),Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func barrier(pos:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	hit.shape=shape
	body.position=pos
	body.add_child(hit)
	add_child(body)
	return body

func lamp(p:Vector3,c:String,reach:float,power:float)->void:
	var bulb:=OmniLight3D.new()
	bulb.position=p
	bulb.light_color=Color(c)
	bulb.light_energy=power
	bulb.omni_range=reach
	add_child(bulb)
	lights[bulb]=power

func _bake()->void:
	var cylinder:=CylinderMesh.new()
	cylinder.radial_segments=12
	cylinder.height=1.
	var sphere:=SphereMesh.new()
	sphere.radial_segments=12
	sphere.rings=6
	var meshes:={"b":BoxMesh.new(),"c":cylinder,"s":sphere}
	for key:String in batches:
		var color:=key.substr(1)
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.39 if color in [GOLD,BRONZE,PATINA] else .78
		if color in [WINE,INK]:
			mat.albedo_texture=preload("res://assets/textures/psx/velvet.png") if color==WINE else preload("res://assets/textures/psx/wood_dark_walnut.png")
			mat.albedo_color=Color("c39596") if color==WINE else Color("95678c")
		if color in [FLAME,LILAC]:
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[key[0]]
		mm.instance_count=batches[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batches[key][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=mat
		if color in [GOLD,BRONZE,PATINA]:
			var metal:=ShaderMaterial.new()
			metal.shader=preload("res://shaders/organ_brass.gdshader")
			metal.set_shader_parameter("alloy",Color(color))
			node.material_override=metal
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()


const BRONZE="a36a4b"
const PATINA="468886"
const Piano=preload("res://scripts/session/DreamPiano.gd")
var piano:=Piano.new()
var lights:Dictionary={}
var library:Dictionary={}
var moving:Array[Node3D]=[]
var pendants:Array[Node3D]=[]
var wheels:Array[Node3D]=[]
var strings:Array[MeshInstance3D]=[]
var valves:Array[MeshInstance3D]=[]
var pages:Array[Node3D]=[]
var extras:Array[Node3D]=[]
var beams:Array[Node3D]=[]
var dust:=CPUParticles3D.new()
var time:=0.
var next_sound:=2.
var sound_index:=0
var fog_gain:=1.
var light_gain:=1.
var density:=1.
var stopped:=false
var rng:=RandomNumberGenerator.new()
var cloth:=ShaderMaterial.new()
var flame:=StandardMaterial3D.new()
var flame_mesh:=SphereMesh.new()

func ornament(id:String,p:Vector3,size:float,angles:=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=library[id]
	add_child(node)
	node.position=p
	node.rotation=angles
	node.scale=Vector3.ONE*size
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=55.
	return node

func chandelier(p:Vector3,r:float)->void:
	var base:=ornament("Lustre",p,r)
	pendants.append(base)
	for i in 12:
		var light:=MeshInstance3D.new()
		base.add_child(light)
		light.mesh=flame_mesh
		light.position=Vector3(1.6*cos(i*TAU/12),.64,1.6*sin(i*TAU/12))
		light.scale=Vector3(.09,.26,.09)
		light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp(p+Vector3.DOWN*.5,"ffb360",8.,2.2)

func organ(side:int)->void:
	# Two ranks per facade, scalloped pipe crowns with dark mouths and lips.
	for rank in 2:
		for i in range(-32,33):
			var x:=i*.39
			var top:=8.+absf(x)*.67+2.2*cos(x*1.19)+rank*3.
			var z:=(-25. if side<0 else 13.)+side*(rank*.7-absf(x)*.21)
			var tint:=BRONZE if (i+rank)%4 else PATINA
			post(tint,Vector3(x,top-14,z),.359,28.)
			for h in [0.,-.21,-1.64,-4.9]:
				post(GOLD,Vector3(x,top+h,z),.4,.078)
			box("130e21",Vector3(x,top-1.12,z-side*.181),Vector3(.22,.64,.03))
			box(GOLD,Vector3(x,top-1.45,z-side*.198),Vector3(.25,.05,.095))
			if rank==0 and i%6==0:
				post(INK,Vector3(x,0,z-side*.4),.5,top*2.+1.)
				for h in [top,top-.6,-1.,-4.]:
					post(GOLD,Vector3(x,h,z-side*.4),.67,.15)
				piece("s",FLAME,Vector3(x,top+.61,z-side*.4),Vector3(.24,.48,.24))
	for i in range(-2,3):
		var frame:=ornament("Arcade",Vector3(i*5.,-3.,float(-21 if side<0 else 10)-side*absf(i)*.4),.87,Vector3(0,0,.03*i))
		frame.scale.y*=1.18+.35*absf(i)
	var stop:=StandardMaterial3D.new()
	stop.albedo_color=Color("f2bd79")
	stop.metallic=.57
	stop.roughness=.32
	for i in range(-8,9):
		var piston:=MeshInstance3D.new()
		var stem:=CylinderMesh.new()
		stem.top_radius=.084
		stem.bottom_radius=.16
		stem.height=1.85
		stem.radial_segments=10
		stem.material=stop
		piston.mesh=stem
		add_child(piston)
		piston.position=Vector3(i*.72,-.4,9.65 if side>0 else -20.1)
		valves.append(piston)
		post(PATINA,piston.position-Vector3.UP*3.,.51,5.25)
		post(GOLD,piston.position-Vector3.UP*.46,.63,.15)

func gallery(side:int)->void:
	for i in 7:
		var z:=11.-i*6.
		var x:float=side*(11.+.9*sin(i+side))
		var tilt:=side*.08*sin(1.5*i)
		for tier in [-1,0,1]:
			if (i*3+tier+side)%11==0: continue
			var y:float=tier*8.5-.85+tilt*7.
			var frame:=ornament("Arcade",Vector3(x,y,z),1.,Vector3(tilt,-side*PI*.5,tilt))
			if tier!=0: extras.append(frame)
			box(INK,Vector3(x+side,y-.54,z),Vector3(4.3,1.,6.))
			box(WINE,Vector3(x-side*1.22,y-.49,z),Vector3(.32,.78,6.))
			for j in 14:
				var q:=Vector3(x-side*1.28,y+.49,z-3.+j*.43)
				post(GOLD,q,.056,1.)
				piece("s",PATINA,q,Vector3(.13,.34,.13))
				if (i+j+tier)%5==0:
					piece("s",FLAME,q+Vector3.UP*.61,Vector3(.125,.19,.125))
			for h in [-.85,-.14,.94]:
				box(GOLD,Vector3(x-side*1.29,y+h,z),Vector3(.12,.11,6.))
			for j in 6:
				var q:=Vector3(x+side*.98,y+.68,z-2.25+j*.9)
				piece("s",WINE,q,Vector3(.34,1.37,.81))
				box(WINE,q-Vector3(side*.3,.27,0),Vector3(.72,.24,.72))
				if (i*5+j*3+tier+side)%13==0:
					piece("s","110f1d",q+Vector3(-side*.35,.43,0),Vector3(.48,.94,.58))
					piece("s","110f1d",q+Vector3(-side*.36,1.,0),Vector3(.32,.44,.31))
			if tier==0 and i%2:
				ornament("Rose",Vector3(x+side*2.5,y+3.6,z),.48,Vector3(0,-side*PI/2,0))
			for k in [-1,1]:
				var drape:=MeshInstance3D.new()
				var plane:=PlaneMesh.new()
				plane.size=Vector2(2.16,7.)
				plane.subdivide_width=42
				plane.subdivide_depth=12
				plane.orientation=PlaneMesh.FACE_Z
				drape.mesh=plane
				drape.material_override=cloth
				add_child(drape)
				drape.position=Vector3(x+side*.33,y+3.45,z+k*2.32)
				drape.rotation.y=-side*PI*.5
				extras.append(drape)

func stairs(side:int)->void:
	var prev:=Vector3.ZERO
	for i in 47:
		var a:=i*.108+side*.4
		var p:=Vector3(side*(8.-3.8*cos(a)),i*.36-7.5,-7.-5.6*sin(a)-i*.25)
		if i in [14,15,31,39]: continue
		var rot:=Basis(Vector3.UP,-side*a).rotated(Vector3.FORWARD,.082*sin(a*3.))
		piece("b",INK,p,Vector3(2.4,.33,.86),rot)
		piece("b",GOLD,p+Vector3.UP*.17,Vector3(2.42,.033,.86),rot)
		var end:=p+rot.x*side
		rod(GOLD,end,end+Vector3.UP,.067)
		if i>0 and prev.distance_to(end)<1.6: rod(GOLD,prev+Vector3.UP,end+Vector3.UP,.115)
		prev=end

func vault()->void:
	# Ribs converge at different heights. Suspended galleries continue far below the deck.
	for side in [-1,1]:
		for i in 8:
			var z:=11.-6.*i
			var last_point:=Vector3(side*10.,11.,z)
			for j in range(1,19):
				var u:=j/18.
				var tip:=Vector3(side*10.*(1.-u*u),11.+u*(12.+3.*sin(i)),z+3.*sin(u*PI))
				rod(INK,last_point,tip,.56)
				rod(GOLD,last_point-Vector3.UP*.3,tip-Vector3.UP*.3,.09)
				last_point=tip
			var low:=ornament("Arcade",Vector3(side*8.,-19.+2.*sin(i),z),1.22,Vector3(.24,side*1.4,3.+i*.04))
			extras.append(low)
			for j in 4:
				var foot:=Vector3(side*(6.+j*.62),-24.+3.*sin(i+j),z)
				post(BRONZE,foot,.43,21.)
				post(GOLD,foot+Vector3.UP*10.47,.56,.16)
				post(PATINA,foot+Vector3.UP*10.03,.52,.23)
			if i%2==0:
				rod(GOLD,Vector3(side*8.,18.,z),Vector3(side*6.,-27.,z-5.),.044)
		var abyss:=ornament("Rose",Vector3(side*6.,-28.,-6.),1.13,Vector3(-PI*.5,0.,0.))
		extras.append(abyss)
	# A dark cyclorama avoids exposing the apartment sky and fog at grazing angles.
	var surround:=MeshInstance3D.new()
	var dome:=SphereMesh.new()
	dome.radius=43.
	dome.height=86.
	dome.flip_faces=true
	var velvet:=StandardMaterial3D.new()
	velvet.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	velvet.albedo_color=Color("09051a")
	dome.material=velvet
	surround.mesh=dome
	surround.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surround)

func _ready()->void:
	rng.seed=631
	add_to_group("living_hall")
	var archive:=preload("res://assets/models/reliquary.glb").instantiate()
	for mesh:MeshInstance3D in archive.find_children("*","MeshInstance3D",true,false): library[mesh.name]=mesh.mesh
	archive.free()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("0d0a20")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("b2a7ea")
	environment.ambient_light_energy=.56
	environment.fog_enabled=true
	environment.fog_light_color=Color("4e3e73")
	environment.fog_sky_affect=.1
	environment.volumetric_fog_albedo=Color("8669b1")
	environment.volumetric_fog_ambient_inject=.16
	environment.volumetric_fog_sky_affect=.05
	environment.volumetric_fog_density=.014
	environment.volumetric_fog_length=46.
	environment.glow_enabled=true
	environment.glow_intensity=.43
	environment.glow_hdr_threshold=1.25
	flame.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color=Color("fff3bd")
	flame.emission_enabled=true
	flame.emission=Color("ff9532")
	flame.emission_energy_multiplier=2.
	flame_mesh.material=flame
	flame_mesh.radial_segments=8
	flame_mesh.rings=5
	cloth.shader=preload("res://shaders/dream_velvet.gdshader")
	cloth.set_shader_parameter("nap",preload("res://assets/textures/psx/velvet.png"))
	box(INK,Vector3(0,-.55,-4),Vector3(6.56,.66,16))
	piano.deck=barrier(Vector3(0,-.32,-4),Vector3(6.6,.64,16))
	add_child(piano)
	for side in [-1,1]:
		barrier(Vector3(side*3.28,1,-4),Vector3(.24,4,16))
		for y in [-.15,.84,.96]:
			box(GOLD,Vector3(side*3.15,y,-4),Vector3(.088,.063,16))
		for i in 41:
			var p:=Vector3(side*3.15,.49,4-i*.4)
			post(PATINA,p,.063,1.)
			piece("s",GOLD,p,Vector3(.12,.24,.12))
			if i%5==0: piece("s",FLAME,p+Vector3.UP*.56,Vector3.ONE*.13)
			if i<40:
				for k in [-1,1]: rod(GOLD,p+Vector3.UP*.33,p+Vector3(0,-.31,k*.2),.036)
		gallery(side)
		organ(side)
		stairs(side)
		for i in 3: chandelier(Vector3(side*(5.7+i*.57),4.+i+side*.49,4.-i*8.+side*1.8),.77+i*.16)
	for z in [3.94,-11.94]:
		barrier(Vector3(0,1,z),Vector3(6.6,4,.16))
		for x in 25: post(GOLD,Vector3(x*.26-3.12,.44,z),.04,.9)
		box(GOLD,Vector3(0,.91,z),Vector3(6.45,.07,.08))
	ornament("Rose",Vector3(0,5.1,-19.8),1.15)
	for i in [-1,0,1]:
		var string:=MeshInstance3D.new()
		var line:=CylinderMesh.new()
		line.height=56.
		line.top_radius=.041
		line.bottom_radius=.041
		line.material=flame
		string.mesh=line
		add_child(string)
		string.position=Vector3(i*1.68,0,-14)
		strings.append(string)
		var p:=Vector3(i*1.68,1.95+i*.46,-14.)
		for j in [-1,0,1]: piece("s",GOLD,p+Vector3.UP*.36*j,Vector3(.37-.18*abs(j),.63,.37-.18*abs(j)))
		ornament("Arcade",Vector3(i*6.,19.,-15.),1.2,Vector3(0,0,PI+.07*i))
	chandelier(Vector3(1.4,10.,-6.),1.55)
	for p in [Vector3(0,3.4,9.),Vector3(-6,7,-13),Vector3(4,-7,-3),Vector3(-5,-10,4)]:
		wheels.append(ornament("EscapeWheel",p,1.35 if p.z>6. else 1.,Vector3(.15,p.x*.13,0)))
	lamp(Vector3(0,4,7),"ffab60",13,4.)
	lamp(Vector3(-2,4,-2),"ffca98",10,1.62)
	lamp(Vector3(1,4,-11),"bf96ff",13,3.)
	lamp(Vector3(0,5,-18),"ffb969",15,5.)
	lamp(Vector3(-7,1.2,-9),"88daff",13,4.)
	lamp(Vector3(4,-5,-3),"a65ef9",14,4.)
	vault()
	_bake()
	_atmosphere()
	apply_settings()

func _atmosphere()->void:
	var shaft:=QuadMesh.new()
	shaft.size=Vector2(3.8,31)
	var rays:=ShaderMaterial.new()
	rays.shader=preload("res://shaders/dream_lace.gdshader")
	shaft.material=rays
	for i in 7:
		var node:=MeshInstance3D.new()
		node.mesh=shaft
		add_child(node)
		node.position=Vector3(6.-i*2.1,4.,-13.+i*2.5)
		node.rotation=Vector3(.24,i*.5,-.48)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beams.append(node)
	add_child(dust)
	dust.position=Vector3(0,4,-5)
	dust.lifetime=12.
	dust.preprocess=6.
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(9,7,14)
	dust.gravity=Vector3(.012,-.027,.004)
	dust.mesh=flame_mesh
	dust.scale_amount_min=.007
	dust.scale_amount_max=.032
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(.36,.49)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://shaders/dream_score.gdshader")
	sheet.material=ink
	for i in 21:
		var page:=MeshInstance3D.new()
		page.mesh=sheet
		add_child(page)
		page.position=Vector3(rng.randf_range(-8,8),0,rng.randf_range(-18,6))
		pages.append(page)
	for i in 7:
		var prop:=Node3D.new()
		add_child(prop)
		var source:=get_parent().get_parent().get_node(["Armchair848","FramedPainting853","Desk846"][i%3]) as Node3D
		for part:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			if not part.mesh or not part.visible: continue
			var ghost:=MeshInstance3D.new()
			ghost.mesh=part.mesh
			ghost.material_override=part.material_override
			ghost.transform=source.global_transform.affine_inverse()*part.global_transform
			ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			prop.add_child(ghost)
		prop.position=Vector3((-1 if i%2 else 1)*(4.8+i*.41),0,-14.+i*3.4)
		prop.rotation.z=PI if i%3==0 else i*.17
		moving.append(prop)
		extras.append(prop)

func spatial(clip:AudioStream,p:Vector3,db:float,speed:float)->void:
	var sound:=AudioStreamPlayer3D.new()
	sound.stream=clip
	sound.bus="DreamAir"
	sound.unit_size=8.
	sound.max_distance=49.
	sound.volume_db=db
	sound.pitch_scale=speed
	add_child(sound)
	sound.position=p
	sound.finished.connect(sound.queue_free)
	sound.play()

func apply_settings()->void:
	var options:=GameState.dream
	var atmosphere:bool=options.atmosphere
	environment.fog_enabled=atmosphere
	environment.fog_density=.012*fog_gain
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		environment.volumetric_fog_enabled=atmosphere and options.volumes
		environment.volumetric_fog_density=.009*fog_gain
	for node:Node3D in beams: node.visible=atmosphere and options.volumes
	for i in extras.size(): extras[i].visible=(i*13%101)<options.detail
	var amount:=int(options.motes*5.*density*(.21 if options.less_dust else 1.))
	dust.amount=maxi(1,amount)
	dust.visible=amount>0 and atmosphere
	for i in pages.size(): pages[i].visible=atmosphere and i*23<amount
	for light:OmniLight3D in lights: light.light_energy=lights[light]*light_gain

func _physics_process(delta:float)->void:
	if not visible or stopped or not piano.player: return
	var velocity:=piano.player.velocity
	piano.update(delta,piano.contact(),Vector2(velocity.x,velocity.z).length()>piano.player.walk_speed+.2)

func _process(delta:float)->void:
	if not visible: return
	dust.speed_scale=0. if stopped else 1.
	if stopped: return
	time+=delta
	cloth.set_shader_parameter("clock",time)
	var gentle:bool=GameState.dream.less_flash or GameState.reduce_distortion
	var ripple:=0. if gentle else piano.pulse
	for i in pendants.size():
		var fixture:=pendants[i]
		fixture.rotation.z=(.012 if gentle else .046)*sin(.67*time+2.*i)
		for j in fixture.get_child_count():
			fixture.get_child(j).scale.y=.25 if gentle else .25+.031*sin(4.*time+i+j)+.024*cos(time*7.+j*6.)+.06*ripple
	for i in wheels.size(): wheels[i].rotation.z+=delta*(.069+.068*piano.pulse)*(-1 if i%2 else 1)
	for i in strings.size():
		strings[i].position.x=(i-1)*1.68+sin(time*14.+i)*(.012+.074*ripple)
	for i in valves.size():
		valves[i].position.y=-.46+.21*sin(time*.9+i*.82)+ripple*(.46+.26*cos(i*1.3))
	for i in moving.size():
		moving[i].position.y=(4. if i%3 else -4.)+sin(i+time*.46)*.68
		moving[i].rotation.y=time*.14+i*1.78
	for i in pages.size():
		pages[i].position.y=14.-fposmod(time*(.44+i*.021)+i*4.76,27.)
		pages[i].rotation=Vector3(.72*sin(i+time),i+time*.72,i+time*.32)
	next_sound-=delta
	if next_sound<=0.:
		var clips:=[preload("res://assets/audio/session/piano/organ.ogg"),preload("res://assets/audio/house/hinge.ogg"),preload("res://assets/audio/session/piano/inward.ogg"),preload("res://assets/audio/house/draft.ogg"),preload("res://assets/audio/house/glass.ogg"),preload("res://assets/audio/session/piano/body.ogg"),preload("res://assets/audio/house/cloth.ogg")]
		var points:=[Vector3(0,2,10),Vector3(7,-2,1),Vector3(-6,3,-8),Vector3(-6,7,1),Vector3(6,5,-7),Vector3(0,-4,-4),Vector3(-4,2,-1)]
		spatial(clips[sound_index],points[sound_index],-17. if sound_index==0 else -22.,.78+.1*sin(time))
		sound_index=(sound_index+1)%clips.size()
		next_sound=rng.randf_range(3.5,6.7)
