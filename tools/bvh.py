# Lector BVH (captura de movimiento CMU) y conversion a los huesos de Kai
import numpy as np,json,os
from scipy.spatial.transform import Rotation as Ro
from scipy.ndimage import gaussian_filter1d as gf
H=os.path.dirname(os.path.abspath(__file__));C=json.load(open(H+'/../data/char.json'));ORDER=C['order'];POS=np.array(C['pos']);PAR=C['parent'];IX={b:i for i,b in enumerate(ORDER)}
CMU=os.environ.get('CMU_DIR','/home/claude/una-dinosauria/cmu-mocap/data')
def load(name,fps=30):
    L=open(f'{CMU}/{int(name.split("_")[0]):03d}/{name}.bvh',errors='ignore').read().split('\n');st=[];J=[];i=0;nch=0
    while 'MOTION' not in L[i]:
        t=L[i].split();i+=1
        if not t: continue
        if t[0] in('ROOT','JOINT'): J.append(dict(n=t[1],p=st[-1] if st else -1)); st.append(len(J)-1)
        elif t[0]=='End': st.append(st[-1])
        elif t[0]=='}': st.pop()
        elif t[0]=='OFFSET' and 'o' not in J[st[-1]]: J[st[-1]]['o']=np.array(t[1:4],float)
        elif t[0]=='CHANNELS': J[st[-1]].update(c=nch,k=int(t[1]));nch+=int(t[1])
    M=np.array([l.split() for l in L[i+3:] if l.strip()],float)[1:]; s=max(1,round(120/fps))
    G={};P={};P0={}
    for q,j in enumerate(J):
        e=M[:,j['c']+(3 if j['k']==6 else 0):][:,:3]; r=Ro.from_euler('ZYX',e,degrees=True)
        if j['p']<0: G[j['n']]=r;P[j['n']]=M[:,:3];P0[j['n']]=np.zeros(3)
        else: a=J[j['p']]['n'];G[j['n']]=G[a]*r;P[j['n']]=P[a]+G[a].apply(j['o']);P0[j['n']]=P0[a]+j['o']
    return {k:v[::s] for k,v in G.items()},{k:v[::s] for k,v in P.items()},P0
MAP={'hips':'Hips','spine':'LowerBack','chest':'Spine','uchest':'Spine1','neck':'Neck1','head':'Head'}
for s,S in(('L','Left'),('R','Right')): MAP.update({'clav'+s:S+'Shoulder','uarm'+s:S+'Arm','farm'+s:S+'ForeArm','hand'+s:S+'Hand','thigh'+s:S+'UpLeg','shin'+s:S+'Leg','foot'+s:S+'Foot','toe'+s:S+'ToeBase'})
CH={'uarm':'farm','farm':'hand','thigh':'shin','shin':'foot'}
def conv(name,fps=30):
    """-> dict hueso: Rotation global (T), cadera (T,3) en metros"""
    G,P,P0=load(name,fps);u=lambda v:v/np.linalg.norm(v);A={}
    fr=lambda d:(lambda y,x:np.stack([x,y,np.cross(x,y)],1))(u(d),u(np.cross(d,[0,0,1.])))
    for b,j in MAP.items():
        k=b[:-1];s=b[-1]
        if k in CH: c=CH[k]+s;m=POS[IX[c]]-POS[IX[b]];t=P0[MAP[c]]-P0[j]
        elif k=='hand': m=POS[IX['mi1'+s]]-POS[IX[b]];t=np.array([1. if s=='L' else -1.,0,0])
        else: A[b]=Ro.identity();continue
        A[b]=Ro.from_matrix(fr(t)@fr(m).T) if k in('uarm','farm','hand') else Ro.align_vectors([u(t)],[u(m)])[0]
    leg=np.linalg.norm(P0['LeftLeg']-P0['LeftUpLeg'])+np.linalg.norm(P0['LeftFoot']-P0['LeftLeg']); sc=(.935-.098)/leg
    R={b:G[j]*A[b] for b,j in MAP.items()}; h=P['Hips']*sc; foot=np.minimum(P['LeftFoot'][:,1],P['RightFoot'][:,1])*sc
    return R,h,sc,foot
def fk(R,h):
    n=len(h);G={};P={}
    for i,b in enumerate(ORDER):
        p=PAR[i]; G[b]=R.get(b) or G[ORDER[p]]
        P[b]=h+0. if p<0 else P[ORDER[p]]+G[ORDER[p]].apply(POS[i]-POS[p])
    return P
