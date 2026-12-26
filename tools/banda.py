# Banda sonora original de SUMI: boom bap 80/90 + night city pop. Instrumentos FluidR3 (MIT) + bateria, bajo y scratch sintetizados aqui.
import numpy as np,os,subprocess,wave,struct,sys
from scipy.signal import butter,sosfilt,fftconvolve
H=os.path.dirname(os.path.abspath(__file__));O=H+'/../audio/';SR=44100;SF='/usr/share/sounds/sf2/FluidR3_GM.sf2'
def fl(x,t,f,o=2): return sosfilt(butter(o,f,t,fs=SR,output='sos'),x,axis=0)
class Mid: # escritor MIDI minimo
    def __init__(s,bpm): s.b=bpm;s.t={}
    def prog(s,ch,p,vol=100,pan=64,rev=40,cho=0): s.t.setdefault(ch,[]).extend([(0,0,bytes([0xC0|ch,p])),(0,0,bytes([0xB0|ch,7,vol])),(0,0,bytes([0xB0|ch,10,pan])),(0,0,bytes([0xB0|ch,91,rev])),(0,0,bytes([0xB0|ch,93,cho]))])
    def note(s,ch,b,n,d,v): 
        v=int(np.clip(v,1,127));s.t.setdefault(ch,[]).append((b*480,1,bytes([0x90|ch,int(n),v])));s.t[ch].append(((b+d)*480-2,0,bytes([0x80|ch,int(n),0])))
    def bend(s,ch,b,x): q=int(8192+x*4096);s.t[ch].append((b*480,0,bytes([0xE0|ch,q&127,min(127,q>>7)])))
    def cc(s,ch,b,c,v): s.t[ch].append((b*480,0,bytes([0xB0|ch,c,int(v)])))
    def render(s,beats,name):
        def vl(n): 
            o=[n&127];n>>=7
            while n: o.append(n&127|128);n>>=7
            return bytes(o[::-1])
        tr=[b'\x00\xff\x51\x03'+int(6e7/s.b).to_bytes(3,'big')+b'\x00\xff\x2f\x00']
        for ch,e in s.t.items():
            e=sorted(e,key=lambda q:(int(round(q[0])),q[1]));p=0;o=b''
            for t,_,m in e: t=max(0,int(round(t)));o+=vl(max(0,t-p))+m;p=max(p,t)
            tr.append(o+b'\x00\xff\x2f\x00')
        open(f'/tmp/{name}.mid','wb').write(b'MThd'+struct.pack('>IHHH',6,1,len(tr),480)+b''.join(b'MTrk'+struct.pack('>I',len(t))+t for t in tr));subprocess.run(['fluidsynth','-ni','-q','-r',str(SR),'-g','.7','-F',f'/tmp/{name}.wav',SF,f'/tmp/{name}.mid'],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        w=wave.open(f'/tmp/{name}.wav');x=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,2).astype(float)/32768;n=int(round(beats*60/s.b*SR));y=np.zeros((n+SR*3,2));k=min(len(x),len(y));y[:k]=x[:k];return y
T=lambda d:np.arange(int(d*SR))/SR
class Song:
    def __init__(s,name,bpm,bars,swing=.0,seed=1): s.nm=name;s.bpm=bpm;s.B=60/bpm;s.bars=bars;s.sw=swing;s.r=np.random.default_rng(seed);s.n=int(round(bars*4*s.B*SR));s.D=np.zeros((s.n+SR*3,2));s.duck=np.ones(s.n+SR*3);s.m=Mid(bpm);s.RV=np.zeros_like(s.D)
    def q(s,bar,st): return bar*4+st/4+(s.sw if int(st)%2 and st==int(st) else 0) # pulso con swing de semicorchea
    def hit(s,x,b,g=1,p=0,rv=0):
        i=max(0,int(b*s.B*SR));k=min(len(x),len(s.D)-i)
        if k<=0: return
        a=np.array([np.cos((p+1)*np.pi/4),np.sin((p+1)*np.pi/4)])*1.41;y=x[:k,None]*a*g;s.D[i:i+k]+=y;s.RV[i:i+k]+=y*rv
    def dk(s,b,am=.35): i=max(0,int(b*s.B*SR));d=T(.24);k=min(len(d),len(s.duck)-i);s.duck[i:i+k]=np.minimum(s.duck[i:i+k],1-am*np.exp(-d[:k]*13))
    def nz(s,d): return s.r.normal(size=int(d*SR))
    def out(s,bright=12500,vinyl=.0,lofi=0,mw=1.0,q=4):
        x=s.m.render(s.bars*4,s.nm)
        if lofi: x=fl(x,'low',lofi)
        t=np.arange(len(x))/SR;x=x*mw*(.42+.58*s.duck)[:,None];ir=np.random.default_rng(3).normal(size=(int(1.5*SR),2))*np.exp(-T(1.5)*4.2)[:,None];ir=fl(fl(ir,'low',5200),'high',300);ir/=np.sqrt((ir**2).sum(0));rv=np.stack([fftconvolve(s.RV[:,c],ir[:,c])[:len(x)] for c in(0,1)],1);y=x*2.6+s.D*.8+rv*.5
        if vinyl: ck=np.zeros((len(y),2));ix=s.r.integers(0,len(y),int(len(y)/SR*9));ck[ix]=s.r.normal(size=(len(ix),1))*.12;y+=vinyl*(fl(ck,'band',[1100,7000])+fl(s.r.normal(size=(len(y),2)),'band',[500,6500])*.0032)
        y=fl(fl(y,'low',bright),'high',36);tail=y[s.n:].copy();y=y[:s.n];y[:len(tail)]+=tail # bucle: la cola entra al inicio
        lo=fl(y,'low',115);y=y-lo*.52+fl(y,'high',2400)*.95;e=np.sqrt(fftconvolve((y**2).mean(1),np.ones(int(.08*SR))/int(.08*SR),'same')+1e-9);th=np.percentile(e,70);y*=(np.minimum(1,(th/np.maximum(e,1e-6))**.35))[:,None];pk=np.percentile(np.abs(y),99.7);y=np.tanh(y/pk*1.05)*.86
        rms=np.sqrt((y**2).mean());y*=min(1.0/np.abs(y).max()*.93,.155/rms);w=wave.open('/tmp/a.wav','wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((y*32767).clip(-32767,32767).astype('<i2').tobytes());w.close();subprocess.run(['ffmpeg','-loglevel','error','-y','-i','/tmp/a.wav','-c:a','libvorbis','-q:a',str(q),O+s.nm+'.ogg'],check=True);print(s.nm,round(s.n/SR,1),'s rms',round(float(np.sqrt((y**2).mean())),3),os.path.getsize(O+s.nm+'.ogg')//1024,'KB')
# --- bateria
crush=lambda x,b=11:np.round(x*2**(b-1))/2**(b-1)
def kick(r,f0=50,dec=9.,dr=2.6): t=T(.40);p=np.cumsum(f0+90*np.exp(-t*36)+260*np.exp(-t*240))/SR;x=np.sin(2*np.pi*p)*np.exp(-t*dec)+.25*fl(r.normal(size=len(t)),'low',3200)*np.exp(-t*200);return crush(np.tanh(x*dr)*.9)
def snare(r,k=1.,f=190,br=1.): t=T(.32);n=r.normal(size=len(t));return crush(np.tanh((.65*np.sin(2*np.pi*(f*t+2.6*np.exp(-t*70)))*np.exp(-t*22)+.38*np.sin(2*np.pi*f*1.76*t)*np.exp(-t*30)+.8*br*fl(n,'band',[800,7000])*np.exp(-t*16)+.4*br*fl(n,'high',5200)*np.exp(-t*30))*1.8)*.8*k)
def gated(r): t=T(.36);n=r.normal(size=len(t));e=np.where(t<.17,1,np.exp(-(t-.17)*45));return np.tanh((.6*np.sin(2*np.pi*(178*t+3*np.exp(-t*55)))*np.exp(-t*16)+.75*fl(n,'band',[500,8000])*(.35+.65*np.exp(-t*14)))*1.7*e)*.8
def hat(r,d=.03): t=T(d*5);x=sum(np.sign(np.sin(2*np.pi*f*t)) for f in(3180,4270,5330,6410,7790,8910))/6;return fl(x+.8*r.normal(size=len(t)),'high',7000)*np.exp(-t/d)*.5
def clap(r): t=T(.26);x=fl(r.normal(size=len(t)),'band',[900,5200]);e=sum(np.exp(-np.maximum(t-o,0)*(120 if i<3 else 18))*(t>=o) for i,o in enumerate((0,.011,.022,.031)));return x*e*.35
def crash(r): t=T(2.2);return fl(r.normal(size=len(t)),'high',3600)*np.exp(-t*1.9)*.32
def scr(r,sp=6.5,d=.32): u=T(d);f=360+560*np.abs(np.sin(2*np.pi*u*sp));p=np.cumsum(f)/SR;x=fl((p%1*2-1)+.45*r.normal(size=len(u)),'band',[550,3400])*np.abs(np.sin(2*np.pi*u*sp))**.6;return np.tanh(x*2)*np.minimum(1,(d-u)*40)*.5
def sub(m,d,B,v=1.,h=.25): t=T(d+.05);f=440*2**((m-69)/12);x=np.sin(2*np.pi*f*t+.7*np.sin(2*np.pi*f*t)*np.exp(-t*7))+h*np.sin(4*np.pi*f*t)*np.exp(-t*5);return np.tanh(x*1.5)*np.minimum(1,t/.005)*np.where(t>d,np.exp(-(t-d)*70),1)*v*.30
def hum(s,k): return s.r.normal()*k
# ------------------------------------------------------------------ 1 KURENAI DRIVE - city pop 108
def kurenai():
    s=Song('m1',108,24,.0,1);m=s.m;m.prog(0,5,92,56,50,60);m.prog(1,33,104,64,10);m.prog(2,48,58,64,70);m.prog(3,61,70,78,45);m.prog(4,27,60,30,40,50);m.prog(5,80,62,70,70,40);m.prog(6,11,46,96,80)
    P=[([57,60,64,67,71],41),([55,59,62,65,69],43),([55,59,62,66,69],40),([55,60,64,67,71],45)];P2=[([56,60,63,67,70],37),([58,61,65,68,72],39),([55,60,63,67,70],44),([55,58,62,65,69],36)]
    MEL=[[(0,76,1),(1.5,79,.5),(2,81,1.25),(3.5,79,.5)],[(0,77,.75),(1,76,.5),(1.5,74,.5),(2.5,71,1.25)],[(0,74,.75),(1,76,.5),(1.5,79,1),(3,83,.9)],[(0,81,1.5),(2,79,.5),(2.5,76,.5),(3,72,.9)]]
    K=kick(s.r,56,12);G=gated(s.r);C=clap(s.r);HH=[hat(s.r,.026+.004*i) for i in range(4)];OH=hat(s.r,.13)
    for b in range(24):
        sec=b//8;c,r=(P2 if 8<=b<12 else P)[b%4];full=b>=4
        for st,d in(((0,.9),(3,.4),(6,.7),(10,.4),(12,.9)) if b%2==0 else ((0,.4),(3,.9),(7,.5),(10,.9),(14,.4))): [m.note(0,s.q(b,st)+hum(s,.006),n,d,72+s.r.integers(-9,9)) for n in c]
        for st,n,d in((0,r,.40),(2,r,.18),(3,r+12,.2),(5,r,.2),(6,r+7,.3),(8,r,.38),(10,r+12,.18),(11,r+10,.2),(13,r+7,.2),(14,r+12 if b%2 else r-1,.35)): full and m.note(1,s.q(b,st)+hum(s,.004),n-12 if n>45 else n,d,98+s.r.integers(-10,10))
        if b>=4: [m.note(2,b*4,n+12,3.9,62) for n in c[1:]]
        if b%4==3 and full: [m.note(3,s.q(b,st),n+12,d,104) for st,d in((10,.2),(12,.2),(13,.7)) for n in c[2:]]
        if full: [m.note(4,s.q(b,st)+k*.008,n+12,.09,70) for st in(2,5,8,11,14) for k,n in enumerate(c[2:])]
        if b in range(12,24) or b in(8,9,10,11): 
            for t,n,d in(MEL[b%4] if not 8<=b<12 else [(0,c[4]+12,1.8),(2,c[3]+12,.9),(3,c[2]+12,.9)]): m.note(5,b*4+t,n,d,88);m.note(6,b*4+t,n+12,d*.6,60)
        elif b<4: [m.note(6,s.q(b,st),c[(st//2)%5]+12,.5,66) for st in range(0,16,2)]
        if full:
            for st in(0,6,8,11) if b%2 else (0,8,10): s.hit(K,s.q(b,st),.9);s.dk(s.q(b,st),.25)
            for st in(4,12): s.hit(G,s.q(b,st),.62,0,.35);s.hit(C,s.q(b,st),.5,.1,.3)
            for st in range(16): s.hit(HH[st%4],s.q(b,st),.24 if st%4==2 else .12,.25)
            for st in(2,6,10,14): s.hit(OH,s.q(b,st),.13,.25)
            if b%8==7: [s.hit(snare(s.r,.5+.1*i,170+30*i),s.q(b,12+i),.6,(i-1.5)*.4,.3) for i in range(4)]
        if b in(4,8,12,20): s.hit(crash(s.r),b*4,.6,-.2,.3)
    s.out(13500,0,0,1.0)
# ------------------------------------------------------------------ 2 MEDIANOCHE - boom bap 90
def medianoche():
    s=Song('m2',90,24,.055,2);m=s.m;m.prog(0,4,96,60,45,40);m.prog(1,32,92,64,20);m.prog(2,11,60,86,70);m.prog(3,59,70,44,60);m.prog(4,49,40,64,80)
    P=[([56,60,63,65,72],37),([52,58,63,67,72],36),([56,60,63,67,72],41),([54,58,61,65,68],39)]
    K=kick(s.r,48,8.5,3);S=snare(s.r);HH=[hat(s.r,.028+.004*i) for i in range(4)];OH=hat(s.r,.15)
    TR=[[(1,72,.5),(1.5,75,.5),(2,77,1.5)],[(0,76,.7),(1,75,.5),(2.5,72,1.2)],[(.5,72,.5),(1,75,.5),(1.5,79,.7),(2.5,77,1.2)],[(0,75,1.2),(2,70,.5),(2.5,72,1.3)]]
    for b in range(24):
        c,r=P[b%4]
        for st,d in((0,1.6),(7,.4),(10,1.1)) if b%2==0 else ((0,1.1),(5,.4),(8,1.2),(14,.4)): [m.note(0,s.q(b,st)+k*.012,n,d,66+s.r.integers(-8,8)) for k,n in enumerate(c)]
        if b>=2:
            for st,n,d in((0,r,.8),(3,r+12,.15),(6,r,.3),(7,r+7,.25),(10,r,.5),(13,r+10,.18),(14,r+12,.25)): m.note(1,s.q(b,st),n,d,88);s.hit(sub(n if n>30 else n+12,d*s.B,s.B),s.q(b,st),.34)
            for st in((0,7,10) if b%2==0 else (0,3,10,11)): s.hit(K,s.q(b,st),.95);s.dk(s.q(b,st))
            for st in(4,12): s.hit(S,s.q(b,st)+.018,.78,0,.16)
            s.hit(snare(s.r,.3),s.q(b,15 if b%2 else 9),.5)
            for st in range(0,16,2): s.hit(HH[st//2%4],s.q(b,st)+hum(s,.004),.27*(1 if st%4==0 else .7),.22)
            for st in(7,15): s.r.random()<.7 and s.hit(HH[1],s.q(b,st),.14,.22)
            b%2 and s.hit(OH,s.q(b,14),.18,.22)
        if 8<=b<16 or b>=20: [m.note(3,b*4+t+hum(s,.01),n,d,78) for t,n,d in TR[b%4]]
        if b<8 or 16<=b<20: [m.note(2,s.q(b,st),c[(st//3*2)%5]+12,.6,64) for st in range(0,16,3)]
        if b>=16: [m.note(4,b*4,n+12,3.9,50) for n in c[1:4]]
        if b%8==7: s.hit(scr(s.r),b*4+3,.42,.3,.25);s.hit(scr(s.r,10.4),b*4+3.5,.42,.3,.25)
    s.out(11500,1.0,7500,1.05)
# ------------------------------------------------------------------ 3 AEROSOL - 94 callejero, para pelea y persecucion
def aerosol():
    s=Song('m3',94,16,.05,3);m=s.m;m.prog(0,1,86,58,35);m.prog(1,33,100,64,10);m.prog(2,45,74,40,60);m.prog(3,61,78,84,35);m.prog(4,48,52,64,70)
    K=kick(s.r,46,8,3.4);S=snare(s.r,1.1,205,1.15);HH=[hat(s.r,.024+.004*i) for i in range(4)];R=[38,38,34,33]
    for b in range(16):
        r=R[b%4];c={38:[62,65,69,72],34:[62,65,69,70],33:[61,64,67,70]}[r]
        for st in(0,3,6): [m.note(0,s.q(b,st),n-12*(st==0),.3,96) for n in([r+12,r+24]+c[:2] if st==0 else c)]
        for st,n in((0,74),(2,77),(3,74),(6,81),(8,79),(10,77),(11,74),(14,73 if b%4==3 else 72)): m.note(2,s.q(b,st),n,.2,88)
        for st,n,d in((0,r,.6),(3,r,.2),(6,r+12,.2),(8,r,.4),(11,r+3 if b%4<2 else r+1,.2),(14,r+7,.3)): m.note(1,s.q(b,st),n,d,104);s.hit(sub(n,d*s.B,s.B),s.q(b,st),.38)
        for st in(0,2,7,10) if b%2==0 else (0,3,8,10,11): s.hit(K,s.q(b,st),1.0);s.dk(s.q(b,st),.4)
        for st in(4,12): s.hit(S,s.q(b,st)+.012,.85,0,.14)
        for st in range(0,16,2): s.hit(HH[st//2%4],s.q(b,st),.28,.2)
        if b>=8: [m.note(3,s.q(b,st),n,d,108) for st,d in((0,.25),(6,.25),(7,.6)) for n in c[:3]];[m.note(4,b*4,n+12,3.8,60) for n in c]
        if b%4==3: [s.hit(scr(s.r,5+k*2.5,.26),b*4+2.5+k*.5,.5,.3-.3*k,.2) for k in range(3)]
    s.out(12500,.6,9000,1.0)
# ------------------------------------------------------------------ 4 RAMEN A LAS 3 - lofi 82
def ramen():
    s=Song('m4',82,16,.07,4);m=s.m;m.prog(0,0,84,58,55);m.prog(1,32,84,64,20);m.prog(2,73,52,80,80);m.prog(3,24,58,40,55);m.prog(4,107,56,94,60)
    P=[([57,60,64,67],41),([59,62,65,69],40),([55,60,64,67],45),([54,60,62,69],38)];K=kick(s.r,50,10,1.8);S=snare(s.r,.7,176,.7);HH=[hat(s.r,.022+.004*i) for i in range(4)];PEN=[69,72,74,76,79,81,84]
    for b in range(16):
        c,r=P[b%4];[m.note(0,s.q(b,st)+k*.02+hum(s,.01),n,d,58+s.r.integers(-8,8)) for st,d in((0,1.8),(9,1.2)) for k,n in enumerate(c)]
        [m.note(3,s.q(b,st),c[(st//2)%4]+12,.4,54) for st in(2,5,8,11,14)]
        for st,n,d in((0,r,1.2),(6,r+7,.3),(8,r,.9),(14,r+12,.3)): m.note(1,s.q(b,st),n,d,82);s.hit(sub(n,d*s.B,s.B,.8,.12),s.q(b,st),.28)
        for st in(0,7,10) if b%2 else (0,10): s.hit(K,s.q(b,st),.72);s.dk(s.q(b,st),.3)
        for st in(4,12): s.hit(S,s.q(b,st)+.03,.60,0,.2)
        for st in range(0,16,2): s.hit(HH[st//2%4],s.q(b,st)+hum(s,.006),.17,.2)
        if b>=4: 
            t=0
            while t<3.4: d=[.5,.75,1.,.25][s.r.integers(4)];s.r.random()<.62 and m.note(4 if b%8>=4 else 2,b*4+t,PEN[int(np.clip(3+2*np.sin(b*1.3+t*1.7)+s.r.integers(-1,2),0,6))],d*.9,64);t+=d
    s.out(8200,1.5,5200,1.0)
# ------------------------------------------------------------------ 5 RIEL - electro funk 100
def riel():
    s=Song('m5',112,24,.0,5);m=s.m;m.prog(0,81,62,64,40,50);m.prog(1,38,100,64,10);m.prog(2,90,60,64,60,60);m.prog(3,80,58,84,60);m.prog(4,7,60,44,30);m.prog(5,53,50,64,80)
    P=[([64,67,71,74],40),([62,66,69,73],38),([60,64,67,71],36),([63,66,69,73],35)];K=kick(s.r,54,9,2.6);C=clap(s.r);G=gated(s.r);HH=[hat(s.r,.022+.003*i) for i in range(4)];OH=hat(s.r,.12)
    cow=lambda f:(lambda t:(np.sign(np.sin(2*np.pi*f*t))+np.sign(np.sin(2*np.pi*f*1.48*t)))*np.exp(-t*16)*.18)(T(.22))
    for b in range(24):
        c,r=P[b%4];[m.note(2,b*4,n,3.9,60) for n in c]
        for st,n in((0,r),(2,r+12),(3,r),(5,r+12),(6,r),(8,r+7),(10,r+12),(11,r+10),(13,r+12),(14,r)): b>=2 and m.note(1,s.q(b,st),n,.2,104)
        [m.note(4,s.q(b,st),c[(st+b)%4]+12,.15,72) for st in(1,4,6,9,12,15)]
        if b>=8: [m.note(3,s.q(b,st),n,d,86) for st,n,d in(((0,83,.5),(3,81,.4),(6,78,.6),(10,76,.4),(12,78,.8)) if b%2==0 else ((0,79,.7),(4,78,.4),(7,74,.9)))]
        if b>=16: [m.note(5,s.q(b,0),n+12,1.8,64) for n in c[:3]]
        if b>=4:
            for st in(0,3,6,10) if b%2 else (0,6,8): s.hit(K,s.q(b,st),.95);s.dk(s.q(b,st),.3)
            for st in(4,12): s.hit(C,s.q(b,st),.8,0,.3);s.hit(G,s.q(b,st),.35,0,.3)
            for st in range(16): s.hit(HH[st%4],s.q(b,st),.20 if st%2==0 else .11,.25)
            for st in(2,10): s.hit(OH,s.q(b,st),.15,.25)
            for st in(3,6,11,14): s.hit(cow(560),s.q(b,st),.30,-.35,.2)
        if b in(4,8,16): s.hit(crash(s.r),b*4,.55,-.2,.3)
    s.out(13000)
ALL=dict(m1=kurenai,m2=medianoche,m3=aerosol,m4=ramen,m5=riel)
if __name__=='__main__':
    for k in(sys.argv[1:] or ALL): ALL[k]()
    # efectos nuevos
    if len(sys.argv)<2:
        import audio_fx
