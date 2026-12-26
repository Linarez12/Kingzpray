# Elenco: Kai y la gente de Kurenai. Bases VRoid CC0 combinadas, con ropa, estampados y mochila pintados aqui.
import sys;from vrm import *
from PIL import ImageFont
HM='HairSample_Male';NOTO=TEX+'noto_black.otf'
def text(t,col,out='1a1430',size=220,ow=16,slant=.0):
    f=ImageFont.truetype(NOTO,size);w=int(f.getlength(t))+80;im=Image.new('RGBA',(w,int(size*1.35)),(0,0,0,0));ImageDraw.Draw(im).text((40,0),t,font=f,fill='#'+col,stroke_width=ow,stroke_fill='#'+out);im=im.crop(im.getbbox());return im.transform((int(im.width*(1+slant)),im.height),Image.AFFINE,(1,slant,-slant*im.height*.0,0,1,0),Image.BICUBIC) if slant else im
def crown(col): 
    im=Image.new('RGBA',(400,260),(0,0,0,0));d=ImageDraw.Draw(im);p=[(20,230),(40,60),(120,150),(200,20),(280,150),(360,60),(380,230)];d.polygon(p,fill='#'+col);d.line(p+[p[0]],fill='#1a1430',width=16,joint='curve');return im
def wrist(o): return abs(o.P0['handL'][0])
def hoodie(o,body,sleeve=None,hood=None,rib=None,front=None,back=None,stripe=None,sc=1):
    p=Paint3(o,'top');x=abs(p.x);w=wrist(o);sh=abs(o.P0['uarmL'][0])+.012;y=p.y;ny=o.P0['neck'][1];uv=np.mgrid[0:1024,0:1024][::-1]/1024
    p.fill(body);sl=(uv[1]<.50)&((uv[0]<.305)|(uv[0]>.70));p.fill(sleeve or body,sl);hd=(uv[1]<.42)&~sl;p.fill(hood or body,hd)
    if stripe:
        for a,b,c in stripe: p.fill(c,(x>w*a)&(x<w*b)&sl)
    p.fill(rib or body,(x>w*.915)&sl);lo=np.nanmin(p.P[...,1][p.ok]);p.fill(rib or body,(y<lo+.055)&(uv[1]>.5))
    if front: p.decal(front[0],front[2],ny-front[3],front[1],True)
    if back: p.decal(back[0],0,ny-back[2],back[1],False)
    p.done(.55)
def pants(o,c,side=None,cuff=None,knee=None,cargo=None):
    p=Paint3(o,'bot');y=p.y;leg=o.P0['thighL'];cx=np.where(p.x>0,leg[0],-leg[0]);kn=o.P0['shinL'];uv=np.mgrid[0:512,0:512][::-1]/512
    # sin cinturon: jogger
    bl=np.zeros((512,512),bool);bl[:int(512*.13)]=True;p.f[bl]=.82
    p.f=np.clip(p.f*.9+.12,0,1.1);p.fill(c)
    ft=o.P0['footL'];ys=[ft[1],kn[1],leg[1]];ax_=np.interp(y,ys,[abs(ft[0]),abs(kn[0]),abs(leg[0])]);az=np.interp(y,ys,[ft[2],kn[2],leg[2]]);out=abs(p.x)-ax_;pz=p.z-az
    if side: 
        for a,b,s in side: p.fill(s,(out>.015)&(pz>a)&(pz<b)&p.ok)
    lo=np.nanmin(p.P[...,1][p.ok])
    if knee: p.fill(knee,(y<kn[1]+.07)&(y>kn[1]-.09)&(p.z>kn[2]))
    if cargo: m=(out>.02)&(y<kn[1]+.22)&(y>kn[1]+.06)&(abs(p.z-kn[2])<.055);p.fill(cargo,m);p.f[m&(y>kn[1]+.19)]*=.6
    if cuff: m=(y<lo+.055)&p.ok;p.fill(cuff,m);p.f[m]=np.clip(.72+.28*np.sin(np.arctan2(p.z-kn[2],p.x-cx)*34),0,1)[m]
    p.fill(cuff or c,bl);p.done(.6)
def shoes(o,c,sole='f4f4f8',mark=None):
    p=Paint3(o,'shoe');y=p.y;p.f=np.clip(p.f*.75+.3,0,1.1);p.fill(c);p.fill(sole,(y<.030)&p.ok)
    if mark: p.fill(mark,(y>.030)&(y<.046)&p.ok);p.fill(mark,(y>.085)&(p.z<o.P0['footL'][2]-.02)&p.ok)
    p.done(.45)
def skin(o,mult):
    for k in('face','body'):
        if k in o.tx: o.tx[k][...,:3]*=np.array(mult)
def mask(o,c,line=None): # tapabocas pintado en la cara
    p=Paint3(o,'face');hd=o.P0['head'];m=(p.y<hd[1]+.045*o.sc-abs(p.x)*.10)&(p.y>hd[1]-.10)&(p.z>hd[2]-.01)&(abs(p.x)<.10);C=np.array(hx(c));l=np.clip(.80+.35*(p.z-hd[2]-.05)/.06,.6,1.05)[...,None];e=(p.y>hd[1]+.040*o.sc-abs(p.x)*.10)&m;o.tx['face'][m,:3]=(C*l)[m]*255
    if line: o.tx['face'][e,:3]=np.array(hx(line))*255
    o.T=o.T[~(np.array(KN)[o.RG[o.T[:,0]]]=='mouth')]
def iris(o,cols): grad(o.tx['iris'],cols)
def brows(o,c): 
    for k in('brow',): o.tx[k][...,:3]=np.array(hx(c))*255
def bodyhide(c,o): # piel bajo sudadera+pantalon
    x=abs(c[...,0]);y=c[...,1];ny=o.P0['neck'][1];return ((y<ny-.035)|((x>.062*o.sc)&(y<ny+.03)))&(x<wrist(o)*.955)
def pack(o,col='c8323c',dark='3a2f5c',pins=('f2c14e','39d0d8','ff5fa2','f4f1ea','7ee081')):
    # mochila con bolsillo, correas, pines y dos latas; UV a una paleta sombreada
    pal=[col,dark,'f4f1ea','2a2440']+list(pins)+['b9bfd0','ff5fa2','39d0d8'];a=np.zeros((512,512,4));a[...,3]=255;c=512//16
    for i,q in enumerate(pal): g=np.linspace(1.10,.70,512)[:,None,None];a[:,i*c:(i+1)*c,:3]=np.clip(np.array(hx(q))*g+np.array([.02,.0,.05])*(1.1-g),0,1)*255
    d=Image.fromarray(a.astype(np.uint8));o.tx['pack']=a;s=o.sc;ub=o.P1['uchest'];Vv=[];Nn=[];Uu=[];Tt=[];n0=[0]
    def add(v,n,t,ci,vy): 
        Vv.append(v);Nn.append(n);Uu.append(np.stack([np.full(len(v),(ci+.5)/16),np.clip(vy,.02,.98)],1));Tt.append(t+n0[0]);n0[0]+=len(v)
    def sq(c,r,ci,e=.45,nu=18,nv=11,grad=True,R=None): # superelipsoide
        U,W_=np.meshgrid(np.linspace(-np.pi,np.pi,nu+1),np.linspace(-np.pi/2,np.pi/2,nv));f=lambda w,m:np.sign(w)*abs(w)**m;p=np.stack([f(np.cos(W_),e)*f(np.cos(U),e),f(np.sin(W_),e),f(np.cos(W_),e)*f(np.sin(U),e)],-1).reshape(-1,3);n=np.stack([f(np.cos(W_),2-e)*f(np.cos(U),2-e),f(np.sin(W_),2-e),f(np.cos(W_),2-e)*f(np.sin(U),2-e)],-1).reshape(-1,3)/np.array(r);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        i=np.arange((nu+1)*nv).reshape(nv,nu+1);t=np.concatenate([np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:]],-1).reshape(-1,3),np.stack([i[:-1,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,3)]);v=p*np.array(r)
        if R is not None: v=R.apply(v);n=R.apply(n)
        add(v+np.array(c),n,t,ci,.5-p[:,1]*.45 if grad else p[:,1]*0+.15)
    B=ub+np.array([0,-.075,-.175])*np.array([1,s,1]);sq(B,[.140*s,.200*s,.066],0,.42,22,13);sq(B+[0,-.075*s,-.058],[.112*s,.088*s,.036],1,.42);sq(B+[0,.115*s,-.030],[.128*s,.085*s,.052],1,.45);sq(B+[0,.205*s,.01],[.034,.022,.012],3,.8,10,7)
    for x in(-1,1): sq(B+[x*.142*s,-.10*s,.0],[.032,.075,.040],1,.6,12,9);sq(B+[x*.147*s,-.035*s,.0],[.027,.085,.027],11 if x<0 else 10,.75,14,11);sq(B+[x*.147*s,.055*s,0],[.017,.014,.017],2,.8,10,7)
    for i,(x,y,r) in enumerate(((-.070,-.045,.022),(-.018,-.075,.018),(.040,-.040,.024),(.078,-.090,.016),(-.060,-.105,.017))): sq(B+np.array([x*s,y*s,-.104+abs(x)*.12]),[r,r,.006],4+i,.95,14,7,False);sq(B+np.array([x*s,y*s,-.109+abs(x)*.12]),[r*.45,r*.45,.005],1 if i%2 else 2,.95,10,5,False)
    # correas pegadas a la sudadera: se proyectan sobre la malla
    top=o.V[np.isin(o.RG,[KN.index('top')])];tn=o.N[np.isin(o.RG,[KN.index('top')])]
    from scipy.spatial import cKDTree
    tr=cKDTree(top)
    for x in(-1,1):
        P=[];sx=.085*s;Y=ub[1]
        for q in np.linspace(0,1,22):
            a=q*2.0
            if a<.7: g=np.array([x*sx,Y+(.115)*s,-.12+a/.7*.13])
            else: g=np.array([x*(sx+.035*(a-.7)*s),Y+(.115-(a-.7)*.27)*s,.16])
            _,i=tr.query(g,k=6);p=top[i].mean(0);n=tn[i].mean(0);n/=np.linalg.norm(n);p=np.array([g[0],p[1] if a<.7 else g[1],p[2] if a>=.7 else g[2]]);P.append((p+n*.012,n))
        pp=np.array([p for p,_ in P]);pp[1:-1]=(pp[:-2]+pp[1:-1]*2+pp[2:])/4;v=[];nn=[];t=[]
        for i in range(22):
            tg=u_(pp[min(i+1,21)]-pp[max(i-1,0)]);n=P[i][1];sd=u_(np.cross(tg,n));n=u_(np.cross(sd,tg))
            for k,(a,b) in enumerate(((-.022,-.006),(-.019,.006),(.019,.006),(.022,-.006))): v.append(pp[i]+sd*a+n*b);nn.append(u_(sd*a*18+n))
            if i: 
                for k in range(3): q=(i-1)*4+k;t+= [[q,q+1,q+5],[q,q+5,q+4]]
        add(np.array(v),np.array(nn),np.array(t),1,np.tile(.35,len(v)))
    v=np.concatenate(Vv);n=len(o.V);m=len(v);o.T=np.concatenate([o.T,np.concatenate(Tt)+n]);o.V=np.concatenate([o.V,v]);o.V0=np.concatenate([o.V0,v]);o.N=np.concatenate([o.N,np.concatenate(Nn)]);o.UV=np.concatenate([o.UV,np.concatenate(Uu)]);o.RG=np.concatenate([o.RG,np.full(m,KN.index('pack'))]);o.MO=np.concatenate([o.MO,np.zeros((len(MORPH),m,3))],1);z=np.zeros(m,int);ns=44*2
    b0=np.full(m,IX['pack']);b0[-88*2:]=IX['uchest'];o.B=np.concatenate([o.B,np.stack([b0,z,z,z],1)]);o.W=np.concatenate([o.W,np.stack([z+1.,z*0.,z*0.,z*0.],1)])
def puff(o,leg=.016,shoe=.006,top=.0): # jogger holgado y tenis gruesos
    rg=np.array(KN)[o.RG];kn=o.P0['shinL'][1];an=o.P0['footL'][1]
    for k,a in(('bot',leg),('shoe',shoe),('top',top)):
        m=rg==k;f=np.ones(m.sum())
        if k=='bot': y=o.V0[m,1];f=np.interp(y,[an-.01,an+.05,an+.16,kn,kn+.30,kn+.42],[.0,.35,1.35,1.0,.8,.1])
        if k=='shoe': f=np.where(o.V0[m,1]<.02,.2,1.)
        n=o.N[m]*np.array([1,.25,1]);o.V[m]+=n*(a*f)[:,None]
def kai(o):
    puff(o)
    hoodie(o,'f5f3f0',sleeve='23305e',hood='d8323f',rib='d8323f',front=(text('紅','d8323f','f5f3f0',ow=0),.12,0,.27),stripe=[(.80,.83,'f5f3f0'),(.85,.88,'f5f3f0')])
    pants(o,'2c2f45',side=[(-.016,.016,'f5f3f0'),(-.004,.004,'d8323f')],cuff='1d1f30');shoes(o,'fbfbff','ffffff','d8323f');hair(o,['0d0b18','1c1830','352c56','8a78c8'],'ff4f86',.70,.86);iris(o,['1a0f22','7a2438','ff8a4a','ffe3b0'])
CAST={}
CAST['kai']=lambda:build('kai',HM,h=1.52,dress=kai,hide=bodyhide,extra=pack,lod=11000)
FU='Sakurada_Fumiriya';HF='HairSample_Female';DK='Darkness_Shibu'
def uni(o,vest,tie=None,pan='23263a',shoe='1c1c28',shirt=None): # camisa y chaleco
    a=o.tx['top'];l=lum(a);d=(l<.42)[...,None];c=np.array(hx(vest));f=np.clip(l/.22,.45,1.5)[...,None];a[...,:3]=np.where(d,np.clip(c*f,0,1)*255,a[...,:3]*(np.array(hx(shirt)) if shirt else 1))
    if tie and 'acc' in o.tx: grad(o.tx['acc'],[tie+'',tie]) ;o.tx['acc'][...,:3]*=np.clip(.6+lum(o.tx['acc'])[...,None],.6,1)
    pants(o,pan);shoes(o,shoe,'2a2a38')
def dressup(o,c,tights='1e1a30',shoe='f4f1ea',boots=None):
    a=o.tx['top'];l=lum(a);f=np.clip((l-.35)/.5,0,1.1)[...,None];C=np.array(hx(c));sh=C*np.array([.5,.46,.72]);a[...,:3]=np.clip(sh+(C-sh)*f,0,1)*255
    p=Paint3(o,'body');m=(p.y<o.P0['hips'][1]+.05)&p.ok;p.a[m,:3]=(np.array(hx(tights))*np.clip(.7+.5*p.f[m],0,1.2)[:,None]).clip(0,1)*255
    if 'shoe' in o.tx: q=lum(o.tx['shoe'])[...,None];o.tx['shoe'][...,:3]=np.clip(np.array(hx(shoe))*np.clip(.55+q*.55,0,1.1),0,1)*255
def street(b,sl,hd,rb,pan,sho,hr,tip=None,ir=None,mk=None,stripe=None,front=None,back=None,side=None,cuff=None,sk=None,leg=.014,cargo=None):
    def f(o):
        puff(o,leg);hoodie(o,b,sl,hd,rb,front,back,stripe);pants(o,pan,side,cuff,cargo=cargo);shoes(o,sho);hair(o,hr,tip)
        if ir: iris(o,ir)
        if sk: skin(o,sk)
        if mk: mask(o,mk)
    return f
def npc(k,body,dress,h,**q): CAST[k]=lambda:build(k,body,h=h,dress=dress,A=1024,tris=10000,lod=3000,hide=bodyhide if body==HM else (lambda c,o:(c[...,1]<o.P0['hips'][1]+.02)&(c[...,1]>o.P0['footL'][1]+.02)) if body==FU else None,**q)
BLK=['0b0a12','191624','34304a','7a769a'];BRN=['1c100c','3a2418','6a4630','c89a70'];SIL=['4a4e68','9aa0b8','d8dcea','ffffff'];BLD=['5a3a14','b07c28','e8c060','fff0b8'];PNK=['5a1438','c83a7a','ff7ab0','ffd0e4'];GRN=['0a2a20','1a6a48','4ac888','c8ffd8'];BLU=['0c1a40','1e4a9a','4a9ae8','c8eaff'];RED=['2a0810','7a1420','d03838','ff9a80'];VIO=['1a0c38','4a2490','9a6ae0','e0d0ff']
# --- KUROGANE: negro y oro (parque)
npc('kuro1',HM,street('16161e','16161e','e8b030','e8b030','22222c','f0f0f4',SIL,ir=['1a1408','8a6010','ffd050','fff0b0'],mk='1c1c26',back=(crown('e8b030'),.24,.16),side=[(-.02,.02,'e8b030')]),1.54)
npc('kuro2',HM,street('e8b030','1a1a24','16161e','16161e','1c1c26','16161e',BLK,tip='e8b030',ir=['1a1408','8a6010','ffd050','fff0b0'],back=(text('黒金','16161e','ffe090',ow=0),.26,.16),front=(text('K','16161e','e8b030',ow=0),.09,0,.25)),1.42,face=DK,hairs=DK)
# --- KITSUNE: rosa y turquesa (yokocho)
npc('kitsu1',HM,street('ff5a9a','28d0d0','28d0d0','f8f4ff','2a2a48','f8f4ff',PNK,tip='28d0d0',ir=['0a2a3a','1a8a9a','50f0f0','d0ffff'],mk='f8f4ff',back=(text('狐','f8f4ff','c02a6a'),.2,.17),stripe=[(.70,.76,'f8f4ff')]),1.40,face='Sendagaya_Shino',hairs='Sendagaya_Shino')
npc('kitsu2',HM,street('28c0c8','f8f4ff','ff5a9a','ff5a9a','343450','ff5a9a',SIL,tip='ff5a9a',ir=['3a0a2a','a02a6a','ff70b0','ffd8ee'],back=(text('狐','ff5a9a','f8f4ff'),.2,.17),side=[(-.012,.012,'ff5a9a')]),1.52)
# --- DOKUHEBI: morado y verde toxico (azoteas)
npc('doku1',HM,street('4a2a7a','2c1a50','86e040','86e040','241a38','86e040',GRN,ir=['10240a','3a7a1a','a0ff50','f0ffd0'],back=(text('毒','a0ff50','1a1030'),.2,.17),stripe=[(.55,.58,'86e040'),(.62,.65,'86e040')],cargo='34284e'),1.55,hairs=FU)
npc('doku2',HM,street('86e040','4a2a7a','2c1a50','2c1a50','1e1a2c','f0f0f4',VIO,tip='a0ff50',ir=['10240a','3a7a1a','a0ff50','f0ffd0'],mk='3a2268',front=(text('毒','2c1a50','86e040',ow=0),.12,0,.26)),1.41,face='Sendagaya_Shibu',hairs='Sendagaya_Shibu')
# --- gente de la noche
npc('civ1',FU,lambda o:(uni(o,'2a3a6a','d8a030','3a3f58'),hair(o,BRN)),1.50)
npc('civ2',HF,lambda o:(dressup(o,'e86a5a'),hair(o,BRN)),1.40,hairs='Sendagaya_Shino')
npc('civ3',HM,street('e8dcc4','e8dcc4','e8dcc4','c8b490','6a7a9a','f4f4f8',BLD,front=(text('OK!','e87a3a','fff4e0',ow=8),.13,0,.25)),1.41,face=HF,hairs=HF)
npc('civ4',HM,street('3a7a6a','f0ead8','3a7a6a','f0ead8','8a7a5a','d86a3a',BLK,ir=['1a100a','5a3a1a','a87a4a','f0d8b0'],sk=(.80,.68,.62),front=(text('夜','f0ead8','3a7a6a',ow=0),.12,0,.26),cargo='7a6a4a'),1.53,hairs=HM)
npc('civ5',DK,lambda o:hair(o,BLU),1.42)
npc('civ6',FU,lambda o:(uni(o,'b84a5a','2a2a3a','2a2c40','e8e4e0'),hair(o,SIL)),1.42,face='Vita',hairs='Sendagaya_Shibu')
npc('guard',FU,lambda o:(uni(o,'1c3a7a','101a30','141e3c','101018','a8c8ff'),hair(o,BLK)),1.55,hairs=HM)
npc('mika',HM,street('f8f4f0','f8f4f0','ff8a3a','ff8a3a','2e4a7a','ff8a3a',RED,tip='ffb050',ir=['0a2a1a','1a7a4a','50e090','e0ffe8'],back=(text('MIKA','ff8a3a','2e4a7a',ow=14),.25,.17),front=(text('★','ff8a3a','f8f4f0',ow=0),.11,0,.25),side=[(-.014,.014,'ff8a3a')]),1.42,face='Victoria_Rubin',hairs='Victoria_Rubin')
if __name__=='__main__':
    for k in(sys.argv[1:] or CAST): CAST[k]()
