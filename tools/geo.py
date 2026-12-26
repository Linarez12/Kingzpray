# Barrio KURENAI (120 x 120 m). Cada pieza solida registra su colision exacta (caja / cilindro) al mismo tiempo que su malla.
import numpy as np,json,math,os
HERE=os.path.dirname(__file__);OUT=HERE+'/../data/';REG=json.load(open(HERE+'/reg.json'))
hx=lambda h:tuple(int(h[i:i+2],16)/255 for i in(0,2,4)); r=np.random.default_rng(77); pick=lambda l:l[int(r.integers(len(l)))]
UP=np.array((0.,1,0)); CELL=20.0
class M:
    def __init__(s): s.v=[];s.n=[];s.c=[];s.u=[];s.i=[];s.m=[]
    def quad(s,a,b,c,d,col,em=0,uv=None,nn=None):
        a,b,c,d=[np.asarray(q,float) for q in(a,b,c,d)];n=np.cross(b-a,d-a);n=n/(np.linalg.norm(n)+1e-12);k=len(s.v)
        s.m.append(MT[0] if uv is None or len(uv)<5 else uv[4]);uv=uv[:4] if uv else None
        s.v+=[a,b,c,d];s.n+=nn or [n]*4;s.c+=[(*col,em)]*4;s.u+=uv or [(0,0)]*4;s.i+=[(k,k+2,k+1),(k,k+3,k+2)]
MT=[0] # material actual: 0 yeso 1 azulejo 2 ladrillo 3 lamina 4 madera 5 baldosa 6 metal liso, 20+ ventana
G=M();SG=M();SC=M();COL=[];SPOT=[];RAIL=[];LIGHT=[];LADDER=[];SEAT=[];LAMP=[]
def basis(ry=0,rx=0,rz=0):
    cy,sy=math.cos(ry),math.sin(ry);cx,sx=math.cos(rx),math.sin(rx);cz,sz=math.cos(rz),math.sin(rz)
    return np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])@np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
def box(c,z,col,em=0,ry=0,skip='',solid=True,B=None,vis=True,flag=0):
    c=np.asarray(c,float);x,y,w=[q/2 for q in z];B=basis(ry) if B is None else B;P=lambda a,b,d:c+B@np.array((a*x,b*y,d*w))
    if solid: COL.append((0,*c,x,y,w,*B.T.ravel(),flag))
    if not vis: return
    F=dict(f=((-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)),b=((1,-1,-1),(-1,-1,-1),(-1,1,-1),(1,1,-1)),r=((1,-1,1),(1,-1,-1),(1,1,-1),(1,1,1)),l=((-1,-1,-1),(-1,-1,1),(-1,1,1),(-1,1,-1)),t=((-1,1,1),(1,1,1),(1,1,-1),(-1,1,-1)),d=((-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1)))
    for k,q in F.items():
        if k not in skip: G.quad(*[P(*e) for e in q],col,em)
def deco(c,z,col,em=0,ry=0,skip='',B=None): box(c,z,col,em,ry,skip,False,B)
def tube(a,b,ra,col,em=0,n=8,r2=None,cap=True,solid=False):
    a=np.asarray(a,float);b=np.asarray(b,float);d=b-a;L=np.linalg.norm(d);d=d/L;h=np.cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0));h/=np.linalg.norm(h);q=np.cross(d,h);r2=ra if r2 is None else r2
    N=[h*math.cos(t)+q*math.sin(t) for t in np.arange(n)*2*math.pi/n]
    for i in range(n):
        j=(i+1)%n; G.quad(a+N[i]*ra,a+N[j]*ra,b+N[j]*r2,b+N[i]*r2,col,em,nn=[N[i],N[j],N[j],N[i]] if n>5 else None)
    if cap:
        for i in range(1,n-1,2): G.quad(b+N[0]*r2,b+N[i]*r2,b+N[i+1]*r2,b+N[(i+2)%n]*r2,col,em,nn=[d]*4)
    if solid: B=np.stack([h,d,np.cross(h,d)],1);R=max(ra,r2);COL.append((1,*((a+b)/2),R,L/2,R,*B.T.ravel(),0))
def wire(a,b,sag,ra=.012,col=(.05,.04,.09),n=8):
    a=np.asarray(a,float);b=np.asarray(b,float);P=[a+(b-a)*t-np.array((0,sag*4*t*(1-t),0)) for t in np.linspace(0,1,n+1)]
    for p,q in zip(P,P[1:]): tube(p,q,ra,col,n=3,cap=False)
def uv(n): a,b,c,d=REG[n];return[(a,d),(c,d),(c,b),(a,b)]
def sign(name,o,u,w,h,n,em=1.,back=True,t=.14,frame=(.10,.08,.16),solid=True):
    o=np.array(o,float);u=np.array(u,float);n=np.array(n,float);f=o+n*.012;SG.quad(f,f+u*w,f+u*w+UP*h,f+UP*h,(1,1,1),em,uv(name));box(o+u*w/2+UP*h/2-n*t/2,(w+.07,h+.07,t),frame,ry=math.atan2(n[0],n[2]),solid=solid)
    if back: f=o-n*(t+.012);SG.quad(f+u*w,f,f+UP*h,f+u*w+UP*h,(1,1,1),em,uv(name))
def screen(k,o,u,w,h,n,t=.3):
    o=np.array(o,float);u=np.array(u,float);n=np.array(n,float);f=o+n*.02;x,y=(k%4)/4,(k//4)/2;SC.quad(f,f+u*w,f+u*w+UP*h,f+UP*h,(1,1,1),1,[(x+.002,y+.498),(x+.248,y+.498),(x+.248,y+.002),(x+.002,y+.002)])
    box(o+u*w/2+UP*h/2-n*t/2,(w+.3,h+.3,t),(.08,.07,.13),ry=math.atan2(n[0],n[2])); LIGHT.append((*(o+u*w/2+UP*h*.4+n*2.6),*[(1,.35,.65),(1,.4,.7),(.6,.4,1),(1,.35,.5),(.4,.7,1),(1,.55,.55),(1,.5,.3),(1,.45,.7)][k],1.5,13))
def light(p,c,e=1.5,R=10): LIGHT.append((*p,*hx(c),e,R))
def lantern(p,col=hx('ff5a3c')):
    p=np.array(p,float);tube(p,p+(0,.06,0),.08,(.1,.08,.12),n=6);R=[.10,.18,.19,.18,.10]
    for i in range(4): tube(p-UP*.105*(i+1),p-UP*.105*i,R[i+1],col,1.,n=8,r2=R[i],cap=False)
def ac(c,ry,solid=True):
    box(c,(.78,.56,.32),hx('b9b7c6'),ry=ry,solid=solid);n=np.array((math.sin(ry),0,math.cos(ry)));u=np.array((math.cos(ry),0,-math.sin(ry)));a=np.array(c)+n*.16-u*.12;tube(a,a+n*.015,.20,hx('3f4157'),n=10)
WC=[hx('ffcf86'),hx('ffb066'),hx('ff9fd0'),hx('b7a6ff'),hx('8fd8ff'),hx('ffe6b0')]
def facade(o,u,n,w,h,col,y0=0,gh=3.4,fh=2.9,lit=.5,style='shop',det=1.,first=None):
    """decora una cara. o=esquina inferior izquierda vista de frente."""
    o=np.array(o,float);u=np.array(u,float);n=np.array(n,float);ry=math.atan2(n[0],n[2]);P=lambda a,b,c=0:o+u*a+UP*b+n*c;dk=tuple(c*.60 for c in col);lt=tuple(min(1,c*1.22) for c in col)
    if style=='blank': 
        for b in np.arange(2.9,h,2.9): deco(P(w/2,b,.02),(w,.06,.04),dk,ry=ry,skip='b')
        return
    nb=max(1,int(w/2.0));bw=w/nb;nf=int((h-gh+.4)/fh)
    for f in range(nf):
        y=gh+f*fh;deco(P(w/2,y+.02,.03),(w,.12,.06),dk,ry=ry,skip='b');bal=r.random()<.30*det;far=y>11
        for b in range(nb):
            x=(b+.5)*bw;ww,wh=min(1.45,bw*.70),1.40;on=r.random()<lit;c=pick(WC) if on else hx('231f45')
            if not far: deco(P(x,y+1.45,.02),(ww+.14,wh+.14,.04),lt if b%2 else dk,ry=ry,skip='b')
            wk=int(r.integers(12)) if on else 12+int(r.integers(4)); a=P(x-ww/2,y+1.45-wh/2,.052)
            G.quad(a,a+u*ww,a+u*ww+UP*wh,a+UP*wh,c if on else hx('3a3a6a'),.80 if on else 0,[(0,1),(1,1),(1,0),(0,0),20+wk])
            if not far:
                deco(P(x,y+1.45,.060),(.05,wh,.02),dk,ry=ry,skip='btd');deco(P(x,y+1.45-wh/2-.05,.10),(ww+.24,.07,.20),lt,ry=ry)
                if not bal and r.random()<.30*det: ac(P(x+r.random()*.2-.1,y+.42,.21),ry,solid=y<9)
        if bal and not far:
            box(P(w/2,y+.10,.45),(w*.94,.12,.90),dk,ry=ry);box(P(w/2,y+.62,.87),(w*.94,.92,.05),hx('2e2b4a'),ry=ry,vis=False)
            for k in np.arange(w*.04,w*.97,.24): deco(P(k,y+.62,.87),(.03,.9,.03),hx('4a4570'),ry=ry,skip='td')
            deco(P(w/2,y+1.09,.87),(w*.94,.05,.06),hx('5a5488'),ry=ry)
            if r.random()<.7:
                for k in range(3): deco(P(.3+w*.2+k*.42,y+1.42,.70),(.36,.6,.02),pick([hx('d9d2e8'),hx('d0406a'),hx('5b78c0'),hx('e0a050')]),ry=ry)
    for x in(.14,w-.14): tube(P(x,0 if y0<.1 else 0,.06),P(x,h,.06),.045,dk,n=5,cap=False)
    if style=='shop':
        k=first or pick(['s0','s1','s2','s3']);SG.quad(P(.25,.30,.03),P(w-.25,.30,.03),P(w-.25,2.45,.03),P(.25,2.45,.03),(1,1,1),.95,uv(k));deco(P(w/2,.15,.05),(w-.3,.30,.1),dk,ry=ry)
        c=pick([hx('d0305a'),hx('4a3ab0'),hx('e07a3a'),hx('2f5ac0')]);a,b,cc,d=P(.1,2.45,1.0),P(w-.1,2.45,1.0),P(w-.1,2.90,.05),P(.1,2.90,.05);ns=max(2,int(w/.55))
        box(P(w/2,2.66,.52),(w-.2,.42,.98),c,ry=ry,vis=False)
        for q in range(ns):
            t0,t1=q/ns,(q+1)/ns;k=c if q%2 else hx('efe2ea');G.quad(a+(b-a)*t0,a+(b-a)*t1,d+(cc-d)*t1,d+(cc-d)*t0,k);G.quad(a+(b-a)*t0-UP*.18,a+(b-a)*t1-UP*.18,a+(b-a)*t1,a+(b-a)*t0,k)
        hw=min(w*.82,4.4);sign(f'h{r.integers(12)}',P(w/2-hw/2,3.05,.13),u,hw,hw*.3,n,back=False,solid=False);light(P(w/2,2.0,1.6),pick(['ffb45a','ff5a9a','b070ff','ff7a4a','70a8ff']),1.35,8.5)
        if r.random()<.65: [lantern(P(w*q,2.35,1.08)) for q in np.linspace(.1,.9,max(2,int(w/1.3)))]
    if style=='shut':
        sw=w-.8;SG.quad(P(.4,.12,.03),P(w-.4,.12,.03),P(w-.4,2.75,.03),P(.4,2.75,.03),(1,1,1),0,uv('shut'));deco(P(w/2,2.90,.12),(sw+.2,.30,.24),dk,ry=ry)
def vsign(o,n,y,h): # letrero vertical perpendicular a la fachada
    o=np.array(o,float);n=np.array(n,float);w=h*.2857;s=np.cross(UP,n);a=o+n*.28+UP*y; nm=f'v{r.integers(12)}'
    if n@np.array((1,0,1))<0: sign(nm,a+n*w,-n,w,h,s if (np.cross(UP,s)@-n)>0 else -s)
    else: sign(nm,a,n,w,h,s if (np.cross(UP,s)@n)>0 else -s)
    for q in(.2,.8): deco(o+n*.14+UP*(y+h*q),(.30 if abs(n[0])>.5 else .06,.06,.30 if abs(n[2])>.5 else .06),(.1,.1,.16))
def block(x0,x1,z0,z1,y0,h,col,N='',S='',E='',W='',par=.0,lit=.5,roof=True,gh=3.4,first=None,det=1.):
    mm=MT[0]; MT[0]=[1,2,0,1,3,2,0][int(abs(x0*7+z0*13+h*3))%7]
    box(((x0+x1)/2,y0+h/2,(z0+z1)/2),(x1-x0,h,z1-z0),col,skip='d'); dk=tuple(c*.62 for c in col)
    for st,o,u,n,w in((N,(x1,y0,z1),(-1,0,0),(0,0,1),x1-x0),(S,(x0,y0,z0),(1,0,0),(0,0,-1),x1-x0),(E,(x1,y0,z0),(0,0,1),(1,0,0),z1-z0),(W,(x0,y0,z1),(0,0,-1),(-1,0,0),z1-z0)):
        u=np.cross(UP,n); o=np.array(o,float)
        c=np.array(((x0+x1)/2,y0,(z0+z1)/2));o=c+np.array(n)*((x1-x0)/2 if abs(n[0])>.5 else (z1-z0)/2)-u*w/2
        if st: facade(o,u,n,w,h,col,y0=y0,gh=gh if st in('shop','shut') else .6,lit=lit,style=st,first=first,det=det)
    if par>0:
        for c,z in((((x0+x1)/2,y0+h+par/2,z0+.1),(x1-x0,par,.2)),(((x0+x1)/2,y0+h+par/2,z1-.1),(x1-x0,par,.2)),((x0+.1,y0+h+par/2,(z0+z1)/2),(.2,par,z1-z0-.4)),((x1-.1,y0+h+par/2,(z0+z1)/2),(.2,par,z1-z0-.4))): box(c,z,dk,skip='d')
    MT[0]=mm
def spot(o,n,w,h,name): SPOT.append(dict(o=[float(q) for q in o],n=[float(q) for q in n],w=w,h=h,name=name)) # o = centro inferior del panel
def ladder(p,n,h): # escalera de gato trepable
    p=np.array(p,float);n=np.array(n,float);u=np.cross(UP,n);c=hx('c05080')
    for s in(-.24,.24): tube(p+n*.16+u*s,p+n*.16+u*s+UP*(h+.7),.025,c,n=5)
    for y in np.arange(.3,h+.3,.32): tube(p+n*.16-u*.24+UP*y,p+n*.16+u*.24+UP*y,.016,c,n=4,cap=False)
    LADDER.append((*p,*n,h))
def rail(a,b,posts=True,col=hx('ff4f8f'),ra=.035,y=None):
    a=np.array(a,float);b=np.array(b,float);tube(a,b,ra,col,n=7);RAIL.append((*a,*b));L=np.linalg.norm(b-a);m=(a+b)/2;d=(b-a)/L;h=np.cross(d,UP);h/=np.linalg.norm(h);COL.append((0,*m,.035,.035,L/2,*np.stack([h,np.cross(d,h),d],1).T.ravel(),2))
    if posts:
        for t in np.linspace(.08,.92,max(2,int(L/2))): p=a+(b-a)*t;tube(p,(p[0],p[1]-posts,p[2]),.028,hx('8a86a8'),n=5,solid=True,cap=False)
def wedge(x0,x1,z0,z1,y0,h,axis,sgn,col): # rampa recta; sube hacia sgn en 'x' o 'z'
    L=(x1-x0) if axis=='x' else (z1-z0);W=(z1-z0) if axis=='x' else (x1-x0);a=math.atan2(h,L);H=math.hypot(h,L);c=np.array(((x0+x1)/2,y0+h/2,(z0+z1)/2));t=.3
    if axis=='x': B=basis(rz=a*sgn);sz=(H,t,W)
    else: B=basis(rx=-a*sgn);sz=(W,t,H)
    n=B@UP;box(c-n*t/2,sz,col,B=B)
    # costados
    hi=x1 if axis=='x' and sgn>0 else x0;zz=z1 if sgn>0 else z0
    for s in(0,1):
        if axis=='x':
            z=z1 if s else z0;lo=x0 if sgn>0 else x1;p=[(lo,y0,z),(hi,y0,z),(hi,y0+h,z),(lo,y0+.001,z)]
        else: x=x1 if s else x0;lo=z0 if sgn>0 else z1;p=[(x,y0,lo),(x,y0,zz),(x,y0+h,zz),(x,y0+.001,lo)]
        G.quad(*p,tuple(k*.7 for k in col));G.quad(*p[::-1],tuple(k*.7 for k in col))
def quarter(c0,axis,sgn,W,R,h,col): # quarter pipe: tablones siguiendo un arco
    c0=np.array(c0,float);K=9;am=math.acos(1-h/R);A=[am*i/K for i in range(K+1)];d=np.array((sgn,0,0.) if axis=='x' else (0,0,sgn));s=np.cross(UP,d);pts=[c0+d*(R*math.sin(a))+UP*(R*(1-math.cos(a))) for a in A]
    for p,q in zip(pts,pts[1:]):
        f=(q-p)/np.linalg.norm(q-p);nn=np.cross(f,s);nn=nn if nn[1]>0 else -nn;xx=np.cross(nn,f);B=np.stack([xx,nn,f],1);box((p+q)/2-nn*.1,(W,.2,np.linalg.norm(q-p)+.012),col,B=B,skip='d')
    e=pts[-1];back=1.6;m=e+d*back/2;box((m[0],h/2+c0[1],m[2]),(back if axis=='x' else W,h,back if axis=='z' else W),tuple(k*.8 for k in col),skip='d')
    tube(e-s*W/2+UP*.02,e+s*W/2+UP*.02,.035,hx('e8e4ff'),n=7);RAIL.append((*(e-s*W/2+UP*.04),*(e+s*W/2+UP*.04)))
    for z in(-W/2,W/2):
        for p,q in zip(pts,pts[1:]): a=p+s*z;b=q+s*z;g=(a[0],c0[1],a[2]);k=(b[0],c0[1],b[2]);G.quad(g,k,b,a,tuple(k_*.6 for k_ in col));G.quad(a,b,k,g,tuple(k_*.6 for k_ in col))
def lamp(p,d,h=6.2,c='ffd9a0'): # farola de brazo curvo
    p=np.array(p,float);d=np.array(d,float);tube(p,p+UP*h,.09,hx('2c2a48'),n=7,r2=.055,solid=True);q=[p+UP*h+d*(1.1*(1-math.cos(a)))+UP*(1.0*math.sin(a)) for a in np.linspace(0,math.pi*.93,8)]
    for a,b in zip(q,q[1:]): tube(a,b,.045,hx('2c2a48'),n=5,cap=False)
    e=q[-1];tube(e,e+UP*.16,.20,hx('2c2a48'),n=8,r2=.07);tube(e-UP*.10,e,.13,hx('fff0d0'),1.,n=8,r2=.19);light(e-UP*1.2,c,1.7,11);LAMP.append(tuple(e-UP*.08))
def traffic(p,d,arm=3.4):
    p=np.array(p,float);d=np.array(d,float);tube(p,p+UP*5.6,.10,hx('4a3a6a'),n=7,solid=True);tube(p+UP*5.3,p+UP*5.3+d*arm,.06,hx('4a3a6a'),n=6);s=np.cross(UP,d)
    for k in(arm-.6,arm-2.2):
        c=p+UP*5.0+d*k;box(c,(.34 if abs(d[2])>.5 else 1.05,.36,.34 if abs(d[0])>.5 else 1.05),(.10,.09,.16),solid=False)
        for sd in(-1,1):
            for j,(cc,on) in enumerate(((hx('ff2a4a'),1),(hx('5a4418'),0),(hx('0f4a3a'),0))): q=c+d*(-.32+.32*j)+s*sd*.18;tube(q,q+s*sd*.03,.115,cc,on,n=10)
    light(p+UP*4.4+d*(arm-1),'ff2a4a',1.0,7);sign('st0',p+UP*4.0+d*.12-s*.02,d,1.5,.56,np.cross(d,UP),t=.05,solid=False)
def vend(o,n,i):
    o=np.array(o,float);n=np.array(n,float);u=np.cross(UP,n);box(o+u*.5+UP*.93-n*.36,(1.0,1.86,.72),[hx('d0305a'),hx('4a4ab8'),hx('d8d4e8')][i],ry=math.atan2(n[0],n[2]));f=o+n*.012;SG.quad(f+u*.03+UP*.08,f+u*.97+UP*.08,f+u*.97+UP*1.82,f+u*.03+UP*1.82,(1,1,1),.95,uv(f'm{i}'));light(o+u*.5+UP*1.2+n*.9,['ff8aa0','9ab0ff','e8e0ff'][i],.8,4.5)
def blob(c,rr,col,n=6,seed=0):
    q=np.random.default_rng(seed);th=np.linspace(0,math.pi,n);ph=np.linspace(0,2*math.pi,n*2)[:-1];R=1+.13*(q.random((n,len(ph)))-.5)*2
    def V(i,j): j%=len(ph);e=np.array((math.sin(th[i])*math.cos(ph[j]),math.cos(th[i]),math.sin(th[i])*math.sin(ph[j])));return np.array(c)+np.array(rr)*R[i,j]*e,e
    for i in range(n-1):
        for j in range(len(ph)):
            a,b,cc,d=V(i,j),V(i,j+1),V(i+1,j+1),V(i+1,j);G.quad(a[0],b[0],cc[0],d[0],col,nn=[a[1],b[1],cc[1],d[1]])
def tree(p,h=4.2,col='b04a90',seed=0):
    p=np.array(p,float);box(p+UP*.18,(1.3,.36,1.3),hx('4a4468'));tube(p,p+UP*h*.62,.11,hx('3a2440'),n=6,r2=.07,solid=True)
    q=np.random.default_rng(seed);MT[0]=8
    for _ in range(150): # hojas sueltas alrededor de la copa
        d=q.normal(size=3);d/=np.linalg.norm(d);c=p+UP*h*.80+d*np.array((1.55,1.0,1.55))*(.82+.28*q.random());t=np.cross(d,q.normal(size=3));t/=np.linalg.norm(t);b=np.cross(d,t);s=.10+.10*q.random();cc=tuple(np.minimum(1,np.array(hx(col))*(.8+.55*q.random())));G.quad(c-t*s,c-b*s*.6,c+t*s,c+b*s*.6,cc,nn=[d]*4);G.quad(c-t*s,c+b*s*.6,c+t*s,c-b*s*.6,cc,nn=[d]*4)
    for k in range(7): a=q.random()*6.3;blob(p+UP*(h*(.64+.065*k))+np.array((math.cos(a),0,math.sin(a)))*.55*(k<6)*1.25,(.95+.3*q.random(),.70,.95+.3*q.random()),tuple(np.array(hx(col))*(.72+.09*k)),9,seed*7+k)
    MT[0]=0
def car(p,ry,col): # estacionado
    p=np.array(p,float);B=basis(ry);Q=lambda a,b,c:p+B@np.array((a,b,c))
    box(Q(0,.52,0),(1.66,.52,4.1),col,ry=ry);box(Q(0,1.02,-.15),(1.44,.56,2.1),(.10,.09,.20),ry=ry);deco(Q(0,1.32,-.15),(1.36,.05,1.95),col,ry=ry)
    for a in(-.78,.78):
        for c in(-1.28,1.28): tube(Q(a-.09,.31,c),Q(a+.09,.31,c),.31,(.07,.06,.11),n=12);tube(Q(a*1.12-.01,.31,c),Q(a*1.12+.012,.31,c),.17,(.6,.6,.7),n=8)
    for a in(-.58,.58): deco(Q(a,.58,2.055),(.34,.16,.02),(.55,.52,.45),0,ry=ry);deco(Q(a,.62,-2.055),(.36,.14,.02),hx('8a1030'),.5,ry=ry)
def bench(p,ry): p=np.array(p,float);B=basis(ry);MT[0]=4;box(p+UP*.42,(1.7,.07,.46),hx('8a4a5a'),ry=ry);[box(p+B@np.array((a,.19,0)),(.08,.38,.40),hx('3a3658'),ry=ry) for a in(-.7,.7)];MT[0]=0;SEAT.append((*p,ry))
def bin_(p,c='3a5aa0'): tube(p,np.array(p)+UP*.85,.26,hx(c),n=10,r2=.29,solid=True)
def cone_(p): p=np.array(p,float);box(p+UP*.02,(.36,.04,.36),hx('e0502a'));tube(p+UP*.04,p+UP*.62,.13,hx('ff6a30'),n=8,r2=.03,solid=True);tube(p+UP*.26,p+UP*.38,.105,hx('f4eef8'),n=8,r2=.08,cap=False)
def crate(p,s=.7,c='a8683a',ry=0): MT[0]=4;box(np.array(p,float)+UP*s/2,(s,s,s),hx(c),ry=ry);[deco(np.array(p,float)+UP*s*q,(s+.02,.05,s+.02),tuple(k*.7 for k in hx(c)),ry=ry) for q in(.12,.88)];MT[0]=0
def dump(p,ry): p=np.array(p,float);MT[0]=3;box(p+UP*.60,(2.0,1.1,1.1),hx('34609a'),ry=ry);box(p+UP*1.18,(2.06,.08,1.16),hx('28406a'),ry=ry);B=basis(ry);spotn=B@np.array((0,0,1.));MT[0]=0;return p+spotn*.55,spotn
def pole(p,arm,h=7.8):
    p=np.array(p,float);arm=np.array(arm,float);tube(p,p+UP*h,.14,hx('6a6488'),n=7,r2=.10,solid=True)
    for y in(h-.35,h-1.,h-2.2): deco(p+UP*y,(1.9 if abs(arm[0])>.5 else .1,.09,.1 if abs(arm[0])>.5 else 1.9),hx('3f3c5c'))
    q=np.cross(arm,UP)*.32;tube(p+UP*(h-2.1)+q,p+UP*(h-1.25)+q,.23,hx('5c5a80'),n=8);return[p+UP*(y+.12)+arm*q for y in(h-.35,h-1.,h-2.2) for q in(-.85,-.4,.4,.85)]
def dump_mesh(m,name,cell):
    v=np.array(m.v,'<f4');n=np.array(m.n,'<f4');c=np.array(m.c,'<f4');u=np.array(m.u,'<f4');t=np.array(m.i,np.int64);ce=v[t].mean(1);k=[(int(math.floor(a/cell)) if abs(a)<64 else 99*int(np.sign(a)),int(math.floor(b/cell)) if abs(b)<64 else 99*int(np.sign(b))) for a,b in ce[:,[0,2]]];D={}
    for i,q in enumerate(k): D.setdefault(q,[]).append(i)
    meta=[];blob=b''
    for q,ix in D.items():
        tt=t[ix];us,inv=np.unique(tt.ravel(),return_inverse=True);a=b''.join([v[us].tobytes(),n[us].tobytes(),(c[us]*255).clip(0,255).round().astype('<u1').tobytes(),u[us].tobytes(),inv.astype('<i4').tobytes()])
        meta.append([len(blob),len(us),len(inv)]);blob+=a
    open(OUT+name+'.bin','wb').write(blob);print(name,'tris',len(t),'bloques',len(D),len(blob)//1024,'KB');return meta
def dump_city(m,name,cell,step=1.8):
    """subdivide, hornea luz de neon con sombras + luna + oclusion (bake.c) y guarda por bloques"""
    import ctypes,subprocess
    V=np.array(m.v,np.float32).reshape(-1,4,3);N=np.array(m.n,np.float32).reshape(-1,4,3);C=np.array(m.c,np.float32).reshape(-1,4,4)[:,0];U=np.array(m.u,np.float32).reshape(-1,4,2);MM=np.array(m.m,np.float32)
    lu=np.linalg.norm(V[:,1]-V[:,0],axis=1);lv=np.linalg.norm(V[:,3]-V[:,0],axis=1);ce=V.mean(1);near=(np.abs(ce[:,0])<62)&(np.abs(ce[:,2])<62)
    # descarta caras tapadas: su centro queda dentro de una caja solida
    out=[];quads=[]
    vs=[];ns=[];cs=[];us=[];cu=[];idx=[];cell_=[];k=0
    for q in range(len(V)):
        st=step if near[q] else 1e9; em=C[q,3]>.5; nu=1 if em else max(1,int(math.ceil(lu[q]/st-.15)));nv=1 if em else max(1,int(math.ceil(lv[q]/st-.15)))
        if abs(N[q,0,1])>.9 and ce[q,1]<-.1: continue
        a=np.linspace(0,1,nu+1,dtype=np.float32);b=np.linspace(0,1,nv+1,dtype=np.float32);A,B=np.meshgrid(a,b);A=A.ravel()[:,None];B=B.ravel()[:,None];W=lambda T:(T[0]*(1-A)+T[1]*A)*(1-B)+(T[3]*(1-A)+T[2]*A)*B
        vs.append(W(V[q]));ns.append(W(N[q]));w=len(A);cs.append(np.repeat(C[q][None],w,0));win=MM[q]>=20
        us.append(W(U[q]) if win else np.concatenate([A*lu[q],B*lv[q]],1));cu.append(np.repeat(np.array([[lu[q],lv[q],MM[q],0]],np.float32),w,0))
        g=(np.arange(nv)[:,None]*(nu+1)+np.arange(nu)).ravel()+k;idx.append(np.stack([g,g+nu+2,g+1,g,g+nu+1,g+nu+2],1).reshape(-1,3));cell_+=[(int(math.floor(ce[q,0]/cell)) if near[q] else 99*int(np.sign(ce[q,0])),int(math.floor(ce[q,2]/cell)) if near[q] else 99*int(np.sign(ce[q,2])))]*(nu*nv*2);k+=w
    v=np.concatenate(vs).astype('<f4');n=np.concatenate(ns).astype('<f4');n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;c=np.concatenate(cs);u=np.concatenate(us).astype('<f4');cu=np.concatenate(cu);t=np.concatenate(idx)
    so='/tmp/bake.so';subprocess.check_call(['gcc','-O3','-march=native','-ffast-math','-shared','-fPIC','-fopenmp','-o',so,HERE+'/bake.c','-lm']);L=ctypes.CDLL(so);f=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
    col=np.array(COL,np.float32).copy();li=np.array(LIGHT,np.float32).copy();o=np.zeros((len(v),5),np.float32);vv=v.copy();nn=n.copy();key=np.array(KEY,np.float32)
    L.bake(f(vv),f(nn),len(v),f(col),len(col),f(li),len(li),f(key),f(o))
    # mapa de luz de la calle
    R=480;gx,gz=np.meshgrid((np.arange(R)+.5)/R*120-60,(np.arange(R)+.5)/R*120-60);gv=np.stack([gx.ravel(),np.full(R*R,.01),gz.ravel()],1).astype(np.float32).copy();gn=np.tile(np.array([[0,1,0]],np.float32),(R*R,1)).copy();go=np.zeros((R*R,5),np.float32);L.bake(f(gv),f(gn),R*R,f(col),len(col),f(li),len(li),f(key),f(go))
    from PIL import Image
    im=np.concatenate([np.sqrt(np.clip(go[:,:3]/3,0,1)),go[:,3:4]],1).reshape(R,R,4);Image.fromarray((im*255).astype(np.uint8)).save(OUT+'../tex/ground.png')
    b0=np.concatenate([np.sqrt(np.clip(o[:,:3]/3,0,1)),o[:,3:4]],1);b0=(b0*255).round().astype('<u1');cu[:,3]=o[:,4];cc=(c*255).clip(0,255).round().astype('<u1');cu=cu.astype('<f4');p3=lambda a,b,d:(a.astype(np.float64)*65536+b*256.+d).astype('<f4')
    pk=np.stack([p3(cc[:,0],cc[:,1],cc[:,2]),p3(b0[:,0],b0[:,1],b0[:,2]),p3(cc[:,3],b0[:,3],(cu[:,3]*255).clip(0,255).round()),cu[:,2]],1).astype('<f4');D={}
    for i,q in enumerate(cell_): D.setdefault(q,[]).append(i)
    meta=[];blob=b''
    for q,ix in D.items():
        w,inv=np.unique(t[ix].ravel(),return_inverse=True);a=b''.join([v[w].tobytes(),n[w].tobytes(),pk[w].tobytes(),u[w].tobytes(),cu[w,:2].astype('<f4').tobytes(),inv.astype('<i4').tobytes()]);meta.append([len(blob),len(w),len(inv)]);blob+=a
    open(OUT+name+'.bin','wb').write(blob);print(name,'tris',len(t),'verts',len(v),'bloques',len(D),len(blob)//1024,'KB');return meta
KEY=(0,1,0)
