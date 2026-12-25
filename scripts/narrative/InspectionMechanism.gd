extends OfficeProp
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
	if kind in ["matches","box","notes","letter","recipe","book"]:
		detail=true
		height=1.
		bounds=AABB(-Vector3.ONE*.5,Vector3(1.,.7,.3))
	else: build(data,true)
	glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color(1.,.65,.24,.24)
	_assemble()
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
		mesh.material_overlay=glow if key!="" and (joints[key]==mesh or joints[key].is_ancestor_of(mesh)) else null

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
			if kind=="box": node.rotate_x(-2.28*value)
			else: node.rotate_y((2.72 if kind=="watch" else -2.72)*value)
		"cap":
			node.position.y+=.20*value
			node.position.x+=.34*smoothstep(.4,1.,value)
			node.rotate_y(PI*value)
			node.rotate_z(-.35*smoothstep(.48,1.,value))
		"blade": node.rotate_z(-2.99*value)
		"crown":
			if kind=="clock": node.rotate_z(TAU*value)
			else: node.rotate_y(TAU*value)
			for i in gears.size():
				var ratio:float=[-.0625,-.75][i] if kind=="clock" else (1. if i%2==0 else -1.)*(30./TEETH[i])
				gears[i].rotation.z=(TAU*value+gear_phase)*ratio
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
		var beat:=sin(gear_phase*32.)
		$Balance.rotation.z=.82*beat
		$Pallet.rotation.z=.16*tanh(beat*4.)
		for i in gears.size():
			gears[i].rotate_z(tick*(1. if i%2==0 else -1.)*(30./TEETH[i]))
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
		"razor":
			fit_limit=lerpf(1.68,1.23,amounts.blade)
			framing.x=.238*(1.-amounts.blade)
		"matches":
			framing.y=-.26*amounts.tray
			fit_limit=.85
		"letter","recipe":
			framing.y=.31*amounts.fold
			fit_limit=lerpf(.99,.79,amounts.fold)
		"ledger": fit_limit=.99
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
			blade.position.z+=.054
			blade.scale.y=.76
			_disc(blade.position.x,0,.026,.041,.135,GOLD)
			blade.rotate_z(2.99)
			joint("blade",blade)
		"drug","scent","wine","ink": _bottle()
	_frame_open()

func _watch()->void:
	for n:Node3D in get_children():
		if n.name.begins_with("Gear"): gears.append(n)
	for i in 18:
		var a:=i*TAU/18.
		var rib:=_stem(.526,.063,.005,.005,BRONZE,.076*cos(a),.076*sin(a))
		rib.reparent($Crown,false)
		rib.position.y-=.524
	joint("crown",$Crown)
	_stem(0,.175,.032,.032,GOLD,-.48,-.144)
	var first:=get_child_count()
	_ring(.07,.25,-.139,.088,.008)
	_box(.07,.25,-.141,.172,.012,.014,GOLD)
	_disc(.07,.25,-.146,.016,.013,WINE)
	_group(first,"Balance",Vector3(.07,.25,-.138))
	first=get_child_count()
	_box(.243,-.222,-.136,.014,.112,.012,BRONZE).rotation.z=.47
	_disc(.243,-.222,-.145,.014,.008,GOLD)
	_group(first,"Pallet",Vector3(.243,-.222,-.136))
	first=get_child_count()
	_disc(0,0,-.179,.474,.038,GOLD)
	_disc(0,0,-.20,.426,.009,WINE)
	_ring(0,0,-.21,.41,.009)
	_inlay(Print.MOTH,Vector3(0,0,-.208),Vector2(.812,.812),true).rotation.y=PI
	_ring(0,0,-.155,.403,.004,BRONZE)
	_print("А. В.   •   1891",0,0,-.156,.06,INK).rotation.y=0.
	_attach(first,"lid",Vector3(-.48,0,-.144))

func _locket()->void:
	var lid:Node3D=$Lid
	lid.position.z+=.046
	_stem(0,.18,.032,.032,GOLD,-.453,.052).position-=bounds.get_center()
	var first:=get_child_count()
	joint("lid",lid)
	_disc(0,0,.036,.417,.012,INK)
	_disc(0,0,.044,.387,.01,"ceaa77")
	_ring(0,0,.048,.365,.008,BRONZE)
	_inlay(Print.LADY,Vector3(0,0,.051),Vector2(.728,.728),true)
	_ring(0,0,.054,.372,.014)
	for i in 44:
		var a:=TAU*i/44.
		_disc(.398*cos(a),.398*sin(a),.051,.009,.014,GOLD)
	var glass:=_oval(0,0,.052,.72,.72,.026,STEEL)
	var crystal:=StandardMaterial3D.new()
	crystal.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	crystal.albedo_color=Color(.8,.89,1.,.075)
	crystal.roughness=.09
	glass.material_override=crystal
	for node:Node3D in get_children().slice(first):
		node.position-=bounds.get_center()
	var inside:=get_child_count()
	_ring(.45,0,.025,.39,.008)
	_ring(.45,0,.025,.356,.004,BRONZE)
	_print("IX  •  1891",.45,0,.022,.065,GOLD).rotation.y=PI
	for node:Node3D in get_children().slice(inside):
		node.reparent(lid,false)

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
	_inlay(Print.SWALLOW,Vector3(0,0,.1),Vector2(.927,.597))
	for side:float in [-1.,1.]:
		_box(side*.502,0,0,.005,.61,.134,INK,HIDE)
		for i in 22:
			_box(side*.506,-.28+i*.026,0,.003,.006,.118,BRONZE).rotation.x=.22
	var start:=get_child_count()
	_box(0,0,-.066,.946,.68,.016,IVORY,PAPER)
	for s:float in [-1.,1.]:
		_box(s*.46,0,0,.02,.68,.151,IVORY,PAPER)
		_box(0,s*.338,0,.944,.022,.15,BRONZE)
	for i in 3:
		var x:float=[-.298,-.072,.268][i]
		var angle:float=[-.16,.27,-.34][i]
		var y:float=[-.012,.01,-.022][i]
		_box(x,y,-.031,.036,.53,.034,"deb780").rotation.z=angle
		_oval(x+.263*sin(angle),y-.263*cos(angle),-.03,.055,.074,.051,WINE).rotation.z=angle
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
		for t:float in [-1.,1.]:
			_oval(.426*s,.27*t,-.223,.134,.1,.106,BRONZE)
			_disc(.469*s,.306*t,.221,.028,.015,GOLD)
			_box(.469*s,.306*t,.231,.032,.005,.003,INK).rotation.z=s*t*.66
		for z:float in [-.146,.154]:
			_box(0,.34*s,z,.965,.018,.027,GOLD)
		_stem(.34,.198,.023,.023,BRONZE,.308*s,.217).rotation.z=PI/2.
	_box(0,0,-.163,.91,.58,.022,JADE,HIDE)
	_box(0,0,-.145,.59,.32,.013,IVORY,PAPER).rotation.z=.12
	_print("А. В.    17 / IX",0,0,-.134,.059).rotation=Vector3(0,0,.12)
	var start:=get_child_count()
	_box(0,0,.024,.896,.571,.047,WINE,preload("res://assets/textures/psx/velvet.png"))
	for i in 7: _oval((i-3)*.124,0,.045,.126,.552,.046,WINE)
	_box(0,-.228,.071,.134,.087,.015,GOLD)
	_attach(start,"floor",Vector3(0,.283,.052))
	start=get_child_count()
	_ring(0,0,.09,.126,.022)
	_ring(0,0,.119,.126,.016)
	var cut:=CylinderMesh.new()
	cut.radial_segments=8
	cut.top_radius=.034
	cut.bottom_radius=.061
	cut.height=.046
	_part(cut,Vector3(0,.124,.153),"21998b").rotation.x=PI/2
	for i in 6:
		var a:=TAU*i/6.
		_disc(.051*cos(a),.124+.051*sin(a),.15,.008,.043,GOLD)
	for x:float in [-.045,.045]: _disc(x,.12,.14,.014,.042,GOLD)
	_attach(start,"ring",Vector3(0,0,.09))
	start=get_child_count()
	_box(0,0,.267,1.01,.683,.098,WINE,HIDE)
	_box(0,0,.215,.873,.562,.012,JADE,HIDE)
	_box(0,-.35,.25,.159,.041,.12,GOLD)
	_oval(0,-.296,.321,.116,.111,.021,GOLD)
	_disc(0,-.283,.332,.014,.004,INK)
	_box(0,-.306,.332,.012,.034,.004,INK)
	_frame(.93,.603,.319,GOLD)
	_inlay(Print.IRIS,Vector3(0,0,.318),Vector2(.58,.58))
	_frame(.59,.59,.322,GOLD)
	for x:float in [-.39,.39]:
		_ring(x,0,.324,.072,.006).scale.z=2.1
		_oval(x,0,.332,.059,.09,.022,JADE)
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
		for i in 10: _box(.012,0,-.044+i*.013,.937,1.203,.012,"d9bc86",PAPER)
		_box(-.481,0,0,.066,1.27,.216,JADE,HIDE)
		for i in 5: _box(-.481,-.51+i*.256,0,.078,.042,.228,GOLD)
		var start:=get_child_count()
		_box(0,0,.129,1.,1.27,.047,JADE,HIDE)
		_frame(.86,1.132,.155,GOLD)
		_frame(.827,1.099,.155,GOLD)
		_print("СТИХИ" if kind=="book" else "s5_habit",0,.332,.16,.076,GOLD)
		if kind=="notes":
			_inlay(Print.STAFF,Vector3(0,-.019,.159),Vector2(.512,.512))
		else: _rosette(0,-.044,.162,.201,9)
		for side:float in [-1.,1.]:
			for j in 7:
				_box(-.468,.092*j*side,.156,.044,.009,.013,IVORY).rotation.z=.21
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
	var bend:=.86*sin(TAU*t)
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
				mesh.add_vertex(Vector3(x,(.5-j)*h,z)+normal*.0008)
			if i==0: continue
			for index:int in ([0,2,1,1,2,3] if side>0. else [1,2,0,3,2,1]):
				mesh.add_index((i-1)*2+index)
		face.mesh=mesh.commit()
		faces.erase(face)
