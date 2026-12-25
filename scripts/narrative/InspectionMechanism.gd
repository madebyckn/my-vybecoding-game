extends "res://scripts/narrative/Goldsmith.gd"
## Only the inspection replica owns joints. The world prop never moves.
signal operated(part: String, opening: bool)
signal settled(part: String, opened: bool)
var joints: Dictionary[String,Node3D]={}
var amounts: Dictionary[String,float]={}
var moving: String=""
var highlighted: String=""
var glow:=StandardMaterial3D.new()
var faces: Dictionary={}
var surfaces: Array[MeshInstance3D]=[]
var kind: String
var framing:=Vector3.ZERO
var fit_limit:=10.0
var drag_start:=0.0

func prepare(data: MemoryData) -> void:
	kind=data.clue.id
	if kind in ["watch","locket","matches","box","notes","letter","recipe","book"]:
		detail=true
		height=1.
		bounds=AABB(-Vector3.ONE*.5,Vector3(1.,.7,.3))
	else: build(data,true)
	glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color(1.,.65,.24,.24)
	_assemble()
	_finish_art()
	if joints.is_empty(): return
	for node in find_children("*","MeshInstance3D",true,false):
		if not node is Label3D: surfaces.append(node)

func joint(key:String,node:Node3D)->void:
	joints[key]=node
	amounts[key]=0.
	node.set_meta("action",key)
	node.set_meta("rest",node.transform)

func pick(camera:Camera3D,point:Vector2)->String:
	var origin:=camera.project_ray_origin(point)
	var direction:=camera.project_ray_normal(point)
	var best:=INF
	var action:=""
	for mesh in surfaces:
		if not mesh.is_visible_in_tree(): continue
		var inv:=mesh.global_transform.affine_inverse()
		var start:=inv*origin
		var ray:=inv.basis*direction
		var hit:Variant=mesh.get_aabb().intersects_ray(start,ray)
		if hit==null or origin.distance_to(mesh.to_global(hit))>best: continue
		if not faces.has(mesh): faces[mesh]=mesh.mesh.get_faces()
		var points:PackedVector3Array=faces[mesh]
		for i in range(0,points.size(),3):
			var p:Variant=Geometry3D.ray_intersects_triangle(start,ray,points[i],points[i+1],points[i+2])
			if p==null: continue
			var distance:=origin.distance_to(mesh.to_global(p))
			if distance>=best: continue
			best=distance
			var owner_node:Node=mesh
			while owner_node!=self and not owner_node.has_meta("action"):
				owner_node=owner_node.get_parent()
			action=owner_node.get_meta("action","")
	return action if available(action) else ""

func highlight(key:String)->void:
	if highlighted==key: return
	highlighted=key
	for mesh in surfaces:
		mesh.material_overlay=glow if key!="" and (joints[key]==mesh or joints[key].is_ancestor_of(mesh) or mesh.get_meta("action","")==key) else null

func activate(key:String)->void:
	if not available(key): return
	animate(key,amounts[key]<.5)

func animate(key:String,opening:bool)->void:
	moving=key
	highlight("")
	operated.emit(key,opening)
	var end:=1. if opening else 0.
	var duration:=.7 if key in ["lid","page","leaf","cover"] else .42
	var tw:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(pose.bind(key),amounts[key],end,maxf(.12,duration*absf(amounts[key]-end)))
	tw.tween_callback(func()->void:
		moving=""
		settled.emit(key,opening))

func available(key:String)->bool:
	if not joints.has(key) or moving!="": return false
	match key:
		"ring": return amounts.lid==1. and amounts.floor==0.
		"floor": return amounts.lid==1. and amounts.ring==1.
		"lid": return not amounts.has("ring") or amounts.ring==0.
		"cover": return amounts.page==0.
		"page": return amounts.get("cover",1.)==1. and amounts.leaf==0.
		"leaf": return amounts.page==1.
	return true

func pose(value:float,key:String)->void:
	amounts[key]=value
	var node:=joints[key]
	var rest:Transform3D=node.get_meta("rest")
	node.transform=rest
	match key:
		"lid":
			if kind=="locket":
				var latch:Node3D=node.get_node("Catch")
				latch.position.x=.909+.043*smoothstep(0.,.1,value)
				value=smoothstep(.09,1.,value)
			if kind=="box": node.rotate_x(-2.28*value)
			else: node.rotate_y((2.72 if kind=="watch" else -2.72)*value)
		"cap":
			node.position.y+=.20*value
			node.position.x+=.34*smoothstep(.4,1.,value)
			node.rotate_y(PI*value)
			node.rotate_z(-.35*smoothstep(.48,1.,value))
		"blade": node.rotate_z(-3.117*value)
		"crown":
			if kind=="clock": node.rotate_z(TAU*value)
			else: node.rotate_y(TAU*value)
			for i in gears.size():
				var ratio:float=[-.0625,-.75][i] if kind=="clock" else RATIOS[i]
				gears[i].rotation.z=(TAU*value+gear_phase)*ratio+(PHASES[i] if kind=="watch" else 0.)
		"tray": node.position.y-=.52*value
		"floor": node.rotate_x(-1.85*value)
		"ring":
			node.position.z+=.32*smoothstep(0.,.6,value)
			node.position.x+=.63*smoothstep(.38,1.,value)
			node.rotate_x(.62*value)
		"fold": node.rotate_x(-PI*value)
		"cover": node.rotate_y(-PI*value)
		"page","leaf":
			node.rotate_y(-PI*value)
			if key=="leaf": node.position.z+=.016*value
			if kind!="ledger": node.position.z+=.02*value
			_bend(node,value)
	_frame_open()

var gears:Array[Node3D]=[]
var fluid:Node3D
var gear_phase:=0.
var elapsed:=0.

func _process(delta:float)->void:
	if kind=="watch" and amounts.get("crown",0.)>0.:
		var tick:=delta*.38*amounts.crown
		gear_phase+=tick
		for i in gears.size():
			gears[i].rotate_z(tick*RATIOS[i])
		balance.rotation.z=.69*sin(gear_phase*29.)
		pallet.rotation.z=.19*tanh(6.*sin(gear_phase*29.))
	if not fluid: return
	elapsed+=delta
	var tilt:=clampf(global_basis.x.normalized().y,-.075,.075)
	fluid.rotation.z=lerpf(fluid.rotation.z,-tilt+.026*sin(elapsed*3.),1.-exp(-4.*delta))

func _frame_open()->void:
	var open:=maxf(amounts.get("lid",0.),amounts.get("cover",0.))
	framing=Vector3.ZERO
	match kind:
		"watch","locket","book","notes":
			framing.x=-.46*open
			fit_limit=lerpf(.76 if kind=="watch" else (.74 if kind in ["notes","book"] else .82),.54,open)
		"box":
			framing.y=.18*open
			fit_limit=lerpf(.83,.68,open)
		"matches":
			framing.y=-.26*amounts.tray
			fit_limit=.85
		"letter","recipe":
			framing.y=.31*amounts.fold
			fit_limit=lerpf(.99,.79,amounts.fold)
		"ledger": fit_limit=.99
		"umbrella": fit_limit=.94
		"razor":
			fit_limit=lerpf(1.59,1.22,amounts.blade)
			framing.x=.238*(1.-amounts.blade)
		"pen","drug","scent","wine","ink":
			framing.y=.1*amounts.cap
			fit_limit=lerpf(.91,.76,amounts.cap)

func _attach(first:int,key:String,origin:Vector3)->void:
	_group(first,key,origin)
	joint(key,get_child(-1))

func _assemble()->void:
	match kind:
		"watch": _watch()
		"locket": _locket()
		"matches": _matches()
		"box": _jewels()
		"ledger","book","notes": _book()
		"recipe","letter": _paper()
		"pen":
			var first:=get_child_count()
			_stem(.379,.245,.069,.064,JADE).mesh.cap_bottom=false
			for y:float in [.268,.288,.493]: _stem(y,.011,.072,.072,GOLD)
			_oval(0,.505,0,.129,.052,.129,GOLD)
			_box(0,.405,.066,.023,.174,.016,GOLD)
			_attach(first,"cap",Vector3(0,.26,0))
			for n:Node3D in get_children():
				if n!=joints.cap:
					n.position=n.position.rotated(Vector3.BACK,-PI/2)
					n.rotate_z(-PI/2)
		"clock":
			var knob:Node3D=get_child(-1)
			knob.scale.x=.74
			for i in 2:
				var hand:Node3D=get_child(get_child_count()-3+i)
				var pin:=Node3D.new()
				add_child(pin)
				pin.position=-bounds.get_center()
				hand.reparent(pin,false)
				hand.position-=pin.position
				gears.append(pin)
				move_child(pin,0)
			var first:=get_child_count()
			var pin_center:=knob.position
			for i in 8:
				var a:=i*PI/4.
				_disc(pin_center.x+.052*cos(a),pin_center.y+.052*sin(a),pin_center.z-.036,.009,.008,INK)
			_attach(first-1,"crown",pin_center)
		"razor":
			var blade:Node3D=$Blade
			blade.position.z+=.066
			blade.scale.y=.76
			_disc(blade.position.x,0,.026,.041,.135,GOLD)
			blade.rotate_z(3.117)
			joint("blade",blade)
		"drug","scent","wine","ink": _bottle()
	_frame_open()

const RATIOS:=[1.,-30./18.,30./12.]
const PHASES:=[0.,PI/18.,PI/12.]
var balance:Node3D
var pallet:Node3D

func _watch()->void:
	_disc(0,0,0,.485,.179,BRONZE)
	for z:float in [-.092,.092]:
		_ring(0,0,z,.46,.033)
		_ring(0,0,z,.416,.009,INK)
	for i in 48:
		var a:=TAU*i/48.
		_oval(.482*cos(a),.482*sin(a),0,.036,.042,.14,GOLD).rotation.z=a
	_disc(0,0,.1,.436,.02,"edd9af")
	_ring(0,0,.114,.292,.004,BRONZE)
	_ring(0,0,.113,.408,.005,INK)
	for i in 60:
		var a:=TAU*i/60.
		_box(.389*sin(a),.389*cos(a),.113,.006,.023 if i%5 else .035,.003,INK).rotation.z=-a
		if i%5==0:
			_print(["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][i/5],.339*sin(a),.339*cos(a),.114,.056)
	_print("ПЕТЕРБУРГЪ",0,.207,.116,.032)
	_disc(0,-.179,.114,.085,.004,IVORY)
	_ring(0,-.179,.119,.084,.004)
	for i in 12:
		var a:=TAU*i/12
		_disc(.069*sin(a),-.179+.069*cos(a),.119,.004,.002,INK)
	_box(.023,-.16,.122,.089,.006,.003,WINE).rotation.z=.68
	for i in 2:
		var length:=.235 if i else .347
		var first:=get_child_count()
		var z:=.13+i*.014
		_relief(PackedVector2Array([Vector2(0,-.076),Vector2(-.022,-.045),Vector2(-.008,.04),Vector2(-.009,length*.62),Vector2(-.024,length*.72),Vector2(0,length),Vector2(.024,length*.72),Vector2(.009,length*.62),Vector2(.008,.04),Vector2(.022,-.045)]),z,.008,BLUE)
		_disc(0,length*.72,z+.005,.01,.003,GOLD)
		_group(first,"Hand"+str(i),Vector3.ZERO)
		get_child(-1).rotation.z=.95 if i else -1.1
	_disc(0,0,.149,.029,.023,GOLD)
	_crystal(0,0,.155,.867,.867)
	mark=_print("s5_watch_mark",0,.091,.179,.039,WINE)
	_stem(.504,.089,.042,.049,BRONZE)
	_ring(0,.649,0,.087,.014)
	_links(Vector2(.034,.714),10)
	var start:=get_child_count()
	_profile([.502,.059,.519,.078,.555,.078,.579,.056],GOLD)
	for i in 32:
		var a:=i*TAU/32.
		_stem(.538,.045,.005,.005,GILT,.078*cos(a),.078*sin(a))
	_attach(start,"crown",Vector3(0,.54,0))
	_disc(0,0,-.095,.434,.016,BLUE)
	_ring(0,0,-.108,.406,.007)
	for i in 20:
		var a:=TAU*i/20.
		_scroll(.378*cos(a),.378*sin(a),-.109,.024,a,GILT)
	# The two mesh contacts are at 0 and -90 degrees on the middle wheel.
	gears.append(_wheel(30,Vector2(-.145,.079),.032,GILT))
	gears.append(_wheel(18,Vector2(.143,.079),.026,COPPER))
	gears.append(_wheel(12,Vector2(.143,-.101),.021,GILT))
	for i in gears.size(): gears[i].rotation.z=PHASES[i]
	var spring:=PackedVector3Array()
	for i in 321:
		var a:=TAU*i/40.
		var r:=.018+i*.00036
		spring.append(Vector3(-.145+r*cos(a),.079+r*sin(a),-.111))
	_wire(spring,.0037,STEEL)
	# Balance, jewel and rocking escapement fork.
	start=get_child_count()
	_ring(-.064,-.211,-.142,.108,.012,GILT)
	for i in 3:
		var a:=TAU*i/3.
		_box(-.064+.053*cos(a),-.211+.053*sin(a),-.14,.111,.012,.017,GOLD).rotation.z=a
		_disc(-.064+.106*cos(a),-.211+.106*sin(a),-.153,.009,.012,COPPER)
	_group(start,"Balance",Vector3(-.064,-.211,-.142))
	balance=get_child(-1)
	_disc(-.064,-.211,-.14,.021,.077,GOLD)
	_disc(-.064,-.211,-.181,.012,.01,WINE)
	start=get_child_count()
	_relief(PackedVector2Array([Vector2(.008,-.22),Vector2(.076,-.18),Vector2(.065,-.12),Vector2(.094,-.167),Vector2(.146,-.18),Vector2(.066,-.196)]),-.166,.012,GILT)
	_group(start,"Fork",Vector3(.076,-.18,-.166))
	pallet=get_child(-1)
	_screw(.076,-.18,-.176,.012)
	for s:float in [-1.,1.]:
		_relief(PackedVector2Array([Vector2(.066*s,.355),Vector2(.153*s,.254),Vector2(.301*s,.171),Vector2(.217*s,.311)]),-.157,.024,GILT)
		_screw(.192*s,.29,-.174,.019)
		_scroll(.224*s,.251,-.172,.033,0,COPPER)
	# Pierced cock over the balance, with two countersunk feet.
	_relief(PackedVector2Array([Vector2(-.255,-.194),Vector2(-.178,-.189),Vector2(-.068,-.196),Vector2(-.048,-.219),Vector2(-.147,-.291),Vector2(-.202,-.275),Vector2(-.157,-.253),Vector2(-.108,-.221),Vector2(-.23,-.233)]),-.167,.013,COPPER)
	for pos:Vector2 in [Vector2(-.23,-.211),Vector2(-.161,-.27),Vector2(.237,-.195)]:
		_disc(pos.x,pos.y,-.132,.027,.078,BRONZE)
		_screw(pos.x,pos.y,-.177,.018)
	_wire(PackedVector3Array([Vector3(.237,-.195,-.16),Vector3(.265,-.107,-.16),Vector3(.284,.037,-.16),Vector3(.247,.203,-.16)]),.019,GILT)
	_scroll(.232,-.049,-.162,.037,.14,COPPER)
	_disc(.076,-.18,-.139,.01,.07,STEEL)
	_disc(-.064,-.211,-.18,.011,.008,"a82932")
	_box(-.461,0,-.129,.038,.14,.11,BRONZE)
	_hinge(-.474,-.193)
	start=get_child_count()
	_disc(0,0,-.212,.473,.032,GOLD)
	_inlay(Print.MOTH,Vector3(0,0,-.23),Vector2(.89,.89),true).rotation.y=PI
	for r:float in [.395,.411,.445]: _ring(0,0,-.191,r,.005,BRONZE)
	for i in 12:
		var a:=TAU*i/12.
		_scroll(.328*cos(a),.328*sin(a),-.19,.062,a,COPPER)
	_print("А. В.",0,.046,-.19,.111,INK).rotation.y=0.
	_print("Петербургъ   •   1891",0,-.067,-.19,.042,INK).rotation.y=0.
	_attach(start,"lid",Vector3(-.474,0,-.193))

func _hinge(x:float,z:float)->void:
	_stem(0,.237,.014,.014,BRONZE,x,z)
	for i in 5: _stem((i-2)*.044,.04,.03,.03,GOLD if i%2==0 else COPPER,x,z)

func _locket()->void:
	_disc(0,0,0,.463,.067,GOLD).scale.z=1.12
	_ring(0,.587,0,.08,.018)
	_links(Vector2(.018,.647),10)
	_inlay(Print.MOTH,Vector3(0,0,-.036),Vector2(.89,.987),true).rotation.y=PI
	_inlay(Print.LADY,Vector3(0,0,.037),Vector2(.765,.884),true)
	_crystal(0,0,.052,.761,.883)
	for r:float in [.385,.405,.454]:
		_ring(0,0,.041,r,.012,GOLD if r!=.405 else BRONZE).scale.z=1.145
	for i in 42:
		var a:=TAU*i/42.
		_disc(.429*cos(a),.489*sin(a),.04,.012,.019,GILT)
	_hinge(-.454,.065)
	_box(.458,0,.027,.047,.082,.046,BRONZE)
	var first:=get_child_count()
	_disc(0,0,.091,.453,.038,GOLD).scale.z=1.135
	_inlay(Print.MOTH,Vector3(0,0,.112),Vector2(.879,.982),true)
	_disc(0,0,.069,.388,.005,WINE).scale.z=1.126
	_ring(0,0,.063,.346,.007).scale.z=1.15
	_print("IX  •  1891",0,0,.06,.062,GOLD).rotation.y=PI
	for i in 10:
		var a:=TAU*i/10
		_scroll(.279*cos(a),.32*sin(a),.061,.059,a,GILT)
	var catch_start:=get_child_count()
	_box(.455,0,.081,.064,.061,.072,GOLD)
	_disc(.468,0,.122,.022,.017,WINE)
	_group(catch_start,"Catch",Vector3(.455,0,.081))
	_attach(first,"lid",Vector3(-.454,0,.065))

func _bottle()->void:
	var center:=bounds.get_center()
	var radius:=.193 if kind=="wine" else (.43 if kind=="ink" else .31)
	for part in get_children():
		if part is MeshInstance3D and part.mesh is CylinderMesh and part.mesh.height>.045 and part.rotation==Vector3.ZERO:
			part.mesh.cap_top=false
			part.mesh.cap_bottom=false
			var glass:=StandardMaterial3D.new()
			glass.cull_mode=BaseMaterial3D.CULL_DISABLED
			glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color=Color("bb957657") if kind!="scent" else Color("da8eaf66")
			glass.roughness=.16
			part.material_override=glass
	for band in get_children():
		if band is MeshInstance3D and band.mesh is CylinderMesh and band.rotation==Vector3.ZERO and band.mesh.height<.045 and band.position.y>-.41:
			band.mesh.cap_top=false
			band.mesh.cap_bottom=false
	var start:=get_child_count()
	_stem(-.25,.38,radius*.79,radius*.89,"5b1820" if kind!="ink" else "182033")
	_stem(-.059,.008,radius*.89,radius*.89,"ae6936" if kind!="ink" else JADE)
	_group(start,"Liquid",Vector3(0,-.25,0))
	fluid=get_child(-1)
	fluid.position-=center
	_stem(.387,.005,.091,.091,INK).position-=center
	_ring(0,.389,0,.102,.012).rotation.x=0.
	get_child(-1).position-=center
	var plug:=_stem(.349,.08,.073,.084,BRONZE)
	plug.reparent($Stopper,false)
	plug.position=Vector3(0,-.02,0)
	joint("cap",$Stopper)

func _matches()->void:
	for s:float in [-1.,1.]:
		_box(0,0,s*.09,1.,.67,.016,WINE,HIDE)
		_box(s*.49,0,0,.021,.67,.18,BRONZE)
	_frame(.937,.612,.101,GOLD)
	_inlay(Print.SWALLOW,Vector3(0,0,.104),Vector2(.913,.588))
	for side:float in [-1.,1.]:
		_box(side*.501,0,0,.004,.626,.146,"723421",HIDE)
		for i in 20:
			_box(side*.505,-.277+i*.029,0,.004,.006,.144,BRONZE).rotation.x=.12
		for i in 9:
			_box(.413-i*.104,side*.328,.097,.046+.031*sin(i),.009,.005,"d3a66c",PAPER)
	var start:=get_child_count()
	_box(0,0,-.066,.946,.68,.016,IVORY,PAPER)
	for s:float in [-1.,1.]:
		_box(s*.46,0,0,.02,.68,.151,IVORY,PAPER)
		_box(0,s*.338,0,.944,.022,.15,BRONZE)
	for s:float in [-1.,1.]:
		_box(s*.413,0,-.055,.069,.64,.004,"eacb97",PAPER)
		_box(s*.378,0,-.051,.003,.64,.003,BRONZE)
	for i in 3:
		var first:=get_child_count()
		_box(0,0,0,.049,.518,.048,"c99b61",HIDE)
		_box(.01,0,.025,.005,.49,.002,BRONZE).rotation.z=.017
		_oval(.002,-.263,0,.071,.093,.066,"67211e").rotation.z=.13*i
		_oval(-.009,-.24,.008,.055,.069,.056,"81342a")
		_group(first,"Match"+str(i),Vector3.ZERO)
		var stick:Node3D=get_child(-1)
		stick.position=Vector3((i-1)*.22,.009*sin(3.*i),-.021)
		stick.rotation.z=[-.29,.17,-.1][i]
	_box(0,-.367,0,.21,.047,.12,GOLD)
	_attach(start,"tray",Vector3.ZERO)
	# The illustrated sleeve doubles as the pull target from straight on.
	for child in get_children():
		if child!=joints.tray: child.set_meta("action","tray")

func _jewels()->void:
	_box(0,0,-.19,1.,.67,.044,INK,HIDE)
	for s:float in [-1.,1.]:
		_box(s*.478,0,0,.044,.67,.418,INK,HIDE)
		_box(0,s*.314,0,.925,.044,.418,INK,HIDE)
		_box(s*.478,0,.21,.043,.67,.012,GOLD)
		_box(0,s*.314,.21,.92,.044,.012,GOLD)
		_box(s*.308,.333,.216,.156,.06,.058,GOLD)
	for s:float in [-1.,1.]:
		_rim_panel(.305*s,-.16,.96)
		for x:float in [-.415,.415]:
			_oval(x,s*.256,-.228,.131,.109,.112,BRONZE)
			_disc(x,s*.256,-.278,.05,.02,GOLD)
			_screw(x,s*.256,-.292,.019)
		for i in 5:
			_stem(.34,.039,.031,.031,COPPER if i%2 else GOLD,.303*s+(i-2)*.042,.213).rotation.z=PI/2
		_box(.469*s,0,0,.065,.641,.358,"58281b",HIDE)
		for y:float in [-.235,.235]:
			_screw(.474*s,y,.219,.013)
	_box(0,0,-.163,.91,.58,.022,JADE,HIDE).set_meta("well",true)
	_box(0,0,-.145,.59,.32,.013,IVORY,PAPER).rotation.z=.12
	_print("А. В.    17 / IX",0,0,-.134,.059).rotation=Vector3(0,0,.12)
	var start:=get_child_count()
	_box(0,0,.024,.896,.571,.047,WINE,preload("res://assets/textures/psx/velvet.png"))
	for i in 13:
		_oval((i-6)*.065,0,.043,.076,.536,.052,"6b1527" if i%2 else "551429").set_meta("velvet",i)
	for signum:float in [-1.,1.]:
		_box(.217*signum,0,.079,.014,.559,.074,BRONZE)
		_box(.327*signum,0,.078,.218,.011,.065,GOLD)
	_box(0,-.228,.071,.134,.087,.015,GOLD)
	_attach(start,"floor",Vector3(0,.283,.052))
	start=get_child_count()
	_ring(0,0,.09,.126,.022)
	_ring(0,0,.119,.126,.016)
	_ring(0,0,.106,.143,.004,COPPER)
	for i in 20:
		var a:=i*TAU/20.
		_disc(.126*cos(a),.126*sin(a),.135,.006,.004,COPPER)
	_disc(0,.12,.132,.062,.028,GOLD)
	_gem(Vector3(0,.12,.155),.058)
	for i in 6:
		var a:=i*TAU/6.
		_disc(.056*cos(a),.12+.056*sin(a),.157,.009,.034,GILT)
	_attach(start,"ring",Vector3(0,0,.09))
	start=get_child_count()
	_box(0,0,.267,1.01,.683,.098,WINE,HIDE)
	_box(0,0,.215,.873,.562,.012,JADE,HIDE)
	_inlay(Print.IRIS,Vector3(0,0,.207),Vector2(.82,.518)).rotation.y=PI
	_cartouche(.326)
	_rim_panel(.29,.309,.79)
	_rim_panel(-.31,.309,.79)
	_disc(0,-.296,.331,.058,.017,BRONZE)
	_disc(0,-.281,.342,.016,.005,INK)
	_box(0,-.306,.342,.018,.043,.006,INK)
	_box(0,-.35,.25,.159,.041,.12,GOLD)
	_frame(.93,.603,.319,GOLD)
	_inlay(Print.MOTH,Vector3(0,0,.323),Vector2(.481,.481),true)
	_ring(0,0,.327,.242,.011,GOLD)
	for x:float in [-.39,.39]:
		for y:float in [-.225,.225]: _rosette(x,y,.321,.05,4)
	_attach(start,"lid",Vector3(0,.34,.216))

func _writing(key:String,x:float,y:float,z:float,size:float,back:bool=false)->Label3D:
	var line:=_print(key,x,y,z,size)
	line.rotation=Vector3(0,PI if back else 0.,.032)
	line.basis.x.y+=.015
	line.basis.y.x+=.115
	return line

func _paper()->void:
	var letter:=kind=="letter"
	_box(0,0,0,1.,.63,.008,IVORY,PAPER)
	_frame(.933,.563,-.006,BRONZE)
	_print("С.-Петербургъ",0,0,-.008,.055)
	_writing("paper_inside" if letter else "dose_inside",0,.032,.008,.051)
	_writing("17 / IX    —    19 / IX",0,-.126,.008,.044)
	_box(-.143,-.123,.01,.216,.003,.001,WINE).rotation.z=-.087
	_foxing(.008)
	var first:=get_child_count()
	_box(0,0,.015,.996,.628,.009,"e6c28c",PAPER)
	_frame(.934,.561,.022,BRONZE)
	if letter:
		for s:float in [-1.,1.]:
			_box(s*.234,.124,.024,.53,.006,.003,BRONZE).rotation.z=s*.51
		_disc(0,0,.029,.104,.023,WINE)
		_ring(0,0,.044,.079,.006,BRONZE)
		_print("В",0,0,.046,.089,GOLD)
	else:
		_print("3  :  1",0,.073,.024,.097)
		_writing("dose_front",0,-.097,.024,.054)
	for s:float in [-1.,1.]:
		_scroll(s*.378,-.201,.024,.061,1.6,BRONZE)
	_dogear(.494,.314,.024)
	_print("А. В.",0,-.11,.009,.049).rotation.x=PI
	_attach(first,"fold",Vector3(0,.315,.01))
	if letter: mark=_print("s5_letter_mark",0,-.197,.052,.042,WINE)

var page_width:=.467
func _book()->void:
	var ledger:=kind=="ledger"
	var h:=.677 if ledger else 1.19
	var x:=0. if ledger else -.45
	var z:=.049 if ledger else .088
	if ledger:
		mark.position.z=.09
	else:
		page_width=.91
		_box(0,0,-.071,1.,1.27,.043,JADE,HIDE)
		for i in 16: _box(.012,0,-.044+i*.008,.937+.005*sin(i),1.203+.004*cos(3.*i),.0076,"d9bc86",PAPER)
		_box(-.481,0,0,.066,1.27,.216,JADE,HIDE)
		for i in 5: _box(-.481,-.51+i*.256,0,.078,.042,.228,GOLD)
		for i in 18:
			_wire(PackedVector3Array([Vector3(-.452,-.546+i*.064,.079),Vector3(-.427,-.531+i*.064,.092),Vector3(-.444,-.523+i*.064,.094)]),.004,IVORY)
		_stem(0,1.265,.063,.063,JADE,-.463,0).scale.z=1.7
		var start:=get_child_count()
		_box(0,0,.129,1.,1.27,.047,WINE if kind=="notes" else JADE,HIDE)
		_frame(.86,1.132,.155,GOLD)
		_frame(.827,1.099,.155,GOLD)
		_print("СТИХИ" if kind=="book" else "s5_habit",0,.332,.16,.076,GOLD)
		_inlay(Print.STAFF if kind=="notes" else Print.IRIS,Vector3(0,0,.161),Vector2(.731,.56)).position.y=-.042
		for y:float in [-.51,-.445,.465,.51]:_box(0,y,.157,.73,.008,.006,GOLD)
		_print("•  А. В.  •",0,-.383,.162,.055,GOLD)
		_attach(start,"cover",Vector3(-.481,0,.094))
		if kind=="notes":
			mark=_print("s5_notes_mark",0,-.284,.164,.045,IVORY)
			mark.reparent(joints.cover,false)
			mark.position-=joints.cover.position
	_box(x+page_width*.5,0,z,page_width,h,.004,"ddbc89",PAPER)
	_writing("poem_end" if kind=="book" else "page_last",x+page_width*.5,.07*h,z+.003,.055*h)
	_writing("17 • IX • 1891",x+page_width*.5,-.1*h,z+.003,.047*h)
	if kind=="notes":
		var circle:=_ring(x+page_width*.5,-.1*h,z+.004,.255,.002,WINE)
		circle.scale.z=.24
	for key:String in ["leaf","page"]:
		var base:=z+(.008 if key=="leaf" else .016)
		var first:=get_child_count()
		for back:bool in [false,true]:
			var face:=MeshInstance3D.new()
			face.position=Vector3(x,0,base)
			face.set_meta("side",-1. if back else 1.)
			face.set_meta("height",h)
			add_child(face)
		_attach(first,key,Vector3(x,0,base))
		for face:MeshInstance3D in joints[key].get_children():
			var paper:=SubViewport.new()
			paper.size=Vector2i(600,840)
			paper.disable_3d=true
			paper.render_target_update_mode=SubViewport.UPDATE_ONCE
			add_child(paper)
			var ink:=preload("res://scripts/narrative/InspectionPage.gd").new()
			ink.name="Inscription"
			ink.kind=kind
			ink.key=key
			ink.back=face.get_meta("side")<0.
			ink.size=Vector2(paper.size)
			paper.add_child(ink)
			var material:=StandardMaterial3D.new()
			material.albedo_texture=paper.get_texture()
			material.roughness=1.
			material.albedo_color=Color(.83,.8,.73)
			face.material_override=material
		_bend(joints[key],0.)

# The two surfaces share a circular neutral axis, with constant arc length.
func _bend(sheet:Node3D,t:float)->void:
	var bend:=.74*sin(PI*t)*cos(PI*t*.81)
	for face:MeshInstance3D in sheet.get_children():
		var side:float=face.get_meta("side")
		var h:float=face.get_meta("height")
		var mesh:=SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 33:
			var u:=i/32.
			var a:=bend*u
			var x:=page_width*(sin(a)/bend if absf(bend)>.001 else u)
			var z:=page_width*((1.-cos(a))/bend if absf(bend)>.001 else 0.)
			var normal:=side*Vector3(-sin(a),0.,cos(a))
			for j in 2:
				mesh.set_normal(normal)
				mesh.set_uv(Vector2(u if side>0. else 1.-u,j))
				mesh.add_vertex(Vector3(x,(.5-j)*h+.0012*sin(i*11.+j),z+(.5-j)*u*u*.084*sin(PI*t))+normal*.0008)
			if i==0: continue
			for index:int in ([0,2,1,1,2,3] if side>0. else [1,2,0,3,2,1]):
				mesh.add_index((i-1)*2+index)
		face.mesh=mesh.commit()
		faces.erase(face)

func _finish_art()->void:
	match kind:
		"razor":
			var blade:=joints.blade
			var start:=get_child_count()
			_scroll(0,.194,.021,.044,0,BRONZE)
			_scroll(0,.494,.021,.046,PI,BRONZE)
			_print("Воронцовъ",0,.343,.023,.034,INK).rotation.z=-PI/2
			_box(-.047,.336,.019,.005,.394,.003,GOLD)
			for part in get_children().slice(start):part.reparent(blade,false)
			var scale_panel:=_relief(PackedVector2Array([Vector2(.039,.038),Vector2(.116,.072),Vector2(.319,.094),Vector2(.453,.088),Vector2(.508,.021),Vector2(.492,-.051),Vector2(.351,-.061),Vector2(.147,-.048),Vector2(.04,-.02)]),.113,.022,"77312a")
			# Grip remains usable when only the spine of the blade is exposed.
			scale_panel.set_meta("action","blade")
			for x:float in [.074,.291,.46]:
				_ring(x,.005,.127,.027,.007)
				_screw(x,.005,.132,.018)
			_scroll(.398,.012,.127,.049,PI/2,GOLD)
			_scroll(.18,.003,.127,.047,0,GILT)
			_disc(.073,0,.072,.026,.119,GOLD)
			_box(.478,.012,.055,.023,.038,.114,BRONZE)
		"pen":
			for s:float in [-1.,1.]:
				var nib:=PackedVector2Array()
				for v:Vector2 in [Vector2(.003,.327),Vector2(.032,.326),Vector2(.056,.399),Vector2(.003,.487)]:
					nib.append(Vector2(s*v.x,v.y))
				_relief(nib,.017,.006,GILT)
				_scroll(.021*s,.384,.022,.014,PI,BRONZE)
			_disc(0,.383,.023,.008,.004,INK)
			_box(0,.435,.021,.003,.103,.004,INK)
			_ring(0,.399,.02,.013,.002,BRONZE)
		"ink","wine","scent","drug":
			var r:=.193 if kind=="wine" else (.43 if kind=="ink" else .31)
			for n in get_children():
				if n is MeshInstance3D and n.mesh is CylinderMesh and n.rotation==Vector3.ZERO and n.mesh.height>.045:
					n.mesh.radial_segments=12 if kind=="scent" else 24
			var start:=get_child_count()
			for i in 18:
				var a:=TAU*i/18.
				_stem(.048,.076,.007,.011,GILT,.133*cos(a),.133*sin(a))
			_stem(.104,.015,.149,.145,BRONZE)
			for n in get_children().slice(start):n.reparent(joints.cap,false)
			var face:=Vector3(0,-.185,r+.074)-bounds.get_center()
			if kind in ["scent","drug"]:
				return
			for s:float in [-1.,1.]:
				_scroll(s*.081,face.y,face.z,.026,PI,GOLD)
			_writing("С. Петербургъ",0,face.y-.066,face.z,.023)
		"photo":
			_dogear(.473,.526,.025)
			for s:float in [-1.,1.]: _scroll(.383*s,-.445,.021,.041,0,GILT)
		"ledger":
			for i in 13:
				_wire(PackedVector3Array([Vector3(-.019,.303-i*.05,.045),Vector3(.001,.299-i*.05,.083),Vector3(.021,.301-i*.05,.068)]),.003,COPPER)
		"notes","letter","book","recipe","locket","watch","box","matches": pass
		_: _trim(kind)
