class_name GothicMesh
extends RefCounted
## One indexed surface per moving assembly. All dimensions are in metres.
const GOLD := Color(.49,.225,.058)
const LIGHT := Color(.91,.55,.18)
const ROOT := Color(.023,.009,.016)
const WOOD := Color(.094,.026,.019)
const IVORY := Color(.73,.56,.33)
const VOID := Color(.002,.001,.004)
var tool := SurfaceTool.new()

func _init() -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func face(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	tool.set_normal(normal)
	tool.set_color(color)
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)


func rod(a: Vector3,b: Vector3,r: float,s: float,color: Color,sides: int = 6) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	for i: int in sides:
		var u := TAU*i/sides
		var v := TAU*(i+1)/sides
		var p := x*cos(u)+y*sin(u)
		var q := x*cos(v)+y*sin(v)
		face(a+r*p,b+s*p,b+s*q,color)
		face(a+r*p,b+s*q,a+r*q,color)


func box(p: Vector3,size: Vector3,color: Color,angle: float = 0.) -> void:
	var axis := Basis(Vector3.BACK,angle) * Basis.from_scale(size*.5)
	for i: int in 3:
		var x := axis[(i+1)%3]
		var y := axis[(i+2)%3]
		for sign_: int in [-1,1]:
			var center := p+axis[i]*sign_
			var right := x*sign_
			face(center-right-y,center-right+y,center+right+y,color)
			face(center-right-y,center+right+y,center+right-y,color)


func ring(center: Vector3,r: float,w: float,color: Color) -> void:
	for i: int in 48:
		var a := i*TAU/48.
		var b := (i+1)*TAU/48.
		rod(center+Vector3(cos(a),sin(a),0)*r,center+Vector3(cos(b),sin(b),0)*r,w,w,color)


func gear(teeth: int) -> void:
	ring(Vector3.ZERO,.86,.085,GOLD)
	ring(Vector3.BACK*.068,.82,.016,LIGHT)
	ring(Vector3.ZERO,.21,.058,GOLD)
	ring(Vector3.BACK*.081,.15,.016,LIGHT)
	for i: int in teeth:
		var a := i*TAU/teeth
		var dir := Vector3(cos(a),sin(a),0.)
		box(dir*.944,Vector3(.16,2.84/teeth,.132),GOLD,a)
		if i%4==0:
			box(dir*.51,Vector3(.59,.052,.093),GOLD,a)
			box(dir*.725+Vector3.BACK*.05,Vector3(.094,.094,.036),LIGHT,a+PI/4)
			ring(dir*.64,.128,.016,GOLD)


func briar(origin: Vector3,span: Vector3,phase: float,radius: float = .052) -> void:
	var side := span.cross(Vector3.BACK).normalized()
	var last := origin
	for i: int in range(1,35):
		var f := i/34.
		var tip := origin+span*f+side*(.117*sin(phase+f*9.)+.046*sin(16.*f))*sin(f*PI)+Vector3.BACK*.073*sin(11.*f)
		var r := radius*(1.07-f)
		rod(last,tip,r+radius/34.,r,ROOT)
		if i%2==1:
			var end := tip+side*(1. if i%4==1 else -1.)*(.087+r*1.7)-span*.034
			rod(tip,end,r*.69,.002,WOOD)
			rod(end,end+span*.023,.009,.0005,GOLD,4)
		last = tip


func finish(parent: Node3D,material: Material) -> MeshInstance3D:
	tool.index()
	var part := MeshInstance3D.new()
	part.mesh = tool.commit()
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
