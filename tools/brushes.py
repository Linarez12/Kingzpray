# Boquillas premultiplicadas + logo + icono + fuente recortada
import numpy as np,cv2,os,json,subprocess,sys
H=os.path.dirname(os.path.abspath(__file__));T=H+'/../tex/'
def br(n,core,soft,dens,seed,name,tex=0):
    y,x=np.mgrid[0:n,0:n];r=np.hypot(x-n/2+.5,y-n/2+.5)/(n/2);a=np.clip((1-(r/core))/soft,0,1);a=a*a*(3-2*a);q=np.random.default_rng(seed)
    if dens: sp=(q.random((n,n))<dens*np.clip(1-r,0,1)**1.1).astype(np.float32);sp=cv2.GaussianBlur(sp,(0,0),.8)*2.3;a=np.clip(a*.92+sp*(r<1),0,1)
    if tex: a*=np.clip(.72+.5*cv2.GaussianBlur(q.random((n,n)),(0,0),1.2),0,1)
    a=a*(r<.985);g=(a*255).astype(np.uint8);cv2.imwrite(T+name,np.dstack([g]*4))
for i in range(4): br(128,.66,.42,.10,i,f'b_soft{i}.png');br(128,.80,.30,.05,i+9,f'b_skinny{i}.png');br(128,.60,.60,.17,i+20,f'b_fat{i}.png');br(96,.97,.12,0,i+30,f'b_mark{i}.png',1)
n=128;y,x=np.mgrid[0:n,0:n];u=(x-n/2)/n*2;v=(y-n/2)/n*2;p=(u+v)/1.414;s=(u-v)/1.414;a=np.clip((.92-abs(p))*9,0,1)*np.clip((.26-abs(s))*9,0,1);g=(a*255).astype(np.uint8)
for i in range(4): cv2.imwrite(T+f'b_calig{i}.png',np.dstack([g]*4))
for f in ('spray0','spray1','spray2','spray3','sky_day','sky_teal','sky_night'): 
    for e in('.png','.jpg'): 
        if os.path.exists(T+f+e): os.remove(T+f+e)
# persiana y concreto para los paneles
w=cv2.imread(T+'wall.jpg');cv2.imwrite(T+'wall.jpg',cv2.resize(w,(1024,512),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_JPEG_QUALITY,92])
sh=np.zeros((256,256,3),np.float32);sh[:]=(118,104,108)
for yy in range(0,256,16): sh[yy:yy+2]*=.55;sh[yy+2:yy+5]*=1.25;sh[yy+11:yy+16]*=.86
sh*=(.9+.2*cv2.resize(np.random.default_rng(1).random((16,16)),(256,256),interpolation=cv2.INTER_CUBIC))[...,None];cv2.imwrite(T+'shutter.jpg',sh.clip(0,255).astype(np.uint8))
