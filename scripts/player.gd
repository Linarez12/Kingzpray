class_name Player extends CharacterBody3D
# Control de Kai: pie / parkour / skate / bici / pintar. Todo contacto se calcula contra las colisiones reales.
signal trick(name:String,pts:int)
signal fx(kind:String,pos:Vector3,power:float)
enum {GROUND,AIR,SLIDE,MOVE,HANG,WALLRUN,LADDER,PAINT,SIT,SKETCH}
const R:=.30; const H:=1.72; const G:=19.0; const WALK:=1.55; const JOG:=4.3; const RUN:=7.4; const JUMP:=6.7
const COYOTE:=.12; const BUFFER:=.14
var w:World; var rig:KaiRig; var vis:Node3D; var cap:CapsuleShape3D; var capn:CollisionShape3D; var sF:CollisionShape3D; var sB:CollisionShape3D; var sM:CollisionShape3D
var st:int=AIR; var veh:=0 # 0 pie 1 skate 2 bici
var inp:={move=Vector2.ZERO,jump=false,jumph=false,act=false,crouch=false,crouchh=false,trick=false,walk=false,brake=false}
var camyaw:=0.0; var yaw:=0.0; var spd:=0.0; var coy:=0.0; var buf:=0.0; var airt:=0.0; var fallv:=0.0; var runt:=0.0; var tst:=0.0; var lean:=0.0; var flow:=0.0; var bumpT:=0.0
var mv:={}; var hang:={}; var wr:={}; var lad:={}; var seat=[]; var lastwall:=-9.0; var wallN:=Vector3.ZERO; var clock:=0.0; var stepoff:=0.0
var fn:=Vector3.UP; var ax:=0.0; var ay:=0.0
# skate / bici
var board:Node3D; var bwheels:=[]; var bikeN:Node3D; var bparts:={}; var grind:={}; var push:=0.0; var flip:=0.0; var flipk:=0; var steer:=0.0; var crank:=0.0; var wheelrot:=0.0; var mount:=1.0; var ollie:=0.0; var hopk:=0.0
# pintar (lo llena paint.gd)
var pt:={on=false,target=Vector3.ZERO,n=Vector3.FORWARD,press=0.0,shake=0.0,tool="can",capk=0.0}
var hand_items:={}; var space:PhysicsDirectSpaceState3D; var q:PhysicsRayQueryParameters3D; var footlast:=[0.0,0.0]; var penfix:=0; var vspd:=0.0; var shv:=Vector3.ZERO
func setup(world:World,sp:Vector3):
	w=world; collision_layer=2; collision_mask=5; floor_max_angle=deg_to_rad(50); floor_snap_length=.32; safe_margin=.02; max_slides=6; position=sp
	cap=CapsuleShape3D.new(); cap.radius=R; cap.height=H; capn=CollisionShape3D.new(); capn.shape=cap; capn.position.y=H/2; add_child(capn)
	sF=CollisionShape3D.new(); sF.shape=SphereShape3D.new(); sB=CollisionShape3D.new(); sB.shape=SphereShape3D.new(); add_child(sF); add_child(sB); sF.disabled=true; sB.disabled=true; sM=CollisionShape3D.new(); sM.shape=SphereShape3D.new(); sM.shape.radius=.24; sM.position=Vector3(0,.42,.05); add_child(sM); sM.disabled=true
	vis=Node3D.new(); add_child(vis); rig=KaiRig.new(); vis.add_child(rig); rig.build(w.toon(1))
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
	yaw=atan2(-o.n.x,-o.n.z) if kind!="vault" else yaw; set_state(MOVE); add_flow(.18); trick.emit({vault="VAULT",mount="SUBIDA",climb="ESCALADA"}[kind],{vault=60,mount=40,climb=80}[kind]); fx.emit("grab",o.edge,.5)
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
	buf=BUFFER if inp.jump else maxf(0,buf-dt); flow=maxf(0,flow-dt*.05)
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
		SIT,SKETCH: velocity=Vector3.ZERO; if (inp.move.length()>.5 or inp.jump) and st==SIT and tst>.5: _unsit()
	_guard(dt)
	stepoff=lerpf(stepoff,0.0,1-exp(-16*dt)); _animate(dt)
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
	var tgt=0.0; if m>.08: tgt=WALK if (inp.walk or m<.5) else lerpf(JOG,RUN,ss(.25,1.1,runt))*(1.0+.08*flow)
	if st==SLIDE:
		var hv=Vector3(velocity.x,0,velocity.z); hv=hv.move_toward(Vector3.ZERO,dt*4.2); velocity.x=hv.x; velocity.z=hv.z; velocity.y-=G*dt; spd=hv.length()
		cap.height=.86; capn.position.y=.43
		if (spd<2.2 or tst>.95 or buf>0) and free_at(global_position): set_state(GROUND); rig.play("jog",.2); cap.height=H; capn.position.y=H/2; if buf>0: _jump()
		_go(dt); return
	var acc=26.0 if on else 9.0; var hv=Vector3(velocity.x,0,velocity.z)
	if d!=Vector3.ZERO:
		var ty=atan2(d.x,d.z); var tr=lerpf(15.0,8.0,clampf(hv.length()/RUN,0,1)) if on else 4.0; yaw=lerp_angle(yaw,ty,1-exp(-tr*dt)); lean=lerpf(lean,clampf(angle_difference(yaw,ty)*hv.length()*.06,-.22,.22),1-exp(-8*dt))
		hv=hv.move_toward(d*tgt,acc*dt*(1.6 if hv.dot(d)<0 else 1.0)) if on else hv.move_toward(d*maxf(tgt,hv.length()),acc*dt)
	else: lean=lerpf(lean,0,1-exp(-8*dt)); hv=hv.move_toward(Vector3.ZERO,(22.0 if on else 1.5)*dt)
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
			buf=0; velocity=o.n*-.4+Vector3.UP*8.1; yaw=atan2(-o.n.x,-o.n.z); set_state(AIR); wr={up=true}; rig.play("sprint",.08,1.3); trick.emit("WALL CLIMB",50); fx.emit("step",global_position,.8)
		if on and st==GROUND and not lad_near().is_empty() and d.dot(-lad_near().n)>.6: lad=lad_near(); set_state(LADDER); return
		if not on and airt>.05 and velocity.y>-7 and spd>3.6 and clock-lastwall>.35 and not wr.get("up",false): _try_wallrun(d); if st==WALLRUN: return
	if buf>0 and coy>0: _jump()
	if inp.crouch and on and spd>4.0: set_state(SLIDE); rig.play("slidein",.12,2.0); trick.emit("SLIDE",30); fx.emit("slide",global_position,.6)
	if on: _step_up(dt,hv)
	_go(dt)
func _go(dt):
	var v0=velocity; var p0=global_position; move_and_slide(); var hv=Vector2(v0.x,v0.z).length(); var rd=global_position-p0; vspd=lerpf(vspd,Vector2(rd.x,rd.z).length()/dt,1-exp(-18*dt))
	if is_on_wall() and hv>5.2 and bumpT<=0: var n=get_wall_normal(); if Vector3(v0.x,0,v0.z).normalized().dot(-n)>.75: bumpT=.6; spd*=.3; velocity.x*=.3; velocity.z*=.3; runt=0; fx.emit("bump",global_position+Vector3.UP,.5)
	_orient()
func _jump():
	buf=0; coy=0; velocity.y=JUMP; set_state(AIR); fallv=0; wr={}; rig.play("jump",.06,1.7,true); rig.ct=.30; fx.emit("jump",global_position,.3)
func _land():
	set_state(GROUND); wr={}; var v=-fallv; fallv=0.0; fx.emit("land",global_position,clampf(v/14.0,.12,1.0))
	if v>10.5 and spd>2.0: rig.play("roll",.05,1.55,true); add_flow(.1); trick.emit("ROLL",70)
	elif v>12: rig.play("nland",.05,1.2,true); velocity.x*=.2; velocity.z*=.2
	elif spd<1.5 and v>3: rig.play("land",.08,1.9,true); rig.ct=.12
func _grab(o):
	var hp=o.edge+o.n*(R+.05); hp.y=o.top-1.92
	if not free_at(hp,R-.05,1.75): return
	hang={o=o}; velocity=Vector3.ZERO; yaw=atan2(-o.n.x,-o.n.z); set_state(HANG); fx.emit("grab",o.edge,.4)
func _hang(dt):
	var o=hang.o; var P=o.edge+o.n*(R+.05); P.y=o.top-1.92; global_position=global_position.lerp(P,1-exp(-18*dt)); velocity=Vector3.ZERO; var ws=wish(); var up=ws.dot(-o.n); var t=Vector3.UP.cross(o.n)
	if tst>.15 and (up>.5 or buf>0) and up>-.3:
		var s=o.edge-o.n*(R+.10); s.y=o.top+.02; if free_at(s): o.sp=s; o.h=o.top-global_position.y; buf=0; start_move("climb",o); return
	if buf>0 and up<=-.3: buf=0; lastwall=clock; velocity=o.n*5.0+Vector3.UP*6.0; yaw=atan2(o.n.x,o.n.z); set_state(AIR); rig.play("jump",.08,1.6,true); trick.emit("WALL KICK",60); return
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
		wr={n=n,s=s,d=al}; velocity=al*maxf(hv.length(),6.2)+Vector3.UP*maxf(velocity.y,1.9); set_state(WALLRUN); rig.play("sprint",.12,1.25); trick.emit("WALL RUN",90); add_flow(.2); return
func _wallrun(dt):
	var n:Vector3=wr.n; velocity.y-=G*dt*(.22 if tst<.75 else .7); var hv=wr.d*maxf(Vector3(velocity.x,0,velocity.z).length()-dt*.6,5.0); velocity=Vector3(hv.x,velocity.y,hv.z)-n*1.2; yaw=lerp_angle(yaw,atan2(wr.d.x,wr.d.z),1-exp(-14*dt)); spd=hv.length()
	if buf>0: buf=0; lastwall=clock; velocity=n*5.4+wr.d*spd*.72+Vector3.UP*6.6; yaw=atan2(velocity.x,velocity.z); set_state(AIR); fallv=0; rig.play("jump",.06,1.6,true); rig.ct=.3; trick.emit("WALL KICK",80); fx.emit("jump",global_position,.4); return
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
		velocity=Vector3(hv.x,-1,hv.z); spd=hv.length(); fallv=0; coy=COYOTE; set_state(AIR if mv.k=="vault" and mv.e.y<mv.o.top-1.6 else GROUND); rig.play("jog" if spd>2 else "idle",.16); rig.ct=.2
func _ladder(dt):
	var u:float=clampf(wish().dot(-lad.n)*1.6,-1,1); var P=lad.b+lad.n*(R+.26); global_position.x=lerpf(global_position.x,P.x,1-exp(-16*dt)); global_position.z=lerpf(global_position.z,P.z,1-exp(-16*dt)); yaw=lerp_angle(yaw,atan2(-lad.n.x,-lad.n.z),1-exp(-16*dt))
	global_position.y+=u*dt*3.1; velocity=Vector3(0,u*3.1,0); _orient(); var y=global_position.y-lad.b.y
	if y>lad.h-1.25 and u>0: var e=Vector3(lad.b.x,lad.b.y+lad.h,lad.b.z); var s=e-lad.n*(R+.12); s.y+=.03; if free_at(s): start_move("climb",{n=lad.n,edge=e,top=e.y,h=1.4,sp=s}); return
	if y<.02 and u<0: global_position.y=lad.b.y+.02; set_state(GROUND); return
	if buf>0: buf=0; lastwall=clock; velocity=lad.n*4.5+Vector3.UP*4.5; yaw=atan2(lad.n.x,lad.n.z); set_state(AIR); rig.play("jump",.08,1.6,true)
func _paintmove(dt):
	var t:Vector3=pt.stand-global_position; t.y=0; var v=t*7.0; v=v.limit_length(3.2); velocity=Vector3(v.x,velocity.y-G*dt if not is_on_floor() else -.4,v.z); yaw=lerp_angle(yaw,atan2(-pt.n.x,-pt.n.z),1-exp(-9*dt)); spd=v.length(); _step_up(dt,v); move_and_slide(); _orient()
func sit(s): seat=s; set_state(SIT); velocity=Vector3.ZERO; yaw=s[3]; seat=s; hang.back=global_position; global_position=Vector3(s[0],s[1],s[2])+Vector3(sin(yaw),0,cos(yaw))*.05; capn.disabled=true; _orient(); rig.play("sit",.35)
func _unsit(): capn.disabled=false; var p=Vector3(seat[0],seat[1],seat[2])+Vector3(sin(yaw),0,cos(yaw))*.75; global_position=p+Vector3.UP*.05 if free_at(p) else hang.back; set_state(GROUND); rig.play("idle",.3)
# ------------------------------------------------- SKATE
func _skate(dt):
	var on=is_on_floor(); var ws=wish(); var m=minf(ws.length(),1.0); cap.height=H-.10; capn.position.y=.10+(H-.10)/2; push=maxf(0,push-dt)
	if not grind.is_empty(): _grind(dt); return
	var v=velocity
	if on:
		fn=fn.lerp(get_floor_normal(),1-exp(-22*dt)).normalized(); coy=COYOTE; if st==AIR: _skland()
		airt=0; var f=fwd().slide(fn).normalized(); v+=(Vector3.DOWN*G).slide(fn)*dt*.92; var s=v.dot(f); var latv=(v-f*s).slide(fn); v=f*s+latv*exp(-14*dt) # llantas: agarre lateral
		if m>.12:
			var ty=atan2(ws.x,ws.z); if s<-.4: ty+=PI
			var df=angle_difference(yaw,ty); steer=lerpf(steer,clampf(df*1.6,-1,1),1-exp(-8*dt)); var ny=yaw+steer*dt*lerpf(4.2,1.9,clampf(absf(s)/9.0,0,1)); if _turn_ok(ny): var dy=ny-yaw; yaw=ny; v=v.rotated(fn,dy)
			if absf(df)<1.2 and push<=0 and s<8.2 and fn.y>.95: push=.86; fx.emit("push",global_position,.4)
			if push>.28 and push<.62: v+=f*dt*(9.5+3.0*flow)*signf(s+.01)
			if absf(df)>2.4 and absf(s)<1.2: yaw=lerp_angle(yaw,ty,1-exp(-6*dt)) if _turn_ok(lerp_angle(yaw,ty,1-exp(-6*dt))) else yaw
		else: steer=lerpf(steer,0,1-exp(-6*dt))
		v-=v*dt*.10; if inp.crouchh: v=v.move_toward(Vector3.ZERO,dt*11)
		if m<.12 and v.length()<.35 and fn.y>.98: v=Vector3.ZERO
		if buf>0: buf=0; ollie=.001; v+=Vector3.UP*5.9; set_state(AIR); on=false; airt=.01; fx.emit("ollie",global_position,.6); trick.emit("OLLIE",40); floor_snap_length=0
	else:
		airt+=dt; coy-=dt; v.y-=G*.86*dt; if airt>.08: floor_snap_length=.35 if v.y<=0 else 0.0
		if st==GROUND and airt>.06: set_state(AIR)
		fn=fn.lerp(Vector3.UP,1-exp(-3.2*dt)).normalized(); if m>.2: var ty=atan2(ws.x,ws.z); var ny=yaw+clampf(angle_difference(yaw,ty),-1,1)*dt*3.0; if _turn_ok(ny): yaw=ny
		if (inp.trick or buf>0) and flip<=0 and airt>.07: buf=0; flip=.001; flipk=randi()%3; trick.emit(["KICKFLIP","HEELFLIP","360 FLIP"][flipk],[150,150,260][flipk])
		if v.y<1.5: _rail_check(v)
	if flip>0: flip+=dt/.44; if flip>=1: flip=0
	if ollie>0: ollie+=dt/.5; if ollie>=1: ollie=0
	velocity=v; if on: _step_small(dt)
	var hb=velocity; move_and_slide(); if is_on_wall() and hb.length()>4.5 and bumpT<=0 and Vector3(hb.x,0,hb.z).normalized().dot(-get_wall_normal())>.7: bumpT=.5; velocity=hb.bounce(get_wall_normal())*.22; fx.emit("bump",global_position+Vector3.UP*.4,.6)
	spd=velocity.length(); wheelrot+=velocity.dot(fwd())*dt/.030; _orient()
func _step_small(dt): # sube bordes de acera pequeños
	var hv=Vector3(velocity.x,0,velocity.z); if hv.length()<.4: return
	_step_up(dt,hv)
func _skland():
	set_state(GROUND); fx.emit("skland",global_position,clampf(-velocity.y/10,.2,1)); if airt>.5: add_flow(.15); trick.emit("AIRE %.1fs"%airt,int(airt*120))
	if flip>.0 and flip<.75: velocity*=.75
	flip=0
func _rail_check(v:Vector3):
	for r in w.data.rails:
		var a=Vector3(r[0],r[1],r[2]); var b=Vector3(r[3],r[4],r[5]); var d=(b-a); var L=d.length(); d/=L; var p=global_position; var t=clampf((p-a).dot(d),0,L); var c=a+d*t
		if t<.05 or t>L-.05: continue
		var dl=p-c; if Vector2(dl.x,dl.z).length()<.55 and dl.y>-.25 and dl.y<.45 and Vector3(v.x,0,v.z).length()>1.8 and absf(Vector3(v.x,0,v.z).normalized().dot(d))>.45:
			var s=signf(v.dot(d)); grind={a=a,d=d,L=L,t=t,s=s,v=maxf(Vector3(v.x,0,v.z).length(),3.4)}; flip=0; set_state(AIR); trick.emit(["50-50","BOARDSLIDE","NOSEGRIND"][randi()%3],200); add_flow(.2); fx.emit("grind",c,.7); return
func _grind(dt):
	grind.t+=grind.s*grind.v*dt; grind.v=maxf(grind.v-dt*.5-grind.d.y*grind.s*9*dt,1.5); var c:Vector3=grind.a+grind.d*clampf(grind.t,0,grind.L); var dir=grind.d*grind.s; yaw=lerp_angle(yaw,atan2(dir.x,dir.z),1-exp(-14*dt))
	var tg=c+Vector3.UP*.02; var nx=global_position.lerp(tg,1-exp(-22*dt)); velocity=(nx-global_position)/dt; global_position=nx; fn=Vector3.UP; spd=grind.v; _orient(); fx.emit("spark",c,.5)
	var ahead=ray(global_position+Vector3.UP*.6,global_position+Vector3.UP*.6+dir*(R+.25))
	if buf>0 or grind.t<=0 or grind.t>=grind.L or ahead:
		var j=5.4 if buf>0 else 1.6; velocity=dir*grind.v*(0.2 if ahead else 1.0)+Vector3.UP*j; if buf>0: ollie=.001; trick.emit("POP OUT",60)
		buf=0; grind={}; set_state(AIR); airt=.1; floor_snap_length=0
# ------------------------------------------------- BICI
func _bike(dt):
	var on=is_on_floor(); var ws=wish(); var m=minf(ws.length(),1.0); cap.height=1.36; capn.position.y=.46+.68; var v=velocity
	if on:
		fn=fn.lerp(get_floor_normal(),1-exp(-16*dt)).normalized(); if st==AIR: set_state(GROUND); fx.emit("skland",global_position,clampf(airt,.2,1)); if airt>.55: trick.emit("AIRE %.1fs"%airt,int(airt*110))
		airt=0; coy=COYOTE; var f=fwd().slide(fn).normalized(); v+=(Vector3.DOWN*G).slide(fn)*dt*.8; var s=v.dot(f)
		if m>.12:
			var df=angle_difference(yaw,atan2(ws.x,ws.z)); steer=lerpf(steer,clampf(df*1.3,-1,1),1-exp(-7*dt)); var back=absf(df)>2.35 and s<1.5
			if back: s=move_toward(s,-1.6,dt*5); steer=lerpf(steer,-signf(df)*.9,1-exp(-5*dt))
			elif absf(df)<2.2: s+=dt*(8.0 if s<5 else 4.6)*m*clampf(1.0-s/(11.2+flow),0,1)*cos(minf(absf(df),1.2)); ax=lerpf(ax,1.0,1-exp(-5*dt))
			var wa=steer*lerpf(.62,.20,clampf(absf(s)/10,0,1)); var ny=yaw+tan(wa)*(s if absf(s)>.8 else .8*signf(s+.001))/1.05*dt; 
			if _turn_ok(ny): yaw=ny
			else: s*=.90
		else: steer=lerpf(steer,0,1-exp(-6*dt)); s=move_toward(s,0,dt*.7); ax=lerpf(ax,0.0,1-exp(-5*dt))
		if inp.crouchh: s=move_toward(s,0,dt*13)
		f=fwd().slide(fn).normalized(); v=f*s
		if buf>0: buf=0; v+=Vector3.UP*5.6; hopk=.001; set_state(AIR); on=false; floor_snap_length=0; airt=.01; trick.emit("BUNNY HOP",50); fx.emit("ollie",global_position,.4)
	else:
		airt+=dt; coy-=dt; v.y-=G*.9*dt; fn=fn.lerp(Vector3.UP,1-exp(-2.5*dt)).normalized(); if airt>.08: floor_snap_length=.35 if v.y<=0 else 0.0
		if st==GROUND and airt>.06: set_state(AIR)
	if hopk>0: hopk+=dt/.6; if hopk>=1: hopk=0
	velocity=v; if on: _step_small(dt)
	var hb=velocity; move_and_slide(); if is_on_wall() and hb.length()>4.5 and bumpT<=0 and Vector3(hb.x,0,hb.z).normalized().dot(-get_wall_normal())>.6: bumpT=.6; velocity*=.25; fx.emit("bump",global_position+Vector3.UP*.5,.7)
	var fs=velocity.dot(fwd()); spd=velocity.length(); wheelrot+=fs*dt/.33; crank+=fs*dt/.33*.36*(1.0 if ax>.25 else 0.0); lean=lerpf(lean,clampf(-steer*fs*.075,-.52,.52) if on else 0.0,1-exp(-7*dt)); _orient()
# ================================================= ANIMACION + IK
func _loco(dt):
	var c=rig.clip; if c in ["roll","nland","land","jump","slideout","climb"] and not rig.done() and st==GROUND and not (c=="land" and spd>1.2): return
	if st==AIR:
		if c=="jump" and rig.done(): rig.play("air",.2)
		return
	if st==SLIDE:
		if c=="slidein" and rig.done(): rig.play("slide",.1)
		return
	var spd=minf(spd,vspd+.4) if is_on_wall() else self.spd
	if spd<.25: rig.play("idle",.22)
	elif spd<2.6: rig.play("walk",.18,spd/1.42)
	elif spd<5.6: rig.play("jog",.18,spd/5.3)
	else: rig.play("sprint",.20,spd/6.9)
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
		rig.advance(dt); 
		if st==GROUND: rig.add_rot("spine",Vector3(0,0,-lean*.5)); rig.add_rot("hips",Vector3(0,0,-lean*.6))
		rig.springs(dt,gv.rotated(Vector3.UP,-yaw)); rig.fk()
		if st==SIT: var by=.46-.10; rig.hip.y+=0.0
		if st==SLIDE:
			var lo=0.0
			for b in ["shinL","shinR","hips","footL","footR","handL","handR"]: lo=maxf(lo,global_position.y+.085-rig.bone_w(b).origin.y)
			rig.position.y+=minf(lo,.3)
		if st==AIR and wr.get("up",false): _feet_wall(-fwd())
		if st==GROUND: _feet_ground(dt)
		if spd>5.5 and st==GROUND: rig.expr="neutral"
		_grip_idle(); _clear(); rig.commit(dt)
	_foot_fx()
func _grip_idle(): pass
func L2(p:Vector3)->Vector3: return rig.global_transform.affine_inverse()*p # mundo -> rig
func Ld(d:Vector3)->Vector3: return rig.global_basis.inverse()*d
func _board_on_back(): var t=rig.bone_t("pack"); board.global_transform=rig.global_transform*t*Transform3D(Basis(Vector3(0,0,1),.32)*Basis(Vector3(1,0,0),PI/2),Vector3(0,-.16,-.245))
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
		if rig.clip!="nair": rig.play("nair",.10)
		rig.advance(dt); var a=sin(clampf(k*1.15,0,1)*PI); rig.hip+=Vector3(0,-.10*a,0); rig.add_rot("hips",Vector3(.42*a,0,-.42*a*mv.side)); rig.add_rot("head",Vector3(-.35*a,0,.2*a*mv.side)); rig.springs(dt,Vector3(0,2,5)); rig.fk()
		var s="L" if mv.side>0 else "R"; var kk=1.0 if s=="L" else -1.0; var t=Vector3.UP.cross(-n); var sh=rig.bone_w("uarm"+s).origin; var hp=o.edge+t*((sh-o.edge).dot(t)+.10*kk)-n*minf(.12,o.get("thick",.3)*.5)+Vector3.UP*.04; var wt=ss(.10,.28,k)*ss(.80,.60,k)
		rig.ik("uarm"+s,L2(hp),Vector3(.8*kk,-.3,-.6),wt,rig.hand_q(s,Ld(-n+t*kk*.4),Ld(-t*kk))); rig.grip(s,"flat",wt)
		for q_ in ["L","R"]: # rodillas recogidas: pies sobre el obstaculo
			var f=rig.bone_w("foot"+q_).origin; var ds=(f-o.edge).dot(n); if ds<.42 and ds>-(o.get("thick",.3)+.35): var y=maxf(f.y,o.top+.15); rig.ik("thigh"+q_,L2(Vector3(f.x,y,f.z)),Vector3(.35 if q_=="L" else -.35,.2,1),1.0,null)
	else:
		if rig.clip!="climb": rig.play("climb",.10,0.0,true)
		rig.ct=lerpf(.04,.66,k); rig.pt+=dt; rig.advance(dt*.0001,true); rig.fade=minf(1,rig.fade+dt*10); var cr=ss(.45,.72,k)*ss(1.0,.86,k); rig.hip=Vector3(0,-.06-.30*cr,.02*cr); rig.L[0]=Quaternion.from_euler(Vector3(.10+.75*cr,0,0)); rig.springs(dt,Vector3(0,3,1)); rig.fk()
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
	var n:Vector3=wr.n; var tl=wr.s*.40*ss(0,.18,tst)*ss(1.5,1.2,tst); rig.rate=spd/6.0; rig.rotation.z=tl; rig.position=Ld0(n)*-.10; rig.advance(dt); rig.add_rot("spine",Vector3(0,0,-tl*.5)); rig.add_rot("head",Vector3(0,0,-tl*.5)); rig.springs(dt,velocity.rotated(Vector3.UP,-yaw)); rig.fk()
	var s="L" if wr.s>0 else "R"; var kk=1.0 if s=="L" else -1.0; var sh=rig.bone_w("uarm"+s).origin; var h=ray(sh,sh-n*.8+wr.d*.25); if h: var p=h.position+n*.045; rig.ik("uarm"+s,L2(p-(Vector3.UP*.6+wr.d*.5).normalized()*.08),Vector3(.2*kk,-.8,-.6),.9,rig.hand_q(s,Ld(Vector3.UP*.7+wr.d*.6),Ld(wr.d))); rig.grip(s,"flat",.9)
	for f in ["L","R"]: var p=rig.bone_w("foot"+f).origin; var hh=ray(p+n*.7,p-n*.6); if hh: var ds=(p-hh.position).dot(n); if ds<.24: rig.ik("thigh"+f,L2(hh.position+n*maxf(ds,.10)),Vector3(0,0,1),1.0,null)
	_clear(false,false); rig.commit(dt)
func Ld0(d:Vector3)->Vector3: return vis.global_basis.inverse()*d
# --- skate: postura lateral, empuje, ollie, flip y grind
func _an_skate(dt):
	var f=fwd().slide(fn).normalized(); var x=fn.cross(f).normalized(); var B=Basis(x,fn,f); var P=global_position; var roll=-steer*.16*(1.0 if is_on_floor() else 0.0); var pop=sin(clampf(ollie*1.6,0,1)*PI)*.42 if ollie>0 else 0.0; var fk=flip*flip*(3-2*flip)
	var gr=not grind.is_empty(); var slide_=gr and grind.get("k",1)==1
	var bB=B*Basis(Vector3.RIGHT,-pop)*Basis(Vector3(0,0,1),roll*.6)
	if flip>0: bB=B*Basis(Vector3.UP,fk*TAU*(1.0 if flipk==2 else 0.0))*Basis(Vector3(0,0,1),fk*TAU*(1.0 if flipk!=1 else -1.0))
	var lift=(.10*sin(clampf(ollie,0,1)*PI) if ollie>0 else 0.0); board.global_transform=Transform3D(bB,P+fn*lift)
	for i in 4: bwheels[i].rotation.x=wheelrot
	var psh=push>0 and is_on_floor(); var pk=1.0-push/.86; var pw=ss(0,.14,pk)*ss(1.0,.84,pk) if psh else 0.0
	vis.global_transform=Transform3D(B,P); var face=lerpf(-1.22,-.35,pw); rig.rotation=Vector3(0,face,0); if rig.clip!="idle": rig.play("idle",.25,.6)
	rig.advance(dt); var cr=.13+.05*absf(steer)+.05*clampf(spd/10,0,1); if not is_on_floor(): cr=.10+.26*(sin(clampf(ollie,0,1)*PI) if ollie>0 else .55)
	if buf>0: cr=.32
	if gr: cr=.24
	if inp.crouchh and is_on_floor(): cr=.30
	ay=lerpf(ay,cr,1-exp(-14*dt)); var air=fk if flip>0 else 0.0; rig.hip=Vector3(0,-ay+.115+(.16*sin(flip*PI) if flip>0 else 0.0)-.05*pw,0); rig.L[0]=Quaternion.from_euler(Vector3(.20+.5*ay+.12*pw,0,0))*Quaternion(Vector3.UP,.0); var tw=-face*.62; rig.L[rig.id.spine]=Quaternion.from_euler(Vector3(.10,tw*.34,0)); rig.L[rig.id.chest]=Quaternion.from_euler(Vector3(.06,tw*.30,0)); rig.L[rig.id.neck]=Quaternion.from_euler(Vector3(-.12,tw*.42,0)); rig.L[rig.id.head]=Quaternion.from_euler(Vector3(-.18-.2*ay,tw*.55,0))
	rig.springs(dt,velocity.rotated(Vector3.UP,-yaw-face)); rig.fk(); var BT=board.global_transform
	var stand=Transform3D(B,P+fn*lift); var hf=.112+.098; var fl=stand*Vector3(.0,hf,.205); var rr=stand*Vector3(0,hf,-.255)
	if ollie>0 or flip>0: var u=.17*sin(clampf(flip if flip>0 else 0.0,0,1)*PI); fl=(stand if flip>0 else BT)*Vector3(.0,hf+u,.205); rr=(stand if flip>0 else BT)*Vector3(0,hf+u,-.255)
	var qL=Quaternion((rig.global_basis.inverse()*B*Basis(Vector3.UP,-1.02+.75*pw)).orthonormalized()); var qR=Quaternion((rig.global_basis.inverse()*B*Basis(Vector3.UP,-1.52)).orthonormalized())
	if pw>0: # pie derecho empuja el piso real
		var z=lerpf(.34,-.62,ss(.24,.66,pk)); var up=.0 if pk>.24 and pk<.66 else (.17*ss(.24,.05,pk) if pk<.5 else .20*ss(.66,.82,pk)); var g=stand*Vector3(-.21,.10+up,z); rr=rr.lerp(g,pw); qR=qR.slerp(Quaternion((rig.global_basis.inverse()*B*Basis(Vector3.RIGHT,.5*ss(.5,.66,pk))).orthonormalized()),pw)
	rig.ik("thighL",L2(fl),Vector3(.55,0,1),1.0,qL); rig.ik("thighR",L2(rr),Vector3(-.55 if pw<.5 else -.1,0,1),1.0,qR)
	var bal=sin(clock*2.1)*.04; var up2=.18 if not is_on_floor() else 0.0; for s in ["L","R"]: var kk=1.0 if s=="L" else -1.0; var sh=rig.bone_t("uarm"+s).origin; var tg=sh+Vector3((.40+.06*absf(steer))*kk,-.24+up2+bal*kk+steer*.12*kk,.10-.10*kk*pw+(.18*sin(pk*TAU)*pw*kk)); rig.ik("uarm"+s,tg,Vector3(.1*kk,-1,-.5),.85,null); rig.grip(s,"relax",.7)
	_clear(false,true); rig.commit(dt)
# --- bici: pedales, cadena, manos en los puños y peso del cuerpo
func _an_bike(dt):
	var f=fwd().slide(fn).normalized(); var x=fn.cross(f).normalized(); var ln=lean+sin(crank)*.045*ax*clampf(1.0-spd/9.0,.2,1.0); var hop=sin(clampf(hopk*1.5,0,1)*PI)*.34 if hopk>0 else 0.0; var B=Basis(x,fn,f)*Basis(Vector3(0,0,1),ln)*Basis(Vector3.RIGHT,-hop); bikeN.global_transform=Transform3D(B,global_position)
	var sa=steer*lerpf(.62,.22,clampf(spd/9,0,1)); bparts.fork.transform=Transform3D(Basis(Vector3(0,.945,-.327).normalized(),sa),w.piv("bfork")); bparts.wf.rotation.x=wheelrot; bparts.wr.rotation.x=wheelrot; bparts.crank.rotation.x=crank
	var pc=Vector3(0,.29,-.03); var pr=pc+Vector3(-.13,-.165*cos(crank),-.165*sin(crank)); var pl=pc+Vector3(.13,.165*cos(crank),.165*sin(crank)); bparts.pr.position=pr; bparts.pl.position=pl
	vis.global_transform=bikeN.global_transform; if rig.clip!="idle": rig.play("idle",.25,.5)
	var stnd=ss(.35,.9,ax)*ss(9.5,6.0,spd); if not is_on_floor() or hopk>0: stnd=1.0
	ay=lerpf(ay,stnd,1-exp(-6*dt)); rig.advance(dt); rig.hip=Vector3(sin(crank)*.028*ay,.02+.085*ay,-.205+.185*ay); rig.L[0]=Quaternion.from_euler(Vector3(.46+.10*ay,0,-ln*.45)); rig.L[rig.id.spine]=Quaternion.from_euler(Vector3(.20,0,0)); rig.L[rig.id.chest]=Quaternion.from_euler(Vector3(.14,steer*.12,0)); rig.L[rig.id.uchest]=Quaternion.from_euler(Vector3(.08,steer*.10,0)); rig.L[rig.id.neck]=Quaternion.from_euler(Vector3(-.36,steer*.18,0)); rig.L[rig.id.head]=Quaternion.from_euler(Vector3(-.36,steer*.22,ln*.5))
	rig.springs(dt,Vector3(0,0,spd)); rig.fk(); var BG=bikeN.global_transform; var FG=bparts.fork.global_transform; var pf=w.piv("bfork")
	for s in ["L","R"]:
		var kk=1.0 if s=="L" else -1.0; var gp:Vector3=FG*(Vector3(.245*kk,.945,.430)-pf); var bx=FG.basis.x*kk; var fw=(FG.basis*Vector3(0,-.42,1)).normalized(); var hp=gp-fw*.082+FG.basis.y*.030; rig.ik("uarm"+s,L2(hp),Vector3(.9*kk,-.7,-.5),1.0,rig.hand_q(s,Ld(fw),Ld(-bx))); rig.grip(s,"bar",1.0)
		var pd:Vector3=BG*(pl if s=="L" else pr); var ang=.22*sin(crank+(0.0 if s=="L" else PI)); rig.ik("thigh"+s,L2(pd+BG.basis.y*.110-BG.basis.z*.055),Vector3(.14*kk,.1,1),1.0,Quaternion((rig.global_basis.inverse()*BG.basis*Basis(Vector3.RIGHT,ang)).orthonormalized()))
	_board_on_back(); _clear(true,true); rig.commit(dt)
# --- pintar: brazo al objetivo, indice en la valvula, agitar, cambiar cap
func _an_paint(dt):
	if spd>.35: rig.play("walk",.2,spd/1.3)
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
