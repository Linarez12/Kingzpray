# Objetos con piezas moviles: skate, bici, lata, caps, marcador, chorreador, blackbook, autos y tren
import geo,numpy as np,json,math
from geo import *
parts={};blob=b''
def part(name,f,piv=(0,0,0)):
    global blob
    geo.G.__init__();f();m=geo.G;v=np.array(m.v,'<f4')-np.array(piv,'<f4');n=np.array(m.n,'<f4');c=(np.array(m.c)*255).clip(0,255).round().astype('<u1');u=np.array(m.u,'<f4');i=np.array(m.i,'<i4').ravel()
    parts[name]=[len(blob),len(v),len(i),*[float(q) for q in piv]];blob+=v.tobytes()+n.tobytes()+c.tobytes()+u.tobytes()+i.tobytes()
S=lambda c,z,col,em=0,B=None: deco(c,z,col,em,B=B)
wh=hx('f4eef8');pk=hx('ff4f8f');cy=hx('4fd8ff');dk=hx('2a2740');mt=hx('b8b6cc');bk=hx('1c1a2c');or_=hx('ff9a30')
# --- skate (z = adelante, origen en el piso)
def deck():
    n=11;zs=np.linspace(-.41,.41,n);y=lambda z:.098+max(0,abs(z)-.27)**1.25*.62;w=lambda z:.104*math.sqrt(max(.02,1-max(0,(abs(z)-.30)/.112)**2))
    for a,b in zip(zs,zs[1:]):
        P=lambda x,z,o:(x*w(z),y(z)+o+abs(x)*.006,z)
        geo.G.quad(P(-1,b,.012),P(-1,a,.012),P(1,a,.012),P(1,b,.012),bk);geo.G.quad(P(-1,b,.012),P(1,b,.012),P(1,a,.012),P(-1,a,.012),bk) if False else None
        geo.G.quad(P(-1,a,0),P(-1,b,0),P(1,b,0),P(1,a,0),pk if abs(a+b)>.35 else hx('5a30c0'))
        for s in(-1,1): q=[P(s,a,0),P(s,b,0),P(s,b,.012),P(s,a,.012)];geo.G.quad(*(q if s<0 else q[::-1]),hx('e0b070'))
    for z in(-.235,.235): S((0,.082,z),(.06,.03,.07),mt);tube((-.078,.050,z),(.078,.050,z),.013,mt,n=6);S((0,.064,z),(.10,.022,.03),mt)
    for z in(-.255,-.215,.215,.255): 
        for x in(-.02,.02): tube((x,.110,z),(x,.1125,z),.005,mt,n=5)
part('deck',deck)
def wheel(): tube((-.016,0,0),(.016,0,0),.030,wh,n=12);tube((.016,0,0),(-.016,0,0),.030,wh,n=12);tube((-.017,0,0),(.017,0,0),.012,pk,n=8);S((0,.018,0),(.034,.006,.006),cy)
part('swheel',wheel)
# --- bici fixie
R=(0,.33,-.45);F=(0,.33,.60);BB=(0,.29,-.03);ST=(0,.80,-.20);HT=(0,.84,.40);HB=(0,.70,.445)
def frame_():
    c=hx('7a3aff')
    for a,b,q in((BB,ST,.017),(BB,HB,.021),((0,.76,-.185),HT,.018)): tube(a,b,q,c,n=8)
    for s in(-.045,.045): tube((s*.6,BB[1],BB[2]),(s,R[1],R[2]),.010,c,n=6);tube((s*.35,.76,-.185),(s,R[1],R[2]),.009,c,n=6)
    tube(HB,HT,.024,pk,n=8);tube(ST,(0,.905,-.235),.013,mt,n=7);S((0,.925,-.245),(.13,.045,.16),bk);S((0,.928,-.13),(.06,.035,.16),bk);tube((-.05,.29,-.03),(.05,.29,-.03),.024,mt,n=8)
    tube((.052,.33,-.45),(.058,.33,-.45),.04,mt,n=10);[tube((.055,.29+q*1.0,-.03),(.055,.33+q*.42,-.45),.005,dk,n=4,cap=False) for q in(-.085,.085)];S((0,.86,-.30),(.05,.03,.02),hx('ff2040'),1.)
part('bframe',frame_)
def fork():
    c=hx('7a3aff');tube((0,.70,.447),(0,.655,.455),.030,c,n=8)
    for s in(-.052,.052): tube((s*.6,.66,.455),(s,F[1],F[2]),.012,c,n=6)
    tube(HT,(0,.925,.385),.015,mt,n=7);tube((0,.925,.385),(0,.935,.440),.014,mt,n=6);tube((-.25,.945,.435),(.25,.945,.435),.0125,bk,n=7)
    for s in(-1,1): tube((s*.25,.945,.435),(s*.30,.945,.425),.0125,bk,n=7);tube((s*.18,.945,.435),(s*.305,.945,.425),.0165,pk,n=8)
    tube((0,.88,.445),(0,.88,.485),.03,mt,n=8);tube((0,.88,.485),(0,.88,.489),.026,hx('fff4d0'),1.,n=8)
part('bfork',fork,HT)
def bw(c):
    def f():
        n=22;P=lambda a,rr,x:(x,rr*math.cos(a),rr*math.sin(a))
        for i in range(n):
            a,b=i*2*math.pi/n,(i+1)*2*math.pi/n
            for r0,r1,x0,x1,cc in((.330,.318,0,.016,bk),(.318,.302,.016,.014,bk),(.302,.284,.013,.011,c)):
                for s in(-1,1): q=[P(a,r0,s*x0),P(b,r0,s*x0),P(b,r1,s*x1),P(a,r1,s*x1)];geo.G.quad(*(q if s>0 else q[::-1]),cc)
            geo.G.quad(P(a,.284,-.011),P(a,.284,.011),P(b,.284,.011),P(b,.284,-.011),c)
        tube((-.04,0,0),(.04,0,0),.020,mt,n=8)
        for i in range(12): a=i*math.pi/6;s=.02*(-1)**i;tube((s,0,0),(0,.29*math.cos(a),.29*math.sin(a)),.0022,mt,n=3,cap=False)
    return f
part('bwheel',bw(cy));part('bwheel2',bw(pk))
def crank():
    n=20
    for i in range(n): a,b=i*2*math.pi/n,(i+1)*2*math.pi/n;p=lambda t,q:(-.055,q*math.cos(t),q*math.sin(t));q=[p(a,.088),p(b,.088),p(b,.066),p(a,.066)];geo.G.quad(*q,mt);geo.G.quad(*q[::-1],mt)
    S((-.055,0,0),(.004,.15,.02),mt);S((-.075,-.0825,0),(.014,.185,.024),dk);S((.075,.0825,0),(.014,.185,.024),dk)
part('crank',crank)
part('pedal',lambda:S((0,0,0),(.095,.022,.075),pk))
# --- lata (origen al centro, y arriba, z = hacia donde sale la pintura)
part('canbody',lambda:(tube((0,-.088,0),(0,-.080,0),.030,mt,n=14,r2=.0325),tube((0,-.080,0),(0,.066,0),.0325,wh,n=16),[tube((0,q,0),(0,q+.012,0),.0332,dk,n=16,cap=False) for q in(-.05,.035)],S((0,-.010,.0325),(.026,.040,.003),dk)))
part('canlabel',lambda:(tube((0,-.036,0),(0,.033,0),.0336,wh,n=16,cap=False),tube((0,.066,0),(0,.084,0),.0325,wh,n=16,r2=.020)))
part('canvalve',lambda:(tube((0,.084,0),(0,.090,0),.014,mt,n=10),tube((0,.088,0),(0,.097,0),.0035,wh,n=6)))
def cap(c,h,w,noz): return lambda:(tube((0,0,0),(0,h,0),w,c,n=12,r2=w*.88),S((0,h*.55,w*.90),(noz*2,noz*2,.004),bk),S((0,h*.92,-w*.2),(w*1.1,.002,w*.9),tuple(k*.8 for k in c)))
part('cap_skinny',cap(hx('f4f0ff'),.015,.0075,.0012));part('cap_soft',cap(hx('ff9ac8'),.016,.0085,.0018));part('cap_fat',cap(hx('ff5a3a'),.018,.0105,.0030));part('cap_calig',cap(hx('4fd8ff'),.018,.0105,.0024))
# --- marcador y chorreador (origen en el agarre, y = hacia la punta)
part('marker',lambda:(tube((0,-.055,0),(0,.035,0),.0125,dk,n=12),tube((0,-.020,0),(0,.022,0),.0130,wh,n=12,cap=False),tube((0,.035,0),(0,.050,0),.0125,mt,n=10,r2=.0085),S((0,.057,0),(.012,.016,.006),bk)))
part('marklabel',lambda:tube((0,-.045,0),(0,-.022,0),.0131,wh,n=12,cap=False))
part('mop',lambda:(tube((0,-.075,0),(0,.030,0),.0225,hx('d8d2ea'),n=14),tube((0,.030,0),(0,.044,0),.0225,dk,n=12,r2=.015),tube((0,.044,0),(0,.054,0),.0150,dk,n=10)))
part('moplabel',lambda:(tube((0,-.060,0),(0,.012,0),.0229,wh,n=14,cap=False),tube((0,.054,0),(0,.066,0),.0145,wh,n=10,r2=.012)))
# --- blackbook: lomo en x=0, se abre en +/-x
part('bookL',lambda:(S((-.075,0,0),(.150,.005,.21),bk),S((-.073,.006,0),(.142,.008,.20),hx('f2ead8')),S((-.12,-.003,.02),(.05,.002,.07),pk)));part('bookR',lambda:(S((.075,0,0),(.150,.005,.21),bk),S((.073,.006,0),(.142,.008,.20),hx('f2ead8')),S((.04,-.003,-.05),(.05,.002,.05),cy)))
# --- auto en movimiento (taxi) y tren
def taxi(col):
    def f():
        S((0,.52,0),(1.68,.50,4.2),col);S((0,.80,.0),(1.62,.10,3.9),col);S((0,1.06,-.15),(1.42,.50,2.1),hx('241f44'));S((0,1.33,-.15),(1.38,.06,1.95),col);S((0,1.43,-.1),(.42,.14,.20),hx('ffe0a0'),1.)
        for a in(-.78,.78):
            for c in(-1.3,1.3): tube((a-.09,.31,c),(a+.09,.31,c),.31,bk,n=12);tube((a+.09,.31,c),(a-.09,.31,c),.31,bk,n=12)
        for a in(-.60,.60): S((a,.60,2.105),(.36,.17,.02),hx('fff2c8'),1.);S((a,.64,-2.105),(.38,.14,.02),hx('ff1840'),1.)
        S((0,.45,2.105),(.6,.12,.02),dk);S((0,.5,-2.105),(.5,.14,.02),wh,.3)
    return f
part('car0',taxi(hx('e8a020')));part('car1',taxi(hx('d8d4ec')));part('car2',taxi(hx('c02850')));part('car3',taxi(hx('3a3a9a')))
def train():
    S((0,1.75,0),(2.7,2.7,17.6),hx('d8d4ec'));S((0,1.02,0),(2.74,.34,17.62),pk);S((0,3.14,0),(2.3,.14,17),hx('5a5684'));S((0,.32,0),(2.1,.3,15),bk)
    for z in np.arange(-7.6,7.7,1.7):
        for s in(-1,1): S((s*1.36,2.02,z),(.02,.95,1.25),hx('ffe6b0'),1.); S((s*1.375,1.85+.0,z+.2*s),(.01,.55,.26),hx('4a2a5a'),.0) if int(z*10)%3 else None
    for s in(-1,1): S((0,2.05,s*8.82),(2.2,.95,.02),hx('ffe6b0'),1.);[S((q,1.15,s*8.83),(.3,.18,.02),hx('fff6d8') if s>0 else hx('ff2040'),1.) for q in(-.9,.9)]
part('train',train)
open(OUT+'props.bin','wb').write(blob);json.dump(parts,open(OUT+'props.json','w'));print(len(parts),'piezas',len(blob)//1024,'KB')
