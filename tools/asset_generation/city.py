"""Street facade relief and court ironwork in exterior scene coordinates."""
def railing(x,y,z,width):
    for h in [0,.14,.79,.87]:
        art.tube(11,[(x-width/2,y+h,z),(x+width/2,y+h,z)],.024)
    for i in range(9):
        u=x+(i-4)*width/8
        art.tube(11,[(u,y,z),(u,y+.9,z)],.021)
        if i<8:art.ellipse(11,u+width/16,y+.45,z,width/17,.29,.014)
    for s in [-1,1]:
        art.tube(11,[(x+s*width/2,y+.87,z),(x+s*width/2,y+.87,z-.79)],.022)
for i in range(-3,4):
    x=-3+i*6
    for y in [-5.11,-2.77,-.43]:
        if i==0 and y>-.5:continue
        box((x,y,-16.57),(2.98,.145,.946),21)
        railing(x,y,-16.15,2.79)
        for side in [-1,1]:
            art.sweep(11,lambda t:(x+side*.95,y-.56*t,-16.14-.83*t*t),.043,10)
    for sign in [-1,1]:
        u=x+sign*2.84
        art.tube(20,[(u,-8,-16.79),(u,-.56,-16.79)],.079)
        for j in range(6):hh.ring(11,u,-7+j*1.28,-16.79,.086,.019)
    for a in [-2,0,2]:
        for j in range(3):
            v=-6.62+2.34*j
            art.sweep(22,lambda t:(x+a+.606*cos(t*pi),v+.91+.297*sin(pi*t),-16.73),.053,12)
            if (j+i+a)%4==0 and (i or j<2):box((x+a,v,-16.87),(.91,1.44,.024),25)
    if i:
        box((x+1.68,2,-18.83),(.58,2.93,.62),17)
        box((x+1.68,3.48,-18.83),(.73,.174,.77),20)
        h=5+2*sin(i*41)
        box((x*1.45,-3+h/2,-25),(8.53,6+h,5.22),20 if i%2 else 18)
        for j in range(5):
            for k in range(3):
                box((x*1.45-3.44+j*1.64,h-1.33-k*2.14,-22.367),(.78,1.25,.062),25 if (i+k*3+j)%9==0 else 11)
# Cathedral lantern, pilasters, gilded bands and side chapels
for y,radius,m in [(3.64,4.51,21),(7.58,4.14,10),(8.44,3.87,27),(12.27,.86,27),(13.39,.68,27)]:
    hh.ring(m,-3,y,-32,radius,.104)
for i in range(28):
    a=2*pi*i/28
    u=-3+3.78*sin(a);v=-32+3.78*cos(a)
    hh.lathe(14,u,7.23,v,[(0,.206),(.16,.337),(.26,.345)],8)
    if i%2==0:
        art.tube(27,[(-3+.624*sin(a),12.47,-32+.624*cos(a)),(-3+.624*sin(a),13.43,-32+.624*cos(a))],.051)
for s in [-1,1]:
    x=-3+s*5.65
    for j in range(10):
        a=j*pi/5
        art.tube(14,[(x+.93*cos(a),3.7,-29+.93*sin(a)),(x+.93*cos(a),5.54,-29+.93*sin(a))],.088)
    hh.lathe(27,x,5.47,-29,[(0,1.04),(.38,.94),(.68,.7),(.942,.19),(1.07,.144)],16)
    box((x,6.98,-29),(.58,.064,.064),27)
# Leafless lindens
def twig(p,a,length,depth):
    x,y,z=p
    q=(x+sin(a)*length,y+cos(a)*length,z+.193*sin(x))
    art.sweep(11,lambda t:(x+(q[0]-x)*t+.061*length*sin(pi*t)*sin(y*5),y+(q[1]-y)*t,z+(q[2]-z)*t+.04*sin(t*pi)),hh.np.linspace(length*.038,length*.021,6),5)
    if depth:
        for s in [-1,1]:twig(q,a+s*(.36+.14*cos(x*5)),length*.674,depth-1)
mount('Street')
for x in [-8.21,1.29,7.77]:
    twig((x,-8,-12.8),.06*sin(x),3.55,7)
mount('Branches')
for x in range(-15,16,5):
    for i in range(6):
        a=i*pi/3
        art.tube(11,[(x+.17*sin(a),-3.25,-13+.17*cos(a)),(x+.26*sin(a),-2.73,-13+.26*cos(a))],.014)
    hh.lathe(11,x,-7.91,-13,[(0,.29),(.17,.29),(.26,.176),(1.2,.124),(1.3,.092)])
    hh.bead(10,x,-2.46,-13,.065,.126)
# Recessed lintels, gutters and wall ties in the courtyard
for x in range(-6,7,2):
    for i in range(6):
        y=-8+i*3.4
        for h in [-.97,.99]:box((x,y+h,12.584),(1.41,.126,.56),21)
        for s in [-1,1]:box((x+s*.595,y,12.673),(.107,1.98,.26),20)
        if (x+i)%5==0:box((x,y,12.732),(.99,1.721,.022),25)
for x in [-6,-4,-2,0,2,4,6]:
    for j in range(5):
        y=-4.6+j*3.4
        art.tube(20,[(x-.52,y+.49,12.574),(x+.52,y+.49,12.574)],.051)
        if (x+j)%4==1:
            box((x,y,12.737),(.96,1.76,.041),25)
            for k in range(6):
                art.tube(11,[(x-.55+k*.212,y-1,12.49),(x-.55+k*.212,y-.26,12.49)],.021)
            art.tube(11,[(x-.56,y-.265,12.49),(x+.56,y-.265,12.49)],.024)
for x in [-5,-1,3,5]:
    art.tube(11,[(x,-9,12.09),(x,-8.6,12.4),(x,12,12.4)],.095)
    for i in range(11):hh.ring(20,x,i*2-8,12.4,.109,.02)
for i in range(3):
    art.sweep(11,lambda t:(-7+14*t,4.4+i*.42-1.34*sin(pi*t),9.86+i*.48),.017)
mount('Petersburg')
