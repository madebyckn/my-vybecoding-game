extends Skeleton3D
## Original metre-scale model, local +Z forward. Rigid details follow bone sockets.
## The skirt interpolates separate standing and seated cutting patterns.
const SKIN:="e7bda7"
const HIDE:="321c1b"
const PINE:="113e33"
const SILK:="22624b"
const TRIM:="bd934b"
const LACE:="ded0ad"
var sockets:Dictionary[String,Node3D]={}
var cloth:Dictionary[String,StandardMaterial3D]={}
var eyes:Array[Node3D]=[]
var pupils:Array[Node3D]=[]
var skirt:=MeshInstance3D.new()
var time:=0.
var stride:=0.
var sit:=0.
var weight:=0.
var gaze:=0.
var mouth:Node3D
var speaking:=false
var hem:Array[Node3D]=[]
var previous_pose:=Vector2(-9,-9)

func bone(key:String,parent:String,offset:Vector3)->Node3D:
	var index:=add_bone(key)
	if parent!="": set_bone_parent(index,find_bone(parent))
	set_bone_rest(index,Transform3D(Basis.IDENTITY,offset))
	reset_bone_pose(index)
	var socket:=BoneAttachment3D.new()
	add_child(socket)
	socket.bone_name=key
	sockets[key]=socket
	return socket

func fabric(c:String)->StandardMaterial3D:
	if cloth.has(c): return cloth[c]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(c)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.79
	if c in [PINE,SILK,"092a24"]:
		m.albedo_color=Color("1e6048" if c==PINE else ("2c795d" if c==SILK else "0d392e"))
		m.emission_enabled=true
		m.emission=Color("0e2d22")
		m.emission_energy_multiplier=.54
		m.vertex_color_use_as_albedo=true
		m.uv1_scale=Vector3(5,3,1)
		m.roughness=.61
	if c in [TRIM,"9d51d5"]:
		m.metallic=.45
		m.roughness=.23
	cloth[c]=m
	return m

func part(parent:Node3D,mesh:Mesh,c:String,p:Vector3=Vector3.ZERO)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=fabric(c)
	n.position=p
	parent.add_child(n)
	return n

func oval(parent:Node3D,c:String,p:Vector3,r:Vector3)->MeshInstance3D:
	var sphere:=SphereMesh.new()
	sphere.radial_segments=20
	sphere.rings=12
	var n:=part(parent,sphere,c,p)
	n.scale=r*2.
	return n

# Rings specify height, half width, half depth and forward offset.
func cut(rows:Array,pleat:float=0.,count:int=40,face:bool=false)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size():
		var ring:Array=rows[i]
		var y:float=ring[0]
		for j in count+1:
			var a:=TAU*j/count
			var ripple:=1.+pleat*(sin(13.*a+y*2.)+.36*sin(21.*a-y*3.))
			var x:float=ring[1]*sin(a)*ripple
			var z:float=ring[2]*cos(a)*ripple+ring[3]
			if face and cos(a)>0.:
				var u:=absf(x)
				z+=.012*exp(-pow((u-.046)/.027,2)-pow((y-.004)/.024,2))
				z-=.009*exp(-pow((u-.037)/.021,2)-pow((y-.036)/.012,2))
				z+=.009*exp(-pow(x/.019,2)-pow((y-.025)/.046,2))
			var sheen:=.86+.13*cos(a*count*2.3+y*8.)
			st.set_color(Color(sheen,sheen,sheen) if pleat>0. else Color.WHITE)
			st.set_uv(Vector2(float(j)/count,float(i)/(rows.size()-1)))
			st.add_vertex(Vector3(x,y,z))
			if i>0 and j>0:
				var k:=i*(count+1)+j
				for index:int in [k-count-2,k-1,k,k-count-2,k,k-count-1]: st.add_index(index)
	st.generate_normals()
	return st.commit()

func seam(parent:Node3D,c:String,points:PackedVector3Array,radius:float)->MeshInstance3D:
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var dir:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var normal:=dir.cross(Vector3.BACK if absf(dir.z)<.92 else Vector3.UP).normalized()
		for j in 7:
			var out:=normal.rotated(dir,TAU*j/7.)
			t.set_normal(out)
			t.add_vertex(points[i]+radius*out)
			if i:
				var a:=i*7+j
				var b:=i*7+(j+1)%7
				for k:int in [a-7,a,b,b,b-7,a-7]: t.add_index(k)
	return part(parent,t.commit(),c)

func _ready()->void:
	bone("Hip","",Vector3(0,.935,0))
	var top:=bone("Spine","Hip",Vector3(0,.105,0))
	var head:=bone("Head","Spine",Vector3(0,.495,.012))
	_face(head)
	_bodice(top)
	for signum:int in [-1,1]: _limbs(signum)
	add_child(skirt)
	var brocade:=ShaderMaterial.new()
	brocade.shader=preload("res://shaders/elena_brocade.gdshader")
	skirt.material_override=brocade
	for j in 3:
		var border:=PackedVector3Array()
		for i in 161:
			var a:=TAU*i/160.
			var radius:=1.013+.068*(sin(13.*a+.24)+.36*sin(21.*a-.12))
			border.append(Vector3(sin(a)*radius,.014*sin(24.*a) if j==1 else 0.,cos(a)*radius))
		hem.append(seam(self,TRIM if j!=1 else SILK,border,.005))
	_drape(0.,0.)
	var light:=OmniLight3D.new()
	light.position=Vector3(-.31,.14,.54)
	light.light_color=Color("ffe4c3")
	light.light_energy=.19
	light.omni_range=1.27
	light.omni_attenuation=1.2
	head.add_child(light)

func _face(head:Node3D)->void:
	part(head,cut([[-.078,.009,.013,.061],[-.071,.032,.032,.047],[-.053,.052,.053,.027],[-.023,.069,.072,.012],[.005,.079,.087,.0],[.032,.083,.091,-.003],[.054,.084,.094,-.002],[.082,.087,.095,-.005],[.112,.083,.083,-.015],[.144,.062,.065,-.021],[.163,.008,.012,-.024]],0.,64,true),SKIN)
	part(head,cut([[-.012,.006,.006,.094],[-.006,.014,.013,.098],[.002,.012,.015,.1],[.014,.009,.01,.095],[.047,.008,.006,.09],[.058,.002,.002,.087]]),SKIN)
	mouth=oval(head,"a25554",Vector3(0,-.034,.085),Vector3(.023,.005,.005))
	for s:float in [-1.,1.]:
		oval(head,"8c4147",Vector3(.011*s,-.029,.085),Vector3(.014,.0038,.004)).rotation.z=-.17*s
		oval(head,"7c4039",Vector3(.009*s,-.008,.105),Vector3(.0034,.0017,.002))
		oval(head,SKIN,Vector3(.08*s,.004,-.008),Vector3(.014,.027,.014))
		oval(head,TRIM,Vector3(.086*s,-.023,.005),Vector3(.004,.009,.005))
		var eye:=Node3D.new()
		head.add_child(eye)
		eyes.append(eye)
		eye.position=Vector3(.035*s,.032,.081)
		eye.rotation.y=.35*s
		oval(eye,"af796f",Vector3(0,-.003,-.001),Vector3(.023,.012,.005))
		oval(eye,"e4d5c9",Vector3.ZERO,Vector3(.021,.0075,.006))
		var iris:=oval(eye,"415445",Vector3(0,0,.005),Vector3(.0077,.008,.0024))
		pupils.append(iris)
		oval(iris,"241721",Vector3(0,.02,.37),Vector3(.25,.34,.25))
		oval(iris,"fff6ce",Vector3(-.15,.18,.58),Vector3(.082,.083,.16))
		var brow:=PackedVector3Array()
		var lid:=PackedVector3Array()
		var lower:=PackedVector3Array()
		for j in 17:
			var u:=j/16.
			brow.append(Vector3(s*(.012+.049*u),.055+.004*sin(u*PI)-.012*u,.096-.03*u*u-.006*u))
			lower.append(Vector3(s*(u-.5)*.041,-.009*sin(PI*u)-.003,.001))
			lid.append(Vector3(s*(u-.5)*.044,.008*sin(u*PI)+.001*u,.003+.003*sin(PI*u)))
		seam(head,HIDE,brow,.0028)
		seam(eye,"372025",lid,.0017)
		seam(eye,"925851",lower,.0009)
		# Swept sections, fine parallel locks, and loose temple curls.
		for j in 13:
			var lock:=PackedVector3Array()
			for i in 25:
				var u:=i/24.
				var a:=u*PI*.62
				lock.append(Vector3(s*(.003+.085*sin(a)),.095+.004*j+.026*sin(PI*u)-.077*u*u,.078-.009*j-.132*pow(u,2)))
			seam(head,["37211c","44271f","291813","512d20"][j%4],lock,.011)
		var curl:=PackedVector3Array()
		for i in 32:
			var u:=i/31.
			curl.append(Vector3(s*(.078+.009*sin(11.*u)),.086-.128*u,.048-.046*u+.006*cos(12.*u)))
		seam(head,HIDE,curl,.004)
	oval(head,HIDE,Vector3(0,.113,-.017),Vector3(.092,.066,.096))
	for j in 17:
		var wave:=PackedVector3Array()
		var x:=(j-8)*.009
		for i in 21:
			var a:=i/20.*PI
			wave.append(Vector3(x+.011*sin(a*3.),.111+(.068-.022*pow((j-8)/8.,2))*sin(a),-.03+.094*cos(a)))
		seam(head,"41251e" if j%3 else HIDE,wave,.0053)
	oval(head,HIDE,Vector3(0,.054,-.046),Vector3(.094,.119,.087))
	oval(head,HIDE,Vector3(0,.038,-.129),Vector3(.078,.067,.056))
	for j in 10:
		var twist:=PackedVector3Array()
		for i in 33:
			var a:=TAU*i/32.
			twist.append(Vector3(.073*cos(a),.034+.055*sin(a)+.003*j,-.103-.006*j+.012*sin(4.*a+j*.45)))
		seam(head,"452821" if j%2 else HIDE,twist,.009)

func _bodice(top:Node3D)->void:
	part(top,cut([[-.13,.183,.137,-.013],[-.035,.126,.102,0],[.019,.118,.094,0],[.104,.141,.117,.009],[.214,.168,.14,.02],[.275,.174,.125,.015],[.335,.191,.093,0],[.36,.122,.074,0],[.376,.062,.062,0]],.016),PINE)
	part(top,cut([[.354,.062,.057,0],[.476,.044,.046,.011]]),SKIN)
	part(top,cut([[.335,.126,.108,.003],[.372,.069,.072,0],[.435,.057,.056,0]],.024),"092a24")
	# Gathered bib and two bands of scalloped lace.
	for j in 19:
		var x:float=(j-9)*.008
		var seam_path:=PackedVector3Array()
		for i in 12:
			var u:=i/11.
			var y:=.354-u*(.123-.039*absf(x)/.072)
			var z:=.099+(.068-.017*absf(x)/.072)*sin(u*1.62)
			seam_path.append(Vector3(x*(.72+.28*u),y,z))
		seam(top,"092a24" if j%2 else SILK,seam_path,.0047)
	for k:int in [0,1]:
		var lace:=PackedVector3Array()
		for i in 161:
			var a:=i*TAU/160.
			var r:=.06 if k else .154
			lace.append(Vector3(r*sin(a),(.432 if k else .33-.101*maxf(0.,cos(a)))+.005*cos(32.*a),(.058 if k else .162)*cos(a)))
		seam(top,LACE,lace,.004)
		for i in 31:
			var a:=(i-15)*.084
			var p:=Vector3((.061 if k else .153)*sin(a),(.427 if k else .324-.101*cos(a)),(.061 if k else .164)*cos(a))
			oval(top,LACE,p,Vector3(.003,.006 if k else .009,.003))
	for i in 8:
		var h:=.018+i*.033
		var z:=.102+.061*sin(h*6.1)
		oval(top,TRIM,Vector3(0,h,z),Vector3(.007,.007,.005))
	for s:float in [-1.,1.]:
		seam(top,TRIM,PackedVector3Array([Vector3(.13*s,.316,.084),Vector3(.094*s,.275,.128),Vector3(.064*s,.213,.16),Vector3(.028*s,.096,.136),Vector3(.02*s,.01,.102)]),.0021)
	part(top,cut([[-.022,.13,.106,0],[.019,.126,.103,0]]),"092a24")
	for i in 12:
		var a:=i*TAU/12.
		oval(top,TRIM,Vector3(.028*sin(a),.342+.034*cos(a),.108),Vector3(.006,.007,.006))
	oval(top,TRIM,Vector3(0,.342,.11),Vector3(.028,.034,.01))
	oval(top,"9d51d5",Vector3(0,.342,.12),Vector3(.021,.027,.01))
	oval(top,"efdcff",Vector3(-.006,.353,.129),Vector3(.004,.006,.002))

func _limbs(s:int)->void:
	var suffix:=str(s)
	var arm:=bone("Arm"+suffix,"Spine",Vector3(s*.17,.306,0))
	part(arm,cut([[-.303,.046,.044,0],[-.186,.061,.055,0],[-.105,.087,.086,0],[-.05,.102,.101,0],[.022,.084,.083,0],[.063,.044,.046,0],[.069,.003,.003,0]],.06),PINE)
	var sleeve:=bone("Sleeve"+suffix,"Arm"+suffix,Vector3(0,-.276,0))
	part(sleeve,cut([[-.242,.036,.036,0],[-.12,.048,.046,0],[-.043,.054,.052,0],[.023,.046,.045,0]],.032),SILK)
	part(sleeve,cut([[-.253,.047,.044,0],[-.237,.037,.037,0],[-.204,.044,.042,0]],.09),LACE)
	var hand:=bone("Hand"+suffix,"Sleeve"+suffix,Vector3(0,-.244,0))
	oval(hand,SKIN,Vector3(0,-.043,0),Vector3(.036,.059,.021))
	for i in 4:
		oval(hand,SKIN,Vector3(s*(i-1.5)*.015,-.103+.006*absf(i-1.),.006),Vector3(.008,.043-.004*absf(i-1.),.009)).rotation.x=-.22
	oval(hand,SKIN,Vector3(-s*.034,-.057,.014),Vector3(.012,.037,.012)).rotation.z=-s*.4
	var boot:=bone("Boot"+suffix,"",Vector3(s*.099,.062,.04))
	oval(boot,HIDE,Vector3.ZERO,Vector3(.064,.057,.135))
	oval(boot,"150f13",Vector3(0,-.037,0),Vector3(.065,.02,.138))

func _drape(seated:float,step:float)->void:
	var pose:=Vector2(roundf(seated*28.),roundf(step*9.))
	if previous_pose==pose: return
	previous_pose=pose
	var standing:=[[.074,.344,.319,-.022],[.097,.354,.328,-.022],[.13,.339,.316,-.022],[.27,.302,.272,-.022],[.5,.25,.231,-.03],[.74,.213,.195,-.023],[.89,.193,.161,-.013],[1.02,.132,.11,0]]
	var sitting:=[[.06,.295,.178,.519],[.086,.307,.187,.519],[.13,.287,.175,.518],[.42,.242,.181,.491],[.586,.231,.294,.347],[.638,.207,.339,.245],[.692,.186,.236,.121],[.76,.132,.11,0]]
	var rings:Array=[]
	for i in standing.size():
		var ring:Array=[]
		for j in 4: ring.append(lerpf(standing[i][j],sitting[i][j],seated))
		ring[3]+=.047*absf(step)*maxf(0.,1.-i*.2)
		ring[0]+=.017*absf(step)
		rings.append(ring)
	skirt.mesh=cut(rings,.068,72)
	for j in 3:
		var row:Array=rings[1]
		hem[j].position=Vector3(0,row[0]+.017*j,row[3])
		hem[j].scale=Vector3(row[1],1.,row[2])

func animate(delta:float,distance:float,seated:float,look:float)->void:
	time+=delta
	sit=seated
	stride+=distance*TAU/.94
	weight=move_toward(weight,1. if distance>.0001 else 0.,delta*6.)
	var step:=sin(stride)*weight
	var breath:=sin(time*2.15)
	gaze=lerp_angle(gaze,clampf(look,-.67,.67),1.-exp(-delta*4.))
	var shift:=.016*sin(time*1.35)
	set_bone_pose_position(find_bone("Hip"),Vector3(shift,.935-.26*sit+.021*absf(step),0))
	rotate_joint("Spine",Vector3(.022+.025*breath+.19*sin(sit*PI),.054*step+.17*gaze,-shift))
	rotate_joint("Head",Vector3(.056+.034*sin(time*1.27),gaze+.087*sin(time*1.3),.047*sin(time*.92)))
	var blink:=minf(1.,.065+absf(fposmod(time+1.1,3.73)-1.86)*12.)
	for eye in eyes: eye.scale.y=blink
	for iris in pupils: iris.position.x=.003*sin(time*2.1)+gaze*.004
	mouth.scale.y=.01+(.005*absf(sin(time*13.)) if speaking else 0.)
	for s:int in [-1,1]:
		var suffix:=str(s)
		var fidget:=sin(time*3.5+s)*.048
		rotate_joint("Arm"+suffix,Vector3(-.195+.085*step*s-.063*sit,0,s*.16))
		rotate_joint("Sleeve"+suffix,Vector3(-.94-.51*sit+fidget,-s*.27,-s*.45))
		rotate_joint("Hand"+suffix,Vector3(.12+fidget+.07*sit,-s*.31,-s*.43))
		# During stance the foot travels back by exactly the root displacement.
		var cycle:=fposmod(stride/TAU+(.5 if s<0 else 0.),1.)
		var lift:=maxf(0.,-sin(TAU*cycle))*weight
		var advance:float=.235-.94*cycle if cycle<.5 else lerpf(-.235,.235,smoothstep(.5,1.,cycle))
		set_bone_pose_position(find_bone("Boot"+suffix),Vector3(s*.102,.062+.069*lift,.04+.51*sit+weight*advance))
	_drape(seated,step)

func rotate_joint(key:String,angles:Vector3)->void:
	set_bone_pose_rotation(find_bone(key),Quaternion.from_euler(angles))
