"""Paint repeatable botanical plates, marquetry and fabric. Requires numpy, Pillow."""
from pathlib import Path
from math import pi, cos, sin
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

out=Path('assets/textures/atelier')
out.mkdir(exist_ok=True)
N=1024
y,x=np.mgrid[:N,:N].astype('f')*(2*pi/N)
wash=3*np.sin(3*x+np.cos(y*5))+2*np.sin(8*y+np.sin(11*x))
for k in [15,32,63,110,207]:
    wash+=1.4*np.sin(k*y+np.sin(x*k)*2+np.cos(y*17))*np.sin(x*k)
def paper(hexcode):
    global im,d
    im=Image.new('RGB',(N,N),'#'+hexcode)
    d=ImageDraw.Draw(im)
def finish(name,v=wash):
    a=np.asarray(im).astype('f')+v[:,:,None]
    Image.fromarray(np.clip(a,0,255).astype('uint8')).save(out/(name+'.png'))
def leaf(cx,cy,a,h,w,c,vein):
    def xy(u,v):
        return cx+u*cos(a)-v*sin(a),cy+u*sin(a)+v*cos(a)
    d.polygon([xy(h*i/18,w*sin(pi*i/18)*j) for j in [1,-1] for i in (range(19) if j==1 else range(18,-1,-1))],c)
    d.line([xy(0,0),xy(h*.8,0)],vein,max(1,int(w/9)))
def flower(u,v,r,c,b,k=8):
    for j in range(k):
        leaf(u,v,2*pi*j/k,r,r*.18,c,b)
    d.ellipse((u-r*.18,v-r*.18,u+r*.18,v+r*.18),b)
def vine(u,v,s,a,b):
    for side in [-1,1]:
        for i in range(7):
            t=i/6
            p=u+side*s*56*sin(pi*t)
            q=v+s*(100-179*t)
            leaf(p,q,-pi/2+side*(.55+t),s*(41+21*sin(t*pi)),s*10,a,b)
            if i in [2,4,5]:leaf(p,q,-pi/2-side*.64,s*36,s*9,a,b)
        d.line([(u+side*s*56*sin(pi*i/80),v+s*(100-179*i/80)) for i in range(81)],b,3)
    flower(u,v,37*s,b,a)
    flower(u,v+100*s,16*s,b,a)
for name,bg,c,g in [('malachite','183935','#346054','#73714a'),('claret','42292f','#613b38','#856143')]:
    paper(bg)
    for i in range(-1,6):
        for j in range(-1,6):
            vine(i*256+(j%2)*128,j*256,.98,c,g)
            flower(i*256+(j%2)*128+128,j*256,27,c,g)
    finish(name)
paper('703039')
for i in range(64,1024,128):
    for j in range(64,1024,128):
        vine(i,j,.47,'#a56952','#d9ad73')
for i in range(5):
    k=i*9
    d.rectangle((k,k,1023-k,1023-k),outline=['#251f2a','#b88956'][i%2],width=9)
for i in range(64,1024,56):
    for u,v in [(i,68),(i,956),(68,i),(956,i)]:
        flower(u,v,24,'#c88859','#ead498')
for r,col in [(381,'#e0be83'),(374,'#241e2a'),(353,'#a9694b'),(343,'#273536'),(264,'#bd8b5e'),(255,'#542030'),(164,'#cdaa6f'),(155,'#26333b')]:
    d.polygon([(512+r*(1+.08*cos(12*t))*cos(t),512+r*(1+.08*cos(12*t))*sin(t)) for t in np.arange(0,2*pi,.006)],col)
for i in range(24):
    a=i*pi/12
    for r in (206,299):flower(512+r*cos(a),512+r*sin(a),32,'#ce9259','#ead3a2',6)
flower(512,512,140,'#d4ad74','#a34b36',16)
flower(512,512,71,'#9e4536','#f2cf88',8)
finish('garden',wash+3*np.cos(y*425))
paper('56352c')
grain=x*19+2*np.sin(x*4+np.sin(y))+np.sin(y*3+x*7)+.31*np.sin(x*14-y*3)
finish('walnut',wash+6*np.sin(grain)+4*np.sin(grain*3)+2*np.cos(grain*11)-18*np.maximum(0,np.sin(grain))**14)
paper('815239')
u=(x+y)*8/pi;v=(x-y)*8/pi
a=np.floor(u);b=np.floor(v)
h=(a-b)%8<4
long=np.where(h,u-b,v-a-1)%8
short=np.where(h,v%1,u%1)
tone=np.where(h,(b*11+np.floor((u-b)/8)*17)%29,(a*19+np.floor((v-a-1)/8)*7)%29)
edge=np.minimum(np.minimum(long,4-long),np.minimum(short,1-short))
finish('oak',wash+tone-14+5*np.sin(short*41+1.3*np.sin(long*2)+tone)+3*np.sin(short*186+long)-49*(edge<.018)+15*((edge>.018)&(edge<.04)))
for name,c in [('plaster','b7ad98'),('brass','b18b50'),('wine','602333'),('hide','37443c')]:
    paper(c)
    finish(name,wash*(1.35 if name=='brass' else .73)+2*np.sin(x*411+y*37))
for name,bg,c,g in [('porcelain','ddd3b5','#527681','#ae844f'),('ceramic','84918e','#36444d','#bfad88')]:
    paper(bg)
    for i in range(0,N,256):
        for j in range(0,N,256):
            for k,col in [(0,'#67605a'),(5,'#ede1cb'),(15,g),(21,c)]:
                d.rectangle((i+k,j+k,i+255-k,j+255-k),outline=col,width=4)
            flower(i+128,j+128,89,c,g,12)
            flower(i+128,j+128,46,g,'#e4d6ad')
            for a in [47,209]:
                for b in [47,209]:flower(i+a,j+b,20,c,g,6)
    finish(name)
# Moonlit river study
paper('263143')
for j in range(1024):
    v=1-abs(j-525)/540
    d.line((0,j,1024,j),(int(28+155*v),int(41+87*v),int(60+44*v)))
d.ellipse((622,227,786,391),'#e8cea0')
for k in range(4):
    c=['#665359','#413c4a','#282735','#141a26'][k]
    for i in range(0,1024,3):
        j=int(490+46*k+46*sin(i*.02+k)+23*sin(i*.053)+14*cos(i*22))
        d.line((i,j,i,621+24*k),c,4)
    for i in [55+k*84,956-k*38,185-k*47]:
        d.line((i,692,i-14,100+k*40),c,9)
        for j in range(33):
            leaf(i-10,115+j*15+k*40,1.5+(-1)**j*.97,18+j*4,17,c,c)
for i in range(400):
    u=512+495*sin(i*68);j=700+i%320
    d.line((u,j,u+44*cos(i),j),'#cca67a' if abs(u-700)<80 else '#493840',2)
finish('neva')
# Faded albumen study of roofs across the river
paper('cdb68f')
for i in range(9):
 u=i*122-33
 h=410+int(66*cos(i*31))
 d.rectangle((u,h,u+120,754),'#8a7259')
 d.polygon([(u-3,h),(u+27,h-78),(u+96,h-78),(u+124,h)],'#493e36')
 for j in range(4):
  for k in range(3):
   a=u+13+26*j;b=h+16+81*k
   d.rectangle((a,b,a+13,b+47),'#3a3532')
   d.line((a,b+18,a+13,b+18),'#b09a7a',3)
for i in [373,424]:
 d.rectangle((i,234,i+68,649),'#675648')
 d.polygon([(i-8,240),(i+33,123),(i+76,240)],'#514338')
d.rectangle((0,754,1024,779),'#47372e')
for j in range(240):
 u=(j*277)%1024
 d.line((u,780+j,u+154,780+j),'#948067',3)
for x0 in [63,952]:
 d.line((x0,930,x0,310),'#302822',17)
 d.ellipse((x0-48,210,x0+48,343),'#302822')
 d.ellipse((x0-34,232,x0+34,325),'#cdb68f')
im=im.filter(ImageFilter.GaussianBlur(3))
finish('embankment',wash*2-26*(np.cos(x)+np.cos(y)))
