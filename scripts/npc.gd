class_name Npc extends Node3D
# Gente de Kurenai: mismo esqueleto y clips que Kai, pero animados por el motor (barato). Miran, reaccionan, hablan y pelean por el barrio.
static var LIB:AnimationLibrary; static var ALLN:=[]
const USE:=["idle","walk","strut","jog","jog2","run","talk","phone","arms","rail","sit","groove","mj","dance","break1","hit","getup","push","throw","interact","stop","turnrun","backflip","kickup","climb","pick","eat"]
const UPB:=["hips","spine","chest","uchest","neck","head","clavL","uarmL","farmL","handL","clavR","uarmR","farmR","handR","thighL","shinL","footL","toeL","thighR","shinR","footR","toeR"]
var who:=""; var sk:Skeleton3D; var ap:AnimationPlayer; var mat:ShaderMaterial; var mi:MeshInstance3D; var H:Dictionary; var body:AnimatableBody3D; var hip:Node3D; var look:Look; var bub:Label3D; var bubT:=0.0; var lodn:=0; var acc:=0.0; var fr:=0
var clip:=""; var yaw:=0.0; var spd:=0.0; var blinkT:=2.0; var ev:=[0.0,0.0,0.0,0.0,0.0,0.0]; var expr:="neutral"; var talkT:=0.0; var lockT:=0.0; var after:="idle"; var vis_:=true; var lt:=0.0; var ring:MeshInstance3D
class Look extends SkeletonModifier3D: # cabeza y pelo despues de la animacion
	var yaw:=0.0; var pit:=0.0; var ty:=0.0; var tp:=0.0; var ih:=5; var inn:=4; var hb:=[]; var s:=Vector3.ZERO; var v:=Vector3.ZERO; var acc:=Vector3.ZERO; var dt:=.016
	func _process_modification():
		var S=get_skeleton(); if not S: return
		var k=1.0-exp(-dt*6.0); yaw=lerpf(yaw,ty,k); pit=lerpf(pit,tp,k)
		if absf(yaw)+absf(pit)>.01: var q=Quaternion.from_euler(Vector3(pit*.5,yaw*.5,0)); S.set_bone_pose_rotation(inn,S.get_bone_pose_rotation(inn)*q); S.set_bone_pose_rotation(ih,S.get_bone_pose_rotation(ih)*q)
		v+=((acc-s)*110.0-v*10.0)*minf(dt,.03); s=(s+v*minf(dt,.03)).limit_length(.5); var i=0
		for b in hb: S.set_bone_pose_rotation(b,Quaternion.from_euler(s*(-.6 if i==0 else 1.0))); i+=1
static func lib()->AnimationLibrary: # clips compartidos -> animaciones nativas a 15 cuadros
	if LIB: return LIB
	KaiRig.shared(); LIB=AnimationLibrary.new(); var F:PackedFloat32Array=KaiRig.D.f; var A=KaiRig.D.a; var st=int(A.stride); var ord=KaiRig.D.c.order; var sc=32767.0/8000.0
	for c in USE:
		var k=A.clips[c]; var N=int(k.n); var o=int(k.o); var an=Animation.new(); an.length=k.len; an.loop_mode=Animation.LOOP_LINEAR if k.loop else Animation.LOOP_NONE; var hp=an.add_track(Animation.TYPE_POSITION_3D); an.track_set_path(hp,"H"); var mc=1.0 if k.has("mc") else .3; var step=2
		for i in range(0,N,step): var e=o+i*st+ord.size()*4; an.position_track_insert_key(hp,minf(i/30.0,k.len),Vector3(F[e]*mc,F[e+1],F[e+2]*mc*.6)*sc)
		for b in UPB:
			var j=ord.find(b); var t=an.add_track(Animation.TYPE_ROTATION_3D); an.track_set_path(t,"H/S:"+b)
			for i in range(0,N,step): var e=o+i*st+j*4; an.rotation_track_insert_key(t,minf(i/30.0,k.len),Quaternion(F[e],F[e+1],F[e+2],F[e+3]).normalized())
		LIB.add_animation(c,an)
	return LIB
func build(w:String,solid:=true):
	who=w; H=KaiRig.char_data(w); mat=KaiRig.anime_mat(H.t); var c=H.c; hip=Node3D.new(); hip.name="H"; add_child(hip); sk=Skeleton3D.new(); sk.name="S"; hip.add_child(sk); var P:=[]
	for i in c.order.size():
		var p=Vector3(c.pos[i][0],c.pos[i][1],c.pos[i][2]); P.append(p); sk.add_bone(c.order[i]); var pr=int(c.parent[i]); if pr>=0: sk.set_bone_parent(i,pr)
		sk.set_bone_rest(i,Transform3D(Basis(),p-(P[pr] if pr>=0 else Vector3.ZERO)))
	sk.reset_bone_poses(); var ax:=Vector3(c.ax[0],c.ax[1],c.ax[2])
	for s in ["L","R"]: # dedos relajados
		var sg=-1.0 if s=="L" else 1.0; var f=0
		for n in ["in","mi","ri","pi"]:
			for j in 3: sk.set_bone_pose_rotation(c.order.find(n+str(j+1)+s),Quaternion(Vector3(0,0,1),sg*KaiRig.GRIP.relax[f+1][j]))
			f+=1
	mi=MeshInstance3D.new(); mi.mesh=H.m[0]; mi.material_override=mat; sk.add_child(mi); mi.skeleton=NodePath(".."); mi.skin=sk.create_skin_from_rest_transforms(); mi.custom_aabb=AABB(Vector3(-1.2,-1,-1.2),Vector3(2.4,3.2,2.4))
	look=Look.new(); look.ih=c.order.find("head"); look.inn=c.order.find("neck"); for b in ["hairF","hairT","hairB"]: look.hb.append(c.order.find(b))
	sk.add_child(look); ap=AnimationPlayer.new(); add_child(ap); ap.root_node=NodePath(".."); ap.add_animation_library("",lib()); ap.playback_default_blend_time=.24; ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; blinkT=randf()*4
	if solid: body=AnimatableBody3D.new(); body.sync_to_physics=false; var cs=CollisionShape3D.new(); cs.shape=CapsuleShape3D.new(); cs.shape.radius=.24; cs.shape.height=1.6; cs.position.y=.81; body.add_child(cs); body.collision_layer=4; body.collision_mask=0; add_child(body); body.top_level=true
	bub=Label3D.new(); bub.font=load("res://tex/noto_black.otf"); bub.font_size=40; bub.pixel_size=.0042; bub.outline_size=16; bub.billboard=1; bub.modulate=Color("fff6e8"); bub.outline_modulate=Color(.06,.05,.14); bub.position.y=H.c.h+.24; bub.visible=false; bub.no_depth_test=false; bub.shaded=false; add_child(bub); ALLN.append(self)
func _exit_tree(): ALLN.erase(self)
func play(c:String,r:=1.0,bl:=-1.0): 
	if c==clip: ap.speed_scale=r; return
	clip=c; ap.play(c,bl); ap.speed_scale=r
func once(c:String,r:=1.0,then:="idle",hold:=-1.0): ap.stop(true); clip=""; play(c,r,.12); after=then; lockT=(float(KaiRig.D.a.clips[c].len)/r-.1) if hold<0 else hold
func say(s:String,d:=2.4): bub.text=s; bubT=d; bub.visible=true; talkT=minf(d,1.6)
func move_anim(v:float,style:=0): # clip y ritmo segun velocidad real
	spd=v; if lockT>0: return
	if v<.12: play(after)
	elif v<1.9: var c=["walk","strut"][style%2]; play(c,v/maxf(.3,float(KaiRig.D.a.clips[c].get("speed",1.2))))
	elif v<4.4: play("jog2",v/3.35)
	else: play("run",clampf(v/4.9,.8,1.35))
func look_at_pt(p,dt:float): # null = al frente
	look.ty=0; look.tp=0
	if p==null: return
	var d:Vector3=p-global_position-Vector3.UP*(H.c.h-.15); var a=angle_difference(yaw,atan2(d.x,d.z)); if absf(a)<1.75: look.ty=clampf(a,-1.15,1.15); look.tp=clampf(-atan2(d.y,Vector2(d.x,d.z).length()),-.5,.5)
func tick(dt:float,cam:Vector3,w): # nivel de detalle por distancia
	rotation.y=yaw; if body: body.global_position=global_position
	var d=global_position.distance_to(cam); lockT=maxf(0,lockT-dt); fr+=1; acc+=dt; bubT-=dt; talkT-=dt; if bubT<=0: bub.visible=false
	var v=d<62.0; if v!=vis_: vis_=v; hip.visible=v
	if not v: return
	var hq=d<11.0; var L=0 if d<14.0 else 1; if L!=lodn: lodn=L; mi.mesh=H.m[L]; mat.next_pass=mat.get_meta("o") if L==0 and mat.has_meta("o") else null
	var ev_=1 if d<16 else 2 if d<30 else 4
	if fr%ev_==0: look.dt=acc; ap.advance(acc); acc=0.0
	lt-=dt; if lt<=0: lt=.12 if d<16 else .5; w.char_light(mat,global_position,.12)
	if hq and L==0:
		blinkT-=dt; if blinkT<0: blinkT=randf_range(1.6,5)
		var T=KaiRig.EX.get(expr,KaiRig.EX.neutral); for i in 6: ev[i]=lerpf(ev[i],T[i],1-exp(-dt*10)); mi.set_blend_shape_value(i,ev[i])
		mi.set_blend_shape_value(0,maxf(ev[0],clampf(1-absf(blinkT-.07)/.07,0,1)*(1-ev[5]))); if talkT>0: mi.set_blend_shape_value(3,absf(sin(Time.get_ticks_msec()*.013))*.6)
