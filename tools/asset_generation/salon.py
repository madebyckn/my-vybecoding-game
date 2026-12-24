"""Accessories at the writing table, salon, private hall and windows."""
# Chess problem left on the low table
cx,cz=5.129,-3.986
curve('edge',(cx,.527,cz),(.55,.061,.55),5,.0)
for i in range(8):
 for j in range(8):
  x=cx+.059*(i-3.5);z=cz+.059*(j-3.5)
  box((x,.561,z),(.059,.009,.059),14 if (i+j)%2 else 9)
  if j in (0,1,6,7):
   m=14 if j<2 else 11
   if j in (1,6):
    z+=.059*(1 if j==1 else -1)*int(i in (3,4))
    h=.046
   else:h=[.055,.065,.072,.087,.095,.072,.065,.055][i]
   hh.lathe(m,x,.566,z,[(0,.02),(.007,.021),(.013,.016),(h*.69,.007),(h*.83,.014),(h,.008)],10)
   hh.bead(m,x,.566+h,z,.011)
   if h>.08:art.tube(10,[(x,.566+h,z),(x,.59+h,z)],.003)
   if h==.055:hh.ring(m,x,.566+h,z,.012,.005)
# Globe with engraved graticule
x,z=-1.03,-5.372
block(x,z,.61,.705,.61)
node('GlobeBody','StaticBody3D')
node('Sphere','CollisionShape3D','GlobeBody',pos((x,1.118,z))+'\nshape = '+sub('SphereShape3D','radius = 0.399'))
hh.lathe(5,x,0,z,[(0,.32),(.073,.32),(.15,.107),(.21,.134),(.59,.059),(.67,.182),(.702,.16)])
hh.bead(13,x,1.118,z,.363)
for i in range(1,8):
 a=i*pi/8
 hh.ring(10,x,1.118+.366*cos(a),z,.366*sin(a),.003)
for i in range(6):
 a=i*pi/6
 art.sweep(10,lambda t:(x+.366*sin(a)*cos(t*2*pi),1.118+.366*sin(t*2*pi),z+.366*cos(a)*cos(t*2*pi)),.002,36)
art.ellipse(10,x,1.118,z,.413,.413,.021)
hh.ring(5,x,1.118,z,.431,.023)
for i in range(4):
 a=pi*i/2
 def continent(t,q):
  b=a+.53*t*(.21+.52*cos(q*2)+.14*sin(15*q))+q*.25
  v=q+.24*sin(a)+.06*cos(12*t)
  return x+.37*sin(b)*cos(v),1.118+.37*sin(v),z+.37*cos(b)*cos(v)
 art.grid(22,[[continent(t,q) for t in hh.np.linspace(-1,1,23)] for q in hh.np.linspace(-.68,.71,29)],False)
# Mantel porcelain birds
for x,z,base_y in [(-6.72,3.887,.85),(6.72,-5.944,.74)]:
 hh.lathe(10,x,base_y,z,[(0,.094),(.04,.089),(.045,.002)])
 hh.bead(14,x,base_y+.112,z,.075,.093)
 art.sweep(14,lambda t:(x+.084*sin(t*3),base_y+.13+.161*t,z),.021)
 hh.bead(14,x,base_y+.29,z,.037)
 art.tube(10,[(x,base_y+.29,z),(x-.081,base_y+.28,z)],[.021,.001])
# Hall coat sleeves, embossed cuffs and personal effects
for s in [-1,1]:
 art.tube(15,[(-3.75+s*.14,1.823,4.76),(-3.75+s*.261,1.53,4.699),(-3.75+s*.193,1.124,4.59)],[.097,.075,.061],12)
 hh.ring(10,-3.75+s*.193,1.138,4.59,.067,.006)
curve('edge',(-6.626,.935,3.629),(.293,.152,.226),5)
curve('edge',(-6.626,1.026,3.629),(.309,.044,.244),10)
for x in [-5.53,5.61]:
 for j in range(2):
  y=1.87+.536*j
  box((x,y,-1.056),(.639,.49,.042),5)
  box((x,y,-1.026),(.571,.414,.022),10)
  box((x,y,-1.01),'size = Vector2(0.535,0.377)',print_material if j else 8,shape='QuadMesh')
for x in [-3,3]:
 for s in [-1,1]:
  for i in range(3):
   art.sweep(14,lambda t:(x+3.1*s-.35*s*cos(t*pi/2),3.929,-6.61+i*.061-.294*sin(pi*t/2)),.018)
mount('Salon')
