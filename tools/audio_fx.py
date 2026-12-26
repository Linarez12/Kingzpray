# Efectos nuevos de la v0.2: silbato, rociada, alerta
import numpy as np,wave,subprocess,os
from scipy.signal import butter,sosfilt
O=os.path.dirname(os.path.abspath(__file__))+'/../audio/';SR=44100;T=lambda d:np.arange(int(d*SR))/SR;r=np.random.default_rng(7);fl=lambda x,t,f:sosfilt(butter(2,f,t,fs=SR,output='sos'),x)
def S(n,x,g=.7):
    x=x/np.abs(x).max()*g;x[-300:]*=np.linspace(1,0,300);w=wave.open('/tmp/b.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes());w.close();subprocess.run(['ffmpeg','-loglevel','error','-y','-i','/tmp/b.wav','-c:a','libvorbis','-q:a','3',O+n+'.ogg'],check=True)
t=T(.75);tr=1+.5*np.sign(np.sin(2*np.pi*38*t));e=np.minimum(1,t*40)*np.where((t>.22)&(t<.29),.05,1)*np.minimum(1,(.75-t)*20);S('whistle',(np.sin(2*np.pi*(2850+60*np.sin(2*np.pi*38*t))*t)+.6*np.sin(2*np.pi*3310*t)+.15*r.normal(size=len(t)))*tr*e,.6)
t=T(.42);S('psst',fl(r.normal(size=len(t)),'band',[2200,10000])*np.minimum(1,t*120)*np.exp(-np.maximum(t-.24,0)*22),.55)
t=T(.6);S('alert',sum(np.where(t>o,np.sign(np.sin(2*np.pi*f*t))*.3+np.sin(2*np.pi*f*t),0)*np.exp(-np.maximum(t-o,0)*14) for o,f in((0,392),(.11,370),(.22,277))),.5)
