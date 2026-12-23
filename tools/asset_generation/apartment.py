from pathlib import Path
from math import *
import random as r
from PIL import Image, ImageDraw
r.seed(73)
base=Path('scenes/apartment')
tex=Path('assets/textures/psx')
for p in (base/'props',tex,base/'materials'): p.mkdir(parents=True,exist_ok=True)
names='parquet_herringbone wallpaper_spb_green wallpaper_corridor plaster_worn tile_bathroom wood_dark_walnut stove_tiles_white rug_vintage dusk'.split()
def rgb(h):return tuple(bytes.fromhex(h))
for n,h in enumerate('935938 445949 673939 b1a38b 8f9992 75432c d5cbb3 842932 576377'.split()):
 im=Image.new('RGB',(256,256),rgb(h)); d=ImageDraw.Draw(im)
 for y in range(256):
  for x in range(256):
   a,b=x%64,y%64
   v=0
   if n==0:
    u,w=(x+y)%256,(x-y)%256
    if (u//16-w//16)%8>=4:u,w=w,(u+16)%256
    v=sin(w*6+sin(u*pi/32))*9+((w//16*37+((u//16-w//16)%16)//8*13)%46)-21
    if w%16<2 or (u-w//16*16)%256<2 or (u-w//16*16)%128<2:v=-46
   if n==1:
    t=abs((a+32*(y//64))%64-32)
    v=18 if abs(t-13-8*cos(b*pi/32))<1.7 or t<2 or (t-6)**2+(b-29)**2*.42<21 or (t-9)**2+(b-44)**2<10 else -3
   if n==2:v=19 if a in (2,5,28,31) else (-18 if a<32 else 0)
   if n in [4,6]:
    v=-58 if min(a,b)<3 else (24 if min(a,b)<6 else -18 if max(a,b)>60 else 0)
    if n==4 and abs(a-32)+abs(b-32)<10:v=-46
    if n==6 and (abs(max(abs(a-32),abs(b-32))-21)<1 or abs(hypot(a-32,b-32)-12)<1):v=-25
   if n==5:v=sin(.2454369*x+sin(y*pi/128)+2*sin(x*pi/32))*14+sin(x*pi/4+sin(y*pi/64))*7
   if n==7:
    t=abs(a-32)+abs(b-32);edge=min(x,y,255-x,255-y)
    if edge in [3,6,21,24] or t in [9,10,24,26,30,31] or (edge<19 and (x+y)%8<3):im.putpixel((x,y),rgb('c49359'))
    elif t<22 or edge<18:im.putpixel((x,y),rgb('343639'))
   c=im.getpixel((x,y));im.putpixel((x,y),tuple(int(k+v) for k in c))
 if n==3:
  for j in range(24):
   x,y=r.randrange(256),r.randrange(256)
   for k in range(30):
    x+=r.choice([-1,0,1]);y+=r.randrange(2);d.point((x%256,y%256),'#807465')
 if n==8:
  d.ellipse((144,48,180,84),'#ccab77')
  for i in range(3):
   for x in range(256):
    y=int(115+i*34+15*sin(x*.034+i)+r.random()*9)
    d.line((x,y,x,256),['#384856','#242c3a','#181822'][i])
  for x in [21,39,60,202,221]:
   y=r.randrange(25,118);d.polygon([(x,y),(x-15,203),(x+14,203)],'#141620')
 noise=Image.new('L',(16,16));noise.putdata([r.randint(105,150) for _ in range(256)])
 for j in range(16):
  noise.putpixel((15,j),noise.getpixel((0,j)));noise.putpixel((j,15),noise.getpixel((j,0)))
 noise=noise.resize(im.size,Image.Resampling.BICUBIC)
 for y in range(256):
  for x in range(256):
   v=r.gauss(0,6)+noise.getpixel((x,y))-128
   im.putpixel((x,y),tuple(max(0,min(255,int(k+v)//4*4)) for k in im.getpixel((x,y))))
 im.save(tex/(names[n]+'.png'))

def vec(v):return 'Vector3('+', '.join(str(round(a,5)) for a in v)+')'
def col(h):return 'Color('+','.join(str(round(i/255,4)) for i in rgb(h))+',1)'
def pos(p):return 'position = '+vec(p)
def rot(a):return 'rotation = '+vec((0,a,0) if type(a)!=tuple else a)
def mat(m):return 'ExtResource("m'+str(m)+'")'
palette='32221b ad8447 232326 67332c 284838 ddcba4 365064 171921 754644 576370 ba9968 25313e 686052 957257 544746 9cb7ce'.split()
fabric=Image.new("RGB",(128,128))
for y in range(128):
 for x in range(128):
  t=int(r.gauss(0,7))+((x+y)%3)*6
  fabric.putpixel((x,y),(113+t,55+t,53+t))
fabric.save(tex/"velvet.png")
r.seed(73)
for i,m in enumerate(names+palette+['ffbd65','36b77b','e7b442','b6dcff']):
 if i in (19,24):continue
 s='[gd_resource type="StandardMaterial3D" format=3]\n'
 if i==12:m='velvet'
 if i<9 or i==12:s+=f'\n[ext_resource type="Texture2D" path="res://assets/textures/psx/{m}.png" id="1"]\n'
 s+='\n[resource]\ntexture_filter = 0\nroughness = 0.86\n'
 if i<9 or i==12:
  s+='albedo_texture = ExtResource("1")\n'
  if i<7 or i==12:s+='uv1_triplanar = true\nuv1_scale = '+vec([ [.55,.55,.55],[.7,.7,.7],[.9,.9,.9],[.38,.38,.38],[1,1,1],[1,.5,1],[1,1,1]][i] if i!=12 else [3,3,3])+'\n'
 else:s+='albedo_color = '+col(m)+'\n'
 if i>=25:s+='emission_enabled = true\nemission = '+col(m)+'\nemission_energy_multiplier = '+str([1.35,.68,.34,1.5][i-25])+'\n'
 (base/'materials'/f'{i:02}_{m if i!=12 else palette[3]}.tres').write_text(s)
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
 for i in range(29):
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
def done(n):save('props/prop_'+n)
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
face=(pi/2,0,0)
prop('WritingDesk',2,.81,.9)
legs(.88,.34,.75)
curve("edge",(0,.76,0),(2.16,.1,1))
curve("edge",(0,.707,0),(2.09,.026,.96),10)
label((.55,.862,.1),"Записи",(-pi/2,0,0),.00092)
curve("vase",(-.34,.89,.24),(.1,.16,.1),11)
cyl((-.31,1.02,.24),.008,.29,10,(0,0,-.27))
box((0,.816,.08),(.88,.014,.56),13)
for i in [-.72,.72]:
 box((i,.48,0),(.48,.5,.79))
 for j in range(3):
  y=.32+j*.16;box((i,y,.41),(.445,.14,.04),9);cyl((i,y,.45),.03,.05,10,face)
for i in range(5):box((.55,.82+i*.009,.09),(.29,.008,.37),14,.06*i)
box((.65,.845,-.25),(.41,.066,.24),12,-.1)
cyl((-.65,.84,-.19),.145,.052);cyl((-.65,1.04,-.19),.021,.4)
cyl((-.65,1.24,-.19),.115,.4,26,(0,0,pi/2),sides=8)
for i in [-.855,-.445]:cyl((i,1.24,-.19),.111,.018,10,(0,0,pi/2))
light((-.65,1.105,-.12),.7,1.65,'ffd985','Banker')
done('desk')
for n,w in [('armchair',.9),('couch',2.18)]:
 prop(n.title(),w,.87,.82);legs(w/2-.1,.31,.32)
 box((0,.33,0),(w,.14,.82));
 for j in range(1 if w<1 else 3):
  width=(w-.18)/(1 if w<1 else 3)
  curve('velvet',((j-1)*width if w>1 else 0,.48,.03),(width,.23,.77),12)
 curve('back',(0,.81,-.32),(w,.89,.29),12,(-.14,0,0))
 curve('back',(0,.84,-.419),(w+.055,.92,.23),5,(-.14,0,0))
 for i in [-1,1]:
  x=i*(w/2-.065);curve('velvet',(x,.59,.02),(.22,.49,.86),12)
  curve('edge',(x,.8,.02),(.255,.219,.92),12)
  cyl((x,.84,.48),.055,.018,10,face)
 for j in range(3):
  for k in range(int(w/.22)-1):
   cyl((-w/2+.23+.22*k,.69+j*.18,-.156-.025*j),.019,.025,10,face)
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
box((0,3.12,0),(1.95,.14,.51))
for x in [-.84,.84]:
 cyl((x,1.55,.225),.053,2.91,5)
 for y in [.15,2.99]:cyl((x,y,.225),.078,.081,10)
curve('edge',(0,3.22,0),(2,.12,.56))
done('bookshelf')

prop('LongcaseClock',.61,2.47,.4)
box((0,1.21,0),(.54,2.42,.4))
for y,h in [(.18,.36),(1.77,.1),(2.17,.65),(2.54,.1)]:box((0,y,0),(.72,h,.51))
box((0,1.06,.21),(.35,1.22,.03),16)
cyl((0,1.22,.24),.014,.95);cyl((0,.75,.25),.14,.05,10,face)
for rad,z,m in [(.29,.28,10),(.252,.305,14)]:cyl((0,2.17,z),rad,.035,m,face,sides=24)
for k in range(12):
 t=k*pi/6;box((.207*sin(t),2.17+.207*cos(t),.329),(.016,.047,.01),9,(0,0,-t))
for t in [.8,-1.2]:box((.08*sin(t),2.17+.08*cos(t),.34),(.02,.18,.018),11,(0,0,-t))
curve('back',(0,2.51,0),(.76,.38,.52))
for x in [-.29,.29]:
 cyl((x,1.07,.23),.043,1.36,5)
 curve('vase',(x,2.73,0),(.12,.32,.12),10)
done('grandfather_clock')
prop('PorcelainStove',1.1,3.65,.97)
box((0,1.81,0),(1,3.6,.94),6)
for y in [.12,.27,1.43,1.55,3.36,3.5,3.62]:box((0,y,0),(1.17,.105,1.07),6)
for i in [-.43,.43]:cyl((i,2.46,.48),.06,1.73,14)
box((0,.86,.49),(.64,.71,.08),10);box((0,.86,.54),(.56,.62,.035),11)
for i in range(6):box((i*.079-.2,.82,.57),(.023,.38,.04),10)
done('tiled_stove')
begin('Landscape')
box((0,0,0),(1.4,.93,.06),8)
for k,m in [(0,10),(.052,5),(.11,10)]:
 for i in [-1,1]:
  box((0,i*(.46+k),.02),(1.46+k*2,.06,.095),m)
  box((i*(.7+k),0,.02),(.06,.94+2*k,.095),m)
done('framed_painting')
begin('MedallionRug');box((0,.009,0),(3.48,.014,2.35),7)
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
box((0,-8,-17),(66,.2,21),20)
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
 a=i*pi/14;cyl((x+3.78*sin(a),5.64,z+3.78*cos(a)),.209,4.1,22)
for i in range(9):
 a=i*pi/20;b=a+pi/20
 cyl((x,8.36+2*(sin(a)+sin(b)),z),3.79*cos(a),4*(sin(b)-sin(a)),27,top=3.79*cos(b),sides=24)
for y,rad,h,m in [(12.41,.83,.28,10),(12.99,.52,1,21),(13.59,.66,.34,27),(14.19,.058,1,27)]:cyl((x,y,z),rad,h,m)
box((x,14.36,z),(.61,.08,.08),27)
# Four enclosing courtyard walls
box((0,-10,9),(14,.2,9),3)
for cx,cz,w,a in [(0,13,14,0),(-7,9,8,pi/2),(7,9,8,-pi/2),(0,5.92,14,pi)]:
 if a==pi:
  for y in [-5.1,9.1]:box((0,y,cz),(14,10,.23),3)
  for u in [-6.52,6.52]:box((u,2,cz),(1,4,.23),3)
  continue
 box((cx,2,cz),(w,24,.4),3 if not a else 21,a)
 for j in range(7):
  y=-8+j*3.4
  box((cx,y-1.31,cz),(w,.17,.72),23,a)
  for i in range(int(w/2)):
   u=1-w/2+i*2
   def pane(y,off,wide,tall,m):
    box((cx+u*cos(a)-off*sin(a),y,cz-u*sin(a)-off*cos(a)),(wide,tall,.08),m,a)
   pane(y,.24,1.09,1.84,25 if r.random()<.07 else 16)
   pane(y,.3,.065,1.84,23);pane(y+.28,.3,1.09,.085,23)
 for u in [-w/2+.31,w/2-.31]:cyl((cx+u*cos(a)-.4*sin(a),2,cz-u*sin(a)-.4*cos(a)),.114,24,16)
cyl((3.6,-6.65,12.32),.18,.33,28)
light((3.6,-6.7,12),4,5,'a2c9fd','Yard')
save('window_exterior')

begin('Apartment')
env=sub('Environment','''background_mode = 1
background_color = Color(0.078, 0.113, 0.174, 1)
ambient_light_source = 2
ambient_light_color = Color(0.59, 0.69, 0.88, 1)
ambient_light_energy = 0.39
fog_enabled = true
fog_light_color = Color(0.36, 0.47, 0.61, 1)
fog_light_energy = 0.43
fog_density = 0.024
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
def strip(x,z,w,a,m):
 box((x,2,z),(w,4,.16),m,a,name='Partition',collision=True)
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
 node('Guard'+str(len(nodes)),'StaticBody3D','.',pos((x,b+h/2,z)))
 hit((0,0,0),(w,h,.055),'Guard'+str(len(nodes)-1))
 count=4 if w>3 else 2
 for i in range(count+1):box((x-w/2+i*w/count,b+h/2,z),(.089,h,.19),5)
 for y in [b+.03,b+h*.71,b+h]:box((x,y,z),(w,.084,.19),5)
 for i in [-1,1]:
  u=x+i*w/2
  box((u,2,z),(.16,3.88,.56),5)
  box((x+.13*i,1.73,z+(.14 if z<0 else -.14)),(.035,.24,.042),10)
 if w>3:
  cyl((x,3.72,z+.22),.034,4.6,10,(0,0,pi/2))
  for i in [-1,1]:
   curve('fold',(x+1.82*i,2,z+.28),(.88,3.4,.24),12)
  for j in range(20):curve('edge',(x-1.16+.12*j,.34,z+.2),(.1,.57,.24),14)
  for i in range(2):
   for j in range(12):
    a=(j+.5)*pi/12
    box((x-1+i*2+.97*cos(a),b+h-.92+.91*sin(a),z),(.28,.068,.14),5,(0,0,a+pi/2))
  for i in [-1,1]:
   cyl((x+i*1.82,1.9,z+.28),.181,.065,10)
window(-3,-8.34,4,.65,2.99);window(3,-7.2,4,.65,2.99)
window(-1.5,5.6,1.3,1.46,1.43,.94);window(4.3,5.6,2.06,.98,2.02)
door_script=link('door','scripts/interaction/door_3d.gd','Script')
def door(name,x,z,a=0,angle=95,msg='',pair='',sign=1,opened=False):
 w=.9 if pair else 1.2
 def at(t,y):return (x+t*cos(a),y,z-t*sin(a))
 box(at(0,3.25),(w,1.5,.18),2,a,name='Lintel',collision=True)
 box(at(0,2.55),(w+.14,.17,.3),5,a)
 for i in [-1,1]:
  if pair and i==sign:continue
  box(at(i*w/2,1.25),(.088,2.52,.28),5,a)
 s=pos(at(-sign*w/2,0))+'\n'+rot(a)+f'\nscript = {door_script}\ntarget_id = "{name}"\nopen_angle_deg = {angle}.0'
 if opened:s+='\nstarts_open = true'
 if pair:s+=f'\npaired_leaf = NodePath("../{pair}")'
 if msg:s+=f'\nis_locked = true\nlocked_message = "{msg}"\nprompt_text = "'+('ACT_LOOK' if name=='FrontDoor' else 'ACT_TRY')+'"'
 node(name,'StaticBody3D','.',s,'node_paths=PackedStringArray("paired_leaf") ' if pair else '')
 u=w/2*sign
 hit((u,1.24,0),(w-.018,2.48,.084),name)
 box((u,1.24,0),(w-.018,2.48,.084),5,0,name)
 for y,h in [(.56,.76),(1.76,1.1)]:
  for k,m in [(0,9),(.063,5)]:box((u,y,0),(w-.23-2*k,h-2*k,.115+k*.36),m,0,name)
 for j in [-1,1]:
  box((sign*(w-.14),1.08,j*.062),(.09,.25,.042),10,0,name)
  cyl((sign*(w-.14),1.11,j*.112),.052,.087,10,face,name)
 box(at(0,.014),(w,.028,.29),5,a)
 for j in [-1,1]:
  cyl((sign*(w-.14),1.011,j*.086),.017,.024,16,face,name)
  box((u,2.33,j*.067),(w-.32,.025,.027),10,0,name)
 for y in [.34,1.94]:cyl((0,y,0),.035,.24,10,0,name)
 if name=='FrontDoor':
  cyl((u,1.6,0),.055,.19,10,face,name);cyl((u,1.6,0),.03,.2,16,face,name)
door('Study',-3.5,-1.2,opened=True)
door('Salon',3.4,-1.2)
door('EnfiladeSouth',0,-3.35,pi/2,-95,pair='EnfiladeNorth',opened=True)
door('EnfiladeNorth',0,-4.25,pi/2,95,pair='EnfiladeSouth',sign=-1,opened=True)
door('Bedroom',-7.4,0,pi/2,-95)
door('FrontDoor',-4.5,5.6,msg='ACT_ENTRY')
door('Bathroom',-1.5,1.2,angle=95)
door('Pantry',1.3,1.2,msg='ACT_STORE')
door('Kitchen',4.25,1.2,angle=-95)
door('BackStairs',7.4,2.85,pi/2,msg='ACT_STAIRS')

def furniture(n,x,z,a=0,y=0):inst(n.title().replace('_','')+str(len(nodes)),'apartment/props/prop_'+n,(x,y,z),a)
furniture('desk',-3.36,-5.14)
furniture('rotary_phone',-3.32,-4.87,0,.83)
furniture('armchair',-3.45,-6.34,0)
furniture('armchair',-4.53,-3.77,2.45)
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
 box((x,.44,z),(.69,.87,1.61),6 if x<0 else 5,name='Cabinet',collision=True)
 box((x,.9,z),(.76,.07,1.71),14)
 if x<0:
  box((x,.94,z),(.51,.025,.55),20)
  curve("edge",(x,1.015,z+.55),(.36,.14,.49),15)
 else:
  for i in [-.34,.32]:cyl((x,.957,z+i),.179,.042,11)
for x,z,e,rad in [(-3,-3.65,2.65,5.6),(3,-4,2.92,5.8),(0,0,1.6,4.65),(4.42,2.76,2.3,3.86)]:
 for y,rr,m in [(3.97,.74,14),(3.93,.63,3),(3.9,.39,14),(3.86,.24,10)]:cyl((x,y,z),rr,.064,m,sides=32)
 cyl((x,3.68,z),.018,.64)
 cyl((x,3.36,z),.19,.15,10,top=.055)
 for i in range(4 if z<0 else 1):
  a=i*pi/2;u=.35*sin(a) if z<0 else 0;v=.35*cos(a) if z<0 else 0
  if z<0:
   for k in range(7):
    t=k/6;box((x+u*t,3.21-.135*sin(pi*t),z+v*t),(.035,.038,.119),10,(atan(1.21*cos(pi*t)),a,0))
   curve('vase',(x+u,3.12,z+v),(.14,.21,.14),10)
   cyl((x+u,3.2,z+v),.139,.09,10,top=.07)
  cyl((x+u,3.28,z+v),.067,.18,25,top=.11)
 light((x,3.04,z),e,rad,'ffbd85','Pendant',True)
for x,z in [(-3,-7.84),(3,-6.75),(4.38,4.03),(-1.5,4)]:
 light((x,2.52,z),1.16,3.6,'91b9f5','Skylight')
exec(Path('tools/asset_generation/rooms.py').read_text(encoding='utf8'))
inst('Player','core/player',(-3.38,.06,-1.82))
link('hud','scenes/ui/debug_prompt_hud.tscn')
node('DebugPromptHUD','@hud','.','player = NodePath("../Player")','node_paths=PackedStringArray("player") ')
save('apartment')

