# Peatones: malla ligera animada en el shader (uv2 = pieza, lado)
import numpy as np,json
import char as C
from char import *
from skimage.measure import marching_cubes
import fast_simplification as fs
def person(k):
    q0=mx
    coat=lambda p:su(cone(p,(0,.74 if k!=2 else .92,0),(0,1.34,-.01),.175 if k!=2 else .155,.150,(1.1,1,.78)),cone(q0(p),(0,1.36,0),(.14,1.36,0),.085,.07),.05)
    legs=lambda p:cone(q0(p),(.085,.80,0),(.10,.08,0),.082 if k!=1 else .052,.055 if k!=1 else .042); shoes=lambda p:np.maximum(cone(q0(p),(.10,.05,-.03),(.11,.04,.11),.052,.048),.0-p[...,1])
    arms=lambda p:cone(q0(p),(.185,1.34,0),(.235,.82,.02),.060,.046); hands=lambda p:ell(q0(p),(.24,.77,.03),(.035,.05,.04)); head_=lambda p:su(ell(p,(0,1.60,0),(.085,.115,.098)),cone(p,(0,1.40,0),(0,1.55,0),.045,.045),.03)
    if k==0: hair_=lambda p:np.maximum(ell(p,(0,1.645,-.018),(.102,.098,.110)),-box(p,(0,1.56,.10),(.075,.095,.09),.02))
    elif k==1: hair_=lambda p:np.maximum(su(ell(p,(0,1.640,-.016),(.106,.100,.112)),cone(p,(0,1.60,-.05),(0,1.18,-.10),.105,.06),.04),-box(p,(0,1.56,.12),(.070,.090,.10),.02))
    else: hair_=lambda p:np.maximum(su(ell(p,(0,1.63,-.02),(.112,.115,.118)),cone(p,(0,1.45,-.06),(0,1.40,-.09),.10,.08),.05),-box(p,(0,1.58,.12),(.066,.095,.09),.03))
    bag=lambda p:box(p,(0,1.16,-.20),(.12,.16,.06),.04) if k==2 else box(p,(.27,.62,.03),(.04,.11,.13),.03)
    return [('coat',coat,0,0,.022,700),('legs',legs,1,1,.018,420),('shoe',shoes,1,2,.014,260),('arm',arms,2,0,.018,360),('hand',hands,2,3,.014,120),('head',head_,0,3,.014,420),('hair',hair_,0,4,.014,420),('bag',bag,0 if k==2 else 2,5,.018,160)]
out=[];bl=b''
for k in range(3):
    V_=[];N_=[];U_=[];I_=[];base=0
    for name,f,part,cid,res,tri in person(k):
        ax=[np.arange(l,h,res,dtype=np.float32) for l,h in zip((-.36,-.03,-.34),(.36,1.80,.24))];G=np.stack(np.meshgrid(*ax,indexing='ij'),-1);vol=np.concatenate([f(g[None]) for g in G],0);v,t,_,_=marching_cubes(vol,0,spacing=(res,)*3);v=(v+np.array([a[0] for a in ax])).astype(np.float32)
        if len(t)>tri: v,t=fs.simplify(v,t.astype(np.int32),1-tri/len(t))
        v=v.astype(np.float32);e=.004;n=np.stack([f(v+V(*d)*e)-f(v-V(*d)*e) for d in np.eye(3)],-1);n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9;a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]]
        if ((np.cross(b-a,c-a)*n[t[:,0]]).sum(-1)>0).mean()>.5: t=t[:,::-1]
        V_.append(v);N_.append(n);U_.append(np.tile(np.array([[part,cid]],np.float32),(len(v),1)));I_.append(t.astype(np.int32)+base);base+=len(v)
    v,n,u,i=[np.concatenate(q) for q in(V_,N_,U_,I_)];out.append([len(bl),len(v),i.size]);bl+=v.astype('<f4').tobytes()+n.astype('<f4').tobytes()+u.astype('<f4').tobytes()+i.astype('<i4').tobytes();print('persona',k,len(i))
open(OUT+'people.bin','wb').write(bl);json.dump(out,open(OUT+'people.json','w'))
