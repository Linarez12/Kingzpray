extends Node3D
# SUMI: juego. Une mundo, jugador, pintura, camara, sonido e interfaz.
var w:World; var pl:Player; var paint:Paint; var ui:UI; var cam:Camera3D; var post:ShaderMaterial; var logo:Texture2D
var yaw:=0.0; var pitch:=-.10; var cd:=3.4; var foc:=Vector3.ZERO; var trauma:=0.0; var nolook:=0.0; var quality:=1; var pcam:=Vector2.ZERO; var fovv:=62.0; var roll:=0.0
var pressed:={}; var act_kind:=""; var near_name:=""; var nspot:={}; var nseat=null; var rep:=0; var vol:=.8; var shake_on:=true; var film:=true; var arg:={}; var tt:=0.0; var fps:=60.0; var scale3:=1.0; var bot=null; var seen:={}; var started:=false; var calle:Calle; var sdata:={}
var view:SubViewport; var screen:TextureRect; var au:={}; var loops:={}; var mus:={}; var parts:=[]; var pi:=0; var sparkm:StandardMaterial3D
const SPAWN:=Vector3(0,.05,-11)
func _ready():
	for a in OS.get_cmdline_user_args(): var k=a.split("="); arg[k[0]]=k[1] if k.size()>1 else "1"
	_load(); if arg.has("q"): quality=int(arg.q)
	elif not seen.has("q"): quality=0 if OS.has_feature("web_android") or OS.has_feature("web_ios") else 1 if OS.has_feature("mobile") or OS.has_feature("web") else 2
	logo=load("res://tex/logo.png"); Engine.max_fps=0; w=World.new(); add_child(w); w.build(quality)
	pl=Player.new(); add_child(pl); pl.setup(w,SPAWN); pl.yaw=0.0; pl.trick.connect(_trick); pl.fx.connect(_fx)
	paint=Paint.new(); add_child(paint); paint.setup(w,pl,quality); paint.piece_done.connect(_piece)
	get_viewport().disable_3d=true; view=SubViewport.new(); view.render_target_update_mode=SubViewport.UPDATE_ALWAYS; view.handle_input_locally=false; add_child(view); view.audio_listener_enable_3d=false; cam=Camera3D.new(); cam.near=.05; cam.far=500; view.add_child(cam); cam.current=true; paint.camr=cam; post=ShaderMaterial.new(); post.shader=load("res://shaders/post.gdshader"); post.set_shader_parameter("noise_tex",w.no); post.set_shader_parameter("hq",1 if quality>1 else 0); post.set_shader_parameter("glow",.13 if quality>1 else .15)
	var q=MeshInstance3D.new(); q.mesh=QuadMesh.new(); q.material_override=post; q.extra_cull_margin=1e4; q.position.z=-1; q.layers=2; q.cast_shadow=0; cam.add_child(q)
	var cv=CanvasLayer.new(); cv.layer=0; add_child(cv); screen=TextureRect.new(); screen.texture=view.get_texture(); screen.expand_mode=1; screen.stretch_mode=0; screen.set_anchors_preset(Control.PRESET_FULL_RECT); screen.mouse_filter=2; cv.add_child(screen); _final(); var cl=CanvasLayer.new(); cl.layer=2; add_child(cl); ui=UI.new(); cl.add_child(ui); ui.setup(self); _audio(); _parts(); calle=Calle.new(); add_child(calle); calle.setup(self); scale3=SC3[quality]; get_viewport().size_changed.connect(_resize); _resize(); ui.set_mode("title"); foc=pl.position+Vector3.UP*1.2
	if arg.has("test"): bot=load("res://tests/bot.gd").new(); bot.g=self; add_child(bot)
const SC3=[.72,.86,1.0]
var fin:ShaderMaterial; var bv:=[]
func _final(): # resplandor en dos tamaños + acabado
	fin=ShaderMaterial.new(); fin.shader=load("res://shaders/final.gdshader"); var src:Texture2D=view.get_texture()
	for i in 2:
		var v=SubViewport.new(); v.disable_3d=true; v.size=Vector2i(320,180); v.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(v); var r=TextureRect.new(); r.texture=src; r.expand_mode=1; r.set_anchors_preset(Control.PRESET_FULL_RECT); var bm=ShaderMaterial.new(); bm.shader=load("res://shaders/bloom.gdshader"); bm.set_shader_parameter("src",src); bm.set_shader_parameter("first",1.0 if i==0 else 0.0); r.material=bm; v.add_child(r); bv.append([v,bm]); src=v.get_texture()
	fin.set_shader_parameter("view",view.get_texture()); fin.set_shader_parameter("bloom",bv[0][0].get_texture()); fin.set_shader_parameter("bloom2",bv[1][0].get_texture()); fin.set_shader_parameter("noise_tex",w.no); screen.material=fin
func _resize():
	ui._layout(); _vsize()
func _vsize(): # el 3D se dibuja a su propia resolucion; la interfaz siempre nitida
	var px=Vector2(DisplayServer.window_get_size()); if px.x<8: px=Vector2(1280,720)
	var lim=[1024.0,1600.0,2560.0][quality]; var k=minf(SC3[quality],lim/px.x)*scale3/SC3[quality]; view.size=Vector2i(maxi(320,int(px.x*k)),maxi(180,int(px.y*k)))
	fin.set_shader_parameter("vs",Vector2(view.size)); for i in 2: var bs=Vector2i(maxi(64,view.size.x/(4*(i*2+1))),maxi(36,view.size.y/(4*(i*2+1)))); bv[i][0].size=bs; bv[i][1].set_shader_parameter("px",Vector2.ONE/Vector2(bs))
	if w.refl: w.refl.size=Vector2i(Vector2(view.size)*(.5 if quality>1 else .36))
func start():
	if started: return
	started=true; pl.yaw=PI; ui.fadeb=.6; ui.set_mode("play"); yaw=0.0; pitch=-.08; ui.radio(SONGS[cur_][1]); sfx("page",.7); ui.tip("Mueve con la palanca. A fondo, Kai corre y hace parkour solo" if ui.touch else "WASD para moverte. Corre hacia los obstáculos: Kai los pasa solo",7)
func on_mode(m):
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE; get_tree().paused=false
	if not pl: return
	if m=="play" and pl.st==Player.SKETCH: pl.set_state(Player.GROUND); paint._show("")
	if m=="book": pl.velocity=Vector3.ZERO; pl.set_state(Player.SKETCH); paint._show("book"); sfx("page",.8)
	_save()
func menu_tap(p,u):
	var i=int((p.y-112)/64.0); var R=u.menu_rows(); if p.x<u.ins.x+56 or p.x>u.ins.x+540 or i<0 or i>=R.size(): return
	sfx("ui",.4)
	match R[i][1]:
		"play": u.set_mode("play")
		"touch": u.touch=not u.touch; u._layout()
		"gfx": quality=(quality+1)%3; seen.q=1; _apply_q()
		"vol": vol=fmod(vol+.2,1.2) if vol<.99 else 0.0; vol=minf(vol,1.0); _vol()
		"shk": shake_on=not shake_on
		"film": film=not film
		"next": next_song()
		"home": pl.capn.disabled=false; pl.veh=0; pl.set_vehicle(0); pl.global_position=SPAWN; pl.velocity=Vector3.ZERO; pl.set_state(Player.GROUND); u.set_mode("play")
	_save()
func _apply_q():
	scale3=SC3[quality]; _vsize(); w.maxl=8 if quality>1 else 5; post.set_shader_parameter("hq",1 if quality>1 else 0); w.set_mirror(quality>0)
# ---- progreso
const RANKS=[[0,"TOY"],[600,"TAGGER"],[2000,"WRITER"],[5000,"BOMBER"],[10000,"ALL CITY"],[20000,"KING"]]
func rank()->String:
	var r="TOY"; for q in RANKS: if rep>=q[0]: r=q[1]
	return r
func done_count()->int: return paint.spots.filter(func(s): return s.done).size()
func _trick(n,p):
	var pts=int(p*(1.0+pl.flow)*.2) if n not in ["OLLIE","BUNNY HOP"] else 0; rep+=pts; ui.say(n,pts); if p>=60: sfx("trick",.25+.2*pl.flow)
func _piece(s,cov):
	var again=s.done; if not calle.piece(s,cov): return
	var pts=int(250+cov*1400); if again: pts=int(pts*.3)
	gain("MURO: %s"%String(s.name).to_upper(),pts); sfx("win",.7); ui.big("¡MURO TUYO!" if not again else "RETOCADO")
func gain(n:String,pts:int): # respeto
	var b=rank(); rep+=pts; ui.say(n,pts); if rank()!=b: ui.big("RANGO: "+rank()); sfx("win",.8)
	save()
func save(): saveT=1.5 if saveT<=0 else saveT
var saveT:=0.0
func shake(k:float): trauma=minf(1,trauma+k)
func puff(p:Vector3,s:float,c:Color): _puff(p,s,c)
func _save(): var f=FileAccess.open("user://save.json",FileAccess.WRITE); if f: f.store_string(JSON.stringify({rep=rep,vol=vol,shk=shake_on,film=film,q=quality if seen.has("q") else -1,seen=seen.keys(),calle=calle.data() if calle else {},cas=cas}))
func _load():
	if not FileAccess.file_exists("user://save.json"): return
	var d=JSON.parse_string(FileAccess.get_file_as_string("user://save.json")); if d is Dictionary:
		sdata=d; cas=d.get("cas",[])
		rep=int(d.get("rep",0)); vol=float(d.get("vol",.8)); shake_on=bool(d.get("shk",true)); film=bool(d.get("film",true)); if int(d.get("q",-1))>=0: quality=int(d.q); seen.q=1
		for k in d.get("seen",[]): seen[k]=1
func _notification(n): if n==NOTIFICATION_WM_GO_BACK_REQUEST and ui: ui._key(KEY_ESCAPE)
# ---- pintar
func _ray(p:Vector2):
	p=p*Vector2(view.size)/get_viewport().get_visible_rect().size; return paint.uv_of(cam.project_ray_origin(p),cam.project_ray_normal(p))
var ptg=null; var psm=null; var pz:=1.0 # trazo estabilizado: la pintura persigue al dedo con suavidad
func paint_down(p): var m=_ray(p); if m!=null: ptg=m; psm=m; paint.lastuv=m; paint.begin(m)
func paint_move(p): var m=_ray(p); if m!=null: ptg=m
func paint_up(): if psm!=null and ptg!=null: paint.move(ptg); ptg=null; psm=null; paint.end()
func paint_cancel(): ptg=null; psm=null; paint.end()
func _stab(dt): if psm!=null and ptg!=null and paint.painting: psm=psm.lerp(ptg,1-exp(-dt*(26.0 if ui.touch else 45.0))); paint.lastuv=psm; paint.move(psm)
func paint_hover(p): var m=_ray(p); if m!=null and not paint.painting: paint.lastuv=m; paint.aim(m)
func pan(d:Vector2): pcam+=Vector2(-d.x,d.y)*.006
# ---- bucle
func _physics_process(dt):
	var i=pl.inp
	var _u=Time.get_ticks_usec(); calle.tick(dt); if bot: bot.perf2=lerpf(bot.perf2,float(Time.get_ticks_usec()-_u),.02)
	if bot and bot.mode!="ui": bot.tick(dt); return
	var mv=Vector2.ZERO; var play=ui.mode=="play"
	if play:
		if ui.stick.on: mv=((ui.stick.p-ui.stick.o)/74.0).limit_length(1.0); if mv.length()<.12: mv=Vector2.ZERO
		var kx=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)); var ky=float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)); if kx!=0 or ky!=0: mv=Vector2(kx,ky).normalized()
		var j=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)); if j.length()>.22: mv=j.limit_length(1.0)
		var r=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y)); if r.length()>.2: ui.look+=r*dt*2.6
		for k in [["jump",KEY_SPACE,JOY_BUTTON_A],["crouch",KEY_CTRL,JOY_BUTTON_B],["trick",KEY_F,JOY_BUTTON_X],["act",KEY_E,JOY_BUTTON_Y]]:
			var h=Input.is_physical_key_pressed(k[1]) or Input.is_joy_button_pressed(0,k[2]); if h and not seen.get("h_"+k[0],false): pressed[k[0]]=true
			if h: seen["h_"+k[0]]=true
			else: seen.erase("h_"+k[0])
	i.move=mv; pl.camyaw=yaw; i.walk=Input.is_physical_key_pressed(KEY_SHIFT); i.jump=pressed.has("jump"); i.crouch=pressed.has("crouch"); i.trick=pressed.has("trick"); i.trickh=ui.held.has("trick") or ui.held.has("front") or Input.is_physical_key_pressed(KEY_F) or Input.is_joy_button_pressed(0,JOY_BUTTON_X); i.jumph=ui.held.has("jump") or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A); i.crouchh=ui.held.has("crouch") or ui.held.has("front") or Input.is_physical_key_pressed(KEY_CTRL) or Input.is_joy_button_pressed(0,JOY_BUTTON_B)
	if pressed.has("act"): do_act()
	pressed.clear(); _context()
func _context():
	act_kind=""; near_name=""; nseat=null; ntag={}; if ui.mode!="play" or pl.st not in [Player.GROUND,Player.AIR,Player.SLIDE]: return
	if not calle.ready_: return
	if not calle.hostile().is_empty():
		act_kind="spray"; if not seen.has("t_spray"): seen.t_spray=1; ui.tip("¡Te tienen! Toca la lata para rociarles la cara, o corre",5)
		return
	if pl.veh==0 and pl.global_position.distance_to(calle.mika.global_position)<2.3 and pl.st==Player.GROUND: act_kind="talk"; return
	ntag=calle.near_tag(); if not ntag.is_empty() and pl.st==Player.GROUND: act_kind="tag"; return
	nspot=paint.near_spot(pl.global_position)
	if not nspot.is_empty():
		near_name=String(nspot.name).to_upper()
		if pl.st==Player.GROUND:
			act_kind="can"
			if not seen.has("t_paint"): seen.t_paint=1; ui.tip("Este muro se puede pintar. Toca el botón de la lata" if ui.touch else "Este muro se puede pintar. Presiona E",5)
	elif pl.veh==0: for s in w.data.seats: if pl.global_position.distance_to(Vector3(s[0],s[1],s[2]))<1.15: nseat=s; act_kind="sit"
var ntag:={}; var cas:=[]
func do_act():
	if act_kind=="spray": calle.spray(); return
	if act_kind=="talk": calle.talk(); return
	if act_kind=="tag": calle.do_tag(ntag); return
	if act_kind=="can":
		if pl.veh>0: pl.set_vehicle(pl.veh)
		paint.open(nspot); pcam=Vector2.ZERO; paint.lastuv=nspot.sz/2; ui.set_mode("paint"); if not seen.has("t_p2"): seen.t_p2=1; ui.tip("Desliza para pintar. Abajo cambias color, cap y distancia",6)
	elif act_kind=="sit" and nseat!=null: pl.sit(nseat); ui.tip("Descansa y disfruta la noche. Muévete para levantarte",3)
func _process(dt):
	tt+=dt; dt=minf(dt,.05); _camera(dt); w.update(cam,pl.global_position,dt,.34); w.char_light(pl.rig.mat,pl.global_position,dt); fin.set_shader_parameter("tm",tt); post.set_shader_parameter("tm",tt); fin.set_shader_parameter("film",1.0 if film else 0.0); var sv=clampf((pl.spd-6.5)/7.0,0,1) if ui.mode=="play" and shake_on else 0.0; fin.set_shader_parameter("speed",sv); _sound(dt); _late(dt)
	if OS.has_feature("mobile") and Input.get_accelerometer().length()>24 and ui.mode=="paint": paint.shake()
	_stab(dt)
	if saveT>0: saveT-=dt; if saveT<=0: _save()
	fps=lerpf(fps,1.0/maxf(dt,.001),.02); if quality<2 and tt>6 and not bot and fmod(tt,2.0)<dt: # resolucion dinamica
		if fps<38 and scale3>[.5,.62,.8][quality]: scale3-=.05; _vsize()
		elif fps>57 and scale3<[.85,1.0,1.0][quality]: scale3+=.02; _vsize()
func _camera(dt):
	if bot and bot.mode=="film":
		bot.late(); return
	if bot and bot.cu!=Vector3.ZERO: var hh=pl.rig.bone_w("handR").origin; cam.global_position=hh+Basis(Vector3.UP,pl.yaw)*bot.cu; cam.look_at(hh); cam.fov=38; ui.visible=false; return
	var P=pl.global_position+Vector3.UP*pl.stepoff*.5; var lk=ui.look; ui.look=Vector2.ZERO; trauma=maxf(0,trauma-dt*1.6)
	if ui.mode=="title":
		var a=PI+.55+sin(tt*.12)*.25; var c=P+Vector3(sin(a)*-1.0,0,cos(a)*-1.0)*2.9+Vector3.UP*1.05; cam.global_position=c; cam.look_at(P+Vector3(0,1.22,0)+cam.global_basis.x*-.95); cam.fov=44; return
	if ui.mode=="talk": # de lado, los dos en cuadro
		var A=pl.global_position; var B=calle.mika.global_position; var m=(A+B)*.5+Vector3.UP*1.35; var ab=(B-A); ab.y=0; ab=ab.normalized(); var sd=ab.cross(Vector3.UP); var c1=_block(m,m+sd*1.75-ab*.75+Vector3.UP*.12); var c2=_block(m,m-sd*1.75-ab*.75+Vector3.UP*.12); var c=c1 if c1.distance_to(m)>=c2.distance_to(m)-.05 else c2; cam.global_position=cam.global_position.lerp(c,1-exp(-dt*7)); cam.look_at(m+ab*.25-Vector3.UP*.12); cam.fov=lerpf(cam.fov,46,1-exp(-dt*6)); foc=P+Vector3.UP*1.4; return
	if pl.st==Player.PAINT and not paint.cur.is_empty():
		var s=paint.cur; var m=paint.lastuv; var vis_=Vector2(1.55,.75); var tgt=s.o+s.u*(clampf(paint.target.dot(s.u)-s.o.dot(s.u),-s.sz.x/2,s.sz.x/2))+Vector3.UP*(clampf(paint.target.y-s.o.y,.7,maxf(.7,s.sz.y-.6))); if paint.painting or ui.touch==false: tgt=tgt
		var d=(tgt-foc); var k=1-exp(-dt*(1.1 if paint.painting else 2.2)); var ex=maxf(0,absf(d.dot(s.u))-vis_.x*(.72 if paint.painting else .5)); var ey=maxf(0,absf(d.y)-vis_.y*.6); if pl.tst<.5: foc=foc.lerp(tgt,1-exp(-dt*7))
		else: foc+=s.u*signf(d.dot(s.u))*ex*k*2.2+Vector3.UP*signf(d.y)*ey*k*2.2; foc+=s.n*(-(foc-s.o).dot(s.n))*k
		foc+=s.u*pcam.x+Vector3.UP*pcam.y; pcam=Vector2.ZERO; foc.y=clampf(foc.y,s.o.y+.5,s.o.y+s.sz.y); var c=foc+s.n*2.75*pz+s.u*.90*pz+Vector3.UP*.22; c=_block(foc+s.n*.4,c); cam.global_position=cam.global_position.lerp(c,1-exp(-dt*8)); cam.fov=lerpf(cam.fov,54,1-exp(-dt*6)); var b=cam.global_basis.orthonormalized().get_rotation_quaternion().slerp(Basis.looking_at(foc+s.u*.32-cam.global_position).get_rotation_quaternion(),1-exp(-dt*10)); cam.global_basis=Basis(b); yaw=atan2(s.n.x,s.n.z); return
	if pl.st==Player.SKETCH: var c=P+Vector3.UP*1.52+pl.fwd()*1.55+pl.fwd().rotated(Vector3.UP,PI/2)*.75; c=_block(P+Vector3.UP*1.3,c); cam.global_position=cam.global_position.lerp(c,1-exp(-dt*5)); var t=P+Vector3.UP*1.22; var sd=(t-cam.global_position).cross(Vector3.UP).normalized(); cam.look_at(cam.global_position+(cam.global_position.direction_to(t+sd*.62))); cam.fov=lerpf(cam.fov,48,1-exp(-dt*5)); return
	nolook=0.0 if lk.length()>.0005 else nolook+dt; yaw-=lk.x; pitch=clampf(pitch-lk.y,-1.15,.62)
	var hs=Vector2(pl.velocity.x,pl.velocity.z).length(); if nolook>.9 and hs>2.0 and pl.st!=Player.HANG:
		var want=atan2(-pl.velocity.x,-pl.velocity.z); var df=angle_difference(yaw,want); if absf(df)<2.5: yaw+=df*(1-exp(-dt*(.9 if pl.veh==0 else 1.7)*clampf(hs/6,0,1.3)))
		pitch=lerpf(pitch,-.12,1-exp(-dt*.7))
	var dist=[3.3,3.9,4.3][pl.veh]+clampf(hs-5,0,6)*.10; if pl.st==Player.SIT: dist=3.8
	var piv=P+Vector3.UP*([1.42,1.35,1.30][pl.veh]); foc=foc.lerp(piv,1-exp(-dt*Vector3(16,0,0).x)); foc.y=lerpf(foc.y,piv.y,1-exp(-dt*9)) if absf(piv.y-foc.y)<1.2 else piv.y
	var B=Basis.from_euler(Vector3(pitch,yaw,0)); var sh=B.x*.32; var c=foc+sh+B.z*dist; var hitc=_block(foc,c); var r=(hitc-foc).length()/maxf((c-foc).length(),.01); cd=minf(lerpf(cd,1.0,1-exp(-dt*4)),r) if r<cd else lerpf(cd,r,1-exp(-dt*4)); var fin=foc+(c-foc)*cd
	cam.global_position=fin; cam.global_basis=B; roll=lerpf(roll,(-pl.wr.s*.10 if pl.st==Player.WALLRUN else pl.lean*.12 if pl.veh==2 else 0.0) if shake_on else 0.0,1-exp(-dt*7)); cam.rotate_object_local(Vector3.BACK,roll)
	if shake_on and trauma>0: var a=trauma*trauma; cam.translate_object_local(Vector3(sin(tt*61)*.05,sin(tt*73)*.06,0)*a); cam.rotate_object_local(Vector3.BACK,sin(tt*47)*.02*a)
	fovv=lerpf(fovv,62.0+clampf((hs-4)/7,0,1)*(13.0 if shake_on else 4.0),1-exp(-dt*4)); cam.fov=fovv
	pl.vis.visible=cam.global_position.distance_to(P+Vector3.UP*1.3)>.55
var _cq:PhysicsShapeQueryParameters3D
func _block(a:Vector3,b:Vector3)->Vector3: # camara sin atravesar paredes (barrido de esfera)
	if not _cq: _cq=PhysicsShapeQueryParameters3D.new(); _cq.shape=SphereShape3D.new(); _cq.shape.radius=.17; _cq.collision_mask=1
	_cq.transform=Transform3D(Basis(),a); _cq.motion=b-a; var r=get_world_3d().direct_space_state.cast_motion(_cq); return a+(b-a)*(r[0] if r.size()>0 else 1.0)
# ---- sonido
func _st(n)->AudioStream: return load("res://audio/%s.ogg"%n)
func _audio():
	for b in ["Music","SFX","Amb"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count-1,b); AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	for i in 2: var p=AudioStreamPlayer.new(); p.bus="Music"; p.volume_db=-60; add_child(p); mps.append(p)
	song(0,2.5)
	for n in ["step0","step1","step2","step3","land","grab","whoosh","bump","ollie","skland","ball0","ball1","ball2","cap","ui","win","trick","page","train","whistle","psst","alert"]: au[n]=_st(n)
	for i in 10: var p=AudioStreamPlayer.new(); p.bus="SFX"; add_child(p); parts.append(p)
	for n in ["roll","grind","free","spray","mark","city"]: var p=AudioStreamPlayer.new(); p.stream=_st(n); p.stream.loop=true; p.volume_db=-60; p.bus="Amb" if n=="city" else "SFX"; add_child(p); loops[n]=p
	loops.city.volume_db=-16; loops.city.play(); _vol()
func _vol(): AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"),linear_to_db(maxf(vol*vol*.75,.0001))); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"),-3)
func sfx(n:String,v:=1.0,pv:=.06):
	if not au.has(n): return
	var p:AudioStreamPlayer=parts[pi]; pi=(pi+1)%parts.size(); p.stream=au[n]; p.volume_db=linear_to_db(clampf(v,.001,1.5)); p.pitch_scale=randf_range(1-pv,1+pv); p.play()
func _loop(n,v:float,pitch_:=1.0):
	var p=loops[n]; var t=linear_to_db(maxf(v,.001)); p.volume_db=lerpf(p.volume_db,t,.25); p.pitch_scale=pitch_; if v>.01 and not p.playing: p.play()
	elif v<=.01 and p.playing and p.volume_db<-45: p.stop()
const SONGS=[["m1","KURENAI DRIVE",53.3],["m2","MEDIANOCHE",64.0],["m3","AEROSOL",40.9],["m4","RAMEN A LAS 3",46.8],["m5","RIEL",51.4]]; var mps:=[]; var mg:=[0.0,0.0]; var mi_:=0; var cur_:=0; var back_:=-1; var songT:=0.0; var xf:=2.0; var hotT:=0.0
func song(i:int,f:=2.0): cur_=i; songT=0; xf=f; mi_=1-mi_; var s=_st(SONGS[i][0]); s.loop=true; mps[mi_].stream=s; mps[mi_].play(); if ui and started: ui.radio(SONGS[i][1])
func next_song(): song([1,4,3,3,0][cur_],2.5)
var ballT:=0.0
func _sound(dt):
	var gr=pl.is_on_floor(); _loop("roll",clampf(pl.spd/9.0,0,1)*.8 if pl.veh==1 and gr and pl.st==Player.GROUND else 0.0,clampf(.7+pl.spd*.05,.7,1.4)); _loop("grind",.6 if not pl.grind.is_empty() else 0.0,clampf(.8+pl.spd*.04,.8,1.3)); _loop("free",clampf(pl.spd/8,0,1)*.40 if pl.veh==2 and gr and pl.ax<.3 else 0.0,clampf(pl.spd/6,.5,1.8)); var pn=paint.painting and paint.shakeT<=0; _loop("spray",(.55*(.4+.6*paint.press_)) if pn and paint.tool=="can" else 0.0,{skinny=1.25,soft=1.0,fat=.8,calig=1.1}[paint.cap]); _loop("mark",.35 if pn and paint.tool!="can" and paint.speedv>.0 else 0.0,1.0 if paint.tool=="marker" else .7)
	if paint.shakeT>0 and not paint.cur.is_empty(): ballT-=dt; if ballT<=0: ballT=.088; sfx("ball%d"%(randi()%3),.45,.08)
	# radio: cada rola suena dos vueltas; si te persiguen entra AEROSOL y al calmarse vuelve la anterior
	var hot=calle.ready_ and calle.npcs.any(func(e): return (e.kind=="rival" and e.st in ["chase","wind"]) or (e.kind=="guard" and e.st=="chase")); hotT=hotT+dt if hot else maxf(-6.0,hotT-dt if hotT<=0 else 0.0)
	if hotT>.8 and cur_!=2: back_=cur_; song(2,.8)
	elif hotT<=-6.0 and cur_==2 and back_>=0: song(back_,2.5); back_=-1
	songT+=dt; if cur_!=2 and songT>SONGS[cur_][2]*2-3: next_song()
	for i in 2: var t=1.0 if i==mi_ else 0.0; mg[i]=move_toward(mg[i],t,dt/xf); mps[i].volume_db=linear_to_db(maxf(.0008,sin(mg[i]*PI/2)*(.72 if ui.mode in ["talk","menu"] else 1.0)))
	for i in 2: if mg[i]<=0 and i!=mi_ and mps[i].playing: mps[i].stop()
	if w.ttrain>25.9 and absf(w.train.position.x)>219: sfx("train",.35,.02)
# ---- efectos
var dust:=[]; var di:=0
func _parts():
	var dm=ShaderMaterial.new(); dm.shader=load("res://shaders/mist.gdshader"); dm.render_priority=4; dm.set_shader_parameter("noise_tex",w.no); dm.set_shader_parameter("mode",1.0); sparkm=StandardMaterial3D.new(); sparkm.shading_mode=0; sparkm.albedo_color=Color(1,.75,.3)
	for i in 8: var m=MeshInstance3D.new(); m.mesh=QuadMesh.new(); m.material_override=dm.duplicate(); m.cast_shadow=0; m.visible=false; add_child(m); dust.append({n=m,t=9.0,s=1.0,v=Vector3.ZERO})
	for i in 14: var m=MeshInstance3D.new(); m.mesh=BoxMesh.new(); m.mesh.size=Vector3(.012,.012,.07); m.material_override=sparkm; m.cast_shadow=0; m.visible=false; add_child(m); dust.append({n=m,t=9.0,s=-1.0,v=Vector3.ZERO})
func _puff(p:Vector3,s:float,c:=Color(.75,.65,.95,.35)): var d=dust[di%8]; di+=1; d.t=0.0; d.s=s; d.n.position=p; d.v=Vector3(randf_range(-.4,.4),.5,randf_range(-.4,.4)); d.n.visible=true; d.n.material_override.set_shader_parameter("col",c)
func _spark(p:Vector3): var d=dust[8+randi()%14]; d.t=0.0; d.n.position=p; d.v=-pl.fwd()*randf_range(1,3)+Vector3(randf_range(-1.4,1.4),randf_range(1,3),randf_range(-1.4,1.4)); d.n.visible=true
func _fx(k:String,p:Vector3,v:float):
	match k:
		"step": sfx("step%d"%(randi()%4),.18+.5*v,.12); if v>.6: _puff(p,.35,Color(.7,.6,.95,.18))
		"land": sfx("land",.25+.7*v); trauma=minf(1,trauma+(.10 if v<.5 else .40)); _puff(p,.6+.6*v)
		"jump": sfx("step1",.4); sfx("whoosh",.25)
		"grab": sfx("grab",.5)
		"slide": sfx("whoosh",.5); _puff(p,.8)
		"bump": sfx("bump",.7); trauma=minf(1,trauma+.35)
		"push": sfx("step2",.35,.2)
		"ollie": sfx("ollie",.8 if pl.veh==1 else .35)
		"skland": sfx("skland" if pl.veh==1 else "land",.35+.5*v); trauma=minf(1,trauma+.15*v+.08); _puff(p,.6)
		"grind": sfx("skland",.6); trauma=minf(1,trauma+.15)
		"spark": for i in 2: _spark(p)
		"powder": if randf()<.35: _puff(p,.45,Color(.8,.75,.95,.22))
		"cap": sfx("cap",v)
		"mount": sfx("grab",.4); if v==1: sfx("skland",.4)
func _enter_tree(): process_priority=10
func _late(dt):
	for d in dust:
		if d.t>=2: continue
		d.t+=dt; d.n.position+=d.v*dt
		if d.s>0:
			d.n.global_basis=cam.global_basis.scaled(Vector3.ONE*d.s*(.5+d.t*1.8)); d.n.material_override.set_shader_parameter("tm",d.t)
		else:
			d.v.y-=9*dt; d.n.look_at(d.n.position+d.v+Vector3(.001,0,.001))
		if d.t>(.55 if d.s>0 else .35):
			d.t=9; d.n.visible=false
