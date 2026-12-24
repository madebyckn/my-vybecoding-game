"""Ornament batches. All coordinates are in metres relative to the scene root."""
import numpy as np
from collections import defaultdict
from pathlib import Path
from math import sin, cos, pi, exp, sqrt
out=Path("assets/models/filigree")
out.mkdir(exist_ok=True)
batches=defaultdict(lambda: ([],[]))
def grid(m,rows,wrap=True):
    vs,fs=batches[m]
    n=len(rows[0])
    for j,row in enumerate(rows):
        start=len(vs)+1
        vs.extend(row)
        if j:
            for i in range(n if wrap else n-1):
                a,b=start+i,start+(i+1)%n
                fs.append((a-n,b-n,b,a))
def tube(m,points,radius=.012,n=7):
    p=np.asarray(points,float)
    t=np.gradient(p,axis=0)
    t/=np.maximum(np.linalg.norm(t,axis=1)[:,None],1e-8)
    a=np.eye(3)[np.argmin(abs(t).max(axis=0))]
    u=np.cross(t,a)
    u/=np.maximum(np.linalg.norm(u,axis=1)[:,None],1e-8)
    v=np.cross(t,u)
    ang=np.arange(n)*2*pi/n
    size=np.broadcast_to(radius,(len(p),))[:,None,None]
    grid(m,p[:,None,:]+size*(np.cos(ang)[None,:,None]*u[:,None,:]+np.sin(ang)[None,:,None]*v[:,None,:]))
def sweep(m,fn,r=.012,k=22):
    tube(m,[fn(i/k) for i in range(k+1)],r)
def ellipse(m,x,y,z,w,h,r=.012):
    sweep(m,lambda t:(x+w*cos(2*pi*t),y+h*sin(2*pi*t),z),r,32)
def sprig(x,y,z,w,h,m=10):
    for s in [-1,1]:
        sweep(m,lambda t:(x+s*w*t,y+h*sin(t*pi),z),.009,15)
        for j in range(3):
            t=.22+.23*j
            a=x+s*w*t
            b=y+h*sin(t*pi)
            tube(m,[(a,b,z),(a+s*.03,b+.043,z+.012),(a+s*.063,b+.07,z)],[.003,.024,.001])
def seat(w):
    # A curved, scalloped velvet field with compressions at the stud crossings.
    def point(t,q):
        x=(w-.16)*t*.5
        h=.78+.18*cos(t*pi/2)**2+.058*cos(t*2*pi)
        y=.47+q*h
        u=(x/.193+q*4.5)*pi
        v=(x/.193-q*4.5)*pi
        puff=abs(sin(u)*sin(v))**.52
        depth=-.2-.113*q+.12*t*t
        return (x*(1+.05*q),y,depth+.052*puff*sin(pi*q)**.24*(1-t*t)**.3)
    grid(12,[[point(t,q) for t in np.linspace(-1,1,int(64*w))] for q in np.linspace(0,1,56)],False)
    for side in [-1,1]:
        grid(5,[[np.array(point(side,q))+[0,0,-.162*j] for j in ([0,1] if side==1 else [1,0])] for q in np.linspace(0,1,14)],False)
    grid(5,[[np.array(point(t,1))+[0,0,-.162*j] for t in np.linspace(-1,1,36)] for j in [0,1]],False)
    grid(5,[[np.array(point(t,q))+[0,0,-.162] for t in np.linspace(1,-1,36)] for q in np.linspace(0,1,20)],False)
    for q in np.arange(1,9)/9:
        for j in range(-12,13):
            t=(j+(round(q*9)%2)*.5)*.386/(w-.16)
            if abs(t)<.96:
                x,y,z=point(t,q)
                tube(10,[(x,y,z-.004),(x,y,z+.017),(x,y,z+.023)],[.015,.017,.003])
    for m,r,d in [(5,.052,0),(10,.008,.052)]:
        sweep(m,lambda t:np.array(point(t*2-1,1))+[0,.013,d],r,72)
        for s in [-1,1]:
            sweep(m,lambda t:np.array(point(s,t))+[0,0,d],r,38)
    for s in [-1,1]:
        x=s*(w/2-.063)
        tube(12,[(x,.79+.21*t**3,.47-.76*t) for t in np.linspace(0,1,22)],np.linspace(.122,.09,22),20)
        tube(12,[(x,.79,.469),(x,.79,.476),(x,.79,.49)],[.122,.118,.001],20)
        ellipse(10,x,.79,.489,.086,.086,.007)
        sweep(5,lambda t:(x+s*.039*sin(t*pi),.19+.55*t,.32+.11*sin(2*pi*t)),.047)
        sweep(10,lambda t:(x+s*.039*sin(t*pi),.19+.55*t,.366+.11*sin(2*pi*t)),.006)
        sweep(10,lambda t:(x+s*.061,.873+.21*t**3,.47-.76*t),.005)
    sprig(0,.324,.419,w*.32,.052)
def desk():
    for i in [-1,1]:
        for j in [-1,1]:
            sweep(5,lambda t:(i*(.9-.08*sin(t*2*pi)),.06+.49*t,j*(.32+.062*cos(2*pi*t))),np.linspace(.032,.069,23))
            sweep(10,lambda t:(i*(.9-.08*sin(t*2*pi)),.06+.49*t,j*(.355+.062*cos(2*pi*t)+.032*t)),.008)
            for y in [.32,.48,.64]:
                if y==.64 and j>0:continue
                x=.72*i
                sweep(10,lambda t:(x+.085*cos(t*pi),y-.036*sin(t*pi),j*(.448+.04*sin(t*pi))),.011)
                for s in [-1,1]:ellipse(10,x+.09*s,y,j*.445,.024,.031,.008)
            if j<0:sprig(.721*i,.56,j*.438,.167,.043)
        sweep(5,lambda t:(i*.44*t,.674-.089*t**4,.365),.044)
    for j in [-1,1]:sprig(0,.65,.414*j,.39,.048)
    for i in [-1,1]:
        sweep(10,lambda t:(-.65+i*.21*sin(t*pi/2),.96+.29*t,-.19),.015)
def bookcase():
    for x in [-.422,.422]:
        for i in [-1,1]:
            for m,d,r in [(5,.25,.048),(10,.301,.008)]:
                sweep(m,lambda t:(x+i*.391*(1-t*t),2.67+.69*t,d),r)
            ellipse(10,x+.107*i,3.064,.304,.091,.117,.009)
        sprig(x,3.21,.303,.18,.088)
    for x in [-.881,0,.881]:
        tube(5,[(x,y,.226) for y in [3.09,3.24,3.3,3.44,3.62]],[.068,.097,.046,.069,.001],12)
        for a in [0,pi]:
            sweep(10,lambda t:(x+.053*cos(24*t+a),.19+2.86*t,.223+.053*sin(24*t+a)),.007,87)
def clock():
    for y in [.31,1.67,2.57]:sprig(0,y,.286,.294,.079)
    for r in [.157,.277]:ellipse(10,0,2.17,.331,r,r,.005)
    for i in [-1,1]:
        sweep(5,lambda t:(i*.37*t,2.62+.23*cos(pi*t/2)**3,.222),.046)
        sweep(10,lambda t:(i*.37*t,2.62+.23*cos(pi*t/2)**3,.273),.008)

def frame():
    for i in [-1,1]:
        sprig(0,i*.544,.088,.421,.082*i)
        for j in [-1,1]:
            ellipse(10,.742*i,.512*j,.083,.081,.081)
            sprig(.695*i,.474*j,.084,.118,.063*j)
def chandelier(x,z):
    for j in range(8):
        a=pi*j/4
        def p(u,h):return (x+sin(a)*u,h,z+cos(a)*u)
        sweep(10,lambda t:p(.62*t,3.16-.24*sin(pi*t)+.084*sin(2*pi*t)),.022)
        sweep(10,lambda t:p(.53*t,3.43-.44*sin(pi*t/2)),.01)
        tube(10,[p(.62,h) for h in [3.1,3.19,3.21,3.24]],[.014,.09,.091,.032],12)
        tube(14,[p(.62,3.23),p(.62,3.43)],.029,10)
        tube(25,[p(.62,h) for h in [3.43,3.468,3.538]],[.012,.03,.001],9)
        for u,h in [(.41,2.875),(.62,3.1)]:
            tube(10,[p(u,h),p(u,h-.09)],.007)
            tube(33,[p(u,h-d) for d in [.085,.148,.252]],[.004,.034,.001],6)
        for k in range(6):
            t=k/6
            ellipse(10,*p(.45*t,3.8-.64*t),.023,.069,.006)
        for j2 in range(3):
            b=a+j2*pi/12
            sweep(14,lambda t:(x+.69*cos(b+.101*sin(2*pi*t))*sin(t*pi),3.908,z+.69*sin(b+.101*sin(2*pi*t))*sin(t*pi)),.016)
    tube(10,[(x,y,z) for y in [2.69,2.82,2.93,3.12,3.31,3.46]],[.009,.116,.067,.16,.077,.023],16)
def window(x,z):
    for s in [-1,1]:
        for j in range(4):
            sweep(12,lambda t:(x+s*(.02+1.94*t),3.91-.31*sin(pi*t)**.65-j*.063,z+.266+.045*j),.086)
        sweep(10,lambda t:(x+s*(.02+1.94*t),3.628-.31*sin(pi*t)**.65,z+.397),.013)
        u=x+s*1.82
        sweep(10,lambda t:(u+.23*cos(t*pi),1.94-.12*sin(t*pi),z+.28+.225*sin(t*pi)),.018)
        tube(10,[(u,1.84,z+.51),(u,1.65,z+.51),(u,1.53,z+.51)],[.017,.045,.084],12)
        if x>0:
            for j in range(2):
                sweep(5,lambda t:(x+s*(.5+j*.97+.46*cos(pi*t)),2.79+.67*sin(pi*t),z+.096),.024)
        else:
            sweep(5,lambda t:(x+s*1.17*cos(pi*t/2),3.27+.337*sin(pi*t/2),z+.096),.032)
    for j in range(20):
        u=x-1.16+j*.12
        ellipse(11,u,.34,z+.32,.052,.245,.021)
        ellipse(10,u,.45,z+.344,.036,.064,.006)
    for h in [.12,.55]:tube(11,[(x-1.29,h,z+.275),(x+1.29,h,z+.275)],.033)
def export(key):
    for m,(vs,fs) in batches.items():
        name=key+str(m)
        with (out/(name+'.obj')).open('w') as f:
            f.writelines('v %.5f %.5f %.5f\n'%tuple(p) for p in vs)
            f.write('s 1\n')
            f.writelines('f %d %d %d %d\n'%face for face in fs)
        yield name,m
    batches.clear()
