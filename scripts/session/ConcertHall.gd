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

func barrier(pos:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	hit.shape=shape
	body.position=pos
	body.add_child(hit)
	add_child(body)

func lamp(p:Vector3,c:String,reach:float,power:float)->void:
	var bulb:=OmniLight3D.new()
	bulb.position=p
	bulb.light_color=Color(c)
	bulb.light_energy=power
	bulb.omni_range=reach
	add_child(bulb)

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
		mat.roughness=.45 if color==GOLD else .74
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
		add_child(node)
	batches.clear()

func chandelier(p:Vector3,r:float)->void:
	post(GOLD,p+Vector3.UP*8,.07,16)
	for j in 12:
		var a:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/12.)
		var edge:=p+a*r
		rod(GOLD,p+Vector3.DOWN*r*.42,edge,.085)
		rod(GOLD,p+Vector3.UP*r*1.2,edge,.027)
		rod(GOLD,edge,p+a.rotated(Vector3.UP,TAU/12.)*r,.09)
		post(IVORY,edge+Vector3.UP*.21,.09,.42)
		piece("s",FLAME,edge+Vector3.UP*.54,Vector3(.13,.29,.13))
		piece("s",LILAC,edge+Vector3.DOWN*.27,Vector3(.1,.45,.1))
	piece("s",FLAME,p,Vector3(.47,.9,.47))

func _ready()->void:
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("180f2c")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("b399dc")
	environment.ambient_light_energy=.63
	environment.fog_enabled=true
	environment.fog_light_color=Color("452953")
	environment.fog_density=.014
	environment.fog_sky_affect=.1
	# Suspended keyboard, long axis towards the rose window.
	box(INK,Vector3(0,-.43,-4),Vector3(6.6,.62,16))
	barrier(Vector3(0,-.32,-4),Vector3(6.6,.64,16))
	for i in 24:
		var z:=3.667-i*2./3.
		box(IVORY,Vector3(0,-.092,z),Vector3(6.4,.18,.64))
		if i%7 not in [2,6]:
			for side in [-1,1]:
				box(INK,Vector3(2.28*side,.06,z-.33),Vector3(1.83,.14,.36))
	for side in [-1,1]:
		barrier(Vector3(side*3.28,1,-4),Vector3(.24,4,16))
		for y in [0.,.86,.97]:
			box(GOLD,Vector3(side*3.15,y,-4),Vector3(.09,.065,16))
		for i in 41:
			var p:=Vector3(side*3.15,.49,4-i*.4)
			post(GOLD,p,.046,1.)
			piece("s",GOLD,p,Vector3(.11,.24,.11))
			if i%5==0: piece("s",FLAME,p+Vector3.UP*.56,Vector3.ONE*.13)
		# Broken flights and galleries recede into the fog.
		for i in 23:
			var p:=Vector3(side*(5+i*.38),-3+i*.42,-9-i*.36)
			box(WINE,p,Vector3(.83,.35,2.4))
			box(GOLD,p+Vector3.UP*.19,Vector3(.83,.04,2.4))
		for i in 11:
			var x:float=side*12.
			var z:=10.-5*i
			post(INK,Vector3(x,0,z),1.18,51.)
			for y in [-7.,1.,9.,17.]:
				post(GOLD,Vector3(x,y,z),1.48,.3)
				box(WINE,Vector3(x+side*1.1,y-1.,z),Vector3(2.,1.7,5.))
				box(GOLD,Vector3(x,y-.12,z),Vector3(1.,.1,5.))
				for j in 16:
					var t:=PI*j/16.
					var p:=Vector3(x,y+3.4+3.*sin(t),z-2.5+2.5*cos(t))
					var q:=Vector3(x,y+3.4+3.*sin(t+PI/16),z-2.5+2.5*cos(t+PI/16))
					rod(GOLD,p,q,.16)
			if i%2: chandelier(Vector3(side*7.,4.+i%3,z),1.65)
	for z in [3.94,-11.94]:
		barrier(Vector3(0,1,z),Vector3(6.6,4,.16))
		for x in 25: post(GOLD,Vector3(x*.26-3.12,.44,z),.04,.9)
		box(GOLD,Vector3(0,.91,z),Vector3(6.45,.07,.08))
	# A second organ behind the landing frames the way back.
	for i in range(-18,19):
		var x:=i*.54
		var top:=9.5-absf(x)*.83+1.7*cos(i*.87)
		var z:=14.-x*x*.038
		post("966449",Vector3(x,top-13,z),.49,26.)
		for h in [0.,-.3,-1.65]:
			post(GOLD,Vector3(x,top+h,z),.53,.105)
		box(INK,Vector3(x,top-1.,z-.24),Vector3(.21,.63,.055))
		for h in [-3.,-.5]:
			piece("s",FLAME,Vector3(x,h,z-.48),Vector3(.09,.18,.09))
	for i in 80:
		var t:=TAU*i/80.
		var base:=Vector3(0,2.9,10.5)
		var a:=Vector3.RIGHT.rotated(Vector3.BACK,t)
		var b:=Vector3.RIGHT.rotated(Vector3.BACK,t+TAU/80.)
		rod(GOLD,base+a*2.35,base+b*2.35,.09)
		rod(GOLD,base+a*2.65,base+b*2.65,.09)
		if i%2==0: rod(FLAME,base+a*2.08,base+a*2.28,.035)
	rod(GOLD,Vector3(0,2.9,10.5),Vector3(-1.82,3.49,10.5),.085)
	rod(GOLD,Vector3(0,2.9,10.5),Vector3(1.13,2.23,10.5),.13)
	lamp(Vector3(0,4,7),"ffb680",13,3.)
	for i in range(-26,27):
		var x:=i*.56
		var top:=6.+absf(x)*.78+cos(i*.68)*1.7
		post("966449",Vector3(x,top-16,-25),.51,32)
		for h in [0.,-.32,-1.6]: post(GOLD,Vector3(x,top+h,-25),.56,.12)
		box(INK,Vector3(x,top-1.,-24.74),Vector3(.19,.54,.05))
	# Stained glass rosette with tracery.
	var centre:=Vector3(0,5.5,-22)
	piece("s","39183d",centre,Vector3(14,14,.5))
	for i in 144:
		var a:=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/144.)
		var b:=a.rotated(Vector3.BACK,TAU/144.)
		var p:=centre+Vector3.BACK*.35
		for r in [1.,5.95,6.45,7.]:
			rod(GOLD,p+a*r,p+b*r,.14)
		if i%12==0:
			rod(GOLD,p+a,p+a*6,.08)
			piece("s",FLAME,p+a*6.2,Vector3.ONE*.34)
		var r1:=3.5-2.36*cos(i*PI/6.)
		var r2:=3.5-2.36*cos((i+1)*PI/6.)
		rod(LILAC,p+a*r1,p+b*r2,.12)
	for i in [-1,0,1]:
		var p:=Vector3(i*1.56,0,-14)
		post(FLAME,p,.082,51)
		piece("s",GOLD,p+Vector3.UP*(1.9+i*.46),Vector3(.39,.91,.39))
	for z in [-8,-18,8]: chandelier(Vector3(0,9,z),2.45)
	lamp(Vector3(0,3,-2),"ffc987",10,3.)
	lamp(Vector3(0,3,-11),"c393ff",12,4.)
	lamp(Vector3(0,6,-18),"ffb969",15,5.)
	_bake()
