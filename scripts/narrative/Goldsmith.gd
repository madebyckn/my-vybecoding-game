extends OfficeProp
## Inspection-only relief, inlays and turned parts. Local front is +Z.
const GILT="e3ad59"
const COPPER="9f5632"
const BLUE="193443"

func _metal(c:String,metal:float=.61)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(c)
	mat.metallic=metal
	mat.roughness=.32
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	return mat

func _surface(tool:SurfaceTool,c:String)->MeshInstance3D:
	tool.generate_normals()
	var n:=MeshInstance3D.new()
	n.mesh=tool.commit()
	n.material_override=_metal(c)
	add_child(n)
	return n

func _quad(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	for v:Vector3 in [a,b,c,c,d,a]:tool.add_vertex(v)

func _relief(path:PackedVector2Array,z:float,thickness:float,c:String)->MeshInstance3D:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var indices:=Geometry2D.triangulate_polygon(path)
	for sign_z:float in [1.,-1.]:
		for i in indices.size():
			var p:=path[indices[i if sign_z<0 else -1-i]]
			tool.add_vertex(Vector3(p.x,p.y,z+sign_z*thickness*.5))
	var off:=Vector3.BACK*thickness*.5
	for i in path.size():
		var a:=Vector3(path[i-1].x,path[i-1].y,z)
		var b:=Vector3(path[i].x,path[i].y,z)
		_quad(tool,a-off,b-off,b+off,a+off)
	return _surface(tool,c)

func _wire(points:PackedVector3Array,r:float,c:String)->MeshInstance3D:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:=PackedVector3Array()
	for i in points.size():
		var tangent:=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var normal:=tangent.cross(Vector3.BACK if absf(tangent.z)<.94 else Vector3.UP).normalized()
		var row:=PackedVector3Array()
		for j in 8:
			row.append(points[i]+r*normal.rotated(tangent,TAU*j/8.))
		if i>0:
			for j in 8:_quad(tool,last[j-1],last[j],row[j],row[j-1])
		last=row
	return _surface(tool,c)

func _crystal(x:float,y:float,z:float,w:float,h:float)->void:
	var n:=_oval(x,y,z,w,h,.038,IVORY)
	var glass:=_metal("d8ecf1",.16)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.82,.94,1.,.075)
	glass.cull_mode=BaseMaterial3D.CULL_BACK
	glass.roughness=.14
	glass.rim_enabled=true
	glass.rim=.32
	n.material_override=glass

func _screw(x:float,y:float,z:float,r:float)->void:
	_disc(x,y,z,r,.009,STEEL)
	_box(x,y,z+signf(z)*.005,r*1.54,r*.23,.002,INK).rotation.z=sin(87.*x+53.*y)

func _scroll(x:float,y:float,z:float,r:float,angle:float,c:String)->void:
	var p:=PackedVector3Array()
	for i in 37:
		var t:=i/36.
		var a:=angle+TAU*1.23*t
		p.append(Vector3(x+r*(1.-.89*t)*cos(a),y+r*(1.-.89*t)*sin(a),z))
	_wire(p,r*.068,c)

func _links(start:Vector2,number:int)->void:
	for i in number:
		var t:=i*.146
		var link:=_ring(start.x+.335*sin(t),start.y+.335*(cos(t)-1.),0,.036,.007,GOLD)
		link.scale.z=.66
		link.rotate_x(.24 if i%2==0 else 1.37)
		link.rotate_z(-t)

func _wheel(teeth:int,center:Vector2,thickness:float,c:String)->Node3D:
	# Shared pitch diameter / tooth count = .012. Root relief leaves tip clearance.
	var pitch:=teeth*.006
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var inner:=pitch-.029
	var last_outer:=Vector3.ZERO
	var last_inner:=Vector3.ZERO
	var off:=Vector3.BACK*thickness*.5
	for i in range(teeth*6+1):
		var a:float=TAU*(floori(i/6.)+[-.5,-.32,-.14,.14,.32,.48][i%6])/teeth
		var dir:=Vector3(cos(a),sin(a),0.)
		var outer:=dir*(pitch+(.009 if i%6 in [2,3] else -.011))
		var core:=dir*inner
		if i>0:
			_quad(tool,last_outer+off,outer+off,outer-off,last_outer-off)
			_quad(tool,last_inner-off,core-off,core+off,last_inner+off)
			for s:float in [-1.,1.]:
				_quad(tool,last_outer+s*off,last_inner+s*off,core+s*off,outer+s*off)
		last_outer=outer
		last_inner=core
	var first:=get_child_count()
	_surface(tool,c)
	for i in 6:
		var a:=TAU*i/6.
		var spoke:=_relief(PackedVector2Array([Vector2(-.016,0),Vector2(-.006,inner*.65),Vector2(-.014,inner+.003),Vector2(.014,inner+.003),Vector2(.006,inner*.65),Vector2(.016,0)]),0,thickness*.7,c)
		spoke.rotation.z=a
	_disc(0,0,0,.025,thickness+.006,GOLD)
	_ring(0,0,-thickness*.45,inner+.003,.003,GILT)
	_group(first,"Train"+str(teeth),Vector3.ZERO)
	var wheel:Node3D=get_child(-1)
	wheel.position=Vector3(center.x,center.y,-.134)
	_disc(center.x,center.y,-.133,.012,.073,STEEL)
	_ring(center.x,center.y,-.164,.023,.005,GOLD)
	_screw(center.x,center.y,-.17,.016)
	return wheel

func _gem(p:Vector3,r:float)->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var tip:=p-Vector3.BACK*r*.54
	var top:=p+Vector3.BACK*r*.51
	for i in 10:
		var a:=TAU*i/10.
		var b:=TAU*(i+1)/10.
		var v:=Vector3(cos(a),sin(a),0.)*r
		var w:=Vector3(cos(b),sin(b),0.)*r
		_quad(tool,p+v,p+w,top+.52*w,top+.52*v)
		for q:Vector3 in [tip,p+w,p+v,top,top+.52*v,top+.52*w]:tool.add_vertex(q)
	var stone:=_surface(tool,"0e8674")
	stone.material_override.roughness=.14
	stone.material_override.metallic=.29

func _cartouche(z:float)->void:
	for side:float in [-1.,1.]:
		for edge:float in [-1.,1.]:
			var x:=side*.405
			var y:=edge*.237
			var points:=PackedVector2Array()
			for v:Vector2 in [Vector2(.085,.089),Vector2(-.134,.089),Vector2(-.094,.053),Vector2(-.029,.038),Vector2(.011,-.021),Vector2(.047,-.06),Vector2(.085,-.099)]:
				points.append(Vector2(x+side*v.x,y+edge*v.y))
			_relief(points,z,.011,GILT)
			_screw(x+.047*side,y+.048*edge,z+.009,.013)
			_scroll(x-side*.049,y-edge*.017,z+.011,.061,side*1.27,GOLD)

func _rim_panel(y:float,z:float,width:float)->void:
	var path:=PackedVector3Array()
	for i in 49:
		var u:=i/48.
		path.append(Vector3((u-.5)*width,y+.024*sin(u*PI),z+.025*sin(u*PI)))
	_wire(path,.023,"692d1d")
	for i in path.size():path[i].z+=.021
	_wire(path,.004,GILT)

func _dogear(x:float,y:float,z:float)->void:
	_relief(PackedVector2Array([Vector2(x-.118,y),Vector2(x-.113,y-.109),Vector2(x,y-.105)]),z,.002,"b79254").material_override=_metal("d7b880",0.)

func _foxing(z:float)->void:
	for i in 15:
		_disc(-.32+.063*sin(i*1.42),.173+.065*cos(i*3.86),z,.003+.002*(i%4),.001,BRONZE)
	_disc(-.32,.174,z,.023,.001,INK)

# Decoration in recipe coordinates, translated with the measured centre of the prop.
func _trim(id:String)->void:
	var first:=get_child_count()
	match id:
		"spec":
			for s:float in [-1.,1.]:
				_wire(PackedVector3Array([Vector3(.471*s,0,-.01),Vector3(.48*s,.02,-.082),Vector3(.42*s,.045,-.115),Vector3(.18*s,.076,-.134),Vector3(-.09*s,.09,-.142),Vector3(-.148*s,.05,-.148)]),.009,GILT)
				_ring(.47*s,0,.006,.025,.004)
				_screw(.47*s,0,.024,.018)
				_crystal(.266*s,0,0,.391,.287)
			_wire(PackedVector3Array([Vector3(-.07,0,.009),Vector3(-.038,.041,.012),Vector3(0,.048,.016),Vector3(.038,.041,.012),Vector3(.07,0,.009)]),.008,GILT)
		"key":
			for s:float in [-1.,1.]:
				_scroll(-.32,.092*s,.026,.064,PI,GOLD)
				_ring(-.316,s*.164,0,.052,.014)
			_relief(PackedVector2Array([Vector2(.303,.023),Vector2(.339,.023),Vector2(.339,.111),Vector2(.369,.111),Vector2(.369,.024),Vector2(.406,.024),Vector2(.406,.187),Vector2(.383,.187),Vector2(.383,.159),Vector2(.351,.159),Vector2(.351,.194),Vector2(.304,.194)]),0,.048,GILT)
		"fork","knife":
			for i in 5: _ring(.212+.043*i,0,0,.037 if id=="fork" else .049,.004).rotation.y=PI/2
			if id=="knife":
				_scroll(-.264,0,.017,.043,0,COPPER)
				_print("С. П. Б.",-.106,0,.018,.031)
		"cup","soap":
			for i in 11:
				var a:=TAU*i/11.
				var y:=.142 if id=="cup" else .003
				var r:=.436 if id=="cup" else .444
				var start:=get_child_count()
				for j in 5:
					var b:=TAU*j/5.
					_oval(.042*sin(b),y+.04*cos(b),r,.048,.089,.012,BLUE if i%3 else JADE).rotation.z=-b
				_disc(0,y,r+.005,.019,.006,GOLD)
				_scroll(.081,y-.042,r-.003,.036,1.5,GILT)
				_group(start,"Porcelain"+str(i),Vector3.ZERO)
				var bloom:Node3D=get_child(-1)
				bloom.rotation.y=a
				if id=="soap": bloom.scale=Vector3(1,.61,.68)
			if id=="cup":
				for x:float in [-.16,.09]: _ring(x,.359,.06,.096,.003,"c38c4c").rotation.x=0
				_wire(PackedVector3Array([Vector3(-.18,.354,.413),Vector3(-.155,.302,.42),Vector3(-.18,.278,.407),Vector3(-.146,.216,.413)]),.002,INK)
		"candle":
			for i in 12:
				var a:=TAU*i/12.
				_oval(.199*cos(a),-.464,.199*sin(a),.059,.045,.068,COPPER)
			for y:float in [-.338,-.264,.064]: _stem(y,.013,.098,.098,BRONZE)
		"record":
			for i in 18:
				var a:=i*TAU/18.
				_disc(.126*sin(a),.126*cos(a),.042,.004,.002,GOLD)
			_print("№  714",0,-.061,.041,.032,IVORY)
		"mirror":
			_crystal(0,0,.052,.86,.86)
			for i in 16:
				var a:=TAU*i/16
				_oval(.468*cos(a),.468*sin(a),.043,.042,.087,.022,BRONZE).rotation.z=a
			_scroll(0,-.826,.029,.063,PI/2,GOLD)
		"comb":
			for i in 6: _scroll(-.275+i*.11,.139,.049,.046,i*PI,GILT)
		"bird":
			for s:float in [-1.,1.]:
				for i in 5:_oval(-.18+i*.03,-.183+i*.062,s*.2,.19,.035,.029,GOLD).rotation.z=.19
				_disc(.239,.213,s*.196,.009,.005,IVORY)
		"seal":
			for i in 24:
				var a:=TAU*i/24
				_stem(-.33,.065,.007,.009,GILT,.15*cos(a),.15*sin(a))
			_stem(.332,.024,.203,.205,GOLD)
		"gloves":
			for s:float in [-1.,1.]:
				for i in 13:
					_box(.18*s+(i-6)*.021,-.281,.053,.014,.004,.003,IVORY)
				_ring(s*.18,-.359,.064,.029,.004)
				_scroll(.18*s,-.072,.053,.058,PI,BRONZE)
		"umbrella":
			_wire(PackedVector3Array([Vector3(0,.391,0),Vector3(0,.497,0),Vector3(.024,.539,0),Vector3(.071,.544,0),Vector3(.105,.51,0),Vector3(.106,.461,0)]),.021,"743b25")
			for i in 8:_stem(.186+i*.024,.011,.021,.022,GOLD)
		"portrait","card":
			for s:float in [-1.,1.]:
				_scroll(.364*s,.202,.019,.061,PI/2,GOLD)
				_scroll(.364*s,-.202,.019,.061,-PI/2,BRONZE)
			_dogear(.494,.331,.022)
		"clock":
			for i in 12:
				var a:=i*TAU/12.
				_print(["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][i],.183*sin(a),.183*cos(a),.146,.044)
			for s:float in [-1.,1.]: _scroll(.256*s,-.243,.145,.071,0,GILT)
			_crystal(0,0,.184,.557,.557)
	for child:Node3D in get_children().slice(first):child.position-=bounds.get_center()
