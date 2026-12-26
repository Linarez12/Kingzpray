class_name Player extends CharacterBody3D
# Control de Kai: pie / parkour / skate / bici / pintar. Todo contacto se calcula contra las colisiones reales.
signal trick(name:String,pts:int)
signal fx(kind:String,pos:Vector3,power:float)
enum {GROUND,AIR,SLIDE,MOVE,HANG,WALLRUN,LADDER,PAINT,SIT,SKETCH,TRICK}
const R:=.30; const H:=1.72; const G:=19.0; const WALK:=1.55; const JOG:=4.3; const RUN:=7.4; const JUMP:=6.7
const COYOTE:=.12; const BUFFER:=.14
var w:World; var rig:KaiRig; var vis:Node3D; var cap:CapsuleShape3D; var capn:CollisionShape3D; var sF:CollisionShape3D; var sB:CollisionShape3D; var sM:CollisionShape3D
var st:int=AIR; var veh:=0 # 0 pie 1 skate 2 bici
var inp:={move=Vector2.ZERO,jump=false,jumph=false,act=false,crouch=false,crouchh=false,trick=false,trickh=false,walk=false,brake=false}
var camyaw:=0.0; var yaw:=0.0; var spd:=0.0; var coy:=0.0; var buf:=0.0; var airt:=0.0; var fallv:=0.0; var runt:=0.0; var tst:=0.0; var lean:=0.0; var flow:=0.0; var bumpT:=0.0
var mv:={}; var hang:={}; var wr:={}; var lad:={}; var seat=[]; var lastwall:=-9.0; var wallN:=Vector3.ZERO; var clock:=0.0; var stepoff:=0.0
var fn:=Vector3.UP; var ax:=0.0; var ay:=0.0
# skate / bici
var board:Node3D; var bwheels:=[]; var bikeN:Node3D; var bparts:={}; var skid:=0.0; var brk:=0.0; var startT:=0.0; var om:=0.0; var acl:=0.0; var idleT:=0.0; var idlek:=0; var tk:={}; var vsty:=0; var lastst:=-1; var landc:=0.0
var grind:={}; var push:=0.0; var flip:=0.0; var flipk:=0; var steer:=0.0; var crank:=0.0; var wheelrot:=0.0; var mount:=1.0; var ollie:=0.0; var hopk:=0.0
# pintar (lo llena paint.gd)
var pt:={on=false,target=Vector3.ZERO,n=Vector3.FORWARD,press=0.0,shake=0.0,tool="can",capk=0.0}
var hand_items:={}; var space:PhysicsDirectSpaceState3D; var q:PhysicsRayQueryParameters3D; var footlast:=[0.0,0.0]; var penfix:=0; var vspd:=0.0; var shv:=Vector3.ZERO
func setup(world:World,sp:Vector3):
	w=world; collision_layer=2; collision_mask=5; floor_max_angle=deg_to_rad(50); floor_snap_length=.32; safe_margin=.02; max_slides=6; position=sp
	cap=CapsuleShape3D.new(); cap.radius=R; cap.height=H; capn=CollisionShape3D.new(); capn.shape=cap; capn.position.y=H/2; add_child(capn)
	sF=CollisionShape3D.new(); sF.shape=SphereShape3D.new(); sB=CollisionShape3D.new(); sB.shape=SphereShape3D.new(); add_child(sF); add_child(sB); sF.disabled=true; sB.disabled=true; sM=CollisionShape3D.new(); sM.shape=SphereShape3D.new(); sM.shape.radius=.24; sM.position=Vector3(0,.42,.05); add_child(sM); sM.disabled=true
	vis=Node3D.new(); add_child(vis); rig=KaiRig.new(); vis.add_child(rig); rig.build("kai",0 if w.hq>0 else 1); w.chars.append(rig.mat)
	board=Node3D.new(); add_child(board); board.add_child(w.prop("deck"))
	for z in [-.235,.235]: for x in [-.082,.082]: var a=w.prop("swheel"); a.position=Vector3(x,.031,z); board.add_child(a); bwheels.append(a)
	bikeN=Node3D.new(); add_child(bikeN); bparts.frame=w.prop("bframe"); bikeN.add_child(bparts.frame); bparts.fork=w.prop("bfork"); bparts.fork.position=w.piv("bfork"); bikeN.add_child(bparts.fork)
	bparts.wf=w.prop("bwheel"); bparts.wf.position=Vector3(0,.33,.60)-w.piv("bfork"); bparts.fork.add_child(bparts.wf); bparts.wr=w.prop("bwheel2"); bparts.wr.position=Vector3(0,.33,-.45); bikeN.add_child(bparts.wr)
	bparts.crank=w.prop("crank"); bparts.crank.position=Vector3(0,.29,-.03); bikeN.add_child(bparts.crank); bparts.pr=w.prop("pedal"); bparts.pl=w.prop("pedal"); bikeN.add_child(bparts.pr); bikeN.add_child(bparts.pl)
	bikeN.visible=false; q=PhysicsRayQueryParameters3D.new(); q.collision_mask=1; q.hit_from_inside=false
func ray(a:Vector3,b:Vector3,m:=1)->Dictionary: q.from=a; q.to=b; q.collision_mask=m; q.exclude=[get_rid()]; return space.intersect_ray(q)
var _sq:PhysicsShapeQueryParameters3D
func free_at(p:Vector3,r:=R-.02,h:=H-.06)->bool: # cabe parado en p?
	if not _sq: _sq=PhysicsShapeQueryParameters3D.new(); _sq.shape=CapsuleShape3D.new(); _sq.collision_mask=1
	_sq.shape.radius=r; _sq.shape.height=h; _sq.transform=Transform3D(Basis(),p+Vector3.UP*(h/2+.05)); return space.intersect_shape(_sq,1).is_empty()
func set_state(s:int): st=s; tst=0.0
func fwd()->Vector3: return Vector3(sin(yaw),0,cos(yaw))
func wish()->Vector3: var m:Vector2=inp.move; var v=Vector3(m.x,0,m.y).rotated(Vector3.UP,camyaw); return v
func add_flow(v): flow=clampf(flow+v,0,1)
# ------------------------------------------------- vehiculos
func set_vehicle(v:int):
	if st in [MOVE,HANG,LADDER,SIT,SKETCH,PAINT,WALLRUN]: return
	if v==2 and veh!=2 and not free_at(global_position+Vector3.UP*.02,.32,.8): return
	if v==veh: v=0
	if v==2:
		var ty=_bike_yaw()
		if ty>90.0: trick.emit("SIN ESPACIO",0); return
		yaw=ty
	grind={}; veh=v; mount=0.0; flip=0; board.visible=true; bikeN.visible=v==2; sF.disabled=v==0; sB.disabled=v==0; sM.disabled=v!=2
	if v==1: sF.shape.radius=.13; sB.shape.radius=.13; sF.position=Vector3(0,.17,.30); sB.position=Vector3(0,.17,-.30); floor_max_angle=deg_to_rad(80); floor_snap_length=.35
	elif v==2: sF.shape.radius=.30; sB.shape.radius=.30; sF.position=Vector3(0,.36,.60); sB.position=Vector3(0,.36,-.45); floor_max_angle=deg_to_rad(62); floor_snap_length=.35
	else: floor_max_angle=deg_to_rad(50); floor_snap_length=.32
	pre=0; mant=0; man=0; psl=0; th=0; thv=0; whT=0; stT=0; bar=0; whip=0; tab=0; drift=0; sus=0; susv=0; stance=0; stgt=0; lean=0; steer=0; ax=0; loose={} if v==1 else loose
	_orient(); spd=Vector2(velocity.x,velocity.z).length(); fx.emit("mount",global_position,v)
func _orient(): rotation=Vector3(0,yaw if veh>0 else 0.0,0); vis.rotation=Vector3(0,0.0 if veh>0 else yaw,0)
func _turn_ok(ny:float)->bool:
	if veh==0: return true
	if not _sq: free_at(global_position)
	var s=SphereShape3D.new(); s.radius=sF.shape.radius-.015; var qq=PhysicsShapeQueryParameters3D.new(); qq.shape=s; qq.collision_mask=1
	for n in ([sF,sB,sM] if veh==2 else [sF,sB]): s.radius=n.shape.radius-.015; qq.transform=Transform3D(Basis(),global_position+n.position.rotated(Vector3.UP,ny)+Vector3.UP*.03); if not space.intersect_shape(qq,1).is_empty(): return false
	return true
func _bike_yaw()->float: # orientacion con espacio real para toda la bici; 99 = no cabe
	var s=SphereShape3D.new(); var qq=PhysicsShapeQueryParameters3D.new(); qq.shape=s; qq.collision_mask=1; free_at(global_position)
	for i in 25:
		var a=yaw+(i/2+i%2)*(.26 if i%2 else -.26); var ok=true
		for c in [[Vector3(0,.40,.60),.29],[Vector3(0,.40,-.45),.29],[Vector3(0,.46,.05),.24],[Vector3(0,.95,.35),.26],[Vector3(0,1.2,0),.26]]:
			s.radius=c[1]; qq.transform=Transform3D(Basis(),global_position+(c[0] as Vector3).rotated(Vector3.UP,a)+Vector3.UP*.02)
			if not space.intersect_shape(qq,1).is_empty(): ok=false; break
		if ok: return a
	return 99.0
var safe:=Vector3(0,.3,-10); var badT:=0.0; var rescues:=0; var _pq:PhysicsPointQueryParameters3D
func _guard(dt): # red de seguridad: si el cuerpo queda dentro de algo, vuelve al ultimo punto bueno
	if st in [SIT,MOVE]: badT=0; return
	if not _pq: _pq=PhysicsPointQueryParameters3D.new(); _pq.collision_mask=1
	var bad=global_position.y<-.12
	for h in [.35,.95,1.45]: _pq.position=global_position+Vector3.UP*h; bad=bad or not space.intersect_point(_pq,1).is_empty()
	badT=badT+dt if bad else 0.0
	if not bad and st==GROUND and is_on_floor() and Engine.get_physics_frames()%12==0 and free_at(global_position,R-.03): safe=global_position
	if badT>.08 or global_position.y<-.5: rescues+=1; badT=0; if veh==2: veh=0; set_vehicle(0)
	if rescues>resc_: resc_=rescues; global_position=safe+Vector3.UP*.03; velocity=Vector3.ZERO; grind={}; set_state(GROUND); reset_physics_interpolation()
var resc_:=0
# ------------------------------------------------- sonda de obstaculos: devuelve borde trepable real
func probe(d:Vector3,reach:float,maxh:float)->Dictionary:
	d.y=0; d=d.normalized(); var p=global_position; var best={}
	for y in [.30,.62,.95,1.30,1.62,2.0,2.4]:
		if y>maxh: break
		var h=ray(p+Vector3.UP*y,p+Vector3.UP*y+d*(reach+R))
		if h and absf(h.normal.y)<.35 and (best.is_empty() or h.position.distance_squared_to(p+Vector3.UP*y)<best.d2-.01): best={pos=h.position,n=Vector3(h.normal.x,0,h.normal.z).normalized(),d2=h.position.distance_squared_to(p+Vector3.UP*y)}
	if best.is_empty(): return best
	var n:Vector3=best.n
	if d.dot(-n)<.45: return {}
	var inn=best.pos-n*.10; var top=p.y+maxh+.35; var tr=ray(Vector3(inn.x,top,inn.z),Vector3(inn.x,p.y+.2,inn.z))
	if not tr or tr.normal.y<.80: return {n=n,wall=best.pos,h=99.0}
	var hh=tr.position.y-p.y; if hh>maxh: return {n=n,wall=best.pos,h=99.0}
	# borde: altura exacta + cara de la pared a esa altura
	var f=ray(Vector3(best.pos.x,tr.position.y-.05,best.pos.z)+n*.5,Vector3(best.pos.x,tr.position.y-.05,best.pos.z)-n*.3); var edge=f.position if f and f.normal.dot(n)>.7 else best.pos; edge.y=tr.position.y
	if ray(edge+n*.10+Vector3.UP*.25,edge-n*.35+Vector3.UP*.25): return {n=n,wall=best.pos,h=99.0} # algo tapa el borde
	var o={n=n,wall=best.pos,h=hh,edge=edge,top=tr.position.y}
	var sp=edge-n*(R+.10); sp.y=o.top+.02; o.stand=free_at(sp); o.sp=sp
	# grosor: hay caida al otro lado?
	for t in [.25,.45,.7,1.0,1.3]:
		var b=edge-n*t; var g=ray(b+Vector3.UP*.15,b-Vector3.UP*(hh+.6)); 
		if not g or g.position.y<o.top-.30: 
			var L=edge-n*(t+R+.18); var gg=ray(L+Vector3.UP*.2,L-Vector3.UP*3.0)
			if gg: L.y=gg.position.y+.02; o.over=free_at(L); o.land=L; o.thick=t
			elif free_at(L-Vector3.UP*.2): L.y=o.top-.4; o.over=true; o.land=L; o.thick=t
			break
	return o
func lad_near()->Dictionary:
	for l in w.data.ladders:
		var b=Vector3(l[0],l[1],l[2]); var n=Vector3(l[3],l[4],l[5]); var r=global_position-b; var y=r.y; var s=r.dot(n); var t=absf(r.dot(Vector3.UP.cross(n)))
		if t<.55 and s>0 and s<.95 and y>-.4 and y<l[6]-.3: return {b=b,n=n,h=float(l[6])}
	return {}
func start_move(kind:String,o:Dictionary):
	var a=global_position; mv={k=kind,a=a,o=o,v=spd,air=st in [HANG,LADDER,AIR,WALLRUN],side=1.0 if randf()<.5 else -1.0}
	match kind:
		"vault": mv.e=o.land; mv.dur=clampf(Vector2(o.land.x-a.x,o.land.z-a.z).length()/clampf(spd,4.2,7.6),.32,.62)
		"mount": mv.e=o.sp; mv.dur=.46
		"climb": mv.e=o.sp; mv.dur=.62+.16*clampf(o.h-1.2,0,1.8) if o.h>0 else .55
	if kind=="vault": vsty+=1; mv.sty=3 if o.h<.62 else [0,1,2][vsty%3]
	if kind=="mount" and o.h<.80 and spd>3.6: mv.step=true; mv.dur=.34
	yaw=atan2(-o.n.x,-o.n.z) if kind!="vault" else yaw; set_state(MOVE); add_flow(.18); trick.emit([["LAZY VAULT","KONG","SPEED VAULT","HURDLE"][mv.get("sty",0)],"","",""][0] if kind=="vault" else {mount="SUBIDA",climb="ESCALADA"}[kind],{vault=60,mount=40,climb=80}[kind]); fx.emit("grab",o.edge,.5)
static func ss(a,b,x): return smoothstep(a,b,x)
func _mv_pos(k:float)->Vector3:
	var o=mv.o; var a:Vector3=mv.a; var e:Vector3=mv.e; var n:Vector3=o.n
	if mv.k=="vault":
		var p=a.lerp(e,k); var ap=maxf(o.top-.42,maxf(a.y,e.y)+.18); var kk=clampf((a-o.edge).dot(n)/maxf((a-e).dot(n),.1)+.06,.25,.75); p.y=lerpf(a.y,ap,sin(minf(k/kk,1.0)*PI/2)) if k<kk else lerpf(ap,e.y,1.0-cos((k-kk)/(1-kk)*PI/2)); return p
	var face=o.edge+n*(R+.06); var lowy=o.top-(1.95 if o.h>1.75 else maxf(o.h*.75,.9))
	var A=Vector3(face.x,maxf(a.y,lowy),face.z); var B=Vector3(face.x,o.top-.72,face.z)
	if mv.k=="mount" or A.y>B.y: A=Vector3(face.x,maxf(a.y,o.top-.95),face.z); B=Vector3(face.x,maxf(A.y,o.top-.62),face.z)
	if k<.26: return a.lerp(A,ss(0,1,k/.26))
	if k<.62: return A.lerp(B,ss(0,1,(k-.26)/.36))
	var u=(k-.62)/.38; var p=B.lerp(e,ss(.18,1.0,u)); p.y=lerpf(B.y,e.y,ss(0,.62,u)); return p
# ------------------------------------------------- bucle
func _physics_process(dt):
	if not w: return
	space=get_world_3d().direct_space_state; clock+=dt; tst+=dt; mount=minf(1,mount+dt*3.2); bumpT=maxf(0,bumpT-dt)
	invT=maxf(0,invT-dt); hp=minf(3.0,hp+dt*(.10 if invT<=0 else 0.0)); buf=BUFFER if inp.jump else maxf(0,buf-dt); flow=maxf(0,flow-dt*.05)
	match st:
		GROUND,AIR,SLIDE:
			if veh==1: _skate(dt)
			elif veh==2: _bike(dt)
			else: _foot(dt)
		MOVE: _scripted(dt)
		HANG: _hang(dt)
		WALLRUN: _wallrun(dt)
		LADDER: _ladder(dt)
		PAINT: _paintmove(dt)
		TRICK: _trickmove(dt)
		SIT,SKETCH: velocity=Vector3.ZERO; if (inp.move.length()>.5 or inp.jump) and st==SIT and tst>.5: _unsit()
	_guard(dt)
	stepoff=lerpf(stepoff,0.0,1-exp(-16*dt)); _animate(dt); _loose(dt)
	for k in ["jump","act","crouch","trick"]: inp[k]=false
func _step_up(dt:float,hv:Vector3)->void: # escalones y aceras
	if hv.length()<.3: return
	var m=hv*dt; if m.length()<.02: m=m.normalized()*.02
	if not test_move(global_transform,m): return
	var up=.40; var t=global_transform; if test_move(t,Vector3.UP*up): return
	t.origin.y+=up; var fw=m.normalized()*maxf(m.length(),.12); if test_move(t,fw): return
	t.origin+=fw; var c=KinematicCollision3D.new()
	if test_move(t,Vector3.DOWN*(up+.02),c) and c.get_normal().y>.7: var ny=t.origin.y-c.get_travel().length() if false else t.origin.y+c.get_travel().y; var dy=ny-global_position.y; if dy>.02 and dy<=up: global_position.y=ny+.004; stepoff-=dy
func _foot(dt):
	var ws=wish(); var m=minf(ws.length(),1.0); var d=ws.normalized() if m>.08 else Vector3.ZERO; var on=is_on_floor()
	if st!=SLIDE: cap.height=H; capn.position.y=H/2
	if on: coy=COYOTE; airt=0.0; fn=get_floor_normal()
	else: coy-=dt; airt+=dt; fallv=minf(fallv,velocity.y)
	if on and st==AIR: _land()
	elif not on and st==GROUND and coy<=0: set_state(AIR); fallv=0.0; if rig.clip not in ["jump"]: rig.play("air",.22)
	# velocidad objetivo: caminar / trotar / correr
	runt=runt+dt if m>.92 and on else (runt if not on else maxf(0,runt-dt*2))
	var tgt=0.0; if m>.08: tgt=WALK if (inp.walk or m<.5) else lerpf(JOG,RUN,ss(.15,1.3,runt))*(1.0+.08*flow)
	if st==SLIDE:
		var hv=Vector3(velocity.x,0,velocity.z); hv=hv.move_toward(Vector3.ZERO,dt*4.2); velocity.x=hv.x; velocity.z=hv.z; velocity.y-=G*dt; spd=hv.length()
		cap.height=.86; capn.position.y=.43
		if (spd<2.2 or tst>.95 or buf>0) and free_at(global_position): set_state(GROUND); rig.play("jog2",.22,1.0,false,true); cap.height=H; capn.position.y=H/2; if buf>0: _jump()
		_go(dt); return
	var hv=Vector3(velocity.x,0,velocity.z); var s0=hv.length(); skid=maxf(0,skid-dt); idleT=idleT+dt if m<.08 and on and s0<.3 else 0.0
	if on and skid<=0 and m>.5 and s0>5.0 and hv.normalized().dot(d)<-.35: skid=.34; rig.play("stop",.09,1.7,true); rig.ct=.12; fx.emit("slide",global_position,.4) # media vuelta con derrape
	if skid>0 and on:
		hv=hv.move_toward(Vector3.ZERO,24.0*dt)
		if hv.length()<1.2: skid=0; yaw=atan2(d.x,d.z) if d!=Vector3.ZERO else yaw; burst()
	elif d!=Vector3.ZERO:
		var ty=atan2(d.x,d.z); var df=angle_difference(yaw,ty)
		if on:
			var turn=lerpf(13.0,5.2,clampf(s0/RUN,0,1)); var ny=yaw+clampf(df*turn,-9.0,9.0)*dt; om=lerpf(om,angle_difference(yaw,ny)/maxf(dt,.001),1-exp(-10*dt)); yaw=ny
			var ac=(11.5 if s0<JOG else 5.5) if tgt>s0 else 11.0; if s0<.5 and tgt>2.0 and startT<=0: burst()
			var sp=move_toward(s0,tgt*(1.0-.38*clampf(absf(df)/1.6,0,1)),ac*dt); var fw=fwd(); hv=(hv/s0).lerp(fw,1-exp(-(16.0 if s0<2.5 else 10.0)*dt)).normalized()*sp if s0>.4 else fw*maxf(sp,.5)
		else: yaw=lerp_angle(yaw,ty,1-exp(-3.2*dt)); om=lerpf(om,0,1-exp(-4*dt)); hv=hv.move_toward(d*maxf(tgt,s0),8.5*dt)
	else:
		om=lerpf(om,0,1-exp(-9*dt))
		if on and s0>5.2 and brk<=0: brk=.55; rig.play("stop",.12,1.55,true); rig.ct=.10; fx.emit("slide",global_position,.25)
		hv=hv.move_toward(Vector3.ZERO,(12.5 if brk>0 else 17.0 if on else 1.5)*dt)
	if m>.2: brk=0.0
	brk=maxf(0,brk-dt); startT=maxf(0,startT-dt); lean=lerpf(lean,clampf(om*s0*.021,-.36,.36) if on else 0.0,1-exp(-9*dt)); acl=lerpf(acl,clampf((hv.length()-s0)/maxf(dt,.001)*.013,-.20,.22) if on else 0.0,1-exp(-7*dt))
	velocity.x=hv.x; velocity.z=hv.z; spd=hv.length()
	velocity.y-=G*dt*(1.0 if velocity.y>0 and inp.jumph else 1.45) if not on else 0.0
	if on: velocity.y=-.5
	# --- parkour automatico al avanzar contra algo
	if d!=Vector3.ZERO:
		var hot=on and spd>3.2; var o=probe(d,clampf(spd*.13,.28,.85),1.30 if on and buf<=0 else 2.55)
		if not o.is_empty() and o.h<9:
			var ds=(global_position-o.edge).dot(o.n)
			if on and o.h>.42 and o.h<=1.30 and (hot or buf>0) and ds<clampf(spd*.16,.5,1.2):
				if o.get("over",false) and spd>2.5: buf=0; start_move("vault",o); return
				if o.stand: buf=0; start_move("mount",o); return
			elif on and buf>0 and o.h>1.30 and o.h<=2.55 and ds<1.1:
				buf=0
				if o.stand: start_move("climb",o); return
			elif not on and o.h>.08 and o.h<=2.30 and ds<R+.42 and velocity.y<4.5 and clock-lastwall>.25:
				if o.stand and o.h<.95:
					if o.h>.40 or velocity.y<1.5: start_move("mount",o); return
				elif o.stand and o.h<1.75: start_move("climb",o); return
				elif o.h>1.4: _grab(o); return
		elif not o.is_empty() and buf>0 and on and hot and d.dot(-o.n)>.86 and (global_position-o.wall).dot(o.n)<.95: # carrera vertical por la pared
			buf=0; velocity=o.n*-.4+Vector3.UP*8.1; yaw=atan2(-o.n.x,-o.n.z); set_state(AIR); wr={up=true}; rig.play("run",.10,1.5); trick.emit("WALL CLIMB",50); fx.emit("step",global_position,.8)
		if on and st==GROUND and not lad_near().is_empty() and d.dot(-lad_near().n)>.6: lad=lad_near(); set_state(LADDER); return
		if not on and airt>.05 and velocity.y>-7 and spd>3.6 and clock-lastwall>.35 and not wr.get("up",false): _try_wallrun(d); if st==WALLRUN: return
	if buf>0 and coy>0: _jump()
	if inp.trick: _foot_trick(on,m); if st==TRICK: return
	if inp.crouch and on and spd>4.0: set_state(SLIDE); rig.play("slidein",.12,2.0); trick.emit("SLIDE",30); fx.emit("slide",global_position,.6)
	if on: _step_up(dt,hv)
	_go(dt)
func _go(dt):
	var v0=velocity; var p0=global_position; move_and_slide(); var hv=Vector2(v0.x,v0.z).length(); var rd=global_position-p0; vspd=lerpf(vspd,Vector2(rd.x,rd.z).length()/dt,1-exp(-18*dt))
	if is_on_wall() and hv>5.2 and bumpT<=0: var n=get_wall_normal(); if Vector3(v0.x,0,v0.z).normalized().dot(-n)>.75: bumpT=.6; spd*=.3; velocity.x*=.3; velocity.z*=.3; runt=0; fx.emit("bump",global_position+Vector3.UP,.5)
	_orient()
func burst(): startT=.62; rig.play("start",.14,1.45,true); rig.ct=.12
var jn:=0
func _jump():
	buf=0; coy=0; velocity.y=JUMP; set_state(AIR); fallv=0; wr={}; skid=0; brk=0; jn+=1
	if spd>4.0: var c=["leap","hurdle","leap","hurdle2"][jn%4]; rig.play(c,.10,1.0,true); rig.ct={leap=.30,hurdle=.24,hurdle2=.24}[c]
	else: rig.play("hop",.07,1.0,true); rig.ct=.36
	fx.emit("jump",global_position,.3)
func _land():
	set_state(GROUND); wr={}; var v=-fallv; fallv=0.0; fx.emit("land",global_position,clampf(v/14.0,.12,1.0)); landc=clampf(v*.018,0,.24)
	if tk.get("air",false): tk={}; if rig.ct<.36: _bailfoot(); return
	if v>9.5 and spd>2.0: var c=["diveroll2","roll","diveroll"][jn%3]; rig.play(c,.09,1.5,true); rig.ct={diveroll2=.42,roll=.0,diveroll=.62}[c]; add_flow(.1); trick.emit("ROLL",70)
	elif v>11.0: rig.play("drop",.08,1.25,true); rig.ct=.30; velocity.x*=.2; velocity.z*=.2
	elif spd<1.5 and v>3: rig.play("hop",.08,1.0,true); rig.ct=.62
# --- acrobacias a pie: boton de truco
const RUNT=[["handspring",1.05,"HANDSPRING",120],["sideflip",1.15,"SIDE FLIP",160],["cartwheel",1.75,"RUEDA DE CARRO",90],["cork",1.65,"CORK",220]]
const STDT=[["backflip",1.05,"BACKFLIP",150],["break2",1.0,"BREAKDANCE",60],["kickup",1.2,"FLIP DE ESPALDA",120],["mj",1.0,"PASO DE LA CASA",50],["break1",1.05,"WINDMILL",140],["groove",1.0,"BAILE",20]]
var tn:=0
func _foot_trick(on:bool,m:float):
	if not on:
		if tk.get("air",false): return
		var h=ray(global_position+Vector3.UP*.3,global_position-Vector3.UP*6.0); var clr=global_position.y-h.position.y if h else 6.0; var tt=(velocity.y+sqrt(maxf(0,velocity.y*velocity.y+2*G*1.2*clr)))/(G*1.2)
		if tt<.34 or not free_at(global_position+Vector3.UP*.1,.42,1.5): return
		tk={air=true}; rig.play("flipair",.07,clampf(.50/maxf(tt-.06,.30),.6,1.5),true); trick.emit("MORTAL",130); add_flow(.2); return
	if not free_at(global_position+Vector3.UP*.12,.62,1.75) or not ray(global_position+Vector3.UP*.6,global_position+Vector3.UP*.6+fwd()*(3.4 if spd>3.0 else 1.1)).is_empty(): return
	tn+=1; var T=RUNT[tn%RUNT.size()] if spd>3.0 else STDT[tn%STDT.size()]; var c=KaiRig.D.a.clips[T[0]]; var L:float=c.len/T[1]; var dd=Vector3(c.dx,0,c.dz)
	if T[0] in ["break2","mj","groove","break1"]: dd=Vector3.ZERO
	var ya=0.0; if spd>3.0: ya=-atan2(dd.x,dd.z) # la acrobacia avanza hacia donde corre
	tk={c=T[0],L=L,v=dd.rotated(Vector3.UP,yaw+ya)/L*(1.35 if spd>3.0 else 1.0),ya=ya,run=spd>3.0,v0=spd}; set_state(TRICK); rig.play(T[0],.12,T[1],true); trick.emit(T[2],T[3]); add_flow(.15)
func _trickmove(dt):
	var v:Vector3=tk.v; velocity=Vector3(v.x,velocity.y-G*dt if not is_on_floor() else -.5,v.z); var p0=global_position; move_and_slide(); _orient(); spd=v.length()
	var out=tst>=tk.L-.18 or not is_on_floor() and tst>.25 and coy<=-.2 or (inp.move.length()>.5 and tst>tk.L*(.62 if tk.run else .16) and not tk.c in ["backflip","kickup"]) or (buf>0 and tk.c in ["break1","break2","mj","groove"])
	coy=COYOTE if is_on_floor() else coy-dt
	if rig.clip!=tk.c or (is_on_wall() and tst>.12): out=true
	if out: yaw+=tk.get("ya",0.0)*0.0; var k=tk; tk={}; velocity=fwd()*(minf(k.v0,4.5) if k.run else 0.0); spd=velocity.length(); set_state(GROUND); rig.play("jog2" if spd>1 else "idle",.24)
var hp:=3.0; var invT:=0.0
func act_clip(c:String,rate:float,ty:float,t0:=0.0): # gesto corto mirando hacia ty (firmar, rociar)
	yaw=ty; velocity=Vector3.ZERO; tk={c=c,L=float(KaiRig.D.a.clips[c].len)/rate-t0/rate,v=Vector3.ZERO,ya=0.0,run=false,v0=0.0}; set_state(TRICK); rig.play(c,.10,rate,true); rig.ct=t0
func hurt(d:Vector3,k:float)->bool: # empujon de un rival; false si lo esquivo
	if invT>0 or st in [MOVE,SLIDE,LADDER,HANG,WALLRUN,SIT] or (st==AIR and airt>.15) or (st==TRICK and tk.get("c","") in ["handspring","sideflip","cartwheel","cork","backflip"]): return false
	invT=1.3; hp-=k; flow*=.3
	if veh>0: _bail(); return true
	d.y=0; yaw=atan2(-d.x,-d.z); tk={c="hit",L=.62,v=d.normalized()*3.2,ya=0.0,run=false,v0=0.0}; set_state(TRICK); rig.play("hit",.06,1.3,true); rig.expr="shock"; fx.emit("bump",global_position+Vector3.UP,1.0); return true
func _bailfoot(): # aterrizo a media vuelta: cae y se levanta
	tk={c="diveroll",L=1.0,v=fwd()*2.4,ya=0.0,run=true,v0=2.0}; set_state(TRICK); rig.play("diveroll",.06,1.5,true); rig.ct=.55; trick.emit("¡CAÍDA!",0); fx.emit("bump",global_position+Vector3.UP*.4,.8)
func _grab(o):
	var hp=o.edge+o.n*(R+.05); hp.y=o.top-1.92
	if not free_at(hp,R-.05,1.75): return
	hang={o=o}; velocity=Vector3.ZERO; yaw=atan2(-o.n.x,-o.n.z); set_state(HANG); fx.emit("grab",o.edge,.4)
func _hang(dt):
	var o=hang.o; var P=o.edge+o.n*(R+.05); P.y=o.top-1.92; global_position=global_position.lerp(P,1-exp(-18*dt)); velocity=Vector3.ZERO; var ws=wish(); var up=ws.dot(-o.n); var t=Vector3.UP.cross(o.n)
	if tst>.15 and (up>.5 or buf>0) and up>-.3:
		var s=o.edge-o.n*(R+.10); s.y=o.top+.02; if free_at(s): o.sp=s; o.h=o.top-global_position.y; buf=0; start_move("climb",o); return
	if buf>0 and up<=-.3: buf=0; lastwall=clock; velocity=o.n*5.0+Vector3.UP*6.0; yaw=atan2(o.n.x,o.n.z); set_state(AIR); rig.play("leap",.09,1.0,true); rig.ct=.32; trick.emit("WALL KICK",60); return
	if inp.crouch: lastwall=clock; set_state(AIR); rig.play("air",.2); return
	var sd=ws.dot(t); if absf(sd)>.35:
		var ne=o.edge+t*signf(sd)*(.32); var a=ray(ne+Vector3.UP*.3-o.n*.1,ne-Vector3.UP*.3-o.n*.1); var side=ray(global_position+Vector3.UP*1.0,global_position+Vector3.UP*1.0+t*signf(sd)*(R+.25))
		if a and absf(a.position.y-o.top)<.06 and not side: o.edge+=t*sd*dt*1.6; hang.sh=hang.get("sh",0.0)+sd*dt*1.6
	_orient()
func _try_wallrun(d:Vector3):
	var hv=Vector3(velocity.x,0,velocity.z); var f=hv.normalized()
	for s in [1.0,-1.0]:
		var sd=Vector3.UP.cross(f)*s; var a=ray(global_position+Vector3.UP*1.1,global_position+Vector3.UP*1.1+sd*(R+.45)); if not a or absf(a.normal.y)>.2: continue
		var b=ray(global_position+Vector3.UP*.45+f*.5,global_position+Vector3.UP*.45+f*.5+sd*(R+.6)); if not b: continue
		var n=Vector3(a.normal.x,0,a.normal.z).normalized(); var al=f.slide(n).normalized(); if f.dot(n)>.25 or f.dot(al)<.60: continue
		if ray(global_position+Vector3.UP*.1,global_position-Vector3.UP*.55): continue
		wr={n=n,s=s,d=al}; velocity=al*maxf(hv.length(),6.2)+Vector3.UP*maxf(velocity.y,1.9); set_state(WALLRUN); rig.play("run",.12,1.4); trick.emit("WALL RUN",90); add_flow(.2); return
func _wallrun(dt):
	var n:Vector3=wr.n; velocity.y-=G*dt*(.22 if tst<.75 else .7); var hv=wr.d*maxf(Vector3(velocity.x,0,velocity.z).length()-dt*.6,5.0); velocity=Vector3(hv.x,velocity.y,hv.z)-n*1.2; yaw=lerp_angle(yaw,atan2(wr.d.x,wr.d.z),1-exp(-14*dt)); spd=hv.length()
	if buf>0: buf=0; lastwall=clock; velocity=n*5.4+wr.d*spd*.72+Vector3.UP*6.6; yaw=atan2(velocity.x,velocity.z); set_state(AIR); fallv=0; rig.play("leap",.08,1.0,true); rig.ct=.32; trick.emit("WALL KICK",80); fx.emit("jump",global_position,.4); return
	move_and_slide(); _orient(); var a=ray(global_position+Vector3.UP*1.0,global_position+Vector3.UP*1.0-n*(R+.5)); 
	var o=probe(-n,.35,2.2)
	if not o.is_empty() and o.h<2.0 and o.get("stand",false) and o.h>.9 and inp.move.length()>.3 and tst>.25: start_move("climb",o); return
	if not a or tst>1.35 or is_on_floor() or inp.move.length()<.2 or get_slide_collision_count()>0 and _front_block(): lastwall=clock; set_state(AIR); fallv=velocity.y; rig.play("air",.18)
func _front_block()->bool: return not ray(global_position+Vector3.UP*.9,global_position+Vector3.UP*.9+wr.d*(R+.18)).is_empty()
func _scripted(dt):
	mv.t=mv.get("t",0.0)+dt/mv.dur; var k=minf(mv.t,1.0); var p=_mv_pos(k); velocity=(p-global_position)/dt; global_position=p; _orient()
	if mv.k=="vault": yaw=lerp_angle(yaw,atan2(-mv.o.n.x,-mv.o.n.z),1-exp(-8*dt))
	if k>=1.0:
		var hv=(-mv.o.n)*clampf(mv.v,2.5,RUN) if mv.k=="vault" else -mv.o.n*(clampf(mv.v*.7,1.5,5.0) if inp.move.length()>.3 else .4)
		velocity=Vector3(hv.x,-1,hv.z); spd=hv.length(); fallv=0; coy=COYOTE; set_state(AIR if mv.k=="vault" and mv.e.y<mv.o.top-1.6 else GROUND); rig.play("run" if spd>4 else "jog2" if spd>2 else "idle",.22,1.0,false,true)
func _ladder(dt):
	var u:float=clampf(wish().dot(-lad.n)*1.6,-1,1); var P=lad.b+lad.n*(R+.26); global_position.x=lerpf(global_position.x,P.x,1-exp(-16*dt)); global_position.z=lerpf(global_position.z,P.z,1-exp(-16*dt)); yaw=lerp_angle(yaw,atan2(-lad.n.x,-lad.n.z),1-exp(-16*dt))
	global_position.y+=u*dt*3.1; velocity=Vector3(0,u*3.1,0); _orient(); var y=global_position.y-lad.b.y
	if y>lad.h-1.25 and u>0: var e=Vector3(lad.b.x,lad.b.y+lad.h,lad.b.z); var s=e-lad.n*(R+.12); s.y+=.03; if free_at(s): start_move("climb",{n=lad.n,edge=e,top=e.y,h=1.4,sp=s}); return
	if y<.02 and u<0: global_position.y=lad.b.y+.02; set_state(GROUND); return
	if buf>0: buf=0; lastwall=clock; velocity=lad.n*4.5+Vector3.UP*4.5; yaw=atan2(lad.n.x,lad.n.z); set_state(AIR); rig.play("leap",.09,1.0,true); rig.ct=.32
func _paintmove(dt):
	var t:Vector3=pt.stand-global_position; t.y=0; var v=t*7.0; v=v.limit_length(3.2); velocity=Vector3(v.x,velocity.y-G*dt if not is_on_floor() else -.4,v.z); yaw=lerp_angle(yaw,atan2(-pt.n.x,-pt.n.z),1-exp(-9*dt)); spd=v.length(); _step_up(dt,v); move_and_slide(); _orient()
func sit(s): seat=s; set_state(SIT); velocity=Vector3.ZERO; yaw=s[3]; seat=s; hang.back=global_position; global_position=Vector3(s[0],s[1],s[2])+Vector3(sin(yaw),0,cos(yaw))*.05; capn.disabled=true; _orient(); rig.play("sit",.35)
func _unsit(): capn.disabled=false; var p=Vector3(seat[0],seat[1],seat[2])+Vector3(sin(yaw),0,cos(yaw))*.75; global_position=p+Vector3.UP*.05 if free_at(p) else hang.back; set_state(GROUND); rig.play("idle",.3)
# ------------------------------------------------- SKATE
# peso y carving: el cuerpo se inclina, la tabla gira; ollie cargado, trucos por direccion, manual, powerslide, agarres, giros, caidas
const FLIPS={n=["KICKFLIP",1.0,0.0,.46,150],l=["HEELFLIP",-1.0,0.0,.46,150],r=["VARIAL KICKFLIP",1.0,.5,.52,220],u=["360 FLIP",1.0,1.0,.60,320],d=["POP SHOVE-IT",0.0,.5,.42,130]}
var pre:=0.0; var man:=0.0; var mant:=0.0; var manb:=0.0; var psl:=0.0; var pss:=1.0; var grab:=0.0; var grabk:=0; var spin:=0.0; var fl:=[]; var stance:=0.0; var stgt:=0.0; var sus:=0.0; var susv:=0.0; var lvy:=0.0; var loose:={}; var ptx:=""; var vert:={}; var yr:=0.0; var landT:=0.0; var gkk:=0
func _skate(dt):
	var on=is_on_floor(); var ws=wish(); var m=minf(ws.length(),1.0); cap.height=H-.10; capn.position.y=.10+(H-.10)/2; push=maxf(0,push-dt); landT=maxf(0,landT-dt)
	if not grind.is_empty(): _grind(dt); return
	var v=velocity; var y0=yaw
	if on:
		fn=fn.lerp(get_floor_normal(),1-exp(-22*dt)).normalized(); coy=COYOTE
		if st==AIR:
			_skland()
			if veh!=1: return
			v=velocity
		airt=0; vert={}; var f=fwd().slide(fn).normalized(); v+=(Vector3.DOWN*G).slide(fn)*dt*.95; var s=v.dot(f); var latv=(v-f*s).slide(fn)
		# powerslide: la tabla se cruza y raspa
		var pw=inp.crouchh and s>2.6 and pre<=0 and fn.y>.9; if pw and psl<.05: pss=signf(steer) if absf(steer)>.15 else pss
		psl=move_toward(psl,1.0 if pw else 0.0,dt*(6.0 if pw else 4.5)); if psl>.3: s=move_toward(s,0,dt*7.5*psl); fx.emit("powder",global_position,.5); 
		elif inp.crouchh: s=move_toward(s,0,dt*9)
		v=f*s+latv*exp(-13*dt)
		if m>.12:
			var ty=atan2(ws.x,ws.z); if s<-.4: ty+=PI
			var df=angle_difference(yaw,ty); steer=lerpf(steer,clampf(df*1.5,-1,1),1-exp(-(7.0 if absf(steer)<absf(df) else 5.0)*dt)); var ny=yaw+steer*dt*lerpf(3.9,1.75,clampf(absf(s)/9.5,0,1))*(1.0+.8*psl)*(.55 if mant>0 else 1.0)
			if _turn_ok(ny): var dy=ny-yaw; yaw=ny; v=v.rotated(fn,dy)
			if absf(df)<1.0 and push<=0 and s<7.6 and fn.y>.95 and psl<.1 and mant<=0 and pre<=0 and landT<=0 and absf(steer)<.5: push=1.02; stgt=0.0; fx.emit("push",global_position,.4)
			if push>.50 and push<.80: v+=f*dt*(11.5+3.0*flow)*signf(s+.01)
			if absf(df)>2.3 and absf(s)<1.2: var q2=lerp_angle(yaw,ty,1-exp(-6*dt)); if _turn_ok(q2): yaw=q2
		else: steer=lerpf(steer,0,1-exp(-5*dt))
		v-=v*dt*.085
		if m<.12 and v.length()<.35 and fn.y>.98: v=Vector3.ZERO
		# manual: mantener truco; el equilibrio se va perdiendo
		if inp.trickh and mant<=0 and s>1.5 and landT<=.1 and pre<=0 and psl<.1: mant=.001; manb=0.0; ptx="MANUAL"
		if mant>0:
			mant+=dt; manb+=dt*(.10+mant*.05); man=lerpf(man,-.30-.05*sin(clock*5.1)*(1+manb*2.4),1-exp(-12*dt)); push=0
			if not inp.trickh or s<.8 or manb>1.0:
				if mant>.5: trick.emit("MANUAL %.1fs"%mant,int(mant*130)); add_flow(.12)
				if manb>1.0 and s>3.0: mant=0; _bail(); return
				mant=0.0; fx.emit("skland",global_position,.25)
		else: man=lerpf(man,0,1-exp(-14*dt))
		# ollie: tocar = bajo, mantener = se agacha y salta mas
		if inp.jump and pre<=0: pre=.001; buf=0
		if pre>0:
			pre+=dt
			if not inp.jumph or pre>.42:
				var k=clampf(pre/.34,0,1); pre=0; push=0; mant=0; psl=0; ollie=.001; v+=Vector3.UP*lerpf(4.7,6.9,k)+fn*.0; set_state(AIR); on=false; airt=.01; spin=0.0; fl=[]; grab=0; fx.emit("ollie",global_position,.5+.3*k); trick.emit("OLLIE",40); floor_snap_length=0
	else:
		airt+=dt; coy-=dt; v.y-=G*.86*dt; pre=0; mant=0; psl=0; man=lerpf(man,0,1-exp(-6*dt)); if airt>.08: floor_snap_length=.35 if v.y<=0 else 0.0
		if st==GROUND and airt>.06:
			set_state(AIR); spin=0.0; fl=[]; grab=0
			if fn.y<.72 and v.y>2.2: var nh=Vector3(fn.x,0,fn.z).normalized(); vert={n=nh,y=yaw,T=2.0*v.y/(G*.86)}; v.x=nh.x*.75; v.z=nh.z*.75
		fn=fn.lerp(Vector3.UP,1-exp(-(3.2 if vert.is_empty() else 1.2)*dt)).normalized()
		if not vert.is_empty(): var tyv=atan2(vert.n.x,vert.n.z); yaw=lerp_angle(yaw,tyv,1-exp(-3.4*dt)) # en rampa vertical gira solo para volver a bajar
		elif m>.25:
			var lat=ws.dot(Vector3.UP.cross(fwd())); var w_=lat*4.6; var ny=yaw+w_*dt; if absf(lat)>.35 and _turn_ok(ny): yaw=ny; spin+=w_*dt
		if inp.trick and fl.is_empty() and airt>.05 and grab<=0:
			var a=ws.dot(Vector3.UP.cross(fwd())); var b=ws.dot(fwd()); var k="n"; if m>.35: k=("l" if a>0 else "r") if absf(a)>absf(b) else ("u" if b>0 else "d")
			fl=FLIPS[k].duplicate(); flip=.001; trick.emit(fl[0],fl[4]); fx.emit("ollie",global_position,.25)
		if inp.crouchh and flip<=0 and airt>.12: if grab<=0: grabk=(grabk+1)%3
		if inp.crouchh and flip<=0 and airt>.12: grab=minf(1,grab+dt*6)
		else: 
			if grab>.9: trick.emit(["INDY","MELON","NOSE GRAB"][grabk],140)
			grab=maxf(0,grab-dt*7)
		if v.y<1.5: _rail_check(v)
	if flip>0: flip+=dt/float(fl[3] if fl.size()>0 else .46); if flip>=1: flip=0; fx.emit("ollie",global_position,.2)
	if ollie>0: ollie+=dt/.52; if ollie>=1: ollie=0
	yr=lerpf(yr,angle_difference(y0,yaw)/maxf(dt,.001),1-exp(-10*dt)); lean=lerpf(lean,clampf(atan(yr*Vector2(v.x,v.z).length()/G)*.95,-.55,.55) if on else lean*.96,1-exp(-9*dt))
	velocity=v; if on: _step_small(dt)
	var hb=velocity; move_and_slide(); _susp(dt)
	if is_on_wall() and hb.length()>3.0 and bumpT<=0 and Vector3(hb.x,0,hb.z).normalized().dot(-get_wall_normal())>.62:
		bumpT=.5; if hb.length()>6.2: _bail(); return
		velocity=hb.bounce(get_wall_normal())*.25; push=0; fx.emit("bump",global_position+Vector3.UP*.4,.5)
	spd=velocity.length(); wheelrot+=velocity.dot(fwd())*dt/.030; _orient()
func _susp(dt): # rodillas y suspension: resorte que recibe los cambios de velocidad vertical
	var ac=clampf((velocity.y-lvy)/maxf(dt,.001),-60,60) if is_on_floor() else 0.0; lvy=velocity.y; susv+=(-sus*150.0-susv*15.0+ac*.9)*minf(dt,.03); sus=clampf(sus+susv*minf(dt,.03),-.22,.16)
func _skland():
	set_state(GROUND); var v0=velocity; var hv=Vector3(v0.x,0,v0.z); landT=.18; fx.emit("skland",global_position,clampf(-lvy/10,.2,1)); susv-=clampf(-lvy*.16,.3,1.7); lvy=0.0; floor_snap_length=.35
	if flip>.0 and flip<.74: _bail(); return
	var sp=absf(rad_to_deg(spin)); if hv.length()>1.0 and vert.is_empty():
		var a=absf(angle_difference(yaw,atan2(hv.x,hv.z)))
		if a>1.05 and a<2.09 and hv.length()>4.2: _bail(); return
		if a>=2.09: yaw+=PI; stance=wrapf(stance+PI,-PI,PI); stgt=stance; _orient() # cae en fakie: la tabla rueda al reves y el cuerpo queda como estaba
		if a>.25 and a<=1.05 or a>=2.09 and a<PI-.25: fx.emit("powder",global_position,.6); psl=.5
	if sp>150: trick.emit("%d"%(roundi(sp/180.0)*180),int(sp*.9)); add_flow(.15)
	if airt>.55: add_flow(.15); trick.emit("AIRE %.1fs"%airt,int(airt*120))
	flip=0; spin=0; fl=[]
func _bail(): # caida: la tabla sale volando y Kai rueda
	var v=velocity; if v.length()<.5: v=fwd()*2.0
	loose={p=board.global_transform,v=v*.8+Vector3(randf_range(-1,1),2.6,randf_range(-1,1)),w=Vector3(randf_range(-9,9),randf_range(-5,5),randf_range(-9,9)),t=0.0} if veh==1 else {}
	var hv=Vector3(v.x,0,v.z); yaw=atan2(hv.x,hv.z) if hv.length()>.8 and not is_on_wall() else yaw; grind={}; mant=0; pre=0; flip=0; psl=0; stance=0; stgt=0; vert={}; var vv=veh; veh=0; set_vehicle(0); if vv==2: bikeN.visible=false
	var sp=clampf(hv.length(),1.6,5.0)*(0.25 if is_on_wall() else 1.0); tk={c="diveroll",L=1.02,v=fwd()*sp,ya=0.0,run=true,v0=2.0}; set_state(TRICK); rig.play("diveroll",.08,1.45,true,true); rig.ct=.36; flow*=.4; trick.emit("¡CAÍDA!",0); fx.emit("bump",global_position+Vector3.UP*.4,1.0)
func _step_small(dt): # sube bordes de acera pequeños
	var hv=Vector3(velocity.x,0,velocity.z); if hv.length()<.4: return
	_step_up(dt,hv)
func _rail_check(v:Vector3):
	for r in w.data.rails:
		var a=Vector3(r[0],r[1],r[2]); var b=Vector3(r[3],r[4],r[5]); var d=(b-a); var L=d.length(); d/=L; var p=global_position; var t=clampf((p-a).dot(d),0,L); var c=a+d*t
		if t<.05 or t>L-.05: continue
		var dl=p-c; if Vector2(dl.x,dl.z).length()<.55 and dl.y>-.25 and dl.y<.45 and Vector3(v.x,0,v.z).length()>1.8 and absf(Vector3(v.x,0,v.z).normalized().dot(d))>.45:
			var s=signf(v.dot(d)); var ang=absf(fwd().dot(d)); var wd=wish().dot(d*s); var gk=1 if ang<.80 else 2 if wd>.5 else 3 if wd<-.4 else 0; grind={a=a,d=d,L=L,t=t,s=s,v=maxf(Vector3(v.x,0,v.z).length(),3.4),k=gk,sd=signf(d.cross(fwd()).y*s+.001),bal=0.0}; if flip>0: flip=0
			set_state(AIR); trick.emit(["50-50","BOARDSLIDE","NOSEGRIND","5-0"][gk],[180,240,260,240][gk]); add_flow(.2); fx.emit("grind",c,.7); return
func _grind(dt):
	grind.t+=grind.s*grind.v*dt; grind.v=maxf(grind.v-dt*.5-grind.d.y*grind.s*9*dt,1.5); var c:Vector3=grind.a+grind.d*clampf(grind.t,0,grind.L); var dir=grind.d*grind.s; grind.bal+=dt; yaw=lerp_angle(yaw,atan2(dir.x,dir.z),1-exp(-14*dt)); lean=sin(clock*4.3)*.10
	var tg=c+Vector3.UP*.02; var nx=global_position.lerp(tg,1-exp(-22*dt)); velocity=(nx-global_position)/dt; global_position=nx; fn=Vector3.UP; spd=grind.v; _orient(); fx.emit("spark",c,.5)
	var ahead=ray(global_position+Vector3.UP*.6,global_position+Vector3.UP*.6+dir*(R+.25))
	if buf>0 or grind.t<=0 or grind.t>=grind.L or ahead:
		var j=5.4 if buf>0 else 1.6; velocity=dir*grind.v*(0.2 if ahead else 1.0)+Vector3.UP*j; if buf>0: ollie=.001; trick.emit("POP OUT",60)
		if grind.bal>.8: trick.emit("GRIND %.1fs"%grind.bal,int(grind.bal*140))
		buf=0; grind={}; fl=[]; spin=0.0; set_state(AIR); airt=.1; floor_snap_length=0
# ------------------------------------------------- BICI
# theta: cabeceo con inercia. >0 caballito (pivote rueda trasera), <0 rueda delantera (pivote delantero)
var th:=0.0; var thv:=0.0; var whT:=0.0; var stT:=0.0; var bar:=0.0; var whip:=0.0; var tab:=0.0; var drift:=0.0; var bmp:=0.0; var bspin:=0.0; var thk:=0
func _bike(dt):
	var on=is_on_floor(); var ws=wish(); var m=minf(ws.length(),1.0); cap.height=1.36; capn.position.y=.46+.68; var v=velocity; var y0=yaw; var s=0.0
	if on:
		fn=fn.lerp(get_floor_normal(),1-exp(-16*dt)).normalized()
		if st==AIR:
			set_state(GROUND); susv-=clampf(-lvy*.14,.2,1.5); lvy=0; fx.emit("skland",global_position,clampf(airt,.2,1)); if airt>.55: trick.emit("AIRE %.1fs"%airt,int(airt*110)); add_flow(.12)
			if absf(bspin)>2.6: trick.emit("%d"%(roundi(absf(rad_to_deg(bspin))/180.0)*180),200)
			if (whip>.0 and whip<.72) or (bar>0 and bar<.7): whip=0; bar=0; _bail(); return
			bspin=0
		airt=0; coy=COYOTE; var f=fwd().slide(fn).normalized(); v+=(Vector3.DOWN*G).slide(fn)*dt*.85; s=v.dot(f); var latv=(v-f*s).slide(fn); var s1=s; var pedal=0.0
		var brake=inp.crouchh
		if m>.12:
			var df=angle_difference(yaw,atan2(ws.x,ws.z)); var back=absf(df)>2.35 and s<1.5; steer=lerpf(steer,clampf(df*1.25,-1,1)*(.55 if th>.15 else 1.0),1-exp(-6*dt))
			if back: s=move_toward(s,-1.6,dt*5); steer=lerpf(steer,-signf(df)*.9,1-exp(-5*dt))
			elif absf(df)<2.2 and not brake: pedal=m; s+=dt*(7.6 if s<5 else 4.4)*m*clampf(1.0-s/(11.4+flow),0,1)*cos(minf(absf(df),1.2)) # empuje por pedalada
			ax=lerpf(ax,pedal,1-exp(-5*dt))
		else: steer=lerpf(steer,0,1-exp(-5*dt)); s=move_toward(s,0,dt*.45); ax=lerpf(ax,0.0,1-exp(-5*dt))
		# derrape trasero: freno + curva
		var dr=brake and absf(steer)>.3 and s>3.5; drift=lerpf(drift,(signf(steer)*.62 if dr else 0.0),1-exp(-(6.0 if dr else 5.0)*dt))
		if brake: s=move_toward(s,0,dt*(6.5 if dr else 11.0)); if absf(s)>2.5: fx.emit("powder",global_position-fwd()*.45,.4)
		var wa=steer*lerpf(.62,.19,clampf(absf(s)/10,0,1))*(1.0+absf(drift)*.9); var ny=yaw+tan(wa)*(s if absf(s)>.8 else .8*signf(s+.001))/1.05*dt
		if _turn_ok(ny): yaw=ny
		else: s*=.90
		f=fwd().slide(fn).normalized(); v=f*s+latv*exp(-(3.0 if dr else 14.0)*dt)
		# caballito: mantener truco. delantera: frenar fuerte + truco
		var up=inp.trickh and s>1.0; var tgt=0.0
		if up and brake and s>2.0 and th<.2: tgt=-.78; thk=-1
		elif up and th>-.1: tgt=.80+.10*sin(clock*2.7)+.06*sin(clock*6.1); thk=1
		if absf(tgt)>0 or absf(th)>.02: thv+=((tgt-th)*(26.0 if tgt!=0 else 20.0)-thv*(6.2 if tgt!=0 else 7.0))*dt
		th=clampf(th+thv*dt,-1.05,1.15); if tgt==0 and absf(th)<.02 and absf(thv)<.3: th=0; thv=0
		if th<.05 and thv<-2.0 and tgt==0 and whT>.2: fx.emit("skland",global_position+fwd()*.6,.35); thv=0; th=0; susv-=.5
		whT=whT+dt if th>.35 else _wend("CABALLITO",whT,170); stT=stT+dt if th<-.30 else _wend("RUEDA DELANTERA",stT,260)
		if buf>0: buf=0; v+=Vector3.UP*(5.7+.5*clampf(th,0,1)); hopk=.001; set_state(AIR); on=false; floor_snap_length=0; airt=.01; bspin=0; whip=0; bar=0; trick.emit("BUNNY HOP",50); fx.emit("ollie",global_position,.4)
		bmp=lerpf(bmp,clampf((s-s1)/maxf(dt,.001)*.02,-.25,.18),1-exp(-8*dt))
	else:
		airt+=dt; coy-=dt; v.y-=G*.9*dt; fn=fn.lerp(Vector3.UP,1-exp(-2.5*dt)).normalized(); if airt>.08: floor_snap_length=.35 if v.y<=0 else 0.0
		if st==GROUND and airt>.06: set_state(AIR); bspin=0
		thv+=(-th*9.0-thv*4.0)*dt; th+=thv*dt; whT=_wend("CABALLITO",whT,170); stT=0.0; drift=lerpf(drift,0,1-exp(-6*dt)); bmp=lerpf(bmp,0,1-exp(-5*dt))
		var a=ws.dot(Vector3.UP.cross(fwd())); if absf(a)>.45 and airt>.08: var ny=yaw+a*dt*4.0; if _turn_ok(ny): yaw=ny; bspin+=a*dt*4.0
		if inp.trick and whip<=0 and bar<=0 and airt>.05:
			if ws.dot(fwd())<-.4: whip=.001; trick.emit("TAILWHIP",300)
			else: bar=.001; trick.emit("BARSPIN",220)
		tab=lerpf(tab,1.0 if inp.crouchh else 0.0,1-exp(-9*dt)); if inp.crouchh and thk!=9 and tab>.8: thk=9; trick.emit("TABLETOP",180)
	if on: tab=lerpf(tab,0,1-exp(-12*dt)); thk=0 if thk==9 else thk
	if hopk>0: hopk+=dt/.6; if hopk>=1: hopk=0
	if whip>0: whip+=dt/.55; if whip>=1: whip=0
	if bar>0: bar+=dt/.48; if bar>=1: bar=0
	velocity=v; if on and th>-.2: _step_small(dt)
	var hb=velocity; move_and_slide(); _susp(dt)
	if is_on_wall() and hb.length()>3.5 and bumpT<=0 and Vector3(hb.x,0,hb.z).normalized().dot(-get_wall_normal())>.6:
		bumpT=.6; if hb.length()>8.2: _bail(); return
		velocity*=.25; thv-=2.0; fx.emit("bump",global_position+Vector3.UP*.5,.7)
	var fs=velocity.dot(fwd()); spd=velocity.length(); wheelrot+=fs*dt/.33; crank+=fs*dt/.33*.36*(1.0 if ax>.25 else 0.0); yr=lerpf(yr,angle_difference(y0,yaw)/maxf(dt,.001),1-exp(-9*dt)); lean=lerpf(lean,clampf(-atan(yr*fs/G)*1.05,-.62,.62) if on else lean*.97,1-exp(-7*dt)); _orient()
func _wend(n:String,t:float,k:float)->float: # premia lo que duro el equilibrio
	if t>.6: trick.emit("%s %.1fs"%[n,t],int(t*k)); add_flow(.1)
	return 0.0
# ================================================= ANIMACION + IK
func _loco(dt):
	var c=rig.clip; var busy=not rig.done()
	if st==AIR:
		if tk.get("air",false): return
		if c in ["leap","hurdle","hurdle2","hop"]:
			var mx={leap=.74,hurdle=.66,hurdle2=.70,hop=.55}[c]; if rig.ct>mx: rig.ct=mx; rig.rate=0.0
			if airt>.85: rig.play("air",.35)
		elif c=="flipair" and rig.done(): rig.play("air",.25)
		return
	if st==SLIDE:
		if c=="slidein" and rig.done(): rig.play("slide",.1)
		return
	if c in ["roll","diveroll","diveroll2"] and rig.ct<rig.clip_len(c)*(.72 if spd>1.5 else .97): return
	if c in ["leap","hurdle","hurdle2"] and busy and spd>3.0: rig.rate=1.25; if rig.ct<rig.clip_len(c)*.93: return
	if c=="stop" and (skid>0 or brk>0 or (spd<.6 and busy and inp.move.length()<.1)): return
	if c=="start" and startT>0 and spd>.6: rig.rate=clampf(spd/2.9,.9,2.0); return
	if c in ["drop","hop","climb","slideout","nland"] and busy and spd<1.4: 
		if c=="drop" and rig.ct>1.5: pass
		else: return
	var v=minf(spd,vspd+.4) if is_on_wall() else spd
	if v<.22:
		if c in ["arms","phone","groove"] and rig.ct<rig.clip_len(c)*1.0 and idleT>1.0: return
		if idleT>7.0: idleT=1.0; idlek+=1; rig.play(["arms","groove","phone"][idlek%3],.45,1.0); rig.ct=0
		else: rig.play("idle",.28)
	elif v<2.2: rig.play("strut",.24,clampf(v/1.12,.6,1.7))
	elif v<4.7: rig.play("jog2",.22,clampf(v/3.5,.75,1.4))
	else: rig.play("run",.24,clampf(v/4.75,.9,1.6))
func _animate(dt):
	var ik_f=false; var gv=velocity; rig.position=Vector3.ZERO; rig.rotation=Vector3.ZERO; vis.position=Vector3(0,stepoff if veh==0 else 0.0,0); board.visible=true; rig.expr="neutral"
	match st:
		GROUND,AIR,SLIDE:
			if veh==1: _an_skate(dt); return
			if veh==2: _an_bike(dt); return
			_loco(dt)
		HANG,LADDER,MOVE,WALLRUN,PAINT,SIT,SKETCH: pass
	_board_on_back()
	if st==MOVE: _an_move(dt)
	elif st==HANG: _an_hang(dt)
	elif st==LADDER: _an_ladder(dt)
	elif st==WALLRUN: _an_wallrun(dt)
	elif st==PAINT: _an_paint(dt)
	elif st==SKETCH: _an_sketch(dt)
	else:
		rig.advance(dt); landc=lerpf(landc,0,1-exp(-9*dt))
		if st==GROUND: # inclinacion en curva, empuje al acelerar, mirada hacia donde va y amortiguacion
			rig.hip.y-=landc; rig.hip.x-=lean*.16; rig.add_rot("hips",Vector3(acl,0,-lean*.75)); rig.add_rot("spine",Vector3(acl*.5+landc*1.1,lean*.35,-lean*.10)); rig.add_rot("chest",Vector3(landc*.6,lean*.3,lean*.2)); rig.add_rot("head",Vector3(-acl-landc*1.2,lean*.7,lean*.45))
		if st==TRICK: rig.rotation.y=tk.get("ya",0.0)
		rig.springs(dt,gv.rotated(Vector3.UP,-yaw)); rig.fk()
		if st==SIT: var by=.46-.10; rig.hip.y+=0.0
		if st==SLIDE:
			var lo=0.0
			for b in ["shinL","shinR","hips","footL","footR","handL","handR"]: lo=maxf(lo,global_position.y+.085-rig.bone_w(b).origin.y)
			rig.position.y+=minf(lo,.3)
		if st==AIR and wr.get("up",false): _feet_wall(-fwd())
		if st==GROUND: _feet_ground(dt)
		if spd>5.5 and st==GROUND: rig.expr="neutral"
		if st==TRICK: _shift(); _clear(false,true)
		else: _grip_idle(); _clear()
		rig.commit(dt)
	_foot_fx()
func _grip_idle(): pass
func L2(p:Vector3)->Vector3: return rig.global_transform.affine_inverse()*p # mundo -> rig
func Ld(d:Vector3)->Vector3: return rig.global_basis.inverse()*d
func _board_on_back():
	if not loose.is_empty(): return
	var t=rig.bone_t("pack"); board.global_transform=rig.global_transform*t*Transform3D(Basis(Vector3(0,0,1),.32)*Basis(Vector3(1,0,0),PI/2),Vector3(0,-.16,-.245))
# pies al piso real (aceras, escalones, rampas) sin atravesarlo
func _feet_ground(dt):
	var low=0.0; var T=[]
	for s in ["L","R"]:
		var p=rig.bone_w("foot"+s).origin; var h=ray(Vector3(p.x,global_position.y+.55,p.z),Vector3(p.x,global_position.y-.45,p.z)); var g=h.position.y if h else global_position.y; T.append([s,p,g,h.normal if h else Vector3.UP]); 
		if spd<2.2: low=minf(low,g-global_position.y)
	ay=lerpf(ay,clampf(low,-.36,0) if spd<2.2 else 0.0,1-exp(-12*dt)); rig.hip.y+=ay; rig.fk()
	for t in T:
		var s=t[0]; var p=rig.bone_w("foot"+s).origin; var base=p.y-(global_position.y+ay+stepoff); var y=p.y
		if spd<2.2: y=t[2]+maxf(base,.098)
		var toe=rig.bone_w("toe"+s).origin; var miny=t[2]+.098; y=maxf(y,miny); var th=ray(toe+Vector3.UP*.5,toe-Vector3.UP*.3); if th and toe.y-p.y+y<th.position.y+.04: y=maxf(y,th.position.y+.04-(toe.y-p.y))
		if absf(y-p.y)>.004: rig.ik("thigh"+s,L2(Vector3(p.x,y,p.z)),Vector3(.12 if s=="L" else -.12,0,1),1.0,null)
func _foot_fx():
	if veh!=0 or st not in [GROUND,WALLRUN,LADDER]: return
	var i=0
	for s in ["L","R"]:
		var y=rig.bone_t("foot"+s).origin.y; if footlast[i]>.145 and y<=.145 and spd>.6: fx.emit("step",rig.bone_w("foot"+s).origin,clampf(spd/9.0,.15,.8))
		footlast[i]=y; i+=1
# ninguna mano, codo, rodilla o pie dentro de una pared
func _shift(): # aparta todo el cuerpo visual si cabeza, rodillas o torso rozan una pared
	var c=rig.bone_w("hips").origin; var sh=Vector3.ZERO; var ax0=Vector3(global_position.x,0,global_position.z)
	for b in ["head","uchest","shinL","shinR","toeL","toeR","farmL","farmR"]:
		var p=rig.bone_w(b).origin; if b=="head": p+=Vector3.UP*.10
		var a=Vector3(ax0.x,maxf(p.y,global_position.y+.06),ax0.z); var d=Vector3(p.x-a.x,0,p.z-a.z); var L=d.length(); if L<.03: continue
		d/=L; var m=.13 if b in ["head","uchest"] else .085; var h=ray(a,a+d*(L+m)); if h and absf(h.normal.y)<.6:
			var need=(a+d*(L+m)-h.position).dot(-h.normal); if need>0:
				var nn=Vector3(h.normal.x,0,h.normal.z).normalized(); var cur=sh.dot(nn); if need>cur: sh+=nn*(need-cur)
	sh=sh.limit_length(.20); shv=sh if sh.length()>shv.length() else shv.lerp(sh,.18)
	if shv.length()>.002:
		var t=ray(global_position+Vector3.UP*.9,global_position+Vector3.UP*.9+shv.normalized()*(shv.length()+.24)); var k=shv.length(); if t: k=maxf(0,minf(k,t.position.distance_to(global_position+Vector3.UP*.9)-.24))
		rig.global_position+=shv.normalized()*k
func _knee(s:String): # rodilla dentro de algo: abre la pierna hacia un lado
	var hp=rig.bone_w("thigh"+s).origin; var k=rig.bone_w("shin"+s).origin; var d=(k-hp); var h=ray(hp,k+d.normalized()*.075); if not h: return
	var need=(k-h.position).dot(-h.normal)+.075; if need<=0: return
	var kk=1.0 if s=="L" else -1.0; var f=rig.bone_w("foot"+s).origin+h.normal*need*.7; rig.ik("thigh"+s,L2(f),(Ld(h.normal)*.5+Vector3(1.1*kk,.1,.15)).normalized(),1.0,rig.GQ[rig.id["foot"+s]]); penfix+=1
func _clear(skiph:=false,skipf:=false):
	var c=rig.bone_w("chest").origin
	if not skipf:
		_shift(); c=rig.bone_w("chest").origin
		for s in ["L","R"]: _knee(s)
		var hp=rig.bone_w("hips").origin
		for s in ["L","R"]:
			var f=rig.bone_w("foot"+s).origin; var toe=f+(rig.bone_w("toe"+s).origin-f)*1.65; var y=maxf(f.y,global_position.y+.12); var a=Vector3(hp.x,y,hp.z); var b=Vector3(toe.x,y,toe.z); if a.distance_to(b)<.05: continue
			var h=ray(a,b+(b-a).normalized()*.05); if h and absf(h.normal.y)<.5:
				var need=(b-h.position).dot(-h.normal)+.05; if need>0: rig.ik("thigh"+s,L2(f+h.normal*need),Vector3(.1 if s=="L" else -.1,0,1),1.0,rig.GQ[rig.id["foot"+s]]); penfix+=1
			for bb in ["foot","toe"]:
				var p=rig.bone_w(bb+s).origin; var g=ray(Vector3(p.x,maxf(p.y,global_position.y)+.45,p.z),Vector3(p.x,p.y-.02,p.z)); var off=.090 if bb=="foot" else .035; if g and g.normal.y>.5 and p.y-off<g.position.y and g.position.y-global_position.y<.42: rig.ik("thigh"+s,L2(rig.bone_w("foot"+s).origin+Vector3.UP*(g.position.y+off-p.y)),Vector3(.1 if s=="L" else -.1,0,1),1.0,rig.GQ[rig.id["foot"+s]])
	if skiph: return
	for s in ["L","R"]:
		var kk=1.0 if s=="L" else -1.0
		var el=rig.bone_w("farm"+s).origin; var a0=rig.bone_w("uarm"+s).origin; var h2=ray(c,a0); if h2: continue
		h2=ray(a0,el+(el-a0).normalized()*.08); if h2:
			var nd=(el-h2.position).dot(-h2.normal)+.08; if nd>0: rig.ik("uarm"+s,L2(rig.bone_w("hand"+s).origin+h2.normal*nd*.6),Ld(h2.normal)*1.2+Vector3(.2*kk,-.5,-.1),1.0,rig.GQ[rig.id["hand"+s]])
		for it in 2:
			var ht=rig.bone_w("hand"+s); var tip=ht.origin+ht.basis*rig.ax(s)*.17; var hh=ray(a0,tip+(tip-a0).normalized()*.04); if not hh: break
			var need=(tip-hh.position).dot(-hh.normal)+.05; if need<=0: break
			rig.ik("uarm"+s,L2(ht.origin+hh.normal*need),Vector3(.3*kk,-.5,-.8)+Ld(hh.normal)*.5,1.0,rig.GQ[rig.id["hand"+s]]); penfix+=1
func _feet_wall(n:Vector3): # apoya las plantas en la pared (n = normal)
	for s in ["L","R"]:
		var f=rig.bone_w("foot"+s).origin; var h=ray(f+n*.8,f-n*.9); if h: var ds=(f-h.position).dot(n); if ds<.30: rig.ik("thigh"+s,L2(h.position+n*maxf(ds,.11)),Vector3(0,.4,1),1.0,Quaternion((rig.global_basis.inverse()*_foot_basis(n)).orthonormalized()) if ds<.16 else null)
func _foot_basis(n:Vector3)->Basis: var u=Vector3.UP.slide(n).normalized(); return Basis(u.cross(n)*-1.0 if false else n.cross(u),n,u).orthonormalized()
func _hands_edge(o:Dictionary,wt:float,sp:=.24,sh:=0.0):
	if wt<=0: return
	var t=Vector3.UP.cross(-o.n) # izquierda del personaje mirando la pared
	for s in ["L","R"]: var k=1.0 if s=="L" else -1.0; var off=sh*k; var bo=o.edge+o.n*.05+Vector3.UP*.06; var bw=ray(bo,bo+t*k*(sp+absf(off)+.10)); var lim=absf((bw.position-bo).dot(t))-.10 if bw else 9.0; var p=o.edge+t*k*clampf(sp+off*k,-.05,maxf(lim,-.05))+Vector3.UP*.028-o.n*.02; var ax_=(-o.n*.92+Vector3.DOWN*.12); var z=-t*k; var hq=rig.hand_q(s,Ld(ax_),Ld(z)); var hp=p-(-o.n)*.075+Vector3.UP*.012; rig.ik("uarm"+s,L2(hp),Vector3(.7*k,-.8,-.35),wt,hq); rig.grip(s,"claw",wt)
func _an_move(dt):
	var k=clampf(mv.get("t",0.0),0,1); var o=mv.o; var n:Vector3=o.n; rig.expr="effort"
	if mv.k=="vault":
		var sty:int=mv.get("sty",0); var s="L" if mv.side>0 else "R"; var kk=1.0 if s=="L" else -1.0; var t=Vector3.UP.cross(-n); var a=sin(clampf(k*1.12,0,1)*PI)
		if sty==3: # salto limpio, sin manos
			if rig.clip!="hurdle": rig.play("hurdle",.08,0.0,true)
			rig.ct=lerpf(.26,.82,k); rig.advance(dt*.0001); rig.fade=minf(1,rig.fade+dt*9); rig.springs(dt,Vector3(0,2,5)); rig.fk(); _clear(false,true); rig.commit(dt); return
		if rig.clip!="nair": rig.play("nair",.12,1.0,true,true)
		rig.advance(dt)
		match sty:
			0: rig.hip+=Vector3(0,-.10*a,0); rig.add_rot("hips",Vector3(.42*a,0,-.42*a*mv.side)); rig.add_rot("head",Vector3(-.35*a,0,.2*a*mv.side))
			1: rig.hip+=Vector3(0,-.04*a,-.05*a); rig.add_rot("hips",Vector3(.95*ss(0,.35,k)*ss(1.0,.55,k)-.25*ss(.55,.8,k)*ss(1,.85,k),0,0)); rig.add_rot("spine",Vector3(.12*a,0,0)); rig.add_rot("head",Vector3(-.55*a,0,0))
			2: rig.hip+=Vector3(-.10*a*mv.side,-.10*a,0); rig.add_rot("hips",Vector3(.25*a,.25*a*mv.side,-.95*a*mv.side)); rig.add_rot("chest",Vector3(0,0,.35*a*mv.side)); rig.add_rot("head",Vector3(-.1*a,0,.5*a*mv.side))
		rig.springs(dt,Vector3(0,2,5)); rig.fk(); var wt=ss(.08,.26,k)*ss(.78,.58,k)
		for h in (["L","R"] if sty==1 else [s]):
			var hk=1.0 if h=="L" else -1.0; var sh=rig.bone_w("uarm"+h).origin; var hp=o.edge+t*((sh-o.edge).dot(t)+(.04 if sty==1 else .10)*hk)-n*minf(.14,o.get("thick",.3)*.5)+Vector3.UP*.04
			rig.ik("uarm"+h,L2(hp),Vector3(.8*hk,-.3,-.6),wt,rig.hand_q(h,Ld(-n+t*hk*.4),Ld(-t*hk))); rig.grip(h,"flat",wt)
		for q_ in ["L","R"]: # rodillas recogidas: pies sobre el obstaculo
			var qk=1.0 if q_=="L" else -1.0; var f=rig.bone_w("foot"+q_).origin; if sty==1: var hh=rig.bone_w("hips").origin; f=f.lerp(hh+fwd()*lerpf(-.42,.40,ss(.30,.72,k))+Vector3.DOWN*.34+t*.10*qk,a*.9)
			var ds=(f-o.edge).dot(n); if ds<.42 and ds>-(o.get("thick",.3)+.35): f.y=maxf(f.y,o.top+.15)
			rig.ik("thigh"+q_,L2(f),Vector3(.35*qk,.2,1),1.0,null)
	elif mv.get("step",false): # sube de un paso
		if rig.clip!="stepover": rig.play("stepover",.08,0.0,true)
		rig.ct=lerpf(.12,.62,k); rig.advance(dt*.0001); rig.fade=minf(1,rig.fade+dt*9); rig.springs(dt,Vector3(0,2,4)); rig.fk()
	else:
		if rig.clip!="climb": rig.play("climb",.14,0.0,true,true)
		rig.ct=lerpf(.04,.66,k); rig.advance(dt*.0001,true); rig.fade=minf(1,rig.fade+dt*10); var cr=ss(.45,.72,k)*ss(1.0,.86,k); rig.hip=Vector3(0,-.06-.30*cr,.02*cr); rig.L[0]=Quaternion.from_euler(Vector3(.10+.75*cr,0,0)); rig.springs(dt,Vector3(0,3,1)); rig.fk()
		_hands_edge(o,maxf(ss(.10,.24,k),1.0 if mv.air else 0.0)*ss(.88,.72,k))
		var P=global_position; var t=Vector3.UP.cross(-n)
		for s in ["L","R"]:
			var kk=1.0 if s=="L" else -1.0; var first=s=="R"; var u0=.50 if first else .60; var u1=.80 if first else .97; var u=ss(u0,u1,k); var wallp=o.edge+n*.15+t*.12*kk; wallp.y=clampf(P.y+.30+(.24 if (first!=(fmod(k*5,1.0)>.5)) else 0.0),global_position.y,o.top-.16); var endp:Vector3=mv.e+t*.11*kk+Vector3.UP*.098
			var g=wallp.lerp(endp,ss(.35,1,u)); g.y=lerpf(wallp.y,maxf(o.top+.32*(1-u)+.10,endp.y),ss(0,.5,u)) if u<1 else endp.y; if u>.0 and u<.5: g=g+n*.02
			var wq=Quaternion((rig.global_basis.inverse()*_foot_basis(n)).orthonormalized()).slerp(Quaternion.IDENTITY,ss(.0,.45,u)); rig.ik("thigh"+s,L2(g),Vector3(.45*kk,.25,1),ss(0,.12,k),wq)
	_clear((k>.12 or mv.get("air",false)) and k<.70 and mv.k!="vault",true); rig.commit(dt)
func _an_hang(dt):
	if rig.clip!="air": rig.play("air",.15,.0)
	rig.advance(dt); rig.L[0]=Quaternion.from_euler(Vector3(-.08+sin(clock*1.7)*.03,0,0)); rig.springs(dt,Vector3.ZERO); rig.fk(); var sh=sin(hang.get("sh",0.0)*9.0)*.09; _hands_edge(hang.o,ss(0,.12,tst),.23,sh)
	for s in ["L","R"]: var kk=1.0 if s=="L" else -1.0; var p=hang.o.edge+hang.o.n*.14+Vector3.UP.cross(-hang.o.n)*.13*kk; p.y=global_position.y+(.30 if s=="L" else .16); rig.ik("thigh"+s,L2(p),Vector3(.5*kk,.2,1),.9,Quaternion((rig.global_basis.inverse()*_foot_basis(hang.o.n)).orthonormalized()))
	_clear(true,true); rig.commit(dt)
func _an_ladder(dt):
	if rig.clip!="air": rig.play("air",.15,.0)
	rig.advance(dt); rig.hip=Vector3(0,-.02,-.02); rig.L[0]=Quaternion.from_euler(Vector3(.05,0,0)); rig.springs(dt,Vector3.ZERO); rig.fk(); var y=global_position.y-lad.b.y; var t=Vector3.UP.cross(-lad.n); var ph=y/.64
	for s in ["L","R"]:
		var kk=1.0 if s=="L" else -1.0; var o=0.0 if s=="L" else .5; var f=fposmod(ph+o,1.0); var idx=floorf(ph+o)-o; var mvk=ss(.55,1.0,f); var hy=(idx+mvk)*.64+1.62; var fy=(idx+mvk)*.64+.42
		var bp=lad.b+lad.n*.16+t*.15*kk; var hp=Vector3(bp.x,lad.b.y+snappedf(hy-.30,.32)*0+hy,bp.z)+lad.n*(.07+.05*sin(mvk*PI)); rig.ik("uarm"+s,L2(hp),Vector3(.8*kk,-.8,-.4),1.0,rig.hand_q(s,Ld(-lad.n+Vector3.UP*.25),Ld(-t*kk))); rig.grip(s,"bar",1.0)
		rig.ik("thigh"+s,L2(Vector3(bp.x,lad.b.y+fy,bp.z)+lad.n*(.07+.06*sin(mvk*PI))),Vector3(.6*kk,.1,1),1.0,Quaternion.IDENTITY)
	_clear(true,true); rig.commit(dt)
func _an_wallrun(dt):
	var n:Vector3=wr.n; var tl=wr.s*.40*ss(0,.18,tst)*ss(1.5,1.2,tst); rig.rate=spd/4.6; rig.rotation.z=tl; rig.position=Ld0(n)*-.10; rig.advance(dt); rig.add_rot("spine",Vector3(0,0,-tl*.5)); rig.add_rot("head",Vector3(0,0,-tl*.5)); rig.springs(dt,velocity.rotated(Vector3.UP,-yaw)); rig.fk()
	var s="L" if wr.s>0 else "R"; var kk=1.0 if s=="L" else -1.0; var sh=rig.bone_w("uarm"+s).origin; var h=ray(sh,sh-n*.8+wr.d*.25); if h: var p=h.position+n*.045; rig.ik("uarm"+s,L2(p-(Vector3.UP*.6+wr.d*.5).normalized()*.08),Vector3(.2*kk,-.8,-.6),.9,rig.hand_q(s,Ld(Vector3.UP*.7+wr.d*.6),Ld(wr.d))); rig.grip(s,"flat",.9)
	for f in ["L","R"]: var p=rig.bone_w("foot"+f).origin; var hh=ray(p+n*.7,p-n*.6); if hh: var ds=(p-hh.position).dot(n); if ds<.24: rig.ik("thigh"+f,L2(hh.position+n*maxf(ds,.10)),Vector3(0,0,1),1.0,null)
	_clear(false,false); rig.commit(dt)
func Ld0(d:Vector3)->Vector3: return vis.global_basis.inverse()*d
# --- skate: postura lateral, empuje, ollie, flip y grind
func _an_skate(dt):
	var f=fwd().slide(fn).normalized(); var x=fn.cross(f).normalized(); var B=Basis(x,fn,f); var P=global_position; var onf=is_on_floor(); var gr=not grind.is_empty(); var air=not onf and not gr
	stgt=0.0 if onf and push>0 else stgt; stance=lerp_angle(stance,stgt,1-exp(-(7.0 if onf else 0.0)*dt)); var sw=cos(stance) # +1 normal, -1 al reves
	# tabla
	var ok=clampf(ollie,0,1); var pop=(ss(0,.10,ok)*ss(.34,.12,ok)*.62-ss(.30,.55,ok)*ss(.95,.62,ok)*.16) if ollie>0 else 0.0; var fk=ss(0,1,flip) if flip>0 else 0.0
	var gyaw=0.0; var gpit=0.0; if gr: gyaw=PI*.5*float(grind.sd) if grind.k==1 else 0.0; gpit=[0.0,0.0,.26,-.26][grind.k]
	var pys=psl*1.38*pss; var ang=lean*.42
	var bB=B*Basis(Vector3.UP,pys+gyaw)*Basis(Vector3.RIGHT,-pop*sw+gpit+man*1.0)*Basis(Vector3(0,0,1),-ang if onf else 0.0)
	if flip>0 and fl.size()>0: bB=B*Basis(Vector3.UP,fk*TAU*float(fl[2]))*Basis(Vector3(0,0,1),fk*TAU*float(fl[1])*sw)
	var lift=.0; if ollie>0: lift=.12*sin(ok*PI)
	if grab>0: lift+=.10*grab
	var bp=P+fn*lift; if absf(man)>.01: bp+=B*(Basis(Vector3.RIGHT,man)*Vector3(0,0,.17)-Vector3(0,0,.17))*-1.0+fn*.0 # pivota en las ruedas traseras
	board.global_transform=Transform3D(bB,bp); for i in 4: bwheels[i].rotation.x=wheelrot
	# cuerpo: captura real de patinador; el rumbo del clip es el de la tabla
	var psh=push>0 and onf; var pk=1.0-push/1.02; var pw=ss(.02,.16,pk)*ss(.96,.78,pk) if psh else 0.0
	var c="skpush" if psh else "skpump" if air or pre>0 or landT>0 else "skR" if steer<-.42 else "skL" if steer>.42 else "skride"
	if rig.clip!=c: rig.play(c,.16 if psh else .20 if air else .30,1.0,c in ["skpush","skpump"],veh!=lastst)
	lastst=veh
	if c=="skpush": rig.rate=0; rig.ct=pk*rig.clip_len("skpush")
	elif c=="skpump": rig.rate=0; var L=rig.clip_len("skpump"); rig.ct=lerpf(rig.ct,L*(lerpf(.10,.46,ss(0,.3,pre)) if pre>0 else lerpf(.52,.80,ss(0,.5,airt)) if air else .40),1-exp(-(26.0 if pre>0 else 15.0)*dt))
	vis.global_transform=Transform3D(B*Basis(Vector3(0,0,1),-lean*.85),P+fn*(lift*.5)); rig.rotation=Vector3(0,stance+psl*.55*pss,0); rig.advance(dt)
	var cr=.02+.06*clampf(spd/10,0,1)+.05*absf(steer)+.16*psl+.05*absf(man)*3.0; if grab>0: cr+=.26*grab
	if gr: cr+=.12
	if air and pre<=0: cr+=.10*sin(ok*PI)
	ay=lerpf(ay,cr,1-exp(-12*dt)); rig.hip.y+=-ay+sus+.10+.02; rig.hip.z+=-man*.30-.04*absf(psl); rig.hip.x+=psl*.10*pss
	rig.add_rot("hips",Vector3(.10*ay+(.22 if man<-.1 else 0.0)*-1.0*absf(man)*2.0,0,0)); rig.add_rot("spine",Vector3(.35*ay-sus*.8,0,-lean*.25)); rig.add_rot("chest",Vector3(.25*ay-sus*.6,(spin*.0+clampf(yr*.08,-.35,.35)),-lean*.2)); rig.add_rot("head",Vector3(-.40*ay+sus*.6,clampf(yr*.12,-.4,.4),lean*.5)); if sw<0: rig.add_rot("neck",Vector3(0,1.1*absf(sw),0)); rig.add_rot("head",Vector3(0,.8*absf(sw),0))
	rig.springs(dt,velocity.rotated(Vector3.UP,-yaw)); rig.fk()
	# pies sobre la lija
	var stand=Transform3D(B*Basis(Vector3.UP,pys+gyaw)*Basis(Vector3.RIGHT,(gpit+man) if not air else 0.0)*Basis(Vector3(0,0,1),-ang if onf else 0.0),bp); var BT=stand if flip>0 else board.global_transform; var hf=.112+.098; var tuck=(.20*sin(clampf(flip,0,1)*PI) if flip>0 else 0.0)
	var fz=.205*sw; var rz=-.265*sw; var lx=.02*sin(stance); var slide_=ss(.06,.40,ok)*ss(.8,.4,ok) if ollie>0 else 0.0
	var pL=BT*Vector3(lx,hf+tuck,fz+.05*slide_*sw); var pR=BT*Vector3(lx,hf+tuck*.8,rz); var yb=pys+gyaw+stance
	var qL=Quaternion((rig.global_basis.inverse()*BT.basis.orthonormalized()*Basis(Vector3.UP,stance)*Basis(Vector3.UP,-.92+.55*pw)*Basis(Vector3(0,0,1),-.35*slide_)).orthonormalized()); var qR=Quaternion((rig.global_basis.inverse()*BT.basis.orthonormalized()*Basis(Vector3.UP,stance)*Basis(Vector3.UP,-1.45)).orthonormalized())
	rig.ik("thighL",L2(pL),Vector3(.55,0,1),1.0,qL)
	if pw<.98: rig.ik("thighR",L2(pR),Vector3(-.55,0,1),1.0-pw,qR)
	if pw>0: var g=rig.bone_w("footR").origin; var mn=P.y+.098; if g.y<mn: rig.ik("thighR",L2(Vector3(g.x,mn,g.z)),Vector3(-.1,0,1),pw,null)
	# brazos: equilibrio vivo, y mano a la tabla en los agarres
	var bal=clampf(absf(lean)*1.1+absf(man)*2.2+(.6 if gr else 0.0)+(.45 if air else 0.0)+psl*.7,0,1)*.72
	for q_ in ["L","R"]: var kk=1.0 if q_=="L" else -1.0; var sh=rig.bone_t("uarm"+q_).origin; var wb=sin(clock*(5.3 if manb>.4 or gr else 2.4)+kk)*(.05+manb*.12); rig.ik("uarm"+q_,sh+Vector3(.42*kk,-.14+wb*kk+lean*.35*kk+(.10 if air else 0.0),.10-.05*kk),Vector3(.1*kk,-1,-.5),bal,null); rig.grip(q_,"relax",.7)
	if grab>.02: var gs=["R","L","L"][grabk]; var gz=[.02,.0,.34][grabk]*sw; var gx=(-.12 if gs=="R" else .12)*sw; var bt=board.global_transform; rig.hip.y-=.0; rig.ik("uarm"+gs,L2(bt*Vector3(gx,.10,gz)),Vector3(.6 if gs=="L" else -.6,-.4,-.4),grab,null); rig.grip(gs,"bar",grab)
	_clear(false,true); rig.commit(dt)
func _loose(dt): # tabla suelta tras una caida
	if loose.is_empty(): return
	loose.t+=dt; loose.v.y-=G*dt; var p:Vector3=loose.p.origin; var np=p+loose.v*dt; var h=ray(p,np+loose.v.normalized()*.08)
	if h: loose.v=loose.v.bounce(h.normal)*Vector3(.62,.38,.62); loose.w*=.55; np=h.position+h.normal*.08; if loose.v.length()>1.0: fx.emit("ollie",np,.25)
	loose.p.origin=np; var a:Vector3=loose.w*dt; if a.length()>.0001: loose.p.basis=(Basis(a.normalized(),a.length())*loose.p.basis).orthonormalized()
	if loose.v.length()<.8: loose.p.basis=loose.p.basis.slerp(Basis(Vector3.UP,loose.p.basis.get_euler().y),1-exp(-8*dt)); loose.w*=.8
	board.global_transform=loose.p; if loose.t>1.7 or veh==1: loose={}; fx.emit("grab",global_position+Vector3.UP,.3)
# --- bici: pedales, cadena, manos en los puños y peso del cuerpo
func _an_bike(dt):
	var f=fwd().slide(fn).normalized(); var x=fn.cross(f).normalized(); var ped=ax*clampf(1.0-spd/9.5,.15,1.0); var ln=lean+sin(crank)*.075*ped+.05*sin(clock*3.1)*clampf(absf(th),0,1); var hop=(ss(0,.16,hopk)*ss(.5,.22,hopk)*.42-ss(.40,.62,hopk)*ss(1,.75,hopk)*.16) if hopk>0 else 0.0; var pit=th+hop
	var B0=Basis(x,fn,f)*Basis(Vector3.UP,drift)*Basis(Vector3(0,0,1),ln+tab*.95)*Basis(Vector3.UP,-tab*.35); var pv=Vector3(0,.0,-.45) if pit>=0 else Vector3(0,.0,.60); var B=B0*Basis(Vector3.RIGHT,-pit); var P=global_position+B0*pv-B*pv+(Vector3.UP*.10*tab)
	var FB=B*Basis(Vector3.UP,whip*0.0) if whip<=0 else B; bikeN.global_transform=Transform3D(FB,P)
	var sa=steer*lerpf(.62,.24,clampf(spd/9,0,1))-drift*.8+(ss(0,1,bar)*TAU if bar>0 else 0.0); bparts.fork.transform=Transform3D(Basis(Vector3(0,.945,-.327).normalized(),sa),w.piv("bfork")); bparts.wf.rotation.x=wheelrot*(1.0 if pit<.1 else 1.0); bparts.wr.rotation.x=wheelrot; bparts.crank.rotation.x=crank
	if whip>0: # el cuadro gira alrededor de la direccion y el manubrio se queda
		var wa=ss(0,1,whip)*TAU; var px=w.piv("bfork"); var axs=Vector3(0,.945,-.327).normalized(); var R=Basis(axs,wa); bikeN.global_transform=Transform3D(B*R,P+B*(px-R*px)); bparts.fork.transform=Transform3D(Basis(axs,-wa+sa),px)
	var pc=Vector3(0,.29,-.03); var pr=pc+Vector3(-.13,-.165*cos(crank),-.165*sin(crank)); var pl=pc+Vector3(.13,.165*cos(crank),.165*sin(crank)); bparts.pr.position=pr; bparts.pl.position=pl
	vis.global_transform=Transform3D(B0*Basis(Vector3.RIGHT,-pit*.72),global_position+B0*pv-B0*Basis(Vector3.RIGHT,-pit*.72)*pv+(Vector3.UP*.06*tab)); if rig.clip!="idle": rig.play("idle",.25,.7,false,true)
	var stnd=ss(.35,.9,ax)*ss(10.5,6.5,spd); if not is_on_floor() or hopk>0 or absf(th)>.2 or drift!=0 and absf(drift)>.15: stnd=1.0
	ay=lerpf(ay,stnd,1-exp(-5*dt)); rig.advance(dt)
	# el cuerpo pesa: se echa atras en el caballito, adelante en la delantera y al frenar, se balancea al pedalear
	var back=clampf(th,0,1.1)*.24+clampf(-th,0,1)*.30-bmp*.5; rig.hip=Vector3(sin(crank)*.055*ay*ped-lean*.05,.02+.10*ay+sus*.9-.10*tab-.05*absf(th)+(.10*sin(clampf(hopk,0,1)*PI) if hopk>0 else 0.0),-.205+.185*ay-back)
	var tuck=.46+.10*ay-clampf(th,0,1)*.40+clampf(-th,0,1)*.25; rig.L[0]=Quaternion.from_euler(Vector3(tuck,sin(crank)*.06*ped,-ln*.45+sin(crank)*.05*ped)); rig.L[rig.id.spine]=Quaternion.from_euler(Vector3(.20-sus*.7,sin(crank)*-.05*ped,0)); rig.L[rig.id.chest]=Quaternion.from_euler(Vector3(.14-sus*.5,steer*.16,0)); rig.L[rig.id.uchest]=Quaternion.from_euler(Vector3(.08,steer*.14,-ln*.15)); rig.L[rig.id.neck]=Quaternion.from_euler(Vector3(-.36+clampf(th,0,1)*.45-clampf(-th,0,1)*.35,steer*.22+drift*-.3,0)); rig.L[rig.id.head]=Quaternion.from_euler(Vector3(-.36+clampf(th,0,1)*.30,steer*.30,ln*.55))
	rig.springs(dt,Vector3(0,velocity.y*.4,spd)); rig.fk(); var BG=bikeN.global_transform; var FG=bparts.fork.global_transform; var pf=w.piv("bfork"); var foot_off=ss(0,.18,whip)*ss(1,.80,whip) if whip>0 else 0.0; var hand_off=ss(0,.15,bar)*ss(1,.82,bar) if bar>0 else 0.0
	for s in ["L","R"]:
		var kk=1.0 if s=="L" else -1.0; var gp:Vector3=FG*(Vector3(.245*kk,.945,.430)-pf); var bx=FG.basis.x*kk; var fw=(FG.basis*Vector3(0,-.42,1)).normalized(); var hp=gp-fw*.082+FG.basis.y*.030; var hw=1.0-hand_off
		if hw>.02: rig.ik("uarm"+s,L2(hp),Vector3(.9*kk,-.7,-.5),hw,rig.hand_q(s,Ld(fw),Ld(-bx)))
		rig.grip(s,"bar",hw)
		var pd:Vector3=BG*(pl if s=="L" else pr); var ang=.22*sin(crank+(0.0 if s=="L" else PI))+(.18 if spd>1 and ax<.2 else 0.0); var tgt=pd+BG.basis.y*.110-BG.basis.z*.055; if foot_off>0: tgt=tgt.lerp(rig.bone_w("hips").origin+vis.global_basis*Vector3(.13*kk,-.55,.12),foot_off)
		var kn=.14+.55*clampf(-ln*kk*signf(1.0),0,.6) # rodilla abierta hacia el lado de la curva
		rig.ik("thigh"+s,L2(tgt),Vector3(kn*kk,.1,1),1.0,Quaternion((rig.global_basis.inverse()*(BG.basis if foot_off<=0 else B)*Basis(Vector3.RIGHT,ang)).orthonormalized()))
	_board_on_back(); _clear(true,true); rig.commit(dt)
# --- pintar: brazo al objetivo, indice en la valvula, agitar, cambiar cap
func _an_paint(dt):
	if spd>.35: rig.play("strut",.2,spd/1.15)
	else: rig.play("idle",.25)
	rig.advance(dt); var tl=L2(pt.target); var hgt=tl.y; var lo=ss(1.05,.35,hgt); var hi=ss(1.7,2.25,hgt); ax=lerpf(ax,lo,1-exp(-8*dt)); rig.hip.y-=.36*ax; rig.hip.z-=.10*ax; rig.add_rot("hips",Vector3(.34*ax,0,0)); rig.add_rot("spine",Vector3(.10*ax-.08*hi,-.12,0)); rig.add_rot("uchest",Vector3(0,-.14,0)); rig.add_rot("neck",Vector3(clampf(-(hgt-1.5)*.4,-.4,.35),clampf(tl.x*-.0+tl.x*.4,-.4,.4),0)); rig.springs(dt,velocity.rotated(Vector3.UP,-yaw)); rig.fk(); _feet_ground(dt)
	var n:Vector3=pt.n; var u=Vector3.UP; var t=u.cross(-n); var tool:String=pt.tool; var T:Vector3=pt.target; var sh=rig.bone_w("uarmR").origin
	var gap=.235 if tool=="can" else .10; var hp=T+n*(gap+float(pt.get("dist",.0))); var axd=-n; var zd=u; var d=hp-sh; if d.length()>.50: hp=sh+d.limit_length(.50); axd=(T-hp).normalized()
	var shk:float=pt.shake; var cpk:float=pt.capk; var rest=rig.global_transform*Vector3(-.17,1.20,.34)
	var asd:float=pt.get("aside",0.0); if asd>0: hp=hp.lerp(rig.global_transform*Vector3(-.27,.98,.20),asd); axd=axd.lerp((rig.global_basis.z*.9-u*.35).normalized(),asd).normalized()
	if shk>0: hp=hp.lerp(rest+u*sin(clock*TAU*5.6)*.075+n*0,shk); axd=axd.lerp(rig.global_basis.z,shk).normalized(); zd=(u+t*sin(clock*TAU*5.6)*.25).normalized()
	if cpk>0: hp=hp.lerp(rig.global_transform*Vector3(-.10,1.22,.32),ss(0,.25,cpk)*ss(1,.8,cpk)); axd=axd.lerp((rig.global_basis.z+rig.global_basis.x*.6).normalized(),ss(0,.25,cpk)*ss(1,.8,cpk)).normalized()
	var hqR=rig.hand_q("R",Ld(axd),Ld(zd))
	if tool!="can": hqR=rig.hand_q("R",Ld((axd*.75-u*.10-t*.35).normalized()),Ld((u*.7-axd*-.6).normalized()))
	rig.ik("uarmR",L2(hp),Vector3(-.75,-.8,-.25),1.0,hqR)
	if tool=="can": rig.grip("R","can",1.0,"press",pt.press)
	else: rig.grip("R","pen" if tool=="marker" else "bar",1.0)
	var it=hand_items.get(tool); if it:
		var h=rig.bone_w("handR"); var A=rig.ax("R"); var Pm=rig.palm("R")
		if tool=="can": var c=h*(A*.106+Pm*.049+Vector3(0,0,-.068)); it.global_transform=Transform3D(Basis(h.basis*(Vector3(0,0,1).cross(A)),h.basis*Vector3(0,0,1),h.basis*A).orthonormalized(),c)
		elif tool=="marker": var tp=h*(A*.118+Pm*.040+Vector3(0,0,.030)); var dr=(h.basis*(A*.80+Pm*.42+Vector3(0,0,-.10))).normalized(); it.global_transform=Transform3D(rig.frame(dr,h.basis*Vector3(0,0,1)).orthonormalized(),tp)
		else: var c=h*(A*.090+Pm*.036); var dr=(h.basis*A).normalized(); it.global_transform=Transform3D(rig.frame(dr,h.basis*Vector3(0,0,1)).orthonormalized(),c+dr*.02)
	# izquierda: apoyo / mano que cambia el cap
	if cpk>0 and it: var tp:Vector3=it.global_transform*Vector3(0,.105,0); var go=ss(.0,.28,cpk)*ss(1.0,.80,cpk); var away=sin(clampf((cpk-.34)/.32,0,1)*PI); tp+=rig.global_basis*Vector3(.13,-.16,-.10)*away; rig.ik("uarmL",L2(tp+rig.global_basis*Vector3(.055,.045,-.085)),Vector3(.8,-.8,-.2),go,rig.hand_q("L",Vector3(-.45,-.35,.8),Vector3(-.6,.7,.1))); rig.grip("L","pinch",go)
	else: rig.grip("L","relax",.8)
	_clear(true,true); rig.commit(dt)
func _an_sketch(dt): # blackbook abierto en el antebrazo, dibuja con marcador
	rig.play("idle",.3,.7); rig.advance(dt); rig.add_rot("neck",Vector3(.28,.10,0)); rig.add_rot("head",Vector3(.24,.08,0)); rig.springs(dt,Vector3.ZERO); rig.fk(); _feet_ground(dt)
	var bk=hand_items.book; var o=ss(.15,.7,tst); var c=rig.global_transform*Vector3(.02,1.14,.33); var B=rig.global_basis*Basis(Vector3.RIGHT,.62); bk.global_transform=Transform3D(B,c); bk.get_child(0).rotation.z=lerpf(1.52,.10,o)*-1.0; bk.get_child(1).rotation.z=lerpf(1.52,.10,o)
	rig.ik("uarmL",L2(bk.global_transform*Vector3(.03,-.075,-.11)),Vector3(.9,-.7,-.4),1.0,rig.hand_q("L",Ld(B*Vector3(-.35,-.05,.95)),Ld(B*Vector3(-.9,0,-.3)))); rig.grip("L","flat",.8)
	var pn:Vector2=pt.get("pen",Vector2(sin(clock*2.3)*.4,cos(clock*1.9)*.4)); var tip:Vector3=bk.global_transform*Vector3(-.075-pn.x*.055,.014,pn.y*.07); var it=hand_items.marker; var dr=(B*Vector3(.25,-.85,.35)).normalized(); it.global_transform=Transform3D(rig.frame(dr,B.z).orthonormalized(),tip-dr*.066)
	rig.ik("uarmR",L2(tip-dr*.085-rig.global_basis.z*.075+rig.global_basis*Vector3(-.05,.035,0)),Vector3(-.9,-.6,-.4),1.0,rig.hand_q("R",Vector3(.45,-.45,.75),Vector3(.55,.75,.2))); rig.grip("R","pen",1.0); _clear(true,true); rig.commit(dt)
