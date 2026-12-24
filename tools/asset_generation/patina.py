"""Pack the three linear masks used by the apartment's wear overlay."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

rng = np.random.default_rng(417)
n = 512
y, x = np.mgrid[:n, :n] / n

def field():
    f = np.zeros((n,n))
    for i, weight in enumerate([1, .8, .62, .47, .37, .26, .19, .13]):
        m = 4 << i
        a = rng.normal(size=(m,m)).astype('float32')
        # Periodic extension avoids texture seams.
        pad = max(2,m//16)
        b = Image.fromarray(np.pad(a,pad,mode='wrap'))
        r = n*pad//m
        f += np.asarray(b.resize((n+2*r,)*2, Image.Resampling.BICUBIC))[r:r+n,r:r+n] * weight
    return np.clip(.5 + f*.125, 0, 1)

grain = field()
ink = np.zeros_like(x)
def pool(cx,cy,w,h):
    np.maximum(ink, 1-np.hypot((x-cx)/w,(y-cy)/h), out=ink)

for spot in [(0.48,.47,.327,.21),(.36,.59,.175,.19),(.68,.53,.17,.137),(.55,.32,.136,.141)]:
    pool(*spot)
for i in range(165):
    a = rng.uniform(0,np.pi*2)
    r = rng.uniform(.19,.47)
    size = rng.uniform(.004,.045)*(1.2-r*1.7)
    pool(.5+r*np.cos(a),.5+r*np.sin(a),size,size*rng.uniform(.55,1.8))
ink = np.clip(ink*1.45+(grain-.5)*.61+(field()-.5)*.42,0,1)
crack = Image.new("L",(n,n))
pen = ImageDraw.Draw(crack)
def branch(p,a,length,depth):
    for j in range(length):
        a += rng.normal(0,.245)
        q = (p[0]+5*np.cos(a),p[1]+5*np.sin(a))
        pen.line((p,q), int(135+depth*40), 1+int(depth>=2))
        if depth and j%9==3:
            branch(q,a+rng.choice([-1,1])*.86, max(3,(length-j)//2),depth-1)
        p=q
for p,a in [((237,2),1.45),((487,411),3.25),((45,327),-.27)]:
    branch(p,a,62,3)
out = np.stack([grain, np.asarray(crack)/255, ink], axis=2)
Image.fromarray((out*255).astype('uint8')).save(Path('assets/textures/atelier/patina.png'))
