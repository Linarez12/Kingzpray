# Barrio KURENAI: usa las piezas de geo.py. Correr: python3 tools/city.py
from geo import *
import geo
# =========================================================== SUELO: calle y=0, aceras +.14
SW=.14; side=hx('8e93a3'); 
box((0,-.5,0),(150,1.,150),(.10,.09,.18),vis=False) # colision del piso
def walk(x0,x1,z0,z1): 
    geo.MT[0]=5;box(((x0+x1)/2,SW/2-.2,(z0+z1)/2),(x1-x0,SW+.4,z1-z0),side,skip='d');geo.MT[0]=0;return
    for x in np.arange(x0+1.5,x1-.2,1.5): deco((x,SW+.002,(z0+z1)/2),(.02,.004,z1-z0),hx('4f4674'),skip='bfrld')
    for z in np.arange(z0+1.5,z1-.2,1.5): deco(((x0+x1)/2,SW+.002,z),(x1-x0,.004,.02),hx('4f4674'),skip='bfrld')
for a in((-60,-6,6,60),(6,60,6,60),(-60,-6,-60,-6),(6,60,-60,-6)): walk(*a)
W_=hx('eef0f4')
def paint(c,z,col=W_): deco((c[0],.004,c[1]),(z[0],.008,z[1]),col,skip='bfrld')
for z in np.arange(-58,58,4):
    if abs(z)>9: paint((0,z),(.12,2))
    if abs(z)>9: paint((z,0),(2,.12))
for s in(-1,1):
    for q in np.arange(-5,5.1,1.0): paint((q,s*7.6),(.5,2.6));paint((s*7.6,q),(2.6,.5))
for s in(-1,1):
    for k in range(9): t=-4+k; deco((t,.005,t*s),(.5,.01,3.0),W_,ry=math.pi/4*s,skip='bfrld')
# =========================================================== MANZANA NE: comercios + yokocho (callejon de faroles)
pal=[hx(q) for q in('c9b79c','b5654e','6f8fa8','d8a07a','8fa694','7f9cc0','c9866f')]
def row(axis,fix,a0,a1,depth,face,hs,seed,skipn=None): # hilera de edificios sobre una calle
    geo.r=r=np.random.default_rng(seed);a=a0;i=0
    while a<a1-3:
        w=min(5.5+2.5*r.random(),a1-a); w=a1-a if a1-a-w<4 else w; h=hs[i%len(hs)];c=pick(pal);k={face:'shop' if r.random()<.80 else 'shut'}
        if axis=='z': X=(fix,fix+depth) if depth>0 else (fix+depth,fix);block(X[0],X[1],a,a+w,SW,h,c,par=.5,lit=.55,**k,**({} if h<12 else {'E' if face=='W' else 'W':'res'}));p=(fix,SW,a+w*(.2+.6*r.random()));n=(-1 if depth>0 else 1,0,0)
        else: Z=(fix,fix+depth) if depth>0 else (fix+depth,fix);block(a,a+w,Z[0],Z[1],SW,h,c,par=.5,lit=.55,**k);p=(a+w*(.2+.6*r.random()),SW,fix);n=(0,0,-1 if depth>0 else 1)
        if k[face]=='shut': fr=(fix,SW+.12,a+w/2) if axis=='z' else (a+w/2,SW+.12,fix);spot(np.array(fr)+np.array(n)*.035,n,round(w-.8,2),2.63,'Persiana %d'%(len(SPOT)+1))
        for q in range(2+(r.random()<.6)): 
            hh=2.4+1.6*r.random();y=4.2+(q%2)*3.9+r.random()*.5
            if y+hh<h+1.5: vsign(np.array(p)+(np.array((0,0,1.)) if axis=='z' else np.array((1.,0,0)))*((q-1)*1.7),n,y,hh)
        a+=w;i+=1
row('z',9.6,9.6,24,9,'W',[13,17,11],3)                  # avenida, lado este (norte)
row('x',9.6,18.6,40,9,'S',[10,14,16,12],4)               # calle transversal
screen(0,(9.4,9.5,10.4),(0,0,1),0.01,0.01,(-1,0,0)) if False else None
block(9.6,18.6,24,33,SW,20,hx('9a8f8a'),W='shop',N='res',par=.6);screen(2,(9.45,8.4,25.0),np.cross(UP,(-1,0,0)),7,7,(-1,0,0));vsign((9.6,SW,32.4),(-1,0,0),5,4.2)
# yokocho: pasillo x 18.6..22.6 (z 18.6..46) entre muros con puestos pequeños
geo.r=r=np.random.default_rng(9)
for i,z in enumerate(np.arange(18.6,45,4.4)):
    for sx,x0,x1,n in((1,22.6,27.6,'W'),(-1,14.0,18.6,'E')):
        if sx<0 and z<33: continue
        h=[3.6,4.4,5.6,4.2,6.4,5.0][(i*2+(sx>0))%6];block(x0,x1,z,z+4.4,SW,h,pick(pal),par=.3,lit=.8,det=.6,**{n:'shop'})
    a=np.array((18.7,3.7,z+2));b=np.array((22.5,3.7,z+2.4));wire(a,b,.25);[lantern(a+(b-a)*t-UP*.25*4*t*(1-t),hx(['ff5a3c','ff8ab0','ffc070'][k%3])) for k,t in enumerate((.18,.5,.82))]
light((20.6,2.8,24),'ff7a4a',1.6,9);light((20.6,2.8,32),'ff5a9a',1.5,9);light((20.6,2.8,41),'ffb060',1.6,9)
for z in(23.5,29.8,36.2,42.6): box((21.9,SW+.36,z),(.55,.72,.55),hx('9a5a4a'));tube((20.95,SW,z),(20.95,SW+.46,z),.17,hx('d0405a'),n=9,solid=True)
# fondo norte de la manzana y patio trasero con ruta de azoteas
block(27.6,34,18.6,30,SW,5.6,hx('c9b79c'),E='res',par=.0,lit=.6);block(27.6,34,30,40,SW,7.4,hx('a8b0b8'),E='res',N='',par=.0,lit=.6)
block(40,52,9.6,24,SW,9.4,hx('b5654e'),W='res',S='shop',N='blank',par=.4);block(40,52,27.5,42,SW,7.0,hx('8fa694'),W='blank',S='blank',par=.0);spot((39.96,SW+.15,34.8),(-1,0,0),9.0,2.8,'Muro del callejon')
# =========================================================== MANZANA NO: parque de skate + muro grande
geo.r=r=np.random.default_rng(21);cc=hx('b8bcc4');c2=hx('9098a8')
quarter((-15,SW,12),'x',1,0.1,1,.1,cc) if False else None
quarter((-37,SW,22),'x',-1,20,2.4,1.9,cc);quarter((-26,SW,36),'z',1,20,2.4,1.9,cc)
wedge(-27.5,-24.5,20,25,SW,1.0,'x',1,cc);box((-23,SW+.5,22.5),(3,1.0,5),cc);wedge(-21.5,-18.5,20,25,SW,1.0,'x',-1,cc);rail((-24.6,SW+1.5,25.4),(-21.4,SW+1.5,25.4),1.5)
box((-23,SW+.22,14.5),(8,.44,1.1),hx('e0784a'));RAIL.append((-27,SW+.46,13.95,-19,SW+.46,13.95));RAIL.append((-27,SW+.46,15.05,-19,SW+.46,15.05));tube((-27,SW+.44,13.95),(-19,SW+.44,13.95),.03,hx('e8e4ff'),n=5);tube((-27,SW+.44,15.05),(-19,SW+.44,15.05),.03,hx('e8e4ff'),n=5)
rail((-16,SW+.62,17),(-16,SW+.62,26),.6);rail((-13,SW+.42,28),(-13,SW+.42,35),.4,hx('4fd8ff'))
for i in range(4): box((-12.0,SW+.09*(4-i)-.0,10.4+.36*i+.0),(5,.18*(4-i),.36),c2)
wedge(-34,-31,13,16.5,SW,.8,'x',-1,cc)
block(-46,-9.6,41,50,SW,9.5,hx('9a8f8a'),S='blank',par=.5);box((-26,SW+.95,40.25),(20,1.9,1.5),cc,skip='d');spot((-26,SW+1.98,40.96),(0,0,-1),12.0,2.8,'MURO KURENAI');spot((-13.4,SW+.15,40.96),(0,0,-1),5.6,2.8,'Esquina del parque');screen(3,(-20.5,.5,0),(1,0,0),.01,.01,(0,0,-1)) if False else None
# pasarela para pintar el muro grande
box((-26,SW+1.0,39.6),(14,2.0,.02),cc,vis=False) if False else None
block(-52,-42.5,9.6,38,SW,12,hx('c9b79c'),E='blank',par=.5);spot((-42.46,SW+.15,16),(1,0,0),9.0,2.8,'Pared del bowl')
for p in((-11.5,20),(-11.5,31),(-30,11.2)): tree((p[0],SW,p[1]),4.6,'f088b8',int(p[1]))
for p,a in(((-18,10.8),0),((-22.5,10.8),0),((-10.9,25.5),-math.pi/2)): bench((p[0],SW,p[1]),a)
# =========================================================== MANZANA SE: ruta de parkour por azoteas
geo.r=r=np.random.default_rng(33)
block(9.6,18,-20,-9.6,SW,4.2,hx('b5654e'),W='shop',N='shop',par=.0,lit=.7);block(9.6,18,-30,-20,SW,6.2,hx('7f9cc0'),W='shop',par=.0,lit=.7);block(9.6,18,-43,-33.2,SW,7.6,hx('d8a07a'),W='shop',N='blank',E='res',par=.0,lit=.6)
block(21.5,30,-19,-9.6,SW,5.4,hx('8fa694'),N='shop',W='blank',par=.0,lit=.7);block(21.5,30,-31,-22,SW,7.6,hx('c9b79c'),W='blank',E='res',par=.0,lit=.6);block(21.5,33,-44,-34.4,SW,9.6,hx('6f8fa8'),W='res',N='res',par=.4,lit=.6)
block(33.4,44,-20,-9.6,SW,7.0,hx('c9866f'),N='shop',W='blank',E='res',par=.0,lit=.6);block(33.4,46,-31,-23,SW,9.2,hx('7f9cc0'),W='res',S='blank',par=.0,lit=.6)
spot((21.46,SW+.15,-14.3),(-1,0,0),8.0,2.8,'Callejon del gato');spot((21.46,SW+.15,-26.5),(-1,0,0),7.5,2.8,'Callejon del fondo');spot((33.36,SW+.15,-14.8),(-1,0,0),8.0,2.8,'Pasaje morado')
d0,n0=dump((19.0,SW,-12.2),math.pi/2);box((18.7,SW+1.3,-14.6),(1.3,2.6,1.6),hx('8a86a8'));box((18.75,SW+3.3,-19.2),(1.1,.16,2.2),hx('4a4570'))
dump((20.7,SW,-28.5),-math.pi/2);box((20.8,SW+1.25,-24.4),(1.2,2.5,1.5),hx('8a86a8'))
ladder((18.0,SW,-24.0),(1,0,0),6.2);ladder((30.0,SW,-15),(1,0,0),5.4);ladder((40,SW,18),(-1,0,0),9.4);ladder((34.0,SW,24),(1,0,0),5.6);ladder((-42.5,SW,26),(1,0,0),12)
box((31.7,SW+5.46,-26.5),(3.6,.10,.42),hx('b8762f')) if False else None
box((19.75,SW+6.24,-26.5),(3.7,.09,.40),hx('b06a4a'));box((31.7,SW+7.05,-13.4),(3.6,.09,.40),hx('b06a4a')) if False else None
for p in((12,4.2,-12.5),(15.6,6.2,-22.5),(12.2,7.6,-41),(24,5.4,-11.6),(27.5,7.6,-24),(36,7.0,-17.5),(42,9.2,-29)): 
    box((p[0],SW+p[1]+.5,p[2]),(1.6,1.0,1.1),hx('9a96b8'));tube((p[0],SW+p[1]+1.0,p[2]),(p[0],SW+p[1]+1.04,p[2]),.40,hx('3a3658'),n=12)
def tower(x,y,z,k=1.):
    hh=2.4*k;wd=hx('9a4a5a')
    for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): tube((x+a*.9*k,y,z+b*.9*k),(x+a*.8*k,y+hh,z+b*.8*k),.06*k,hx('2c2a48'),n=5,solid=True)
    tube((x,y+hh,z),(x,y+hh+2.0*k,z),1.12*k,wd,n=16,solid=True);tube((x,y+hh+2.0*k,z),(x,y+hh+2.7*k,z),1.3*k,hx('3a3860'),n=16,r2=.03);[tube((x,y+hh+q*k,z),(x,y+hh+q*k+.05,z),1.15*k,hx('4a2438'),n=16) for q in(.4,1.,1.6)]
tower(26.5,SW+9.6,-39,1.);tower(38.5,SW+7,-12.6,.9);tower(30.8,SW+7.4,36.5,.9);tower(14,SW+20,28.5,1.2)
rail((10.2,SW+4.26,-10.0),(17.4,SW+4.26,-10.0),False,hx('4fd8ff'));spot((13.8,SW+4.2+.1,-20.0+.03),(0,0,1),7.6,1.8,'Azotea baja');spot((13.8,SW+6.2+.0,-33.2+.035),(0,0,1),7.8,1.4,'Hueco') if False else None
box((13.8,SW+7.6+1.6,-42.6),(7.4,2.8,.2),hx('a59a8a'));[box((13.8+q,SW+7.6+.8,-42.9),(.12,1.6,.5),hx('3a3658')) for q in(-3,3)];spot((13.8,SW+7.65,-42.49),(0,0,1),7.0,2.7,'Valla de la azotea');screen(1,(17.4,SW+7.75,-42.72),(-1,0,0),7.2,2.9,(0,0,-1),.04)
wire((11,12,-22),(24,12.5,-38),1.4);wire((27,12,-24),(40,13,-16),1.2)
light((19.8,2.8,-15),'b070ff',1.5,9);light((19.8,2.8,-27),'ff5a9a',1.4,9);light((31.7,3.4,-15),'70a8ff',1.4,9);light((13.8,8.4,-25),'ff8a5a',1.2,10);light((26,9.6,-27),'b070ff',1.2,10);light((14,11,-38),'ff5ab0',1.4,11)
# =========================================================== MANZANA SO: konbini, estacionamiento, ramen, santuario
geo.r=r=np.random.default_rng(44)
block(-22,-9.6,-19,-9.6,SW,4.6,hx('d8d4ec'),E='shop',N='shop',par=.4,lit=1,first='s1');sign('h10',(-9.42,3.35,-11.0),(0,0,-1),5.2,1.3,(1,0,0),back=False,solid=False) if False else None
light((-15.8,2.8,-8.2),'dfe8ff',2.0,10);vend((-13.5,SW,-19.7),(0,0,-1),0);vend((-14.8,SW,-19.7),(0,0,-1),1);vend((-16.1,SW,-19.7),(0,0,-1),2)
for i in range(6): paint((-10.8-i*2.7,-24.6),(.08,4.6));deco((-10.8-i*2.7,SW+.004,-24.6),(.09,.008,4.8),W_,skip='bfrld')
car((-12.2,SW,-24.7),0,hx('c8305a'));car((-17.6,SW,-24.9),math.pi,hx('d8d4ec'));car((-23.0,SW,-24.6),0,hx('4a5ac0'))
block(-22,-9.6,-44,-31,SW,15,hx('8fa694'),E='shop',N='shut',par=.5);spot((-15.8,SW+.12,-30.965),(0,0,1),11.6,2.63,'Persiana del parqueo');screen(6,(-9.45,8.0,-42.0),np.cross(UP,(1,0,0)),6.4,6.4,(1,0,0));vsign((-9.6,SW,-32.6),(1,0,0),5,4.4)
# yatai de ramen
Y=np.array((-28.,SW,-13.));box(Y+UP*.5,(2.6,1.0,1.1),hx('9a4a3a'));box(Y+UP*1.02,(2.9,.07,1.5),hx('c07a4a'));box(Y+UP*2.35,(3.3,.12,2.4),hx('a02a4a'))
for a in(-1.35,1.35):
    for b in(-.5,.5): tube(Y+(a,0,b),Y+(a,2.35,b),.04,hx('5a3040'),n=5,solid=True)
for q in range(5): deco(Y+(-1.2+.6*q,1.98,1.05),(.54,.55,.03),hx('d0305a'))
lantern(Y+(-1.55,2.2,1.1));lantern(Y+(1.55,2.2,1.1));light(Y+(0,1.8,1.4),'ff9a50',2.0,8);sign('h0',Y+(-1.4,2.45,1.1),(1,0,0),2.8,.84,(0,0,1),solid=False)
for a in(-.9,0,.9): tube(Y+(a,0,1.25),Y+(a,.52,1.25),.17,hx('c8405a'),n=9,solid=True);SEAT.append((*(Y+(a,.10,1.25)),math.pi))
# santuario pequeño
T=np.array((-38.,SW,-30.));red=hx('d8304a')
for a in(-1.5,1.5): tube(T+(a,0,8),T+(a,3.6,8),.15,red,n=9,solid=True)
box(T+(0,3.65,8),(4.4,.26,.34),red);box(T+(0,3.92,8),(4.8,.14,.42),hx('2a2444'));box(T+(0,3.05,8),(3.3,.18,.2),red)
for i in range(3): box(T+(0,.12*(3-i)-.0,1.5+.0+.34*i),(3.4,.24*(3-i),.34),hx('b0b0b4'))
box(T+(0,.36,-.8),(4.6,.72,4.2),hx('b0b0b4'));box(T+(0,1.85,-1.3),(2.8,2.3,2.2),hx('8a3a4a'));box(T+(0,3.15,-1.3),(4.2,.3,3.6),hx('342f58'));box(T+(0,3.5,-1.3),(3.0,.4,1.4),hx('2a2648'));deco(T+(0,1.75,-.18),(1.2,1.6,.03),hx('ffcf86'),.7)
for a in(-2.,2.): tube(T+(a,0,4.6),T+(a,1.0,4.6),.12,hx('b0b0b4'),n=6,solid=True);box(T+(a,1.2,4.6),(.42,.4,.42),hx('ffc070'),.9);box(T+(a,1.46,4.6),(.62,.12,.62),hx('5a5480'))
light(T+(0,2.,3.5),'ffb060',1.6,10);tree(T+(-4,0,3),5.2,'ffa0c8',5);tree(T+(4,0,-2),5.6,'f090c0',6);tree(T+(4,0,6),4.4,'ffa0c8',8)
block(-52,-43.6,-44,-9.6,SW,10,hx('6f8fa8'),E='res',par=.4);box((-31,SW+.8,-44.4),(24,1.6,.25),hx('a8a49a'));spot((-31,SW+.05,-44.265),(0,0,1),14,1.5,'Barda del santuario')
# =========================================================== PERIMETRO: torres + tren elevado
geo.r=r=np.random.default_rng(55)
def tall(x0,x1,z0,z1,h,**k): block(x0,x1,z0,z1,0 if False else SW,h,pick([hx('3f4f6c'),hx('4a5a78'),hx('35445f'),hx('5a5f74')]),lit=.42,det=.0,par=.6,**k)
for a in range(-60,60,12):
    if abs(a+6)>6.1:
        tall(a,a+12,53.5,62,18+r.integers(14),S='res');tall(a,a+12,-62,-47.6,20+r.integers(14),N='res' if a<-8 or a>5 else 'shop')
        tall(-62,-53,a,a+12,18+r.integers(16),E='res');tall(54,62,a,a+12,18+r.integers(16),W='res')
for s in(-1,1): # cierres de avenida
    box((0,6,s*61),(14,12,2),hx('35445f'));box((s*61,6,0),(2,12,14),hx('35445f'))
    sign(f'h{1+(s>0)}',(-5*s*-1 if s<0 else 5,6.4,s*59.9),(1,0,0) if s<0 else (-1,0,0),10,3.,(0,0,-s),back=False,solid=False);sign(f'h{5+(s>0)}',(s*59.9,6.4,5 if s<0 else -5),(0,0,-1) if s<0 else (0,0,1),10,3.,(-s,0,0),back=False,solid=False)
    light((0,5,s*56),'ff4f9f',1.6,14);light((s*56,5,0),'6a8aff',1.6,14)
for x in(-55,-36,-17,2+14,34,53): # pilares del viaducto (z=-46)
    if abs(x)<9: continue
    box((x,3.4,-46),(1.1,6.6,1.3),hx('7c8494'))
box((0,7.0,-46),(122,.7,4.2),hx('66707f'));box((0,7.65,-43.95),(122,.6,.12),hx('8a93a3'));box((0,7.65,-48.05),(122,.6,.12),hx('8a93a3'));[deco((0,7.40,-46+q),(122,.1,.08),hx('b8b4d0')) for q in(-.7,.7)]
# =========================================================== AVENIDA: vida
geo.r=r=np.random.default_rng(66)
for z in(-50,-36,-22,-12.5,12.5,24,36,49):
    lamp((-6.7,SW,z),(1,0,0),c='ffb870' if z%2 else 'ffd0a0');lamp((6.7,SW,z+3 if abs(z)>13 else z),(-1,0,0),c='ff9a60')
for x in(-48,-34,-20,20,34,48): lamp((x,SW,6.7),(0,0,-1),c='ffc080');lamp((x+5,SW,-6.7),(0,0,1),c='ff9ac0')
traffic((6.6,SW,6.9),(-1,0,0));traffic((-6.6,SW,-6.9),(1,0,0));traffic((-6.9,SW,6.6),(0,0,-1));traffic((6.9,SW,-6.6),(0,0,1))
ps=[pole((-8.6,SW,z),(1,0,0)) for z in(-55,-41,-28,-21)];
for a,b in zip(ps,ps[1:]): [wire(a[i],b[i],.5+.1*(i%3)) for i in range(12)]
ps=[pole((x,SW,8.7),(0,0,1)) for x in(24,36,50)]; 
for a,b in zip(ps,ps[1:]): [wire(a[i],b[i],.45+.1*(i%3)) for i in range(12)]
for i in(0,4,8): wire(ps[0][i],(18.6,9.8,18),.5)
for z,s in((14,1),(-34,1),(29,-1)): sign('st1',(s*8.7,2.3,z),(-s,0,0) if s>0 else (1,0,0),1.2,.45,(0,0,-1) if s>0 else (0,0,1),t=.04,em=.5,solid=False);tube((s*8.75 if s>0 else s*8.65,SW,z),(s*8.75 if s>0 else s*8.65,2.9,z),.035,hx('7c8494'),n=5,solid=True)
vend((8.95,SW,33.6),(-1,0,0),0) if False else None
vend((-9.0,SW,-20.9),(1,0,0),1);vend((-9.0,SW,-22.2),(1,0,0),2);vend((39.4,SW,25.4),(-1,0,0),0)
for p in((8.3,-31.6),(-8.2,-29),(-8.2,10.8),(24.5,8.6),(39,-8.3)): bin_((p[0],SW,p[1]))
for p in((23.4,46.4),(24.2,47.1),(23.6,47.6),(19.0,-31.6),(35.0,41.6),(38.6,41)): crate((p[0],SW,p[1]),.55+.35*r.random(),pick(['a8683a','8a5a6a','5a5a9a']),r.random())
crate((35.6,SW,38.4),1.1);crate((35.6,SW,37.2),1.0,'8a5a6a');crate((35.7,SW+1.1,38.3),.9,'5a5a9a')
for p in((3.6,50.5),(1.8,50.8),(0,50.5),(-1.8,50.8)): cone_((p[0],0,p[1]))
for i in range(3): bench((8.4,SW,38+i*3.4),-math.pi/2)
for z in(-52,52): tree((-8.3,SW,z),4.8,'58a878',int(z)+60)
for z in(42,47): tree((8.3,SW,z),4.6,'68b088',int(z))
# parada de bus
box((-8.6,SW+1.25,31.6),(.10,2.5,4.2),hx('5a88c0'));box((-7.7,SW+2.55,31.6),(2.0,.10,4.6),hx('2c2a48'));[tube((-6.8,SW,31.6+q),(-6.8,SW+2.5,31.6+q),.04,hx('2c2a48'),n=6,solid=True) for q in(-2,2)];bench((-8.2,SW,31.6),math.pi/2);screen(4,(-8.50,SW+.7,32.6+.6),(0,0,-1),1.7,1.7,(1,0,0),.05);light((-7.4,2.2,31.6),'8ad0ff',1.4,7)
# publicidad en azoteas del cruce
screen(5,(9.6,SW+13.6,13.8),(0,0,-1),.01,.01,(-1,0,0)) if False else None
def bill(k,c,n,w,h): c=np.array(c,float);n=np.array(n,float);u=np.cross(UP,n);screen(k,c-u*w/2,u,w,h,n)
bill(0,(9.35,8.6,13.8),(-1,0,0),6.4,6.4);bill(7,(9.35,6.9,-26),(-1,0,0),5.6,2.8) if False else None
bill(3,(-9.35,SW+5.6,-14.3),(1,0,0),7.5,4.6);[box((-10.0,SW+5.2,-14.3+q),(.9,1.2,.12),hx('3a3658')) for q in(-3,3)]
bill(5,(14,SW+10.7,9.4),(0,0,-1),5.4,5.4);bill(4,(28,SW+6.5,9.35),(0,0,-1),4,4)
# parque: reflectores, guirnaldas y tubos de neon
for x,z in((-11,9.4),(-40.8,10.6),(-41.0,37.0),(-11,39.6)): tube((x,SW,z),(x,7.4,z),.08,hx('2c2a48'),n=6,solid=True);deco((x,7.5,z),(.9,.35,.5),hx('fff0dc'),1.);light((x*.80-5,4.6,24+(z-24)*.62),'ff9ac8' if x>-20 else '8a9aff',1.5,15)
light((-26,3.6,24),'ffb070',1.4,15)
for a_,b_ in(((-11,7.2,9.4),(-40.8,7.2,37)),((-11,7.2,39.6),(-40.8,7.2,10.6))):
    a_=np.array(a_);b_=np.array(b_);wire(a_,b_,1.5,n=14)
    for t in np.linspace(.04,.96,24): q=a_+(b_-a_)*t-UP*1.5*4*t*(1-t);tube(q-UP*.14,q-UP*.02,.05,hx(['ffd080','ff7ab0','8ad0ff'][int(t*24)%3]),1.,n=6,r2=.03)
def strip(a_,b_,cc,ra=.035): tube(a_,b_,ra,hx(cc),1.,n=5)
for z in(41,): strip((-46,SW+9.4,z-.06),(-9.6,SW+9.4,z-.06),'ff4f9f');strip((-9.55,SW+.2,z-.05),(-9.55,SW+9.4,z-.05),'ff4f9f')
strip((-42.44,SW+11.8,9.6),(-42.44,SW+11.8,38),'5a8aff')
for x,z,h,cc in((9.55,9.55,13,'ff4f9f'),(9.55,24.0,20,'5ad0ff'),(9.55,33.0,20,'5ad0ff'),(-9.55,-31.0,15,'b060ff'),(-9.55,-44.0,15,'b060ff'),(9.55,-9.6,4.2,'ffb060'),(9.55,-33.2,7.6,'ff4f9f')): strip((x,SW+.1,z),(x,SW+h,z),cc)
for z0,z1,y,cc in((9.6,24,3.95,'ff5ab0'),(24,33,3.95,'5ad0ff'),(-43,-33.2,3.95,'ffb060'),(-30,-20,3.95,'b060ff')): strip((9.40,y,z0+.1),(9.40,y,z1-.1),cc,.025)
bill(6,(9.35,SW+9.6,-26 if False else 28.4),(-1,0,0),.1,.1) if False else None
bill(4,(-9.35,SW+9.0,-35.2),(1,0,0),4.6,4.6)
for x,z,n_,k in((60-6.05,-24,(-1,0,0),1),(60-6.05,30,(-1,0,0),2),(-52.9,-24,(1,0,0),7),(-52.9,12-30,(1,0,0),0),(24,-47.55,(0,0,1),5),(-30,-47.55,(0,0,1),3),(-24,53.4,(0,0,-1),6),(30,53.4,(0,0,-1),0)): bill(k,(x,12.5,z),n_,8,8)
# ---- exterior: horizonte de luces (sin colision)
for i in range(120):
    a=r.random()*2*math.pi;R=78+r.random()*110;x,z=math.sin(a)*R,math.cos(a)*R;h=22+46*r.random()**1.6;w=9+9*r.random();c=pick([hx('26324e'),hx('2c3a58'),hx('1f2a44')]);box((x,h/2,z),(w,h,w),c,skip='d',solid=False);ry=0
    for y in np.arange(5,h-2,3.4):
        for sx,sz in((1,0),(-1,0),(0,1),(0,-1)):
            if (sx*x+sz*z)>0: continue
            for k in range(3):
                if r.random()<.40: deco((x+sx*(w/2+.03)+(k-1)*w*.3*(sz!=0),y,z+sz*(w/2+.03)+(k-1)*w*.3*(sx!=0)),(.02 if sx else w*.2,1.5,.02 if sz else w*.2),pick(WC),.75,skip='td'+('fb' if sx else 'rl'))
    if r.random()<.5: tube((x,h,z),(x,h+.5,z),.35,hx('ff2a4a'),1.,n=5)
# torre de radio original en el horizonte (norte)
X,Z0=18,128
for k in range(9):
    y0,y1=k*8,(k+1)*8;a,b=9*(1-k/9.6)**1.5+.5,9*(1-(k+1)/9.6)**1.5+.5
    for s,t in((-1,-1),(1,-1),(1,1),(-1,1)): tube((X+s*a,y0,Z0+t*a),(X+s*b,y1,Z0+t*b),.42,hx('ff6a3a'),.8,n=4,cap=False)
    for s,t,s2,t2 in((-1,-1,1,-1),(1,1,-1,1)): tube((X+s*a,y0,Z0+t*a),(X+s2*b,y1,Z0+t2*b),.2,hx('ff9a5a'),.7,n=4,cap=False)
deco((X,40,Z0),(9,3,9),hx('ffd9a0'),.9);tube((X,72,Z0),(X,86,Z0),.3,hx('ff4a5a'),1,n=5)
# ---- salida por bloques
import math as _m
# direccion de la luna: igual que la luz direccional del juego
_a,_b=-.95,.62;geo.KEY=(_m.sin(_b)*_m.cos(_a),-_m.sin(_a),_m.cos(_b)*_m.cos(_a))
me=dict(w=geo.dump_city(G,'w',CELL),s=dump_mesh(SG,'ws',CELL*2),b=dump_mesh(SC,'wb',200))
np.array(COL,'<f4').tofile(OUT+'col.bin');json.dump(dict(mesh=me,spots=SPOT,rails=[[float(q) for q in a] for a in RAIL],lights=[[round(float(q),3) for q in a] for a in LIGHT],ladders=[[float(q) for q in a] for a in LADDER],seats=[[float(q) for q in a] for a in SEAT]),open(OUT+'world.json','w'))
print('colisiones',len(COL),'spots',len(SPOT),'rails',len(RAIL),'luces',len(LIGHT))
