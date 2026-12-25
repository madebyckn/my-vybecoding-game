class_name DreamCity
extends RefCounted
var home: Node3D
var moon := MeshInstance3D.new()
var courtyard: Dictionary[MeshInstance3D,bool]={}
var skyline: Dictionary[MeshInstance3D,float]={}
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
		# Filigree batches have world-space vertices and zero node origins.
		# Classify them by the same material groups as asset_generation/city.py.
		if mesh.name.begins_with("cupola") or mesh.name in [&"Street10",&"Street14",&"Street21",&"Street27"] or p.z<=-26.4:
			cathedral[mesh]=true
		elif p.z>=5.8 or mesh.name==&"Petersburg20":
			courtyard[mesh]=true
		elif p.z<=-22. and p.z>=-25.1:
			skyline[mesh]=roundf((p.x+4.35)/8.7)*8.7-4.35
		elif not mesh.name.begins_with("Street") and (p.z> -16. or p.y< -7.91):
			continue
		originals[mesh]=mesh.transform
		if mesh.mesh is BoxMesh and mesh.mesh.size.x>.7 and mesh.mesh.size.y>1.2 and mesh.mesh.size.z<.09:
			lit.append(mesh)
	var quad := QuadMesh.new()
	quad.size=Vector2(13.,13.)
	moon.mesh=quad
	moon.position=Vector3(-11.6,16.5,-33)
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
	for i: int in 14:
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
	var high:=smoothstep(.52,1.,amount)
	var reach:=smoothstep(.34,1.,amount)
	env.background_color=original.background_color.lerp(Color("641b39"),high).lerp(Color("10091b"),high*.76)
	var eclipse:=smoothstep(.75,1.,amount)
	moon.visible=eclipse>.01
	moon.scale=Vector3.ONE*maxf(.001,eclipse)
	# Shared transforms keep portico, cupola, rails, glazing and lintels together.
	var dome:=_around(Vector3(-3.,1.,-32.),Basis.from_scale(Vector3.ONE*(1.+high*.39)))
	dome.origin+=Vector3(0.,-high*.72,reach*1.35)
	var court:=_around(Vector3(0,1.6,0),Basis.from_scale(Vector3(1.,1.+high*1.42,1.)))
	var street_basis:=Basis(Vector3.BACK,.048*reach).scaled(Vector3(1.,1.+high*.19,1.))
	var street:=_around(Vector3(-3.,-3.,-19.),street_basis)
	var blocks: Dictionary[float,Transform3D]={}
	for n: MeshInstance3D in originals:
		var base:=originals[n]
		if amount==0.:
			n.transform=base
		elif cathedral.has(n):
			n.transform=dome*base
		elif courtyard.has(n):
			n.transform=court*base
		elif skyline.has(n):
			var x:=skyline[n]
			if not blocks.has(x):
				var lean:=Basis(Vector3.BACK,.129*reach*sin(x*.62))*Basis(Vector3.UP,high*.109*cos(x))
				var stretch:=1.+high*(.62+.34*cos(x))
				blocks[x]=_around(Vector3(x,-3.,-25.),lean.scaled(Vector3(1.,stretch,1.)))
			n.transform=blocks[x]*base
		else:
			n.transform=street*base
	for n: MeshInstance3D in fragments:
		n.visible=high>.01
	if relight: update_lights()


func _around(pivot: Vector3,basis: Basis) -> Transform3D:
	return Transform3D(basis,pivot-basis*pivot)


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
	if strength<=.52:return
	for i: int in fragments.size():
		var part:=fragments[i]
		var a:=i*1.773+time*(.011 if reduced else .072)
		part.position=Vector3(-3.+(-1. if i%2 else 1.)*(4.7+absf(sin(i))*6.),6.+sin(a)*2.7,-15.-i%3)
		part.rotation=Vector3(a,a*.33,a*.45)
		part.scale=Vector3(.64,.71+.08*(i%6),.58)*maxf(.001,smoothstep(.52,1.,strength))
