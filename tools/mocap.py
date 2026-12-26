# Agrega captura de movimiento real (CMU, mocap.cs.cmu.edu) a data/anims.bin. Correr despues de anims.py
import sys; from bvh import *
OUT=H+'/../data/'
# nombre: (toma, inicio, fin, tipo, giro) tipo: loop p0-p1 | uno ; giro: sigue (quita rumbo) | queda ; y: piso | aire
C_={
 'run':('127_07',2,34,'loop'),'runL':('127_11',4,48,'loop'),'runR':('127_09',4,48,'loop'),'jog2':('143_04',30,180,'loop'),'strut':('91_12',110,420,'loop'),
 'start':('104_53',28,62,'uno'),'stop':('127_05',8,64,'uno'),'stop2':('143_02',8,42,'uno'),'turnrun':('127_15',10,40,'uno'),
 'leap':('127_21',10,44,'aire'),'hurdle':('127_25',7,38,'aire'),'hurdle2':('127_27',7,42,'aire'),'stepover':('127_35',9,40,'uno'),
 'duck':('127_29',6,44,'uno'),'diveroll':('127_23',6,64,'uno'),'diveroll2':('128_11',2,58,'uno'),'underroll':('128_09',14,43,'uno'),
 'hop':('143_06',30,56,'aire'),'hop180':('83_54',46,84,'aire','queda'),'drop':('82_02',300,425,'uno'),
 'backflip':('88_01',2,40,'uno','queda'),'sideflip':('90_08',38,72,'uno','queda'),'handspring':('90_11',0,26,'uno','queda'),'cork':('85_01',108,222,'uno','queda'),'kickup':('85_06',150,228,'uno','queda'),'cartwheel':('49_07',20,100,'uno','queda'),'flipair':('88_01',9,24,'aire','queda'),
 'break1':('90_28',62,250,'uno','queda'),'break2':('85_12',560,1060,'uno','queda'),'groove':('141_12',18,130,'loop0'),'mj':('131_01',30,248,'uno','queda'),
 'skpush':('134_08',0,38,'uno'),'skpush2':('134_12',40,92,'uno'),'skride':('134_03',12,78,'loop0'),'skR':('134_03',2,60,'loop0'),'skL':('134_15',10,60,'loop0'),'skpump':('134_05',40,81,'aire'),'skduck':('134_01',38,89,'uno'),'skstart':('134_10',24,80,'uno'),
}
A=json.load(open(OUT+'anims.json'));raw=np.fromfile(OUT+'anims.bin','<i2');A['clips']={k:v for k,v in A['clips'].items() if not v.get('mc')};E=max(v['o']+v['n']*A['stride'] for v in A['clips'].values());raw=raw[:E];S=A['stride'];nb=len(ORDER)
idle=raw[A['clips']['idle']['o']:][:nb*4].reshape(nb,4)/32767.
def loc(R,n):
    q=np.zeros((n,nb,4));G={}
    for k,b in enumerate(ORDER):
        p=PAR[k]
        if b in R: G[b]=R[b]; q[:,k]=(R[b] if p<0 else G[ORDER[p]].inv()*R[b]).as_quat()
        else: q[:,k]=idle[k];G[b]=G[ORDER[p]]*Ro.from_quat(np.repeat(idle[k][None],n,0))
        for z in range(1,n):
            if (q[z,k]*q[z-1,k]).sum()<0:q[z,k]*=-1
    return q
blob=[raw];off=len(raw);rep=[]
for name,c in C_.items():
    f,a,b,ty=c[:4];keep=len(c)>4;R,h,sc,ft=conv(f);T=len(h);b=min(b,T-1);n=T;P=fk(R,h);low=np.min([P[x][:,1] for x in('toeL','toeR')],0)-.04;lowf=np.min([P[x][:,1] for x in('footL','footR')],0)-.098;low=np.minimum(low,lowf);fl=np.percentile(low[a:b+1],8)
    if name in('drop',): fl=np.percentile(low[a+50:b],10)
    F=R['hips'].apply([0,0,1]);yaw=np.unwrap(np.arctan2(F[:,0],F[:,2]));v=np.gradient(h[:,[0,2]],axis=0)*30
    if keep: d=h[b,[0,2]]-h[a,[0,2]];hd=np.full(T,np.median(yaw[a:a+4]))
    elif ty in('loop','loop0','uno','aire') and name!='groove':
        vs=gf(v,5,axis=0);sp=np.linalg.norm(vs,axis=1);hd=np.unwrap(np.arctan2(vs[:,0],vs[:,1]));ok=sp>.5;hd=np.interp(np.arange(T),np.where(ok)[0],hd[ok]) if ok.any() else gf(yaw,8);hd=gf(hd,3)
        dif=np.median((yaw-hd)[a:b+1]);hd=hd+2*np.pi*round(dif/2/np.pi)
    else: hd=gf(yaw,12)
    U=Ro.from_euler('y',-hd[:,None]);G={k:U*r for k,r in R.items()}
    tr=gf(h[:,[0,2]],6,axis=0) if not keep else h[[a],:][:,[0,2]]+np.clip((np.arange(T)-a)/(b-a),0,1)[:,None]*(h[b]-h[a])[None,[0,2]]
    x=np.zeros((T,3));dd=h[:,[0,2]]-tr;cs,sn=np.cos(-hd),np.sin(-hd);x[:,0]=dd[:,0]*cs+dd[:,1]*sn;x[:,2]=-dd[:,0]*sn+dd[:,1]*cs;x[:,1]=h[:,1]-fl-.965
    if ty=='aire': air=np.maximum(0,gf(low-fl,1)-.02);x[:,1]-=air
    if name=='flipair': x[:,1]=.0
    else: # nada del cuerpo ni la mochila bajo el piso
        PP=fk(G,np.stack([x[:,0],x[:,1]+.965,x[:,2]],1)); mn=np.min([PP[o][:,1]-r for o,r in(('head',.02),('hairT',.02),('uchest',.10),('hips',.12),('handL',.03),('handR',.03),('shinL',.06),('shinR',.06),('pack',.12),('uarmL',.06),('uarmR',.06),('footL',.09),('footR',.09),('toeL',.03),('toeR',.03))],0); x[:,1]+=np.maximum(0,gf(np.maximum(0,-mn),1))
    q=loc(G,T);dist=float(np.linalg.norm(h[b,[0,2]]-h[a,[0,2]]));speed=float(np.median(np.linalg.norm(gf(v,3,axis=0)[a:b+1],axis=1)));lp=ty.startswith('loop')
    if ty=='loop':
        best=(1e9,);per=(18,28) if name.startswith('run') else (20,44) 
        vq=np.diff(q,axis=0,append=q[-1:])
        for s in range(a,b-per[0]):
            for e in range(s+per[0],min(s+per[1],b)+1):
                m=((q[s,:,:]-q[e])**2)[[i for i,o in enumerate(ORDER) if o in MAP]].sum()+4*((vq[s]-vq[e])**2).sum()
                if m<best[0]: best=(m,s,e)
        _,a,b=best;speed=float(np.linalg.norm(gf(v,3,axis=0)[a:b],axis=1).mean())
    qq=q[a:b+1].copy();xx=x[a:b+1].copy();N=len(qq)
    if lp: # cierra el ciclo sin salto
        w=np.linspace(0,1,N)[:,None]; w=w*w*(3-2*w) if ty=='loop' else np.clip((w-.55)/.45,0,1)**2*(3-2*np.clip((w-.55)/.45,0,1)); 
        if ty=='loop': 
            k=min(6,N//3); w=np.clip((np.arange(N)-(N-1-k))/k,0,1)[:,None]
        pre=q[np.clip(np.arange(a-N+1,a+1),0,T-1)] if ty=='loop' and a>=N-1 else np.repeat(qq[:1],N,0); prx=x[np.clip(np.arange(a-N+1,a+1),0,T-1)] if ty=='loop' and a>=N-1 else np.repeat(xx[:1],N,0)
        sg=np.sign((qq*pre).sum(-1,keepdims=True));qq=qq*(1-w[...,None])+pre*sg*w[...,None];xx=xx*(1-w)+prx*w;qq[-1]=qq[0]*np.sign((qq[0]*qq[-1]).sum(-1,keepdims=True));xx[-1]=xx[0]
    qq/=np.linalg.norm(qq,axis=-1,keepdims=True)
    # suaviza temblor de la captura
    qq=np.stack([gf(qq[:,k],.7,axis=0,mode='wrap' if lp and 0 else 'nearest') for k in range(nb)],1) if not lp else qq; qq/=np.linalg.norm(qq,axis=-1,keepdims=True)
    A['clips'][name]=dict(o=off,n=N,loop=lp,len=(N-1)/30,speed=round(speed,3),dist=round(dist,2),mc=1,dx=round(float((h[b]-h[a])@[np.cos(hd[a]),0,-np.sin(hd[a])]),2),dz=round(float((h[b]-h[a])@[np.sin(hd[a]),0,np.cos(hd[a])]),2));blob.append(np.concatenate([(qq*32767).round().astype('<i2').reshape(N,-1),(xx*8000).round().clip(-32767,32767).astype('<i2')],1).ravel());off+=blob[-1].size;rep.append(f'{name}:{a}-{b} v{speed:.1f}')
# fase del paso: instante (0-1) en que el pie izquierdo va mas adelante, para mezclar caminatas sin cruzar piernas
allb=np.concatenate(blob)
for nm in('walk','jog','sprint','run','runL','runR','jog2','strut'):
    if nm not in A['clips']: continue
    c=A['clips'][nm];D=allb[c['o']:c['o']+c['n']*S].reshape(c['n'],S);Q=D[:,:nb*4].reshape(-1,nb,4)/32767.;G={}
    for k,o in enumerate(ORDER): G[o]=Ro.from_quat(Q[:,k]) if PAR[k]<0 else G[ORDER[PAR[k]]]*Ro.from_quat(Q[:,k])
    z=(fk(G,np.zeros((c['n'],3)))['footL']-fk(G,np.zeros((c['n'],3)))['footR'])[:,2];c['ph']=round(float(np.argmax(z))/(c['n']-1),3);print(nm,c['ph'],c['speed'],round(c['len'],2),'zancada',round(z.max(),2))
np.concatenate(blob).astype('<i2').tofile(OUT+'anims.bin');json.dump(A,open(OUT+'anims.json','w'));print(' '.join(rep));print(len(A['clips']),'clips',off*2//1024,'KB')
