class_name UI extends Control
# Interfaz tactil / teclado / mando. Todo dibujado a mano, con trazo tembloroso.
var g; var f:Font; var mode:="title"; var S:=1.0; var W:=1280.0; var H:=720.0; var ins:=Vector4.ZERO; var touch:=false; var fing:={}; var btn:=[]; var stick:={on=false,o=Vector2.ZERO,p=Vector2.ZERO}; var look:=Vector2.ZERO; var t:=0.0; var held:={}; var msgs:=[]; var hint:=""; var hintT:=0.0; var fadeb:=1.0; var toast:=""; var toastT:=0.0
var book:SubViewport; var bpen:Paint.Pen; var bhist:=[]; var bs:={}; var bsize:=1; var bcol:=1; var blast=null; var btool:="marker"; var pinch:=0.0; var mapr:=[]; var prow:=0
const INK:=Color(.055,.03,.11); const PK:=Color("ff4f9f"); const CY:=Color("5ad8ff"); const CR:=Color("fff0d2"); const YL:=Color("ffd23a"); const VI:=Color("6a3ad8")
func setup(game):
	g=game; f=load("res://tex/noto_black.otf"); set_anchors_preset(PRESET_FULL_RECT); mouse_filter=MOUSE_FILTER_IGNORE; touch=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	book=SubViewport.new(); book.size=Vector2i(1000,720); book.transparent_bg=true; book.disable_3d=true; book.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE; book.render_target_update_mode=SubViewport.UPDATE_ONCE; bpen=Paint.Pen.new(); book.add_child(bpen); add_child(book)
	if FileAccess.file_exists("user://book.png"): var im=Image.load_from_file("user://book.png"); if im: bpen.base=ImageTexture.create_from_image(im); _bflush(); g.paint.guide=ImageTexture.create_from_image(im)
	var c=FileAccess.get_file_as_bytes("res://data/col.bin").to_float32_array()
	for i in range(0,c.size(),17): if c[i]<.5 and c[i+2]+c[i+5]>2.2 and minf(c[i+4],c[i+6])>1.4 and absf(c[i+1])<54 and absf(c[i+3])<54: mapr.append([Rect2(c[i+1]-c[i+4],c[i+3]-c[i+6],c[i+4]*2,c[i+6]*2),c[i+2]+c[i+5]])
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
				_b("jump",R-108,B-112,66,"","jump"); _b("crouch",R-232,B-82,44,"","slide"); _b("trick",R-206,B-196,44,"","flip"); _b("act",R-88,B-250,48,"","hand")
			_b("skate",R-52,196 if touch else 150,34,"","skate"); _b("bike",R-52,272 if touch else 226,34,"","bike")
			_b("map",R-52,48,30,"","map"); _b("book",R-122,48,30,"","book"); _b("menu",R-192,48,30,"","pause")
		"paint":
			_b("done",R-74,50,44,"","ok"); _b("undo",R-160,46,32,"","undo"); _b("guide",R-232,46,32,"","eye"); _b("shake",R-60,B-150,46,"","shake")
			_b("t_can",L+54,150,38,"","can"); _b("t_marker",L+54,236,38,"","marker"); _b("t_mop",L+54,322,38,"","mop")
		"book": _b("done",R-74,50,44,"","ok"); _b("undo",R-160,46,32,"","undo"); _b("clear",R-232,46,32,"","trash"); for i in 3: _b("sz%d"%i,R-60,190+i*84,34,"","dot%d"%i)
		"map","menu": _b("back",R-74,50,40,"","x")
func _b(id,x,y,r,l,ic): btn.append({id=id,c=Vector2(x,y),r=float(r),l=l,ic=ic})
func _hit(p:Vector2)->String:
	var b="";var bd=1e9
	for k in btn: var d=p.distance_to(k.c); if d<k.r*1.22 and d<bd: b=k.id; bd=d
	return b
func pal_rect()->Rect2: var n=16; var c=minf(50.0,(W-ins.x-ins.z-330)/n); return Rect2(W/2-n*c/2,H-74,n*c,58)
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
		KEY_BRACKETRIGHT,KEY_C: if mode=="paint": g.paint.set_color((g.paint.col+1)%16)
		KEY_BRACKETLEFT,KEY_V: if mode=="paint": g.paint.set_color((g.paint.col+15)%16)
func _down(i,p:Vector2):
	if mode=="title": g.start(); return
	var b=_hit(p); if b!="": fing[i]={r="btn",b=b}; held[b]=true; press(b); return
	match mode:
		"play":
			if (touch or i<100) and p.x<W*.42 and p.y>H*.25: fing[i]={r="stick"}; stick={on=true,o=p,p=p}
			elif touch: fing[i]={r="cam"}
			else: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		"paint":
			var r=pal_rect(); if r.grow(8).has_point(p): var k=clampi(int((p.x-r.position.x)/r.size.x*16),0,15); g.paint.set_color(k); g.sfx("ui",.4); fing[i]={r="ui"}; return
			if g.paint.tool=="can":
				r=cap_rect(); if r.grow(6).has_point(p): g.paint.set_cap(["skinny","soft","fat","calig"][clampi(int((p.x-r.position.x)/r.size.x*4),0,3)]); fing[i]={r="ui"}; return
				r=dist_rect(); if r.grow(16).has_point(p): fing[i]={r="dist"}; _setdist(p); return
			var ps=0; for q in fing: if fing[q].r in ["paint","pan"]: ps+=1
			if ps>0:
				for q in fing: if fing[q].r=="paint": g.paint.end(); fing[q].r="pan"
				fing[i]={r="pan",p=p}; return
			fing[i]={r="paint",p=p}; g.paint_down(p*S)
		"book":
			var r=pal_rect(); if r.grow(8).has_point(p): bcol=clampi(int((p.x-r.position.x)/r.size.x*16),0,15); g.sfx("ui",.4); return
			if book_rect().has_point(p): fing[i]={r="draw"}; blast=null; bs={s=[]}; _bdraw(p)
		"menu": g.menu_tap(p,self)
		"map": pass
func _setdist(p): var r=dist_rect(); g.paint.dist=lerpf(.40,.05,clampf((p.y-r.position.y)/r.size.y,0,1))
func _drag(i,p:Vector2,rel:Vector2):
	if not fing.has(i): return
	match fing[i].r:
		"stick": stick.p=p; var d=p-stick.o; if d.length()>86: stick.o=p-d.normalized()*86
		"cam": look+=rel*.0052
		"paint": fing[i].p=p; g.paint_move(p*S)
		"pan": g.pan(rel*.6)
		"dist": _setdist(p)
		"draw": _bdraw(p)
func _up(i,p):
	if not fing.has(i): return
	var r=fing[i]; fing.erase(i)
	match r.r:
		"stick": stick.on=false
		"btn": held.erase(r.b)
		"paint": g.paint.end()
		"draw": if bs.s.size()>0: bhist.append(bs.s)
func press(b:String):
	if b in ["jump","crouch","trick","act"]: g.pressed[b]=true; return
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
	t+=dt; hintT-=dt; toastT-=dt; fadeb=move_toward(fadeb,0,dt*1.2); for m in msgs: m.t+=dt
	msgs=msgs.filter(func(m): return m.t<1.9); queue_redraw()
# ---------------- dibujo
func jt(s:float)->float: return sin(floorf(t*8)*12.9+s*78.2)*1.3
func txt(p:Vector2,s:String,z:float,c:=CR,al:=0,out:=5.0):
	var w=f.get_string_size(s,0,-1,int(z*S)).x; var q=p*S; if al==1: q.x-=w/2
	elif al==2: q.x-=w
	if out>0: draw_string_outline(f,q,s,0,-1,int(z*S),int(out*S*1.6),Color(INK,c.a))
	draw_string(f,q,s,0,-1,int(z*S),c)
func slab(r:Rect2,c:Color,sk:=12.0,line:=true):
	var a=PackedVector2Array([P(r.position.x+sk+jt(1),r.position.y+jt(2)),P(r.end.x+sk*.4+jt(3),r.position.y+jt(4)),P(r.end.x-sk*.4+jt(5),r.end.y+jt(6)),P(r.position.x+jt(7),r.end.y+jt(8))]); draw_colored_polygon(a,c)
	if line: a.append(a[0]); draw_polyline(a,Color(INK,c.a),3*S,true)
func blobc(c:Vector2,r:float,col:Color,edge:Color,sd:float):
	var a=PackedVector2Array(); for i in 22: var an=i*TAU/22; a.append((c+Vector2(cos(an),sin(an))*(r+jt(i*3.7+sd)))*S)
	draw_colored_polygon(a,col); a.append(a[0]); draw_polyline(a,INK,6*S,true); draw_polyline(a,edge,3*S,true)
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
		"hand": icon({can="can",sit="sit",sketch="book"}.get(g.act_kind,"can"),c,r,col)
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
	for b in btn:
		if b.id=="act" and g.act_kind=="": continue
		var on=held.has(b.id); var ac=(b.id=="skate" and g.pl.veh==1) or (b.id=="bike" and g.pl.veh==2) or b.id=="t_"+g.paint.tool or (b.id=="guide" and g.paint.gon) or b.id=="sz%d"%bsize or b.id=="act"
		var cc=Color(PK if ac else INK,.92 if ac else .60); if b.id in ["done","back"]: cc=Color(VI,.95)
		if on: cc=cc.lightened(.35)
		blobc(b.c,b.r*(.93 if on else 1.0),cc,CR if ac or on else Color(CR,.75),b.c.x); icon(b.ic,b.c,b.r,CR)
	if hintT>0 and hint!="" and mode in ["play","paint"]: var a=clampf(hintT*2,0,1); var w=f.get_string_size(hint,0,-1,20).x; slab(Rect2(W/2-w/2-26,H-150 if mode!="paint" else 96,w+52,42),Color(INK,.82*a)); txt(Vector2(W/2,H-122 if mode!="paint" else 124),hint,20,Color(CR,a),1,0)
	if toastT>0: var a=clampf(toastT*2,0,1); var k=1.0+maxf(0,toastT-3.0)*2; txt(Vector2(W/2,H*.36),toast,52*k,Color(YL,a),1,8)
	if fadeb>0: draw_rect(Rect2(Vector2.ZERO,get_viewport_rect().size),Color(.02,.01,.05,fadeb))
func _d_title():
	var L=g.logo; var w=minf(W*.50,640.0); var h=w*L.get_height()/L.get_width(); var y=H*.13+sin(t*1.5)*5; draw_texture_rect(L,Rect2(P(W*.05,y),Vector2(w,h)*S),false); slab(Rect2(W*.06,y+h+16,w*.82,44),Color(PK,.95)); txt(Vector2(W*.06+24,y+h+46),"GRAFFITI  ·  PARKOUR  ·  NOCHE",22,CR,0,0)
	if fmod(t,1.33)<.95: txt(Vector2(W*.06+4,y+h+118),"TOCA PARA SALIR A LA CALLE" if touch else "PRESIONA CUALQUIER TECLA",28,YL,0,6)
	txt(Vector2(W*.06+4,H-32),"v0.1  ·  barrio KURENAI  紅",16,Color(CR,.8),0,4)
func _d_play():
	var x=24.0+ins.x; slab(Rect2(x,20,250,54),Color(INK,.72)); txt(Vector2(x+24,56),g.rank(),24,YL,0,0); txt(Vector2(x+238,55),"%d REP"%g.rep,20,CR,2,0)
	var fl=g.pl.flow; slab(Rect2(x+2,82,236,13),Color(INK,.7),6); if fl>.02: slab(Rect2(x+5,84,230*fl,9),CY.lerp(PK,fl),5,false)
	txt(Vector2(x+6,122),"MUROS %d/%d"%[g.done_count(),g.paint.spots.size()],17,CR,0,4)
	var i=0; for m in msgs: var a=clampf((1.9-m.t)*2.2,0,1); var k=1.0+maxf(0,.12-m.t)*3.5; var y=H*.27+(msgs.size()-1-i)*-34.0; txt(Vector2(W-ins.z-118,y+150 if not touch else y+20),"%s  +%d"%[m.s,m.p] if m.p>0 else m.s,24*k,Color(YL if i==msgs.size()-1 else CR,a),2,6); i+=1
	if touch: var o=stick.o if stick.on else Vector2(150+ins.x,H-150); circ(o,78,Color(CR,.55 if stick.on else .28),3); blobc(stick.p if stick.on else o,34,Color(PK,.85 if stick.on else .35),Color(CR,.9 if stick.on else .4),1)
	else: txt(Vector2(24,H-26),"WASD mover  ·  Espacio saltar  ·  E pintar/usar  ·  Ctrl deslizar  ·  F truco  ·  1 skate  ·  2 bici  ·  B blackbook  ·  M mapa",15,Color(CR,.8),0,4)
	if g.act_kind!="" : var s={can="PINTAR",sit="SENTARSE",sketch=""}[g.act_kind]; txt(Vector2(W-ins.z-88,H-180-2) if touch else Vector2(W/2,H-92),s if touch else "[E] "+s,20,CR,1,5)
	var ns=g.near_name; if ns!="": txt(Vector2(W/2,46),ns,22,PK.lightened(.35),1,6)
func _d_paint():
	var pt=g.paint; var r=pal_rect(); slab(r.grow_individual(16,8,16,8),Color(INK,.80)); var n=16; var c=r.size.x/n
	for i in n:
		var on=i==pt.col; var q=Vector2(r.position.x+c*(i+.5),r.position.y+r.size.y/2-(12 if on else 0)); if on: circ(q,c*.47,CR)
		circ(q,c*(.39 if on else .36),INK); circ(q,c*(.36 if on else .33),Color(Paint.COLORS[i]))
	if pt.tool=="can":
		r=cap_rect(); var k=0
		for id in ["skinny","soft","fat","calig"]: var q=Rect2(r.position.x+k*r.size.x/4,r.position.y,r.size.x/4-6,r.size.y); slab(q,Color(PK if pt.cap==id else INK,.9),6); txt(q.get_center()+Vector2(0,6),Paint.CAPS[id].name,14,CR,1,0); k+=1
		r=dist_rect(); slab(r,Color(INK,.7),4); var v=inverse_lerp(.40,.05,pt.dist); var y=r.position.y+r.size.y*v; circ(Vector2(r.get_center().x,y),8+16*(1-v),Color(Paint.COLORS[pt.col])); circ(Vector2(r.get_center().x,y),9+16*(1-v),CR,2); txt(Vector2(r.get_center().x,r.position.y-10),"LEJOS",13,CR,1,4); txt(Vector2(r.get_center().x,r.end.y+20),"CERCA",13,CR,1,4)
		var pr=Rect2(ins.x+22,H-138,300,12); slab(pr,Color(INK,.8),4); slab(Rect2(pr.position+Vector2(2,2),Vector2(296*pt.press_,8)),CY if pt.press_>.25 else Color("ff3040"),3,false); if pt.press_<.25 and fmod(t,.6)<.4: txt(Vector2(W-ins.z-60,H-208),"AGITA",18,YL,1,5)
	txt(Vector2(ins.x+24,54),pt.cur.get("name","").to_upper(),24,CR,0,6)
	txt(Vector2(ins.x+24,80),"Un dedo pinta · dos dedos mueven la vista" if touch else "Clic pinta · clic derecho mueve · rueda distancia · X cap · T herramienta · R agitar · G guía · Esc listo",14,Color(CR,.85),0,4)
	var m=pt.lastuv; 
func _d_book():
	var r=book_rect(); slab(r.grow(14),Color(.09,.08,.13,.98),0); draw_rect(Rect2(r.position*S,r.size*S),Color("f3ead6")); for i in 14: draw_line(P(r.position.x,r.position.y+r.size.y*(i+1)/15),P(r.end.x,r.position.y+r.size.y*(i+1)/15),Color(.6,.55,.75,.16),S)
	draw_texture_rect(book.get_texture(),Rect2(r.position*S,r.size*S),false); txt(Vector2(ins.x+30,56),"BLACKBOOK",30,YL,0,6); var p=pal_rect(); slab(p.grow_individual(16,8,16,8),Color(INK,.8)); var c=p.size.x/16
	for i in 16:
		var q=Vector2(p.position.x+c*(i+.5),p.position.y+p.size.y/2-(12 if i==bcol else 0)); if i==bcol: circ(q,c*.47,CR)
		circ(q,c*.37,INK); circ(q,c*.34,Color(Paint.COLORS[i]))
func _d_map():
	draw_rect(Rect2(Vector2.ZERO,get_viewport_rect().size),Color(.04,.02,.10,.88)); var k=(H-90)/112.0; var o=Vector2(W/2,H/2+20); var q=func(x,z): return (o+Vector2(-x,-z)*k)*S
	draw_rect(Rect2(o*S-Vector2(56,56)*k*S,Vector2(112,112)*k*S),Color(.16,.11,.30)); draw_rect(Rect2(o*S-Vector2(6,56)*k*S,Vector2(12,112)*k*S),Color(.08,.05,.17)); draw_rect(Rect2(o*S-Vector2(56,6)*k*S,Vector2(112,12)*k*S),Color(.08,.05,.17))
	for m in mapr: var r=m[0]; var a=q.call(r.end.x,r.end.y); draw_rect(Rect2(a,r.size*k*S),Color(.30,.22,.55).lerp(Color(.62,.42,.86),clampf(m[1]/20,0,1)))
	for s in g.paint.spots: var p=q.call(s.o.x,s.o.z)/S; circ(p,9,INK); circ(p,7,CY if s.done else PK); 
	var pp=q.call(g.pl.global_position.x,g.pl.global_position.z)/S; var d=-g.pl.fwd(); var dd=Vector2(d.x,d.z); var n=Vector2(-dd.y,dd.x); draw_colored_polygon(PackedVector2Array([(pp+dd*15)*S,(pp-dd*9+n*9)*S,(pp-dd*9-n*9)*S]),YL)
	txt(Vector2(ins.x+30,56),"KURENAI 紅",30,YL,0,6); txt(Vector2(ins.x+30,100),"● muro libre",18,PK.lightened(.3),0,4); txt(Vector2(ins.x+30,126),"● ya es tuyo",18,CY,0,4)
	var y=170; for s in g.paint.spots: txt(Vector2(ins.x+30,y),("✓ " if s.done else "· ")+s.name,15,CY if s.done else CR,0,4); y+=22
func menu_rows()->Array: return [["SEGUIR","play"],["CONTROL TÁCTIL: "+("SÍ" if touch else "NO"),"touch"],["GRÁFICOS: "+["BAJOS","MEDIOS","ALTOS"][g.quality],"gfx"],["MÚSICA: %d%%"%int(g.vol*100),"vol"],["MOVIMIENTO DE CÁMARA: "+("SÍ" if g.shake_on else "NO"),"shk"],["GRANO DE PELÍCULA: "+("SÍ" if g.film else "NO"),"film"],["VOLVER AL CRUCE","home"]]
func _d_menu():
	draw_rect(Rect2(Vector2.ZERO,get_viewport_rect().size),Color(.04,.02,.10,.78)); txt(Vector2(ins.x+60,92),"PAUSA",46,YL,0,8); var y=130.0
	for r in menu_rows(): slab(Rect2(ins.x+56,y,470,58),Color(INK if r[1]!="play" else PK,.9)); txt(Vector2(ins.x+88,y+38),r[0],21,CR,0,0); y+=72
	var L=g.logo; draw_texture_rect(L,Rect2(P(W-ins.z-450,H-260),Vector2(400,400.0*L.get_height()/L.get_width())*S),false)
