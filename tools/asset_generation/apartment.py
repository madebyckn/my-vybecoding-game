from pathlib import Path
from math import *
import random as r

r.seed(73)
base=Path('scenes/apartment')
import ornaments as art
import household as hh
def rgb(h):return tuple(bytes.fromhex(h))
def vec(v):return 'Vector3('+', '.join(str(round(a,5)) for a in v)+')'
def col(h):return 'Color('+','.join(str(round(i/255,4)) for i in rgb(h))+',1)'
def pos(p):return 'position = '+vec(p)
def rot(a):return 'rotation = '+vec((0,a,0) if type(a)!=tuple else a)
def mat(m):return 'ExtResource("m'+str(m)+'")'
palette='32221b ad8447 232326 67332c 284838 ddcba4 365064 171921 754644 576370 ba9968 25313e 686052 957257 544746 9cb7ce'.split()
plates='oak malachite claret plaster ceramic walnut porcelain garden neva walnut brass walnut wine hide plaster hide walnut walnut plaster brass walnut plaster brass plaster plaster'.split()
r.seed(73)
for i in range(29):
 if i in (19,24):continue
 path=next((base/'materials').glob(f'{i:02}_*'))
 lines=['[gd_resource type="StandardMaterial3D" format=3]']
 if i<25:lines.append(f'[ext_resource type="Texture2D" path="res://assets/textures/atelier/{plates[i]}.png" id="1"]')
 lines+=['[resource]','texture_filter = 5','roughness = '+str({10:.47,12:.73,6:.36,4:.48,5:.64,13:.57}.get(i,.77))]
 if i<25:
  lines.append('albedo_texture = ExtResource("1")')
  if i not in (7,8):
   size={0:.43,1:.54,2:.51,3:.31,4:.54,5:.85,6:.84}.get(i,1)
   lines+=['uv1_triplanar = true','uv1_scale = '+vec([size]*3)]
  if i==10:lines.append('metallic = 0.56')
  if i==12:lines+=['rim_enabled = true','rim = 0.19']
  if i>=9 and i not in [10,12,13]:
   lines+=['albedo_color = '+col({9:'967471',11:'423637',14:'ffefdb',15:'95aada',16:'495369',17:'dfb79a',20:'716c83'}.get(i,palette[i-9]))]
 else:
  color=col(['ffc575','278764','c98829','accde2'][i-25])
  lines+=['albedo_color = '+color,'emission_enabled = true','emission = '+color,'emission_energy_multiplier = '+str([1.14,.49,.61,.31][i-25])]
 path.write_text('\n\n'.join(lines[:3])+'\n'+'\n'.join(lines[3:])+'\n')
def begin(name,kind='Node3D',extra=''):
 global nodes,res,ext,meshes
 nodes=[];res=[];ext={};meshes={}
 node(name,kind,None,extra)
def node(name,kind,parent='.',extra='',paths=''):
 head='type="'+kind+'"' if not kind.startswith('@') else 'instance=ExtResource("'+kind[1:]+'")'
 nodes.append('[node name="'+name+'" '+('parent="'+parent+'" ' if parent else '')+paths+head+']\n'+extra.strip())
def link(id,path,kind='PackedScene'):
 ext[id]=f'[ext_resource type="{kind}" path="res://{path}" id="{id}"]'
 return f'ExtResource("{id}")'
def save(path):
 body='\n\n'.join(res+nodes)
 if path=='window_exterior':
  body=body.replace('type="MeshInstance3D"]','type="MeshInstance3D"]\nlayers = 2')
 for i in range(33):
  if mat(i) in body:link('m'+str(i),next((base/'materials').glob(f'{i:02}_*')).as_posix(),'Material')
 (base/(path+'.tscn')).write_text('[gd_scene format=3]\n\n'+'\n'.join(ext.values())+'\n\n'+body.strip()+'\n')
def sub(t,s):
 key=(t,s)
 if key not in meshes:
  id='R'+str(len(res));meshes[key]='SubResource("'+id+'")';res.append('[sub_resource type="'+t+'" id="'+id+'"]\n'+s)
 return meshes[key]
def box(p,d,m=5,a=0,par='.',name='Detail',collision=False,shape='BoxMesh'):
 name+=str(len(nodes))
 data=pos(p)+'\n'+rot(a)+'\nmetadata/psx_disable = true\n'
 if collision:
  node(name,'CSGBox3D',par,data+'size = '+vec(d)+'\nuse_collision = true\nmaterial = '+mat(m));return
 spec='size = '+vec(d) if shape=='BoxMesh' else d
 mesh=sub(shape,'material = '+(mat(m) if type(m)==int else m)+'\n'+spec)
 node(name,'MeshInstance3D',par,data+("cast_shadow = 0\n" if m in [25,26] or par=="." and p[1]>3.1 and p[1]<3.9 else "")+'mesh = '+mesh)
def cyl(p,r,h,m=10,a=0,par='.',top=None,sides=12):
 box(p,f'top_radius = {r if top==None else top}\nbottom_radius = {r}\nheight = {h}\nradial_segments = {sides}\nrings = 1',m,a,par,'Turned',False,'CylinderMesh')
def hit(p,d,par='.'):
 node('Collision'+str(len(nodes)),'CollisionShape3D',par,pos(p)+'\nshape = '+sub('BoxShape3D','size = '+vec(d)))
def light(p,e,rad,c='ffab60',name='Light',shadow=False):
 node(name+str(len(nodes)),'OmniLight3D','.',pos(p)+'\nlight_color = '+col(c)+f'\nlight_energy = {e}\nomni_range = {rad}\nshadow_enabled = '+str(shadow).lower())
def prop(n,w,h,d):
 begin(n,'StaticBody3D');hit((0,h/2,0),(w,h,d))
def mount(key,parent='.'):
 for id,m in art.export(key):
  mesh=link(id,'assets/models/filigree/'+id+'.obj','ArrayMesh')
  node(id,'MeshInstance3D',parent,'metadata/psx_disable = true\ncast_shadow = 0\nmesh = '+mesh+'\nmaterial_override = '+mat(14 if m==33 else m))
def done(n):
 mount(n)
 save('props/prop_'+n)
def curve(n,p,d,m=5,a=0):
 mesh=link(n,'assets/models/profiles/'+n+'.obj','ArrayMesh')
 node(n.title()+str(len(nodes)),'MeshInstance3D','.',("cast_shadow = 0\n" if p[1]>3 else "")+pos(p)+'\n'+rot(a)+'\nscale = '+vec(tuple(v/2 for v in d))+'\nmetadata/psx_disable = true\nmesh = '+mesh+'\nmaterial_override = '+mat(m))
def label(p,title,a=0,size=.002):
 font=link('PT','assets/fonts/Serif.ttf','FontFile')
 node('Print'+str(len(nodes)),'Label3D','.',pos(p)+'\n'+rot(a)+f'\nfont = {font}\nfont_size = 40\noutline_size = 0\npixel_size = {size}\ntext = "{title}"\nmodulate = Color(0.16,0.09,0.04,1)')
def legs(x,z,h):
 for i in [-x,x]:
  for j in [-z,z]:
   curve("leg",(i,h/2,j),(.14,h,.14));cyl((i,.055,j),.05,.035)
exec(Path('tools/asset_generation/evening.py').read_text(encoding='utf8'))
face=(pi/2,0,0)
# Split the desktop and pedestals so neither fills the movable drawer slots.
begin('WritingDesk','StaticBody3D')
hit((0,.751,0),(2.12,.107,.948))
legs(.88,.31,.549)
curve("edge",(0,.76,0),(2.16,.1,1))
curve("edge",(0,.707,0),(2.09,.026,.96),10)
label((.55,.862,.1),"Записи",(-pi/2,0,0),.00092)
curve("vase",(-.34,.89,.24),(.1,.16,.1),11)
cyl((-.31,1.02,.24),.008,.29,10,(0,0,-.27))
box((0,.816,.08),(.88,.014,.56),13)
for i in [-.72,.72]:
 hit((i,.279,0),(.481,.558,.814))
 hit((i,.626,-.369),(.48,.137,.05))
 box((i,.626,-.369),(.48,.137,.05))
 box((i,.391,0),(.48,.334,.79))
 for side in [-1,1]:
  hit((i+.23*side,.626,0),(.028,.136,.79))
  box((i+.23*side,.626,0),(.028,.136,.79))
 drawer(1 if i>0 else -1)
 for j in range(2):
  y=.32+j*.16;curve('edge',(i,y,.41),(.445,.14,.05),9)
for i in range(5):box((.55,.82+i*.009,.09),(.29,.008,.37),14,.06*i)
box((.65,.845,-.25),(.41,.066,.24),12,-.1)
cyl((-.65,.84,-.19),.145,.052);cyl((-.65,1.04,-.19),.021,.4)
cyl((-.65,1.24,-.19),.115,.4,26,(0,0,pi/2),sides=24)
rename_last("EmeraldShade")
for i in [-.855,-.445]:cyl((i,1.24,-.19),.111,.018,10,(0,0,pi/2))
light((-.65,1.105,-.12),1.14,2.13,'ffca78','Banker',True)
rename_last('DeskGlow')
switch('DeskLamp',(-.65,1.21,-.19),'DeskGlow','EmeraldShade',(.438,.28,.258))
# A physician's tuning fork, looped stethoscope and an open notebook

art.sweep(11,lambda t:(.36+.21*cos(5.3*t),.849,-.258+.083*sin(5.3*t)),.009)
cyl((.57,.854,-.258),.043,.016,10)
for i in [-1,1]:
 art.tube(10,[(-.51,.825,.06),(-.51,.826,.151),(-.51+i*.026,.826,.19),(-.51+i*.026,.826,.33)],.006)
for j in range(6):
 art.sweep(9,lambda t:(.465+.167*t,.861,.114+.016*j+.004*sin(38*t+j)+.002*cos(93*t)),.0011,35)
hh.glasses(.51,.869,.182)
hh.book(.029,.836,-.127)
label((.55,.867,.035),"Дневник наблюдений",(-pi/2,0,0),.00048)
hh.bead(30,-.394,.862,-.241,.054)
art.tube(11,[(.318,.842,.105),(.245,.842,.272)],.008)
art.tube(10,[(.245,.842,.272),(.238,.842,.293)],[.008,.001])
art.desk()
done('desk')
for n,w in [('armchair',.9),('couch',2.18)]:
 prop(n.title(),w+.06,.85,.84);hit((0,1.071,-.282),(w-.13,.621,.32));legs(w/2-.1,.31,.32)
 box((0,.33,0),(w,.14,.82));
 for j in range(1 if w<1 else 3):
  width=(w-.18)/(1 if w<1 else 3)
  curve('velvet',((j-1)*width if w>1 else 0,.48,.03+.013*j),(width,.246,.77),12,(.03*j,0,.023*j))
 art.seat(w)

 for i in [-1,1]:
  x=i*(w/2-.065);curve('velvet',(x,.59,.02),(.22,.49,.86),12)
 done(n)
prop('Bookcase',1.8,3.12,.39)
box((0,1.55,-.17),(1.8,3.1,.06),9)
for x in [-.87,.87]:box((x,1.55,0),(.09,3.1,.42))
for j in range(8):
 y=.16+j*.41;box((0,y,0),(1.8,.055,.41))
 if j<7:
  for k in range(19):
   x=-.77+k*.085;h=r.uniform(.23,.35)
   box((x,y+.03+h/2,.03),(.079,h,.29),r.choice([9,12,13,15,17,20,23]))
   box((x,y+.09,.18),(.074,.012,.012),10)
   box((x,y+h-.026,.18),(.074,.009,.012),10)
box((0,3.12,0),(1.95,.14,.51))
for x in [-.84,.84]:
 cyl((x,1.55,.225),.053,2.91,5)
 for y in [.15,2.99]:cyl((x,y,.225),.078,.081,10)
curve('edge',(0,3.22,0),(2,.12,.56))
for i,title in enumerate(['Память','Психология','Сон','Восприятие','Медицина']):
 label((-.685+.34*i,1.965,.188),title,(0,0,pi/2),.00078)
art.bookcase()
done('bookshelf')

prop('LongcaseClock',.7,2.59,.51)
box((0,1.21,0),(.54,2.42,.4))
for y,h in [(.18,.36),(1.77,.1),(2.17,.65),(2.54,.1)]:box((0,y,0),(.72,h,.51))
box((0,1.06,.21),(.35,1.22,.03),16)
make_clock()
for rad,z,m in [(.29,.28,10),(.252,.305,14)]:cyl((0,2.17,z),rad,.035,m,face,sides=24)
for k in range(12):
 t=k*pi/6;label((.207*sin(t),2.17+.207*cos(t),.337),'XII I II III IV V VI VII VIII IX X XI'.split()[k],(0,0,-t),.00136)

curve('back',(0,2.51,0),(.76,.38,.52))
for x in [-.29,.29]:
 cyl((x,1.07,.23),.043,1.36,5)
 curve('vase',(x,2.73,0),(.12,.32,.12),10)
for x in [-.104,.104]:
 art.tube(10,[(x,1.715,.241),(x,1.25,.241)],.005)
 hh.lathe(10,x,1.11,.241,[(0,.021),(.018,.036),(.14,.036),(.155,.006)])

art.clock()
done('grandfather_clock')
prop('PorcelainStove',1.1,3.65,.97)
box((0,1.81,0),(1,3.6,.94),6)
for y in [.12,.27,1.43,1.55,3.36,3.5,3.62]:box((0,y,0),(1.17,.105,1.07),6)
for i in [-.43,.43]:cyl((i,2.46,.48),.06,1.73,14)
box((0,.86,.49),(.64,.71,.08),10);box((0,.86,.54),(.56,.62,.035),11)
for i in range(6):box((i*.079-.2,.82,.57),(.023,.38,.04),10)
done('tiled_stove')
begin('Landscape')
box((0,0,0),'size = Vector2(1.4, 0.93)',8,shape='QuadMesh')
for k,m in [(0,10),(.052,5),(.11,10)]:
 for i in [-1,1]:
  box((0,i*(.46+k),.02),(1.46+k*2,.06,.095),m)
  box((i*(.7+k),0,.02),(.06,.94+2*k,.095),m)
art.frame()
done('framed_painting')
begin('MedallionRug');box((0,.013,0),'size = Vector2(3.48, 2.35)',7,shape='PlaneMesh')
for j in [-1,1]:
 for i in range(87):
  u=-1.715+i*.0398
  art.tube(14,[(u,.014,j*1.163),(u+.012*sin(13*i),.009,j*(1.244+.012*sin(i)))],[.009,.004],4)
done('rug')
begin('Telephone','StaticBody3D')
nodes[0]+='script = '+link('phone','scripts/interaction/interactable_3d.gd','Script')+'\ntarget_id = "rotary_phone"\nprompt_text = "ACT_PHONE"'
hit((0,.155,0),(.45,.31,.34))
box((0,.064,0),(.42,.13,.32),11)
for y,rad,m in [(.144,.119,10),(.16,.062,16)]:cyl((0,y,.032),rad,.021,m)
for k in range(10):cyl((.092*cos(.58*k),.16,.032+.092*sin(.58*k)),.017,.016,11)
cyl((0,.275,-.105),.039,.39,11,(0,0,pi/2))
for x in [-.17,.17]:cyl((x,.222,-.105),.077,.15,11,top=.05)
done('rotary_phone')

begin('WindowExterior')
# Street and receding roofline
box((0,-8,-17),(66,.2,21),32)
for i in range(-4,5):
 x=-3+6*i;h=9+r.uniform(-1,1) if i else 6.3
 box((x,h/2-8,-19),(6,h,4),[18,20,21,23][i%4])
 for y in [-7,-4.5,-2,h-8]:box((x,y,-16.9),(6,.21,.38),22)
 for k in [-1,1]:
  box((x,h-7.35,-19+k*1.03),(6,.19,2.56),16,(k*.59,0,0))
 for j in range(4):
  y=-6.62+j*2.34
  if y>h-8.55:continue
  for a in [-2,0,2]:
   box((x+a,y,-16.94),(1,1.56,.08),25 if r.random()<.11 else 16)
   box((x+a,y,-16.86),(.06,1.56,.05),20)
   box((x+a,y+.87,-16.81),(1.36,.14,.3),22)
   box((x+a,y-.83,-16.81),(1.24,.13,.31),22)
   for side in [-1,1]:box((x+a+.53*side,y,-16.86),(.088,1.58,.16),21)
   box((x+a,y+.22,-16.86),(1,.07,.05),20)
 for k in [-1,1]:
  box((x+1.6*k,h-7.52,-17.48),(.72,.89,.69),20)
  box((x+1.6*k,h-7.5,-17.12),(.45,.56,.04),25 if i%3==0 else 16)
for x in range(-15,16,5):
 cyl((x,-5.6,-13),.09,4.8,16);cyl((x,-3,-13),.17,.51,25,top=.26,sides=6);cyl((x,-2.64,-13),.34,.22,16,top=.04)
 light((x,-3,-13),2,3.8)
# Portico, colonnade, gilded dome and lantern
x,z=-3,-32
box((x,-2.25,z),(14,9.5,9),20)
for j in range(10):
 u=x-6.3+j*1.4
 cyl((u,.09,z+5.4),.39,5.1,17,top=.32)
 cyl((u,2.53,z+5.4),.49,.33,14)
box((x,2.86,z+5),(14.7,.46,2.4),22)
for i in range(16):box((x,3.15+i*.113,z+5),(14.5-i*.89,.12,2.3),20)
for i in [-1,1]:
 box((x+3.66*i,4.13,z+5),(7.63,.2,2.64),14,(0,0,-i*.25))
 for k in [-1,1]:
  u=x+i*5.65;v=z+3*k
  cyl((u,4,v),.86,3.1,21,sides=8);cyl((u,5.89,v),1,.97,27,top=.18)
  cyl((u,6.72,v),.07,.86,10)
for y,rad,h,m in [(3.25,4.5,.77,22),(5.67,3.28,4.4,16),(7.85,4.26,.41,22),(8.19,3.94,.37,10)]:cyl((x,y,z),rad,h,m,sides=32)
for i in range(28):
 a=i*pi/14;cyl((x+3.78*sin(a),5.64,z+3.78*cos(a)),.251,4.1,14)
for i in range(9):
 a=i*pi/20;b=a+pi/20
 cyl((x,8.36+2*(sin(a)+sin(b)),z),3.79*cos(a),4*(sin(b)-sin(a)),27,top=3.79*cos(b),sides=24)
for y,rad,h,m in [(12.41,.83,.28,10),(12.99,.52,1,21),(13.59,.66,.34,27),(14.19,.058,1,27)]:cyl((x,y,z),rad,h,m)
box((x,14.36,z),(.61,.08,.08),27)
# Four enclosing courtyard walls
box((0,-10,9),(14,.2,9),32)
patina=link('Damp','shaders/courtyard_plaster.gdshader','Shader')
stucco=link('Stucco','assets/textures/atelier/plaster.png','Texture2D')
wet_wall=sub('ShaderMaterial','shader = '+patina+'\nshader_parameter/plaster = '+stucco)
# Keep the courtyard returns and their projecting courses beyond the rear wall at z=5.6.
for cx,cz,w,a in [(0,13,14,0),(-7,9.45,7.1,pi/2),(7,9.45,7.1,-pi/2),(0,5.92,14,pi)]:
 if a==pi:
  for y in [-5.1,9.1]:box((0,y,cz),(14,10,.23),3)
  for u in [-6.52,6.52]:box((u,2,cz),(1,4,.23),3)
  continue
 box((cx,2,cz),(w,24,.4),wet_wall,a)
 for j in range(7):
  y=-8+j*3.4
  box((cx,y-1.31,cz),(w,.17,.72),23,a)
  for i in range(4 if a else 7):
   u=(i-1.5)*1.75 if a else 1-w/2+i*2
   def pane(y,off,wide,tall,m):
    box((cx+u*cos(a)-off*sin(a),y,cz-u*sin(a)-off*cos(a)),(wide,tall,.08),m,a)
   pane(y,.24,1.09,1.84,25 if r.random()<.07 else 16)
   pane(y,.3,.065,1.84,23);pane(y+.28,.3,1.09,.085,23)
 for u in [-w/2+.31,w/2-.31]:cyl((cx+u*cos(a)-.4*sin(a),2,cz-u*sin(a)-.4*cos(a)),.114,24,16)
cyl((3.6,-6.65,12.32),.18,.33,28)
light((3.6,-6.7,12),4,5,'a2c9fd','Yard')
for i in range(24):
 a=i*pi/12
 art.sweep(10,lambda t:(-3+3.81*cos(t*1.43)*sin(a),8.36+4.04*sin(t*1.43),-32+3.81*cos(t*1.43)*cos(a)),.042)
node('CloudLight','DirectionalLight3D','.','rotation = Vector3(-0.43, 0.64, 0)\nlight_color = Color(0.65,0.76,0.98,1)\nlight_energy = 0.69\nlight_cull_mask = 2\nsky_mode = 1')
mount('cupola')
exec(Path('tools/asset_generation/city.py').read_text(encoding='utf8'))
save('window_exterior')

begin('Apartment')
nodes[0]+='metadata/psx_disable_children = true\nscript = '+link('night','scripts/core/apartment_atmosphere.gd','Script')
env=sub('Environment','''background_mode = 1
background_color = Color(0.078, 0.113, 0.174, 1)
ambient_light_source = 2
ambient_light_color = Color(0.59, 0.69, 0.88, 1)
ambient_light_energy = 0.194
fog_enabled = true
fog_light_color = Color(0.36, 0.47, 0.61, 1)
fog_light_energy = 0.43
fog_density = 0.016
ssao_enabled = true
ssao_radius = 0.62
ssao_intensity = 1.84
glow_enabled = true
glow_intensity = 0.42
glow_strength = 0.86
glow_hdr_threshold = 1.1
adjustment_enabled = true
adjustment_saturation = 0.83
adjustment_contrast = 1.055
volumetric_fog_enabled = true
volumetric_fog_density = 0.004
volumetric_fog_length = 16.0
volumetric_fog_detail_spread = 2.0
volumetric_fog_albedo = Color(0.63,0.71,0.84,1)
ssao_light_affect = 0.28
tonemap_mode = 2''')
node('Twilight','WorldEnvironment','.', 'environment = '+env)
def inst(name,path,p,a=0):
 link(name,'scenes/'+path+'.tscn')
 node(name,'@'+name,'.',pos(p)+'\n'+rot(a))
inst('Exterior','apartment/window_exterior',(0,0,0))
def floor(x,z,w,d,m):
 for y,t in [(-.1,m),(4.1,3)]:box((x,y,z),(w,.2,d),t,name='Slab',collision=True)
floor(0,-3,14.8,8.4,0);floor(-3,-7.77,5.4,1.14,0)
floor(0,3.4,14.8,4.4,4);floor(-9.9,0,5,4.5,0)
partitions=[]
def strip(x,z,w,a,m):
 partitions.append(((x,2,z),a,(w,4,.16)))
 box((x,2,z),(w,4,.16),m,a,name='Partition')
 for y,h,d,t in [(.48,.96,.185,5),(.09,.18,.26,9),(.96,.075,.24,5),(1.01,.03,.206,10),(3.81,.15,.23,14),(3.94,.12,.36,3)]:
  box((x,y,z),(w,h,d),t,a,name='Trim')
 for i in range(int(w/.7)):
  u=-w/2+.34+i*.7;box((x+u*cos(a),.52,z-u*sin(a)),(.047,.8,.206),9,a)
def wall(l,r,z,m=1):strip((l+r)/2,z,r-l,0,m)
def side(x,l,r,m=1):strip(x,(l+r)/2,r-l,pi/2,m)
side(-7.4,-7.2,-.6);side(-7.4,.6,5.6,2)
side(-12.4,-2.25,2.25)
for z in [-2.25,2.25]:wall(-12.4,-7.4,z)
side(7.4,-7.2,2.25);side(7.4,3.45,5.6,3)
for x in [-3,0,2.6]:side(x,1.2,5.6,4 if x!=0 else 3)
for l,b in [(-7.4,-3.5),(0,3.4)]:
 wall(l,b-.6,-1.2);wall(b+.6,l+7.4,-1.2)
side(0,-7.2,-4.7);side(0,-2.9,-1.2)
for l,b,u in [(-7.4,-4.5,-3),(-3,-1.5,0),(0,1.3,2.6),(2.6,4.25,7.4)]:
 wall(l,b-.6,1.2,2);wall(b+.6,u,1.2,2)
wall(-7.4,-5.64,-7.2);wall(-.36,1,-7.2);wall(5,7.4,-7.2)
for i in [-1,1]:strip(-3+2.32*i,-7.77,1.33,-i*1.06,1)
wall(-7.4,-5.1,5.6,2);wall(-3.9,-2.15,5.6,3);wall(-.85,3.27,5.6,3);wall(5.33,7.4,5.6,3)
rain=link('rain','shaders/rain_window.gdshader','Shader')
def window(x,z,w,b,h,frost=0):
 for y,t in [(b/2,b),((b+h+4)/2,4-b-h)]:box((x,y,z),(w,t,.19),3,name='Spandrel',collision=True)
 box((x,b,z),(w+.19,.095,.48),5)
 glass=sub('ShaderMaterial','shader = '+rain+'\nshader_parameter/frost = '+str(float(frost)))
 box((x,b+h/2,z),(w,h,.015),glass,name='Rain')
 guard='Guard'+str(len(nodes))
 node(guard,'StaticBody3D','.',pos((x,b+h/2,z)))
 hit((0,0,0),(w,h,.055),guard)
 count=4 if w>3 else 2
 study=x==-3
 for u in ([-2,-1.17,1.17,2] if study else [-w/2+i*w/count for i in range(count+1)]):
  box((x+u,b+h/2,z),(.076,h,.19),5)
 for y in ([b+.03,b+h] if study else [b+.03,b+h*.71,b+h]):box((x,y,z),(w,.084,.19),5)
 for i in [-1,1]:
  u=x+i*w/2
  box((u,2,z),(.16,3.88,.56),5)
  handle_x=x+1.17*i if study else x
  face_z=1 if z<0 else -1
  hh.bead(10,handle_x,1.76,z+.093*face_z,.042)
  art.sweep(10,lambda t:(handle_x+i*.101*sin(t*pi*.78),1.76-.17*t,z+face_z*(.09+.077*sin(t*pi/2))),.015)
  hh.bead(10,handle_x+i*.064,1.59,z+.167*face_z,.023)
 if w>3:
  art.window(x,z)
  for sign in [-1,1]:
   art.grid(31,[[(x+sign*(1.48+.36*u+.056*sin(6*v)),.62+v*3.02,z+.171+.046*sin(u*31+v*2)) for u in hh.np.linspace(-.5,.5,36)] for v in hh.np.linspace(0,1,17)],False)
   for t in range(8):
    art.sweep(10,lambda v:(x+sign*1.82+.059*cos(t*pi/4)*v,1.64-.21*v,z+.51+.059*sin(t*pi/4)*v),.006,6)
  cyl((x,3.72,z+.22),.034,4.6,10,(0,0,pi/2))
  for i in [-1,1]:
   curve('fold',(x+1.82*i,2,z+.28),(.88,3.4,.24),12)
   rename_last('Drape'+str(len(nodes)))
  hit((0,.34-b-h/2,.2),(2.38,.57,.235),guard)
  for j in range(20):curve('edge',(x-1.16+.12*j,.34,z+.2),(.1,.57,.24),11)
  for i in [-1,1]:
   cyl((x+i*1.82,1.9,z+.28),.181,.065,10)
window(-3,-8.34,4,.65,2.99);window(3,-7.2,4,.65,2.99)
window(-1.5,5.6,1.3,1.46,1.43,.94);window(4.3,5.6,2.06,.98,2.02)
mount('windows')
door_script=link('door','scripts/interaction/door_3d.gd','Script')
def door(name,x,z,a=0,angle=90,msg='',pair='',sign=1,opened=False):
 w=.9 if pair else 1.2
 # Offset the axis towards the opening face. Keep the original ornament coordinates
 # in leaf space, independent of the sign of the hinge or the direction of swing.
 inset=.061
 swing=copysign(.095,angle*sign)
 latch=.014 if pair else .058
 width=w-inset-latch
 frame=name+'Jambs'
 node(frame,'StaticBody3D','.',pos((x,0,z))+'\n'+rot(a))
 def at(t,y):return (x+t*cos(a),y,z-t*sin(a))
 box(at(0,3.25),(w,1.5,.18),2,a,name='Lintel',collision=True)
 box(at(0,2.55),(w+.14,.17,.3),5,a)
 for i in [-1,1]:
  if pair and i==sign:continue
  box(at(i*w/2,1.25),(.088,2.52,.28),5,a)
  hit((i*w/2,1.25,0),(.088,2.5,.28),frame)
  box((i*(w/2-.053),1.25,copysign(.084,swing)),(.028,2.5,.049),5,0,frame)
 px,_,pz=at(sign*(inset-w/2),0)
 s=pos((px-swing*sin(a),0,pz-swing*cos(a)))+'\n'+rot(a)+f'\nscript = {door_script}\ntarget_id = "{name}"\nopen_angle_deg = {angle}.0'
 if opened:s+='\nstarts_open = true'
 if pair:s+=f'\npaired_leaf = NodePath("../{pair}")'
 if msg:s+=f'\nis_locked = true\nlocked_message = "{msg}"\nprompt_text = "'+('ACT_LOOK' if name=='FrontDoor' else 'ACT_TRY')+'"'
 node(name,'StaticBody3D','.',s,'node_paths=PackedStringArray("paired_leaf") ' if pair else '')
 u=w/2*sign
 hit((sign*width/2,1.259,swing),(width,2.454,.085),name)
 hit((u-sign*inset,1.24,swing),(w-.23,2.32,.141),name)
 node('Leaf','Node3D',name,pos((-sign*inset,0,swing)))
 leaf=name+'/Leaf'
 box((sign*(inset+width/2),1.259,0),(width,2.454,.084),5,0,leaf)
 for y,h in [(.56,.76),(1.76,1.1)]:
  for k,m in [(0,9),(.063,5)]:box((u,y,0),(w-.23-2*k,h-2*k,.115+k*.36),m,0,leaf)
 for j in [-1,1]:
  box((sign*(w-.14),1.08,j*.062),(.09,.25,.042),10,0,leaf)
  cyl((sign*(w-.14),1.11,j*.112),.052,.087,10,face,leaf)
 box(at(0,.014),(w,.028,.29),5,a)
 for j in [-1,1]:
  cyl((sign*(w-.14),1.011,j*.086),.017,.024,16,face,leaf)
  box((u,2.33,j*.067),(w-.32,.025,.027),10,0,leaf)
 for j in [-1,1]:
  for cy,h in [(.56,.31),(1.76,.47)]:
   for sign2 in [-1,1]:
    art.tube(5,[(u+sign2*(w/2-.17),cy-h,j*.081),(u+sign2*(w/2-.17),cy+h,j*.081)],.018)
    art.tube(5,[(u-w/2+.17,cy+sign2*h,j*.081),(u+w/2-.17,cy+sign2*h,j*.081)],.018)
  for t in [-1,1]:
   art.ellipse(10,sign*(w-.14),1.08+t*.078,j*.087,.036,.039,.004)
  for y in [.48,1.72]:
   art.sprig(u,y,j*.083,w*.27,.105)
  art.sweep(10,lambda t:(sign*(w-.14-.17*t),1.11-.033*sin(t*pi),j*.152),.017)
 mount('Hinge'+('Single' if not pair else name),leaf)
 for y in [.34,1.94]:
  cyl((0,y,0),.035,.24,10,0,name)
  for h in [-.12,0,.12]:cyl((0,y+h,0),.041,.014,10,0,name)
 if name=='FrontDoor':
  cyl((u,1.6,0),.055,.19,10,face,leaf);cyl((u,1.6,0),.03,.2,16,face,leaf)
door('Study',-3.5,-1.2,opened=True)
door('Salon',3.4,-1.2)
door('EnfiladeSouth',0,-3.35,pi/2,-90,pair='EnfiladeNorth',opened=True)
door('EnfiladeNorth',0,-4.25,pi/2,90,pair='EnfiladeSouth',sign=-1,opened=True)
door('Bedroom',-7.4,0,pi/2,-90)
door('FrontDoor',-4.5,5.6,msg='ACT_ENTRY')
door('Bathroom',-1.5,1.2,angle=90)
door('Pantry',1.3,1.2,msg='ACT_STORE')
door('Kitchen',4.25,1.2,angle=-90)
door('BackStairs',7.4,2.85,pi/2,msg='ACT_STAIRS')

def furniture(n,x,z,a=0,y=0):inst(n.title().replace('_','')+str(len(nodes)),'apartment/props/prop_'+n,(x,y,z),a)
furniture('desk',-3.36,-5.14)
furniture('rotary_phone',-3.32,-4.87,0,.83)
furniture('armchair',-3.45,-6.34,0)
furniture('armchair',-4.64,-3.65,2.45)
furniture('rug',-3.22,-4.41)
furniture('bookshelf',-6.98,-5.79,pi/2)
furniture('tiled_stove',-6.66,-2.02,pi)
furniture('framed_painting',-7.23,-3.72,pi/2,2.19)
furniture('couch',6.75,-4.47,-pi/2)
furniture('armchair',2.02,-5.79,.68)
furniture('tiled_stove',6.64,-2.02,pi)
furniture('bookshelf',.39,-5.97,pi/2)
furniture('grandfather_clock',.63,-1.78,pi)
furniture('rug',3.23,-4.16,pi/2)
furniture('framed_painting',7.21,-4.47,-pi/2,2.26)
furniture('framed_painting',-.8,-1.05,0,2.16)
furniture('grandfather_clock',-6.92,2.12,pi/2)
for x,z in [(-2.49,2.93),(3.11,3.39)]:
 box((x,.464,z),(.69,.928,1.61),6 if x<0 else 5,name='Cabinet',collision=True)
 box((x,.9,z),(.76,.07,1.71),14)
 if x>0:
  for i in [-.34,.32]:cyl((x,.957,z+i),.179,.042,11)
for x,z,e,rad in [(-3,-3.65,2.65,5.6),(3,-4,2.92,5.8),(0,0,1.6,4.65),(4.72,3.15,2.47,4.32)]:
 for y,rr,m in [(3.97,.74,14),(3.93,.63,3),(3.9,.39,14),(3.86,.24,10)]:cyl((x,y,z),rr,.064,m,sides=32)
 cyl((x,3.68,z),.018,.64)
 cyl((x,3.36,z),.19,.15,10,top=.055)
 if z<0:art.chandelier(x,z)
 else:
  cyl((x,3.2,z),.143,.28,25,top=.094)
  rename_last(('Kitchen' if z>0 else 'Hall')+'Bulb')
 light((x,2.807,z),e*.75,rad*.83,'ffbc7d' if z<0 else ('accfed' if z>0 else 'e4aa6a'),'Pendant',True)
 if z>=0:
  name='Kitchen' if z>0 else 'Hall'
  rename_last(name+'Glow')
  u=5.12 if z>0 else 4.41
  v=1.374 if z>0 else -1.056
  box((u,1.35,v),(.146,.216,.044),9)
  cyl((u,1.35,v+.04),.046,.064,10,face)
  switch(name+'Switch',(u,1.35,v+.066),name+'Glow',name+'Bulb',size=(.182,.246,.096))
for x,z in [(-3,-7.84),(3,-6.75),(4.38,4.03),(-1.5,4)]:
 light((x,2.52,z),(.84 if x<0 else 1.23) if z>0 else 1.75,4.3,'86bbff','Skylight',True)
 if z<0:
  node('WindowBeam'+str(len(nodes)),'SpotLight3D','.',pos((x,3.35,z+.13))+'\nrotation = Vector3(-0.48, 3.05, 0)\nlight_color = Color(0.52,0.69,1,1)\nlight_energy = 2.7\nlight_volumetric_fog_energy = 14.0\nspot_range = 6.4\nspot_angle = 29.0\nshadow_enabled = true')
mount('interior')
exec(Path('tools/asset_generation/rooms.py').read_text(encoding='utf8'))
inst('Player','core/player',(-3.38,.06,-1.82))
link('hud','scenes/ui/debug_prompt_hud.tscn')
node('DebugPromptHUD','@hud','.','player = NodePath("../Player")','node_paths=PackedStringArray("player") ')
exec(Path('tools/asset_generation/salon.py').read_text(encoding='utf8'))
domestic()
save('apartment')
