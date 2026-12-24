"""Damask bedspread, drawn at 1024 px. No runtime dependencies."""
from math import sin, cos, pi
from PIL import Image, ImageDraw
im=Image.new('RGB',(1024,1024),'#29464e')
pen=ImageDraw.Draw(im)
for i in range(0,1024,4):
    pen.line((i,0,i,1024),'#304854')
    pen.line((0,i,1024,i),'#293e49')
for u in range(-256,1280,256):
    for v in range(-256,1280,256):
        for j in range(4):
            a=j*pi/2
            def pt(x,y):
                return u+x*cos(a)-y*sin(a),v+x*sin(a)+y*cos(a)
            for side in [-1,1]:
                pen.line([pt(124*t,side*124*(1-t)) for t in [0,1]],'#778480',3)
                for i in range(6):
                    pen.line([pt(122*t,side*(121*(1-t)-9)) for t in [i/6,(i+.58)/6]],'#b09769',2)
                for b in [0,pi]:
                    points=[pt(39+43*cos(t),side*(19+18*sin(t))) for t in [i*pi/28+b for i in range(29)]]
                    pen.line(points,'#967955',4)
                pen.line([pt(39+17*cos(t),side*(19+13*sin(t))) for t in [i*pi/24 for i in range(49)]],'#d1b376',3)
            pen.polygon([pt(0,0),pt(34,-8),pt(103,0),pt(34,8)],'#62807c')
            pen.line((pt(0,0),pt(91,0)),'#d9b771',2)
        pen.ellipse((u-9,v-9,u+9,v+9),'#d5b270')
        pen.ellipse((u+119,v+119,u+137,v+137),'#9b7856')
im.save('assets/textures/atelier/linen.png')
