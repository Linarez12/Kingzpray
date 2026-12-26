class_name KaiRig extends Node3D
# Rig completo de Kai: 56 huesos (30 de dedos). Clips CC0 mezclables + capas de IK para manos, pies, agarres y resortes de pelo/mochila.
static var D:={}                       # datos compartidos
var n:=0; var order:Array; var par:PackedInt32Array; var last:PackedInt32Array; var pos:PackedVector3Array; var off:PackedVector3Array; var id:={}
var L:Array[Quaternion]=[]; var LB:Array[Quaternion]=[]; var GQ:Array[Quaternion]=[]; var GP:PackedVector3Array; var hip:=Vector3.ZERO; var hipB:=Vector3.ZERO
var sk:Skeleton3D; var body:MeshInstance3D; var mat:ShaderMaterial
var clip:="idle"; var ct:=0.0; var pclip:=""; var pt:=0.0; var fade:=1.0; var fdur:=.18; var rate:=1.0; var prate:=1.0
var spr:={}; var blink:=2.0; var expr:="neutral"; var AXL:=Vector3.ZERO; var PAL:=Vector3.ZERO
# gestos: cerrar ojos, enojo, alegria, boca abierta, sorpresa
const EX={neutral=[0,0,0,0,0,0],grin=[0,0,1.0,0,0,0],joy=[0,0,0,0,0,1.0],effort=[0,.75,0,.18,0,0],shock=[0,0,0,.2,.9,0],angry=[0,1.0,0,0,0,0]}; var ev:=[0.0,0.0,0.0,0.0,0.0,0.0]; var mouth:=0.0
# curvatura de dedos: pulgar, indice, medio, anular, menique -> 3 falanges
const GRIP={
	relax=[[.10,.15,.10],[.22,.28,.15],[.30,.35,.20],[.36,.40,.22],[.42,.45,.25]],
	fist=[[.55,.60,.55],[1.35,1.50,1.0],[1.40,1.55,1.0],[1.42,1.55,1.0],[1.45,1.55,1.0]],
	can=[[.30,.35,.25],[.52,.70,.30],[.78,.82,.52],[.82,.86,.54],[.90,.92,.56]],
	press=[[.32,.40,.30],[.60,1.00,.42],[.82,.86,.54],[.86,.90,.56],[.94,.96,.58]],
	bar=[[.50,.55,.45],[1.05,1.10,.65],[1.10,1.15,.70],[1.12,1.15,.70],[1.15,1.15,.70]],
	pen=[[.34,.62,.42],[.72,.62,.38],[.92,.86,.50],[1.10,1.10,.70],[1.18,1.15,.75]],
	pinch=[[.42,.60,.40],[.78,.72,.42],[.95,1.05,.60],[1.05,1.15,.70],[1.10,1.2,.7]],
	flat=[[-.10,.05,.05],[.02,.04,.03],[.0,.04,.03],[.02,.05,.03],[.04,.06,.04]],
	claw=[[.25,.35,.30],[.45,.80,.70],[.48,.85,.72],[.50,.85,.72],[.55,.88,.72]]}
static func bf(p): return FileAccess.get_file_as_bytes(p).to_float32_array()
static func bi(p): return FileAccess.get_file_as_bytes(p).to_int32_array()
static func v3(a:PackedFloat32Array)->PackedVector3Array: return a.to_byte_array().to_vector3_array()
static func mesh_from(pre:String)->ArrayMesh:
	var A=[]; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX]=v3(bf(pre+"v.bin")); A[Mesh.ARRAY_NORMAL]=v3(bf(pre+"n.bin"))
	A[Mesh.ARRAY_COLOR]=bf(pre+"c.bin").to_byte_array().to_color_array(); A[Mesh.ARRAY_TEX_UV]=bf(pre+"u.bin").to_byte_array().to_vector2_array()
	if FileAccess.file_exists(pre+"s.bin"): A[Mesh.ARRAY_TEX_UV2]=bf(pre+"s.bin").to_byte_array().to_vector2_array()
	if FileAccess.file_exists(pre+"b.bin"): A[Mesh.ARRAY_BONES]=bi(pre+"b.bin"); A[Mesh.ARRAY_WEIGHTS]=bf(pre+"w.bin")
	A[Mesh.ARRAY_INDEX]=bi(pre+"i.bin"); var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A); return m
static func shared():
	if D.is_empty():
		D.c=JSON.parse_string(FileAccess.get_file_as_string("res://data/char.json")); D.a=JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json")); D.ch={}
		var raw=FileAccess.get_file_as_bytes("res://data/anims.bin"); var f:=PackedFloat32Array(); f.resize(raw.size()/2); for i in f.size(): f[i]=raw.decode_s16(i*2)/32767.0
		D.f=f
static func char_data(who:String)->Dictionary: # malla, huesos y gestos de un personaje
	shared()
	if D.ch.has(who): return D.ch[who]
	var c=JSON.parse_string(FileAccess.get_file_as_string("res://data/ch_%s.json"%who)); var b=FileAccess.get_file_as_bytes("res://data/ch_%s.bin"%who); var M:=[]
	for e in c.lods:
		var nv=int(e.nv); var A=[]; A.resize(Mesh.ARRAY_MAX); A[0]=b.slice(e.v,e.v+nv*12).to_vector3_array(); A[1]=b.slice(e.n,e.n+nv*12).to_vector3_array(); A[Mesh.ARRAY_TEX_UV]=b.slice(e.u,e.u+nv*8).to_vector2_array(); A[Mesh.ARRAY_COLOR]=b.slice(e.c,e.c+nv*16).to_color_array()
		A[Mesh.ARRAY_BONES]=b.slice(e.b,e.b+nv*16).to_int32_array(); A[Mesh.ARRAY_WEIGHTS]=b.slice(e.w,e.w+nv*16).to_float32_array(); A[Mesh.ARRAY_INDEX]=b.slice(e.i,e.i+int(e.ni)*4).to_int32_array()
		var m=ArrayMesh.new(); var bs:=[]
		if M.is_empty() or who=="kai":
			m.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE; var k=0
			for q in c.morphs: m.add_blend_shape(q); var B=[]; B.resize(3); var o=int(e.m)+k*nv*12; B[0]=b.slice(o,o+nv*12).to_vector3_array(); var z=PackedVector3Array(); z.resize(nv); B[1]=z; bs.append(B); k+=1
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A,bs); M.append(m)
	D.ch[who]={c=c,m=M,t=load("res://tex/ch_%s.png"%who)}; return D.ch[who]
static func anime_mat(t:Texture2D,out:=true)->ShaderMaterial:
	var m=ShaderMaterial.new(); m.shader=load("res://shaders/anime.gdshader"); m.set_shader_parameter("tex",t)
	if out: var o=ShaderMaterial.new(); o.shader=load("res://shaders/outline.gdshader"); o.set_shader_parameter("tex",t); m.next_pass=o; m.set_meta("o",o)
	return m
func build(who:="kai",lod:=0):
	var H=char_data(who); mat=anime_mat(H.t); var c=H.c; order=c.order; n=order.size(); AXL=Vector3(c.ax[0],c.ax[1],c.ax[2]); PAL=Vector3(c.palm[0],c.palm[1],c.palm[2])
	sk=Skeleton3D.new(); add_child(sk)
	for i in n:
		var p=c.pos[i]; pos.append(Vector3(p[0],p[1],p[2])); par.append(int(c.parent[i])); id[order[i]]=i; sk.add_bone(order[i]); last.append(i)
		if par[i]>=0: sk.set_bone_parent(i,par[i])
		off.append(pos[i]-(pos[par[i]] if par[i]>=0 else Vector3.ZERO)); sk.set_bone_rest(i,Transform3D(Basis(),off[i])); L.append(Quaternion()); LB.append(Quaternion()); GQ.append(Quaternion()); GP.append(pos[i])
	sk.reset_bone_poses()
	for i in range(n-1,0,-1): last[par[i]]=maxi(last[par[i]],last[i])
	body=MeshInstance3D.new(); body.mesh=H.m[mini(lod,H.m.size()-1)]; body.material_override=mat; sk.add_child(body); body.skeleton=NodePath(".."); body.skin=sk.create_skin_from_rest_transforms(); body.custom_aabb=AABB(Vector3(-1.5,-1,-1.5),Vector3(3,3.6,3))
	for b in ["hairF","hairT","hairB","pack"]: spr[b]=[Vector3.ZERO,Vector3.ZERO]
func set_mask(on:bool): mat.set_shader_parameter("bandana",Color(.80,.12,.20,1.0) if on else Color(0,0,0,0))
func has_clip(c): return D.a.clips.has(c)
func clip_len(c)->float: return D.a.clips[c].len
var pend:=false; var fromfin:=false; var OFF:Array[Quaternion]=[]; var LP:Array[Quaternion]=[]; var LF:Array[Quaternion]=[]; var hoff:=Vector3.ZERO; var hP:=Vector3.ZERO; var hF:=Vector3.ZERO
# transicion por inercia: la pose real del ultimo cuadro se disuelve en el clip nuevo, venga de donde venga
func play(c:String,f:=.18,r:=1.0,restart:=false,fin:=false):
	if c==clip and not restart: rate=r; return
	var a=D.a.clips[clip]; var b=D.a.clips[c]; var t0=0.0
	if a.loop and b.loop and a.has("ph") and b.has("ph"): t0=fposmod(ct/a.len-a.ph+b.ph,1.0)*b.len
	clip=c; ct=t0; fade=0.0; fdur=maxf(f,.001); rate=r; pend=true; fromfin=fin
func done()->bool: return not D.a.clips[clip].loop and ct>=D.a.clips[clip].len-.02
func _sample(c:String,t:float,out:Array[Quaternion])->Vector3:
	var k=D.a.clips[c]; var N=int(k.n); var st=int(D.a.stride); var o=int(k.o); var F:PackedFloat32Array=D.f
	var x:float=t*30.0
	if k.loop: x=fposmod(x,N-1)
	else: x=clampf(x,0,N-1.001)
	var i=int(x); var u=x-i; var a=o+i*st; var b=o+mini(i+1,N-1)*st
	for j in n:
		var j4=j*4
		var qx=F[a+j4]; var qy=F[a+j4+1]; var qz=F[a+j4+2]; var qw=F[a+j4+3]
		var rx=F[b+j4]; var ry=F[b+j4+1]; var rz=F[b+j4+2]; var rw=F[b+j4+3]
		if qx*rx+qy*ry+qz*rz+qw*rw<0.0: rx=-rx; ry=-ry; rz=-rz; rw=-rw
		out[j]=Quaternion(qx+(rx-qx)*u,qy+(ry-qy)*u,qz+(rz-qz)*u,qw+(rw-qw)*u).normalized()
	var e=n*4; var s=32767.0/8000.0
	return Vector3(lerpf(F[a+e],F[b+e],u),lerpf(F[a+e+1],F[b+e+1],u),lerpf(F[a+e+2],F[b+e+2],u))*s
func advance(dt:float,root_xz:=false): # muestrea y mezcla
	ct+=dt*rate; hip=_sample(clip,ct,L)
	if not root_xz and not D.a.clips[clip].has("mc"): hip.x*=.35; hip.z*=.15
	if LP.size()<n: for j in n: LP.append(L[j]); LF.append(L[j]); OFF.append(Quaternion())
	if pend:
		pend=false; var S0=LF if fromfin else LP; for j in n: OFF[j]=(L[j].inverse()*S0[j]).normalized()
		hoff=(hF if fromfin else hP)-hip
	if fade<1.0:
		fade=minf(1.0,fade+dt/fdur); var w=1.0-fade*fade*fade*(fade*(fade*6.0-15.0)+10.0)
		for j in n: L[j]=(L[j]*Quaternion().slerp(OFF[j] if OFF[j].w>=0 else -OFF[j],w)).normalized()
		hip+=hoff*w
	for j in n: LP[j]=L[j]
	hP=hip
func fk(from:=0,to:=-1):
	if to<0: to=n-1
	for i in range(from,to+1):
		var p=par[i]
		if p<0: GQ[i]=L[i]; GP[i]=pos[i]+hip
		else: GQ[i]=GQ[p]*L[i]; GP[i]=GP[p]+GQ[p]*off[i]
func add_rot(b:String,e:Vector3,w:=1.0): # rotacion extra local (euler) antes de fk
	var i=id[b]; L[i]=L[i]*Quaternion.from_euler(e*w)
func reset_pose(): for i in n: L[i]=Quaternion()
static func frame(d:Vector3,pole:Vector3)->Basis:
	d=d.normalized(); var h=d.cross(pole)
	if h.length()<1e-4: h=d.cross(Vector3(.01,.02,1))
	h=h.normalized(); return Basis(h,d,h.cross(d))
func set_g(i:int,q:Quaternion): GQ[i]=q; L[i]=(GQ[par[i]].inverse()*q if par[i]>=0 else q).normalized()
# IK de dos huesos en espacio del personaje
func ik(a:String,T:Vector3,pole:Vector3,w:float,endq=null):
	if w<=0.001: return
	var s=a.right(1); var arm=a.begins_with("uarm"); var ia=id[a]; var ib=id[("farm" if arm else "shin")+s]; var ic=id[("hand" if arm else "foot")+s]
	var A=GP[ia]; var E0=GP[ic]; var q0a=GQ[ia]; var q0b=GQ[ib]; var q0c=GQ[ic]; T=E0.lerp(T,w)
	var l1=off[ib].length(); var l2=off[ic].length(); var d=T-A; var len=clampf(d.length(),.10,(l1+l2)*.998); d=d.normalized()
	var pr=pole-d*pole.dot(d); pr=pr.normalized() if pr.length()>1e-3 else Vector3.UP.cross(d).normalized()
	var ca=clampf((l1*l1+len*len-l2*l2)/(2*l1*len),-1,1); var M=A+d*l1*ca+pr*l1*sqrt(maxf(0,1-ca*ca)); var E=A+d*len
	var bp=Vector3(0,0,-1) if arm else Vector3(0,0,1)
	var qa=Quaternion((frame(M-A,pr)*frame(off[ib],bp).inverse()).orthonormalized()); var qb=Quaternion((frame(E-M,pr)*frame(off[ic],bp).inverse()).orthonormalized())
	set_g(ia,q0a.slerp(qa,w)); fk(ia+1,last[ia]); set_g(ib,q0b.slerp(qb,w)); fk(ib+1,last[ib])
	if endq!=null: set_g(ic,q0c.slerp(endq,w)); fk(ic+1,last[ic])
	elif not arm: set_g(ic,q0c); fk(ic+1,last[ic])
func hand_q(s:String,ax:Vector3,z:Vector3)->Quaternion: # ax: hacia donde apuntan los dedos; z: lado del indice
	var a=AXL if s=="L" else Vector3(-AXL.x,AXL.y,0); ax=ax.normalized(); z=(z-ax*z.dot(ax)).normalized()
	return Quaternion((Basis(ax,z,ax.cross(z))*Basis(a,Vector3(0,0,1),a.cross(Vector3(0,0,1))).inverse()).orthonormalized())
func palm(s:String)->Vector3: return PAL if s=="L" else Vector3(-PAL.x,PAL.y,0)
func ax(s:String)->Vector3: return AXL if s=="L" else Vector3(-AXL.x,AXL.y,0)
func grip(s:String,a:String,w:=1.0,b:="",m:=0.0): # mezcla de agarres: a -> b
	if w<=.001: return
	var sg=-1.0 if s=="L" else 1.0; var A=GRIP[a]; var B=GRIP[b] if b!="" else A; var k=0
	for f in ["th","in","mi","ri","pi"]:
		for j in 3:
			var ang=lerpf(A[k][j],B[k][j],m); var q:Quaternion
			if f=="th": var td=(off[id["th2"+s]]).normalized(); q=Quaternion(td.cross((palm(s)-Vector3(0,0,.55)).normalized()).normalized(),ang)
			else: q=Quaternion(Vector3(0,0,1),sg*ang)
			var i=id[f+str(j+1)+s]; L[i]=L[i].slerp(q,w)
		k+=1
	if a=="can": # indice por encima de la valvula: sube, cruza y aprieta hacia abajo
		var lf=ax(s).cross(Vector3(0,0,1)).normalized(); var Z=Vector3(0,0,1); var up=[.66,-.58-.16*m,-.55-.22*m]; var sd=[.80,.62,.15]
		for j in 3: var i=id["in"+str(j+1)+s]; L[i]=L[i].slerp(Quaternion(lf,up[j])*Quaternion(Z,sg*sd[j]),w)
	fk(id["hand"+s]+1,last[id["hand"+s]])
func bone_t(b:String)->Transform3D: var i=id[b]; return Transform3D(Basis(GQ[i]),GP[i]) # espacio personaje
func bone_w(b:String)->Transform3D: return global_transform*bone_t(b)
func springs(dt:float,vel:Vector3): # vel local
	for b in spr:
		var s=spr[b]; var tg=Vector3(clampf(vel.y*.030+vel.z*-.028,-.45,.45),0,clampf(vel.x*.03,-.3,.3)); if b=="pack": tg*=.35
		var k=120.0 if b!="pack" else 180.0; s[1]+=((tg-s[0])*k-s[1]*(11.0 if b!="pack" else 15.0))*minf(dt,.033); s[0]+=s[1]*minf(dt,.033); s[0]=s[0].limit_length(.55)
		var i=id[b]; L[i]=Quaternion.from_euler(s[0]*(-.6 if b=="hairF" else 1.0))
func commit(dt:float):
	if LF.size()==n: for i in n: LF[i]=L[i]
	hF=hip
	for i in n: sk.set_bone_pose_rotation(i,L[i])
	sk.set_bone_pose_position(0,pos[0]+hip)
	blink-=dt; if blink<0: blink=randf_range(1.6,5.0)
	var T=EX.get(expr,EX.neutral); var k=1.0-exp(-dt*14.0)
	for i in 6: ev[i]=lerpf(ev[i],T[i],k)
	if body.mesh.get_blend_shape_count()>5:
		var cl=clampf(1.0-absf(blink-.07)/.07,0,1)*(1.0-ev[5]); body.set_blend_shape_value(0,maxf(ev[0],cl)); for i in range(1,6): body.set_blend_shape_value(i,ev[i]+(mouth if i==3 else 0.0))
