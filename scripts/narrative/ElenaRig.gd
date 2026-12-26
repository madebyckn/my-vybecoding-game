extends Node3D
## The GLB's metre-scale bind axes coincide with the character's local axes.
## The episode supplies displacement and seat progress; this rig owns no story state.
@onready var bones:Skeleton3D=$Model/ElenaArmature/Skeleton3D
@onready var face:MeshInstance3D=bones.get_node("ElenaPortrait")
@onready var lashes:MeshInstance3D=bones.get_node("BrowAndLashes")
@onready var gown:MeshInstance3D=bones.get_node("Train")
var time:=0.
var speaking:=false
var response:=""
var gait:=0.
var stride:=0.
var gaze:=0.
var glance:=0.
var glance_target:=0.
var turn:=0.
var last_yaw:=0.
var next_glance:=1.75
var next_blink:=2.87
var speech:=0.
var tension:=0.
var next_touch:=6.8
var rng:=RandomNumberGenerator.new()
var indices:Dictionary[String,int]={}

func _ready()->void:
	preload("res://scripts/narrative/ElenaMaterials.gd").apply($Model)
	last_yaw=global_rotation.y
	for i in bones.get_bone_count(): indices[bones.get_bone_name(i)]=i
	animate(0.,0.,0.,0.)

func pose(key:String,angles:Vector3)->void:
	bones.set_bone_pose_rotation(indices[key],Quaternion.from_euler(angles))

func shape(key:String,value:float)->void:
	face.set_blend_shape_value(face.find_blend_shape_by_name(key),value)
	var index:=lashes.find_blend_shape_by_name(key)
	if index>=0: lashes.set_blend_shape_value(index,value)

func animate(delta:float,distance:float,seated:float,look:float)->void:
	time+=delta
	var yaw:=global_rotation.y
	var speed:=angle_difference(last_yaw,yaw)/maxf(delta,.001)
	last_yaw=yaw
	turn=lerpf(turn,clampf(speed*.28,-1.,1.),1.-exp(-delta*9.))
	stride=fposmod(stride+distance/.94,1.)
	gait=move_toward(gait,1. if distance>.0001 else 0.,delta*4.)
	var swing:=cos(TAU*stride)*gait
	var breath:=sin(time*1.76+.31*sin(time*.83))
	var away:=smoothstep(.27,.81,sin(time*1.37)) if speaking or response=="e61_address" else 0.
	gaze=lerpf(gaze,clampf(look,-.62,.62)-.24*away,1.-exp(-delta*4.))
	if time>=next_glance:
		glance_target=rng.randf_range(-.115,.115)
		next_glance=time+rng.randf_range(.64,2.36)
		if absf(glance_target)>.08: next_blink=minf(next_blink,time+.09)
	glance=lerpf(glance,glance_target,1.-exp(-delta*29.))
	var blink:=1.-smoothstep(.016,.086 if time<next_blink else .144,absf(time-next_blink))
	if time>next_blink+.15: next_blink=time+rng.randf_range(2.15,5.37)
	if time>next_touch+2.22: next_touch=time+rng.randf_range(8.,15.)
	var touch:=smoothstep(0.,.81,time-next_touch)*(1.-smoothstep(1.39,2.2,time-next_touch))*(1.-gait)*(1.-seated)
	var down:=maxf(touch,maxf(away,sin(PI*seated)))
	speech=move_toward(speech,float(speaking),delta*8.)
	tension=lerpf(tension,float(response=="e61_address"),1.-exp(-delta*3.))
	shape("Blink",blink)
	shape("Down",down)
	shape("Speak",speech*(.51+.33*sin(19.*time)+.14*sin(26.*time)))
	shape("Smile",.48*speech if response=="e61_welcome" else 0.)
	shape("Concern",tension+.17*(1.-tension))
	shape("Hesitate",.23+.32*away)
	shape("Nervous",.38+.26*breath)
	var shift:=.009*sin(time*1.12)+.015*swing
	bones.set_bone_pose_position(indices.Pelvis,Vector3(shift*(1.-seated),.924-.288*seated-.014*absf(swing),0))
	pose("Torso",Vector3(.014+.014*breath+.165*sin(PI*seated), .078*swing+.13*gaze+.073*turn,-shift))
	pose("Neck",Vector3(.022+.065*down,.24*gaze,.021*sin(.86*time)))
	pose("Head",Vector3(.025+.14*down+.022*sin(time*1.55)+.015*speech*sin(time*6.),.68*gaze+.087*turn,.025*sin(time*.65)-.026))
	gown.set_blend_shape_value(gown.find_blend_shape_by_name("Seated"),seated)
	gown.set_blend_shape_value(gown.find_blend_shape_by_name("Stride"),absf(swing))
	for s:int in [-1,1]:
		var q:="L" if s>0 else "R"
		pose("Eye"+q,Vector3(.132*down+.008*breath,glance*(1.-down)+.16*gaze+.055*turn,0))
		_arm(q,s,seated,swing,touch if s>0 else 0.)
		_leg(q,s,seated,shift)

func _arm(q:String,s:int,sit:float,swing:float,touch:float)->void:
	# Solve the elbow in torso space, keeping both segment lengths constant.
	var shoulder:=Vector3(.174*s,1.345,0.)
	var idle:=Vector3(.113*s,.974+.019*s+.009*sin(time*2.3+s),.213+.024*s)
	var lap:=Vector3(.122*s,1.018+.016*s+.005*sin(time*1.76),.312+.073*sin(sit*PI))
	var target:=idle.lerp(lap,sit)
	target=target.lerp(Vector3(.213*s,.886,.049-.155*s*swing),gait)
	target=target.lerp(Vector3(.049,1.264,.201+.04*sin(touch*PI)),touch)
	var line:=target-shoulder
	var length:=clampf(line.length(),.065,.501)
	var axis:=line.normalized()
	var pole:=Vector3(.46*s,-.76,-1.)
	var along:=(.265*.265-.238*.238+length*length)/(2.*length)
	var upper:=axis*along+pole.slide(axis).normalized()*sqrt(maxf(0.,.265*.265-along*along))
	var lower:=axis*length-upper
	var a:=Quaternion(Vector3.DOWN,upper.normalized())
	var b:=Quaternion(Vector3.DOWN,lower.normalized())
	bones.set_bone_pose_rotation(indices["Shoulder"+q],a)
	bones.set_bone_pose_rotation(indices["Elbow"+q],a.inverse()*b)
	var tips:=Vector3(-.81*s,-.56,.19).lerp(Vector3(-.62*s,-.19,.76),sit)
	tips=tips.lerp(Vector3(-.13*s,-1.,-.03),gait).lerp(Vector3(-.39,.69,-.48),touch)
	var palm:=Quaternion(Vector3.DOWN,tips.normalized())*Quaternion(Vector3.UP,-s*(1.54-.92*gait))
	bones.set_bone_pose_rotation(indices["Wrist"+q],b.inverse()*palm)
	for j in range(1,6):
		var flex:=.119+.036*j+.018*sin(time*2.+j)
		flex+=.096*smoothstep(.45,.96,sin(time*1.58+s))*sin(time*5.1+j*.86)*(1.-gait)
		flex=lerpf(flex,.09+.026*j,touch)
		for k in 3:
			pose("Digit%s%d%d"%[q,j,k],Vector3((j-3)*.043 if k==0 and j>1 else 0.,0,-s*flex*(.29 if j==1 else .77)))

func _leg(q:String,s:int,sit:float,shift:float)->void:
	var u:=fposmod(stride+(.5 if s<0 else 0.),1.)
	var advance:=.235-.94*u if u<.5 else lerpf(-.235,.235,smoothstep(.5,1.,u))
	var lift:=maxf(0.,-sin(TAU*u))*gait
	var ankle:=Vector3(-shift*(1.-sit),.076+.067*lift+.288*sit+.014*absf(cos(stride*TAU))*gait,advance*gait+.46*sit)
	var leg:=ankle-Vector3(0,.917,0)
	var bend:=acos(clampf(leg.length()/.842,0.,1.))
	var angle:=atan2(leg.z,-leg.y)
	pose("Thigh"+q,Vector3(-angle-bend,0,0))
	pose("Knee"+q,Vector3(bend*2.,0,0))
	pose("Foot"+q,Vector3(angle-bend-.15*lift,-.078*s,0))
	# Shoe stays planted while the pelvis and fabric move above it.
	var parent_pose:=bones.get_bone_global_pose(indices["Knee"+q])
	var world:=Vector3(.094*s,.076+.067*lift,advance*gait+.46*sit)
	bones.set_bone_pose_position(indices["Foot"+q],parent_pose.affine_inverse()*world)
