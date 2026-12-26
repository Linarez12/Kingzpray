# Firmas rapidas (atlas 8x4) y bombas de las pandillas. Fuentes OFL deformadas, contorno, brillo y chorreados propios.
import numpy as np,cv2,os,math
from PIL import Image,ImageDraw,ImageFont
H=os.path.dirname(os.path.abspath(__file__));T=H+'/../tex/';F=H+'/fonts/';r=np.random.default_rng(3)
hx=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],np.float32)
CJK='/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc'
def font(n,z): return ImageFont.truetype(CJK if n=='cjk' else F+n+'-latin-400-normal.ttf',z)
def mask(t,fn,size,W,Hh,sl=0.,wave=0.,ov=0.,rot=0.):
    im=Image.new('L',(W*2,Hh*2),0);f=font(fn,size*2);x=0;gl=[]
    for ch in t: gl.append((ch,x));x+=f.getlength(ch)*(1-ov)
    x0=(W*2-x)/2;out=[];b=f.getbbox('A' if fn!='cjk' else t);cy=(Hh*2-(b[3]-b[1]))/2-b[1]
    for i,(ch,q) in enumerate(gl):
        l=Image.new('L',(W*2,Hh*2),0);ImageDraw.Draw(l).text((x0+q,cy+math.sin(i*1.7+wave)*wave*size*.08),ch,font=f,fill=255);a=np.asarray(l);M=cv2.getRotationMatrix2D((x0+q+f.getlength(ch)/2,Hh),rot+r.uniform(-4,4)*(wave>0),1);M=np.float32([[1,sl,-sl*Hh],[0,1,0]])@np.vstack([M,[0,0,1]]);out.append(cv2.resize(cv2.warpAffine(a,M.astype(np.float32),(W*2,Hh*2)),(W,Hh),interpolation=cv2.INTER_AREA))
    return out
def over(D,m,c,a=1.): m=(m.astype(np.float32)/255*a)[...,None];D[...,:3]=D[...,:3]*(1-m)+hx(c)*m;D[...,3:]=D[...,3:]+(255-D[...,3:])*m
def grow(m,p): return cv2.GaussianBlur(cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*p+1,2*p+1))),(0,0),.8)
def drips(m,n,lo,hi,w): # chorreados desde el borde de abajo
    d=np.zeros_like(m);cols=np.where(m.max(0)>200)[0]
    if len(cols)==0: return d
    for _ in range(n):
        x=int(r.choice(cols));ys=np.where(m[:,x]>200)[0]
        if len(ys)==0: continue
        y=ys.max()-3;L=int(r.uniform(lo,hi));cv2.line(d,(x,y),(x,min(m.shape[0]-3,y+L)),255,w,cv2.LINE_AA);cv2.circle(d,(x,min(m.shape[0]-3,y+L)),max(1,int(w*.8)),255,-1,cv2.LINE_AA)
    return d
def halo(m,s): return cv2.GaussianBlur(m,(0,0),s)
def deco(m,k,W,Hh): # corona, estrella, flecha, subrayado
    d=np.zeros((Hh,W),np.uint8);ys,xs=np.where(m>128);x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max();P=lambda a:np.array(a,np.int32).reshape(-1,1,2);w=max(3,W//52)
    if k==0: c=(x0+x1)//2;q=W//14;cv2.polylines(d,[P([(c-q,y0-4),(c-q-4,y0-q),(c-q//2,y0-q//2),(c,y0-q-8),(c+q//2,y0-q//2),(c+q+4,y0-q),(c+q,y0-4)])],True,255,w,cv2.LINE_AA)
    if k==1: cv2.polylines(d,[P([(x0,y1+10),(x1,y1+2),(x1-14,y1-8)]),P([(x1,y1+2),(x1-10,y1+16)])],False,255,w,cv2.LINE_AA)
    if k==2: cv2.polylines(d,[P([(x0+6,y1+12),((x0+x1)//2,y1+4),(x1,y1+14),(x0+30,y1+22)])],False,255,w,cv2.LINE_AA)
    if k==3:
        for cx,cy,q in((x1+4,y0+4,W//24),(x0-4,y1-6,W//30)): p=[(cx+math.sin(i*math.pi*.8)*q,cy-math.cos(i*math.pi*.8)*q) for i in range(5)];cv2.polylines(d,[P(p)],True,255,max(2,w-1),cv2.LINE_AA)
    return d
GA=dict(kai=(['KAI','Kai1','SUMI','KAI!','紅','K.A.I','KAIone','Kai'],['ff4f7a','ffffff','ffd23a','35d6cf','ff4040','b88aff','ff8a3a','f8f4ff']),kuro=(['KURO','Kuro','黒','KRGN','KUROx','OG13','Krgn','KURO'],['ffc030','141418','ffd870','e8a020','141418','ffc030','fff0c0','ffb010']),kitsu=(['KITSU','Kitsu','狐','KTSN','KitsuX','9TLS','Ktsn','KITSU'],['ff5fae','28e0e0','ff8ac8','ffffff','ff3a90','28d0d8','ff5fae','a0ffff']),doku=(['DOKU','Doku','毒','DKHB','DOKUx','VNM','Dkhb','DOKU'],['9cff40','8a4ae0','b0ff60','70e030','a060ff','9cff40','d0ffa0','7a3ad0']))
A=np.zeros((1024,2048,4),np.float32);HF=['sedgwick-ave-display','sedgwick-ave-display','permanent-marker','protest-revolution','sedgwick-ave-display','permanent-marker','reggae-one','bangers']
for g,(k,(W,C)) in enumerate(GA.items()):
    for i in range(8):
        t=W[i];cj=ord(t[0])>9000;fn='cjk' if cj else HF[i];z=int((150 if cj else 215/max(2.2,len(t))*1.75));m=np.maximum.reduce(mask(t,fn,z,256,256,sl=.22 if i%2 else -.05,wave=1. if len(t)<5 else .5,ov=.10,rot=5 if i%3 else -3));m=np.maximum(m,deco(m,i%4,256,256));D=np.zeros((256,256,4),np.float32);D[...,:3]=hx(C[i]);over(D,halo(m,7),C[i],.40);mm=np.maximum(m,drips(m,5,10,60,3));over(D,mm,C[i]);A[g*256:g*256+256,i*256:i*256+256]=D
Image.fromarray(A.clip(0,255).astype(np.uint8)).save(T+'tags.png')
def bomb(t,cols,W=1536,Hh=512,z=360,seed=0):
    fill,fill2,line,out,glow=cols;ls=mask(t,'rubik-bubbles',z,W,Hh,sl=.10,wave=1.2,ov=.13,rot=3);D=np.zeros((Hh,W,4),np.float32);al=np.maximum.reduce(ls);D[...,:3]=hx(out);big=grow(al,26);dr=drips(big,16,20,90,7);over(D,halo(big,22),glow,.55);over(D,np.maximum(big,dr),out);sh=np.roll(np.roll(grow(al,13),9,0),9,1);over(D,np.minimum(sh,big),line)
    for m in ls:
        o=grow(m,9);over(D,o,line);mm=grow(m,1);y=np.linspace(0,1,Hh,dtype=np.float32)[:,None];n=cv2.resize(r.random((8,24)).astype(np.float32),(W,Hh),interpolation=cv2.INTER_CUBIC);g=np.clip((y+n*.22-.42)*3.2,0,1);g=np.floor(g*4)/4;over(D,mm,fill);over(D,(mm*g).astype(np.uint8),fill2);dt=cv2.distanceTransform((mm>128).astype(np.uint8),cv2.DIST_L2,5);hl=((dt>9)&(dt<16)).astype(np.uint8)*255;hl[:, :]*=(np.roll(np.roll(mm,14,0),12,1)<100);over(D,cv2.GaussianBlur(hl,(0,0),1.2),'ffffff',.95)
        for _ in range(5):
            ys,xs=np.where(mm>200);j=r.integers(len(ys));cv2.circle(D,(int(xs[j]),int(ys[j])),int(r.integers(4,11)),(*[float(v) for v in hx(fill2)],255.),-1,cv2.LINE_AA)
    sp=np.zeros((Hh,W),np.uint8)
    for _ in range(90): cv2.circle(sp,(int(r.integers(W)),int(r.integers(Hh))),int(r.integers(1,4)),255,-1,cv2.LINE_AA)
    over(D,np.minimum(sp,cv2.dilate(big,np.ones((90,90),np.uint8))),fill,.8);return D
for k,t,c in(('kuro','KURO',('ffd850','e08a10','16141c','f8f0dc','ffc030')),('kitsu','KITSU',('ff9ad0','ff3a8a','2a1040','e8ffff','30e0e0')),('doku','DOKU',('c8ff70','3ab83a','1c0c30','b080ff','8a40ff')),('kai','KAI',('ffffff','ff4f7a','1a1230','ffd23a','ff4f7a'))): Image.fromarray(bomb(t,c).clip(0,255).astype(np.uint8)).resize((1024,341),Image.LANCZOS).save(T+f'gp_{k}.png')
