extends Node
# Jugador automatico. modos: shots (fotos), stress (busca huecos y penetraciones), film (video)
var g; var t:=0.0; var n:=0; var mode:=""; var R:=RandomNumberGenerator.new(); var st:={pen=0,pts=0,worst=0.0,stuck=0,fall=0,by={}}; var last:=Vector3.ZERO; var lastT:=0.0; var mvv:=Vector2(0,-1); var chg:=0.0; var jh:=0.0; var fails:=0; var step:=0; var kinds:={}
const BONES=["head","handL","handR","farmL","farmR","footL","footR","toeL","toeR","shinL","shinR","hips","uchest"]
func _ready():
	mode=g.arg.test; R.seed=int(g.arg.get("seed","1"))
	if mode=="demo": demo(); return
	if mode=="ui": g.ui.fadeb=0; ui_tour(); return
	g.start(); g.ui.fadeb=0; g.pl.trick.connect(func(k,_p): kinds[k]=kinds.get(k,0)+1)
func inside(p:Vector3,r:float)->float: # profundidad aproximada dentro de algo solido
	var s=g.get_world_3d().direct_space_state; var q=PhysicsPointQueryParameters3D.new(); q.position=p; q.collision_mask=1; if s.intersect_point(q,1).is_empty(): return 0.0
	for k in range(1,13): var e=k*.02; for d in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]: q.position=p+d*e; if s.intersect_point(q,1).is_empty(): return e
	return .25
func check():
	var pl=g.pl
	for b in BONES:
		var T=pl.rig.bone_w(b); var ps=[T.origin]; if b.begins_with("hand"): ps.append(T.origin+T.basis*pl.rig.ax(b.right(1))*.14)
		if b=="head": ps=[T.origin+Vector3.UP*.12]
		for p in ps:
			st.pts+=1; var d=inside(p,.0); if d>.045: st.pen+=1; var k="%s/%d/v%d"%[b,pl.st,pl.veh]; st.by[k]=st.by.get(k,0)+1; if d>st.worst: st.worst=d; st.wp="%s %s st=%d veh=%d mv=%s"%[b,p,pl.st,pl.veh,str(pl.mv.get("k","")) if pl.st==3 else ""]
var perf:=[0.0,0.0,0]
func tick(dt):
	perf[0]+=Performance.get_monitor(Performance.TIME_PROCESS); perf[1]+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); perf[2]+=1
	t+=dt; var pl=g.pl; var i=pl.inp
	if mode=="stress": _stress(dt,pl,i)
	elif has_method("_"+mode): call("_"+mode,dt,pl,i)
	if mode!="demo": pl.camyaw=PI
	else: pl.camyaw=PI
func _stress(dt,pl,i):
	chg-=dt; jh-=dt; if chg<=0: chg=R.randf_range(.5,2.2); mvv=Vector2.from_angle(R.randf()*TAU)*(1.0 if R.randf()<.85 else .4)
	if R.randf()<dt*1.4: i.jump=true; jh=.3
	i.jumph=jh>0; i.crouch=R.randf()<dt*.25; i.trick=R.randf()<dt*.5; i.crouchh=false; i.move=mvv
	if R.randf()<dt*.06: pl.set_vehicle(R.randi()%3)
	if fmod(t,20.0)<dt: # recorre todo el barrio
		var P=[[0,-11],[12,-15],[19.8,-15],[19.8,-27],[25,-15],[31.7,-15],[38,-15],[12,-25],[-26,24],[-38,20],[-26,34],[20.6,24],[37,34],[30,24],[-15,-15],[-28,-10],[-38,-24],[-15,-24],[0,40],[40,-27],[25,-26],[27,-39],[36,14],[14,30]]; var q=P[int(t/20)%P.size()]; var h=g.pl.space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q[0],16,q[1]),Vector3(q[0],-1,q[1]),1)) if g.pl.space else {}
		if h: pl.capn.disabled=false; pl.set_vehicle(0) if pl.veh>0 else null; pl.global_position=h.position+Vector3.UP*.1; pl.velocity=Vector3.ZERO; pl.set_state(1); last=pl.global_position
	n+=1; if n%2==0: check()
	if fmod(t,1.0)<dt:
		if pl.global_position.distance_to(last)<.05 and i.move.length()>.5 and pl.st<3: st.stuck+=1
		last=pl.global_position
	if pl.global_position.y<-1: st.fall+=1
	if t>float(g.arg.get("secs","120")):
		var pct=100.0*st.pen/maxi(1,st.pts); print("OUT seg=%.0f puntos=%d dentro=%d (%.3f%%) peor=%.2fm %s atascos=%d caidas=%d"%[t,st.pts,st.pen,pct,st.worst,st.get("wp",""),st.stuck,st.fall]); print("OUT ",st.by); print("OUT ms proceso=%.2f fisica=%.2f"%[perf[0]/perf[2]*1e3,perf[1]/perf[2]*1e3]); print("OUT rescates=",g.pl.rescues," trucos ",kinds); get_tree().quit(1 if pct>.5 or st.fall>0 else 0)
# ---- escenas dirigidas para revisar a ojo: res://main.tscn -- test=film sc=vault
var fr:=0; var shots:=0
const SC={ # pos, yaw, vehiculo, camara(lado,alto,atras), guion(t,accion), cuadros
	run=[Vector3(3,.05,-20),0.0,0,Vector3(3.2,1.2,1.2),[],[30,36,42,48,54,60,66,72]],
	vault=[Vector3(-26.0,.2,7.6),0.0,0,Vector3(3.0,1.2,.6),[],[42,48,54,58,62,66,70,76,82,90]],
	climb=[Vector3(-25,.2,-43.0),PI,0,Vector3(-2.7,1.3,.6),[[.06,"jump"]],[6,12,18,24,30,36,42,48,56,66]],
	mount=[Vector3(39.2,.2,37.2),-PI/2,0,Vector3(-2.7,1.5,.2),[],[20,26,30,34,38,42,46,50,56,64]],
	wallrun=[Vector3(8.75,.2,-50),0.0,0,Vector3(-3.4,1.5,2.0),[[1.15,"jump"]],[66,72,78,84,92,100,108,116,124,132]],
	ladder=[Vector3(19.4,.2,-24.0),-PI/2,0,Vector3(2.4,2.2,1.4),[],[20,40,60,80,100,118,126,134,142,156]],
	hang=[Vector3(20.15,.2,-14.6),-PI/2,0,Vector3(-2.7,1.9,.9),[[.05,"jump"]],[8,14,20,28,40,52,64,70,78,92]],
	slide=[Vector3(3,.05,-20),0.0,0,Vector3(3.0,1.0,1.4),[[.9,"crouch"]],[54,60,66,72,80,90,100,110]],
	roll=[Vector3(14,7.8,-34.5),0.0,0,Vector3(3.2,1.2,1.2),[],[40,60,76,84,92,98,104,112]],
	skate=[Vector3(-30,.2,12.0),-PI/2*-1.0,1,Vector3(2.6,1.0,1.2),[[1.6,"jump"],[1.78,"trick"]],[10,18,26,34,42,52,99,104,110,116,122,130]],
	grind=[Vector3(-16,.2,11.5),0.0,1,Vector3(2.8,1.2,.8),[[.78,"jump"]],[44,52,58,66,74,84,96,108,120,130]],
	ramp=[Vector3(-14.5,.2,23.8),-PI/2,1,Vector3(2.4,1.3,3.4),[],[60,80,95,105,115,125,135,145,155,165]],
	bike=[Vector3(3,.05,-24),0.0,2,Vector3(2.8,1.2,1.6),[[2.6,"jump"]],[10,24,40,56,72,90,120,158,164,172]],
	bturn=[Vector3(3,.05,-20),0.0,2,Vector3(1.2,1.4,3.4),[[1.2,"turn"]],[60,80,95,110,130,150]]}
func _film(dt,pl,i):
	var sc=SC[g.arg.sc]; if fr==0:
		pl.global_position=sc[0]; pl.yaw=sc[1]; 
		g.ui.visible=false; mvv=Vector2(0,-1)
	fr+=1; var T=fr/60.0; var d=Vector3(sin(sc[1]),0,cos(sc[1])); if fr<4: return
	if fr==5 and sc[2]>0: pl.set_vehicle(sc[2])
	for a in sc[4]: if absf(T-a[0]-.05)<.009:
		if a[1]=="turn": sc=sc; st.turn=1.7
		else: i[a[1]]=true
	i.jumph=true; if st.has("turn"): d=d.rotated(Vector3.UP,st.turn)
	pl.camyaw=PI; i.move=Vector2(d.x,d.z).rotated(0)*Vector2(-1,-1); i.move=Vector2(-d.x,-d.z)
	if g.arg.sc=="hang" and pl.st==4 and pl.tst<.7: i.move=Vector2.ZERO
	n+=1; check(); if g.arg.has("dbg") and fr%6==0: print("OUT ",fr," ",pl.global_position," v",pl.velocity," st",pl.st," yaw%.2f "%pl.yaw,pl.probe(d,.6,2.55) if pl.space else 0)
func late():
	var sc=SC[g.arg.sc]; var pl=g.pl; var f=pl.fwd() if g.arg.sc!="hang" else Vector3(sin(sc[1]),0,cos(sc[1])); f=Vector3(sin(sc[1]),0,cos(sc[1])); var r=Vector3.UP.cross(f); var c=pl.global_position+r*sc[3].x+Vector3.UP*sc[3].y+f*-sc[3].z*1.0+f*sc[3].z*0; g.cam.global_position=c; g.cam.look_at(pl.global_position+Vector3.UP*.95); g.cam.fov=46
	if shots<sc[5].size() and fr>=sc[5][shots]:
		shots+=1; var k=fr; g.view.get_texture().get_image().save_jpg(shotdir()+"%s_%02d.jpg"%[g.arg.sc,shots],.88)
		if shots==sc[5].size(): print("OUT %s dentro=%d/%d peor=%.2f %s"%[g.arg.sc,st.pen,st.pts,st.worst,st.get("wp","")]); get_tree().quit()

# ---- recorrido por la interfaz y la pintura: test=ui [touch=1]
var cu:=Vector3.ZERO; var drawing:=false; var sh_=0
func snap(n): # se dibuja solo al fotografiar (exige --fixed-fps)
	RenderingServer.render_loop_enabled=true
	for i in 4: await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_jpg(shotdir()+"ui_%02d_%s.jpg"%[sh_,n],.92); sh_+=1; RenderingServer.render_loop_enabled=drawing
func wait(s): await get_tree().create_timer(s).timeout
func stroke(a:Array,sp:=3): # trazo en metros sobre el muro, como si fuera el dedo
	var p=g.paint; p.lastuv=a[0]; p.aim(a[0]); p.begin(a[0])
	for i in range(1,a.size()):
		for k in sp: p.move(a[i-1].lerp(a[i],float(k+1)/sp)); await get_tree().process_frame
	p.end()
func arc_(c:Vector2,r:Vector2,a0:float,a1:float,n:=18)->Array:
	var o=[]
	for i in n+1: var a=lerpf(a0,a1,float(i)/n); o.append(c+Vector2(cos(a)*r.x,sin(a)*r.y))
	return o
func hands(): # primeros planos: test=ui hands=1
	var P=g.paint; g.start(); var s=P.spots[0]; g.pl.global_position=s.o+s.n*1.1; await wait(.6); g.do_act(); cu=Vector3(-.42,.26,.04); await wait(.55); await snap("agitar"); await wait(1.4); P.set_color(5); P.begin(s.sz/2); await wait(.5); await snap("presionar"); cu=Vector3(.16,.40,-.02); await wait(.2); await snap("presionar2"); P.end(); await wait(.2); P.set_cap("fat"); await wait(.3); cu=Vector3(-.42,.30,.10); await snap("cap1"); await wait(.25); await snap("cap2"); await wait(.8)
	cu=Vector3(-.42,.2,.02); P.set_tool("marker"); P.begin(s.sz/2); await wait(.5); await snap("marcador"); P.end(); P.set_tool("mop"); P.begin(s.sz/2+Vector2(.2,0)); await wait(.5); await snap("mop"); P.end(); g.ui.press("done"); g.pl.global_position=Vector3(3,.1,-11); await wait(.4); g.ui.press("book"); cu=Vector3(.12,.42,.62); await wait(1.4); await snap("libreta"); get_tree().quit()
func ui_tour():
	if g.arg.has("hands"): hands(); return
	var u=g.ui; u.touch=g.arg.has("touch"); u.set_mode("title"); g.started=false; await wait(1.2); await snap("title"); g.start(); await wait(1.0); await snap("play")
	var s=g.paint.spots[int(g.arg.get("spot","0"))]; g.pl.global_position=s.o+s.n*1.1; g.pl.global_position.y=s.o.y+.05 if s.o.y>1.0 else .2; await wait(.7); g.yaw=atan2(s.n.x,s.n.z); await wait(.5); await snap("near"); g.do_act(); await wait(.45); await snap("shake"); await wait(1.6)
	drawing=true; RenderingServer.render_loop_enabled=true
	var P=g.paint; var W=s.sz.x/2; var y=s.sz.y-1.25; P.set_color(5); P.set_cap("fat"); await wait(.3); await snap("cap"); await wait(.8)
	for i in 5: await stroke([Vector2(W-1.0,y-.42+i*.2),Vector2(W+.95,y-.46+i*.2)],14)
	await snap("fill"); P.set_color(1); P.set_cap("skinny"); await wait(1.0); P.dist=.08
	await stroke(arc_(Vector2(W-.55,y),Vector2(.32,.45),-.6,-5.2),2); await stroke([Vector2(W-.05,y-.45),Vector2(W-.05,y+.42)],14); await stroke([Vector2(W+.35,y-.45),Vector2(W-.02,y),Vector2(W+.42,y+.44)],10); await snap("line")
	P.set_tool("marker"); P.set_color(0); await wait(.4); var o=arc_(Vector2(W+.6,y+.1),Vector2(.14,.2),0,TAU*.8); P.begin(o[0]); for q in o: P.move(q); await get_tree().process_frame
	await snap("marker"); P.end(); P.set_tool("mop"); P.set_color(9); await wait(.3); await stroke([Vector2(W-.9,y+.55),Vector2(W+.5,y+.52)],24); P.begin(Vector2(W+.6,y+.5)); await wait(.3); await snap("mop"); P.end(); await wait(2.2); await snap("drips"); var h=s.hist.size(); P.undo(); await wait(.3); await snap("undo"); print("OUT undo ",h,"->",s.hist.size())
	await wait(.6); await snap("aside"); drawing=false; u.press("done"); await wait(1.0); await snap("done"); drawing=true; RenderingServer.render_loop_enabled=true; g.pl.global_position=Vector3(3,.1,-11); await wait(.5); u.press("book"); await wait(1.6); var r=u.book_rect()
	for L in [arc_(Vector2(.3,.45),Vector2(.14,.28),.3,5.6),[Vector2(.52,.2),Vector2(.52,.72)],[Vector2(.75,.2),Vector2(.54,.46),Vector2(.8,.74)]]:
		u.bs={s=[]}; u.blast=null; for i in range(1,L.size()): for k in 8: u._bdraw(r.position+r.size*(L[i-1] as Vector2).lerp(L[i],k/7.0)); await get_tree().process_frame
		u.bhist.append(u.bs.s)
	drawing=false; await snap("book"); u.press("done"); await wait(.6); u.press("map"); await wait(.4); await snap("map"); u.press("back"); u.press("menu"); await wait(.4); await snap("menu"); u.press("back"); var se=g.w.data.seats[0]; g.pl.global_position=Vector3(se[0],se[1],se[2])+Vector3(sin(se[3]),0,cos(se[3]))*.8; await wait(.5); print("OUT asiento act=",g.act_kind); g.do_act(); await wait(1.2); await snap("sit")
	var s2=g.paint.spots[1]; g.pl._unsit(); g.pl.global_position=s2.o+s2.n*1.1+Vector3.UP*.1; await wait(.6); g.do_act(); u.press("guide"); await wait(1.5); await snap("guide"); get_tree().quit()

# ---- video de juego real (camara y HUD del juego): --write-movie x.avi --fixed-fps 30 -- test=demo
var drv:=Vector3.ZERO; var acts:=[]; var segT:=0.0
const DEMO=[["run",3.0,[[1.7,"crouch"]]],["vault",2.5,[]],["wallrun",2.5,[[1.15,"jump"]]],["hang",2.4,[[.05,"jump"]]],["ladder",3.0,[]],["roll",2.4,[]],["skate",3.0,[[1.5,"jump"],[1.72,"trick"]]],["grind",2.9,[[.78,"jump"]]],["bike",3.6,[[2.7,"jump"]]]]
func _demo(dt,pl,i):
	segT+=dt; i.move=Vector2(-drv.x,-drv.z); i.jumph=true
	for a in acts: if a[0]>=0 and segT>=a[0]: i[a[1]]=true; a[0]=-1
func demo():
	var u=g.ui; u.touch=true; u.set_mode("title"); g.started=false; await wait(2.6); g.start()
	for D in DEMO:
		var sc=SC[D[0]]; u.fadeb=.7; if g.pl.veh>0: g.pl.set_vehicle(g.pl.veh)
		g.pl.set_state(1); g.pl.velocity=Vector3.ZERO; g.pl.global_position=sc[0]; g.pl.yaw=sc[1]; g.yaw=sc[1]+PI-.45; g.pitch=-.16; g.foc=sc[0]+Vector3.UP*1.4; g.pl.reset_physics_interpolation(); drv=Vector3(sin(sc[1]),0,cos(sc[1])); segT=0; acts=D[2].duplicate(true); await wait(.12); if sc[2]>0: g.pl.set_vehicle(sc[2])
		await wait(D[1])
	drv=Vector3.ZERO; if g.pl.veh>0: g.pl.set_vehicle(g.pl.veh)
	var s=g.paint.spots[4]; var P=g.paint; u.fadeb=.7; g.pl.velocity=Vector3.ZERO; g.pl.global_position=s.o+s.n*1.1; g.pl.global_position.y=s.o.y+.05; await wait(.9); g.nspot=s; g.act_kind="can"; g.do_act(); await wait(1.5); P.press_=1.0; P.dist=.16
	var L=[[[.8,.1],[.35,0],[.1,.25],[.75,.6],[.6,.95],[.05,.9]],[[1.1,0],[1.12,.75],[1.45,1],[1.75,.75],[1.78,0]],[[2.1,1],[2.15,0],[2.5,.55],[2.85,0],[2.95,1]],[[3.3,1],[3.3,.05]]]
	var C=Vector2(s.sz.x/2-1.65,s.sz.y-1.75)
	for ps in [[8,"fat",.05,.06],[5,"fat",0,0],[3,"soft",-.02,-.02],[0,"skinny",-.05,-.06]]:
		P.set_color(ps[0]); P.set_cap(ps[1]); await wait(.9)
		for l in L:
			var pts=[]
			for q in l: pts.append(C+Vector2(q[0]+ps[2],q[1]+ps[3]))
			await stroke(pts,4)
	await wait(1.9); u.press("done"); await wait(1.8); u.fadeb=.7; g.pl.global_position=Vector3(3,.1,-11); await wait(.4); u.press("book"); await wait(.8); var r=u.book_rect(); u.bs={s=[]}; u.bcol=5
	for l in L: u.blast=null; for i in range(1,l.size()): for k in 4: u._bdraw(r.position+r.size*(Vector2(.10,.28)+(Vector2(l[i-1][0],l[i-1][1]) as Vector2).lerp(Vector2(l[i][0],l[i][1]),k/3.0)*Vector2(.24,.42))); await get_tree().process_frame
	await wait(.8); u.press("done"); await wait(.3); get_tree().quit()
static func shotdir()->String: # carpeta de capturas: variable SUMI_SHOTS o user://shots
	var d=OS.get_environment("SUMI_SHOTS"); if d=="": d=ProjectSettings.globalize_path("user://shots")
	DirAccess.make_dir_recursive_absolute(d); return d+"/"
