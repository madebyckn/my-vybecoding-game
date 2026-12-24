class_name DreamArchitecture
extends RefCounted
## Decorative projections never replace walkable floors, jambs or locks.
const G = preload("res://scripts/horror/GothicMesh.gd")
var overrides: Dictionary[String,bool] = {}
var home: Node3D
var root := Node3D.new()
var cutlery := ShaderMaterial.new()
var metal: Dictionary[MeshInstance3D,Material]={}
var brass := ShaderMaterial.new()
var groups: Dictionary[String, Node3D] = {}
var gears: Array[Node3D] = []
var debris: Array[Node3D] = []
var roofs: Dictionary[Node3D, Vector3] = {}
var pieces: Dictionary[Node3D, Transform3D] = {}
var prints: Dictionary[Node3D, Transform3D] = {}
var tops: Array[MeshInstance3D] = []
var chandeliers: Array[MeshInstance3D] = []
var veil: Array[ShaderMaterial] = []
var revisit: int = 0
var room: int = 0
var seen: int = 0
var weight: float
var floor_skin := MeshInstance3D.new()
var parquet := ShaderMaterial.new()
var walls: Dictionary[MeshInstance3D, BoxMesh] = {}
var curved: Dictionary[MeshInstance3D, ArrayMesh] = {}
var swing: float
var clock: float
var low: bool
var room_fade: float
var returns: Array[Node3D]=[]

func _init(apartment: Node3D) -> void:
	home = apartment
	root.name = "DreamArchitecture"
	home.add_child(root)
	brass.shader = preload("res://shaders/clockwork.gdshader")
	brass.set_shader_parameter("age",preload("res://assets/textures/atelier/patina.png"))
	for key: String in ["vault","arches","machine","roots","library","china","stairs","door","steps","phantom","shadow","teacup","columns","ornaments"]:
		var container := Node3D.new()
		container.name = key
		root.add_child(container)
		container.hide()
		groups[key] = container
	for n: Node in home.get_children():
		if n.name.begins_with("Slab") and n.position.y>4.:
			roofs[n as Node3D] = n.position
		elif n.name.begins_with("Drape"):
			veil.append(n.material_override)
		elif n.name.begins_with("interior"):
			chandeliers.append(n)
		elif n.name.begins_with("FramedPainting"):
			var painting: Node3D = n.get_node("Detail1")
			prints[painting] = painting.transform
		elif n.name.begins_with("Partition") or n.name.begins_with("Lintel") or n.name.begins_with("Spandrel") and n.position.y>2.:
			var extension := MeshInstance3D.new()
			var box := BoxMesh.new()
			var dims: Vector3 = n.mesh.size if n is MeshInstance3D else n.size
			box.size = Vector3(dims.x,3.45,dims.z)
			extension.mesh = box
			extension.material_override = n.mesh.material if n is MeshInstance3D else n.material
			extension.rotation = n.rotation
			extension.position = Vector3(n.position.x,5.72,n.position.z)
			groups.vault.add_child(extension)
			tops.append(extension)
		elif n.name.begins_with("Rain"):
			pieces[n as Node3D] = n.transform
	cutlery.shader=preload("res://shaders/antique_brass.gdshader")
	cutlery.set_shader_parameter("brass",preload("res://assets/textures/atelier/brass.png"))
	for path: String in ["Supper10","Chamber10","Salon10","Washroom10","Domestic10"]:
		var batch: MeshInstance3D=home.get_node(path)
		metal[batch]=batch.material_override
	_build_surfaces()
	_build_clock()
	_build_vault()
	_build_roots()
	_build_objects()
	_build_portals()


func _build_surfaces() -> void:
	var runner := PlaneMesh.new()
	runner.size=Vector2(14.4,2.)
	runner.subdivide_width=120
	runner.subdivide_depth=18
	parquet.shader=preload("res://shaders/dream_parquet.gdshader")
	parquet.set_shader_parameter("oak",preload("res://assets/textures/atelier/oak.png"))
	floor_skin.mesh=runner
	floor_skin.material_override=parquet
	floor_skin.position.y=.003
	groups.vault.add_child(floor_skin)
	# Blend shapes bend solid wall panels only. Trim, openings and physics stay anchored.
	for path: String in ["Partition11","Partition41","Partition54","Partition68","Partition82"]:
		var wall: MeshInstance3D=home.get_node(path)
		var box:=wall.mesh as BoxMesh
		walls[wall]=box
		var grid:=box.duplicate() as BoxMesh
		grid.subdivide_width=22
		grid.subdivide_height=18
		var base:=grid.get_mesh_arrays()
		var target:Array=[]
		target.resize(Mesh.ARRAY_MAX)
		var points:PackedVector3Array=base[Mesh.ARRAY_VERTEX]
		for j: int in points.size():
			var v:=points[j]
			var curve:=cos(PI*v.x/box.size.x)*cos(PI*v.y/box.size.y)
			points[j].z+=curve*curve*(.105 if path in ["Partition11","Partition41","Partition54"] else -.105)
		target[Mesh.ARRAY_VERTEX]=points
		target[Mesh.ARRAY_NORMAL]=base[Mesh.ARRAY_NORMAL]
		target[Mesh.ARRAY_TANGENT]=base[Mesh.ARRAY_TANGENT]
		var shape:=ArrayMesh.new()
		shape.add_blend_shape("Inward")
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[target])
		shape.surface_set_material(0,box.material)
		curved[wall]=shape


func _build_clock() -> void:
	var dial := G.new()
	for r: float in [1.63,1.51,1.37,1.29,.955]:
		dial.ring(Vector3.ZERO,r,.022 if r<1.6 else .07,G.GOLD)
	for i: int in 60:
		var a := TAU*i/60.
		var p := Vector3(cos(a),sin(a),0.)
		dial.box(p*1.43,Vector3(.24 if i%5==0 else .084,.025,.057),G.LIGHT,a)
		if i%5==0:
			dial.ring(p*1.14,.135,.018,G.GOLD)
			dial.box(p*1.14,Vector3(.089,.089,.06),G.LIGHT,PI*.25)
	for i: int in 2:
		var hand := Vector3(-.65,.86,.03) if i==0 else Vector3(.82,.23,.04)
		dial.rod(Vector3.ZERO,hand,.06,.009,G.LIGHT)
	dial.finish(groups.machine,brass)
	groups.machine.position = Vector3(-3.06,3.87,-7.61)
	for spec: Vector4 in [Vector4(-1.78,-1.04,.15,.99),Vector4(1.64,-.95,.19,.84),Vector4(-.53,-.41,.24,.49),Vector4(.41,-.33,.27,.51),Vector4(1.68,.49,.11,.68),Vector4(-1.61,.51,.1,.65),Vector4(-3.67,-1.27,3.25,1.23),Vector4(4.14,-1.67,6.57,.86)]:
		var g := G.new()
		g.gear(36 if spec.w>.7 else 24)
		var gear := g.finish(groups.machine,brass)
		gear.position = Vector3(spec.x,spec.y,spec.z)
		gear.scale = Vector3.ONE*spec.w
		if spec.z>2. and spec.z<4.: gear.rotation.y=PI/2.
		gears.append(gear)


func _build_vault() -> void:
	var arch := G.new()
	for side: int in [-1,1]:
		for strand: int in 3:
			var prev := Vector3.ZERO
			for j: int in 41:
				var u := j/40.
				var phase := strand*TAU/3.+u*12.
				var p := Vector3(side*(1.02-.19*sin(PI*u))+.068*sin(phase),u*2.89,.068*cos(phase))
				if j: arch.rod(prev,p,.032,.032,G.GOLD if strand==0 else G.WOOD)
				prev=p
		for band: int in 3:
			var last := Vector3(side*1.02,2.83,0)
			for j: int in range(1,27):
				var u := j/26.
				var tip := Vector3(side*(1.-pow(u,1.86))*(1.02-.06*band),2.83+(1.83-.16*band)*u,0)
				arch.rod(last,tip,.044,.044,G.GOLD if band==1 else G.ROOT)
				last=tip
		arch.briar(Vector3(side*1.03,2.32,0),Vector3(-side*.69,1.49,0),side)
	arch.ring(Vector3(0,3.71,0),.24,.023,G.LIGHT)
	var first := arch.finish(groups.arches,brass)
	for i: int in 8:
		var rib := first if i==0 else first.duplicate() as MeshInstance3D
		if i: groups.arches.add_child(rib)
		rib.position.x = [-7.16,-5.36,-2.53,-.42,.46,2.32,5.29,6.93][i]
		rib.rotation.y = PI/2.
	# A receding arcade over the existing path; the lower twisted posts are
	# placed on solid piers only. Their bases stay outside the clear width.
	for x: float in [-7.18,-5.42,-2.48,-.44,.46,2.37,5.22,7.14]:
		var rib := first.duplicate() as MeshInstance3D
		groups.ornaments.add_child(rib)
		rib.position = Vector3(x,2.54,0.)
		rib.rotation.y=PI/2.
		rib.scale = Vector3(.84,.8,.84)
	var tracery := G.new()
	for i: int in [-1,1]:
		for j: int in 4:
			var p := Vector3(i*(1.62+.083*j),0.,0.)
			for k: int in range(1,49):
				var f := k/48.
				var a := f*10.+j*PI*.5
				var q := Vector3(i*(1.78+.15*cos(a)-.92*pow(f,5.)),f*5.72,.14*sin(a))
				tracery.rod(p,q,.061,.045,G.GOLD if j==1 else G.WOOD)
				p=q
		tracery.briar(Vector3(1.89*i,.27,.1),Vector3(-.18*i,4.14,.23),i,.113)
	for i: int in 2:
		var frame := tracery.finish(groups.columns,brass) if not i else groups.columns.get_child(0).duplicate() as MeshInstance3D
		if i: groups.columns.add_child(frame)
		var echo:=frame.duplicate() as MeshInstance3D
		groups.columns.add_child(echo)
		echo.hide()
		returns.append(echo)
		frame.position = Vector3(-3,0,-7.65) if not i else Vector3(3,0,-6.69)
	for door: String in ["Study","Salon","Bathroom","Pantry","Kitchen","Bedroom","FrontDoor","BackStairs"]:
		var jamb: Node3D = home.get_node(door+"Jambs")
		var spike := first.duplicate() as MeshInstance3D
		groups.columns.add_child(spike)
		spike.transform = jamb.transform.scaled_local(Vector3(.656,1.16,.92))


func _build_roots() -> void:
	var tree := G.new()
	for s: int in [-1,1]:
		for j: int in 7:
			var x := -3.+s*(2.02+j*.121)
			tree.briar(Vector3(x,.12,-7.38+j*.044),Vector3(-s*(1.25-j*.123),3.51+j*.38,.13),j*1.3,.065+j*.012)
			tree.briar(Vector3(-3.+s*4.05,1.42,-2.19-j*.57),Vector3(-s*2.51,3.13,.38),j,.102)
			tree.briar(Vector3(-6.5+2*j,2.87,1.02*s),Vector3(2.46,1.34,-.34*s),j,.072)
		for i: int in 4:
			tree.briar(Vector3(-3.36+s*.95,.21,-4.67),Vector3(-s*(.63+i*.23),.6,.04),i,.03)
		tree.briar(Vector3(-3.36+s*.88,.54,-4.68),Vector3(s*.21,1.13,-.51),s,.041)
		tree.briar(Vector3(6.55,.15,-4.5+s),Vector3(.35,1.87,-s*1.2),s,.07)
		tree.briar(Vector3(-10.44+s,.43,-1.8),Vector3(-s*.83,1.94,-.1),s,.053)
	tree.finish(groups.roots,brass)


func _build_objects() -> void:
	for i: int in 29:
		var leaf := G.new()
		if i<8:
			leaf.box(Vector3.ZERO,Vector3(.199,.28,.049),G.IVORY)
			for side: int in [-1,1]:
				leaf.box(Vector3(0,0,.028*side),Vector3(.216,.293,.012),G.WOOD)
				leaf.box(Vector3(0,0,.036*side),Vector3(.125,.12,.002),G.GOLD,PI/4.)
			leaf.box(Vector3(-.107,0,0),Vector3(.018,.293,.066),G.ROOT)
		elif i<21:
			leaf.box(Vector3.ZERO,Vector3(.141,.193,.003),G.IVORY)
			for j: int in 9:
				leaf.box(Vector3(0,.066-j*.014,.002),Vector3(.073+.041*sin(j),.003,.001),G.WOOD)
		else:
			leaf.face(Vector3(-.066,0,0),Vector3(.012,.11,-.027),Vector3(.084,-.048,0),Color(.62,.78,.85))
			leaf.rod(Vector3(-.066,0,0),Vector3(.012,.11,-.027),.006,.006,G.GOLD)
		debris.append(leaf.finish(groups.library if i<21 else groups.china,brass))
	var prints_mesh := G.new()
	for i: int in 13:
		var foot := Vector3(i*.49-3.4,.036,.095*(-1 if i%2 else 1))
		for j: int in 6:
			prints_mesh.box(foot+Vector3(j*.038,0.,.013*sin(j)),Vector3(.036,.002,.078+.023*cos(j)),G.ROOT)
	prints_mesh.finish(groups.steps,brass)
	var figure := G.new()
	figure.rod(Vector3(0,.3,0),Vector3(0,1.67,0),.31,.176,G.VOID,12)
	figure.rod(Vector3(0,1.59,0),Vector3(0,1.9,0),.129,.091,G.VOID,12)
	for s: int in [-1,1]:
		figure.rod(Vector3(.09*s,1.55,0),Vector3(.26*s,1.39,0),.108,.074,G.VOID)
		figure.rod(Vector3(.26*s,1.39,0),Vector3(.35*s,.84,0),.074,.047,G.VOID)
	figure.finish(groups.phantom,brass).position=Vector3(-4.53,.72,-8.16)
	var shade := MeshInstance3D.new()
	var pool := PlaneMesh.new()
	pool.size=Vector2(1.27,1.52)
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://shaders/afterimage.gdshader")
	shade.mesh=pool
	shade.material_override=shadow
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	groups.shadow.add_child(shade)
	shade.position=Vector3(-4.19,.039,-3.18)
	var tea := G.new()
	for i: int in 28:
		var a := TAU*i/28.
		var b := TAU*(i+1)/28.
		tea.face(Vector3.ZERO,Vector3(.053*cos(a),0,.053*sin(a)),Vector3(.053*cos(b),0,.053*sin(b)),G.VOID)
	tea.finish(groups.teacup,brass).position=Vector3(-5.857,.669,-4.824)


func _build_portals() -> void:
	var portal := G.new()
	portal.box(Vector3.ZERO,Vector3(1.73,3.2,.04),G.VOID)
	for i: int in 22:
		var f := pow(.89,i)
		portal.box(Vector3(0,1.33*f-1.25,.027+.13*f),Vector3(1.56*f,.088*f,.062*f),G.WOOD)
		portal.box(Vector3(0,1.33*f-1.2,.03+.13*f),Vector3(1.52*f,.009*f,.066*f),G.LIGHT)
		for s: int in [-1,1]:
			portal.box(Vector3(s*.79*f,2.*f-1.25,.027+.13*f),Vector3(.024*f,1.37*f,.027*f),G.GOLD)
	for s: int in [-1,1]:
		portal.briar(Vector3(.85*s,-1.6,0),Vector3(-.14*s,3.4,.06),s)
	var stairs := portal.finish(groups.stairs,brass)
	stairs.position=Vector3(7.23,1.64,0)
	stairs.rotation.y=-PI/2.
	var door := G.new()
	door.box(Vector3.ZERO,Vector3(1.027,2.43,.041),G.WOOD)
	for s: int in [-1,1]:
		door.box(Vector3(.55*s,0,0),Vector3(.091,2.58,.107),G.ROOT)
		door.box(Vector3(0,s*.62,.041),Vector3(.812,1.01,.048),G.ROOT)
		door.ring(Vector3(0,s*.62,.076),.331,.019,G.GOLD)
		door.briar(Vector3(s*.47,-1.22,.08),Vector3(0,2.4,0),s)
	door.box(Vector3(.37,-.1,.094),Vector3(.086,.156,.107),G.LIGHT)
	var illusion := door.finish(groups.door,brass)
	illusion.position=Vector3(-5.91,1.23,1.041)
	illusion.rotation.y=PI

func apply(amount: float, reduced: bool) -> void:
	cutlery.set_shader_parameter("patina",amount)
	for batch: MeshInstance3D in metal:
		batch.material_override=cutlery if amount>.001 or (batch.name==&"Supper10" and overrides.has("spoon")) else metal[batch]
	parquet.set_shader_parameter("amount",amount)
	for wall: MeshInstance3D in walls:
		if amount>.001:
			if wall.mesh!=curved[wall]: wall.mesh=curved[wall]
			wall.set_blend_shape_value(0,amount)
		elif wall.mesh!=walls[wall]:
			wall.mesh=walls[wall]
	weight = amount
	low = reduced
	brass.set_shader_parameter("tarnish",weight)
	for key: String in ["vault","arches","machine","roots","library","china","columns","ornaments"]:
		var part: Node3D = groups[key]
		if overrides.has(key): continue
		part.visible = amount>.001
		if key=="vault": continue
		if key=="machine": part.position.y=3.87
		if key in ["machine","roots"]:
			part.scale=Vector3.ONE*maxf(.001,amount) if key=="machine" else Vector3(1,maxf(.001,amount),1)
		elif key in ["arches","columns","ornaments"]:
			part.position.y=(1.-amount)*4.1
		else:
			part.position.y=(1.-amount)*4.3
	for roof: Node3D in roofs:
		roof.position = roofs[roof]+Vector3.UP*3.4*amount
	for top: MeshInstance3D in tops:
		top.scale.y=maxf(.001,amount)
		top.position.y=3.99+1.72*amount
	for pane: Node3D in pieces:
		pane.transform=pieces[pane].scaled_local(Vector3(1.,1.+amount*.19,1.))
	for painting: Node3D in prints:
		painting.transform=prints[painting].scaled_local(Vector3(1.+.59*amount,1.+.73*amount,1.))
		painting.position.z+=.135*amount
	for mat: ShaderMaterial in veil:
		mat.set_shader_parameter("breath",0. if low else amount)
	if amount==0.:
		groups.ornaments.rotation.x=0.
		for echo: Node3D in returns: echo.hide()
		revisit=0
		seen=0
		room_fade=0.
		room=0

	pose_lights()


func pose_lights() -> void:
	var angle: float = .205*weight + (.034 if low else .184)*swing*sin(clock*1.79)
	for part: MeshInstance3D in chandeliers:
		# Mesh batches contain both fixtures. Rotate around their common suspension line.
		var pivot := Vector3(0,3.94,-3.81)
		var basis := Basis(Vector3.RIGHT,angle)
		part.transform=Transform3D(basis,pivot-basis*pivot)


func tick(delta: float,eye: Vector3) -> void:
	clock+=delta*(.16 if low else 1.)
	if swing>0.:pose_lights()
	if weight<=.001:
		if not overrides.is_empty(): animate_objects()
		return
	var zone: int = (1 if eye.x<0. else 2) if eye.z< -1.55 else (4 if eye.z>1.55 else 0)
	if zone!=room:
		if zone and (seen&zone): revisit=zone
		seen |= zone
		room=zone
	room_fade=move_toward(room_fade,1. if revisit==room and room!=0 else 0.,delta*.35)
	groups.ornaments.rotation.x=room_fade*.14
	for i: int in returns.size():
		var echo:=returns[i]
		echo.visible=room_fade>.01 and revisit==i+1
		echo.position=Vector3(-3. if i==0 else 3.,(1.-room_fade)*5.,-5.88)
		echo.scale=Vector3(1.52,1.16,1.)
		echo.rotation.z=.13*room_fade
	animate_objects()


func animate_objects() -> void:
	for i: int in gears.size():
		gears[i].rotation.z=clock*(1.7 if overrides.has("machine") else 1.)*(.151 if i%2 else -.113)/gears[i].scale.x
	for i: int in debris.size():
		var p: Node3D = debris[i]
		var a := i*2.39996+clock*(.17 if i<8 else -.26)
		var center := Vector3(-3.34,1.86,-5.11) if i<21 else Vector3(-2.17,1.56,2.93)
		var r := 1.23+.54*sin(i*8.) if i<21 else .39
		if overrides.has("library" if i<21 else "china"): r*=1.14
		p.position=center+Vector3(cos(a)*r,(.72 if i<21 else .32)*sin(i*17.+clock*.39),sin(a)*r)
		p.rotation=Vector3(a*.32,a+PI*.5,sin(a)*.74)
		p.scale=Vector3.ONE*(1.+room_fade*.48)
