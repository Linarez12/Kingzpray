# Musica por capas (90 BPM, 16 compases en bucle) y efectos, todo sintetizado
import numpy as np,os,re,subprocess,wave
H=os.path.dirname(os.path.abspath(__file__));O=H+'/../audio/';src=open(H+'/music_src.py').read();src=src[:src.index('# --- forma:')].replace('N=int(48.0*SR)','N=int(16*BAR*SR)')
def run(what):
    g={};exec(src,g);L,R=g['L'],g['R'];n=g['N'];BAR=g['BAR'];SR=g['SR']
    for b in range(16):
        if what in('base','mix'): g['chord'](b,strs=True); (b%8<4 or what=='base') and g['arp'](b,.9)
        if what in('drum','mix'): g['drums'](b,fill=b%8==7);g['bline'](b); (b%8==7) and g['scratch']((b+.75)*BAR)
        if what in('lead','mix') and (what=='lead' or b>=8): g['mel'](b,1.0)
    if what in('drum','mix'): g['crash'](0);g['crash'](8*BAR)
    def rev(x,s): r=np.random.default_rng(s);k=int(1.7*SR);ir=r.normal(size=k)*np.exp(-np.arange(k)/SR*3.6);ir=g['fl'](g['fl'](ir,'low',5200),'high',260);ir/=np.sqrt((ir**2).sum());return g['fftconvolve'](x,ir)[:len(x)]
    out=[]
    for a,s,k in((L,g['SL'],1),(R,g['SR_'],2)):
        m=a*(.45+.55*g['DUCK'])+rev(s,k)*.5; tail=m[n:].copy();m=m[:n];m[:len(tail)]+=tail
        if what in('base','mix'): m+=g['fl'](np.random.default_rng(k).normal(size=n),'band',[500,6000])*.0024
        out.append(m)
    return np.stack(out,1),SR
def wr(x,sr,name,q=4):
    x=(np.clip(x,-1,1)*32767).astype('<i2');w=wave.open('/tmp/a.wav','wb');w.setnchannels(1 if x.ndim==1 else 2);w.setsampwidth(2);w.setframerate(sr);w.writeframes(x.tobytes());w.close();subprocess.run(['ffmpeg','-loglevel','error','-y','-i','/tmp/a.wav','-c:a','libvorbis','-q:a',str(q),O+name+'.ogg'],check=True)
M={k:run(k) for k in('base','drum','lead','mix')};pk=np.percentile(np.abs(M['mix'][0]),99.9)
for k,(x,sr) in M.items(): wr(np.tanh(x/pk*.62*1.2)/1.1*.92,sr,'m_'+k,3)
from scipy.signal import butter,sosfilt
SR=44100;T=lambda d:np.arange(int(d*SR))/SR;rng=np.random.default_rng(3);nz=lambda d:rng.normal(size=int(d*SR));fl=lambda x,t,f,o=2:sosfilt(butter(o,f,t,fs=SR,output='sos'),x)
def S(n,x,g=.8,q=3): x=x/np.abs(x).max()*g;k=min(200,len(x)//4);x[-k:]*=np.linspace(1,0,k);wr(x,SR,n,q)
def lp(n,x,g): # bucle sin corte
    k=int(.15*SR);y=x[k:].copy();y[-k:]=y[-k:]*np.linspace(1,0,k)+x[:k]*np.linspace(0,1,k);wr(y/np.abs(y).max()*g,SR,n,3)
for i in range(4): t=T(.10);S(f'step{i}',fl(nz(.10),'band',[220+40*i,1700+200*i])*np.exp(-t*52)+.6*np.sin(2*np.pi*(88+6*i)*t)*np.exp(-t*46),.55)
t=T(.28);S('land',fl(nz(.28),'low',900)*np.exp(-t*20)+1.2*np.sin(2*np.pi*70*t)*np.exp(-t*18),.8);t=T(.3);S('grab',fl(nz(.3),'band',[300,2600])*np.exp(-t*30)+.5*np.sin(2*np.pi*120*t)*np.exp(-t*30),.5)
t=T(.45);S('whoosh',fl(nz(.45),'band',[350,1900])*np.sin(np.pi*t/.45)**2,.35);t=T(.35);S('bump',fl(nz(.35),'low',500)*np.exp(-t*16)+np.sin(2*np.pi*62*t)*np.exp(-t*14),.8)
t=T(.14);S('ollie',fl(nz(.14),'band',[900,5200])*np.exp(-t*60)+.9*np.sin(2*np.pi*410*t)*np.exp(-t*70)+.5*np.sin(2*np.pi*190*t)*np.exp(-t*40),.75);t=T(.22);S('skland',fl(nz(.22),'band',[400,4200])*np.exp(-t*34)+.8*np.sin(2*np.pi*230*t)*np.exp(-t*36)+.7*fl(np.roll(nz(.22),int(.035*SR)),'band',[600,5000])*np.exp(-np.abs(t-.035)*70),.8)
t=T(2.2);r=fl(nz(2.2),'band',[180,2400])*(1+.35*np.sin(2*np.pi*27*t));lp('roll',r+.5*fl(nz(2.2),'low',240),.5);t=T(1.6);lp('grind',fl(nz(1.6),'band',[1400,6500])*(1+.5*np.sin(2*np.pi*61*t))+.25*np.sin(2*np.pi*(1870+30*np.sin(2*np.pi*7*t))*t),.42)
t=T(1.0);x=np.zeros(len(t));[x.__setitem__(slice(int(k*SR/11),int(k*SR/11)+400),np.sin(2*np.pi*3100*T(400/SR+1e-6)[:400])*np.exp(-T(400/SR+1e-6)[:400]*900)) for k in range(10)];lp('free',np.concatenate([x,x]),.32)
lp('spray',fl(nz(1.6),'band',[2300,9800])*(1+.10*np.sin(2*np.pi*13*T(1.6)))+.35*fl(nz(1.6),'band',[900,2000]),.42)
for i in range(3): t=T(.075);S(f'ball{i}',np.sin(2*np.pi*(2350+240*i)*t)*np.exp(-t*110)+.55*np.sin(2*np.pi*(4180-160*i)*t)*np.exp(-t*140)+.2*nz(.075)*np.exp(-t*240),.6)
t=T(.10);S('cap',nz(.10)*np.exp(-t*190)+.7*np.sin(2*np.pi*1500*t)*np.exp(-t*120)+.8*np.roll(nz(.10)*np.exp(-t*230),int(.045*SR)),.6);t=T(.7);lp('mark',fl(nz(.7),'band',[1500,3600])*(.55+.45*np.sin(2*np.pi*31*t))+.22*np.sin(2*np.pi*(1250+120*np.sin(2*np.pi*5*t))*t),.22)
t=T(.30);S('ui',np.sin(2*np.pi*660*t)*np.exp(-t*22)+.6*np.sin(2*np.pi*990*t)*np.exp(-t*18),.35);t=T(1.5);S('win',sum(np.where(t>k*.09,np.sin(2*np.pi*f*t+1.4*np.sin(2*np.pi*3.5*f*t)*np.exp(-np.maximum(t-k*.09,0)*7))*np.exp(-np.maximum(t-k*.09,0)*3.4),0) for k,f in enumerate((349.2,440,523.3,659.3,880))),.6)
t=T(.35);S('trick',np.sin(2*np.pi*(880+440*(t>.07))*t)*np.exp(-t*13),.28);t=T(.5);S('page',fl(nz(.5),'band',[1200,6500])*np.sin(np.pi*t/.5)**3,.35)
t=T(8.0);c=fl(nz(8.0),'low',420)*.9+fl(nz(8.0),'band',[600,1500])*.10*(1+.6*np.sin(2*np.pi*.21*t));
for k in range(14): i=int(rng.random()*7.2*SR);q=T(.35);c[i:i+len(q)]+=.05*np.sin(2*np.pi*(260+240*rng.random())*q)*np.sin(np.pi*q/.35)
lp('city',c,.5);t=T(5.5);S('train',(fl(nz(5.5),'low',300)*1.2+fl(nz(5.5),'band',[500,1800])*.25*(1+np.sign(np.sin(2*np.pi*2.6*t))*.6))*np.sin(np.pi*t/5.5)**1.4,.7)
