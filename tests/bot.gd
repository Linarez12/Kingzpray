extends Node
# Jugador automatico. modos: shots (fotos), stress (busca huecos y penetraciones), film (video)
var g; var t:=0.0; var n:=0; var mode:=""; var R:=RandomNumberGenerator.new(); var st:={pen=0,pts=0,worst=0.0,stuck=0,fall=0,by={}}; var last:=Vector3.ZERO; var lastT:=0.0; var mvv:=Vector2(0,-1); var chg:=0.0; var jh:=0.0; var th_:=0.0; var ch_:=0.0; var fails:=0; var step:=0; var kinds:={}
const BONES=["head","handL","handR","farmL","farmR","footL","footR","toeL","toeR","shinL","shinR","hips","uchest"]
func _ready():
	mode=g.arg.test; R.seed=int(g.arg.get("seed","1"))
	if mode=="vistas": mode="ui"; vistas(); return
	if mode=="touch": mode="ui"; touch_(); return
	if mode=="calle": mode="ui"; calle(); return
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
var perf:=[0.0,0.0,0]; var perf2:=0.0
func tick(dt):
	if t>4: perf[0]+=Performance.get_monitor(Performance.TIME_PROCESS); perf[1]+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); perf[2]+=1
	t+=dt; var pl=g.pl; var i=pl.inp
	if mode=="stress": _stress(dt,pl,i)
	elif has_method("_"+mode): call("_"+mode,dt,pl,i)
	if mode!="demo": pl.camyaw=PI
	else: pl.camyaw=PI
func _stress(dt,pl,i):
	chg-=dt; jh-=dt; if chg<=0: chg=R.randf_range(.5,2.2); mvv=Vector2.from_angle(R.randf()*TAU)*(1.0 if R.randf()<.85 else .4)
	if R.randf()<dt*1.4: i.jump=true; jh=.3
	i.jumph=jh>0; i.crouch=R.randf()<dt*.25; i.trick=R.randf()<dt*.8; if R.randf()<dt*.5: th_=1.6
	th_-=dt; i.trickh=th_>0; if R.randf()<dt*.4: ch_=.8
	ch_-=dt; i.crouchh=ch_>0; i.move=mvv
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
		var pct=100.0*st.pen/maxi(1,st.pts); print("OUT seg=%.0f puntos=%d dentro=%d (%.3f%%) peor=%.2fm %s atascos=%d caidas=%d"%[t,st.pts,st.pen,pct,st.worst,st.get("wp",""),st.stuck,st.fall]); print("OUT ",st.by); print("OUT calle us=",perf2); print("OUT ms proceso=%.2f fisica=%.2f"%[perf[0]/perf[2]*1e3,perf[1]/perf[2]*1e3]); print("OUT rescates=",g.pl.rescues," trucos ",kinds); get_tree().quit(1 if pct>.5 or st.fall>0 else 0)
# ---- escenas dirigidas para revisar a ojo: res://main.tscn -- test=film sc=vault
var holds:={}; var fr:=0; var shots:=0
const SC={ # pos, yaw, vehiculo, camara(lado,alto,atras), guion(t,accion), cuadros
	stopgo=[Vector3(3,.05,-20),0.0,0,Vector3(3.2,1.2,1.2),[[1.7,"stop"]],[4,8,12,18,26,40,108,112,117,123,130,142]],
	uturn=[Vector3(3,.05,-20),0.0,0,Vector3(3.6,1.4,0),[[1.5,"back"]],[92,96,100,104,108,112,117,122,128,136,146,156]],
	flip=[Vector3(14,7.8,-34.5),0.0,0,Vector3(3.4,1.0,1.2),[[.62,"jump"],[.80,"trick"]],[44,50,54,58,62,66,70,74,78,84,90,100]],
	acro=[Vector3(3,.05,-20),0.0,0,Vector3(3.6,1.2,1.2),[[1.0,"trick"]],[62,68,74,80,86,92,98,106,114,124,134,144]],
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
	manual=[Vector3(3,.05,-20),0.0,1,Vector3(2.6,1.0,1.2),[[1.8,"hold:trickh"]],[60,80,100,112,120,130,140,160,180,200,220,240]],
	pslide=[Vector3(3,.05,-20),0.0,1,Vector3(2.2,1.2,2.4),[[2.2,"hold:crouchh"]],[60,90,120,134,138,142,146,150,156,162,170,180]],
	fliptre=[Vector3(3,.05,-20),0.0,1,Vector3(2.4,.9,.8),[[2.0,"jump"],[2.62,"trick"]],[120,128,136,142,148,154,160,166,172,178,184,194]],
	wheelie=[Vector3(3,.05,-20),0.0,2,Vector3(3.0,1.1,.4),[[1.6,"hold:trickh"],[4.2,"rel:trickh"]],[60,96,104,112,120,130,145,170,200,250,262,276]],
	stoppie=[Vector3(3,.05,-20),0.0,2,Vector3(3.0,1.1,.4),[[2.4,"hold:trickh"],[2.4,"hold:crouchh"],[3.3,"rel:trickh"]],[140,148,154,160,166,172,180,188,196,204,214,226]],
	bair=[Vector3(3,.05,-20),0.0,2,Vector3(3.0,1.1,.4),[[2.0,"jump"],[2.12,"trick"]],[118,124,128,132,136,140,144,148,152,156,162,172]],
	bdrift=[Vector3(3,.05,-20),0.0,2,Vector3(1.2,1.6,3.6),[[2.2,"turn"],[2.2,"hold:crouchh"]],[126,134,142,150,158,166,174,182,190,200,212,224]],
	ramp=[Vector3(-14.5,.2,23.8),-PI/2,1,Vector3(2.4,1.3,3.4),[],[60,80,95,105,115,125,135,145,155,165]],
	bike=[Vector3(3,.05,-24),0.0,2,Vector3(2.8,1.2,1.6),[[2.6,"jump"]],[10,24,40,56,72,90,120,158,164,172]],
	bturn=[Vector3(3,.05,-20),0.0,2,Vector3(1.2,1.4,3.4),[[1.2,"turn"]],[60,80,95,110,130,150]]}
func _film(dt,pl,i):
	var sc=SC[g.arg.sc]; if fr==0:
		pl.global_position=sc[0]; pl.yaw=sc[1]; 
		g.ui.visible=false; mvv=Vector2(0,-1)
	fr+=1; RenderingServer.render_loop_enabled=shots<sc[5].size() and sc[5][shots]-fr<=3; var T=fr/60.0; var d=Vector3(sin(sc[1]),0,cos(sc[1])); if fr<4: return
	if fr==5 and sc[2]>0: pl.set_vehicle(sc[2])
	for a in sc[4]: if absf(T-a[0]-.05)<.009:
		if a[1]=="turn": st.turn=1.7
		elif a[1]=="back": st.turn=PI
		elif a[1]=="stop": st.halt=1
		elif a[1].begins_with("hold:"): st.erase("rel:"+a[1].substr(5)); holds[a[1].substr(5)]=true
		elif a[1].begins_with("rel:"): holds.erase(a[1].substr(4))
		else: i[a[1]]=true
	for hk in ["trickh","crouchh"]: i[hk]=holds.has(hk)
	i.jumph=true; if st.has("turn"): d=d.rotated(Vector3.UP,st.turn)
	pl.camyaw=PI; i.move=Vector2(d.x,d.z).rotated(0)*Vector2(-1,-1); i.move=Vector2(-d.x,-d.z)*(0.0 if st.has("halt") else 1.0)
	if g.arg.sc=="hang" and pl.st==4 and pl.tst<.7: i.move=Vector2.ZERO
	n+=1; check(); if g.arg.has("dbg") and fr%6==0: print("OUT ",fr," ",pl.global_position," v",pl.velocity," st",pl.st," yaw%.2f "%pl.yaw,pl.probe(d,.6,2.55) if pl.space else 0)
func late():
	var sc=SC[g.arg.sc]; var pl=g.pl; var f=pl.fwd() if g.arg.sc!="hang" else Vector3(sin(sc[1]),0,cos(sc[1])); f=Vector3(sin(sc[1]),0,cos(sc[1])); var r=Vector3.UP.cross(f); var c=pl.global_position+r*sc[3].x+Vector3.UP*sc[3].y+f*-sc[3].z*1.0+f*sc[3].z*0; g.cam.global_position=c; g.cam.look_at(pl.global_position+Vector3.UP*.95); g.cam.fov=46
	if shots<sc[5].size() and fr>=sc[5][shots]:
		shots+=1; var k=fr; g.get_viewport().get_texture().get_image().save_jpg(shotdir()+"%s_%02d.jpg"%[g.arg.sc,shots],.88)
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
	var u=g.ui; u.touch=true; u.set_mode("title"); g.started=false; await wait(2.6); g.start(); await wait(2.2)
	put(Vector3(-6.4,.2,-11.6),-2.2); await wait(1.0); g.calle.talk(); await wait(3.2); u._down(99,Vector2.ZERO); await wait(2.8); g.calle.mi=1; for i in 8: if u.mode=="talk": u._down(99,Vector2.ZERO)
	for D in DEMO:
		var sc=SC[D[0]]; u.fadeb=.7; if g.pl.veh>0: g.pl.set_vehicle(g.pl.veh)
		g.pl.set_state(1); g.pl.velocity=Vector3.ZERO; g.pl.global_position=sc[0]; g.pl.yaw=sc[1]; g.yaw=sc[1]+PI-.45; g.pitch=-.16; g.foc=sc[0]+Vector3.UP*1.4; g.pl.reset_physics_interpolation(); drv=Vector3(sin(sc[1]),0,cos(sc[1])); segT=0; acts=D[2].duplicate(true); await wait(.12); if sc[2]>0: g.pl.set_vehicle(sc[2])
		await wait(D[1])
	drv=Vector3.ZERO; if g.pl.veh>0: g.pl.set_vehicle(g.pl.veh)
	var Cc=g.calle; Cc.mi=4; Cc.mbase=Cc.stats.duplicate(); u.fadeb=.7; var Tg=Cc.tags.filter(func(q): return not q.hi and q.own=="kitsu")[0]; put(Vector3(Tg.p.x,Tg.y+.05,Tg.p.z)+Tg.n*.85,atan2(-Tg.n.x,-Tg.n.z)); g.yaw+=.75; await wait(1.0); Cc.do_tag(Tg); await wait(2.0)
	u.fadeb=.7; put(Vector3(-20,.2,24.6),0.0); g.yaw+=.45; for q in Cc.npcs: if q.kind=="rival" and q.gang=="kuro": q.st="idle"
	await wait(1.4); Cc.anger("kuro",g.pl.global_position,20.0)
	for i in 9:
		await wait(.62); if not Cc.hostile().is_empty(): Cc.spray()
	await wait(1.2)
	var s=g.paint.spots[4]; var P=g.paint; u.fadeb=.7; g.pl.velocity=Vector3.ZERO; g.pl.global_position=s.o+s.n*1.1; g.pl.global_position.y=s.o.y+.05; await wait(.9); g.nspot=s; g.act_kind="can"; g.do_act(); await wait(1.5); P.press_=1.0; P.dist=.16
	var L=[[[.8,.1],[.35,0],[.1,.25],[.75,.6],[.6,.95],[.05,.9]],[[1.1,0],[1.12,.75],[1.45,1],[1.75,.75],[1.78,0]],[[2.1,1],[2.15,0],[2.5,.55],[2.85,0],[2.95,1]],[[3.3,1],[3.3,.05]]]
	var C=Vector2(s.sz.x/2-1.65,s.sz.y-1.75)
	for ps in [[8,"fat",.05,.06],[5,"fat",0,0],[3,"soft",-.02,-.02],[0,"skinny",-.05,-.06]]:
		P.set_color(ps[0]); P.set_cap(ps[1]); await wait(.9)
		for l in L:
			var pts=[]
			for q in l: pts.append(C+Vector2(q[0]+ps[2],q[1]+ps[3]))
			await stroke(pts,4)
	await wait(1.4); u.press("done"); await wait(3.2); u.press("map"); await wait(2.2); get_tree().quit()
static func shotdir()->String: # carpeta de capturas: variable SUMI_SHOTS o user://shots
	var d=OS.get_environment("SUMI_SHOTS"); if d=="": d=ProjectSettings.globalize_path("user://shots")
	DirAccess.make_dir_recursive_absolute(d); return d+"/"

# ---- vistas del barrio: test=vistas
func vistas():
	g.start(); g.ui.visible=false; await wait(.4); RenderingServer.render_loop_enabled=true
	for v in [[Vector3(0,.05,-16),0.0,-.06],[Vector3(-7.2,.2,-20),2.6,.02],[Vector3(12,.2,-15),1.9,.05],[Vector3(-26,.2,24),.6,-.1],[Vector3(14,7.8,-36),-.4,-.12],[Vector3(8.6,.2,16),PI,.05]]:
		g.pl.global_position=v[0]; g.pl.yaw=v[1]+PI; g.yaw=v[1]; g.pitch=v[2]; g.foc=v[0]+Vector3.UP*1.4; g.pl.velocity=Vector3.ZERO; await wait(.5); await snap("v"); RenderingServer.render_loop_enabled=true
	get_tree().quit()

# ---- recorrido por el sistema de calle: Mika, firmas, pandillas, guardia, mapa
func put(p:Vector3,yw:float): g.pl.global_position=p; g.pl.yaw=yw; g.yaw=yw+PI; g.pitch=-.10; g.foc=p+Vector3.UP*1.4; g.pl.velocity=Vector3.ZERO; g.pl.set_state(0)
func calle():
	if g.arg.has("touch"): g.ui.touch=true
	drawing=false; await wait(.3); await snap("titulo"); g.start(); await wait(1.2); var C=g.calle; print("OUT firmas=",C.tags.size()," gente=",C.npcs.size()); await snap("inicio")
	put(Vector3(-6.4,.2,-11.6),-2.2); await wait(.8); await snap("mika"); g.do_act(); await wait(1.2); await snap("dialogo"); for i in 8: g.ui._down(99,Vector2.ZERO); await wait(.1)
	await wait(.6); var T=C.tags.filter(func(t): return not t.hi and t.own=="kuro")[0]; put(Vector3(T.p.x,T.y+.1,T.p.z)+T.n*.9+Vector3.UP.cross(T.n)*.2,atan2(-T.n.x,-T.n.z)); g.yaw+=.7; await wait(.5); print("OUT act=",g.act_kind); await snap("firma"); g.do_act(); await wait(.35); await snap("firmando"); await wait(.8); await snap("firmado")
	put(Vector3(-20,.2,25),0.0); await wait(1.2); await snap("banda"); for i in 5: await wait(.7); await snap("pelea%d"%i); if g.act_kind=="spray": g.do_act()
	await wait(.25); await snap("rociar"); print("OUT hp=",g.pl.hp," st=",C.npcs.filter(func(e): return e.kind=="rival").map(func(e): return e.st))
	put(Vector3(20.6,.2,25.5),0.0); await wait(1.0); await snap("yokocho"); put(Vector3(24.6,.2,6.9),.1); await wait(1.0); await snap("baile"); put(Vector3(4,.2,8),.5); C.heat=1.4; C.last_seen=g.pl.global_position; await wait(2.0); await snap("guardia"); g.ui.press("map"); await wait(.3); await snap("mapa"); g.ui.press("back"); var s=g.paint.spots[1]; put(s.o+s.n*1.2,atan2(-s.n.x,-s.n.z)); C.heat=0; await wait(.8); await snap("muro_rival"); g.do_act(); await wait(1.4)
	g.paint.set_color(10); drawing=true; RenderingServer.render_loop_enabled=true
	for k in 5: await stroke([Vector2(1.2,.5+k*.4),Vector2(4.4,.55+k*.4)],14)
	await wait(.5); await snap("pintar"); g.ui.press("done"); g.pl.set_vehicle(2); await wait(1.0); await snap("mio"); print("OUT own=",s.own," rep=",g.rep); get_tree().quit()

# ---- dedos reales: la palanca y los botones por InputEventScreenTouch
func win_()->Vector2: return Vector2(DisplayServer.window_get_size())/g.get_viewport().get_visible_rect().size
func fin_(i:int,p:Vector2,on:bool): p*=win_(); var e=InputEventScreenTouch.new(); e.index=i; e.position=p; e.pressed=on; Input.parse_input_event(e)
func drg(i:int,a:Vector2,b:Vector2): a*=win_(); b*=win_(); var e=InputEventScreenDrag.new(); e.index=i; e.position=b; e.relative=b-a; Input.parse_input_event(e)
func btn_(id:String)->Vector2:
	for b in g.ui.btn: if b.id==id: return b.c*g.ui.S
	return Vector2.ZERO
func touch_():
	RenderingServer.render_loop_enabled=false # exige --fixed-fps
	await wait(.3); fin_(0,Vector2(400,300),true); fin_(0,Vector2(400,300),false); await wait(1.0); var ok=0; var U=g.ui; print("OUT modo=",U.mode," tactil=",U.touch)
	for T in [["arriba",Vector2(0,-80),Vector3(0,0,-1)],["abajo",Vector2(0,80),Vector3(0,0,1)],["derecha",Vector2(80,0),Vector3(1,0,0)],["izquierda",Vector2(-80,0),Vector3(-1,0,0)]]:
		for v in 3:
			put(Vector3(0,.05,-20),0.0); if g.pl.veh!=v: g.pl.set_vehicle(v)
			await wait(.4); g.yaw=.9; await wait(.05); var o=Vector2(200,g.get_viewport().get_visible_rect().size.y-170); var B=Basis(Vector3.UP,g.yaw); var p0=g.pl.global_position; fin_(1,o,true); drg(1,o,o+T[1]); await wait(.9 if v==0 else 1.3); var d=g.pl.global_position-p0; d.y=0; var w_=(B*T[2]).normalized(); var c=d.normalized().dot(w_); fin_(1,o,false); print("OUT palanca ",T[0]," veh",v," alineado=%.2f avance=%.1f"%[c,d.length()]); if c>.6: ok+=1
			if g.pl.veh>0: g.pl.set_vehicle(g.pl.veh)
	put(Vector3(0,.05,-20),0.0); await wait(.3); fin_(2,btn_("jump"),true); await wait(.12); print("OUT dbg ",btn_("jump")," st=",g.pl.st," hits=",U._hit(btn_("jump")/U.S)," vy=",g.pl.velocity.y," modo=",U.mode," veh=",g.pl.veh); fin_(2,btn_("jump"),false); await wait(.1); print("OUT salto y=%.2f"%g.pl.global_position.y); await wait(1.0)
	fin_(2,btn_("bike"),true); fin_(2,btn_("bike"),false); await wait(.6); var o=Vector2(200,500); fin_(1,o,true); drg(1,o,o+Vector2(0,-80)); await wait(1.6); fin_(3,btn_("trick"),true); await wait(.8); print("OUT bici veh=",g.pl.veh," caballito=%.2f"%g.pl.th); fin_(3,btn_("trick"),false); await wait(.6); fin_(3,btn_("front"),true); await wait(.7); print("OUT nariz=%.2f"%g.pl.th); fin_(3,btn_("front"),false); fin_(1,o,false)
	print("OUT palanca bien %d/12"%ok); get_tree().quit()
