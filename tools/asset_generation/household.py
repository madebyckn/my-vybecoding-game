"""Small manufactured objects and sewn goods. Mesh coordinates in metres."""
from math import pi, sin, cos, exp, sqrt
import numpy as np
from ornaments import grid, tube, sweep, ellipse, sprig

tau = 2*pi
def lathe(m,x,y,z,profile,k=18,stretch=1):
    grid(m,[[(x+r*cos(a),y+h,z-r*sin(a)*stretch) for a in np.arange(k)*tau/k] for h,r in profile])
def ring(m,x,y,z,r,t=.004,stretch=1):
    sweep(m,lambda a:(x+r*cos(a*tau),y,z+r*sin(a*tau)*stretch),t,28)
def bead(m,x,y,z,r,h=None):
    h=h or r
    lathe(m,x,y,z,[(h*sin(a),r*cos(a)) for a in np.linspace(-pi/2,pi/2,8)],12)
def knob(x,y,z):
    ellipse(10,x,y,z,.034,.034,.005)
    tube(10,[(x,y,z),(x,y,z+.038)],[.016,.009])
    bead(10,x,y,z+.04,.021)
def glasses(x,y,z):
    for s in [-1,1]:
        ring(10,x+s*.034,y,z,.027,.002,.89)
        sweep(10,lambda t:(x+s*(.062-.09*t),y+.008+.005*sin(t*pi),z+.037*t),.002,8)
    tube(10,[(x-.01,y,z),(x,y+.007,z),(x+.01,y,z)],.002)
def book(x,y,z):
    for s in [-1,1]:
        for j in range(4):
            grid(14,[[(x+s*t*.145,y+.009*j+.019*sin(pi*t),z+v*.112) for t in np.linspace(0,1,15)] for v in [s,-s]],False)
        for i in range(11):
            sweep(9,lambda t:(x+s*(.023+.104*t),y+.029+.019*sin(pi*(.023+.104*t)/.145),z-.078+i*.015+.0015*sin(t*47+i)),.0007,24)
def clock(x,y,z):
    for i in [-1,1]:
        tube(10,[(x+i*.058,y,z),(x+i*.036,y+.047,z)],.009)
        bead(10,x+i*.065,y+.18,z,.036,.022)
    tube(10,[(x,y+.103,z-.05),(x,y+.103,z+.038)],.097,32)
    tube(14,[(x,y+.103,z+.04),(x,y+.103,z+.041),(x,y+.103,z+.042)],[.089,.087,0],32)
    for j in range(12):
        a=tau*j/12
        bead(11,x+.072*sin(a),y+.103+.072*cos(a),z+.045,.004)
    tube(11,[(x-.042,y+.12,z+.047),(x,y+.103,z+.047),(x+.035,y+.155,z+.047)],.003)
def bed(x):
    for sign in [-1,1]:
        z=-2.015 if sign<0 else .42
        h=1.58 if sign<0 else .764
        def crest(u):
            return h+.13*cos(u*pi)+.035*cos(3*u*pi)
        for side in [-1,1]:
            grid(5,[[(x+u*1.035,.245+(crest(u)-.245)*t,z+side*.054) for u in np.linspace(-side,side,55)] for t in [0,1]],False)
            for m,r,dy in [(5,.056,0),(10,.008,-.059),(10,.006,-.103)]:
                sweep(m,lambda t:(x+(2*t-1)*1.04,crest(2*t-1)+dy,z+side*.068),r,68)
            for i in [-1,0,1]:
                sprig(x+i*.59,h-.235-.129*abs(i),z+side*.079,.27,.124)
        sweep(5,lambda t:(x+(2*t-1)*1.04,crest(2*t-1),z),.073,64)
        for s in [-1,1]:
            u=x+s*1.02
            lathe(5,u,0,z,[(0,.063),(.055,.084),(.12,.047),(.22,.086),(.27,.069),(h-.12,.061),(h-.03,.093),(h,.05),(h+.04,.045)],16)
            bead(5,u,h+.11,z,.078,.122)
            for k in [h,h-.07,.22]:ring(10,u,k,z,.079,.009)
    def sheet(u,v):
        a=abs(u)
        bend=max(0,(a-.795)/.205)
        height=.841-.506*bend**1.45
        ripple=sin(22*u+5*v)+.52*sin(36*u-8*v)+.49*sin(v*23+u*7)
        reach=min(a,.795)*1.24+.092*sin(bend*pi/2)
        return x+np.sign(u)*(reach+.027*bend*sin(25*v)),height+.024*ripple+.043*sin(pi*v),-1.229+1.555*v+.035*sin(u*11)*(1-v)
    grid(29,[[sheet(u,v) for u in np.linspace(-1,1,93)] for v in np.linspace(1,0,57)],False)
    for v in [0,.04,.067,.813,.84,1]:
        sweep(10 if v not in (0,1) else 12,lambda t:sheet(2*t-1,v),.005 if v not in (0,1) else .024,90)
    for s in [-1,1]:
        sweep(12,lambda t:sheet(s,t),.014,48)
        for j in range(3):
            sweep(10,lambda t:sheet(s*(.894+.024*j),t),.004,48)
        # Pinched perimeter and a compressed central channel on the pillows.
        def cushion(a,b,c):
            return (x+.465*s+.447*a*(1-.083*b*b),.924-.118*b+c*(.03+.15*(1-a*a)*(1-b*b)-.063*exp(-6*(a*a+b*b))+.009*sin(16*a+b*5)), -1.575+.318*b*(1-.09*a*a)+s*.055*a)
        for c in [-1,1]:
            grid(14,[[cushion(a,b,c) for a in np.linspace(-1,1,30)] for b in np.linspace(c,-c,24)],False)
            for k in [0,1]:
                def rim(t):
                    return cushion(c,t,0) if k else cushion(t,c,0)
                sweep(14,lambda t:rim(2*t-1),.037,20)
                sweep(10,lambda t:np.array(rim(2*t-1))+[0,.033,0],.003,24)
def cup(x,y,z):
    lathe(14,x,y,z,[(0,.001),(.01,.066),(.021,.102),(.027,.099),(.015,.052),(.015,.001)])
    lathe(14,x,y,z,[(.014,.037),(.025,.039),(.046,.052),(.099,.058),(.103,.055),(.04,.041),(.027,.001)])
    ring(10,x,y+.101,z,.057,.003)
    ring(10,x,y+.02,z,.094,.002)
    lathe(9,x,y,z,[(.083,.051),(.084,0)])
    sweep(14,lambda t:(x+.048+.042*sin(pi*t),y+.066+.027*cos(pi*t),z),.007)
def bottle(x,y,z,s,m=30):
    lathe(m,x,y,z,[(a*s,b*s) for a,b in [(0,.24),(.07,.26),(.65,.25),(.78,.109),(.96,.09),(1,.134),(1.04,.122),(1.04,0)]])
    lathe(5,x,y,z,[(s,.086*s),(1.11*s,.093*s),(1.11*s,.001)])
    lathe(14,x,y,z,[(.21*s,.266*s),(.55*s,.263*s)])
    ring(10,x,y+.39*s,z,.264*s,.004)
def tap(x,y,z,scale=1):
    for s in [-1,1]:
        u=x+.085*s
        lathe(10,u,y,z,[(0,.036),(.025,.026),(.113,.013),(.13,.021)])
        if s<0:tube(14,[(u-.044,y+.13,z),(u+.044,y+.13,z)],.012)
        bead(10,u,y+.13,z,.021)
    tube(10,[(x-.093,y+.078,z),(x+.093,y+.078,z)],.018)
    tube(10,[(x,y-.34,z),(x,y+.18,z)],.018)
    sweep(10,lambda t:(x,y+.18+.116*sin(t*pi),z+scale*.106*(1-cos(pi*t))),.018)
    lathe(10,x,y+.14,z+scale*.212,[(0,.024),(.045,.02)])
def pot(x,y,z,r,m,kettle=False):
    lathe(m,x,y,z,[(a*r,b*r) for a,b in [(0,.69),(.18,.91),(.69,1),(.99,.87),(1.2,.62),(1.21,0)]],28)
    ring(10,x,y+1.2*r,z,.637*r,.006)
    bead(10,x,y+1.28*r,z,.19*r,.102*r)
    bead(11,x,y+1.45*r,z,.116*r)
    if kettle:
        sweep(11,lambda t:(x+r*.89*cos(t*pi),y+r*(.86+1.13*sin(t*pi)),z),r*.091)
    else:
        sweep(m,lambda t:(x+r*(.73+.71*sin(t*pi)),y+r*(.68+.38*cos(t*pi)),z),.014)
    sweep(m,lambda t:(x-r*(.57+1.21*t),y+r*(.51+.88*t-.15*sin(t*tau)),z),np.linspace(.37*r,.116*r,23))
def fabric(x,y,z,w,h,m):
    grid(m,[[(x+w*u,y+h*t+.01*cos(u*14),z+.044*cos(17*u+t)+.014*sin(t*13)) for u in np.linspace(-.5,.5,37)] for t in np.linspace(0,1,15)],False)
    for t in [.05,.09,.94]:
        sweep(10,lambda u:(x+w*(u-.5),y+h*t+.01*cos((u-.5)*14),z+.044*cos(17*(u-.5)+t)+.014*sin(t*13)),.004,36)
