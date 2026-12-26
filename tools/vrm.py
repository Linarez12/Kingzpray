# Convierte modelos VRoid (CC0) al rig de Kai: misma pose de reposo que las animaciones, un solo atlas y gestos de cara.
import json,struct,io,os,sys,math,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.spatial.transform import Rotation as Ro
import fast_simplification as fs
H=os.path.dirname(os.path.abspath(__file__));SRC=os.environ.get('VRM_DIR','/home/claude/madjin/vrm-samples/vroid/beta');OUT=H+'/../data/';TEX=H+'/../tex/'
C=json.load(open(OUT+'char.json'));ORDER=C['order'];KP=np.array(C['pos']);PAR=C['parent'];IX={b:i for i,b in enumerate(ORDER)}
HB={'hips':'hips','spine':'spine','chest':'chest','uchest':'upperChest','neck':'neck','head':'head'}
for s,S in(('L','left'),('R','right')):
    HB.update({'clav'+s:S+'Shoulder','uarm'+s:S+'UpperArm','farm'+s:S+'LowerArm','hand'+s:S+'Hand','thigh'+s:S+'UpperLeg','shin'+s:S+'LowerLeg','foot'+s:S+'Foot','toe'+s:S+'Toes'})
    for a,b in(('th','Thumb'),('in','Index'),('mi','Middle'),('ri','Ring'),('pi','Little')):
        for k,q in enumerate(('Proximal','Intermediate','Distal')): HB[f'{a}{k+1}{s}']=S+b+q
u_=lambda v:v/(np.linalg.norm(v)+1e-12)
def load(f):
    b=open(f'{SRC}/{f}.vrm','rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),b[28+n:]
CT={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,b,i):
    a=j['accessors'][i];k=NC[a['type']];d=np.dtype(CT[a['componentType']]);
    if 'bufferView' not in a: o=np.zeros((a['count'],k),d)
    else:
        v=j['bufferViews'][a['bufferView']];st=v.get('byteStride',0) or d.itemsize*k;q=v.get('byteOffset',0)+a.get('byteOffset',0);raw=np.frombuffer(b,'u1',(a['count']-1)*st+d.itemsize*k,q)
        o=np.lib.stride_tricks.as_strided(raw,(a['count'],d.itemsize*k),(st,1)).copy().view(d).reshape(a['count'],k)
    if 'sparse' in a:
        s=a['sparse'];iv=j['bufferViews'][s['indices']['bufferView']];ii=np.frombuffer(b,CT[s['indices']['componentType']],s['count'],iv.get('byteOffset',0)+s['indices'].get('byteOffset',0));vv=j['bufferViews'][s['values']['bufferView']];o=o.copy();o[ii]=np.frombuffer(b,d,s['count']*k,vv.get('byteOffset',0)+s['values'].get('byteOffset',0)).reshape(-1,k)
    return o
def img(j,b,m): 
    t=j['materials'][m]['pbrMetallicRoughness'].get('baseColorTexture');v=j['bufferViews'][j['images'][j['textures'][t['index']]['source']]['bufferView']];o=v.get('byteOffset',0);return Image.open(io.BytesIO(b[o:o+v['byteLength']])).convert('RGBA')
def kind(n):
    for k,w in(('FaceBrow','brow'),('FaceMouth','mouth'),('EyeIris','iris'),('EyeHighlight','hi'),('EyeWhite','white'),('FaceEyelash','lash'),('FaceEyeline','line'),('EyeExtra','extra'),('HairBack','hback'),('Face_00','face'),('Body_00','body'),('Tops','top'),('AccessoryNeck','acc'),('Bottoms','bot'),('Shoes','shoe'),('Onepiece','top'),('Hair_00','hair')):
        if w and k in n: return w
    return 'acc'
REG=dict(face=0,body=0,mouth=6,iris=6,white=6,hi=6,brow=1,lash=5,line=5,hair=1,hback=1,top=2,acc=7,bot=3,shoe=4)
MORPH=['EYE_Close','ALL_Angry','ALL_Fun','MTH_A','ALL_Surprised','ALL_Joy']
hx=lambda h:tuple(int(h[i:i+2],16)/255 for i in(0,2,4))
def matcol(j,m):
    p=j['extensions']['VRM'].get('materialProperties');c=p[m]['vectorProperties'].get('_Color',[1,1,1,1]) if p else [1,1,1,1];return np.array(c)
KN=['face','body','mouth','iris','white','hi','brow','lash','line','hair','hback','top','acc','bot','shoe','pack']
BIG=dict(face=1024,top=1024,body=512,bot=512,hair=512,shoe=256,mouth=256,iris=256,white=128,hi=128,brow=256,lash=256,line=256,hback=256,acc=256)
SLOT=dict(face=(0,0),top=(1024,0),body=(0,1024),bot=(512,1024),hair=(1024,1024),shoe=(1536,1024),mouth=(1792,1024),iris=(1536,1280),brow=(1792,1280),lash=(0,1536),line=(256,1536),hback=(512,1536),acc=(768,1536),white=(1024,1536),hi=(1152,1536),pack=(1280,1536))
FACE={'face','mouth','iris','white','hi','brow','lash','line'};HAIR={'hair','hback'}
class M: pass
def geo(src,h,kinds,skip): # lee, escala y lleva a la pose de reposo del rig
    j,b=load(src);N=j['nodes'];pa={c:i for i,x in enumerate(N) for c in x.get('children',[])};hb={q['bone']:q['node'] for q in j['extensions']['VRM']['humanoid']['humanBones']}
    def gp(i):
        p=np.zeros(3)
        while i is not None: p=p+np.array(N[i].get('translation',[0,0,0]));i=pa.get(i)
        return p
    F=np.array([-1.,1,-1]);node={k:hb[v] for k,v in HB.items() if v in hb};P0={k:gp(i)*F for k,i in node.items()};top=P0['head'][1];sc=h/top
    if 'uchest' not in P0: node['uchest']=node['chest'];P0['uchest']=P0['chest']*.5+P0['neck']*.5
    P0={k:v*sc for k,v in P0.items()};inv={}
    for k,i in node.items(): inv[i]=k
    def human(i):
        while i is not None and i not in inv: i=pa.get(i)
        return inv.get(i,'hips')
    CHB={}
    for s in 'LR':
        CHB.update({'uarm'+s:'farm'+s,'farm'+s:'hand'+s,'hand'+s:'mi1'+s,'thigh'+s:'shin'+s,'shin'+s:'foot'+s})
        for f in('th','in','mi','ri','pi'): CHB[f+'1'+s]=f+'2'+s;CHB[f+'2'+s]=f+'3'+s
    fr=lambda d:(lambda y,x:np.stack([x,y,np.cross(x,y)],1))(u_(d),u_(np.cross(d,[0,0,1.])))
    R={};P1={}
    for k in ORDER:
        if k not in P0: continue
        p=PAR[IX[k]];pk=ORDER[p] if p>=0 else None
        if k in CHB and CHB[k] in P0:
            t=P0[CHB[k]]-P0[k];m=KP[IX[CHB[k]]]-KP[IX[k]];R[k]=Ro.from_matrix(fr(m)@fr(t).T) if k[:2] in('ua','fa','ha','in','mi','ri','pi') else Ro.align_vectors([u_(m)],[u_(t)])[0]
        elif pk in R and k[:2] in('in','mi','ri','pi','th') and k[2]=='3': R[k]=R[pk]
        else: R[k]=Ro.identity()
        P1[k]=P0[k].copy() if pk is None else P1[pk]+R[pk].apply(P0[k]-P0[pk])
    o=M();o.P0=P0;o.P1=P1;o.sc=sc;o.V=[];o.V0=[];o.N=[];o.UV=[];o.B=[];o.W=[];o.RG=[];o.MO=[];o.T=[];o.tx={};off=0;hd=P1['head'];tc={}
    for nd in N:
        if 'mesh' not in nd: continue
        me=j['meshes'][nd['mesh']];jo=j['skins'][nd['skin']]['joints'];tn=me.get('extras',{}).get('targetNames') or me['primitives'][0].get('extras',{}).get('targetNames') or [];seen={}
        for pr in me['primitives']:
            mt=j['materials'][pr['material']]['name'];k=kind(mt)
            if k=='extra' or k in skip or k not in kinds: continue
            key=(pr['attributes']['POSITION'],k)
            if key not in seen:
                at=pr['attributes'];v=acc(j,b,at['POSITION']).astype(float)*F*sc;n=acc(j,b,at['NORMAL']).astype(float)*F;uv=acc(j,b,at['TEXCOORD_0']).astype(float);jn=acc(j,b,at['JOINTS_0']).astype(int);w=acc(j,b,at['WEIGHTS_0']).astype(float)
                bn=np.array([IX[human(q)] for q in jo])[jn];vo=np.zeros_like(v);no=np.zeros_like(n)
                for q in range(4):
                    for bi in np.unique(bn[:,q]):
                        m=(bn[:,q]==bi)&(w[:,q]>0);kk=ORDER[bi]
                        if m.any(): vo[m]+=w[m,q,None]*(R[kk].apply(v[m]-P0[kk])+P1[kk]);no[m]+=w[m,q,None]*R[kk].apply(n[m])
                if k in HAIR:
                    d=vo-(hd+np.array([0,.10*sc,0]));Ln=np.linalg.norm(d,axis=1);wt=np.clip((Ln-.115)/.16,0,.85);sel=np.where(d[:,1]>.10,IX['hairT'],np.where(d[:,2]>.03,IX['hairF'],IX['hairB']));wt=np.where(sel==IX['hairF'],wt*.5,wt);z=np.zeros(len(v),int);bn=np.stack([z+IX['head'],sel,z,z],1);w=np.stack([1-wt,wt,wt*0,wt*0],1)
                mo=np.zeros((len(MORPH),len(v),3))
                for mi,mn in enumerate(MORPH):
                    ti=[i for i,t in enumerate(tn) if t.endswith(mn)]
                    if ti and 'targets' in pr: mo[mi]=acc(j,b,pr['targets'][ti[0]]['POSITION']).astype(float)*F*sc
                seen[key]=off;o.V.append(vo);o.V0.append(v);o.N.append(no);o.UV.append(uv);o.B.append(bn);o.W.append(w);o.RG.append(np.full(len(v),KN.index(k)));o.MO.append(mo);off+=len(v)
                if k not in o.tx:
                    im=np.asarray(img(j,b,pr['material']).resize((BIG[k],)*2,Image.LANCZOS)).astype(float);o.tx[k]=np.clip(im*np.r_[matcol(j,pr['material'])[:3],1.],0,255)
            o.T.append(acc(j,b,pr['indices']).reshape(-1,3).astype(int)+seen[key])
    for k in('V','V0','N','UV','B','W','RG','T'): setattr(o,k,np.concatenate(getattr(o,k)))
    o.MO=np.concatenate(o.MO,1);return o
def posmap(o,k): # posicion 3D (pose original) de cada texel, para pintar la ropa en el espacio
    s=BIG[k];P=np.full((s,s,3),np.nan);r=KN.index(k);q=o.T[o.RG[o.T[:,0]]==r]
    for t in q:
        u=(np.clip(o.UV[t],0,1))*s;x0,y0=np.maximum(np.floor(u.min(0)-1.5).astype(int),0);x1,y1=np.minimum(np.ceil(u.max(0)+1.5).astype(int),s)
        if x1-x0>s*.6 or x1<=x0 or y1<=y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5);a,b,c=u;d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        l0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d;l1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d;l2=1-l0-l1;e=-1.6*max(1/max(abs(d)**.5,1),.02);m=(l0>=e)&(l1>=e)&(l2>=e)
        if m.any(): p=l0[...,None]*o.V0[t[0]]+l1[...,None]*o.V0[t[1]]+l2[...,None]*o.V0[t[2]];P[y0:y1,x0:x1][m]=p[m]
    return P
def lum(a): 
    l=a[...,:3]@[.3,.59,.11]/255;return l
class Paint3: # pinta una prenda por zonas 3D conservando los pliegues
    def __init__(s,o,k,flat=None): s.o=o;s.k=k;s.a=o.tx[k];s.P=posmap(o,k);ok=~np.isnan(s.P[...,0]);l=lum(s.a);v=l[ok&(s.a[...,3]>120)];lo,hi=np.percentile(v,[3,88]);s.f=np.clip((l-lo)/(hi-lo+1e-6),0,1.12);s.ok=ok;s.C=np.zeros(s.a.shape[:2]+(3,));s.x,s.y,s.z=np.nan_to_num(s.P,nan=9).transpose(2,0,1)
    def fill(s,c,m=None): m=np.ones(s.f.shape,bool) if m is None else m;s.C[m]=hx(c);return s
    def decal(s,im,cx,cy,w,front=True,rot=0): # imagen proyectada en pecho o espalda
        im=np.asarray(im.rotate(rot,expand=False)).astype(float)/255;hh=w*im.shape[0]/im.shape[1];u=(s.x-cx)/w*(1 if front else -1)+.5;v=.5-(s.y-cy)/hh;m=(u>0)&(u<1)&(v>0)&(v<1)&((s.z>.0) if front else (s.z<-.0))&(abs(s.x)<.2);px=im[np.clip((v*im.shape[0]).astype(int),0,im.shape[0]-1),np.clip((u*im.shape[1]).astype(int),0,im.shape[1]-1)];a=px[...,3:]*m[...,None];s.C=s.C*(1-a)+px[...,:3]*a;return s
    def done(s,depth=.5,soft=.0):
        f=s.f[...,None];sh=s.C*np.array([.50,.46,.72])**(depth*1.6);o=np.where(f<.75,sh+(s.C-sh)*np.clip(f/.75,0,1),s.C+(1-s.C)*.10*np.clip((f-.75)/.37,0,1));s.a[...,:3]=o*255;s.o.tx[s.k]=s.a
def grad(a,cols): # degradado por luminancia (cabello, iris)
    l=np.clip(lum(a),0,1);v=l[a[...,3]>120];lo,hi=np.percentile(v,[2,98]);t=np.clip((l-lo)/(hi-lo+1e-6),0,1)*(len(cols)-1);i=np.clip(t.astype(int),0,len(cols)-2);C=np.array([hx(c) for c in cols]);f=(t-i)[...,None];a[...,:3]=(C[i]*(1-f)+C[i+1]*f)*255
def hair(o,cols,tip=None,t0=.62,t1=.8):
    for k in('hair','hback'):
        if k in o.tx:
            grad(o.tx[k],cols)
            if tip: v=np.linspace(0,1,BIG[k])[:,None];m=np.clip((v-t0)/(t1-t0),0,1)[...,None];l=np.clip(lum(o.tx[k])*2.2+.45,0,1.1)[...,None];o.tx[k][...,:3]=o.tx[k][...,:3]*(1-m)+np.clip(np.array(hx(tip))*l,0,1)*255*m
def build(name,body,face=None,hairs=None,h=1.52,dress=None,hide=None,skip=(),A=2048,tris=None,lod=None,extra=None,hs=1.0):
    o=geo(body,h,set(KN)-(FACE if face else set())-(HAIR if hairs else set()),skip)
    for src,ks in((face,FACE),(hairs,HAIR)):
        if not src: continue
        g=geo(src,h,ks,());s=(o.sc/g.sc)*hs if hs!=1 else 1.0;
        for a in('V','V0'): setattr(g,a,(getattr(g,a)-g.P1['head'])*s+o.P1['head']+([0,.0,.0]))
        g.MO*=s;n=len(o.V);o.T=np.concatenate([o.T,g.T+n]);o.tx.update(g.tx)
        for a in('V','V0','N','UV','B','W','RG'): setattr(o,a,np.concatenate([getattr(o,a),getattr(g,a)]))
        o.MO=np.concatenate([o.MO,g.MO],1)
    P1=o.P1;sc=o.sc
    if dress: dress(o)
    # triangulos invisibles o tapados por la ropa
    kv=np.array(KN)[o.RG][o.T[:,0]];keep=np.ones(len(o.T),bool)
    for k in o.tx:
        q=np.where(kv==k)[0]
        if k in('body','top','bot','hair','shoe','hback','acc'): s=BIG[k];cen=o.UV[o.T[q]];pts=np.concatenate([cen,cen.mean(1,keepdims=True)],1);px=np.clip((pts%1.0001*s).astype(int),0,s-1);keep[q]=(o.tx[k][px[...,1],px[...,0],3]>90).any(1)
    if hide: q=kv=='body';c=o.V0[o.T];keep&=~(q&hide(c,o).all(1))
    o.T=o.T[keep]
    if extra: extra(o)
    pos=np.zeros((len(ORDER),3));hd=P1['head'];ex=dict(hairF=hd+[0,.18*sc,.07],hairT=hd+[0,.215*sc,-.02],hairB=hd+[0,.16*sc,-.09],pack=P1['uchest']+[0,.02,-.13])
    for i,k in enumerate(ORDER): pos[i]=P1.get(k,ex.get(k,pos[PAR[i]]))
    cv=Image.new('RGBA',(2048,2048),(128,128,128,255))
    for k,a in o.tx.items():
        if k not in('brow','lash','line','hi','hair','hback'): # sangrado de borde
            m=a[...,3]<60
            if m.any() and (~m).any():
                from scipy.ndimage import distance_transform_edt as edt
                ii=edt(m,return_distances=False,return_indices=True);a[...,:3]=a[...,:3][ii[0],ii[1]]
        elif k!='hi': m=a[...,3]<8;a[m,:3]=a[~m,:3].mean(0) if (~m).any() else 0
        cv.paste(Image.fromarray(a.clip(0,255).astype(np.uint8)),SLOT[k])
    RG=o.RG;uvn=np.zeros_like(o.UV)
    for i,k in enumerate(KN):
        m=RG==i
        if m.any(): s=BIG.get(k,512);g=1.5/s;q=o.UV[m];q=np.where((q>=0)&(q<=1),q,q%1.0);uvn[m]=(np.clip(q,g,1-g)*s+np.array(SLOT[k]))/2048
    if A!=2048: cv=cv.resize((A,A),Image.LANCZOS)
    cv.save(TEX+f'ch_{name}.png');reg=np.array([REG.get(k,7) for k in KN])[RG];V,T,NN,B,W,MO=o.V,o.T,o.N,o.B,o.W,o.MO
    def emit(V,T,NN,uvn,B,W,reg,MO,RG):
        us,ii=np.unique(T.ravel(),return_inverse=True);V,NN,uvn,B,W,reg,MO,RG=V[us],NN[us],uvn[us],B[us],W[us],reg[us],MO[:,us],RG[us];T=ii.reshape(-1,3)[:,::-1]
        n=NN/(np.linalg.norm(NN,axis=1,keepdims=True)+1e-9)
        # normales de cara: esferizadas, sombra limpia tipo anime
        fc=(RG==KN.index('face'))&(V[:,1]>pos[IX['head']][1]-.01);c=pos[IX['head']]+np.array([0,.055,-.045]);sp=V-c;sp[:,1]*=.45;sp/=np.linalg.norm(sp,axis=1,keepdims=True)+1e-9;n[fc]=n[fc]*.22+sp[fc]*.78;n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        hr=(reg==1);sp=V-(pos[IX['head']]+np.array([0,.07,-.02]));sp/=np.linalg.norm(sp,axis=1,keepdims=True)+1e-9;n[hr]=n[hr]*.45+sp[hr]*.55;n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        so=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,so,1);bb=np.take_along_axis(B,so,1);bb=np.where(w>0,bb,0);w=w/w.sum(1,keepdims=True);col=np.zeros((len(V),4),'u1');col[:,0]=reg*30;kn=np.array(KN)[RG];col[:,1]=np.where(np.isin(kn,['mouth','iris','white','hi','brow','lash','line']),0,255);col[:,2]=np.where(kn=='face',255,0);col[:,3]=255
        return dict(v=V.astype('<f4'),n=n.astype('<f4'),u=uvn.astype('<f4'),c=(col/255).astype('<f4'),b=bb.astype('<i4'),w=w.astype('<f4'),i=T.astype('<i4'),m=MO.astype('<f4'))
    def simp(target):
        fm=np.isin(RG[T[:,0]],[KN.index(k) for k in('mouth','iris','white','hi','brow','lash','line','pack','top','bot','shoe') if target>5000 or k not in('top','bot','shoe')]);out=[T[fm]];rest=np.unique(RG[T[~fm][:,0]]);tot=(~fm).sum();r=min(1,max(.02,(target-fm.sum())/tot));vv=[V];S=[]
        for g in rest:
            t=T[~fm][RG[T[~fm][:,0]]==g];us,ii=np.unique(t.ravel(),return_inverse=True);k=KN[g];q=min(1,r*(1.6 if k=='face' else 1.0)) 
            # une por posicion para simplificar sin grietas y reasigna al vertice mas cercano
            pu,pi=np.unique(np.round(V[us],5),axis=0,return_inverse=True);pi=pi.ravel();tt=pi[ii].reshape(-1,3);tt=tt[(tt[:,0]!=tt[:,1])&(tt[:,1]!=tt[:,2])&(tt[:,0]!=tt[:,2])]
            pv,pt=fs.simplify(pu.astype(np.float32),tt.astype(np.int32),target_reduction=float(np.clip(1-q,0,.98)),agg=5)
            from scipy.spatial import cKDTree
            # uv coherente: cada triangulo toma vertices de la misma isla
            from scipy.sparse import coo_matrix
            from scipy.sparse.csgraph import connected_components as ccp
            e=np.concatenate([ii.reshape(-1,3)[:,[0,1]],ii.reshape(-1,3)[:,[1,2]]]);lab=ccp(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(us),len(us))))[1];tl=lab[ii.reshape(-1,3)[:,0]];_,near=cKDTree(V[t].mean(1)).query(pv[pt].mean(1),k=min(3,len(t)));near=near.reshape(len(pt),-1);nq=np.cross(pv[pt[:,1]]-pv[pt[:,0]],pv[pt[:,2]]-pv[pt[:,0]]);tn=np.cross(V[t[:,1]]-V[t[:,0]],V[t[:,2]]-V[t[:,0]]);best=np.argmax([(tn[near[:,k]]*nq).sum(1)/(np.linalg.norm(tn[near[:,k]],axis=1)+1e-12) for k in range(near.shape[1])],0);tl2=tl[near[np.arange(len(pt)),best]];nt=np.zeros((len(pt),3),int)
            for L_ in np.unique(tl2): m=tl2==L_;vi=np.where(lab==L_)[0];_,q2=cKDTree(V[us[vi]]).query(pv[pt[m]].reshape(-1,3));nt[m]=us[vi[q2]].reshape(-1,3)
            out.append(np.array(nt,int))
        o=np.concatenate(out);return o[(o[:,0]!=o[:,1])&(o[:,1]!=o[:,2])&(o[:,0]!=o[:,2])]
    LO=[T if not tris or tris>=len(T) else simp(tris)]
    if lod: LO.append(simp(lod))
    meta=dict(order=ORDER,parent=PAR,pos=[[round(float(q),5) for q in p] for p in pos],ax=C['ax'],palm=C['palm'],morphs=MORPH,lods=[]);blob=b'';meta['h']=float(V[:,1].max())
    for t in LO:
        d=emit(V,t,NN,uvn,B,W,reg,MO,RG);e=dict(nv=len(d['v']),ni=d['i'].size)
        for k in 'vnucbwim': e[k]=len(blob);blob+=d[k].tobytes()
        meta['lods'].append(e)
    open(OUT+f'ch_{name}.bin','wb').write(blob);json.dump(meta,open(OUT+f'ch_{name}.json','w'));print(name,'tris',[e['ni']//3 for e in meta['lods']],'verts',[e['nv'] for e in meta['lods']],len(blob)//1024,'KB alto',round(V[:,1].max(),2),'piso',round(V[:,1].min(),3))
    return meta
