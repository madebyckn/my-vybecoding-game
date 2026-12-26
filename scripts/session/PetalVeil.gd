extends Node3D
## Material overrides are owned by the transition and restored by identity.
var originals: Dictionary = {}
var coats: Array[ShaderMaterial] = []
var petals: Array[MultiMeshInstance3D] = []
var actor: Node3D
var progress := 0.

func prepare(target: Node3D) -> void:
	actor=target
	position=actor.position
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or part.name not in ["ElenaPortrait","Train","Atelier","Coiffure","BrowAndLashes","VioletBrooch","GlovesOff","IrisAndDrops"]: continue
		originals[part]=[]
		for i in part.mesh.get_surface_count():
			originals[part].append(part.get_surface_override_material(i))
			var active:=part.get_active_material(i)
			var mat:=part.mesh.surface_get_material(i) as BaseMaterial3D
			if active is BaseMaterial3D: mat=active
			if not mat: continue
			var effect:=ShaderMaterial.new()
			effect.shader=preload("res://shaders/elena_petals.gdshader")
			effect.set_shader_parameter("centre",actor.global_position)
			effect.set_shader_parameter("brooch",part.name=="VioletBrooch")
			effect.set_shader_parameter("pigment",active.resource_name in ["Skin","Dress","Hair","Eye"])
			effect.set_shader_parameter("factor",mat.albedo_color)
			effect.set_shader_parameter("rough",mat.roughness)
			effect.set_shader_parameter("metallic",mat.metallic)
			if mat.albedo_texture: effect.set_shader_parameter("base_map",mat.albedo_texture)
			if mat.normal_texture:
				effect.set_shader_parameter("cloth",true)
				effect.set_shader_parameter("weave",mat.normal_texture)
				effect.set_shader_parameter("grain",mat.roughness_texture)
			coats.append(effect)
			part.set_surface_override_material(i,effect)
	for i in 4:
		var batch:=MultiMeshInstance3D.new()
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.instance_count=54
		mesh.mesh=_petal(i)
		mesh.visible_instance_count=0
		batch.multimesh=mesh
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
		petals.append(batch)

func _petal(kind:int)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 9:
		for x in 6:
			for offset: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var uv:=(Vector2(x,y)+offset)/Vector2(6,9)
				var u:=uv.x*2.-1.
				var f:=uv.y
				var width:=pow(maxf(0.,sin(f*PI)),.52+kind*.09)*(.63+f)*(.92+.08*sin(u*8.+kind))
				st.set_uv(uv)
				st.add_vertex(Vector3(u*width*(.026+kind*.004),f*.099-.009*exp(-u*u*17.)*f*f,.021*u*u*width+.026*f*f+.005*sin(f*7.+kind)))
	st.generate_normals()
	st.index()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/dream_petal.gdshader")
	mat.set_shader_parameter("shade",Color(["9244a6","b28ae2","841841","c984c6"][kind]))
	st.set_material(mat)
	return st.commit()

func pose(fraction:float,amount:float,quiet:bool)->void:
	progress=clampf(fraction,0.,1.)
	for coat in coats: coat.set_shader_parameter("phase",progress)
	actor.visible=progress<1.
	for j in petals.size():
		var mm:=petals[j].multimesh
		var count:=0
		for k in clampi(roundi(54.*amount),0,54):
			var i:=j+4*k
			var h:=fposmod(i*.618034,1.)
			var born:=.80-.65*absf(h*1.37-1.04)-.1*(1.-smoothstep(.38,.59,h))
			var age:float=(fraction-born)*4.5
			if age<=0. or age>3.5: continue
			var a:=i*2.4+log(1.+age)*2.7
			var radius:=(.24-.145*h)+(.035 if quiet else .29)*age
			var pos:=Vector3(cos(a)*radius,.06+1.37*h,sin(a)*radius+.46*(1.-smoothstep(.38,.59,h)))
			pos.y+=age*(.17+.095*sin(i))+.14*age*age
			pos.z-=age*age*.38
			var size:float=(.43+.62*fposmod(i*.34,1.))*smoothstep(0.,.18,age)*(1.-smoothstep(2.,3.5,age))
			var basis:=Basis.from_euler(Vector3(a,age*2.+i,age*2.6)).scaled(Vector3.ONE*size)
			mm.set_instance_transform(count,Transform3D(actor.basis*basis,actor.basis*pos))
			count+=1
		mm.visible_instance_count=count

func restore()->void:
	for part: MeshInstance3D in originals:
		if is_instance_valid(part):
			for i in originals[part].size(): part.set_surface_override_material(i,originals[part][i])
	originals.clear()
	coats.clear()
