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
var ceiling_batch: MeshInstance3D
var original_batch: Mesh
var raised_batch:=ArrayMesh.new()
const BASE_HEIGHT := 4.0
const MAX_RISE := 3.4
const CEILING_HEIGHTS: Array[float] = [4.0, 4.2, 4.6, 5.2, 6.2, 7.4]
var automatic_rise: float = 0.
var _ceiling_motion: Tween
var ceiling_override: float = -1.
var rise: float = 0.
var rose := MeshInstance3D.new()
var fixture: MeshInstance3D
var complete_fixture: Mesh
var hanging := ArrayMesh.new()
var suspension: MeshInstance3D
var tracery_mat := ShaderMaterial.new()
var expansion: float
var eye_position: Vector3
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
var gear_phase: float
var preview_on_wall: bool
var low: bool
var room_fade: float
var returns: Array[Node3D]=[]

func _init(apartment: Node3D) -> void:
	home = apartment
	root.name = "DreamArchitecture"
	home.add_child(root)
	brass.shader = preload("res://shaders/clockwork.gdshader")
	brass.set_shader_parameter("age",preload("res://assets/textures/atelier/patina.png"))
	tracery_mat=brass.duplicate() as ShaderMaterial
	for key: String in ["vault","arches","machine","roots","library","china","stairs","door","steps","phantom","shadow","teacup","columns"]:
		var container := Node3D.new()
		container.name = key
		root.add_child(container)
		container.hide()
		groups[key] = container
	for n: Node in home.get_children():
		if n is MeshInstance3D and ((n.name.begins_with("Trim") and n.position.y>3.8)
				or (n.name.begins_with("Turned") and n.position.y>3.85)
				or (n.name.begins_with("Detail") and is_equal_approx(n.position.y,3.973))):
			roofs[n as Node3D] = n.position
		elif n.name.begins_with("Slab") and n.position.y>4.:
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
			box.size = Vector3(dims.x,1.,dims.z)
			extension.mesh = box
			extension.material_override = n.mesh.material if n is MeshInstance3D else n.material
			extension.rotation = n.rotation
			extension.position = Vector3(n.position.x,4.,n.position.z)
			groups.vault.add_child(extension)
			tops.append(extension)
	cutlery.shader=preload("res://shaders/antique_brass.gdshader")
	cutlery.set_shader_parameter("brass",preload("res://assets/textures/atelier/brass.png"))
	for path: String in ["Supper10","Chamber10","Salon10","Washroom10","Domestic10"]:
		var batch: MeshInstance3D=home.get_node(path)
		metal[batch]=batch.material_override
	_build_ceiling_trim()
	_build_surfaces()
	_build_clock()
	_build_vault()
	_build_roots()
	_build_objects()
	_build_portals()


func _split_roses() -> void:
	# The two rosettes and hanging lamp parts share one OBJ. Split the index
	# buffer once so the rosettes translate without inheriting the swing.
	fixture=home.get_node("interior14")
	complete_fixture=fixture.mesh
	var arrays:=complete_fixture.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		indices=PackedInt32Array(range(vertices.size()))
	var top:=PackedInt32Array()
	var bottom:=PackedInt32Array()
	for i: int in range(0,indices.size(),3):
		var triangle:=indices.slice(i,i+3)
		if vertices[indices[i]].y>3.8:
			top.append_array(triangle)
		else:
			bottom.append_array(triangle)
	var ornament:=ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX]=top
	ornament.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	arrays[Mesh.ARRAY_INDEX]=bottom
	hanging.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	rose.mesh=ornament
	rose.material_override=fixture.material_override
	rose.cast_shadow=fixture.cast_shadow
	groups.vault.add_child(rose)


func _build_ceiling_trim() -> void:
	_split_roses()
	# Salon14 also contains low tabletop brass. Only the high islands belong to the ceiling.
	ceiling_batch=home.get_node("Salon14")
	original_batch=ceiling_batch.mesh
	var base:=original_batch.surface_get_arrays(0)
	var points: PackedVector3Array=base[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		if points[i].y>3.9: points[i].y+=MAX_RISE
	var lifted: Array=[]
	lifted.resize(Mesh.ARRAY_MAX)
	lifted[Mesh.ARRAY_VERTEX]=points
	lifted[Mesh.ARRAY_NORMAL]=base[Mesh.ARRAY_NORMAL]
	lifted[Mesh.ARRAY_TANGENT]=base[Mesh.ARRAY_TANGENT]
	raised_batch.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	raised_batch.add_blend_shape("Ceiling")
	raised_batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[lifted])
	raised_batch.custom_aabb=original_batch.get_aabb().expand(Vector3(0,7.4,0))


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
			var curve:=cos(PI*v.x/box.size.x)*sin(PI*clampf((v.y-.74)/1.02,0.,1.))
			points[j].z+=curve*curve*(.086 if path in ["Partition11","Partition41","Partition54"] else -.086)
		target[Mesh.ARRAY_VERTEX]=points
		target[Mesh.ARRAY_NORMAL]=base[Mesh.ARRAY_NORMAL]
		target[Mesh.ARRAY_TANGENT]=base[Mesh.ARRAY_TANGENT]
		var shape:=ArrayMesh.new()
		shape.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
		shape.add_blend_shape("Inward")
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[target])
		shape.surface_set_material(0,box.material)
		curved[wall]=shape


func _build_clock() -> void:
	# Local origin is the hub. The entire escapement grows from the lintel.
	var dial:=G.new()
	for r: float in [1.18,1.08,.89,.84]:
		dial.ring(Vector3.ZERO,r,.042 if r>1.1 else .019,G.GOLD)
	for i: int in 60:
		var a:=TAU*i/60.
		var p:=Vector3(cos(a),sin(a),0.)
		dial.box(p*.98,Vector3(.18 if i%5==0 else .061,.022,.042),G.LIGHT,a)
		if i%5==0:
			dial.rod(p*.21,p*.89,.027,.016,G.WOOD)
			dial.ring(p*.71,.106,.014,G.GOLD)
	for side: int in [-1,1]:
		var foot:=Vector3(side*2.48,-1.18,-.12)
		var joint:=Vector3(side*1.58,.06,-.12)
		dial.rod(foot,joint,.097,.056,G.ROOT)
		dial.rod(joint,Vector3(0,0,-.12),.061,.093,G.GOLD)
		dial.rod(joint,Vector3(side*.74,.89,-.12),.06,.04,G.WOOD)
		dial.box(foot,Vector3(.25,.18,.46),G.GOLD)
		dial.briar(foot,Vector3(-side*.67,1.94,0.),side)
	for hand: Vector3 in [Vector3(-.47,.69,.34),Vector3(.64,.18,.34)]:
		dial.rod(Vector3(0,0,.34),hand,.051,.008,G.LIGHT)
	for spec: Vector4 in [Vector4(0,0,.16,.56),Vector4(-1.58,.06,.14,.67),Vector4(1.58,.06,.14,.67),Vector4(-2.19,-.66,.14,.31),Vector4(2.19,-.66,.14,.31)]:
		var hub:=Vector3(spec.x,spec.y,spec.z)
		dial.rod(hub-Vector3.BACK*.52,hub+Vector3.BACK*.15,.083,.083,G.ROOT,14)
		dial.ring(hub+Vector3.BACK*.084,spec.w*.164,.031,G.LIGHT)
		dial.rod(hub+Vector3.BACK*.095,hub+Vector3.BACK*.154,.068,.015,G.GOLD,12)
		var g:=G.new()
		g.gear(32 if spec.w>.5 else 16)
		var gear:=g.finish(groups.machine,brass)
		gear.position=hub
		gear.scale=Vector3.ONE*spec.w
		gears.append(gear)
	dial.finish(groups.machine,brass)
	# Extend the suspension of each ceiling rose instead of moving the fixture.
	var rods:=G.new()
	for anchor: Vector3 in [Vector3(-3,0,-3.65),Vector3(3,0,-4),Vector3.ZERO,Vector3(4.72,0,3.15)]:
		rods.rod(anchor,anchor+Vector3.UP,.038,.054,G.GOLD,10)
		for k: int in 6:
			var p:=anchor+Vector3.UP*k/6.
			rods.rod(p,p+Vector3.UP*.026,.091,.048,G.WOOD,10)
	suspension=rods.finish(groups.vault,brass)
	suspension.position.y=3.98


func seat_clock() -> void:
	var clock_group:=groups.machine
	if overrides.has("machine") and preview_on_wall:
		# A manual preview at normal ceiling height sits on the solid study wall.
		clock_group.position=Vector3(-.23,2.69,-5.93)
		clock_group.rotation.y=-PI*.5
		clock_group.scale=Vector3.ONE*.44
	else:
		var size:=maxf(.001,minf(weight*1.21,(rise+.13)/2.5))
		# Keep the back of the mounting plate flush even as the assembly grows.
		clock_group.position=Vector3(-3.,3.84+1.25*size,-8.25+.34*size)
		clock_group.rotation.y=0.
		clock_group.scale=Vector3.ONE*size

func _build_vault() -> void:
	var arch := G.new()
	for side: int in [-1,1]:
		for strand: int in 3:
			var prev := Vector3.ZERO
			for j: int in 41:
				var u := j/40.
				var phase := strand*TAU/3.+u*12.
				var p := Vector3(side*(1.05-.092*sin(PI*u))+.068*sin(phase),u*2.89,.068*cos(phase))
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
	var first := arch.finish(groups.arches,tracery_mat)
	for i: int in 8:
		var rib := first if i==0 else first.duplicate() as MeshInstance3D
		if i: groups.arches.add_child(rib)
		rib.position.x = [-7.16,-5.36,-2.53,-.42,.46,2.32,5.29,6.93][i]
		rib.rotation.y = PI/2.
	# The crown terminates on the two piers, leaving the walking lane clear.
	var tracery := G.new()
	for i: int in [-1,1]:
		for j: int in 4:
			var p := Vector3(i*(1.88+.048*j),0.,0.)
			for k: int in range(1,49):
				var f := k/48.
				var a := f*10.+j*PI*.5
				var q := Vector3(i*(1.95+.104*cos(a)-.59*pow(f,5.)),f*5.72,.14*sin(a))
				tracery.rod(p,q,.061,.045,G.GOLD if j==1 else G.WOOD)
				p=q
		tracery.briar(Vector3(2.04*i,.04,.1),Vector3(-.18*i,4.14,.23),i,.113)
	for i: int in 2:
		var frame := tracery.finish(groups.columns,tracery_mat) if not i else groups.columns.get_child(0).duplicate() as MeshInstance3D
		if i: groups.columns.add_child(frame)
		var echo:=frame.duplicate() as MeshInstance3D
		groups.columns.add_child(echo)
		echo.hide()
		returns.append(echo)
		frame.position = Vector3(-3,0,-7.88) if not i else Vector3(3,0,-6.84)
	for door: String in ["Study","Salon","Bathroom","Pantry","Kitchen","Bedroom","FrontDoor","BackStairs"]:
		var jamb: Node3D = home.get_node(door+"Jambs")
		var spike := first.duplicate() as MeshInstance3D
		groups.columns.add_child(spike)
		spike.transform = jamb.transform.scaled_local(Vector3(.725,1.09,.84))
		spike.position+=jamb.basis.z*(.142 if door in ["Study","Salon","Bedroom"] else -.142)


func _build_roots() -> void:
	var tree := G.new()
	for s: int in [-1,1]:
		for j: int in 4:
			var x: float=-3.+s*(2.03+j*.089)
			tree.briar(Vector3(x,0,-7.77+j*.093),Vector3(s*(.19+j*.092),4.41+j*.35,.17),j*1.3,.067+j*.009)
			tree.briar(Vector3(-6.99,0.,-2.74-j*.95),Vector3(.33,3.72+j*.29,.39*s),j,.081)
			tree.briar(Vector3(-6.51+3.36*j,3.77,1.02*s),Vector3(2.96,1.41,-.25*s),j,.07)
		for i: int in 4:
			tree.briar(Vector3(-3.36+s*.95,.01,-4.67),Vector3(-s*(.63+i*.23),.6,.04),i,.03)
		tree.briar(Vector3(-3.36+s*.88,.54,-4.68),Vector3(s*.21,1.13,-.51),s,.041)
		tree.briar(Vector3(6.55,.01,-4.5+s),Vector3(.35,1.87,-s*1.2),s,.07)
		tree.briar(Vector3(-10.44+s,.01,-2.09),Vector3(-s*.83,1.94,-.1),s,.053)
	tree.finish(groups.roots,tracery_mat)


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
	tracery_mat.set_shader_parameter("tarnish",amount)
	tracery_mat.set_shader_parameter("growth",clampf(amount/.78,0.,1.))
	for key: String in ["arches","machine","roots","library","china","columns"]:
		groups[key].visible=amount>.001 or overrides.has(key)
	(groups.roots.get_child(0) as MeshInstance3D).material_override=brass if overrides.has("roots") else tracery_mat
	pose_ceiling()
	pose_paintings()
	for mat: ShaderMaterial in veil:
		mat.set_shader_parameter("breath",0. if low else amount)
	if amount==0.:
		for echo: Node3D in returns: echo.hide()
		revisit=0
		seen=0
		room_fade=0.
		room=0
	pose_lights()


# The ceiling has its own track. Refreshing materials or changing the
# strength of the nightmare must never change its destination.
func follow_stage(stage: int, seconds: float) -> void:
	if _ceiling_motion: _ceiling_motion.kill()
	var target:=CEILING_HEIGHTS[stage]-BASE_HEIGHT
	if seconds<=0. or ceiling_override>=0. or is_equal_approx(automatic_rise,target):
		_set_rise(target)
		return
	_ceiling_motion=home.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ceiling_motion.tween_method(_set_rise,automatic_rise,target,seconds)


func _set_rise(value: float) -> void:
	automatic_rise=value
	pose_ceiling()


func pose_ceiling() -> void:
	rise=automatic_rise if ceiling_override<0. else clampf(ceiling_override,0.,MAX_RISE)
	var raised:=rise>.0001
	groups.vault.visible=raised or weight>.001
	floor_skin.visible=weight>.001
	suspension.visible=raised
	suspension.scale.y=.024+rise
	rose.visible=raised
	rose.position.y=rise
	if raised:
		if fixture.mesh!=hanging: fixture.mesh=hanging
		if ceiling_batch.mesh!=raised_batch: ceiling_batch.mesh=raised_batch
		ceiling_batch.set_blend_shape_value(0,rise/MAX_RISE)
	else:
		if fixture.mesh!=complete_fixture: fixture.mesh=complete_fixture
		if ceiling_batch.mesh!=original_batch: ceiling_batch.mesh=original_batch
	seat_clock()
	for roof: Node3D in roofs:
		roof.position=roofs[roof]+Vector3.UP*rise
	for top: MeshInstance3D in tops:
		# The lower edge meets the existing wall at exactly 4 m.
		top.visible=raised
		top.scale.y=maxf(.001,rise)
		top.position.y=4.+rise*.5
	groups.arches.scale.y=(3.94+rise)/4.68
	groups.columns.scale.y=(3.95+rise)/5.76


func pose_paintings() -> void:
	for picture: Node3D in prints:
		var enlarge:=expansion if picture.get_parent().name==&"FramedPainting860" else 0.
		var factor:=1.+.76*enlarge
		picture.transform=prints[picture].scaled_local(Vector3(factor,factor,1.))
		picture.position.z+=.112*smoothstep(0.,.12,enlarge)


func pose_lights() -> void:
	var angle: float = .084*weight + (.018 if low else .115)*swing*sin(clock*1.79)
	for part: MeshInstance3D in chandeliers:
		# Mesh batches contain both fixtures. Rotate around their common suspension line.
		var pivot := Vector3(0,3.36,-3.825)
		var basis := Basis(Vector3.RIGHT,angle)
		part.transform=Transform3D(basis,pivot-basis*pivot)


func tick(delta: float,eye: Vector3) -> void:
	eye_position=eye
	var step:=delta*(.16 if low else 1.)
	clock+=step
	# Integrate speed changes. Multiplying total elapsed time jumps the teeth on replay.
	gear_phase+=step*(1.7 if overrides.has("machine") else 1.)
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
	for i: int in returns.size():
		var echo:=returns[i]
		echo.visible=room_fade>.01 and revisit==i+1
		echo.position=Vector3(-3. if i==0 else 3.,0.,-6.34)
		echo.scale=Vector3(1.37,maxf(.001,room_fade),1.)
		echo.rotation.z=0.
	animate_objects()


func animate_objects() -> void:
	for i: int in gears.size():
		gears[i].rotation.z=gear_phase*(.151 if i in [1,2] else -.151)/gears[i].scale.x
	for i: int in debris.size():
		var p: Node3D = debris[i]
		var book:=i<21
		var a:=i*2.39996+clock*(.135 if i<8 else (-.17 if book else .29))
		var center:=Vector3(-3.34,2.06,-5.43) if book else Vector3(-2.32,1.53,2.93)
		var radius:=1.04+.25*sin(i*8.) if book else .21
		var drift:=.34 if book else .19
		var key: String="library" if book else "china"
		var gain:=1. if overrides.has(key) else smoothstep(.19+.046*(i%7),.68+.012*(i%7),weight)
		p.position=center+Vector3(cos(a)*radius,drift*sin(i*17.+clock*.39),sin(a)*radius*.79)
		p.rotation=Vector3(.29*sin(a),a+PI*.5,sin(a)*.57)
		var clearance:=smoothstep(.34,.87,eye_position.distance_to(p.position))
		var size:=gain*clearance*(1.+room_fade*.19)
		p.visible=size>.006
		p.scale=Vector3.ONE*maxf(.001,size)
