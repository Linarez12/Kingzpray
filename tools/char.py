# KAI: protagonista original. SDF -> malla + 62 huesos (30 de dedos, 3 de pelo, 1 de mochila)
import numpy as np, json, os
from skimage.measure import marching_cubes
import fast_simplification as fs
OUT=os.path.join(os.path.dirname(__file__),'../data/')
F32=np.float32
V=lambda *a:np.array(a,F32)
J={'hips':(0,.965,0),'spine':(0,1.075,-.005),'chest':(0,1.19,-.01),'uchest':(0,1.31,-.015),'neck':(0,1.445,-.02),'head':(0,1.52,-.008),
'clavL':(.028,1.405,-.005),'uarmL':(.150,1.395,-.02),'farmL':(.326,1.205,-.024),'handL':(.488,1.030,-.004),
'thighL':(.088,.935,0),'shinL':(.104,.515,.012),'footL':(.112,.098,-.012),'toeL':(.120,.040,.115),
'hairF':(0,1.70,.07),'hairT':(0,1.735,-.02),'hairB':(0,1.68,-.10),'pack':(0,1.33,-.13)}
PAR={'hips':None,'spine':'hips','chest':'spine','uchest':'chest','neck':'uchest','head':'neck','hairF':'head','hairT':'head','hairB':'head','pack':'uchest'}
J={k:V(*v) for k,v in J.items()}
AX=(J['handL']-J['farmL']);AX/=np.linalg.norm(AX); Z=V(0,0,1); PALM=np.cross(Z,AX) # normal de la palma (hacia abajo/adentro)
if PALM[1]>0: PALM=-PALM
# dedos: base relativa a la muñeca: (a lo largo, en z), largo de falanges
FG={'in':(.082,.026,(.034,.023,.019)),'mi':(.085,.006,(.037,.026,.020)),'ri':(.081,-.013,(.034,.024,.019)),'pi':(.073,-.031,(.027,.018,.016))}
for f,(a,z,L) in FG.items():
    p=J['handL']+AX*a+Z*z; J[f+'1L']=p; J[f+'2L']=p+AX*L[0]; J[f+'3L']=p+AX*(L[0]+L[1])
td=AX*.62+Z*.72+PALM*.30; td/=np.linalg.norm(td); J['th1L']=J['handL']+AX*.022+Z*.024+PALM*.006; J['th2L']=J['th1L']+td*.040; J['th3L']=J['th2L']+td*.030
FT={f+'L':J[f+'3L']+AX*FG[f][2][2] for f in FG}; FT['thL']=J['th3L']+td*.026
for k in list(J):
    if k.endswith('L'): J[k[:-1]+'R']=J[k]*V(-1,1,1)
for k in list(FT): FT[k[:-1]+'R']=FT[k]*V(-1,1,1)
for s in 'LR':
    PAR.update({'clav'+s:'uchest','uarm'+s:'clav'+s,'farm'+s:'uarm'+s,'hand'+s:'farm'+s,'thigh'+s:'hips','shin'+s:'thigh'+s,'foot'+s:'shin'+s,'toe'+s:'foot'+s})
    for f in ('th','in','mi','ri','pi'): PAR.update({f+'1'+s:'hand'+s,f+'2'+s:f+'1'+s,f+'3'+s:f+'2'+s})
ORDER=[]
def visit(b): 
    ORDER.append(b); [visit(c) for c in PAR if PAR[c]==b]
visit('hips')
def cone(p,a,b,ra,rb,sq=None):
    a=np.asarray(a,F32);b=np.asarray(b,F32);ba=b-a;pa=p-a; h=np.clip((pa@ba)/(ba@ba),0,1); d=pa-h[...,None]*ba
    if sq is not None: d=d/np.asarray(sq,F32)
    return np.linalg.norm(d,axis=-1)-(ra+(rb-ra)*h)
def ell(p,c,r):
    r=np.asarray(r,F32); q=(p-np.asarray(c,F32))/r; k=np.linalg.norm(q,axis=-1); return (k-1)*r.min()
def box(p,c,h,r,R=None):
    q=p-np.asarray(c,F32); q=q@R if R is not None else q
    q=np.abs(q)-np.asarray(h,F32)+r; return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def su(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def rotx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]],F32)
def mx(p): q=p.copy(); q[...,0]=np.abs(q[...,0]); return q
def disc(p,c,ax,r,h,e=.003):
    ax=np.asarray(ax,F32); ax=ax/np.linalg.norm(ax); d=p-np.asarray(c,F32); u=d@ax; rr=np.linalg.norm(d-u[...,None]*ax,axis=-1)
    a=np.abs(u)-h;b=rr-r; return np.minimum(np.maximum(a,b),0)+np.hypot(np.maximum(a,0),np.maximum(b,0))-e
# ================= piezas
def tee(p):
    d=cone(p,(0,.99,.0),(0,1.33,-.012),.128,.138,(1.12,1,.80)); d=su(d,cone(p,(0,1.36,-.015),(0,1.43,-.02),.10,.066,(1.2,1,.9)),.05)
    return np.maximum(d,-cone(p,(0,1.44,.0),(0,1.60,.02),.056,.08))
def jacket(p):
    q=mx(p);y=p[...,1];x=p[...,0];z=p[...,2]
    t=cone(p,(0,1.02,-.005),(0,1.31,-.018),.158,.158,(1.10,1,.82)); t=su(t,cone(q,(0,1.375,-.02),(.145,1.385,-.022),.098,.080),.06)
    s=J['uarmL'];e=J['farmL'];h=J['handL']; w=h+(e-h)*.10
    arm=su(cone(q,s,e,.082,.072),cone(q,e,w,.074,.064),.05)
    ax=(w-e)/np.linalg.norm(w-e);u=(q-e)@ax;L=np.linalg.norm(w-e); ax2=(e-s)/np.linalg.norm(e-s);u2=(q-e)@ax2
    arm=arm+np.sin(u*88+q[...,2]*16)*.0052*np.clip((u-L*.40)/(L*.45),0,1)*(u<L)+np.sin(u2*80+q[...,2]*22)*.0052*np.exp(-(u2/.065)**2)
    d=su(t,arm,.040)
    d=d+np.sin(y*58+x*18+np.sin(z*24))*.0042*np.clip((1.20-y)/.12,0,1)
    d=su(d,cone(p,(0,.965,-.003),(0,1.000,-.003),.140,.144,(1.12,1,.84)),.012)     # pretina
    d=su(d,cone(q,w-ax*.004,w+ax*.030,.0445,.0425),.006)                              # puños
    # apertura en V
    vw=.030+np.clip(y-1.02,0,.4)*.125; op=np.maximum(np.abs(x)-vw,-(z-.02)); d=su(d,-1e3*0+d,.001); d=np.maximum(d,-op)
    # cuello alto abierto
    c=np.abs(cone(p,(0,1.405,-.018),(0,1.50,-.030),.076,.094,(1.05,1,1.0)))-.0085; c=np.maximum(c,np.maximum(1.392-y,y-(1.500+.30*np.clip(-z,-.03,.09)-.0*x))); c=np.maximum(c,-np.maximum(np.abs(x)-.050,-z))
    return su(d,c,.012)
def jogger(p):
    q=mx(p);y=p[...,1]
    d=cone(p,(0,.935,-.006),(0,1.00,-.005),.132,.126,(1.10,1,.88)); k=J['shinL'];f=J['footL']
    leg=su(cone(q,(.082,.90,-.008),k+V(.002,0,0),.100,.080),cone(q,k+V(.002,0,0),f+V(0,.085,-.004),.081,.060),.05)
    leg=leg+np.sin(y*78+q[...,2]*26+q[...,0]*14)*.0065*np.clip((.33-y)/.10,0,1)*np.clip((y-.155)/.03,0,1)+np.sin(y*62-q[...,2]*28)*.0055*np.exp(-((y-.52)/.06)**2)+np.sin(y*46+q[...,2]*30)*.004*np.exp(-((y-.84)/.05)**2)
    leg=np.maximum(leg,.150-y); d=su(d,leg,.045)
    d=su(d,cone(q,f+V(0,.028,-.006),f+V(0,.064,-.005),.0465,.049),.006)
    for sx in (-.018,.018): d=np.minimum(d,cone(p,(sx,.985,.116),(sx*1.7,.895,.132),.0052,.0052)) # cordones
    return d
def shoe(p):
    q=mx(p)
    d=cone(q,(.112,.110,-.030),(.112,.078,-.022),.048,.054); d=su(d,cone(q,(.114,.078,.0),(.124,.058,.120),.057,.051),.04)
    d=su(d,ell(q,(.126,.060,.140),(.056,.042,.070)),.03); d=su(d,box(q,(.113,.150,.032),(.030,.044,.013),.012,rotx(.38)),.014); d=su(d,cone(q,(.112,.150,-.050),(.112,.120,-.066),.016,.022),.02)
    return np.maximum(d,.036-q[...,1])
def sole(p):
    q=mx(p); f=np.minimum(cone(q*V(1,0,1),(.112,0,-.052),(.121,0,.06),.053,.058),cone(q*V(1,0,1),(.121,0,.06),(.126,0,.142),.058,.060)); y=q[...,1]
    return np.maximum(f-.003,np.abs(y-.023)-.0225)
def laces(p):
    q=mx(p); d=1e3
    for i in range(5): t=i/4; c=V(.114+.004*t,.143-.043*t,.050+.055*t); d=np.minimum(d,cone(q,c+V(-.030,-.006,0),c+V(.030,-.006,0),.0062,.0062))
    return d
def head(p):
    q=mx(p)
    d=ell(p,(0,1.652,-.020),(.083,.094,.100))
    jaw=cone(q,(.040,1.602,.022),(.0,1.530,.066),.044,.0145); d=su(d,jaw,.045)
    d=su(d,cone(q,(.030,1.615,.045),(.020,1.575,.062),.036,.024),.03)
    d=su(d,ell(p,(0,1.690,.040),(.064,.045,.040)),.03)                       # frente
    d=su(d,cone(p,(0,1.622,.082),(0,1.584,.1035),.0065,.0062),.016)            # nariz
    d=su(d,cone(p,(0,1.556,.0835),(0,1.549,.082),.010,.009),.014)               # boca/labio
    ear=ell(q,(.086,1.612,-.012),(.012,.031,.020)); ear=np.maximum(ear,-ell(q,(.099,1.615,-.004),(.008,.019,.012))); d=su(d,ear,.008)
    return su(d,cone(p,(0,1.40,-.022),(0,1.545,-.018),.047,.043),.022)
def hand(p,g=0):
    q=mx(p);h=J['handL'];d=cone(q,h-AX*.03,h+AX*.004,.0265,.027,(1,1,1.1))
    pal=box(q,h+AX*.046-PALM*.002,(.040,.0125,.037),.012,np.stack([AX,PALM,Z],1)); d=su(d,pal,.018)
    d=su(d,ell(q,h+AX*.030+Z*.020+PALM*.008,(.026,.026,.020)),.012)
    for f in FG:
        a,b,c,t=J[f+'1L'],J[f+'2L'],J[f+'3L'],FT[f+'L']; r=.0088 if f!='pi' else .0076
        fi=np.minimum(np.minimum(cone(q,a-AX*.012,b,r*1.10,r),cone(q,b,c,r,r*.93)),cone(q,c,t-AX*.006,r*.93,r*.78)); d=su(d,fi,.005)
    a,b,c,t=J['th1L'],J['th2L'],J['th3L'],FT['thL']; return su(d,np.minimum(np.minimum(cone(q,a,b,.0125,.0105),cone(q,b,c,.0105,.0098)),cone(q,c,t-td*.006,.0098,.0080)),.008)
# pelo: mechones curvos (base, codo, punta, radio, grupo)
def B(p0,p1,p2,r,g): return (V(*p0),V(*p1),V(*p2),r,g)
HAIR=[]
# corona: picos grandes hacia arriba y atras (asimetrica)
for x,h,b,r in ((-.066,.115,-.02,.034),(-.034,.165,.012,.038),(.002,.185,-.012,.041),(.038,.150,.010,.037),(.068,.108,-.022,.034)):
    HAIR.append(B((x*.80,1.715,.022),(x*1.25,1.752+h*.35,.018+b),(x*2.05,1.735+h,-.045+b*2),r,'T'))
for x,h,z,r in ((-.078,.075,-.085,.036),(-.040,.115,-.105,.040),(.004,.135,-.115,.042),(.046,.110,-.105,.040),(.080,.070,-.085,.036)):
    HAIR.append(B((x*.80,1.700,-.050),(x*1.30,1.725+h*.40,-.085),(x*2.0,1.700+h,z-.105),r,'T'))
for x,y,dy,r in ((-.082,1.665,.020,.032),(-.050,1.650,.008,.036),(0,1.660,.030,.038),(.050,1.650,.012,.036),(.082,1.665,.018,.032)):
    HAIR.append(B((x*.80,y,-.080),(x*1.25,y+dy*.4,-.135),(x*1.85,y+dy-.012,-.215+abs(x)*.6),r,'B'))
for x,y,r in ((-.060,1.605,.026),(-.020,1.590,.028),(.022,1.592,.028),(.062,1.605,.026)): HAIR.append(B((x*.9,y,-.085),(x*1.2,y-.035,-.112),(x*1.55,y-.080,-.140),r,'B'))
for s in (-1,1): # patillas y laterales
    HAIR.append(B((s*.082,1.695,.012),(s*.120,1.705,-.010),(s*.172,1.735,-.050),.028,'T')); HAIR.append(B((s*.084,1.660,-.022),(s*.118,1.655,-.052),(s*.168,1.665,-.098),.030,'B'))
    HAIR.append(B((s*.084,1.660,.028),(s*.0905,1.615,.036),(s*.083,1.560,.046),.0165,'F'))
# mechones sueltos en la frente: tres, con caida distinta
HAIR+= [B((-.020,1.735,.060),(-.034,1.705,.103),(-.022,1.642,.121),.0170,'F'),B((.016,1.738,.060),(.040,1.712,.100),(.057,1.655,.108),.0165,'F'),B((-.050,1.728,.045),(-.069,1.692,.080),(-.071,1.634,.085),.0165,'F'),B((.004,1.738,.062),(.005,1.722,.104),(.016,1.676,.122),.0115,'F')]
def hairf(p):
    d=ell(p,(0,1.680,-.030),(.0925,.088,.100)); d=np.maximum(d,-box(p,(0,1.600,.085),(.072,.098,.085),.03)); d=np.maximum(d,1.585-p[...,1]+.0*p[...,0])
    d=np.maximum(d,-box(p,(0,1.60,.045),(.12,.060,.030),.01))
    for a,m,t,r,g in HAIR: d=su(d,np.minimum(cone(p,a,m,r,r*.74),cone(p,m,t,r*.74,.0012)),.0075)
    return d
def phones(p):
    q=mx(p); ring=np.sqrt((np.hypot(p[...,0],p[...,2]+.004)-.100)**2+(p[...,1]-1.470+p[...,2]*.30)**2)-.0095; ring=np.maximum(ring,p[...,2]-.050)
    ax=V(.60,.30,.74); return np.minimum(ring,np.minimum(disc(q,(.080,1.440,.075),ax,.031,.014),disc(q,(.092,1.446,.090),ax,.022,.006)))
def pack(p):
    q=mx(p); y=p[...,1]
    d=box(p,(0,1.200,-.232),(.128,.170,.078),.040); d=d+np.sin(y*44)*.0025*np.clip((1.2-y)/.1,0,1)
    d=su(d,cone(p,(-.108,1.378,-.228),(.108,1.378,-.228),.046,.046),.02)                 # rolltop
    d=su(d,box(p,(0,1.120,-.322),(.096,.078,.026),.020),.008)
    for s in (1,): d=su(d,box(q,(.140,1.110,-.232),(.026,.060,.048),.018),.01)            # bolsas laterales
    d=np.minimum(d,box(p,(0,1.300,-.318),(.012,.090,.004),.003)); d=np.minimum(d,box(p,(0,1.348,-.312),(.026,.012,.007),.004)) # hebilla
    for a,b in (((.092,1.385,-.165),(.100,1.468,-.030)),((.100,1.468,-.030),(.108,1.375,.088)),((.108,1.375,.088),(.138,1.190,.098)),((.138,1.190,.098),(.150,1.080,-.160))): d=np.minimum(d,cone(q,a,b,.0135,.0135,(1.5,1,1)))
    return d
PINS=[((-.060,1.150,-.351),.0155),((-.022,1.166,-.351),.0125),((.020,1.144,-.351),.0165),((.060,1.164,-.351),.0125),((.048,1.105,-.351),.0140),((-.040,1.100,-.351),.0140),((.111,1.300,.093),.0115)]
def pins(p): 
    d=1e3
    for i,(c,r) in enumerate(PINS): d=np.minimum(d,disc(p,c,(0,0,1) if i<6 else (.5,0,.9),r,.003,.0025))
    return d
def cans(p):
    d=1e3
    for x in (-.150,.150): d=np.minimum(d,disc(p,(x,1.180,-.232),(0,1,0),.029,.078)); d=np.minimum(d,disc(p,(x,1.272,-.232),(0,1,0),.017,.012))
    return d
def book(p): return box(p,(.0,1.412,-.292),(.070,.075,.011),.004,rotx(-.10))
def mask(p):
    d=ell(p,(0,1.566,.078),(.050,.046,.050)); d=su(d,cone(p,(0,1.612,.098),(0,1.565,.120),.012,.020),.02); st=np.abs(ell(p,(0,1.59,-.012),(.098,.5,.115)))-.0035; st=np.maximum(st,np.abs(p[...,1]-1.590-.10*np.clip(-p[...,2],0,.12))-.0085)
    q=mx(p); ax=V(.80,-.30,.52); d=np.minimum(d,st); return np.minimum(d,np.minimum(disc(q,(.056,1.548,.108),ax,.027,.012),disc(q,(.070,1.543,.117),ax,.016,.006)))
C=dict(coat=(.16,.27,.60),cream=(.95,.91,.82),red=(.87,.20,.20),jog=(.235,.24,.30),white=(.965,.965,.975),skin=(.985,.835,.745),hair=(.115,.105,.17),black=(.17,.165,.21),grey=(.74,.76,.81),orange=(.97,.62,.16))
P=[('tee',tee,C['white'],((-.20,.93,-.16),(.20,1.52,.16)),.0075,1600,None),
('jacket',jacket,C['coat'],((-.60,.92,-.26),(.60,1.56,.18)),.0068,9500,None),
('jogger',jogger,C['jog'],((-.25,.10,-.19),(.25,1.08,.19)),.0068,6000,None),
('shoe',shoe,C['white'],((-.22,.0,-.12),(.22,.23,.24)),.0045,3800,None),('sole',sole,C['white'],((-.22,-.01,-.13),(.22,.06,.24)),.0045,1500,None),('laces',laces,C['grey'],((-.17,.07,.02),(.17,.17,.13)),.0035,900,None),
('head',head,C['skin'],((-.12,1.36,-.14),(.12,1.77,.14)),.0030,7000,'head'),
('hand',hand,C['skin'],((-.70,.80,-.09),(.70,1.09,.11)),.0026,9000,None),
('hair',hairf,C['hair'],((-.22,1.46,-.27),(.22,1.96,.16)),.0036,7500,'hair'),
('phones',phones,C['orange'],((-.16,1.38,-.14),(.16,1.54,.14)),.0036,2000,'uchest'),
('pack',pack,C['black'],((-.22,.98,-.37),(.22,1.52,.14)),.0062,4600,'pack'),('pins',pins,C['red'],((-.09,1.07,-.37),(.14,1.33,.12)),.0028,900,'pack'),
('cans',cans,C['white'],((-.20,1.07,-.28),(.20,1.30,-.18)),.0045,800,'pack'),('book',book,(.12,.11,.14),((-.09,1.31,-.33),(.09,1.51,-.25)),.0045,300,'pack')]
END={'head':V(0,1.78,0),'toeL':V(.127,.03,.195)}; END['toeR']=END['toeL']*V(-1,1,1)
CH={'hips':'spine','spine':'chest','chest':'uchest','uchest':'neck','neck':'head'}
for s in 'LR':
    CH.update({'clav'+s:'uarm'+s,'uarm'+s:'farm'+s,'farm'+s:'hand'+s,'hand'+s:'mi1'+s,'thigh'+s:'shin'+s,'shin'+s:'foot'+s,'foot'+s:'toe'+s})
    for f in ('th','in','mi','ri','pi'): CH.update({f+'1'+s:f+'2'+s,f+'2'+s:f+'3'+s}); END[f+'3'+s]=FT[f+s]
seg={b:(J[b],J[CH[b]] if b in CH else END.get(b,J[b]+V(0,.01,0))) for b in ORDER}
LRf=lambda *n:[a+s for a in n for s in 'LR']
GRP={'tee':['hips','spine','chest','uchest','neck'],'jacket':['hips','spine','chest','uchest']+LRf('clav','uarm','farm'),'jogger':['hips']+LRf('thigh','shin'),'shoe':LRf('foot','toe'),'sole':LRf('foot','toe'),'laces':LRf('foot'),
'hand':LRf('hand',*[f+str(i) for f in ('th','in','mi','ri','pi') for i in (1,2,3)])}
def build(parts,pre):
    A={k:[] for k in 'vncubwis'};base=0;ntri=0
    for name,f,col,(lo,hi),res,tri,rig in parts:
        lo=np.array(lo);hi=np.array(hi);ax=[np.arange(l,h,res,dtype=F32) for l,h in zip(lo,hi)]
        G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); vol=np.concatenate([f(g[None]) for g in G],0)
        v,t,_,_=marching_cubes(vol,0,spacing=(res,)*3); v=(v+lo).astype(F32)
        if len(t)>tri: v,t=fs.simplify(v,t.astype(np.int32),1-tri/len(t))
        v=v.astype(F32);e=.0015; n=np.stack([f(v+V(*d)*e)-f(v-V(*d)*e) for d in np.eye(3)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9
        a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]]
        if (((np.cross(b-a,c-a))*n[t[:,0]]).sum(-1)>0).mean()>.5: t=t[:,::-1]
        x,y,z=v.T;q=np.abs(x); C4=np.zeros((len(v),4),F32); C4[:,:3]=col; S=np.zeros((len(v),2),F32); U=np.c_[(x+.11)/.22,(1.78-y)/.28].astype(F32)
        if name=='head': C4[:,3]=((n[:,2]>.02)&(y>1.505))
        if name=='jacket':
            w=J['handL'];e2=J['farmL'];a1=(w-e2)/np.linalg.norm(w-e2);qv=np.c_[q,y,z];u=(qv-e2)@a1;a2=(e2-J['uarmL']);Lu=np.linalg.norm(a2);a2=a2/Lu;up=(qv-J['uarmL'])@a2
            S[:,0]=np.where(u>0,Lu+u,up); da=np.minimum(cone(qv,J['uarmL'],e2,0,0),cone(qv,e2,w,0,0)); S[:,1]=np.where((q>.150)&(da<.115),1.0,.7)
        if name=='jogger': S[:,0]=np.where(q>.02,z,1);S[:,1]=np.where((n*np.c_[np.sign(x),0*x,0*x]).sum(1)>.55,3.0,2.6)
        if name in('shoe',): S[:,0]=z;S[:,1]=2.0
        if name=='hair':
            # degradado a la punta
            T=np.zeros(len(v));best=np.full(len(v),9.);gr=np.zeros(len(v),int)
            for i,(a,m,tt,r,g) in enumerate(HAIR):
                d1=cone(v,a,m,r,r*.74);d2=cone(v,m,tt,r*.74,.001);d=np.minimum(d1,d2); L1=np.linalg.norm(m-a);L2=np.linalg.norm(tt-m); s=np.where(d1<d2,np.clip((v-a)@(m-a)/L1**2,0,1)*L1,L1+np.clip((v-m)@(tt-m)/L2**2,0,1)*L2)/(L1+L2)
                k=d<best;best[k]=d[k];T[k]=s[k];gr[k]='FTB'.index(g)
            S[:,0]=T;S[:,1]=4.0
        if name=='pins':
            pc=[(.97,.80,.22),(.20,.76,.72),(.95,.32,.55),(.95,.93,.86),(.55,.40,.90),(.95,.45,.18),(.30,.85,.45)]
            k=np.argmin(np.stack([np.linalg.norm(v-V(*c),axis=1) for c,_ in PINS],1),1); C4[:,:3]=np.array(pc)[k]
        if name=='phones': a7=np.array([.60,.30,.74]);a7/=np.linalg.norm(a7);dd=np.c_[q,y,z]-np.array([.080,1.440,.075]);uu=dd@a7;C4[(uu<.0165)|(z<.05),:3]=C['black']
        if name=='cans': C4[(y<1.20)&(x>0),:3]=(.15,.70,.70);C4[(y<1.20)&(x<0),:3]=(.95,.45,.18);C4[y>1.262,:3]=(.95,.30,.45)
        if name=='mask': C4[(q>.045)&(z>.09)&(y<1.575),:3]=(.92,.30,.42)
        if name=='pack': C4[(z<-.318)&(y<1.21),:3]=(.25,.245,.31);C4[(np.abs(x)<.03)&(z<-.300)&(y>1.21),:3]=C['orange']
        bi=np.zeros((len(v),4),np.int32);bw=np.zeros((len(v),4),F32)
        if rig=='head': w=np.clip((y-1.455)/.06,0,1);bi[:,0]=ORDER.index('head');bi[:,1]=ORDER.index('neck');bw[:,0]=w;bw[:,1]=1-w
        elif rig=='hair': hb=np.array([ORDER.index(b) for b in('hairF','hairT','hairB')]);bi[:,0]=ORDER.index('head');bi[:,1]=hb[gr];w=np.clip((S[:,0]-.18)/.6,0,1)*(best<.02);bw[:,1]=w;bw[:,0]=1-w
        elif rig: bi[:,0]=ORDER.index(rig);bw[:,0]=1
        else:
            D=[]
            for bn in GRP[name]:
                a,b=seg[bn];d=cone(v,a,b,0,0)
                if bn[-1]=='L': d=np.where(x<-.004,9,d)
                if bn[-1]=='R': d=np.where(x>.004,9,d)
                if name=='jacket' and bn[:4]=='uarm': d=d+.018
                if name=='jacket' and bn[:4]=='clav': d=d+.03
                if name=='jogger' and bn=='hips': d=np.where(y>.90,d-.05,d)
                D.append(d)
            D=np.stack(D,-1);W=1/(np.maximum(D,.003)**(5 if name!='hand' else 7));W[D>5]=0;o=np.argsort(-W,1)[:,:4];k=o.shape[1];ww=np.take_along_axis(W,o,1);ww/=ww.sum(1,keepdims=True)
            bi[:,:k]=np.array([ORDER.index(b) for b in GRP[name]])[o];bw[:,:k]=ww
        for k,a in zip('vncubws',(v,n,C4,U,bi,bw,S)): A[k].append(a)
        A['i'].append(t.astype(np.int32)+base);base+=len(v);ntri+=len(t)
    for k in A: np.concatenate(A[k]).astype('<i4' if k in 'bi' else '<f4').tofile(OUT+pre+k+'.bin')
    print(pre,'verts',base,'tris',ntri)
if __name__=='__main__':
    build(P,'k_'); build([('mask',mask,(.24,.235,.30),((-.13,1.48,-.15),(.13,1.66,.16)),.0036,2600,'head')],'km_')
    json.dump({'order':ORDER,'parent':[ORDER.index(PAR[b]) if PAR[b] else -1 for b in ORDER],'pos':[[round(float(q),5) for q in J[b]] for b in ORDER],'palm':PALM.tolist(),'ax':AX.tolist()},open(OUT+'char.json','w')); print(len(ORDER),'huesos')
