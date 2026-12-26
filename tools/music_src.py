# 90 BPM, 18 compases. Boom bap (MPC, swing) + city pop (Rhodes, bajo slap suave, cuerdas, campanas FM) en Fa menor / La bemol
import numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
SR=48000; BPM=90; B=60/BPM; BAR=4*B; N=int(48.0*SR); rng=np.random.default_rng(5)
L=np.zeros(N+SR*4);R=np.zeros(N+SR*4); SL=np.zeros_like(L);SR_=np.zeros_like(L); DUCK=np.ones_like(L)
def fl(x,t,f,o=2): return sosfilt(butter(o,f,t,fs=SR,output='sos'),x)
def add(x,t,g=1,p=0,rv=0):
    i=int(t*SR); n=min(len(x),len(L)-i)
    if n<=0 or i<0: return
    a,b=np.cos((p+1)*np.pi/4)*1.414,np.sin((p+1)*np.pi/4)*1.414
    L[i:i+n]+=x[:n]*g*a; R[i:i+n]+=x[:n]*g*b; SL[i:i+n]+=x[:n]*g*rv*a; SR_[i:i+n]+=x[:n]*g*rv*b
T=lambda d:np.arange(int(d*SR))/SR
mf=lambda m:440*2**((m-69)/12)
def crush(x,b=12): q=2**(b-1); return np.round(x*q)/q
# --- bateria
def kick():
    t=T(.38); f=48+95*np.exp(-t*38)+300*np.exp(-t*260); x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*9.5); x+=.35*fl(rng.normal(size=len(t)),'low',3500)*np.exp(-t*220); return crush(np.tanh(x*2.4)*.9)
def snare(v=1):
    t=T(.30); n=rng.normal(size=len(t)); x=.62*np.sin(2*np.pi*(188*t+3*np.exp(-t*60)))*np.exp(-t*24)+.40*np.sin(2*np.pi*331*t)*np.exp(-t*32)+.75*fl(n,'band',[900,7200])*np.exp(-t*17)+.35*fl(n,'high',5000)*np.exp(-t*34); return crush(np.tanh(x*1.7)*.85*v)
def hat(d=.05,v=1):
    t=T(d*5); x=sum(np.sign(np.sin(2*np.pi*f*t)) for f in (3180,4270,5330,6410,7790,8910))/6; x=fl(x+.8*rng.normal(size=len(t)),'high',7200)*np.exp(-t/d); return crush(x*.5*v,11)
def rim(): t=T(.06); return np.sin(2*np.pi*1720*t)*np.exp(-t*90)*.6
K=kick();S=snare();H=[hat(.028+.004*i) for i in range(4)];OH=hat(.16)
sw=.062*B*1.6 # swing de semicorcheas
def st(bar,s): return bar*BAR+s*B/4+(sw*.62 if s%2 else 0)
def drums(bar,fill=False):
    for s in ([0,7,10] if bar%2==0 else [0,3,10,11]):
        t=st(bar,s); add(K,t,.92); i=int(t*SR); d=np.arange(int(.22*SR))/SR; DUCK[i:i+len(d)]=np.minimum(DUCK[i:i+len(d)],1-.38*np.exp(-d*14))
    for s in (4,12): add(S,st(bar,s)+.012,.80,0,.16)
    if bar%4==3: add(snare(.35),st(bar,15),.6,0,.1)
    for s in range(0,16,2): add(H[s//2%4],st(bar,s)+rng.normal()*.002,.30*(1 if s%4==0 else .72),.22)
    for s in (7,15): 
        if rng.random()<.7: add(H[1],st(bar,s),.16,.22)
    if bar%2: add(OH,st(bar,14),.20,.22)
    if fill:
        for k,s in enumerate((12,13,14,14.5,15,15.5)): add(snare(.4+.1*k),bar*BAR+s*B/4,.7,0,.2)
# --- armonia: Dbmaj9 - C7#9 - Fm9 - Ebm9/Ab13 (color city pop)
CH=[([56,60,63,65,72],37),([52,58,63,67,72],36),([56,60,63,67,72],41),([54,58,61,65,70],39),]
A13=([54,60,65,70,72],44)
def rh(m,d,v=1):
    t=T(d+.8); f=mf(m); mod=np.sin(2*np.pi*f*t)*np.exp(-t*3.2)*1.25*v+.22*np.sin(2*np.pi*14*f*t)*np.exp(-t*16)*v; x=np.sin(2*np.pi*f*t+mod)*np.exp(-t*1.15); e=np.minimum(1,t/.004)*np.where(t>d,np.exp(-(t-d)*9),1); return x*e*(1+.16*np.sin(2*np.pi*4.6*t))*v
def strg(m,d,v=1):
    t=T(d+.9); f=mf(m); x=sum(((f*(1+c)*t+rng.random())%1*2-1) for c in (-.005,-.002,0,.003,.0055))/5; e=np.minimum(1,t/.30)*np.where(t>d,np.exp(-(t-d)*4),1); return fl(x,'low',2400)*e*v
def bass(m,d,v=1):
    t=T(d+.06); f=mf(m); x=np.sin(2*np.pi*f*t+.9*np.sin(2*np.pi*f*t)*np.exp(-t*7))+.30*np.sin(4*np.pi*f*t)*np.exp(-t*6); e=np.minimum(1,t/.004)*np.where(t>d,np.exp(-(t-d)*70),1)*np.exp(-t*.9); return np.tanh(x*1.5)*e*v*.8
def bell(m,d=1.2,v=1):
    t=T(d); f=mf(m); return np.sin(2*np.pi*f*t+1.6*np.sin(2*np.pi*3.5*f*t)*np.exp(-t*7))*np.exp(-t*3.6)*v
def lead(m,d,v=1,b=0): # sinte suave tipo saxo/voz
    t=T(d+.15); f=mf(m)*2**(b/12*np.exp(-t*18))*(1+.006*np.sin(2*np.pi*5.4*t)*np.clip((t-.18)*4,0,1)); p=np.cumsum(f)/SR; x=((p%1)*2-1)*.6+np.sign(np.sin(2*np.pi*p))*.25; e=np.minimum(1,t/.018)*np.where(t>d,np.exp(-(t-d)*28),1); return fl(fl(x,'low',2100),'high',220)*e*v
def chord(bar,full=True,strs=True):
    c,r=CH[bar%4]
    hits=[(0,2.6),(6,.7),(11,1.0)] if bar%2==0 else [(0,1.6),(5,.6),(8,1.6),(14,.5)]
    for s,d in hits:
        cc=A13[0] if bar%4==3 and s>=8 else c
        for k,m in enumerate(cc): add(rh(m,d*B*.62,.75+.1*rng.random()),st(bar,s)+k*.006,.105,(k-2)*.22,.35)
    if strs: 
        for k,m in enumerate(c[1:]): add(strg(m+12,BAR*.96),bar*BAR,.050,(k-1.5)*.5,.7)
def bline(bar):
    r=CH[bar%4][1]; r2=A13[1]-12 if bar%4==3 else r
    for s,m,d in [(0,r,.9),(3,r+12,.18),(6,r,.35),(7,r+7,.3),(10,r2 if bar%4==3 else r,.6),(13,(r2 if bar%4==3 else r)+10,.2),(14,(r2 if bar%4==3 else r)+12,.3)]: add(bass(m,d*B*.8),st(bar,s),.40)
MEL={0:[(0,72,1.4),(6,75,.6),(8,77,1.0),(12,80,.9)],1:[(0,79,1.2),(5,75,.5),(8,76,1.6)],2:[(2,75,.5),(4,77,.6),(7,80,.7),(10,84,1.4)],3:[(0,82,1.0),(4,80,.5),(6,77,.7),(9,75,.5),(11,72,1.2)]}
def mel(bar,v=1):
    for s,m,d in MEL[bar%4]: add(lead(m,d*B*.9,v,-1.2),st(bar,s),.085,-.12,.6)
def arp(bar,v=1):
    c=CH[bar%4][0]
    for i,s in enumerate(range(0,16,3)): add(bell(c[(i*2)%5]+24,1.1,v),st(bar,s),.040,.55*(-1)**i,.8)
def riser(t0,d): 
    t=T(d); x=rng.normal(size=len(t)); o=np.zeros_like(x); 
    for a,b,f in ((0,.4,1200),(.3,.75,2600),(.65,1,5200)): w=np.clip(1-abs((t/d-(a+b)/2)/((b-a)/2)),0,1); o+=fl(x,'band',[f*.6,f*1.5])*w
    add(o*(t/d)**2,t0,.18,0,.5)
def crash(t): x=fl(rng.normal(size=int(1.8*SR)),'high',3800)*np.exp(-T(1.8)*2.4); add(x,t,.13,-.2,.5)
def scratch(t,p=1): # transformer con ruido vocal
    d=.30; u=T(d); f=380+520*np.abs(np.sin(2*np.pi*u*6.5*p)); ph=np.cumsum(f)/SR; x=fl(((ph%1)*2-1)+.5*rng.normal(size=len(u)),'band',[600,3200])*np.abs(np.sin(2*np.pi*u*6.5*p))**.6; add(np.tanh(x*2)*np.minimum(1,(d-u)*40),t,.16,.3,.25)
# --- forma: 0-1 intro | 2-3 callejon | 4-7 azoteas | 8-9 neon | 10-15 pintura | 16-17 remate
for b in range(18):
    chord(b,strs=b>=4)
    if b>=2 and b<17: 
        if b not in (9,): drums(b,fill=b in (3,15))
        else:
            for s in (0,): add(K,st(b,s),.9)
            for s in range(0,16,4): add(rim(),st(b,s),.35,.2,.4)
    if b>=2 and b<17: bline(b)
    if 4<=b<8 or 12<=b<16: mel(b)
    if b in (0,1,8,9,10,11,14,15,16): arp(b)
for t in (2,4,8,10,16): crash(t*BAR)
riser(1.25*BAR,.75*BAR); riser(9.25*BAR,.75*BAR); riser(15*BAR,BAR)
for t in (1.75,3.75,7.75,11.875,13.75): scratch(t*BAR); scratch(t*BAR+.17,1.6)
add(K,17*BAR,.9); add(bass(29,2.6),17*BAR,.40)
for k,m in enumerate([53,56,60,63,67,70]): add(rh(m,2.6),17*BAR+k*.03,.11,(k-2.5)*.25,.6)
MUS_L,MUS_R=L.copy(),R.copy()
for a in (L,R): a[:]=0
# --- efectos sincronizados al video
def noi(d,lo,hi): return fl(rng.normal(size=int(d*SR)),'band',[lo,hi])
def step(t,g=.12,p=0): u=T(.09); add((noi(.09,180,1400)*np.exp(-u*55)+.5*np.sin(2*np.pi*82*u)*np.exp(-u*45))[:len(u)],t,g,p,.05)
F=1/30; RS=3.35; WS=1.38
for i in range(200):
    # callejon z=-6+5.5*(t)
    z=i*RS/2; t=(z+6)/5.5
    if 0<=t<5.333: step(160*F+t,.13,.1*(-1)**i)
    z=-12.5+0; zz=np.floor(-12.5/(RS/2))*RS/2+i*RS/2; t=(zz+12.5)/5.8
    if 0<=t<6.65 and not(-4.6<zz<-2) and not(7.6<zz<12.6): step(320*F+t,.12,.1*(-1)**i)
    t=640*F+i*B
    if t<800*F: step(t,.09,.1*(-1)**i)
def whoosh(t,d=.5,g=.16):
    u=T(d); e=np.sin(np.pi*u/d)**2; add((noi(d,300,1300)*e)[:len(u)],t,g,0,.2)
t0=320*F; whoosh(t0+1.45,.35); whoosh(t0+3.45,.85,.2); step(t0+4.28,.34); step(t0+4.40,.2); step(t0+6.92,.22); step(t0+7.2,.2); whoosh(t0+7.4,.5,.10); step(t0+8.55,.22); step(t0+8.9,.13)
u=T(.05)
for k in range(12): t=800*F+.15+k*(1/6)+rng.normal()*.006; add(np.sin(2*np.pi*(2300+300*(k%2))*u)*np.exp(-u*130)+.5*np.sin(2*np.pi*4100*u)*np.exp(-u*160),t,.085,-.2,.1)
hs=noi(14,2600,9500); u=T(14)
def hiss(a,b,f): 
    i0,i1=int(a*SR),int(b*SR); x=noi(b-a,f,f*3.2); n=len(x); e=np.minimum(1,np.arange(n)/900)*np.minimum(1,(n-np.arange(n))/900); y=T(b-a)[:n]; g=.72+.28*np.sign(np.sin(2*np.pi*y*(3.1+f/4000)+np.sin(y*5))); g=np.convolve(g,np.ones(700)/700,'same'); add(x*e*g,800*F+a,.052,.1,.12)
A=2.75
for a,b,f in ((0,2.3,3600),(2.6,4.1,2000),(4.1,5.3,2300),(5.35,8.0,2100),(8.1,9.0,3800),(9.0,11.4,3000),(11.5,13.15,4000)): hiss(A+a,A+b,f)
FX_L,FX_R=L.copy(),R.copy()
# --- mezcla
def rev(x,s): r=np.random.default_rng(s); n=int(1.9*SR); ir=r.normal(size=n)*np.exp(-np.arange(n)/SR*3.4); ir=fl(fl(ir,'low',5200),'high',260); ir/=np.sqrt((ir**2).sum()); return fftconvolve(x,ir)[:len(x)]
mL=MUS_L*(.35+.65*DUCK)+rev(SL,1)*.55; mR=MUS_R*(.35+.65*DUCK)+rev(SR_,2)*.55
# vinilo
vn=fl(rng.normal(size=len(L)),'band',[500,6000])*.0022; ck=np.zeros(len(L)); ix=rng.integers(0,len(L),420); ck[ix]=rng.normal(size=420)*.10; vn+=fl(ck,'band',[1200,7000])
sat=lambda x:np.tanh(x*1.25)/1.12
oL,oR=mL+FX_L+vn,mR+FX_R+vn; pk=np.percentile(np.abs(np.r_[oL,oR]),99.9); oL,oR=sat(oL/pk*.58),sat(oR/pk*.58)
o=np.stack([oL,oR],1)[:N]; e=np.ones(N); n=int(1.1*SR); e[-n:]=np.linspace(1,0,n)**1.5; o*=e[:,None]; o/=np.abs(o).max()/.94
import wave; w=wave.open('musica.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((o*32767).astype('<i2').tobytes()); w.close()
