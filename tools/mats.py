# Materiales pintados (512) y ventanas con vida (atlas 4x4). R=tono G=brillo de borde B=mugre
import numpy as np,os,math
from PIL import Image,ImageDraw,ImageFilter
T=os.path.dirname(os.path.abspath(__file__))+'/../tex/';r=np.random.default_rng(4);S=512
def noise(o=5,b=4,s=0):
    q=np.random.default_rng(s);a=np.zeros((S,S))
    for k in range(o):
        n=b*2**k;g=q.random((n,n));g=np.pad(g,((0,1),(0,1)),mode='wrap');x=np.linspace(0,n,S,endpoint=False);i=x.astype(int);f=x-i;f=f*f*(3-2*f);m=(g[i][:,i]*(1-f)+g[i][:,i+1]*f);l=(g[i+1][:,i]*(1-f)+g[i+1][:,i+1]*f);a+=(m*(1-f[:,None])+l*f[:,None])/2**k
    return (a-a.min())/(a.max()-a.min())
def bricks(nx,ny,off,gap,var,s,bevel=2):
    R=np.zeros((S,S));G=np.zeros((S,S));q=np.random.default_rng(s);y,x=np.mgrid[0:S,0:S];hy=S/ny;row=(y//hy).astype(int);xx=(x+row%2*off*S/nx)%S;hx=S/nx;c=(xx//hx).astype(int);v=q.random((ny,nx));R=.5+(v[row%ny,c%nx]-.5)*var
    dx=np.minimum(xx%hx,hx-xx%hx);dy=np.minimum(y%hy,hy-y%hy);d=np.minimum(dx,dy);j=d<gap;R=np.where(j,.24,R);up=(y%hy<gap+bevel)&~j;le=(xx%hx<gap+bevel)&~j;dn=(y%hy>hy-gap-bevel)&~j;G=np.where(up|le,.9,0)*(q.random((ny,nx))[row%ny,c%nx]>.25);R=np.where(dn,R*.72,R);return R,G
L=[];N=noise(5,4,1);N2=noise(4,3,2);st=noise(4,2,9)
def pack(R,G,B): L.append(np.clip(np.stack([R,G,B],-1)*255,0,255).astype(np.uint8))
# brochazo comun
band=np.floor(N*6)/6
pack(.5+(band-.5)*.20,(np.abs(N-.5)<.006)*.5,N2)                                   #0 yeso
R,G=bricks(8,16,0,2,.16,3);pack(R+(band-.5)*.08,G*.8,N2)                             #1 azulejo
R,G=bricks(6,16,.5,3,.34,5,2);pack(R+(band-.5)*.14,G*.55,N2)                         #2 ladrillo
y,x=np.mgrid[0:S,0:S];w=np.sin(x/S*2*np.pi*16);R=np.where(w>.35,.62,np.where(w<-.45,.30,.47));pack(R+(band-.5)*.10,(np.abs(w-.75)<.10)*.8,np.clip(N2+.15,0,1)) #3 lamina
R=np.zeros((S,S));G=np.zeros((S,S));q=np.random.default_rng(8)
for k in range(5):
    a,b=k*S//5,(k+1)*S//5;n=noise(3,3,20+k);ln=np.sin((x*.02+n*9+y*.35)*2);R[a:b]=.5+q.uniform(-.14,.14)+(ln[a:b]>.7)*-.10;R[a:a+4]=.2;G[a+4:a+7]=.8
pack(R,G,N2)                                                                         #4 madera
R,G=bricks(4,4,0,3,.10,11,2);pack(R+(band-.5)*.14,G*.35,N2)                          #5 baldosa de acera
pack(.5+(band-.5)*.08,(np.abs(((x+y)%S)/S-.3)<.02)*.5,N2*.5)                        #6 metal
pack(.5+(np.floor(noise(6,8,31)*5)/5-.5)*.24,(noise(2,64,33)>.93)*.4,N2)            #7 asfalto/concreto rugoso
for i,a in enumerate(L): Image.fromarray(a).save(T+f'mat{i}.png')
# ---- ventanas
W=256;A=Image.new('RGB',(W*4,W*4));SS=2
def win(k):
    q=np.random.default_rng(100+k);im=Image.new('RGB',(W*SS,W*SS));d=ImageDraw.Draw(im);s=W*SS;P=lambda *a:[v*s for v in a]
    lit=k<12
    if lit:
        base=(255,250,242);wall=(225,214,214);dk=(150,130,150);v=np.linspace(1,.72,s)[:,None,None];im=Image.fromarray((np.full((s,s,3),base)*v).astype(np.uint8));d=ImageDraw.Draw(im)
        d.polygon(P(0,1,0,.80,.18,.70,.82,.70,1,.80,1,1),fill=(170,140,140));d.polygon(P(0,0,.18,.10,.18,.70,0,.80),fill=wall);d.polygon(P(1,0,.82,.10,.82,.70,1,.80),fill=(205,192,198));d.line(P(.18,.10,.18,.70),fill=dk,width=3);d.line(P(.82,.10,.82,.70),fill=dk,width=3);d.line(P(.18,.70,.82,.70),fill=dk,width=3);d.line(P(.18,.10,.82,.10),fill=dk,width=2)
        ink=(60,38,70)
        def plant(x,y,h):
            d.polygon(P(x-.05,y,x+.05,y,x+.04,y+.09,x-.04,y+.09),fill=(196,96,80))
            for a in np.linspace(-1.1,1.1,7): d.polygon(P(x,y,x+math.sin(a-.12)*h*.6,y-math.cos(a)*h*.6,x+math.sin(a)*h,y-math.cos(a)*h,x+math.sin(a+.16)*h*.6,y-math.cos(a)*h*.55),fill=(84,142,104))
        def head(x,y,z,hair,body):
            d.ellipse(P(x-.09*z,y-.12*z,x+.09*z,y+.10*z),fill=(238,192,176));d.pieslice(P(x-.115*z,y-.16*z,x+.115*z,y+.10*z),170,370,fill=hair);d.polygon(P(x-.11*z,y-.04*z,x-.06*z,y+.02*z,x-.10*z,y+.10*z),fill=hair);d.polygon(P(x-.20*z,y+.42*z,x-.15*z,y+.13*z,x+.15*z,y+.13*z,x+.20*z,y+.42*z),fill=body)
        if k in(0,5): 
            for i in range(3): d.rectangle(P(.24,.20+i*.15,.60,.225+i*.15),fill=(140,96,90)); [d.rectangle(P(.25+j*.045,.105+i*.15,.25+j*.045+q.uniform(.02,.04),.20+i*.15),fill=tuple(int(c) for c in q.choice([(200,80,90),(80,110,170),(230,180,90),(90,150,130),(240,230,220)]))) for j in range(7)]
            plant(.72,.62,.20)
        if k in(1,8): head(.42,.52,1.15,ink,(70,96,168));d.rectangle(P(.55,.60,.86,.82),fill=(60,52,84));d.rectangle(P(.575,.62,.835,.78),fill=(150,220,255))
        if k==2: head(.60,.46,1.25,(150,70,80),(214,96,120))
        if k in(3,9):
            d.rectangle(P(.30,.18,.52,.46),fill=(214,70,96));d.ellipse(P(.35,.22,.47,.34),fill=(255,214,120));d.rectangle(P(.58,.22,.74,.44),fill=(74,96,160));plant(.30,.66,.17);d.ellipse(P(.45,.02,.60,.10),fill=(255,255,240))
        if k==4: # gato en el marco
            d.ellipse(P(.52,.66,.80,.98),fill=ink);d.ellipse(P(.60,.50,.78,.68),fill=ink);d.polygon(P(.61,.56,.62,.44,.68,.51),fill=ink);d.polygon(P(.70,.51,.77,.44,.775,.56),fill=ink);d.ellipse(P(.64,.57,.665,.60),fill=(255,220,90));d.ellipse(P(.71,.57,.735,.60),fill=(255,220,90));d.line(P(.78,.92,.92,.86,.95,.72),fill=ink,width=14)
        if k in(6,10): d.rectangle(P(.26,.40,.74,.68),fill=(58,48,84));d.rectangle(P(.29,.43,.71,.65),fill=(120,190,255));d.polygon(P(.29,.65,.42,.50,.52,.60,.60,.52,.71,.65),fill=(80,120,220));plant(.86,.70,.16)
        if k==7:
            for i in range(4): d.rectangle(P(.10+i*.21,.16,.27+i*.21,.52),fill=[(226,96,110),(240,236,240),(84,110,190),(236,190,90)][i]);d.line(P(0,.15,1,.15),fill=ink,width=5)
        if k==11: head(.34,.48,1.05,ink,(236,190,90));head(.66,.50,1.0,(120,70,60),(90,150,140))
        # cortinas o persianas
        if k in(0,2,3,7,9,11):
            c=[(214,120,150),(120,110,200),(236,206,160),(110,170,180)][k%4]
            for sgn in(0,1):
                for j in range(4): x0=(j*.05 if not sgn else 1-(j+1)*.05);cc=tuple(int(v*(1 if j%2 else .78)) for v in c);d.polygon(P(x0,0,x0+.052,0,x0+.052+(.02 if not sgn else -.02),1,x0+(.012 if not sgn else -.012),1),fill=cc)
        elif k in(1,5,8,10):
            n=int(q.integers(4,9)); [d.rectangle(P(0,i*.05,1,i*.05+.034),fill=(206,196,214)) for i in range(n)]; d.line(P(.9,0,.9,n*.05+.12),fill=(150,140,160),width=3)
    else:
        v=np.linspace(0,1,s);a=np.outer(v,np.ones(s))*.5+np.outer(np.ones(s),v)*.5;b=np.floor(a*4)/4;im=Image.fromarray((np.stack([.30+.22*b,.30+.20*b,.52+.30*b],-1)*255).astype(np.uint8));d=ImageDraw.Draw(im)
        for x0,w in((.15,.10),(.30,.035),(.62,.16)): d.polygon(P(x0+.35,0,x0+.35+w,0,x0-.25+w,1,x0-.25,1),fill=(196,200,250))
        if k%2: d.rectangle(P(0,0,.42,1),fill=(110,104,160));[d.line(P(.07*i,0,.07*i,1),fill=(84,78,132),width=4) for i in range(7)]
    d.rectangle([0,0,s-1,s-1],outline=(40,28,60),width=8);d.line(P(.5,0,.5,1),fill=(40,28,60),width=7);return im.resize((W,W),Image.LANCZOS)
for k in range(16): A.paste(win(k),((k%4)*W,(k//4)*W))
A.save(T+'win.png');print('ok')
