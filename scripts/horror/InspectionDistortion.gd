extends RefCounted
## Effects live only on the inspection replica. Never edit an imported mesh,
## resource, story flag or a joint's saved rest transform.
const Model=preload("res://scripts/narrative/InspectionMechanism.gd")
const Page=preload("res://scripts/narrative/InspectionPage.gd")
const PRINT=preload("res://shaders/haunted_inlay.gdshader")
const INK=preload("res://shaders/inspection_ink.gdshader")
const IDS:=["watch","locket","ledger","notes","book","drug","scent","ink","matches","box","pen","razor","letter","recipe","photo","portrait","clock","record","mirror","cup"]
const PAPER_ITEMS:=["ledger","book","notes","recipe","letter","photo","pen"]
const POWER:=[0.,.065,.24,.49,.76,1.]
var glimmer:OmniLight3D
var tier:int
var leaves:Array[Node3D]=[]
var numerals:Array[Label3D]=[]
var prop:Model
var view:InspectionView
var stage:int
var mode:int # 0 composition, 1 signature, 2 spreading stain
var elapsed:=0.
var frozen:=false
var strength:=0.
var transforms:Dictionary[Node3D,Transform3D]={}
var materials:Dictionary[MeshInstance3D,Material]={}
var programs:Array[ShaderMaterial]=[]
var words:Dictionary[Label3D,String]={}
var extra:Array[Node3D]=[]
var pages:Array[Page]=[]
var velvet:Array[Node3D]=[]
var glass:Array[Node3D]=[]
var matches:Array[Node3D]=[]
var grooves:Array[Node3D]=[]
var pendulum:Array[Node3D]=[]
var pen_ink:Node3D
var filaments:Array[Node3D]=[]
var whisper:Label3D
var sound:=AudioStreamPlayer.new()
var next_sound:=.48
var last_tick:=-1.
var rng:=RandomNumberGenerator.new()
var cue_count:=0
var low:=false
var start_zoom:=1.

func start(v:InspectionView,level:int,variant:int)->void:
	view=v
	prop=v.prop
	stage=level
	mode=variant
	low=GameState.reduce_distortion
	tier=mini(level,2) if low else level
	start_zoom=v.zoom
	sound.bus=&"SFX"
	view.add_child(sound)
	var id:=prop.kind
	var family:=id in ["drug","scent","ink"]
	# Shallow glancing reflection, local to the separate inspection viewport.
	if tier<=2:
		glimmer=OmniLight3D.new()
		glimmer.light_color=Color("fdce96")
		glimmer.light_energy=0.
		glimmer.omni_range=1.4
		view.pivot.add_child(glimmer)
	for node:Node in prop.find_children("*","",true,false):
		if node is Page: pages.append(node)
		if node is Label3D and node!=prop.mark:
			words[node as Label3D]=node.text
			if id in ["clock","watch"] and node.text in ["I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII"]:
				numerals.append(node)
		if node is Node3D and node.has_meta("velvet"): velvet.append(node)
		if node is Node3D and node.name.begins_with("Match"): matches.append(node)
		if not node is MeshInstance3D or node is Label3D: continue
		var n:=node as MeshInstance3D
		var size:=n.get_aabb().size
		if family and n.mesh is CylinderMesh and n.material_override is StandardMaterial3D and n.material_override.transparency!=0:
			glass.append(n)
		if id=="record" and n.mesh is TorusMesh and size.x<.9: grooves.append(n)
		if n.has_meta("print_tile") and mode!=2:
			_print_shader(n)
			continue
		if mode==2:
			if size.length()>.16 or n.has_meta("print_tile"): _coat(n,0)
		elif n.has_meta("well"):
			_coat(n,1)
		elif id=="mirror" and n.mesh is CylinderMesh and absf(size.x-.882)<.01:
			_coat(n,2)
		elif id=="razor" and prop.joints.blade.is_ancestor_of(n) and size.y>.3:
			_coat(n,2)
		elif id=="matches" and n.get_parent().name.begins_with("Match") and mode!=2:
			_coat(n,3)
		elif id in ["clock","watch","record","cup"] and n.mesh is CylinderMesh and size.x>.50 and size.y<.085:
			_coat(n,4 if id in ["clock","watch"] else (5 if id=="cup" else 6))
		elif id=="razor" and size.x>.4:
			_coat(n,2)
		elif (family and n in glass) or (id=="pen" and n.mesh is CylinderMesh and size.y>.15):
			_coat(n,7)
		elif id=="cup" and n.mesh is CylinderMesh and size.y>.13:
			_coat(n,7)
		elif id=="box" and n.mesh is BoxMesh and size.x>.85 and size.y>.5:
			_coat(n,0)
		elif id in PAPER_ITEMS and size.length()>.44 and (mode==0 or n.has_meta("side") or id in ["letter","recipe","photo"]):
			_coat(n,0)
	if mode==2: return
	if tier==5 and id in ["book","notes","ledger"]:
		# Two phantom sheets share the spine but never participate in picking.
		for i in 2:
			var sheet:=Node3D.new()
			prop.add_child(sheet)
			sheet.position=prop.joints.page.get_meta("rest").origin
			sheet.position.z+=.006+i*.003
			for source:MeshInstance3D in prop.joints.page.get_children():
				var face:=MeshInstance3D.new()
				sheet.add_child(face)
				face.set_meta("height",source.get_meta("height"))
				face.set_meta("side",source.get_meta("side"))
				face.material_override=source.material_override.duplicate()
				face.material_override.next_pass=null
				face.transparency=.51+i*.14
			prop._bend(sheet,.3+.19*i)
			leaves.append(sheet)
			extra.append(sheet)
	if tier>=4 and (family or id=="pen"):
		# Coils grow from the ferrule or trace the inner wall of the bottle.
		for strand in (4 if tier==5 else 2):
			var line:=PackedVector3Array()
			for index in 65:
				var u:=index/64.
				var angle:=strand*PI*.5+u*(10. if id=="pen" else 3.6)
				var radius:=.044+.088*sin(PI*u) if id=="pen" else (.36 if id=="ink" else .25)
				var h:=u*.57 if id=="pen" else u*.38
				line.append(Vector3(radius*cos(angle),h,radius*sin(angle)))
			var coil:=prop._wire(line,.004 if id=="pen" else .009,"a83b22" if strand%2 else "250d21")
			coil.position=Vector3(0,-.395,0) if id=="pen" else Vector3(0,-.225,0)-prop.bounds.get_center()
			filaments.append(coil)
	match id:
		"watch":
			pendulum=[prop.get_node("Hand0"),prop.get_node("Hand1")]
		"clock":
			for wheel in prop.gears: pendulum.append(wheel.get_child(0))
		"pen":
			var path:=PackedVector3Array()
			for i in 41:
				var t:=i/40.
				path.append(Vector3(.043*sin(t*8.)*t,.185*t,.012*t))
			pen_ink=prop._wire(path,.006,"271522")
			pen_ink.position=Vector3(0,.478,.018)
			extra.append(pen_ink)
			_message(.119,.572,.029,.052)
		"letter","recipe": _message(.0,.19,.008,.042)
		"photo": _message(0,.385,.019,.048)
		"portrait": _message(0,-.218,.027,.036)
		"box": _message(0,-.212,-.125,.041)
		"mirror":
			var ghost:=prop._inlay(OfficeProp.Print.LADY,Vector3(0,0,.05)-prop.bounds.get_center(),Vector2(.655,.803),true)
			extra.append(ghost)
		"cup":
			for i in 3:
				var ripple:=prop._ring(0,.359,0,.109,.004,"52192b")
				ripple.position-=prop.bounds.get_center()
				ripple.rotation.x=0.
				extra.append(ripple)
		"drug","scent","ink":
			for i in 5:
				var shade:=prop._oval(0,0,0,.037,.119,.037,"ac374e" if id=="scent" else "180f1d")
				extra.append(shade)
	for n in extra: n.visible=false

func _message(x:float,y:float,z:float,size:float)->void:
	whisper=prop._writing("D57_line_"+prop.kind,x,y,z,size)
	whisper.rotation.y=0.
	whisper.modulate=Color("782027") if prop.kind in ["letter","recipe"] else Color("f4d6a0")
	extra.append(whisper)

func _print_shader(n:MeshInstance3D)->void:
	var tile:int=n.get_meta("print_tile")
	var mat:=ShaderMaterial.new()
	mat.shader=PRINT
	mat.set_shader_parameter("tier",tier)
	mat.set_shader_parameter("plate",n.material_override.albedo_texture)
	mat.set_shader_parameter("tile",Vector2(tile%4,tile/4))
	mat.set_shader_parameter("image_kind",{2:0,6:1,0:2}.get(tile,3))
	materials[n]=n.material_override
	n.material_override=mat
	programs.append(mat)

func _coat(n:MeshInstance3D,pattern:int)->void:
	var base:=n.get_active_material(0)
	if not base: return
	var mat:=ShaderMaterial.new()
	mat.shader=INK
	mat.set_shader_parameter("tier",tier)
	mat.set_shader_parameter("centre",n.get_aabb().get_center())
	mat.set_shader_parameter("extent",n.get_aabb().size)
	mat.set_shader_parameter("circular",n.mesh is CylinderMesh and n.get_aabb().size.y<n.get_aabb().size.x)
	mat.set_shader_parameter("identity",float(n.get_parent().get_index()%11))
	mat.set_shader_parameter("pattern",pattern)
	mat.set_shader_parameter("seed",float(IDS.find(prop.kind))*.619)
	materials[n]=n.material_override
	n.material_override=base.duplicate()
	n.material_override.next_pass=mat
	programs.append(mat)

func rest(n:Node3D)->Transform3D:
	if not transforms.has(n): transforms[n]=n.transform
	return transforms[n]

func offset(n:Node3D,move:Vector3)->void:
	n.position=rest(n).origin+move

func resize(n:Node3D,factors:Vector3)->void:
	n.basis=rest(n).basis.scaled_local(factors)

func update(delta:float,envelope:float)->void:
	if frozen: return
	elapsed+=delta
	var t:=1.13 if low else elapsed
	strength=POWER[stage]*envelope*(.29 if low else 1.)
	var k:=strength
	var wave:=sin(t*2.34)
	if glimmer:
		glimmer.position=Vector3(.44*cos(t),.31*sin(t),.65)
		glimmer.light_energy=.76*k
	var gaze:=clampf(view.pivot.basis.z.x*2.,-1.,1.) if not low else 0.
	for shader in programs:
		shader.set_shader_parameter("amount",k)
		shader.set_shader_parameter("phase",t)
		if shader.shader==PRINT: shader.set_shader_parameter("gaze",gaze)
	if mode==2: return
	var rank:=0 if k<.02 else (1 if k<.17 else (2 if k<.4 else (3 if k<.65 else stage)))
	for page in pages: page.stain(rank,t)
	for i in leaves.size():
		var sheet:=leaves[i]
		sheet.visible=k>.55 and prop.amounts.get("cover",1.)>.97 and prop.amounts.page==0. and prop.moving==""
		sheet.rotation.y=-.47-.48*i-.14*sin(t*1.8+i)
	for i in numerals.size():
		if tier<4: break
		var numeral:=numerals[i]
		var origin:=rest(numeral).origin
		var radius:=Vector2(origin.x,origin.y)
		var arc:=.11*k*sin(t*1.6+i*.52)
		var displaced:=radius.rotated(arc)*(1.+.085*k*sin(t*2.+i))
		numeral.position=Vector3(displaced.x,displaced.y,origin.z)
	if whisper:
		whisper.visible=rank>=2 and (prop.kind!="box" or prop.amounts.floor>.8)
		whisper.modulate.a=clampf((k-.13)*1.45,0.,1.)
		if prop.kind=="pen": whisper.modulate.a*=smoothstep(.84,1.,prop.amounts.cap)*(.83+.17*wave)
	for label in words:
		var original:=words[label]
		label.text=original
		if rank<2: continue
		if tier>=4 and prop.kind in ["recipe","letter","photo","razor","ink","record"]:
			offset(label,Vector3(.032*k*sin(t*2.+label.get_index()),.009*k*wave,0))
		match original:
			"IX   •   1891","VII • 1893","IX  •  1891","17 / IX    —    19 / IX","17 • IX • 1891": label.text="31  /  II  /  1891"
			"Воронцовъ": label.text="D57_steel"
			"paper_inside": label.text="D57_missing"
			"dose_inside","3  :  1": label.text="1  :  0"
			"ВАЛЬС": label.text="D57_silence"
			"ПЕТЕРБУРГЪ": label.text="XIII"
			"С.-Петербургъ": label.text="D57_missing"
			"№  218": label.text="№  812"
	for j in filaments.size():
		var coil:=filaments[j]
		coil.rotation.y=t*(.86 if j%2 else -.63)
		coil.scale.y=maxf(.005,k*(.92+.073*sin(t*2.+j)))
		coil.visible=k>.08
	_motion(k,t,wave)
	if not low and elapsed>=next_sound and k>.18: _cue()

func _motion(k:float,t:float,wave:float)->void:
	match prop.kind:
		"watch","clock":
			for i in pendulum.size():
				var hand:=pendulum[i]
				var angle:float=k*(t*.81+sin(t*5.)*.12)*(1. if i==0 else .14)
				if prop.kind=="clock":
					angle=k*(.77+.71*wave)*(1. if i==0 else -.54)
					if tier>=4: angle+=k*sin(t*2.7+i)*1.3
				elif not low:
					angle+=k*.21*exp(-12.*(t-last_tick))*(1. if i==0 else .13)
				hand.transform=Transform3D(Basis(Vector3.BACK,angle),Vector3.ZERO)*rest(hand)
			if prop.kind=="watch":
				for i in prop.gears.size():
					var wheel:=prop.gears[i]
					for child:Node3D in wheel.get_children():
						var rot:=Basis(Vector3.BACK,k*(t*.77+.17*wave)*(1.+i*.6))
						if tier>=4: rot=Basis(Vector3.BACK,k*(sin(t*3.+i)+t*(i+1)))*rot
						var pulse:=1.+.042*wave*k
						child.transform=Transform3D(rot.scaled(Vector3(pulse,pulse,1.)),Vector3.ZERO)*rest(child)
		"matches":
			for j in matches.size():
				var stick:=matches[j]
				stick.basis=Basis(Vector3.BACK,k*(.28*sin(t+j)-rest(stick).basis.get_euler().z))*rest(stick).basis
				offset(stick,Vector3(.021*k*sin(t+j),.011*k*cos(t+j),0))
		"drug","scent","ink":
			var drift:=.144 if prop.kind=="drug" else (.082 if prop.kind=="scent" else .049)
			offset(prop.fluid,Vector3.UP*drift*k*(.81+.19*wave))
			for part in glass:
				var breath:=.028*k*(sin(3.*t) if tier>=4 else wave)
				resize(part,Vector3(1.+breath,1.,1.-breath*.6))
			for i in extra.size():
				var a:=i*TAU/5.+t*.5
				var radius:=.243
				var height:=.048+.042*sin(a+t)
				var shape:=Vector3(.033,.118,.033)
				if prop.kind=="scent":
					# Rose-coloured motes rise along the cut faces of the vial.
					height=.051+.079*sin(t+.92*i)
					shape=Vector3(.044,.049,.044)
				elif prop.kind=="ink":
					radius=.318+.024*cos(t+i)
					height=.014+.037*cos(2.*a)
					shape=Vector3(.042,.173+.054*sin(t+i),.042)
				extra[i].position=Vector3(radius*cos(a),height,radius*sin(a))-prop.bounds.get_center()
				if tier>=4:
					extra[i].rotation.z=.61*sin(t*2.+i)
					shape.y*=1.22+.37*sin(t*2.+i)
				extra[i].scale=shape*k
				extra[i].visible=k>.17
		"box":
			for tuft in velvet:
				var shift:=float(tuft.get_meta("velvet"))*.58
				resize(tuft,Vector3(1.,1.,1.+k*.59*sin(t*2.+shift)))
			for child:Node3D in prop.joints.ring.get_children():
				var lift:float=(.093 if tier>=4 else .036)*k*(1.+wave)*smoothstep(.57,1.,prop.amounts.lid)
				offset(child,Vector3(k*(.082 if tier==5 else .021)*sin(t),.028*wave*k,lift))
		"pen":
			pen_ink.scale=Vector3(1.,maxf(.01,(.88+.23*wave)*k),1.)
			pen_ink.visible=prop.amounts.cap>.86 and k>.04
			if tier>=4: pen_ink.rotation.z=.34*sin(t*2.)
		"razor":
			var blade:Node3D=prop.joints.blade
			var scale_y:float=blade.get_meta("rest").basis.get_scale().y
			blade.scale.y=scale_y*(1.+k*prop.amounts.blade*(.137+.049*wave))
		"mirror":
			extra[0].visible=k>.16
			if tier>=4: offset(extra[0],Vector3(.032*sin(t),.014*wave,0))
			extra[0].transparency=1.-clampf(k*(.62+.26*wave),.01,.88)
		"cup":
			for i in extra.size():
				var r:=fposmod(t*.26+i/3.,1.)
				extra[i].visible=k>.12
				extra[i].scale=Vector3.ONE*(.4+r*2.6)
				if tier>=4: extra[i].scale.x*=1.+.19*sin(t*3.+i)
				extra[i].transparency=1.-sin(PI*r)*k
		"record":
			for i in grooves.size():
				offset(grooves[i],Vector3(.029*k*sin(t+i*.32),.017*k*cos(t+i*.32),0))
				if tier>=4: resize(grooves[i],Vector3(1.+.054*k*sin(t+i),1.,1.))

func _cue()->void:
	next_sound=elapsed+rng.randf_range(.79,1.61)
	if sound.playing or view.prop.moving!="" or view.progress>0.: return
	if prop.kind!="watch" and cue_count>0: return
	for n in view.get_children():
		if n is AudioStreamPlayer and n.playing: return
	var clip:=InspectionView.Foley.contact(prop.kind)
	match prop.kind:
		"watch","clock": clip=preload("res://assets/audio/flat/tick.ogg")
		"matches": clip=preload("res://assets/audio/house/tray.ogg")
		"box","locket": clip=InspectionView.Foley.HINGE
		"pen","letter","recipe","book","notes","ledger": clip=InspectionView.Foley.PAGE
	if not InspectionView.Foley.is_effect(clip): return
	last_tick=elapsed
	sound.stream=clip
	sound.pitch_scale=rng.randf_range(.66,.96)
	sound.volume_db=-24. if prop.kind=="watch" else -21.
	sound.play()
	cue_count+=1

func clear()->void:
	for n in transforms:
		if n==prop.fluid: n.position=transforms[n].origin
		else: n.transform=transforms[n]
	for n in materials: n.material_override=materials[n]
	for n in words: n.text=words[n]
	for page in pages: page.stain(0)
	if prop.kind=="razor":
		var blade:Node3D=prop.joints.blade
		blade.scale.y=blade.get_meta("rest").basis.get_scale().y
	if glimmer: glimmer.free()
	for coil in filaments: coil.free()
	for n in extra:
		transforms.erase(n)
		n.free()
	sound.stop()
	sound.queue_free()
	strength=0.
