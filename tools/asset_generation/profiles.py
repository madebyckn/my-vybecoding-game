"""Bake closed profile meshes with smooth normals on import. Run from project root."""
from math import sin,cos,pi,copysign
from pathlib import Path
out=Path('assets/models/profiles')
out.mkdir(exist_ok=True)
def power(x,e):
    return copysign(abs(x)**e,x)
def bake(name,rings,e=.45,n=32):
    data=[]
    for j,(y,s) in enumerate(rings):
        for i in range(n):
            a=i*2*pi/n
            x,z=power(cos(a),e)*s,power(sin(a),e)*s
            h=y
            if name=='back':
                z+=.36*x*x
                h+=.15*(1-x*x)*max(y,0)
            if name=='velvet':
                h-=.12*(1-x*x)*(1-z*z)*max(0,y)
            if name=='fold':
                z+=.61*sin(14*x)*s
                x*=1-.28*cos(y*2)
            data.extend([f'v {x:.5f} {h:.5f} {z:.5f}',f'vt {x*.5+.5:.5f} {h*.5+.5:.5f}'])
    data.append('s 1')
    for j in range(len(rings)-1):
        for i in range(n):
            k=j*n+i+1
            l=j*n+(i+1)%n+1
            data.append('f '+' '.join(f'{a}/{a}' for a in (k,k+n,l+n,l)))
    (out/(name+'.obj')).write_text('\n'.join(data)+'\n')
for name in ['velvet','back','edge','fold']:
    bake(name,[(power(sin(i*pi/12),.56),power(cos(i*pi/12),.42)) for i in range(-6,7)],.32 if name=='edge' else .58,64 if name=='fold' else 28)
bake('leg',[(-1,0),(-1,.6),(-.87,.79),(-.75,.45),(.24,.77),(.29,.93),(.37,.6),(.61,1),(.85,.76),(1,1),(1,0)],1,12)
bake('basin',[(-1,0),(-1,.68),(-.84,.76),(.77,.98),(.84,1),(.98,1),(1,.93),(.87,.89),(-.56,.7),(-.68,.55),(-.68,0)],.85)
bake('vase',[(-1,0),(-1,.59),(-.8,.45),(-.29,1),(.22,.91),(.56,.4),(.9,.42),(1,.57),(1,0)],1,16)
