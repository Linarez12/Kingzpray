# Adapta las animaciones CC0 de Quaternius (Universal Animation Library 1 y 2) al rig de Kai
import json,struct,glob,numpy as np,os
from scipy.spatial.transform import Rotation as Ro, Slerp
D=os.environ.get('SUMI_ANIMS',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../dl/'))+'/'; OUT=os.path.join(os.path.dirname(__file__),'../data/')
C=json.load(open(OUT+'char.json'));ORDER=C['order'];POS=np.array(C['pos']);PAR=C['parent']
FN={'thumb':'th','f_index':'in','f_middle':'mi','f_ring':'ri','f_pinky':'pi'}
MAP={'hips':'DEF-hips','spine':'DEF-spine.001','chest':'DEF-spine.002','uchest':'DEF-spine.003','neck':'DEF-neck','head':'DEF-head'}
for s in 'LR':
    MAP.update({'clav'+s:'DEF-shoulder.'+s,'uarm'+s:'DEF-upper_arm.'+s,'farm'+s:'DEF-forearm.'+s,'hand'+s:'DEF-hand.'+s,'thigh'+s:'DEF-thigh.'+s,'shin'+s:'DEF-shin.'+s,'foot'+s:'DEF-foot.'+s,'toe'+s:'DEF-toe.'+s})
    for a,b in FN.items():
        for i in(1,2,3): MAP[b+str(i)+s]=f'DEF-{a}.0{i}.{s}'
WANT={'idle':'Idle_Loop','talk':'Idle_Talking_Loop','walk':'Walk_Loop','jog':'Jog_Fwd_Loop','sprint':'Sprint_Loop','jump':'Jump_Start','air':'Jump_Loop','land':'Jump_Land','roll':'Roll','crouch':'Crouch_Idle_Loop','crouchw':'Crouch_Fwd_Loop','dance':'Dance_Loop','kneel':'Fixing_Kneeling','sit':'Sitting_Idle_Loop','sitin':'Sitting_Enter','sitout':'Sitting_Exit','pick':'PickUp_Table','push':'Push_Loop','hit':'Hit_Knockback','slidein':'Slide_Start','slide':'Slide_Loop','slideout':'Slide_Exit','climb':'ClimbUp_1m_RM','njump':'NinjaJump_Start','nair':'NinjaJump_Idle_Loop','nland':'NinjaJump_Land','arms':'Idle_FoldArms_Loop','rail':'Idle_Rail_Loop','phone':'Idle_TalkingPhone_Loop','eat':'Consume','getup':'LayToIdle','throw':'OverhandThrow','drive':'Driving_Loop','swim':'Swim_Fwd_Loop','interact':'Interact'}
FPS=30; meta={}; blob=[];off=0
def load(f):
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);return j,b[28+n:]
def acc(j,bn,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);k={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']];return np.frombuffer(bn,'<f4',a['count']*k,o).reshape(-1,k)
for f in glob.glob(D+'ual1/*/Godot/*.glb')+glob.glob(D+'ual2/*/Unreal-Godot/UAL2*.glb'):
    j,bn=load(f);N=j['nodes'];nm={x.get('name'):i for i,x in enumerate(N)}
    if 'pelvis' in nm:
        al={'DEF-hips':'pelvis','DEF-spine.001':'spine_01','DEF-spine.002':'spine_02','DEF-spine.003':'spine_03','DEF-neck':'neck_01','DEF-head':'Head'}
        for s in 'LR':
            for a,b in (('shoulder','clavicle'),('upper_arm','upperarm'),('forearm','lowerarm'),('hand','hand'),('thigh','thigh'),('shin','calf'),('foot','foot'),('toe','ball')): al[f'DEF-{a}.{s}']=b+'_'+s.lower()
            for a in FN:
                for i in (1,2,3): al[f'DEF-{a}.0{i}.{s}']=a.replace('f_','')+f'_0{i}_'+s.lower()
        for a,b in al.items(): nm[a]=nm[b]
    pa={c:i for i,x in enumerate(N) for c in x.get('children',[])}
    def globs(rot,tr): # rot[i]: Rotation (T), tr[i]: (T,3)
        R={};P={}
        def g(i):
            if i in R: return
            if i in pa: g(pa[i]);q=pa[i];R[i]=R[q]*rot[i];P[i]=P[q]+R[q].apply(tr[i])
            else: R[i]=rot[i];P[i]=tr[i]
        for b in MAP.values(): g(nm[b])
        return R,P
    rq=lambda x:np.array(x.get('rotation',[0,0,0,1]),float); rt=lambda x:np.array(x.get('translation',[0,0,0]),float)
    R0,P0=globs({i:Ro.from_quat(rq(x)[None]) for i,x in enumerate(N)},{i:rt(x)[None] for i,x in enumerate(N)})
    # alineacion de reposo: direccion hueso mio -> suyo
    CH={}
    for b in ORDER:
        k=[c for c in ORDER if PAR[ORDER.index(c)]==ORDER.index(b) and c in MAP]; 
        if b.startswith('hand'): k=['mi1'+b[-1]]
        CH[b]=k[0] if k else None
    A={}
    for b in MAP:
        p=ORDER.index(b); side=b[-1] if b[-1] in 'LR' else ''
        if side and b[:4] in('uarm','farm','hand') or b[:2] in('in','mi','ri','pi','th') and side and b[2] in '123':
            c=CH[b]
            if c is None: A[b]=A[ORDER[PAR[p]]];continue
            m=POS[ORDER.index(c)]-POS[p];t=(P0[nm[MAP[c]]]-P0[nm[MAP[b]]])[0]
            # marco con eje z (frente) comun para conservar el giro
            fr=lambda d:(lambda y,x:np.stack([x,y,np.cross(x,y)],1))(d/np.linalg.norm(d),np.cross(d,[0,0,1])/np.linalg.norm(np.cross(d,[0,0,1])))
            A[b]=Ro.from_matrix(fr(t)@fr(m).T)
        elif b[:5] in('thigh','shin'+side): 
            c=CH[b];m=POS[ORDER.index(c)]-POS[p];t=(P0[nm[MAP[c]]]-P0[nm[MAP[b]]])[0];A[b]=Ro.align_vectors([t/np.linalg.norm(t)],[m/np.linalg.norm(m)])[0]
        else: A[b]=Ro.identity()
    if 'ual1' in f: print('hips ref',P0[nm['DEF-hips']],'pie',P0[nm['DEF-foot.L']],P0[nm['DEF-toe.L']])
    sc=(POS[0][1]-.098)/(P0[nm['DEF-hips']][0][1]-P0[nm['DEF-foot.L']][0][1])
    for key,name in WANT.items():
        an=[a for a in j['animations'] if a['name']==name]
        if not an: continue
        an=an[0];ch={}
        for c in an['channels']: s=an['samplers'][c['sampler']];ch[(c['target']['node'],c['target']['path'])]=(acc(j,bn,s['input'])[:,0],acc(j,bn,s['output']))
        T=max(t[-1] for t,_ in ch.values()); nf=max(2,int(round(T*FPS))+1);ts=np.linspace(0,T,nf);rot={};tr={}
        for i,x in enumerate(N):
            if (i,'rotation') in ch:
                t,v=ch[(i,'rotation')]; rot[i]=Slerp(t,Ro.from_quat(v))(np.clip(ts,t[0],t[-1])) if len(t)>1 else Ro.from_quat(np.repeat(v,nf,0))
            else: rot[i]=Ro.from_quat(np.repeat(rq(x)[None],nf,0))
            if (i,'translation') in ch: t,v=ch[(i,'translation')];tr[i]=np.stack([np.interp(ts,t,v[:,k]) for k in range(3)],1)
            else: tr[i]=np.repeat(rt(x)[None],nf,0)
        R,P=globs(rot,tr);G={}
        for b in ORDER:
            if b in MAP: i=nm[MAP[b]];G[b]=R[i]*R0[i].inv()*A[b]
            else: G[b]=G[ORDER[PAR[ORDER.index(b)]]]
        q=np.zeros((nf,len(ORDER),4))
        for k,b in enumerate(ORDER): 
            l=G[b] if PAR[k]<0 else G[ORDER[PAR[k]]].inv()*G[b]; e=l.as_quat(); 
            for z in range(1,nf): 
                if (e[z]*e[z-1]).sum()<0:e[z]*=-1
            q[:,k]=e
        h=(P[nm['DEF-hips']]-P0[nm['DEF-hips']])*sc
        # velocidad natural del pie apoyado (para no patinar)
        fz=P[nm['DEF-foot.L']]*sc; dz=np.diff(fz[:,2])*FPS; st=fz[:-1,1]<np.percentile(fz[:,1],25); sp=-np.median(dz[st]) if st.any() else 0
        meta[key]=dict(o=off,n=nf,loop='Loop' in name,len=float(T),speed=round(float(sp),3)); blob.append(np.concatenate([(q*32767).round().astype('<i2').reshape(nf,-1),(h*8000).round().clip(-32767,32767).astype('<i2')],1).ravel());off+=blob[-1].size
b=np.concatenate(blob);b.tofile(OUT+'anims.bin');json.dump(dict(bones=len(ORDER),stride=len(ORDER)*4+3,clips=meta),open(OUT+'anims.json','w'));print(len(meta),'clips',b.nbytes//1024,'KB');print({k:(v['n'],v['speed']) for k,v in meta.items()})
