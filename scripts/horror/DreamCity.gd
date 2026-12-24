class_name DreamCity
extends RefCounted
var home: Node3D
var moon := MeshInstance3D.new()
var distant: Dictionary[MeshInstance3D,bool]={}
var fragments: Array[MeshInstance3D] = []
var originals: Dictionary[MeshInstance3D,Transform3D] = {}
var cathedral: Dictionary[MeshInstance3D,bool] = {}
var panes: Array[ShaderMaterial]
var phase: float
var strength: float
var time: float
var reverse: bool
var freeze: bool
var reduced: bool
var lit: Array[MeshInstance3D] = []
var lights: Dictionary[MeshInstance3D,Material] = {}
var blackout: bool
var pattern: bool
const DARK := preload("res://scenes/apartment/materials/16_171921.tres")
const LIT := preload("res://scenes/apartment/materials/25_ffbd65.tres")

func _init(owner: Node3D,glasses: Array[ShaderMaterial]) -> void:
	home=owner
	panes=glasses
	var exterior: Node3D=home.get_node("Exterior")
	for n: Node in exterior.get_children():
		if not n is MeshInstance3D: continue
		var mesh := n as MeshInstance3D
		var p := mesh.position
		if mesh.name.begins_with("cupola") or p.z<=-26.4:
			cathedral[mesh]=true
		elif absf(p.z)<8. or p.y< -7.9 and p.z<0.:continue
		originals[mesh]=mesh.transform
		if absf(p.x)>13. and p.z< -12. and not cathedral.has(mesh): distant[mesh]=mesh.visible
		if mesh.mesh is BoxMesh and mesh.mesh.size.x>.7 and mesh.mesh.size.y>1.2 and mesh.mesh.size.z<.09:
			lit.append(mesh)
	var quad := QuadMesh.new()
	quad.size=Vector2(15.,15.)
	moon.mesh=quad
	moon.position=Vector3(-13,18,-20)
	moon.layers=2
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/eclipse.gdshader")
	mat.set_shader_parameter("mask",preload("res://assets/textures/atelier/patina.png"))
	moon.material_override=mat
	moon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.hide()
	exterior.add_child(moon)
	var stone:=GothicMesh.new()
	stone.box(Vector3.ZERO,Vector3(.94,.38,.49),Color(.095,.079,.107))
	stone.box(Vector3(0,.22,0),Vector3(1.16,.094,.68),Color(.135,.109,.087))
	for k: int in 5:
		stone.box(Vector3(k*.19-.38,-.21,.21),Vector3(.086,.17,.138),Color(.083,.076,.068))
	var first:=stone.finish(exterior,StandardMaterial3D.new())
	var basalt:=first.material_override as StandardMaterial3D
	basalt.vertex_color_use_as_albedo=true
	for i: int in 32:
		var part:=first if i==0 else first.duplicate() as MeshInstance3D
		part.layers=2
		part.hide()
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i: exterior.add_child(part)
		fragments.append(part)


func apply(amount: float,env: Environment,original: Environment,low: bool) -> void:
	var relight:= (amount>=.45)!=(strength>=.45)
	reduced=low
	strength=amount
	for piece: MeshInstance3D in distant:
		piece.visible=distant[piece] and amount<.94
	var high:=smoothstep(.52,1.,amount)
	var reach:=smoothstep(.34,1.,amount)
	env.background_color=original.background_color.lerp(Color("641b39"),high).lerp(Color("10091b"),high*.76)
	moon.visible=high>.01
	moon.scale=Vector3.ONE*maxf(.001,high)
	for n: MeshInstance3D in originals:
		var base: Transform3D=originals[n]
		var p:=base.origin
		if amount==0.:
			n.transform=base
		elif cathedral.has(n):
			var pivot:=Vector3(-3,1,-32)
			n.transform=base.scaled_local(Vector3.ONE*(1.+high*.92))
			n.position=pivot+(p-pivot)*(1.+high*.92)+Vector3.BACK*reach*6.2
		elif p.z>0.:
			var extend:=Vector3(1.,1.+high*2.45,1.)
			n.transform=base.scaled(extend)
		else:
			var anchor:=Vector3(round((p.x+3.)/6.)*6.-3.,-7.8,p.z)
			var lean:=reach*.123*sin(anchor.x*.74)
			var bend:=Basis(Vector3.BACK,lean)*Basis(Vector3.UP,high*.19*cos(anchor.x+p.y*.14))
			var height:=1.+high*(.7+.39*sin(anchor.x)) if absf(anchor.x+3.)>3. else 1.
			var warp:=bend.scaled(Vector3(1.,height,1.))
			n.transform=Transform3D(warp*base.basis,anchor+warp*(p-anchor))
	for n: MeshInstance3D in fragments:
		n.visible=high>.01
	if relight: update_lights()


func update_lights() -> void:
	for n: MeshInstance3D in lights:
		n.material_override=lights[n]
		n.remove_meta("claimed")
	lights.clear()
	for n: MeshInstance3D in lit:
		var p: Vector3 = originals[n].origin
		if not blackout and not pattern and strength<.45:continue
		if blackout or pattern or absf(p.x)<8.:
			lights[n]=n.material_override
			n.set_meta("claimed",true)
			n.material_override=LIT if not blackout and (roundi(p.x*.5)+roundi(p.y*.51))%3==0 else DARK


func tick(delta: float) -> void:
	time+=delta
	if not freeze and not (not reverse and strength>.92 and fmod(time,22.)>17.):
		phase+=delta*(-1. if reverse or (strength>.68 and fmod(time,19.)>13.) else 1.)
	for mat: ShaderMaterial in panes:
		mat.set_shader_parameter("dream_time",phase)
		mat.set_shader_parameter("altered",reverse or freeze or strength>.68)
	if not moon.visible:return
	for i: int in fragments.size():
		var part:=fragments[i]
		var a:=i*1.773+time*(.018 if reduced else .13)
		part.position=Vector3(-3.+sin(i*12.56+i)*11.,4.+sin(a)*5.,-14.-i%7)
		part.rotation=Vector3(a,a*.33,a*.45)
		part.scale=Vector3(.79,.86+.08*(i%6),.73)*smoothstep(.52,1.,strength)
