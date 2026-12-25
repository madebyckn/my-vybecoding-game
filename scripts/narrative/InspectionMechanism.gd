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
	build(data,true)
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
	return joints.has(key) and moving==""

func pose(value:float,key:String)->void:
	amounts[key]=value

func _assemble()->void:
	pass
