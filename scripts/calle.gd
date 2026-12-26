class_name Calle extends Node3D
# La calle: territorios, pandillas, respeto, guardias, encargos y la gente de Kurenai.
var g; var w:World; var pl:Player; var paint:Paint; var npcs:=[]; var rg:=RandomNumberGenerator.new(); var tags:=[]; var tmm:MultiMesh; var tagm:ShaderMaterial; var ready_:=false; var tm:=0.0
const Z=[
	{id="santuario",name="SANTUARIO",gang="",sx=-1,sz=-1,col=Color("ff8a5a")},
	{id="bowl",name="EL BOWL",gang="kuro",sx=-1,sz=1,col=Color("ffc030")},
	{id="yokocho",name="YOKOCHO",gang="kitsu",sx=1,sz=1,col=Color("ff5fae")},
	{id="azoteas",name="AZOTEAS",gang="doku",sx=1,sz=-1,col=Color("9cff40")}]
const GN={kuro="KUROGANE",kitsu="KITSUNE",doku="DOKUHEBI",kai="KAI"}; const ROW={kai=0,kuro=1,kitsu=2,doku=3}
const HOME={kuro=[Vector3(-20,.2,29),Vector3(-22,.2,30.5),Vector3(-17.8,.2,30.6)],kitsu=[Vector3(20.4,.2,30),Vector3(20.0,.2,33.4),Vector3(28.5,.2,12.0)],doku=[Vector3(19.8,.2,-22.5),Vector3(20.4,.2,-17),Vector3(31.7,.2,-24)]}
var zone=null; var zst:={}; var heat:=0.0; var peak:=0.0; var token:=0.0; var counter:=70.0; var cool:=0.0; var guards:=[]; var mika:Npc; var stats:={tags=0,walls=0,tricks=0,ko=0,esc=0,talk=0}; var mi:=0; var mbase:={}; var last_seen:=Vector3.ZERO; var koT:=0.0
func setup(game):
	g=game; w=g.w; pl=g.pl; paint=g.paint; rg.seed=8
	for z in Z: zst[z.id]={dom=0.0,won=z.gang=="",boss=false}
	for s in paint.spots: s.zone=zone_at(s.o).id; s.own=zone_at(s.o).gang; s.o0=s.own
	tagm=ShaderMaterial.new(); tagm.shader=load("res://shaders/tag.gdshader"); tagm.set_shader_parameter("t",load("res://tex/tags.png")); tagm.set_shader_parameter("noise_tex",w.no); pl.trick.connect(func(_n,p): stats.tricks+=p if pl.veh>0 else 0)
static func zone_at(p:Vector3)->Dictionary:
	for z in Z: if signf(p.x if p.x!=0 else 1.0)==z.sx and signf(p.z if p.z!=0 else 1.0)==z.sz: return z
	return Z[0]
func ray(a:Vector3,b:Vector3)->Dictionary: var q=PhysicsRayQueryParameters3D.create(a,b,1); return get_world_3d().direct_space_state.intersect_ray(q)
func ground(p:Vector3,up:=1.2,dn:=3.0): var h=ray(p+Vector3.UP*up,p-Vector3.UP*dn); return h.position if h and h.normal.y>.7 else null
func see(a:Vector3,b:Vector3)->bool: return ray(a+Vector3.UP*1.5,b+Vector3.UP*1.3).is_empty()
# ------------------------------------------------- puntos para firmar: paredes reales encontradas con rayos
func _find_tags():
	var cnt:={}; var tries:=0; var rr=RandomNumberGenerator.new(); rr.seed=21
	while tries<2600 and tags.size()<44:
		tries+=1; var p=Vector3(rr.randf_range(-41,45),14.0,rr.randf_range(-44,45)); if absf(p.x)<7 or absf(p.z)<7: continue
		var z=zone_at(p); if cnt.get(z.id,0)>=11: continue
		var hi=rr.randf()<.22; var gh=ray(p,p-Vector3.UP*16) if hi else ray(Vector3(p.x,2.3,p.z),Vector3(p.x,-1,p.z)); if not gh or gh.normal.y<.95: continue
		var b=gh.position; if hi and b.y<3.0: continue
		if not hi and b.y>.6: continue
		var d=Vector3.RIGHT.rotated(Vector3.UP,(rr.randi()%4)*PI/2); var o=b+Vector3.UP*1.35; var h=ray(o,o+d*2.6); if not h or absf(h.normal.y)>.05 or o.distance_to(h.position)<.6: continue
		var n:Vector3=h.normal; var u=Vector3.UP.cross(n); var ok=pl.free_at(Vector3(h.position.x,b.y,h.position.z)+n*.62)
		for q in [[-.5,-.4],[.5,-.4],[-.5,.42],[.5,.42]]: var a=h.position+u*q[0]+Vector3.UP*q[1]+n*.4; var k=ray(a,a-n*.5); if not k or absf(k.position.distance_to(a)-.4)>.02: ok=false; break
		if not ok: continue
		for s in paint.spots: if absf((h.position-s.o).dot(s.n))<.6 and absf((h.position-s.o).dot(s.u))<s.sz.x/2+.7 and s.n.dot(n)>.9: ok=false
		for t in tags: if t.p.distance_to(h.position)<4.2: ok=false
		if not ok: continue
		cnt[z.id]=cnt.get(z.id,0)+1; tags.append({p=h.position,n=n,own=z.gang if rr.randf()<.72 else "",zone=z.id,hi=b.y>2.0,k=rr.randi()%8,pr=1.0,y=b.y})
	tmm=MultiMesh.new(); tmm.transform_format=MultiMesh.TRANSFORM_3D; tmm.use_custom_data=true; var qm=QuadMesh.new(); qm.size=Vector2(1.05,1.05); tmm.mesh=qm; tmm.instance_count=tags.size(); var mm=MultiMeshInstance3D.new(); mm.multimesh=tmm; mm.material_override=tagm; mm.cast_shadow=0; mm.custom_aabb=AABB(Vector3(-60,-1,-60),Vector3(120,40,120)); add_child(mm)
	var i=0; for t in tags: t.i=i; tmm.set_instance_transform(i,Transform3D(Basis(Vector3.UP.cross(t.n),Vector3.UP,t.n),t.p+t.n*.045)); _tagset(t); i+=1
func _tagset(t): tmm.set_instance_custom_data(t.i,Color(t.k,ROW[t.own] if t.own!="" else -1,t.pr,0))
# ------------------------------------------------- poblacion
func _spawn(who:String,p:Vector3,yw:float,solid:=true)->Npc:
	var n=Npc.new(); add_child(n); n.build(who,solid); var gg=ground(p); n.global_position=gg if gg!=null else p; n.yaw=yw; n.play("idle"); n.set_meta("home",n.global_position); n.set_meta("hy",yw); npcs.append({n=n,kind="static",st="idle",t=0.0,hp=3,side=1.0}); return n
func _populate():
	var C=["civ1","civ2","civ3","civ4","civ5","civ6"]; var nw=[6,9,11][g.quality]
	for i in nw:
		var R=World.ROUTES[(i*7+2)%World.ROUTES.size()]; _spawn(C[i%6],Vector3(R[0][0],.2,R[0][1]),0); var e=npcs[-1]; e.kind="walk"; e.r=R; e.u=fposmod(i*.37,1.9)+.05; e.d=1 if i%2 else -1; e.v=rg.randf_range(1.0,1.45); e.off=rg.randf_range(-.7,.7); e.dodge=0.0; e.sty=0 if C[i%6] in ["civ1","civ2","civ5"] else 1
	# escenas fijas: platican, bailan, comen ramen, esperan
	var V=[["civ4",Vector3(10.6,.2,-8.9),2.6,"talk"],["civ2",Vector3(11.5,.2,-8.2),-2.0,"arms"],["civ1",Vector3(-8.0,.2,33.0),1.6,"phone"],["civ6",Vector3(-13.8,.2,-8.4),.3,"phone"],["civ3",Vector3(24.0,.2,8.4),2.8,"groove"],["civ5",Vector3(25.4,.2,8.1),-2.4,"talk"],["civ4",Vector3(26.0,.2,7.2),-1.2,"dance"]]
	if g.quality==0: V=V.slice(0,4)
	for v in V: var n=_spawn(v[0],v[1],v[2]); n.after=v[3]; n.play(v[3]); npcs[-1].pose=v[3]; npcs[-1].kind="scene"
	for k in 2: var s=w.data.seats[3+k*2]; var n=_spawn(["civ1","civ5"][k],Vector3(s[0],s[1],s[2]),s[3],false); n.global_position=Vector3(s[0],s[1],s[2])+Vector3(sin(s[3]),0,cos(s[3]))*.05; n.after="sit"; n.play("sit"); npcs[-1].kind="scene"; npcs[-1].pose="sit"; npcs[-1].seat=true
	mika=_spawn("mika",Vector3(-7.6,.2,-12.6),1.9); mika.after="arms"; mika.play("arms"); npcs[-1].kind="mika"; mika.expr="grin"
	for k in HOME: for i in 3: _rival(k,HOME[k][i],i)
	for p in [Vector3(7.6,.2,10.8),Vector3(-7.6,.2,-30)]: var n=_spawn("guard",p,0); var e=npcs[-1]; e.kind="guard"; e.a=p; e.b=p+Vector3(0,0,24 if p.z>0 else -14); e.to=e.b; n.expr="neutral"; guards.append(e)
func _rival(k:String,p:Vector3,i:int): var n=_spawn(k+str(1+i%2),p,rg.randf()*TAU); var e=npcs[-1]; e.kind="rival"; e.gang=k; e.i=i; e.hp=3; e.pose=["arms","groove","talk"][i%3]; n.after=e.pose; n.play(e.pose); n.expr="neutral"; return e
# ------------------------------------------------- moverse sin atravesar nada
func step_to(e:Dictionary,T:Vector3,v:float,dt:float)->bool:
	var n:Npc=e.n; var P=n.global_position; var d=T-P; d.y=0; var L=d.length(); if L<.08: n.move_anim(0); return true
	d/=L; var best=null
	for a in [0.0,.45,-.45,.95,-.95,1.5,-1.5,2.2,-2.2]:
		var dd=d.rotated(Vector3.UP,a*e.side); if ray(P+Vector3.UP*.45,P+Vector3.UP*.45+dd*.62) or ray(P+Vector3.UP*1.35,P+Vector3.UP*1.35+dd*.55): continue
		var gg=ground(P+dd*maxf(.3,v*dt),.55,.75); if gg==null: continue
		best=[dd,gg]; if absf(a)>1.2: e.side=signf(a*e.side)
		break
	if best==null: n.move_anim(0); return false
	n.yaw=lerp_angle(n.yaw,atan2(best[0].x,best[0].z),1-exp(-dt*9)); var s=minf(v*dt,L); var q=P+best[0]*s; q.y=lerpf(P.y,best[1].y,1-exp(-dt*14)); n.global_position=q; n.move_anim(v,e.get("sty",0)); return true
func _process(dt):
	if not ready_: return
	dt=minf(dt,.05); tm+=dt; var cam=g.cam.global_position; tagm.set_shader_parameter("tm",tm)
	for t in tags: if t.pr<1.0: t.pr=minf(1.0,t.pr+dt*1.6); _tagset(t)
	for e in npcs: e.n.tick(dt,cam,w)
func tick(dt:float): # una vez por cuadro de fisica
	if not ready_:
		if Engine.get_physics_frames()<4: return
		_find_tags(); _populate(); _load(); ready_=true; _refresh(); return
	token=maxf(0,token-dt); cool=maxf(0,cool-dt); var K=pl.global_position; var play=g.ui.mode in ["play","paint","book"]
	var z=null if absf(K.x)<6.5 or absf(K.z)<6.5 else zone_at(K)
	if z!=zone:
		zone=z; if z!=null and g.started: g.ui.zone_banner(z,"TU ZONA" if zst[z.id].won else "TERRITORIO "+GN[z.gang])
	for e in npcs:
		match e.kind:
			"walk": _walk(e,dt,K)
			"scene","mika","static": _scene(e,dt,K)
			"rival": if play: _rivalai(e,dt,K)
			"guard": if play: _guardai(e,dt,K)
	_heat(dt); _missions(); _counter(dt)
	if koT>0: koT-=dt; if koT<=0: _respawn()
# ------------------------------------------------- gente
const BARKS=["¡Qué estilazo!","Ese es Kai...","¡Está cabrón ese muro!","¿Viste eso?","¡Otra, otra!","Respeto.","¡Yabai!","Esa línea está limpia"]
func _react(e,K,dt): # voltea a verte; se asusta si pasas volando; celebra los trucos
	var n:Npc=e.n; var d=n.global_position.distance_to(K); n.look_at_pt(K+Vector3.UP*1.5 if d<5.5 else null,dt)
	if d<4.0 and pl.flow>.35 and cool<=0 and pl.st==Player.TRICK or d<5.0 and e.get("wow",0.0)>0: cool=3.0; e.wow=0.0; n.say(BARKS[rg.randi()%BARKS.size()]); n.expr="joy"; e.t=2.5
	if e.t>0: e.t-=dt; if e.t<=0: n.expr="neutral"
func _walk(e,dt,K):
	var n:Npc=e.n; var i=mini(int(e.u),1); var R=e.r; var a=Vector2(R[i][0],R[i][1]); var b=Vector2(R[i+1][0],R[i+1][1]); var dir=b-a; var L=dir.length()
	if L<.3: e.u=(i+1.001 if e.d>0 else i-.001); if e.u<=0 or e.u>=2: e.d*=-1; e.u=clampf(e.u,.001,1.999)
	if L<.3: return
	dir/=L; var fw=dir*e.d; var side=Vector2(-dir.y,dir.x); var c=a+dir*L*(e.u-i)+side*(e.off+e.dodge); var to=Vector2(K.x,K.z)-c; var near=to.length(); var v=e.v
	if near<2.6 and absf(K.y-n.global_position.y)<1.2:
		var sd=to.dot(side); e.dodge=lerpf(e.dodge,clampf(e.dodge-signf(sd if absf(sd)>.05 else .1)*.5,-.9,.9),minf(1,dt*3)); if to.dot(fw)>0 and near<1.15: v=0.0
		if pl.spd>6 and pl.veh>0 and near<2.0 and cool<=0: cool=4; n.say(["¡Oye!","¡Cuidado!","¡Casi me das!"][rg.randi()%3]); n.expr="shock"; e.t=1.6
	else: e.dodge=lerpf(e.dodge,0.0,dt*.6)
	e.sp=lerpf(e.get("sp",1.0),v,minf(1,dt*4)); e.u+=e.d*e.sp*dt/L; if e.u>=1.999: e.u=1.998; e.d=-1
	if e.u<=.001: e.u=.002; e.d=1
	n.yaw=lerp_angle(n.yaw,atan2(fw.x,fw.y),minf(1,dt*5)); n.global_position=Vector3(c.x,.14,c.y); n.move_anim(e.sp,e.sty); _react(e,K,dt)
func _scene(e,dt,K):
	var n:Npc=e.n; _react(e,K,dt); var d=n.global_position.distance_to(K)
	if e.kind=="mika":
		if d<6: var t=K-n.global_position; n.yaw=lerp_angle(n.yaw,atan2(t.x,t.z),1-exp(-dt*3))
		n.expr="grin"
		if d<7 and g.started and not e.get("hi",false) and mi==0: e.hi=true; n.say("¡Kai! ¡Por aquí!",4); n.once("interact",1.3,"arms")
func cheer(p:Vector3): for e in npcs: if e.kind in ["walk","scene"] and e.n.global_position.distance_to(p)<14: e.wow=1.0; if e.kind=="scene" and not e.has("seat") and rg.randf()<.6: e.n.once("groove",1.1,e.pose,3.5)
# ------------------------------------------------- pandillas
func anger(k:String,p:Vector3,r:float):
	for e in npcs: if e.kind=="rival" and e.gang==k and e.st in ["idle","back"] and e.n.global_position.distance_to(p)<r: e.st="alert"; e.t=.5+rg.randf()*.5; e.n.say(["¡Oye! ¡Ese muro es nuestro!","¡Agárrenlo!","¡Te metiste en el barrio equivocado!","¡Ey, toy!"][rg.randi()%4]); e.n.expr="angry"; g.sfx("alert",.5)
func _rivalai(e,dt,K):
	var n:Npc=e.n; var P=n.global_position; var to=K-P; var dy=to.y; to.y=0; var d=to.length(); var home:Vector3=n.get_meta("home"); e.t-=dt; var won=zst[_zg(e.gang)].won
	match e.st:
		"idle":
			n.look_at_pt(K+Vector3.UP*1.4 if d<8 else null,dt); if n.lockT<=0: n.move_anim(0)
			if not won and d<4.2 and absf(dy)<1.6 and see(P,K) and g.started and koT<=0:
				e.stare=e.get("stare",0.0)+dt; if e.stare>.4 and e.stare-dt<=.4: n.say(["¿Qué buscas aquí?","Este barrio es de "+GN[e.gang],"Date la vuelta, toy."][e.i%3])
				if e.stare>2.6 or d<1.3: anger(e.gang,P,9.0)
			else: e.stare=maxf(0,e.get("stare",0.0)-dt)
			if won and d<5 and e.t<=0: e.t=14; n.say(["Respeto, Kai.","El muro es tuyo, rey.","Buen estilo."][e.i%3]); n.expr="grin"
		"alert": n.look_at_pt(K+Vector3.UP*1.4,dt); n.yaw=lerp_angle(n.yaw,atan2(to.x,to.z),1-exp(-dt*7)); n.move_anim(0); if e.t<=0: e.st="chase"; e.lost=0.0
		"chase":
			n.expr="angry"; e.lost=0.0 if d<16 and (d<5 or see(P,K)) else e.lost+dt
			if e.lost>3.0 or P.distance_to(home)>46 or koT>0: e.st="back"; n.say("Se nos fue..." if koT<=0 else "Y no vuelvas."); _lost()
			elif d<1.25 and absf(dy)<.9:
				n.move_anim(0); n.yaw=lerp_angle(n.yaw,atan2(to.x,to.z),1-exp(-dt*10))
				if token<=0 and pl.invT<=0 and g.ui.mode!="talk": token=1.5; e.st="wind"; e.t=.42; n.say("¡!",.5); n.once("push",1.9,"idle",.9)
			elif d<9 and absf(dy)>1.8: n.move_anim(0); n.yaw=lerp_angle(n.yaw,atan2(to.x,to.z),1-exp(-dt*7)); _yell(e)
			else: var sp=5.3 if not e.get("boss",false) else 5.9; var ofs=Vector3(-to.z,0,to.x).normalized()*[0,.9,-.9][e.i%3]*clampf(d/4,0,1); step_to(e,K+ofs,sp if d>2.4 else 3.4,dt)
			if d<1.15 and pl.veh>0 and pl.spd>5.0: _hit(e,2,pl.velocity)
		"wind":
			if e.t<=0:
				e.st="chase"; if d<1.65 and absf(dy)<1.0:
					if pl.hurt(to if to.length()>.1 else Vector3.FORWARD,1.0 if not e.get("boss",false) else 1.5):
						if g.ui.mode in ["paint","book"]: g.ui.press("done")
						g.shake(.5); if pl.hp<=0: _ko()
					else: g.gain("ESQUIVE",80); pl.add_flow(.2)
		"stun": n.expr="shock"; if e.t<=0: e.st="chase"
		"down": if e.t<=0: e.st="flee"; n.once("getup",1.5,"idle")
		"flee": n.expr="shock"; if n.lockT<=0: step_to(e,home,5.4,dt); if P.distance_to(home)<1.0 or e.t<-14: e.st="rest"; e.t=45.0; n.global_position=home; e.hp=3
		"rest": n.expr="neutral"; n.move_anim(0); if e.t<=0: e.st="idle"
		"back": n.look_at_pt(null,dt); step_to(e,home,1.3 if P.distance_to(home)<14 else 3.4,dt); if P.distance_to(home)<.6 or e.t<-25: e.st="idle"; n.expr="neutral"; n.global_position=home if e.t<-25 else P; n.after=e.pose; if e.t<-25: e.hp=3
		"tagging": # viene a tachar algo tuyo
			var T=e.job
			if P.distance_to(T.stand)>.5 and e.t>0: step_to(e,T.stand,4.2,dt)
			else: n.yaw=atan2(-T.n.x,-T.n.z); n.once("interact",1.0,"idle"); e.st="paintwall"; e.t=3.0; _cross(T,e.gang)
			if d<4: anger_one(e)
		"paintwall": if e.t<=0: e.st="back"; e.t=0
func _lost():
	if koT<=0: stats.esc+=1; g.gain("ESCAPE",60)
func _yell(e):
	if e.t<=0: e.t=3.0; e.n.say(["¡Bájate de ahí!","¡Baja si eres tan real!"][e.i%2])
func anger_one(e): e.st="alert"; e.t=.3; e.job=null; e.n.say("¡Es él!")
func _zg(k:String)->String:
	for z in Z: if z.gang==k: return z.id
	return ""
func _hit(e,k:int,v:Vector3):
	var n:Npc=e.n; if e.st in ["down","flee","rest"]: return
	e.hp-=k; g.sfx("bump",.7); g.shake(.3); g.puff(n.global_position+Vector3.UP*1.4,.9,Color(Paint.COLORS[paint.col]))
	if e.hp<=0:
		e.st="down"; e.t=1.4; n.once("break1" if false else "hit",.7,"idle",1.3); n.say(["¡Ya, ya! Me voy.","¡Mis ojos!","Esto no se queda así..."][rg.randi()%3]); stats.ko+=1; g.gain("RIVAL FUERA",150 if not e.get("boss",false) else 1000); pl.add_flow(.3)
		if e.get("boss",false): _win(e.gang)
	else: e.st="stun"; e.t=1.1; n.once("hit",1.1,"idle"); g.gain("¡PSSST!",30)
func hostile()->Dictionary: # rival encima, para el boton de rociar
	var b={}; var bd=2.7
	for e in npcs: if e.kind=="rival" and e.st in ["chase","wind","stun","alert","tagging","paintwall"]: var t=e.n.global_position-pl.global_position; if absf(t.y)<1.2 and t.length()<bd: bd=t.length(); b=e
	return b
func spray(): # rociada en la cara: aturde a todos los que esten enfrente
	var e=hostile(); if e.is_empty() or cool>0 and e.st=="stun": return
	var t=e.n.global_position-pl.global_position; if pl.veh==0: pl.act_clip("throw",2.6,atan2(t.x,t.z),.35)
	g.sfx("psst",.9); var c=Color(Paint.COLORS[paint.col]); for i in 4: g.puff(pl.global_position+Vector3.UP*1.35+t*(.3+.2*i),.5+.2*i,Color(c,.75))
	for q in npcs: if q.kind=="rival" and q.st!="idle" and q.st!="rest": var r=q.n.global_position-pl.global_position; if r.length()<2.9 and r.normalized().dot(t.normalized())>.4: _hit(q,1,t)
func _ko():
	koT=1.7; g.ui.big("TE TUMBARON"); var lose=int(g.rep*.05); g.rep-=lose; g.ui.fadeto=1.0; if lose>0: g.ui.say("RESPETO  -%d"%lose,0)
	for e in npcs: if e.kind=="rival" and e.st in ["chase","wind","alert","stun"]: e.st="back"; e.t=0
func _respawn():
	g.ui.fadeto=0.0; pl.capn.disabled=false; if pl.veh>0: pl.set_vehicle(pl.veh)
	pl.global_position=g.SPAWN; pl.velocity=Vector3.ZERO; pl.hp=3; heat=0; pl.set_state(Player.GROUND); pl.rig.play("getup",.05,1.6,true)
	if g.ui.mode!="play": g.ui.set_mode("play")
# ------------------------------------------------- vandalismo y guardias
func witness(p:Vector3,k:float): # alguien te vio?
	var seen_=false
	for e in guards: if e.n.global_position.distance_to(p)<20 and see(e.n.global_position,p): seen_=true; last_seen=p
	if seen_: heat=minf(3.0,heat+k); peak=maxf(peak,heat); g.sfx("whistle",.6)
	else: heat=minf(3.0,heat+k*.22)
func _heat(dt):
	if g.ui.mode=="paint" and paint.painting and zone==null: heat=minf(3,heat+dt*.03)
	var chased=guards.any(func(e): return e.st=="chase"); if not chased: heat=maxf(0,heat-dt*.035)
	if heat<.3 and peak>=1.0: peak=0.0; stats.esc+=1; g.gain("PERDISTE A LA LEY",250); g.sfx("win",.4)
func _guardai(e,dt,K):
	var n:Npc=e.n; var P=n.global_position; var d=P.distance_to(K); e.t-=dt
	match e.st:
		"idle":
			step_to(e,e.to,1.25,dt); if Vector2(P.x-e.to.x,P.z-e.to.z).length()<.7 or e.t<-40: e.to=e.a if e.to==e.b else e.b; e.t=0
			n.look_at_pt(K+Vector3.UP*1.4 if d<9 else null,dt); if heat>=1.0 and d<26 and (d<6 or see(P,K)): e.st="chase"; e.lost=0.0; n.say("¡ALTO AHÍ!"); g.sfx("whistle",.8); n.expr="angry"
		"chase":
			var v=see(P,K) and d<30
			if v: last_seen=K; e.lost=0.0; heat=minf(3,maxf(heat,1.0))
			else: e.lost+=dt
			if d<1.2 and absf(P.y-K.y)<1.0 and koT<=0 and pl.st!=Player.AIR: _caught(); return
			if Vector2(P.x-last_seen.x,P.z-last_seen.z).length()>.8: step_to(e,last_seen,5.6+.25*heat,dt)
			else: n.move_anim(0)
			if e.lost>5.0: e.st="back"; n.say("¿Dónde se metió?"); n.expr="neutral"
		"back": step_to(e,e.a,1.5,dt); if P.distance_to(e.a)<1.0 or e.t<-30: e.st="idle"; e.t=0
	if e.st=="chase" and heat<=0: e.st="back"
func _caught():
	koT=1.7; heat=0; peak=0; var lose=mini(400,int(g.rep*.08)); g.rep-=lose; g.ui.big("¡TE AGARRARON!"); g.ui.say("RESPETO  -%d"%lose,0); g.ui.fadeto=1.0; g.sfx("whistle",1.0)
	if g.ui.mode in ["paint","book"]: g.ui.press("done")
	for e in guards: e.st="back"
# ------------------------------------------------- firmas y muros
func near_tag()->Dictionary:
	var b={}; var bd=1.35; var K=pl.global_position
	for t in tags: if t.own!="kai" and absf(K.y-t.y)<.6: var r=K-t.p; r.y=0; var d=r.length(); if d<(bd if pl.veh==0 else 2.1) and r.dot(t.n)>.1: b=t; bd=d
	return b
func do_tag(t):
	var riv=t.own; if pl.veh==0: pl.act_clip("interact",2.2,atan2(-t.n.x,-t.n.z),.35)
	t.own="kai"; t.k=rg.randi()%8; t.pr=0.0; _tagset(t); stats.tags+=1; g.sfx("psst",.7); var pts=50; var nm="FIRMA"
	if riv!="": pts+=40; nm="TACHASTE A "+GN[riv]; anger(riv,t.p,15.0)
	if t.hi: pts*=2; nm+=" · ALTURA"
	if pl.veh>0: pts=int(pts*1.5); nm+=" · AL VUELO"; pl.add_flow(.2)
	g.gain(nm,pts); witness(t.p,.55); cheer(t.p); _refresh()
func piece(s,_c)->bool: # termino un muro
	var cells=s.cov.size(); var nd=paint.need(s); var was=s.own; witness(s.o,.8)
	if cells<nd*.98: g.ui.tip("Te faltó pintura: cubre más muro para que sea tuyo (%d%%)"%int(100*cells/nd),4); return false
	if was!="" and was!="kai": var t=create_tween(); t.tween_method(func(v): s.m.set_shader_parameter("rk",v),1.0,0.0,1.6) # se borra lo que quedaba del rival
	s.own="kai"; s.done=true; s.over=false; stats.walls+=1; if was!="" and was!="kai": anger(was,s.o,24.0)
	cheer(s.o); _refresh(); return true
func _cross(T,k:String):
	if T.has("spot"): var s=T.spot; s.own=k; s.done=false; paint.set_rival(s,k,true,true); g.ui.alert("%s tachó tu muro: %s"%[GN[k],s.name])
	else: T.tag.own=k; T.tag.k=rg.randi()%8; T.tag.pr=0.0; _tagset(T.tag); g.ui.alert("%s tachó una firma tuya"%GN[k])
	g.sfx("alert",.6); _refresh()
func _counter(dt): # las pandillas contraatacan lo que les quitaste
	if not g.started or mi<4 or g.ui.mode in ["talk","menu"]: return
	counter-=dt; if counter>0: return
	counter=rg.randf_range(75,130); var O=[]
	for s in paint.spots: if s.own=="kai" and s.o0!="" and not zst[s.zone].won and s.o.distance_to(pl.global_position)>13 and s!=paint.cur: O.append({spot=s,n=s.n,stand=s.o+s.n*.8,g=s.o0})
	for t in tags: if t.own=="kai" and not zst[t.zone].won and _gz(t.zone)!="" and t.p.distance_to(pl.global_position)>13 and not t.hi: O.append({tag=t,n=t.n,stand=Vector3(t.p.x,t.y,t.p.z)+t.n*.8,g=_gz(t.zone)})
	if O.is_empty(): return
	var T=O[rg.randi()%O.size()]; for e in npcs: if e.kind=="rival" and e.gang==T.g and e.st=="idle": e.job=T; e.st="tagging"; e.t=22.0; return
func _gz(id:String)->String:
	for z in Z: if z.id==id: return z.gang
	return ""
func _refresh():
	for z in Z:
		var a=0.0; var b=0.0; for s in paint.spots: if s.zone==z.id: b+=3; a+=3 if s.own=="kai" else 0
		for t in tags: if t.zone==z.id: b+=1; a+=1 if t.own=="kai" else 0
		var q=zst[z.id]; q.dom=a/maxf(b,1)
		if q.dom>=.60 and not q.won and not q.boss: _boss(z)
	for s in paint.spots:
		s.done=s.own=="kai"; if s.own!="" and s.own!="kai" and not s.over: paint.set_rival(s,s.own)
	g.ui.remap_(); g.save()
func _boss(z): # la pandilla manda a su lider
	zst[z.id].boss=true; var p:Vector3=HOME[z.gang][0]; var e=_rival(z.gang,p+Vector3(.8,0,.6),0); e.boss=true; e.hp=6; e.n.scale=Vector3.ONE*1.10; e.n.after="arms"; e.pose="arms"; g.ui.big("DUELO POR "+z.name); g.ui.alert("El líder de %s te espera. Rocíalo hasta que se rinda"%GN[z.gang]); g.sfx("alert",.8)
func _win(k:String):
	var id=_zg(k); zst[id].won=true; for z in Z: if z.id==id: g.ui.big("%s ES TUYO"%z.name)
	g.sfx("win",1.0); for e in npcs: if e.kind=="rival" and e.gang==k: e.st="back"; e.t=0; e.pose=["groove","arms","talk"][e.i%3]
	paint.unlock(k); g.ui.alert("Nueva pintura: %s"%{kuro="ORO CROMADO",kitsu="ROSA NEÓN",doku="VERDE TÓXICO"}[k]); _refresh()
	if Z.all(func(z): return zst[z.id].won): g.ui.big("KURENAI ES TUYO")
# ------------------------------------------------- encargos
const M=[
	{t="Encuentra a Mika",d="Está afuera del karaoke, junto a la avenida",r=50},
	{t="Primeras firmas",d="Firma 3 paredes. Acércate a una y toca el botón",r=150,k="tags",n=3},
	{t="Tu primer muro",d="Pinta un muro completo: los marcos rosas",r=300,k="walls",n=1},
	{t="Estilo sobre ruedas",d="Junta 600 puntos de trucos en skate o bici",r=250,k="tricks",n=600},
	{t="Pisa el Bowl",d="Tacha 3 firmas en el parque de KUROGANE",r=350,z="bowl",k="tags",n=3},
	{t="Que no te agarren",d="Escapa de una pandilla o de la guardia",r=300,k="esc",n=1},
	{t="Toma EL BOWL",d="Domina el 60% y vence a su líder",r=1200,w="bowl"},
	{t="Toma YOKOCHO",d="El callejón de los faroles es de KITSUNE",r=1500,w="yokocho"},
	{t="Toma las AZOTEAS",d="DOKUHEBI firma en lo alto. Trepa",r=1800,w="azoteas"},
	{t="Dueño de Kurenai",d="Todo el barrio lleva tu nombre. Sigue pintando",r=0}]
const DLG=[["Kai, por fin. ¿Viste cómo está el barrio? Tres pandillas se lo repartieron.","KUROGANE tiene el Bowl, KITSUNE el Yokocho y DOKUHEBI las azoteas.","Nadie respeta a un toy. Empieza por tu firma: tres paredes, rapidito.","Y ojo con la guardia. Si te silban, corre y súbete a donde no lleguen."]]
const TIPS=["Tu nombre no se pinta solo. Muévete.","Si te rodean, rocíales la cara. Funciona siempre.","Firmar desde la patineta vale más. Y se ve mejor.","Los de Dokuhebi odian que les firmen arriba.","Cuando tengas más de la mitad de una zona, va a salir el líder."]
func talk():
	var L=DLG[0] if mi==0 else [M[mi].t+". "+M[mi].d+".",TIPS[rg.randi()%TIPS.size()]]; g.ui.dialog("MIKA",L); mika.once("talk",1.0,"arms",2.6); mika.expr="grin"; if mi==0: _advance()
func prog()->Vector2:
	var m=M[mi]; if m.has("w"): return Vector2(zst[m.w].dom*100,60 if not zst[m.w].boss else 100)
	if m.has("k"): return Vector2(stats[m.k]-mbase.get(m.k,0),m.n)
	return Vector2.ZERO
func _missions():
	if mi==0 or mi>=M.size()-1 or g.ui.mode!="play": return
	var m=M[mi]
	if m.has("w"):
		if zst[m.w].won: _advance()
	elif stats[m.k]-mbase.get(m.k,0)>=m.n: _advance()
func _advance():
	var m=M[mi]; g.gain("ENCARGO: "+m.t.to_upper(),m.r); if mi>0: g.ui.big("¡CUMPLIDO!"); g.sfx("win",.8)
	mi+=1; mbase=stats.duplicate(); g.ui.newm=4.0; g.save()
func target(): # hacia donde apunta la guia
	var K=pl.global_position; if mi==0: return mika.global_position+Vector3.UP*2.1
	var m=M[mi]; var best=null; var bd=1e9; var zz=m.get("z",m.get("w",""))
	if m.has("w") and zst[m.w].boss: for e in npcs: if e.get("boss",false) and _zg(e.gang)==m.w: return e.n.global_position+Vector3.UP*2.2
	if m.get("k","")=="tags" or m.has("w"): for t in tags: if t.own!="kai" and (zz=="" or t.zone==zz): var d=t.p.distance_to(K); if d<bd: bd=d; best=t.p+Vector3.UP*.8
	if m.get("k","")=="walls" or m.has("w"): for s in paint.spots: if s.own!="kai" and (zz=="" and s.own=="" or s.zone==zz): var d=s.o.distance_to(K)-(4.0 if m.has("w") else 0.0); if d<bd: bd=d; best=s.o+Vector3.UP*(s.sz.y+.3)
	return best
# ------------------------------------------------- guardar
func data()->Dictionary: return {mi=mi,stats=stats,mb=mbase,tags=tags.map(func(t): return [t.own,t.k]),spots=paint.spots.map(func(s): return [s.own,s.over]),z=zst.keys().map(func(k): return zst[k].won)} if ready_ else {}
func _load():
	var d=g.sdata.get("calle",{}); if d.is_empty() or d.get("tags",[]).size()!=tags.size(): return
	mi=clampi(int(d.mi),0,M.size()-1); for k in d.stats: stats[k]=int(d.stats[k])
	for k in d.mb: mbase[k]=int(d.mb[k])
	for i in tags.size(): tags[i].own=d.tags[i][0]; tags[i].k=int(d.tags[i][1]); _tagset(tags[i])
	for i in mini(paint.spots.size(),d.spots.size()): var s=paint.spots[i]; s.own=d.spots[i][0]; if d.spots[i][1]: paint.set_rival(s,s.own,true)
	var i=0
	for k in zst: zst[k].won=bool(d.z[i]) or zst[k].won; zst[k].boss=zst[k].won; i+=1
	for k in ["kuro","kitsu","doku"]: if zst[_zg(k)].won: paint.unlock(k,true)
