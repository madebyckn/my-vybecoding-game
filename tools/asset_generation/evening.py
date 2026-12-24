"""Author movable fixtures and room accents with local hinge and stem origins."""
def rename_last(name):
 current=nodes[-1].split('"')[1]
 nodes[-1]=nodes[-1].replace('name="'+current+'"','name="'+name+'"',1)

def shader_resource(key,parameters=''):
 ref=link(key,'shaders/'+key+'.gdshader','Shader')
 return sub('ShaderMaterial','shader = '+ref+'\n'+parameters)

def control(name,p,kind,params='',origin=(0,0,0),size=(.25,.25,.25)):
 script=link('household','scripts/interaction/household_control.gd','Script')
 node(name,'StaticBody3D','.',pos(p)+f'\nscript = {script}\ntarget_id = "{name}"\nkind = {kind}\n'+params)
 hit(origin,size,name)

def switch(name,p,lamp,shade='',size=(.29,.29,.29)):
 params='active = true\nlamp_path = NodePath("../'+lamp+'")'
 if shade:params+='\nshade_path = NodePath("../'+shade+'")'
 control(name,p,0,params,size=size)

def tap_switch(name,x,y,z,s,h):
 control(name,(x,y,z),1,origin=(0,.135,.09*s),size=(.324,.32,.328))
 node('Valve','Node3D',name,pos((.085,.145,0)))
 box((0,0,0),(.119,.025,.026),14,0,name+'/Valve')
 cyl((0,.14-h/2,.212*s),.009,h,shader_resource('stream'),0,name)
 rename_last('Stream')
 nodes[-1]+='\nscale = Vector3(0.001, 1, 0.001)\ncast_shadow = 0'

def cupboard(name,x,y,z,w,h,sign=1):
 control(name,(x,y,z),3,'travel = '+str(-sign*90.0),origin=(sign*w*.5,0,.008),size=(w,h,.073))
 box((sign*w*.5,0,0),(w,h,.053),5,0,name)
 box((sign*w*.5,0,.029),(w-.112,h-.139,.026),9,0,name)
 for i in [-1,1]:
  box((sign*w*.5,i*(h*.5-.071),.05),(w-.098,.014,.012),10,0,name)
  cyl((0,i*h*.32,0),.025,.111,10,0,name)
 hit((sign*(w-.082),-.11,.074),(.063,.063,.066),name)
 cyl((sign*(w-.082),-.11,.071),.032,.067,10,face,name)

def make_clock():
 nodes[0]+='script = '+link('clock','scripts/core/evening_clock.gd','Script')
 node('Pendulum','Node3D','.',pos((0,1.695,.26)))
 cyl((0,-.47,0),.014,.954,10,0,'Pendulum')
 for rad,z,m in [(.149,.01,10),(.117,.04,9),(.089,.055,10)]:
  cyl((0,-.944,z),rad,.035,m,face,'Pendulum',sides=32)
 for name,length,width,z in [('Hour',.119,.023,.345),('Minute',.174,.012,.357)]:
  node(name,'Node3D','.',pos((0,2.17,z)))
  box((0,length*.41,0),(width,length*1.2,.008),11,0,name)
  cyl((0,length*.77,0),width,.013,11,face,name)
 cyl((0,2.17,.365),.018,.026,10,face)

def drawer(s):
 x=.72*s
 name='EastDrawer' if s>0 else 'WestDrawer'
 control(name,(x,.627,.414),2,'travel = 0.316',origin=(0,0,.018),size=(.452,.124,.062))
 # Closed rear rail, side walls, floor and handle share the sliding body's origin.
 hit((0,-.049,-.173),(.414,.018,.346),name)
 hit((0,0,-.337),(.409,.11,.019),name)
 hit((0,0,.07),(.203,.035,.049),name)
 box((0,0,-.337),(.412,.11,.019),5,0,name)
 box((0,0,.012),(.452,.124,.05),5,0,name)
 box((0,0,.041),(.387,.107,.014),9,0,name)
 box((0,-.049,-.173),(.414,.018,.346),9,0,name)
 for i in [-1,1]:
  hit((i*.202,0,-.17),(.019,.112,.333),name)
  box((i*.202,0,-.17),(.019,.112,.333),5,0,name)
  cyl((i*.095,0,.064),.021,.042,10,face,name)
 box((0,0,.082),(.199,.016,.017),10,0,name)
 box((0,-.028,-.147),(.24,.024,.157),14,.08,name)
 art.sprig(0,-.047,.051,.163,.021)
 mount('DrawerScroll',name)

def incense(p):
 box(p,'size = Vector2(0.185, 0.29)',shader_resource('vapour'),name='TeaSteam',shape='QuadMesh')
 nodes[-1]+='\ncast_shadow = 0\nvisibility_range_end = 6.0'

def domestic():
 # Hidden carcass and interior shelves stay still as the door opens.
 for name,x,y,z,w,h in [('Larder',6.43,2.13,1.647,1.48,1.41),('Apothecary',-.523,1.94,1.612,.56,.93)]:
  # The fixed case ends behind the hinge plane. Keep the opening hollow.
  case=name+'Case'
  node(case,'StaticBody3D')
  hit((x,y,z-.274),(w,h,.053),case)
  box((x,y,z-.274),(w,h,.053),9)
  for s in [-1,1]:
   hit((x+s*w/2,y,z-.132),(.055,h,.342),case)
   hit((x,y+s*h*.5,z-.118),(w+.11,.08,.39),case)
   box((x+s*w/2,y,z-.132),(.055,h,.342))
   curve('edge',(x,y+s*h*.5,z-.118),(w+.11,.08,.39))
   cupboard(name+('Left' if s<0 else 'Right'),x+s*w/2,y,z+.083,w/2-.006,h-.102,-s)
  for j in range(2):
   row=y-h*.5+.04+j*h*.454
   if j:
    hit((x,row,z-.121),(w-.055,.033,.305),case)
    box((x,row,z-.121),(w-.055,.033,.305))
   else:row-=.0165
   for k in range(5):hh.bottle(x+(w-.089)*(k-2)/5,row+.018,z-.084,(.099 if w<1 else .177)+.039*((k+j)%3),[14,30,13][(k+j)%3])
 # Insulated ice chest, consistent with the undated setting.
 block(6.88,4.999,.768,1.672,.812)
 curve('edge',(6.88,.836,4.999),(.774,1.666,.81),13)
 for y,h in [(.53,.92),(1.319,.554)]:
  curve('edge',(6.88,y,4.595),(.716,h,.089),15)
  art.tube(10,[(6.61,y-.152,4.51),(6.61,y+.152,4.51)],.019)
  for j in [-1,1]:art.tube(10,[(6.61,y+j*.152,4.51),(6.61,y+j*.152,4.57)],.017)
 for x in [5.44,6.31]:
  for i in [-1,1]:
   u=x+i*.171
   art.sweep(5,lambda t:(u,.35+t*.666,2.932-.073*t*t),.029)
   hh.bead(10,u,1.027,2.859,.033)
  for y in [.743,.962]:
   art.sweep(5,lambda t:(x+.182*cos(t*pi),y+.061*sin(t*pi),2.885-.029*sin(t*pi)),.033)
  for k in [-1,0,1]:art.tube(5,[(x+.073*k,.77,2.86),(x+.073*k,1,2.85)],.016)
 # Ladles and slotted spoons beside the cooker.
 art.tube(10,[(2.945,1.528,2.64),(2.945,1.528,4.042)],.015)
 for i in range(5):
  z=2.81+i*.265
  art.ellipse(10,2.974,1.514,z,.037,.054,.007)
  art.tube(10,[(3,1.505,z),(3.032,1.278,z)],.009)
  curve('velvet',(3.035,1.226,z),(.036,.139,.092),10 if i%2 else 14)
 for x in [3.46,5.145]:
  curve('fold',(x,2.08,5.384),(.504,2.322,.175),13)
 art.tube(10,[(3.132,3.248,5.34),(5.52,3.248,5.34)],.024)
 # Fruit, bread basket, painted wall clock.
 hh.lathe(6,5.694,.821,4.316,[(0,.046),(.081,.118),(.088,.115),(.024,.047),(.022,.002)])
 for i in range(4):
  u=5.694+.061*cos(i*1.57)
  v=4.305+.057*sin(i*1.57)
  hh.bead(12 if i%2 else 22,u,.934,v,.044,.047)
  art.tube(5,[(u,.976,v),(u+.011,.997,v)],.003)
  hh.bead(13,u-.009,.98,v,.013,.006)
 for i in range(6):hh.ring(17,6.342,.863+i*.012,3.918,.15+.005*i,.007,1.51)
 for i in range(20):
  a=2*pi*i/20
  art.tube(5,[(6.342+.15*cos(a),.857,3.918+.23*sin(a)),(6.342+.172*cos(a),.939,3.918+.26*sin(a))],.006)
 for rad,z,m in [(.305,1.39,5),(.271,1.441,10),(.246,1.458,14)]:cyl((5.128,2.418,z),rad,.052,m,face,sides=32)
 for i in range(12):
  t=i*pi/6
  label((5.128+.202*sin(t),2.418+.202*cos(t),1.491),str(i or 12),0,.00142)
 for name,length in [('Hour',.12),('Minute',.176)]:
  node(name,'Node3D','.',pos((5.128,2.418,1.501)))
  box((0,length/2,0),(.016,length,.011),11,0,name)
 # Towel rail and spice rack along the service wall.
 art.tube(10,[(5.51,1.61,5.358),(6.46,1.61,5.358)],.021)
 for x in [5.51,6.46]:art.tube(10,[(x,1.61,5.358),(x,1.61,5.53)],.024)
 hh.fabric(5.87,.939,5.31,-.424,.688,14)
 hh.fabric(6.257,1.134,5.31,-.24,.482,15)
 for h in [1.919,2.369]:
  curve('edge',(5.94,h,5.387),(1.058,.057,.281))
  for k in range(6):
   x=5.499+.173*k
   hh.lathe(6 if k%2 else 30,x,h+.032,5.379,[(0,.067),(.136,.069),(.173,.049)])
   cyl((x,h+.222,5.379),.057,.042,10)
   hh.ring(10,x,h+.091,5.379,.07,.004)
 for x in [5.493,6.387]:
  art.tube(5,[(x,1.763,5.492),(x,1.886,5.314),(x,2.409,5.314)],.023)
 # Bath alcove
 for x in [-1.16,-.75]:
  curve('fold',(x,2.011,4.143),(.65,2.816,.185),15)
  for i in range(5):art.ellipse(10,x-.22+i*.109,3.452,4.143,.042,.08,.008)
 art.tube(10,[(-2.856,3.503,4.143),(-.166,3.503,4.143)],.021)
 for h in [1.165,1.26,2.24]:
  box((-.109,h,3.36),(.055,.026,4.066),10)
 for z in [1.82,2.68,3.56,4.46,5.08]:
  box((-.108,1.751,z),(.048,.896,.564),6)
  for h in [1.344,2.158]:box((-.141,h,z),(.028,.025,.49),10)
 for x in [-2.23,-.712]:
  cyl((x,2.393,5.33),.113,.283,25,top=.078)
  light((x,2.35,5.123),.235,1.64,'ffdfac',shadow=True)
 for x in [-2.16,-.84]:
  for h in [.12,.77]:art.tube(11,[(x-.329,h,5.36),(x+.329,h,5.36)],.026)
  for k in range(7):art.ellipse(11,x+(k-3)*.094,.452,5.328,.044,.322,.022)
 for x,z,w in [(-1.5,5.42,2.77),(6.205,1.341,1.968)]:
  box((x,.72,z),(w,1.371,.029),4)
  for y in [.171,1.271,1.365]:box((x,y,z),(w,.028,.049),10)
 for x,z,w,d in [(4.563,2.407,1.063,1.886),(-1.352,3.442,1.201,.772)]:
  box((x,.014,z),f'size = Vector2({w}, {d})',7,shape='PlaneMesh')
 tap_switch('KitchenTap',4.085,1.04,5.376,-1,.271)
 tap_switch('BasinTap',-2.37,1.124,2.55,1,.239)
 tap_switch('TubTap',-2.181,.79,5.049,-1,.556)
 incense((5.49,1.052,3.87))
 incense((4.909,.732,-4.49))
 incense((-5.857,.822,-4.824))
 cyl((5.52,.066,-1.986),.212,.12,10,top=.102)
 cyl((5.52,.81,-1.986),.028,1.45,10)
 for h in [.18,1.24,1.34]:hh.bead(10,5.52,h,-1.986,.053)
 cyl((5.52,1.594,-1.986),.315,.393,25,top=.166)
 rename_last('FloorShade')
 light((5.52,1.368,-1.986),1.22,2.55,'ffb261','Floor',True)
 rename_last('FloorGlow')
 switch('FloorLamp',(5.52,1.525,-1.986),'FloorGlow','FloorShade',(.55,.555,.55))
 block(5.52,-1.986,.28,1.23,.28)
 mount('Domestic')

 # Solid boxes also stop a ray starting inside a wall. Keep the occluder
 # slightly inside the same partition, away from jambs and bay corners.
 node('WallBodies','StaticBody3D')
 for center,angle,size in partitions:
  transform=pos(center)+'\n'+rot(angle)
  shape=sub('BoxShape3D','size = '+vec(size))
  node('WallShape'+str(len(nodes)),'CollisionShape3D','WallBodies',transform+'\nshape = '+shape)
  core=tuple(d-.08 for d in size)
  bounds=sub('BoxOccluder3D','size = '+vec(core))
  node('Occlusion'+str(len(nodes)),'OccluderInstance3D','.',transform+'\noccluder = '+bounds)
