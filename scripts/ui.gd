class_name UI extends Control
# Interfaz tactil / teclado / mando. Todo dibujado a mano, con trazo tembloroso.
var g; var f:Font; var mode:="title"; var S:=1.0; var W:=1280.0; var H:=720.0; var ins:=Vector4.ZERO; var touch:=false; var fing:={}; var btn:=[]; var stick:={on=false,o=Vector2.ZERO,p=Vector2.ZERO}; var look:=Vector2.ZERO; var t:=0.0; var held:={}; var msgs:=[]; var hint:=""; var hintT:=0.0; var fadeb:=1.0; var toast:=""; var toastT:=0.0
var book:SubViewport; var bpen:Paint.Pen; var bhist:=[]; var bs:={}; var bsize:=1; var bcol:=1; var blast=null; var btool:="marker"; var ft:Font; var fh:Font; var fadeto:=0.0; var dlg:={}; var ban:={t=9.0}; var al_:=[]; var newm:=0.0; var mapv:SubViewport; var rad:ColorRect; var radm:ShaderMaterial; var lveh:=0; var pinch:=0.0; var mapr:=[]; var prow:=0
const INK:=Color(.055,.03,.11); const PK:=Color("ff4f9f"); const CY:=Color("5ad8ff"); const CR:=Color("fff0d2"); const YL:=Color("ffd23a"); const VI:=Color("6a3ad8")
func setup(game):
	g=game; var nb=load("res://tex/noto_black.otf"); f=load("res://tex/ui.ttf"); ft=load("res://tex/title.ttf"); fh=load("res://tex/hand.ttf"); for q in [f,ft,fh]: q.fallbacks=[nb]
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter=MOUSE_FILTER_IGNORE; touch=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	book=SubViewport.new(); book.size=Vector2i(1000,720); book.transparent_bg=true; book.disable_3d=true; book.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE; book.render_target_update_mode=SubViewport.UPDATE_ONCE; bpen=Paint.Pen.new(); book.add_child(bpen); add_child(book)
	if FileAccess.file_exists("user://book.png"): var im=Image.load_from_file("user://book.png"); if im: bpen.base=ImageTexture.create_from_image(im); _bflush(); g.paint.guide=ImageTexture.create_from_image(im)
	mapv=SubViewport.new(); mapv.size=Vector2i(1024,1024); mapv.disable_3d=true; mapv.render_target_update_mode=SubViewport.UPDATE_ONCE; var mn=Node2D.new(); mn.draw.connect(_mapdraw.bind(mn)); mapv.add_child(mn); add_child(mapv); rad=ColorRect.new(); radm=ShaderMaterial.new(); radm.shader=load("res://shaders/radar.gdshader"); radm.set_shader_parameter("map",mapv.get_texture()); rad.material=radm; rad.show_behind_parent=true; rad.mouse_filter=2; rad.visible=false; add_child(rad)
	var c=FileAccess.get_file_as_bytes("res://data/col.bin").to_float32_array()
	for i in range(0,c.size(),17): if c[i]<.5 and c[i+2]+c[i+5]>2.2 and minf(c[i+4],c[i+6])>1.4 and absf(c[i+1])<54 and absf(c[i+3])<54: mapr.append([Rect2(c[i+1]-c[i+4],c[i+3]-c[i+6],c[i+4]*2,c[i+6]*2),c[i+2]+c[i+5]])
const ZC={kai=Color(.28,.55,.95),kuro=Color(.85,.62,.15),kitsu=Color(.90,.30,.60),doku=Color(.42,.78,.25)}
func _mapdraw(n:Node2D): # plano del barrio (112 m) coloreado por dueño
	var k=1024.0/112.0; var q=func(r:Rect2): return Rect2((Vector2(-r.end.x,-r.end.y)+Vector2(56,56))*k,r.size*k)
	n.draw_rect(Rect2(0,0,1024,1024),Color(.13,.17,.30))
	for z in Calle.Z: var c=Color(ZC.kai if g.calle and g.calle.zst[z.id].won else ZC[z.gang if z.gang!="" else "kai"]); n.draw_rect(q.call(Rect2(6.5 if z.sx>0 else -56,6.5 if z.sz>0 else -56,49.5,49.5)),c.darkened(.55))
	for m in mapr: var o=Calle.zone_at(Vector3(m[0].get_center().x,0,m[0].get_center().y)); var c=ZC.kai if g.calle and g.calle.zst[o.id].won else ZC[o.gang if o.gang!="" else "kai"]; var r=q.call(m[0]); n.draw_rect(r,c.lerp(Color(.80,.86,1.0),.15+clampf(m[1]/26,0,.4)).darkened(.22)); n.draw_rect(r,Color(.05,.06,.14),false,2.0)
	for i in range(-6,7): if absi(i)>0: n.draw_rect(q.call(Rect2(-.12,i*8.0-1,.24,2)),Color(1,1,1,.35)); n.draw_rect(q.call(Rect2(i*8.0-1,-.12,2,.24)),Color(1,1,1,.35))
func remap_(): for c in mapv.get_children(): c.queue_redraw(); mapv.render_target_update_mode=SubViewport.UPDATE_ONCE
func zone_banner(z,sub:String): ban={t=0.0,n=z.name,s=sub,c=z.col}
var rn:=""; var rt:=9.0
func radio(n:String): rn=n; rt=0.0
func alert(s:String): al_.append({s=s,t=0.0}); if al_.size()>2: al_.pop_front()
func dialog(who:String,L:Array): dlg={w=who,l=L,i=0,c=0.0}; set_mode("talk")
func _bflush(): bpen.queue_redraw(); book.render_target_update_mode=SubViewport.UPDATE_ONCE
func P(x:float,y:float)->Vector2: return Vector2(x,y)*S
func say(s:String,pts:int):
	if msgs.size()>0 and msgs[-1].t<.25 and msgs[-1].s==s: return
	msgs.append({s=s,p=pts,t=0.0}); if msgs.size()>4: msgs.pop_front()
func tip(s:String,d:=5.0): hint=s; hintT=d
func big(s:String): toast=s; toastT=3.2
func set_mode(m:String): mode=m; fing.clear(); held.clear(); stick.on=false; _layout(); g.on_mode(m)
func _layout():
	var vs=get_viewport_rect().size; S=minf(vs.y/720.0,vs.x/1060.0); W=vs.x/S; H=vs.y/S; btn.clear(); var L=0.0; var RR=0.0
	if OS.has_feature("mobile"): var sa=DisplayServer.get_display_safe_area(); var ws=DisplayServer.window_get_size(); if ws.x>0: L=clampf(float(sa.position.x)/ws.x*W,0,70); RR=clampf(float(ws.x-sa.end.x)/ws.x*W,0,70)
	ins=Vector4(L,0,RR,0); var R=W-RR; var B=H
	match mode:
		"play":
			if touch:
				var v=g.pl.veh if g.pl else 0; _b("jump",R-104,B-108,64,["SALTAR","OLLIE","SALTO"][v],"jump"); _b("crouch",R-236,B-78,46,["DESLIZAR","DERRAPE","FRENO"][v],"slide"); _b("trick",R-216,B-196,48,["TRUCO","TRUCO","CABALLITO"][v],"flip" if v<2 else "wheel"); _b("act",R-92,B-252,52,"","hand")
				if v==2: _b("front",R-338,B-112,42,"NARIZ","front")
			_b("skate",R-52,150,34,"","skate"); _b("bike",R-52,226,34,"","bike")
			_b("map",R-52,48,30,"","map"); _b("book",R-122,48,30,"","book"); _b("menu",R-192,48,30,"","pause")
		"paint":
			_b("done",R-74,50,44,"","ok"); _b("undo",R-160,46,32,"","undo"); _b("guide",R-232,46,32,"","eye"); _b("shake",R-60,B-150,46,"","shake")
			_b("t_can",L+54,150,38,"","can"); _b("t_marker",L+54,236,38,"","marker"); _b("t_mop",L+54,322,38,"","mop")
		"book": _b("done",R-74,50,44,"","ok"); _b("undo",R-160,46,32,"","undo"); _b("clear",R-232,46,32,"","trash"); for i in 3: _b("sz%d"%i,R-60,190+i*84,34,"","dot%d"%i)
		"talk": pass
		"map","menu": _b("back",R-74,50,40,"","x")
func _b(id,x,y,r,l,ic): btn.append({id=id,c=Vector2(x,y),r=float(r),l=l,ic=ic})
func _hit(p:Vector2)->String:
	var b="";var bd=1e9
	for k in btn: var d=p.distance_to(k.c); if d<k.r*1.22 and d<bd: b=k.id; bd=d
	return b
func pal_rect()->Rect2: var n=Paint.COLORS.size(); var c=minf(50.0,(W-ins.x-ins.z-330)/n); return Rect2(W/2-n*c/2,H-74,n*c,58)
func cap_rect()->Rect2: return Rect2(ins.x+22,H-196,300,46)
func dist_rect()->Rect2: return Rect2(W-ins.z-84,H-470,48,230)
func book_rect()->Rect2: var h=minf(H-150,520.0); var w=h/.72; return Rect2(W-ins.z-130-w,84,w,h)
func _input(e):
	if not g: return
	if e is InputEventScreenTouch:
		touch=true; if btn.is_empty() or (mode=="play" and _hit(Vector2(-99,-99))=="" and not btn.any(func(b): return b.id=="jump")): _layout()
		if e.pressed: _down(e.index,e.position/S)
		else: _up(e.index,e.position/S)
	elif e is InputEventScreenDrag: _drag(e.index,e.position/S,e.relative/S)
	elif e is InputEventMouseButton:
		if e.button_index==1:
			if e.pressed: _down(100,e.position/S)
			else: _up(100,e.position/S)
		elif e.button_index==2:
			if e.pressed: fing[101]={r="cam"}
			else: fing.erase(101)
		elif mode=="paint" and e.pressed and e.button_index in [4,5]: g.paint.dist=clampf(g.paint.dist+(.025 if e.button_index==4 else -.025),.05,.40)
	elif e is InputEventMouseMotion:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: look+=e.screen_relative*.0026
		elif fing.has(101):
			if mode=="paint": g.pan(e.relative/S)
			else: look+=e.screen_relative*.004
		elif fing.has(100): _drag(100,e.position/S,e.relative/S)
		elif mode=="paint" and not fing.has(100): g.paint_hover(e.position)
	elif e is InputEventKey and e.pressed and not e.echo: _key(e.physical_keycode)
func _key(k):
	if mode=="title": g.start(); return
	if mode=="talk": _down(99,Vector2.ZERO); return
	match k:
		KEY_ESCAPE:
			if mode=="play": press("menu")
			else: press("done" if mode in ["paint","book"] else "back")
		KEY_M: if mode in ["play","map"]: press("map" if mode=="play" else "back")
		KEY_B:
			if mode=="play": press("book")
			elif mode=="book": press("done")
		KEY_1,KEY_2: if mode=="play": press("skate" if k==KEY_1 else "bike")
		KEY_Z: if mode in ["paint","book"]: press("undo")
		KEY_G: if mode=="paint": press("guide")
		KEY_X: if mode=="paint": var o=["skinny","soft","fat","calig"]; g.paint.set_cap(o[(o.find(g.paint.cap)+1)%4])
		KEY_T: if mode=="paint": var o=["can","marker","mop"]; press("t_"+o[(o.find(g.paint.tool)+1)%3])
		KEY_R: if mode=="paint": press("shake")
		KEY_BRACKETRIGHT,KEY_C: if mode=="paint": g.paint.set_color((g.paint.col+1)%Paint.COLORS.size())
		KEY_BRACKETLEFT,KEY_V: if mode=="paint": g.paint.set_color((g.paint.col+Paint.COLORS.size()-1)%Paint.COLORS.size())
func _down(i,p:Vector2):
	if mode=="title": g.start(); return
	if mode=="talk":
		if dlg.c<String(dlg.l[dlg.i]).length(): dlg.c=999.0
		else: dlg.i+=1; dlg.c=0.0; g.sfx("ui",.4); if dlg.i>=dlg.l.size(): set_mode("play")
		return
	var b=_hit(p); if b!="": fing[i]={r="btn",b=b}; held[b]=true; press(b); return
	match mode:
		"play":
			if (touch or i<100) and p.x<W*.46 and p.y>H*.30: fing[i]={r="stick"}; stick={on=true,o=p,p=p}
			elif touch: fing[i]={r="cam"}
			else: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		"paint":
			var r=pal_rect(); if r.grow(8).has_point(p): var k=clampi(int((p.x-r.position.x)/r.size.x*Paint.COLORS.size()),0,Paint.COLORS.size()-1); g.paint.set_color(k); g.sfx("ui",.4); fing[i]={r="ui"}; return
			if g.paint.tool=="can":
				r=cap_rect(); if r.grow(6).has_point(p): g.paint.set_cap(["skinny","soft","fat","calig"][clampi(int((p.x-r.position.x)/r.size.x*4),0,3)]); fing[i]={r="ui"}; return
				r=dist_rect(); if r.grow(16).has_point(p): fing[i]={r="dist"}; _setdist(p); return
			var ps=0; for q in fing: if fing[q].r in ["paint","pan"]: ps+=1
			if ps>0:
				for q in fing: if fing[q].r=="paint": g.paint_cancel(); fing[q].r="pan"
				fing[i]={r="pan",p=p}; pinch=0.0; return
			fing[i]={r="paint",p=p}; g.paint_down(p*S)
		"book":
			var r=pal_rect(); if r.grow(8).has_point(p): bcol=clampi(int((p.x-r.position.x)/r.size.x*Paint.COLORS.size()),0,Paint.COLORS.size()-1); g.sfx("ui",.4); return
			if book_rect().has_point(p): fing[i]={r="draw"}; blast=null; bs={s=[]}; _bdraw(p)
		"menu": g.menu_tap(p,self)
		"map": pass
func _setdist(p): var r=dist_rect(); g.paint.dist=lerpf(.40,.05,clampf((p.y-r.position.y)/r.size.y,0,1))
func _drag(i,p:Vector2,rel:Vector2):
	if not fing.has(i): return
	match fing[i].r:
		"stick": stick.p=p; var d=p-stick.o; if d.length()>92: stick.o=p-d.normalized()*92
		"cam": look+=rel*.0052
		"paint": fing[i].p=p; g.paint_move(p*S)
		"pan":
			fing[i].p=p; g.pan(rel*.6); var pp=[]; for q in fing: if fing[q].r=="pan": pp.append(fing[q].p)
			if pp.size()>1: var dd=pp[0].distance_to(pp[1]); if pinch>0: g.pz=clampf(g.pz*pinch/maxf(dd,1.0),.55,1.7)
			if pp.size()>1: pinch=pp[0].distance_to(pp[1])
		"dist": _setdist(p)
		"draw": _bdraw(p)
func _up(i,p):
	if not fing.has(i): return
	var r=fing[i]; fing.erase(i)
	match r.r:
		"stick": stick.on=false
		"btn": held.erase(r.b)
		"paint": g.paint_up()
		"draw": if bs.s.size()>0: bhist.append(bs.s)
func press(b:String):
	if b in ["jump","crouch","trick","act","front"]: g.pressed[b]=true; return
	g.sfx("ui",.35)
	match b:
		"skate": g.pl.set_vehicle(1)
		"bike": g.pl.set_vehicle(2)
		"map": set_mode("map")
		"menu": set_mode("menu")
		"back": set_mode("play")
		"book":
			if g.pl.st==Player.GROUND and g.pl.veh==0: set_mode("book")
			else: tip("Bájate y quédate quieto para abrir el blackbook",2.5)
		"done":
			if mode=="paint": g.paint.close()
			elif mode=="book": _bsave()
			set_mode("play")
		"undo":
			if mode=="paint": g.paint.undo()
			elif not bhist.is_empty():
				bhist.pop_back(); bpen.todo.clear(); book.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE; for h in bhist: bpen.todo.append_array(h)
				_bflush()
		"clear": bhist.clear(); bpen.todo.clear(); book.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE; _bflush(); g.sfx("page",.8)
		"guide":
			if g.paint.guide: g.paint.gon=not g.paint.gon; g.paint.gpos=g.paint.lastuv
			else: tip("Primero haz un sketch en tu blackbook",2.5)
		"shake": g.paint.shake()
		"t_can","t_marker","t_mop": g.paint.set_tool(b.substr(2))
		"sz0","sz1","sz2": bsize=int(b.right(1))
func _bdraw(p):
	var r=book_rect(); var m=((p-r.position)/r.size).clamp(Vector2.ZERO,Vector2.ONE); g.pl.pt.pen=(m-Vector2(.5,.5))*2; var q=m*Vector2(1000,720); var c=Color(Paint.COLORS[bcol]); var rad=[4.5,10.0,26.0][bsize]; var br=g.paint.tex.mark; var a=blast if blast!=null else q; var n=maxi(1,int(a.distance_to(q)/(rad*.3)))
	for k in range(1,n+1): var e=[a.lerp(q,float(k)/n),Color(c.r*.92,c.g*.92,c.b*.92,.92),rad*randf_range(.94,1.05),randf()*TAU,br[randi()%4]]; bpen.todo.append(e); bs.s.append(e)
	blast=q; _bflush()
func _bsave(): var im=book.get_texture().get_image(); if im and not bhist.is_empty(): im.save_png("user://book.png"); g.paint.guide=ImageTexture.create_from_image(im); tip("Sketch guardado. En la pared toca el ojo para proyectarlo como guía",5)
func _process(dt):
	t+=dt; hintT-=dt; toastT-=dt; newm-=dt; rt+=dt; ban.t+=dt; fadeb=move_toward(fadeb,fadeto,dt*1.2); for a in al_: a.t+=dt
	al_=al_.filter(func(a): return a.t<4.5); if not dlg.is_empty(): dlg.c+=dt*46
	if g.pl and g.pl.veh!=lveh: lveh=g.pl.veh; if mode=="play": held.clear(); _layout()
	rad.visible=mode=="play" and visible
	for m in msgs: m.t+=dt
	msgs=msgs.filter(func(m): return m.t<1.9); queue_redraw()
# ---------------- dibujo
func jt(_s:float)->float: return 0.0
func txt(p:Vector2,s:String,z:float,c:=CR,al:=0,out:=5.0):
	var w=f.get_string_size(s,0,-1,int(z*S)).x; var q=p*S; if al==1: q.x-=w/2
	elif al==2: q.x-=w
	if out>0: draw_string_outline(f,q,s,0,-1,int(z*S),int(out*S*1.6),Color(INK,c.a))
	draw_string(f,q,s,0,-1,int(z*S),c)
func slab(r:Rect2,c:Color,sk:=12.0,line:=true):
	var a=PackedVector2Array([P(r.position.x+sk+jt(1),r.position.y+jt(2)),P(r.end.x+sk*.4+jt(3),r.position.y+jt(4)),P(r.end.x-sk*.4+jt(5),r.end.y+jt(6)),P(r.position.x+jt(7),r.end.y+jt(8))]); draw_colored_polygon(a,c)
	if line: a.append(a[0]); draw_polyline(a,Color(INK,c.a),3*S,true)
func blobc(c:Vector2,r:float,col:Color,edge:Color,_sd:float): # boton de vidrio oscuro con aro
	draw_circle(c*S,(r+2)*S,Color(.02,.03,.08,col.a*.35),true,-1,true); draw_circle(c*S,r*S,col,true,-1,true); draw_arc(c*S,(r-1.5)*S,0,TAU,40,edge,2.4*S,true)
func big_(p:Vector2,s:String,z:float,c:Color,al:=1,fo:Font=null): # titulares
	fo=fo if fo else ft; var w=fo.get_string_size(s,0,-1,int(z*S)).x; var q=p*S; q.x-=w*(.5 if al==1 else 1.0 if al==2 else 0.0); draw_string_outline(fo,q+Vector2(0,3)*S,s,0,-1,int(z*S),int(9*S),Color(.03,.04,.12,c.a*.8)); draw_string(fo,q,s,0,-1,int(z*S),c)
func star(c:Vector2,r:float,col:Color):
	var a=PackedVector2Array(); for i in 10: a.append((c+Vector2(sin(i*PI/5),-cos(i*PI/5))*(r if i%2==0 else r*.45))*S)
	draw_colored_polygon(a,col)
func line(c:Vector2,k:float,pts:Array,col:Color,w:=4.0):
	var a=PackedVector2Array(); for q in pts: a.append((c+Vector2(q[0],q[1])*k)*S)
	draw_polyline(a,INK,(w+4)*S,true); draw_polyline(a,col,w*S,true)
func circ(c:Vector2,r:float,col:Color,w:=0.0):
	if w>0: draw_arc(c*S,r*S,0,TAU,24,INK,(w+4)*S,true); draw_arc(c*S,r*S,0,TAU,24,col,w*S,true)
	else: draw_circle(c*S,r*S,col)
func icon(n:String,c:Vector2,r:float,col:Color):
	var k=r/40.0
	match n:
		"jump": line(c,k,[[0,20],[0,-18]],col,6); line(c,k,[[-16,-4],[0,-21],[16,-4]],col,6)
		"slide": line(c,k,[[-20,-8],[0,10],[20,-8]],col,6)
		"flip": draw_arc(c*S,17*k*S,.4,5.2,20,INK,9*S,true); draw_arc(c*S,17*k*S,.4,5.2,20,col,5*S,true); line(c,k,[[4,-20],[17,-12],[7,-2]],col,5)
		"hand": icon({can="can",sit="sit",sketch="book",spray="can",tag="marker",talk="talk"}.get(g.act_kind,"can"),c,r,col)
		"talk": line(c,k,[[-20,-14],[20,-14],[20,10],[2,10],[-10,20],[-8,10],[-20,10],[-20,-14]],col,4); for x in [-9,0,9]: circ(c+Vector2(x,-2)*k,2.6*k,col)
		"wheel": circ(c+Vector2(-12,12)*k,11*k,col,4); line(c,k,[[-12,12],[4,-16],[14,-20]],col,5); line(c,k,[[12,2],[20,-8],[24,4]],col,4)
		"front": circ(c+Vector2(12,12)*k,11*k,col,4); line(c,k,[[12,12],[-6,-16],[-16,-18]],col,5)
		"sit": line(c,k,[[-14,-20],[-14,4],[12,4],[12,20]],col,5); circ(c+Vector2(-12,-22)*k,5*k,col)
		"skate": line(c,k,[[-26,-8],[-17,1],[17,1],[26,-8]],col,5); for x in [-12,12]: circ(c+Vector2(x,11)*k,5*k,col)
		"bike":
			for x in [-16,16]: circ(c+Vector2(x,8)*k,10*k,col,3)
			line(c,k,[[-16,8],[-6,-8],[10,-8],[0,8],[-16,8]],col,3); line(c,k,[[16,8],[9,-14],[17,-16]],col,3)
		"map": line(c,k,[[-19,-13],[-7,-18],[7,-12],[19,-17],[19,13],[7,18],[-7,12],[-19,17],[-19,-13]],col,4)
		"book": line(c,k,[[0,-13],[-19,-17],[-19,12],[0,17],[19,12],[19,-17],[0,-13],[0,17]],col,4)
		"pause": line(c,k,[[-8,-15],[-8,15]],col,7); line(c,k,[[8,-15],[8,15]],col,7)
		"ok": line(c,k,[[-17,0],[-5,14],[19,-14]],col,7)
		"x": line(c,k,[[-14,-14],[14,14]],col,7); line(c,k,[[14,-14],[-14,14]],col,7)
		"undo": draw_arc(c*S,14*k*S,-2.4,2.2,18,INK,9*S,true); draw_arc(c*S,14*k*S,-2.4,2.2,18,col,5*S,true); line(c,k,[[-20,-14],[-9,-11],[-11,1]],col,5)
		"eye": line(c,k,[[-22,0],[-10,-12],[10,-12],[22,0],[10,12],[-10,12],[-22,0]],col,4); circ(c,6*k,col)
		"shake": line(c,k,[[-8,-10],[-8,20],[8,20],[8,-10],[-8,-10]],col,5); line(c,k,[[-20,-12],[-24,0],[-20,12]],col,4); line(c,k,[[20,-12],[24,0],[20,12]],col,4); line(c,k,[[0,-10],[0,-20]],col,6)
		"can": line(c,k,[[-9,-8],[-9,21],[9,21],[9,-8],[-9,-8]],col,5); line(c,k,[[0,-9],[0,-18]],col,7); for q in [[-18,-22],[-24,-16],[-17,-13]]: circ(c+Vector2(q[0],q[1])*k,2.4*k,col)
		"marker": line(c,k,[[-14,18],[8,-6]],col,11); line(c,k,[[8,-6],[17,-16]],col,5)
		"mop": line(c,k,[[0,20],[0,-4]],col,16); line(c,k,[[0,-6],[0,-17]],col,9); circ(c+Vector2(10,-8)*k,3*k,col)
		"trash": line(c,k,[[-13,-9],[-10,18],[10,18],[13,-9]],col,5); line(c,k,[[-18,-12],[18,-12]],col,5)
		"dot0": circ(c,5*k,col)
		"dot1": circ(c,10*k,col)
		"dot2": circ(c,18*k,col)
func _draw():
	if not g or not f: return
	match mode:
		"title": _d_title()
		"play": _d_play()
		"paint": _d_paint()
		"book": _d_book()
		"map": _d_map()
		"menu": _d_menu()
		"talk": _d_talk()
	for b in btn:
		if b.id=="act" and g.act_kind=="": continue
		var on=held.has(b.id); var ac=(b.id=="skate" and g.pl.veh==1) or (b.id=="bike" and g.pl.veh==2) or b.id=="t_"+g.paint.tool or (b.id=="guide" and g.paint.gon) or b.id=="sz%d"%bsize or b.id=="act"
		var cc=Color(PK if ac else Color(.05,.07,.16),.90 if ac else .50); if b.id=="act" and g.act_kind=="spray": cc=Color(1,.22,.25,.95)
		if b.id in ["done","back"]: cc=Color("3a7bff",.95)
		if on: cc=cc.lightened(.35)
		blobc(b.c,b.r*(.93 if on else 1.0),cc,Color.WHITE if ac or on else Color(1,1,1,.55),b.c.x); icon(b.ic,b.c-Vector2(0,b.r*.10 if b.l!="" else 0.0),b.r*(.82 if b.l!="" else 1.0),Color.WHITE)
		if b.l!="": txt(b.c+Vector2(0,b.r*.78),b.l,15,Color(1,1,1,.92),1,3)
	if hintT>0 and hint!="" and mode in ["play","paint"]: var a=clampf(hintT*2,0,1); var w=f.get_string_size(hint,0,-1,24).x; slab(Rect2(W/2-w/2-26,H-150 if mode!="paint" else 118,w+52,42),Color(INK,.82*a)); txt(Vector2(W/2,H-122 if mode!="paint" else 146),hint,24,Color(CR,a),1,0)
	if toastT>0: var a=clampf(toastT*2,0,1); var k=1.0+maxf(0,toastT-3.0)*2; big_(Vector2(W/2,H*.33),toast,46*k,Color(1,1,1,a)); var tw=ft.get_string_size(toast,0,-1,46).x; draw_rect(Rect2(P(W/2-tw/2*clampf((3.2-toastT)*4,0,1),H*.33+16),Vector2(tw*clampf((3.2-toastT)*4,0,1),5)*S),Color(PK,a))
	if fadeb>0: draw_rect(Rect2(Vector2.ZERO,get_viewport_rect().size),Color(.02,.01,.05,fadeb))
func _d_title():
	var L=g.logo; var w=minf(W*.50,640.0); var h=w*L.get_height()/L.get_width(); var y=H*.13+sin(t*1.5)*5; draw_texture_rect(L,Rect2(P(W*.05,y),Vector2(w,h)*S),false); slab(Rect2(W*.06,y+h+16,w*.82,44),Color(PK,.95)); txt(Vector2(W*.06+24,y+h+46),"GRAFFITI  ·  PARKOUR  ·  NOCHE",22,CR,0,0)
	if fmod(t,1.33)<.95: txt(Vector2(W*.06+4,y+h+118),"TOCA PARA SALIR A LA CALLE" if touch else "PRESIONA CUALQUIER TECLA",28,YL,0,6)
	txt(Vector2(W*.06+4,H-32),"v0.2  ·  barrio KURENAI  紅",16,Color(CR,.8),0,4)
func _d_play():
	var C=g.calle; var x=ins.x+22.0; var K=g.pl.global_position; var rc=Vector2(x+74,92); var rr=72.0; rad.position=(rc-Vector2(rr,rr))*S; rad.size=Vector2(rr,rr)*2*S
	radm.set_shader_parameter("c",Vector2(.5-K.x/112.0,.5-K.z/112.0)); radm.set_shader_parameter("rot",-g.yaw); var zm=52.0; radm.set_shader_parameter("zoom",zm/112.0)
	var rp=func(p:Vector3): var d=Vector2(-(p.x-K.x),-(p.z-K.z)).rotated(g.yaw)/(zm*.5)*rr; return rc+d.limit_length(rr*.86)
	if C.ready_:
		for q in C.tags: if q.own!="kai" and absf(q.p.x-K.x)+absf(q.p.z-K.z)<26: circ(rp.call(q.p),2.6,Color(1,1,1,.8))
		for q in g.paint.spots: if Vector2(q.o.x-K.x,q.o.z-K.z).length()<27: var pp=rp.call(q.o); draw_rect(Rect2((pp-Vector2(5,5))*S,Vector2(10,10)*S),INK); draw_rect(Rect2((pp-Vector2(3.6,3.6))*S,Vector2(7.2,7.2)*S),ZC.get(q.own,Color.WHITE).lightened(.25))
		for e in C.npcs: if e.kind in ["rival","guard"] and e.st not in ["rest"]: var ep=e.n.global_position; if Vector2(ep.x-K.x,ep.z-K.z).length()<26: circ(rp.call(ep),4.6 if e.st=="chase" else 3.4,Color("ff3340") if e.st in ["chase","wind","alert"] else (Color("5aa0ff") if e.kind=="guard" else ZC[e.gang].lightened(.2)))
		var tg=C.target(); if tg!=null: var pp=rp.call(tg); star(pp,9+sin(t*5),INK); star(pp,7+sin(t*5),YL)
	var fw=g.pl.fwd(); var a2=Vector2(-fw.x,-fw.z).rotated(g.yaw); var nn=Vector2(-a2.y,a2.x); draw_colored_polygon(PackedVector2Array([(rc+a2*10)*S,(rc-a2*7+nn*7)*S,(rc-a2*3)*S,(rc-a2*7-nn*7)*S]),Color.WHITE)
	# rango, respeto, aguante, vandalismo
	var hx_=x+166; var R0=g.RANKS; var lo=0; var hi=1; for q in R0: if g.rep>=q[0]: lo=q[0]; hi=R0[mini(R0.find(q)+1,R0.size()-1)][0]
	big_(Vector2(hx_,46),g.rank(),25,Color.WHITE,0); var bw=212.0; var fr=clampf(float(g.rep-lo)/maxf(1,hi-lo),0,1); draw_rect(Rect2(P(hx_,56),Vector2(bw,8)*S),Color(.02,.03,.1,.6)); draw_rect(Rect2(P(hx_,56),Vector2(bw*fr,8)*S),PK); txt(Vector2(hx_,84),"RESPETO %d"%g.rep,20,Color(1,1,1,.92),0,3)
	for i in 3: var q=Vector2(hx_+8+i*20,103); var v=clampf(g.pl.hp-i,0,1); draw_rect(Rect2(q*S-Vector2(6,9)*S,Vector2(12,18)*S),Color(.02,.03,.1,.65)); draw_rect(Rect2((q+Vector2(-4.5,7.5-15*v))*S,Vector2(9,15*v)*S),Color("ff4f5e") if g.pl.hp<1.2 else Color("4fe0a0")); draw_rect(Rect2((q+Vector2(-3,-12))*S,Vector2(6,3)*S),Color(1,1,1,.85))
	if C.heat>.05: for i in 3: star(Vector2(hx_+92+i*24,103),10,Color(.02,.03,.1,.6)); star(Vector2(hx_+92+i*24,103),8,Color("5aa0ff").lerp(Color("ff3340"),.5+.5*sin(t*9)) if C.heat>i+.95 else Color(1,1,1,.35+.5*clampf(C.heat-i,0,1)))
	var fl=g.pl.flow; if fl>.03: draw_rect(Rect2(P(hx_,122),Vector2(bw,5)*S),Color(.02,.03,.1,.5)); draw_rect(Rect2(P(hx_,122),Vector2(bw*fl,5)*S),CY.lerp(YL,fl))
	# encargo
	if C.ready_ and C.mi<C.M.size():
		var m=C.M[C.mi]; var y=186.0; var k=clampf(newm,0,1); draw_rect(Rect2(P(x,y),Vector2(5,50 if not m.has("n") and not m.has("w") else 66)*S),YL.lerp(Color.WHITE,k)); txt(Vector2(x+14,y+17),m.t.to_upper(),24,YL.lerp(Color.WHITE,k*absf(sin(t*8))),0,4); txt(Vector2(x+14,y+40),m.d,20,Color(1,1,1,.92),0,3)
		var pr=C.prog(); if pr.y>0: draw_rect(Rect2(P(x+14,y+50),Vector2(180,7)*S),Color(.02,.03,.1,.6)); draw_rect(Rect2(P(x+14,y+50),Vector2(180*clampf(pr.x/pr.y,0,1),7)*S),YL); txt(Vector2(x+202,y+59),("%d/%d"%[mini(int(pr.x),int(pr.y)),int(pr.y)]) if not m.has("w") else ("%d%%"%int(pr.x) if pr.y<99 else "¡LÍDER!"),19,Color.WHITE,0,3)
		var tg=C.target(); if tg!=null and g.cam: _mark(tg,K)
	var ay=300.0; for a in al_: var q=clampf(minf(a.t*5,(4.5-a.t)*2),0,1); txt(Vector2(x+14-(1-q)*60,ay),a.s,21,Color(1,.86,.55,q),0,4); ay+=26
	if rt<4.5: var q=clampf(minf(rt*3,(4.5-rt)*2),0,1); txt(Vector2(W-ins.z-24,H-18 if not touch else 104.0),"♪ "+rn,20,Color(1,1,1,q),2,4)
	if ban.t<3.2: var q=clampf(minf(ban.t*3,(3.2-ban.t)*2),0,1); big_(Vector2(W/2,118),ban.n,38,Color(1,1,1,q)); var tw=250*q; draw_rect(Rect2(P(W/2-tw/2,130),Vector2(tw,4)*S),Color(ban.c,q)); txt(Vector2(W/2,154),ban.s,22,Color(ban.c.lightened(.3),q),1,4)
	var i=0; for m in msgs: var a=clampf((1.9-m.t)*2.2,0,1); var k=1.0+maxf(0,.12-m.t)*3.5; var y=H*.40+(msgs.size()-1-i)*-30.0; var last_=i==msgs.size()-1; draw_set_transform(Vector2.ZERO); txt(Vector2(W-ins.z-112,y),m.s,(24 if last_ else 19)*k,Color(Color.WHITE,a*(1.0 if last_ else .65)),2,5); if m.p>0: txt(Vector2(W-ins.z-104,y),"+%d"%m.p,(24 if last_ else 19)*k,Color(YL,a),0,5)
	i=0; for m in msgs: i+=1
	if touch: var o=stick.o if stick.on else Vector2(150+ins.x,H-140); draw_circle(o*S,82*S,Color(.05,.07,.16,.42 if stick.on else .24),true,-1,true); draw_arc(o*S,82*S,0,TAU,48,Color(1,1,1,.65 if stick.on else .32),2.4*S,true); draw_circle((stick.p if stick.on else o)*S,36*S,Color(1,1,1,.88 if stick.on else .38),true,-1,true)
	else: txt(Vector2(24,H-22),"WASD mover · Espacio saltar · E usar · Ctrl deslizar · F truco · 1 skate · 2 bici · B blackbook · M mapa",15,Color(1,1,1,.7),0,3)
	if g.act_kind!="" : var s={can="PINTAR",sit="SENTARSE",sketch="",tag="FIRMAR",spray="¡ROCIAR!",talk="HABLAR"}[g.act_kind]; txt(Vector2(W-ins.z-92,H-316) if touch else Vector2(W/2,H-92),s if touch else "[E] "+s,24,Color.WHITE,1,4)
	if g.near_name!="": txt(Vector2(W/2,H-200),g.near_name,24,Color.WHITE,1,4)
func _mark(tg:Vector3,K:Vector3): # guia en el mundo o al borde de la pantalla
	var cam:Camera3D=g.cam; var vs=Vector2(g.view.size); var p=cam.unproject_position(tg)/vs*Vector2(W,H); var bh=cam.is_position_behind(tg); if bh: p=Vector2(W,H)-p; p.y=H*.8
	var c=Vector2(W/2,H/2); var lim=Rect2(ins.x+70,170,W-ins.x-ins.z-250,H-400); var edge=bh or not lim.has_point(p); if edge: p=p.clamp(lim.position,lim.end)
	var d=K.distance_to(tg); if d<3.0: return
	var a=.95 if edge or d>8 else .6; var y=sin(t*3)*3; draw_colored_polygon(PackedVector2Array([(p+Vector2(-11,-14+y))*S,(p+Vector2(0,-22+y))*S,(p+Vector2(11,-14+y))*S,(p+Vector2(0,2+y))*S]),Color(INK,a)); draw_colored_polygon(PackedVector2Array([(p+Vector2(-8,-13.5+y))*S,(p+Vector2(0,-19+y))*S,(p+Vector2(8,-13.5+y))*S,(p+Vector2(0,-2+y))*S]),Color(YL,a)); txt(p+Vector2(0,20),"%d m"%int(d),19,Color(1,1,1,a),1,3)
func _d_talk():
	draw_rect(Rect2(0,0,W*S,58*S),Color(.01,.02,.06,.92)); draw_rect(Rect2(P(0,H-190),Vector2(W,190)*S),Color(.02,.03,.10,.90)); draw_rect(Rect2(P(0,H-190),Vector2(W,4)*S),PK); big_(Vector2(W*.12,H-146),dlg.w,26,YL,0)
	var s=String(dlg.l[dlg.i]).substr(0,int(dlg.c)); draw_multiline_string(f,P(W*.12,H-104),s,0,W*.76*S,int(25*S),3,Color.WHITE); if dlg.c>String(dlg.l[dlg.i]).length() and fmod(t,.8)<.5: txt(Vector2(W*.88,H-26),"TOCA ▶" if touch else "[E] ▶",17,YL,2,3)
func _d_paint():
	var pt=g.paint; var r=pal_rect(); slab(r.grow_individual(16,8,16,8),Color(INK,.80)); var n=Paint.COLORS.size(); var c=r.size.x/n
	for i in n:
		var on=i==pt.col; var q=Vector2(r.position.x+c*(i+.5),r.position.y+r.size.y/2-(12 if on else 0)); if on: circ(q,c*.47,CR)
		circ(q,c*(.39 if on else .36),INK); circ(q,c*(.36 if on else .33),Color(Paint.COLORS[i]))
	if pt.tool=="can":
		r=cap_rect(); var k=0
		for id in ["skinny","soft","fat","calig"]: var q=Rect2(r.position.x+k*r.size.x/4,r.position.y,r.size.x/4-6,r.size.y); slab(q,Color(PK if pt.cap==id else INK,.9),6); txt(q.get_center()+Vector2(0,6),Paint.CAPS[id].name,14,CR,1,0); k+=1
		r=dist_rect(); slab(r,Color(INK,.7),4); var v=inverse_lerp(.40,.05,pt.dist); var y=r.position.y+r.size.y*v; circ(Vector2(r.get_center().x,y),8+16*(1-v),Color(Paint.COLORS[pt.col])); circ(Vector2(r.get_center().x,y),9+16*(1-v),CR,2); txt(Vector2(r.get_center().x,r.position.y-10),"LEJOS",13,CR,1,4); txt(Vector2(r.get_center().x,r.end.y+20),"CERCA",13,CR,1,4)
		var pr=Rect2(ins.x+22,H-138,300,12); slab(pr,Color(INK,.8),4); slab(Rect2(pr.position+Vector2(2,2),Vector2(296*pt.press_,8)),CY if pt.press_>.25 else Color("ff3040"),3,false); if pt.press_<.25 and fmod(t,.6)<.4: txt(Vector2(W-ins.z-60,H-208),"AGITA",18,YL,1,5)
	txt(Vector2(ins.x+24,54),pt.cur.get("name","").to_upper(),24,CR,0,6)
	txt(Vector2(ins.x+24,80),"Un dedo pinta · dos dedos mueven y acercan" if touch else "Clic pinta · clic derecho mueve · rueda distancia · X cap · T herramienta · R agitar · G guía · Esc listo",14,Color(CR,.85),0,4)
	var cv_=pt.cover(); var cx=W/2; var done_=cv_>=.98; draw_rect(Rect2(P(cx-130,34),Vector2(260,14)*S),Color(.02,.03,.1,.7)); draw_rect(Rect2(P(cx-128,36),Vector2(256*cv_,10)*S),Color("4fe0a0") if done_ else YL); txt(Vector2(cx,72),"MURO TUYO — SIGUE O CIERRA" if done_ else "CUBRE EL MURO  %d%%"%int(cv_*100),16,Color.WHITE,1,4)
func _d_book():
	var r=book_rect(); slab(r.grow(14),Color(.09,.08,.13,.98),0); draw_rect(Rect2(r.position*S,r.size*S),Color("f3ead6")); for i in 14: draw_line(P(r.position.x,r.position.y+r.size.y*(i+1)/15),P(r.end.x,r.position.y+r.size.y*(i+1)/15),Color(.6,.55,.75,.16),S)
	draw_texture_rect(book.get_texture(),Rect2(r.position*S,r.size*S),false); txt(Vector2(ins.x+30,56),"BLACKBOOK",30,YL,0,6); var p=pal_rect(); slab(p.grow_individual(16,8,16,8),Color(INK,.8)); var c=p.size.x/Paint.COLORS.size()
	for i in Paint.COLORS.size():
		var q=Vector2(p.position.x+c*(i+.5),p.position.y+p.size.y/2-(12 if i==bcol else 0)); if i==bcol: circ(q,c*.47,CR)
		circ(q,c*.37,INK); circ(q,c*.34,Color(Paint.COLORS[i]))
func _d_map():
	draw_rect(Rect2(Vector2.ZERO,get_viewport_rect().size),Color(.02,.03,.10,.92)); var k=(H-70)/112.0; var o=Vector2(W/2+120,H/2); var q=func(x,z): return o+Vector2(-x,-z)*k
	draw_texture_rect(mapv.get_texture(),Rect2((o-Vector2(56,56)*k)*S,Vector2(112,112)*k*S),false); draw_rect(Rect2((o-Vector2(56,56)*k)*S,Vector2(112,112)*k*S),Color(1,1,1,.6),false,2*S); var C=g.calle
	for z in Calle.Z: var c=q.call(z.sx*30,z.sz*48); big_(c,z.name,19,Color.WHITE); txt(c+Vector2(0,22),"TUYO" if C.zst[z.id].won and C.zst[z.id].dom>.99 else "%d%% tuyo"%int(C.zst[z.id].dom*100),15,YL,1,3)
	for s in C.tags: var p=q.call(s.p.x,s.p.z); circ(p,4,INK); circ(p,2.8,ZC.get(s.own,Color.WHITE).lightened(.25))
	for s in g.paint.spots: var p=q.call(s.o.x,s.o.z); draw_rect(Rect2((p-Vector2(9,9))*S,Vector2(18,18)*S),INK); draw_rect(Rect2((p-Vector2(7,7))*S,Vector2(14,14)*S),ZC.get(s.own,Color.WHITE).lightened(.2)); if s.over: line(p,.3,[[-14,-14],[14,14]],Color("ff3340"),4)
	var mk=q.call(C.mika.global_position.x,C.mika.global_position.z) if C.mika else Vector2.ZERO; circ(mk,8,INK); circ(mk,6,Color("ff8a3a")); txt(mk+Vector2(-12,-12),"MIKA",13,Color.WHITE,2,3)
	var tg=C.target() if C.ready_ else null; if tg!=null: var p=q.call(tg.x,tg.z); star(p,15+sin(t*4)*2,INK); star(p,12+sin(t*4)*2,YL)
	var pp=q.call(g.pl.global_position.x,g.pl.global_position.z); var d=g.pl.fwd(); var dd=Vector2(-d.x,-d.z); var n=Vector2(-dd.y,dd.x); draw_colored_polygon(PackedVector2Array([(pp+dd*15)*S,(pp-dd*9+n*9)*S,(pp-dd*9-n*9)*S]),Color.WHITE)
	var x=ins.x+34; big_(Vector2(x,64),"KURENAI",32,Color.WHITE,0); txt(Vector2(x,92),"%s · %d de respeto"%[g.rank(),g.rep],18,YL,0,3); var y=140
	for e in [["kai","Tuyo"],["kuro","KUROGANE"],["kitsu","KITSUNE"],["doku","DOKUHEBI"]]: draw_rect(Rect2(P(x,y-13),Vector2(16,16)*S),ZC[e[0]]); txt(Vector2(x+26,y),e[1],17,Color.WHITE,0,3); y+=28
	y+=14; txt(Vector2(x,y),"■ muro    ● firma",16,Color(1,1,1,.8),0,3); y+=40
	for i in Calle.M.size(): if i<=C.mi: txt(Vector2(x,y),("✓ " if i<C.mi else "▶ ")+Calle.M[i].t,17,Color(1,1,1,.55) if i<C.mi else YL,0,3); y+=26
func menu_rows()->Array: return [["SEGUIR","play"],["CONTROL TÁCTIL: "+("SÍ" if touch else "NO"),"touch"],["GRÁFICOS: "+["BAJOS","MEDIOS","ALTOS"][g.quality],"gfx"],["MÚSICA: %d%%"%int(g.vol*100),"vol"],["SIGUIENTE ROLA: "+g.SONGS[g.cur_][1],"next"],["MOVIMIENTO DE CÁMARA: "+("SÍ" if g.shake_on else "NO"),"shk"],["GRANO DE PELÍCULA: "+("SÍ" if g.film else "NO"),"film"],["VOLVER AL CRUCE","home"]]
func _d_menu():
	draw_rect(Rect2(Vector2.ZERO,get_viewport_rect().size),Color(.04,.02,.10,.78)); txt(Vector2(ins.x+60,92),"PAUSA",40,YL,0,8); var y=112.0
	for r in menu_rows(): slab(Rect2(ins.x+56,y,470,52),Color(INK if r[1]!="play" else PK,.9)); txt(Vector2(ins.x+88,y+35),r[0],22,CR,0,0); y+=64
	var L=g.logo; draw_texture_rect(L,Rect2(P(W-ins.z-450,H-260),Vector2(400,400.0*L.get_height()/L.get_width())*S),false)
