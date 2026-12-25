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
	mat.metallic=.54 if color==GOLD else 0.
	mat.roughness=.38 if color==GOLD else .83
	mesh.material=mat
	n.mesh=mesh
	n.position=p
	add_child(n)
	return n

func _box(x: float,y: float,z: float,w: float,h: float,d: float,color: String,tex: Texture2D=null) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w,h,d)
	return _part(mesh,Vector3(x,y,z),color,tex)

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

func build(data: MemoryData) -> void:
	var id:=data.clue.id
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
				if i%5==0: _print(str(12 if i==0 else i/5),v.x*.357,v.y*.357,z+.028,.065)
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
			_print("А В",0,0,-z-.02,.14)
			trace_y=.144
		"ledger","notes":
			var open:=id=="ledger"
			_box(0,0,0,1,height,depth,"792d26" if open else "29413e",HIDE)
			_box(0,0,.003,.964,height-.034,depth-.001,"d1ae77")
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
				_print("s5_sleep",0,.07,z+.019,.061,GOLD)
				_print("•   А. В.   •",0,-.388,z+.019,.055,GOLD)
				for y: float in [-.43,-.37,.37,.43]: _box(-.49,y,0,.041,.019,depth+.03,GOLD)
			_frame(.91,height-.085,-z-.002,GOLD)
			_print("А. В.",0,0,-z-.005,.048,GOLD)
		"letter":
			_box(0,0,0,1,height,depth,"ffdfa7",PAPER)
			for side: float in [-1.,1.]:
				_box(.249*side,.146,z+.002,.58,.006,.002,"8a623f").rotation.z=side*.54
				_box(.249*side,-.153,z+.002,.58,.003,.002,"977956").rotation.z=-side*.54
			_disc(0,0,z+.012,.094,.023,"72201c")
			_disc(0,0,z+.025,.073,.006,"a02c21")
			_print("В",0,0,z+.031,.078,GOLD)
			_print("s5_doctor",0,0,-z-.004,.054)
		"photo":
			_box(0,0,0,1,height,depth,"ffeacd",PAPER)
			var print_mesh:=QuadMesh.new()
			print_mesh.size=Vector2(.899,.925)
			_part(print_mesh,Vector3(0,.04,z+.003),"e9c39b",preload("res://assets/textures/atelier/embankment.png"))
			_print("s5_garden",0,-.486,z+.009,.05)
			_print("IX   •   1891",0,.14,-z-.004,.061)
			_print("А. В.",0,-.13,-z-.004,.048)
	mark=_print(data.clue.true_description,.237 if id=="ledger" else 0.,trace_y,z+(.049 if id=="watch" else .022),.035 if id=="ledger" else .047,"742820")
	if id=="photo" or id=="notes":
		mark.modulate=Color("ffe7ae")
	mark.rotation.z=.043
	mark.visible=false
