class_name OfficeProp
extends Node3D
## Local front is +Z. World and viewport instances share a construction recipe,
## never the live object's transform, physics or focus state.
const FONT=preload("res://assets/fonts/Serif.ttf")
const HIDE=preload("res://assets/textures/atelier/hide.png")
const PAPER=preload("res://assets/textures/atelier/plaster.png")
const GOLD="c59850"
const INK="36251d"
var mark: Label3D
var height: float
var depth: float

func _part(mesh: PrimitiveMesh, p: Vector3, color: String, tex: Texture2D=null) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.albedo_texture=tex
	if color in [GOLD,"80603c","a5b3b6"]:
		mat.albedo_texture=preload("res://assets/textures/atelier/brass.png")
		mat.albedo_color=Color.WHITE if color==GOLD else Color(color)
	if mat.albedo_texture and not mesh is QuadMesh:
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*1.6
	mat.metallic=.54 if color==GOLD else 0.
	mat.roughness=.38 if color==GOLD else .83
	if detail and not mesh is QuadMesh:
		var aged:=ShaderMaterial.new()
		aged.shader=preload("res://shaders/antique_surface.gdshader")
		aged.set_shader_parameter("pigment",Color(color))
		aged.set_shader_parameter("metal",.64 if color in [GOLD,BRONZE,STEEL] else .06)
		aged.set_shader_parameter("grain",tex if tex else preload("res://assets/textures/atelier/linen.png"))
		aged.set_shader_parameter("mottling",preload("res://assets/textures/atelier/patina.png"))
		mesh.material=aged
	else: mesh.material=mat
	n.mesh=mesh
	n.position=p
	add_child(n)
	return n

func _box(x: float,y: float,z: float,w: float,h: float,d: float,color: String,tex: Texture2D=null) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w,h,d)
	var part:=_part(mesh,Vector3(x,y,z),color,tex)
	var radius:=minf(.024,minf(w,minf(h,d))*.32)
	if radius>.003:
		mesh.subdivide_width=4
		mesh.subdivide_height=4
		mesh.subdivide_depth=4
		var arrays:=mesh.get_mesh_arrays()
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var core:=mesh.size*.5-Vector3.ONE*radius
		for i:int in points.size():
			var q:=points[i]
			for axis:int in 3:
				if absf(q[axis])<mesh.size[axis]*.49: q[axis]*=core[axis]/(mesh.size[axis]*.3)
			var nearest:=q.clamp(-core,core)
			normals[i]=(q-nearest).normalized()
			points[i]=nearest+normals[i]*radius
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		var bevel:=ArrayMesh.new()
		bevel.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		part.material_override=mesh.material
		part.mesh=bevel
	return part

func _disc(x: float,y: float,z: float,r: float,d: float,color: String) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=d
	mesh.radial_segments=64
	var n:=_part(mesh,Vector3(x,y,z),color)
	n.rotation.x=PI/2.
	return n

func _print(text: String,x: float,y: float,z: float,size: float,color: String=INK) -> Label3D:
	var label:=Label3D.new()
	label.font=FONT
	label.text=text
	label.font_size=60
	label.pixel_size=size/60.
	label.position=Vector3(x,y,z)
	label.modulate=Color(color)
	label.outline_size=0
	label.double_sided=false
	label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	label.alpha_scissor_threshold=.32
	if z<0.: label.rotation.y=PI
	add_child(label)
	return label

func _frame(w: float,h: float,z: float,color: String) -> void:
	for signum: float in [-1.,1.]:
		_box(0.,signum*h*.5,z,w,.005,.002,color)
		_box(signum*w*.5,0.,z,.005,h,.002,color)

func build(data: MemoryData, close_up:bool=false) -> void:
	detail=close_up
	var id:=data.clue.id
	if data.id.is_empty():
		upright=id in UPRIGHT
		_craft(id)
		_finish()
		return
	height={"ledger":.73,"watch":1.,"letter":.63,"notes":1.24,"photo":1.12}[id]
	depth={"ledger":.056,"watch":.18,"letter":.009,"notes":.109,"photo":.019}[id]
	var z:=depth*.5
	var trace_y: float=-.19
	match id:
		"watch":
			_disc(0,0,0,.5,depth,GOLD)
			_disc(0,0,z,.464,.02,INK)
			_disc(0,0,z+.012,.451,.012,"ecd9ae")
			_disc(0,0,z+.02,.308,.004,GOLD)
			_disc(0,0,z+.024,.302,.006,"f3deb2")
			for i: int in 60:
				var a:=TAU*i/60.
				var v:=Vector2(sin(a),cos(a))
				_box(v.x*.424,v.y*.424,z+.022,.006,.037 if i%5==0 else .018,.004,INK).rotation.z=-a
				if i%5==0: _print(["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][i/5],v.x*.357,v.y*.357,z+.028,.057)
			_box(0,-.131,z+.036,.014,.39,.012,INK)
			_box(-.076,-.076,z+.045,.023,.275,.012,INK).rotation.z=-PI/4.
			_disc(0,0,z+.06,.038,.02,GOLD)
			_box(0,.523,0,.105,.071,.12,GOLD)
			var ring:=TorusMesh.new()
			ring.inner_radius=.069
			ring.outer_radius=.092
			_part(ring,Vector3(0,.625,0),GOLD).rotation.x=PI/2.
			_disc(0,0,-z,.395,.01,INK)
			_disc(0,0,-z-.008,.38,.01,GOLD)
			if not detail: _print("А В",0,0,-z-.02,.14)
			trace_y=.144
		"ledger","notes":
			var open:=id=="ledger"
			_box(0,0,-z+.005,1,height,.01,"792d26" if open else "29413e",HIDE)
			_box(0,0,.005,.964,height-.034,depth-.009,"d1ae77")
			if open:
				for side: float in [-1.,1.]:
					_box(.24*side,0,z+.004,.476,.69,.006,"ffe5af",PAPER)
					for i: int in 9: _box(.24*side,.163-.053*i,z+.008,.41,.0016,.001,"876848")
					_box(.346*side,0,z+.008,.002,.584,.001,"a95746")
				_print("s5_day",-.24,.247,z+.012,.045)
				_print("s5_visits",.24,.247,z+.012,.043)
				_print("14     "+tr("s5_call"),-.24,.133,z+.012,.029)
				_print("17     "+tr("s5_consult"),.24,.079,z+.012,.028)
				_print("—  42  —",-.24,-.298,z+.012,.025)
				_print("—  43  —",.24,-.298,z+.012,.025)
				trace_y=-.134
			else:
				_box(0,0,z+.006,1,height,.012,"47807a",HIDE)
				_frame(.835,1.094,z+.015,GOLD)
				_frame(.802,1.06,z+.015,GOLD)
				_print("s5_habit",0,.24,z+.019,.077,GOLD)
				_inlay(Print.STAFF,Vector3(0,-.056,z+.021),Vector2(.492,.492))
				_print("•   А. В.   •",0,-.388,z+.019,.055,GOLD)
				for y: float in [-.43,-.37,.37,.43]: _box(-.49,y,0,.041,.019,depth+.03,GOLD)
			_frame(.91,height-.085,-z-.002,GOLD)
			_print("А. В.",0,0,-z-.005,.048,GOLD)
		"letter":
			_box(0,0,0,1,height,depth,"ffdfa7",PAPER)
			_flap(.495,.302,-.014,z+.001)
			for side: float in [-1.,1.]:
				_box(.249*side,.146,z+.002,.58,.006,.002,"8a623f").rotation.z=side*.54
				_box(.249*side,-.153,z+.002,.58,.003,.002,"977956").rotation.z=-side*.54
			_disc(0,0,z+.012,.094,.023,"72201c")
			_disc(0,0,z+.025,.073,.006,"a02c21")
			_print("В",0,0,z+.031,.078,GOLD)
			_print("s5_doctor",0,0,-z-.004,.054)
		"photo":
			_box(0,0,0,1,height,depth,"ffeacd",PAPER)
			_inlay(Print.PHOTO,Vector3(0,.04,z+.003),Vector2(.899,.925))
			_print("s5_garden",0,-.486,z+.009,.05)
			_print("IX   •   1891",0,.14,-z-.004,.061)
			_print("А. В.",0,-.13,-z-.004,.048)
	mark=_print(data.clue.true_description,.237 if id=="ledger" else 0.,trace_y,z+(.049 if id=="watch" else .022),.035 if id=="ledger" else .047,"742820")
	if id=="photo" or id=="notes":
		mark.modulate=Color("ffe7ae")
	mark.rotation.z=.043
	mark.visible=false
	_extras(id)

const JADE="225353"
const IVORY="eedcb4"
const WINE="782b2b"
const STEEL="a5b3b6"
const BRONZE="80603c"
const EBONY="251d25"
const UPRIGHT=["ink","seal","scent","drug","wine","cup","bird","candle","umbrella","clock"]
var bounds: AABB
var upright:=false
var detail:=false

func _group(first: int, title: String, origin: Vector3) -> void:
	var joint:=Node3D.new()
	joint.name=title
	joint.position=origin
	add_child(joint)
	for i: int in range(get_child_count()-2,first-1,-1):
		var part:=get_child(i) as Node3D
		part.reparent(joint,false)
		part.position-=origin


func _oval(x:float,y:float,z:float,w:float,h:float,d:float,c:String)->MeshInstance3D:
	var m:=SphereMesh.new()
	m.radial_segments=32 if detail else 14
	m.rings=14 if detail else 7
	var n:=_part(m,Vector3(x,y,z),c)
	n.scale=Vector3(w,h,d)
	return n

func _ring(x:float,y:float,z:float,r:float,t:float,c:String=GOLD)->MeshInstance3D:
	var m:=TorusMesh.new()
	m.inner_radius=r-t
	m.outer_radius=r+t
	m.rings=48 if detail else 20
	m.ring_segments=10
	var n:=_part(m,Vector3(x,y,z),c)
	n.rotation.x=PI/2
	return n

func _stem(y:float,h:float,bottom:float,top:float,c:String,x:float=0.,z:float=0.)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.bottom_radius=bottom
	m.top_radius=top
	m.height=h
	m.radial_segments=48 if detail else 18
	return _part(m,Vector3(x,y,z),c)

func _profile(profile:Array,c:String)->void:
	for i: int in range(2,profile.size(),2):
		var a:float=profile[i-2]
		var b:float=profile[i]
		_stem((a+b)*.5,b-a,profile[i-1],profile[i+1],c)

func _rosette(x:float,y:float,z:float,r:float,count:int,c:String=GOLD)->void:
	_ring(x,y,z,r,.008,c)
	_disc(x,y,z,r*.18,.021,c)
	for i:int in count:
		var a:=TAU*i/count
		var petal:=_ring(x+sin(a)*r*.54,y+cos(a)*r*.54,z,r*.39,.006,c)
		petal.scale.x=.42
		petal.rotate_z(-a)

func _chain(x:float,y:float,n:int)->void:
	for i:int in n:
		var a:=float(i)*.145
		var link:=_ring(x+sin(a)*.41,y+(cos(a)-1.)*.41,0,.041,.008)
		link.scale.y=.73
		link.rotate_z(-a)
		if i%2: link.rotate_x(.78)

func _finish()->void:
	var first:=true
	for n:Node in get_children():
		if n is MeshInstance3D:
			var bb:AABB=n.transform*n.get_aabb()
			bounds=bb if first else bounds.merge(bb)
			first=false
		else:
			for child:Node in n.get_children():
				if child is MeshInstance3D: bounds=bounds.merge(n.transform*child.transform*child.get_aabb())
	height=bounds.size.y
	depth=bounds.size.z
	for n:Node3D in get_children(): n.position-=bounds.get_center()

func _extras(id:String)->void:
	match id:
		"watch":
			_ring(0,0,.085,.484,.028)
			_ring(0,0,-.087,.475,.028)
			_ring(0,0,-.098,.409,.011,BRONZE)
			_ring(0,0,.12,.294,.006,BRONZE)
			_chain(.025,.687,10)
			if detail:
				var crystal:=_oval(0,0,.165,.917,.917,.029,STEEL)
				var polish:=StandardMaterial3D.new()
				polish.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				polish.albedo_color=Color(.72,.89,1.,.055)
				polish.roughness=.11
				crystal.material_override=polish
				_print("ПЕТЕРБУРГЪ",0,.207,.128,.029)
				_ring(0,-.164,.128,.079,.004,BRONZE)
				_box(.016,-.16,.136,.087,.005,.006,INK).rotation.z=.45
				_disc(0,-.164,.14,.011,.012,GOLD)
				for i:int in 24:
					var theta:=TAU*i/24.
					_disc(.437*cos(theta),.437*sin(theta),-.094,.011,.012,BRONZE)
				for i:int in 56:
					var a:=i*TAU/56.
					_oval(.485*cos(a),.485*sin(a),0,.04,.04,.18,BRONZE)
				_train()
				var crown_start:=get_child_count()
				for i:int in 9: _stem(.492+i*.008,.005,.075,.075,GOLD)
				_group(crown_start,"Crown",Vector3(0,.524,0))
		"ledger","notes":
			if id=="ledger":
				_box(0,0,.008,.019,height,depth*.97,WINE,HIDE)
				for i:int in 14:
					_box(0,(i-6.5)*height*.063,depth*.5+.009,.041,.005,.007,BRONZE).rotation.z=.23
			else:
				_box(-.48,0,0,.046,height,depth+.011,JADE,HIDE)
			if detail:
				for i:int in 9:
					_box(0,0,.005+(i-4)*(depth-.012)/9.,.979+sin(i)*.006,height-.018+cos(i)*.004,(depth-.012)/10.,"d2ad74")
				for i:int in 4:
					_box(0,(i-1.5)*height*.19,-depth*.5-.002,.103,.015,.008,GOLD)
				if id=="notes":
					_rosette(0,-.169,.075,.115,7)
					_box(-.467,0,.052,.068,height,.035,JADE,HIDE)
					for i:int in 14: _box(-.465,(i-6.5)*height*.063,.072,.043,.005,.006,GOLD).rotation.z=.23
				else:
					for k:int in 4:
						for i:int in 55:
							var y:=.025-k*.053+.009*sin(i*(.86+k*.18))*sin(i*.25+k)+.003*cos(i*.37+k)
							_box(-.32+i*.004,y,.0354,.007,.0016,.0006,INK).rotation.z=sin(i*.92+k*.4)
		"letter":
			_ring(0,0,.032,.076,.007,BRONZE)
			_frame(.93,.56,-.006,BRONZE)
			for i:int in 18:
				var a:=TAU*i/18.
				_oval(sin(a)*.086,cos(a)*.086,.013,.024,.022,.015,WINE)
		"photo":
			_frame(.952,1.07,-.011,BRONZE)
			_frame(.938,1.054,.011,BRONZE)
			_print("№  218",0,-.374,-.014,.042)
			for x:float in [-.433,.433]:
				for y:float in [-.375,.453]:
					_box(x,y,.017,.104,.027,.006,BRONZE).rotation.z=signf(x*y)*-.77

func _craft(id:String)->void:
	match id:
		"pen","knife","razor","fork","key":
			if id=="pen":
				_profile([-.5,.016,-.47,.044,.22,.048,.27,.036,.32,.036],JADE)
				for y:float in [-.42,-.39,.18,.255,.314]: _stem(y,.013,.05,.05,GOLD)
				_stem(.4,.17,.055,.003,GOLD).scale.z=.26
				_box(0,.4,.01,.004,.14,.006,INK)
				_disc(0,.367,.017,.01,.006,INK)
				for side:float in [-1.,1.]:
					_box(.015*side,.361,.014,.003,.044,.003,BRONZE).rotation.z=side*.55
				_oval(.042,-.31,0,.028,.26,.026,GOLD)
			elif id=="key":
				_ring(0,.32,0,.163,.028)
				for x:float in [-.06,.06]: _ring(x,.32,0,.067,.013)
				_stem(-.143,.615,.038,.038,BRONZE)
				for y:float in [-.42,-.28,.084,.145]: _stem(y,.026,.056,.056,GOLD)
				_box(.103,-.359,0,.161,.098,.04,GOLD)
				for i in 3: _box(.055+i*.049,-.418,0,.027,.037+.025*i,.04,GOLD)
				_rosette(0,.32,.012,.067,5)
			elif id=="fork":
				_stem(-.306,.387,.023,.023,STEEL)
				_oval(0,-.478,0,.07,.055,.07,STEEL)
				_box(0,-.1,0,.2,.055,.04,STEEL)
				for x:float in [-.081,.081]: _box(x,.19,0,.038,.62,.04,STEEL)
				_stem(-.15,.04,.041,.041,GOLD)
			else:
				_oval(0,-.29,0,.132,.46,.069,EBONY)
				for sign_x:float in [-1.,1.]:
					_oval(.032*sign_x,-.285,.033,.009,.348,.008,GOLD)
				for i in 7:
					_disc(.016*sin(i*PI*.5),-.37+i*.03,.035,.006,.006,GOLD)
				for y:float in [-.425,-.285,-.165]: _disc(0,y,0,.012,.068,GOLD)
				var hinge:=get_child_count()
				_box(0,.139,0,.133,.437,.023,STEEL)
				_box(.057,.138,.009,.023,.432,.009,IVORY)
				if id=="knife":
					_stem(.424,.15,.066,.001,STEEL).scale.z=.16
				else:
					_box(0,.413,0,.132,.129,.022,STEEL)
					_box(.048,.19,.015,.026,.566,.006,IVORY)
					_box(-.059,.187,0,.026,.584,.036,EBONY)
					_print("ПЕТЕРБУРГЪ",-.012,.15,.02,.023,INK).rotation.z=PI/2
					for y:float in [.025,.275,.34]:
						_ring(-.012,y,.018,.018,.003,BRONZE)
				_box(0,-.073,0,.16,.045,.071,GOLD)
				_group(hinge,"Blade",Vector3(0,-.073,0))
			for n:Node3D in get_children():
				n.position=n.position.rotated(Vector3.BACK,PI/2)
				n.rotate_z(PI/2)
		"spec":
			for s:float in [-1.,1.]:
				_ring(s*.266,0,0,.205,.013).scale.z=.73
				var lens:=_disc(s*.266,0,0,.198,.009,"a4c7ce")
				lens.scale.z=.73
				var glass:=StandardMaterial3D.new()
				glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.albedo_color=Color(.58,.78,.77,.22)
				glass.roughness=.12
				lens.material_override=glass
				_box(s*.12,0,-.046,.7,.018,.017,BRONZE).rotation.z=s*.178
				_disc(s*.47,0,-.024,.024,.087,GOLD)
				if detail:
					_box(s*.47,0,.021,.031,.004,.004,INK).rotation.z=.53*s
					_oval(s*.077,-.042,-.022,.03,.082,.026,IVORY).rotation.z=-.3*s
			_box(0,0,0,.154,.025,.021,GOLD)
		"ink","scent","drug","wine","seal","candle","umbrella":
			if id=="candle":
				_profile([-.5,.23,-.47,.25,-.44,.19,-.4,.124,-.31,.061,-.24,.091,-.16,.04,.07,.038,.13,.151,.15,.148,.18,.083],GOLD)
				_stem(.324,.304,.067,.06,IVORY)
				_stem(.49,.034,.008,.006,INK)
				for i in 7:
					var a:=i*TAU/7.
					var drip:=.094+.064*sin(2.7*i)
					_oval(.059*cos(a),.478-.5*drip,.059*sin(a),.03,drip,.033,IVORY)
				_ring(0,.469,0,.056,.012,IVORY).rotation.x=0.
				_ring(0,.144,0,.145,.009,BRONZE).rotation.x=0.
				_ring(.119,-.07,0,.112,.017)
			elif id=="seal":
				_profile([-.5,.21,-.4,.21,-.36,.133,-.24,.117,-.18,.169],GOLD)
				_profile([-.18,.164,-.05,.104,.31,.193,.44,.144,.49,.034],WINE)
				var stamp_start:=get_child_count()
				_rosette(0,0,-.505,.152,6,BRONZE)
				for n:Node3D in get_children().slice(stamp_start):
					n.position=n.position.rotated(Vector3.LEFT,PI/2)
					n.rotate_x(-PI/2)
			elif id=="umbrella":
				_stem(-.04,.92,.012,.012,BRONZE)
				for i:int in 9:
					var a:=TAU*i/9
					var rib:=_stem(-.084,.714,.008,.036,EBONY,cos(a)*.026,sin(a)*.026)
					rib.rotate_z(-.063*cos(a))
					rib.rotate_x(.063*sin(a))
				_stem(.108,.026,.058,.058,WINE)
				_ring(.045,.421,0,.049,.012)
			else:
				var c:=str({"wine":"214137","scent":"684564","ink":"192736","drug":"78421d"}[id])
				var r:=.193 if id=="wine" else (.43 if id=="ink" else .31)
				_profile([-.5,r*.87,-.46,r,-.396,r,.04 if id=="wine" else .15,r,.245,r*.68,.29,.109,.386,.109],c)
				if detail:
					_stem(-.496,.014,r*.8,r*.8,BRONZE)
					_stem(.302,.014,.117,.117,GOLD)
				for y:float in [-.423,-.002,.029]: _stem(y,.017,r+.005,r+.005,GOLD)
				_stem(.349,.039,.136,.136,BRONZE)
				if id=="scent":
					for i:int in 12:
						var a:=TAU*i/12.
						_oval(.29*sin(a),-.167,.29*cos(a),.11,.49,.11,"a05a74")
				var cap:=get_child_count()
				_stem(.417,.101,.122,.143,GOLD)
				_oval(0,.479,0,.29,.115,.29,c)
				_group(cap,"Stopper",Vector3(0,.369,0))
				if id in ["drug","scent"]:
					var offset:=r+(.035 if id=="scent" else .004)
					_box(0,-.204,offset,.36,.37,.014,BRONZE)
					_inlay(Print.TINCTURE if id=="drug" else Print.VIOLET,Vector3(0,-.204,offset+.008),Vector2(.35,.355))
				else:
					_disc(0,-.185,r+.031,.129,.068,IVORY)
					_print("1892" if id=="wine" else "АВ",0,-.185,r+.069,.075)
					_ring(0,-.185,r+.066,.124,.009)
		"cup","soap":
			var dish:=id=="soap"
			var top:=.105 if dish else .354
			_profile([-.36,.212,-.323,.219,-.303,.19,-.23,.305,-.1,.405,top,.45],IVORY)
			for y:float in [top,top-.05]:
				_ring(0,y,0,.449 if y==top else .441,.012,GOLD if y==top else JADE).rotation.x=0
			if dish:
				_oval(0,.13,0,.64,.226,.417,"e6af85")
				for n:Node3D in get_children():
					n.position.y*=.56
					n.scale.y*=.56
					n.scale.z*=.68
				upright=true
			else:
				_ring(.453,.063,0,.184,.042,IVORY).scale.x=.82
				_stem(top+.002,.006,.409,.407,"71371f")
				for i:int in 12:
					var a:=TAU*i/12.
					_oval(.423*cos(a),.111,.423*sin(a),.048,.174,.048,JADE)
					if detail:
						for side:float in [-1.,1.]:
							var leaf:=_oval(.427*cos(a+side*.082),.146,.427*sin(a+side*.082),.031,.088,.021,"446876")
							leaf.rotation.y=PI/2.-a
							leaf.rotate_object_local(Vector3.BACK,.57*side)
						_oval(.432*cos(a),.207,.432*sin(a),.035,.035,.035,GOLD)
		"clock","locket","mirror","record":
			var r:=.336 if id=="clock" else .5
			_disc(0,0,0,r,.26 if upright else .057,EBONY if id=="record" else GOLD)
			var z:=.134 if upright else .034
			_ring(0,0,z,r-.017,.012)
			if id=="record":
				if detail:
					for i:int in 18: _ring(0,0,.029,.173+i*.016,.0016,"4d4044")
				_disc(0,0,.032,.16,.012,WINE)
				_ring(0,0,.04,.141,.006)
				_print("ВАЛЬС",0,.062,.046,.038,GOLD)
				_disc(0,0,.04,.019,.01,INK)
				_disc(0,0,-.032,.16,.011,JADE)
			elif id=="clock":
				_box(0,-.34,0,.744,.083,.341,BRONZE)
				_ring(0,.39,0,.089,.018)
				_disc(0,0,z,.284,.016,IVORY)
				for i:int in 12:
					var a:=TAU*i/12.
					_box(.242*sin(a),.242*cos(a),z+.013,.014,.05,.01,INK).rotation.z=-a
				_box(.04,.08,z+.022,.016,.205,.014,INK).rotation.z=-.45
				_box(-.087,0,z+.037,.204,.016,.014,INK)
				_disc(0,0,-.149,.092,.072,GOLD)
			elif id=="mirror":
				_disc(0,0,.04,.441,.016,STEEL)
				_ring(0,0,.043,.435,.013,BRONZE)
				_oval(0,-.73,0,.187,.696,.102,BRONZE)
				_rosette(0,0,-.035,.386,9)
			else:
				_ring(0,0,-.032,.425,.016,BRONZE)
				_chain(.021,.624,9)
				var lid:=get_child_count()
				_disc(0,0,.043,.443,.031,WINE)
				_rosette(0,0,.065,.356,8)
				_group(lid,"Lid",Vector3(-.45,0,0))
				_ring(0,.554,0,.089,.021)
				_print("В",0,0,-.035,.23)
		"bird":
			_stem(-.41,.12,.363,.278,JADE)
			_stem(-.359,.02,.31,.31,GOLD)
			_oval(0,-.11,0,.706,.58,.418,IVORY)
			_oval(.192,.175,0,.354,.354,.375,IVORY)
			_stem(.164,.21,.058,.003,GOLD,.412).rotation.z=-PI/2
			for s:float in [-1.,1.]:
				_oval(.235,.206,s*.173,.046,.046,.046,INK)
				for i:int in 6: _oval(-.17,-.166+i*.041,s*.172,.497-i*.024,.094,.098,JADE).rotation.z=.22
		"comb":
			_oval(0,.132,0,1.,.192,.079,"88411e")
			for i:int in 24:
				var h:=.28 if i==7 else .363
				_stem(.123-h*.5,h,.005,.016,"994520",-.423+i*.0368)
			for i:int in 7: _disc(-.33+i*.11,.138,.036,.022,.024,GOLD)
		"gloves":
			for s:float in [-1.,1.]:
				var x:=s*.18
				_oval(x,-.132,0,.33,.53,.102,INK)
				for i:int in 4: _oval(x-.106+i*.071,.227,0,.078,.5-absf(i-1.6)*.075,.064,INK)
				_oval(x+s*.159,-.047,0,.093,.34,.081,INK).rotation.z=-s*.51
				_box(x,-.354,0,.304,.184,.102,INK,HIDE)
				_disc(x,-.359,.055,.028,.018,GOLD)
				if detail:
					for j in 13:
						_box(x-.13+.022*j,-.422,.052,.013,.004,.002,"b99869").rotation.z=.27
					for j in 3:
						_oval(x+.059*(j-1),-.11,.047,.009,.26,.008,BRONZE).rotation.z=.13*(1-j)
		_:
			_stationery(id)

func _stationery(id:String)->void:
	var thick:=.42 if id=="box" else (.186 if id in ["book","matches"] else .023)
	var h:=1.31 if id=="book" else .672
	var c:String={"matches":WINE,"portrait":IVORY,"book":JADE,"box":INK,"recipe":IVORY,"card":IVORY}[id]
	_box(0,0,0,1,h,thick,c,PAPER if c==IVORY else HIDE)
	if id=="recipe": _flap(.484,.324,.047,thick*.5+.001)
	var z:=thick*.5
	var foil:=BRONZE if c==IVORY else GOLD
	_frame(.93,h-.07,-z-.003,foil)
	if detail:
		for side:float in [-1.,1.]:
			for edge:float in [-1.,1.]:
				_disc(.424*side,(h*.5-.071)*edge,-z-.003,.016,.006,foil)
	var face:=get_child_count()
	if id=="box":
		_box(0,0,z+.05,1.01,h+.01,.106,WINE,HIDE)
		_box(0,-h*.5,0,.139,.051,.16,GOLD)
		z+=.104
		for x:float in [-.395,.395]:
			for y:float in [-.235,.235]:
				_rosette(x,y,z+.004,.047,4)
		_frame(.67,.594,z+.005,GOLD)
	elif id=="book":
		_box(.006,0,0,1.008,h-.028,.151,"d9c496")
		for i:int in 5: _box(-.489,-.54+i*.27,0,.051,.041,.213,GOLD)
	elif id=="matches":
		_box(0,-h*.5,0,.966,.013,.14,BRONZE)
		for i:int in 17: _box(-.41+i*.05,-h*.5-.009,0,.008,.006,.124,INK)
	_frame(.927,h-.064,z+.004,foil)
	match id:
		"portrait":
			var q:=QuadMesh.new()
			q.size=Vector2(.857,.528)
			_part(q,Vector3(0,0,z+.005),"cda877",preload("res://assets/textures/atelier/embankment.png"))
			for side:float in [-1.,1.]:
				var x:=side*.103
				_oval(x,-.134,.017,.223,.247,.005,INK)
				_oval(x,.013,.019,.122,.173,.005,INK)
				_oval(x+.01,.004,.021,.098,.138,.004,"855437")
				_oval(x-.021,.011,.024,.066,.123,.003,INK)
				_box(x,-.073,.023,.056,.037,.004,"b59869").rotation.z=PI*.25
				_oval(x,.079,.024,.162,.029,.005,INK)
				_oval(x,.109,.024,.099,.074,.005,INK)
			_print("VII • 1893",0,0,-z-.009,.071)
		"recipe":
			_print("3  :  1",0,.133,z+.013,.085)
			for i:int in 3:
				for j:int in 53: _box(-.323+j*.012,-.012-i*.082+.013*sin(j*.83+i)*cos(j*.33),z+.009,.018,.005,.002,INK).rotation.z=sin(j*.8)
		"card":
			_print("А. Воронцовъ",0,.046,z+.011,.099)
			_print("С.-Петербургъ",0,-.097,z+.011,.052)
		_:
			if id=="matches":
				_inlay(Print.SWALLOW,Vector3(0,0,z+.01),Vector2(.91,.597))
			elif id=="box":
				_inlay(Print.IRIS,Vector3(0,0,z+.015),Vector2(.64,.567))
			else:
				_rosette(0,0,z+.012,.207,5 if id=="box" else 9,foil)
			if id=="book": _print("СТИХИ",0,.369,z+.016,.096,GOLD)
			if id=="book":
				_box(.27,-.57,z+.004,.077,.258,.007,WINE)
				_print("•  П. Б.  •",0,-.337,z+.016,.046,GOLD)
			if id=="matches": _print("I",0,0,-z-.01,.13,GOLD)
	_group(face,"Cover",Vector3(-.49,0,z))

# Separate fold with the hinge on the crease, ready for an opening animation.
func _flap(half_width:float, crease:float, tip:float, z:float)->void:
	var face:=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p:Vector3 in [Vector3(-half_width,crease,z),Vector3(half_width,crease,z),Vector3(0,tip,z+.0004)]:
		face.set_normal(Vector3.BACK)
		face.set_uv(Vector2(p.x+.5,p.y+.5))
		face.add_vertex(p)
	var flap:=MeshInstance3D.new()
	flap.mesh=face.commit()
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=PAPER
	mat.albedo_color=Color("efd097")
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	flap.material_override=mat
	var start:=get_child_count()
	add_child(flap)
	_group(start,"Fold",Vector3(0,crease,z))

# A closed ribbon with a rectangular section for gear rims and the hairspring.
func _ribbon(path: Array[Vector2], width: float, thick: float, pos: Vector3, tint: String) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var last:Array[Vector3]=[]
	for p in path:
		var edge:=p.normalized()*(width if width>0. else p.length()-.006)
		var row:Array[Vector3]=[Vector3(p.x,p.y,0),Vector3(p.x,p.y,thick),
			Vector3(edge.x,edge.y,thick),Vector3(edge.x,edge.y,0)]
		if not last.is_empty():
			for i in 4:
				var j:=(i+1)%4
				for vertex in [last[i],row[i],row[j],last[i],row[j],last[j]]:
					st.add_vertex(vertex)
		last=row
	st.generate_normals()
	var piece:=MeshInstance3D.new()
	piece.mesh=st.commit()
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color(tint)
	finish.metallic=.52
	finish.roughness=.31
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	piece.material_override=finish
	piece.position=pos
	add_child(piece)


const TEETH:=[30,20,16,12]
func _train()->void:
	_disc(0,0,-.106,.383,.006,EBONY)
	# A common module and half-pitch offset on alternate wheels.
	var centers:=[Vector2(-.12,.064),Vector2(.18,.064),Vector2(.18,-.152),Vector2(-.12,-.188)]
	for i in TEETH.size():
		var n:int=TEETH[i]
		var r:=.006*n
		var x:float=centers[i].x
		var y:float=centers[i].y
		var first:=get_child_count()
		var outline:Array[Vector2]=[]
		for j in n:
			for k in 4:
				var phase:float=[-.36,-.14,.14,.36][k]
				var a:=TAU*(j+phase+(.5 if i==1 else 0.))/n
				outline.append(Vector2.from_angle(a)*(r+(.009 if k==1 or k==2 else -.012)))
		outline.append(outline[0])
		_ribbon(outline,r-.026,.024,Vector3(x,y,-.139),"f2bd66" if i%2==0 else "ce8b50")
		for j in 6:
			var a:=TAU*j/6.
			_box(x+cos(a)*r*.46,y+sin(a)*r*.46,-.126,r*.87,.014,.018,GOLD).rotation.z=a
		_disc(x,y,-.128,.031,.038,BRONZE)
		_disc(x,y,-.148,.019,.007,GOLD)
		_box(x,y,-.152,.026,.004,.002,INK).rotation.z=.7
		_group(first,"Gear"+str(i),Vector3(x,y,-.12))
	var spring:Array[Vector2]=[]
	for i in 161:
		spring.append(Vector2.from_angle(i*TAU/32.)*(.018+.00044*i))
	_ribbon(spring,0.,.006,Vector3(.07,.25,-.124),"d7be87")
	_ring(.07,.25,-.131,.105,.006,BRONZE)

# Two rows of four illustrations. The inset keeps adjacent prints off the rim.
enum Print { PHOTO, TINCTURE, LADY, MOTH, STAFF, VIOLET, SWALLOW, IRIS }
func _inlay(tile:int, pos:Vector3, size:Vector2, round_cut:bool=false)->MeshInstance3D:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=64 if round_cut else 4
	for i in count:
		var angle:=TAU*i/count
		var start:=angle if round_cut else angle+PI/4.
		var radius:=.5 if round_cut else sqrt(.5)
		for p:Vector2 in [Vector2.ZERO,Vector2.from_angle(start+TAU/count)*radius,Vector2.from_angle(start)*radius]:
			surface.set_normal(Vector3.BACK)
			surface.set_uv((Vector2(tile%4,tile/4)+Vector2(.5,.5)+Vector2(p.x,-p.y)*.975)/Vector2(4,2))
			surface.add_vertex(Vector3(p.x*size.x,p.y*size.y,0))
	var panel:=MeshInstance3D.new()
	panel.mesh=surface.commit()
	var paint:=StandardMaterial3D.new()
	paint.albedo_texture=preload("res://assets/textures/atelier/miniatures.png")
	paint.roughness=.64
	paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	panel.material_override=paint
	panel.position=pos
	add_child(panel)
	return panel
