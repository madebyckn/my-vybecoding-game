# Interior dressing, run by apartment.py
def block(x,z,w,h,d):
 name='Solid'+str(len(nodes))
 node(name,'StaticBody3D')
 hit((x,h/2,z),(w,h,d),name)
def table(x,z,w,d,h):
 block(x,z,w,h,d)
 curve('edge',(x,h-.04,z),(w,.09,d))
 for i in [-1,1]:
  for j in [-1,1]:curve('leg',(x+i*(w/2-.12),h/2,z+j*(d/2-.12)),(.135,h,.135))
def tea(x,y,z):
 cyl((x,y+.014,z),.126,.025,14)
 cyl((x,y+.08,z),.057,.11,6,top=.078)
 cyl((x,y+.137,z),.069,.008,9)
 cyl((x+.083,y+.086,z),.032,.02,10,face)
def lamp(x,y,z):
 curve('vase',(x,y+.18,z),(.225,.37,.225),13)
 cyl((x,y+.433,z),.23,.26,25,top=.147)
 light((x,y+.52,z),1.34,2.81)
def frame(x,y,z,title):
 box((x,y,z),(.86,.62,.055))
 box((x,y,z+.035),(.8,.56,.02),14)
 label((x,y,z+.055),title,0,.00152)
 for j in range(5):box((x,y-.09-.029*j,z+.054),(.46-j%2*.085,.005,.005),9)
# Practice
frame(-6.22,2.15,-7.062,'Андрей Воронцов')
furniture('grandfather_clock',-1,-6.75)
furniture('bookshelf',-6.98,-3.81,pi/2)
table(-5.73,-4.93,.68,.68,.58);tea(-5.74,.58,-4.94)
for i in range(4):box((-5.59,.61+.05*i,-5.1),(.22,.046,.27),13+i,.08*i)
# Reception
table(5.17,-4.41,.93,1.79,.49)
tea(5,.49,-4.31);curve('vase',(5.14,.7,-5),(.22,.42,.22),13)
box((5.15,.515,-3.96),(.45,.04,.31),14,.13)
label((5.15,.54,-3.96),'Санкт-Петербург',(-pi/2,.13,0),.00093)
table(6.65,-6.13,.72,.72,.74);lamp(6.65,.74,-6.13)
for z in [-6.86,-1.54]:
 for j in [0,.09]:box((3.7,.004,z+j),(6.9,.008,.044),5)
for x in [-5.94,5.98]:
 light((x,2.13,-.79),1.27,3.24)
 cyl((x,2.12,-.93),.114,.3,25,top=.17)
 cyl((x,1.86,-.93),.08,.21,10)
# Vestibule
table(-6.74,3.88,.77,1.66,.85);lamp(-6.77,.85,4.22)
curve('edge',(-7.22,1.95,3.83),(1.35,1.75,.11),10,pi/2)
curve('edge',(-7.15,1.95,3.83),(1.21,1.61,.084),18,pi/2)
cyl((-3.58,0.99,4.77),.06,1.98,5);cyl((-3.58,.07,4.77),.31,.14,5,top=.09)
for i in [-1,1]:cyl((-3.58+.16*i,1.82,4.77),.031,.48,10,(0,0,-i*.92))
curve('fold',(-3.75,1.22,4.74),(.49,1.38,.35),15)
# Private rooms
block(-10.44,-.81,2.07,.61,2.42)
curve('edge',(-10.44,.34,-.81),(2.11,.44,2.49))
curve('back',(-10.44,.86,-2.01),(2.28,1.51,.2))
curve('velvet',(-10.44,.61,-.81),(2.03,.38,2.36),14)
curve('velvet',(-10.44,.79,-.38),(2.18,.29,1.69),15)
curve('edge',(-10.44,.91,.16),(2.19,.15,.35),12)
for i in [-1,1]:curve('velvet',(-10.44+.48*i,.89,-1.58),(.95,.32,.59),14,.08*i)
table(-8.79,-1.72,.75,.72,.65);lamp(-8.79,.65,-1.72)
furniture('rug',-10,.86)
furniture('framed_painting',-10.44,-2.09,0,2.47)
furniture('bookshelf',-11.03,1.88,pi)
light((-10,2.8,0),2,5,'edbf95')
# Enamel bath and washstand
block(-1.47,4.72,2,.69,.95)
curve('basin',(-1.47,.49,4.72),(2.1,.69,1),14)
for x in [-2.22,-.72]:
 for z in [4.42,5.02]:curve('leg',(x,.13,z),(.12,.26,.12),10)
curve('basin',(-2.37,1.065,2.93),(.63,.25,.82),14)
for x,y,z in [(-2.53,1.22,2.93),(-2.39,.92,4.74),(3.92,1.17,5.24)]:
 cyl((x,y,z),.029,.38);cyl((x+.081,y+.19,z),.029,.21,10,(0,0,pi/2))
curve('edge',(-2.83,1.98,2.95),(.77,1.15,.1),10,pi/2)
curve('edge',(-2.77,1.98,2.95),(.71,1.07,.06),18,pi/2)
light((-1.52,3,3),2.36,4,'c0dcff')
# Kitchen
table(5.89,3.93,1.46,.95,.81);tea(5.49,.81,3.87)
curve('vase',(6.2,1.02,4.05),(.28,.42,.28),6)
for x in [5.44,6.31]:table(x,3.09,.46,.45,.47)
box((4.08,.38,5.11),(1.64,.76,.65),5,collision=True)
curve('basin',(4.08,.94,5.11),(1.04,.27,.6),14)
for j in range(2):
 box((2.95,1.65+j*.48,3.38),(.48,.055,1.88))
 for i in range(5):curve('vase',(2.99,1.81+j*.48,2.75+i*.319),(.171,.27,.171),[14,13,17][(i+j)%3])
curve('vase',(3.1,1.14,3.15),(.3,.34,.3),11)
cyl((3.1,1.32,3.15),.1,.036)

# Brass rails, paired casings, inset ceiling lines
for center in [-3.7,3.7]:
 for margin in [.31,.43]:
  for sign in [-1,1]:
   box((center,3.973,-4.2+sign*(3-margin)),(7.4-2*margin,.044,.058),14)
   box((center+sign*(3.7-margin),3.973,-4.2),(.058,.044,6-2*margin),14)
for x,z in [(-3.5,-1.2),(3.4,-1.2),(-4.5,5.6),(1.3,1.2),(-1.5,1.2),(4.25,1.2)]:
 for i in [-1,1]:
  box((x+i*.68,1.28,z),(.103,2.56,.264),5)
  box((x+i*.65,1.28,z),(.018,2.56,.282),10)
  box((x+i*.68,2.5,z),(.174,.17,.31),5)
 box((x,2.68,z),(1.62,.092,.35),5)
for i in [-1,1]:
 for z in [-4.82,-2.78]:
  cyl((i*.14,1.28,z),.098,2.56,5)
  for y in [.16,2.45,2.54]:cyl((i*.14,y,z),.132,.078,10)
 box((i*.14,2.72,-3.8),(.25,.22,2.44),5)
 box((i*.14,2.86,-3.8),(.33,.069,2.57),10)
# Additional street and courtyard details
for x in [3,8]:
 for j in range(4):
  cyl((x,1.95+j*.22,-19),.22,.25,17)
for x in [-3,2]:
 cyl((x,1,12.5),.075,20,11)

# Salon herbarium and a matching pair of brass candlesticks
for i in range(11):
 a=i*2.4
 x,z=5.14,-5
 dx,dz=.192*cos(a),.16*sin(a)
 y=1.15+.156*sin(5*a)
 art.tube(13,[(x,.824,z),(x,.92,z),(x+dx,y,z+dz)],.005)
 for j in range(5):
  b=j*2*pi/5
  art.tube(10,[(x+dx,y,z+dz),(x+dx+.022*cos(b),y+.014,z+dz+.022*sin(b)),(x+dx+.05*cos(b),y+.023,z+dz+.05*sin(b))],[.003,.016,.002],5)
for x,z,h in [(5.33,-4.62,.49),(-6.61,3.43,.85)]:
 curve('leg',(x,h+.127,z),(.103,.26,.103),10)
 cyl((x,h+.02,z),.09,.025,10)
 cyl((x,h+.33,z),.027,.19,14)
# Repoussé mirror frame
for x,y,z,w,h in [(-7.088,1.95,3.83,.6,.811),(-2.73,1.98,2.95,.36,.542)]:
 for j in [-1,1]:
  art.sweep(10,lambda t:(x,y+h*(1+.046*cos(t*pi*16))*sin(2*pi*t),z+w*(1+.046*cos(t*pi*16))*cos(2*pi*t)),.026,96)
  art.sweep(10,lambda t:(x,y+h+.156*sin(pi*t),z+j*.313*t),.019)
for x,y,z in [(6.65,.74,-6.13),(-6.77,.85,4.22),(-8.79,.65,-1.72)]:
 for i in range(12):
  a=pi*i/6
  art.sweep(10,lambda t:(x+(.236-.08*t)*cos(a),y+.302+.256*t,z+(.236-.08*t)*sin(a)),.006,4)
 for h,rad in [(.31,.23),(.56,.15)]:
  art.sweep(10,lambda t:(x+rad*cos(t*2*pi),y+h,z+rad*sin(t*2*pi)),.011,36)
# Cornice beads, pilaster capitals and brass floral cartouches
for x,z in [(-3.5,-1.2),(3.4,-1.2),(-4.5,5.6),(1.3,1.2),(-1.5,1.2),(4.25,1.2)]:
 for j in [-1,1]:
  art.sprig(x,2.676,z+j*.183,.53,.16)
  for side in [-1,1]:
   art.ellipse(10,x+side*.68,2.49,z+j*.157,.057,.057)
# Soft motes in window light
dust=sub("ParticleProcessMaterial", """emission_shape = 3
emission_box_extents = Vector3(1.7, 1.24, 0.92)
direction = Vector3(0, 1, 0)
spread = 68.0
initial_velocity_min = 0.03
initial_velocity_max = 0.09
gravity = Vector3(0.003, -0.008, 0.002)
scale_min = 0.35
scale_max = 1.0""")
glint=sub('StandardMaterial3D','transparency = 1\nshading_mode = 0\nbillboard_mode = 1\nalbedo_color = Color(0.95,0.86,0.69,0.26)')
fleck=sub('QuadMesh','material = '+glint+'\nsize = Vector2(0.006,0.006)')
for x in [-3,3]:
 node('Motes'+str(len(nodes)),'GPUParticles3D','.',pos((x,1.99,-5.73))+'\namount = 75\nlifetime = 9.0\npreprocess = 6.0\nvisibility_aabb = AABB(-3,-2,-2,6,4,4)\nprocess_material = '+dust+'\ndraw_pass_1 = '+fleck)
# Framed silver prints and chased porcelain washstand trim
print_material=sub('StandardMaterial3D','albedo_texture = '+link('Sepia','assets/textures/atelier/embankment.png','Texture2D')+'\ntexture_filter = 5')
for x,y,z,angle in [(-8.36,1.89,-2.12,0),(-7.24,2.11,2.82,pi/2),(4.93,1.82,-1.052,0)]:
 box((x,y,z),(.67,.49,.07),5,angle)
 for depth,width,height,m in [(.04,.617,.443,10),(.05,.592,.42,14),(.061,.53,.35,print_material)]:
  box((x+depth*sin(angle),y,z+depth*cos(angle)),f'size = Vector2({width}, {height})',m,angle,shape='QuadMesh')
for x,y,z,w,d in [(-1.47,.832,4.72,1.024,.485),(-2.37,1.187,2.93,.307,.399),(4.08,1.072,5.11,.509,.293)]:
 def signed(a):return (1 if a>=0 else -1)*abs(a)**.85
 art.sweep(10,lambda t:(x+w*signed(cos(2*pi*t)),y,z+d*signed(sin(2*pi*t))),.012,56)
for x,z in [(6.18,3.68),(5.38,-4.18)]:
 cyl((x,.83 if z>0 else .51,z),.139,.024,14)
# Small wall panels and ceiling tracery around the reception rooms
for center in [-3.7,3.7]:
 for i in [-1,1]:
  for j in [-1,1]:
   for rad in [.31,.41]:
    art.sweep(14,lambda t:(center+i*(3.26-rad*cos(t*pi/2)),3.949,-4.2+j*(2.56-rad*sin(t*pi/2))),.024)
for x in [-6.31,-3.12,-.13,6.13]:
 for y in [.22,.811]:box((x,y,1.09),(1.1,.036,.033),5)
 for i in [-1,1]:box((x+i*.535,.515,1.09),(.036,.597,.033),5)
