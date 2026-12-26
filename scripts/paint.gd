class_name Paint extends Node3D
# Graffiti libre: cada panel tiene su lienzo. Radio, dureza, flujo, goteo y presion dependen de la herramienta y la distancia.
signal piece_done(spot:Dictionary,cov:float)
const CAPS={
	skinny={r=.022,br="skinny",flow=.95,drip=.30,name="SKINNY"}, soft={r=.048,br="soft",flow=.80,drip=.45,name="SOFT"},
	fat={r=.098,br="fat",flow=.72,drip=.55,name="FAT"}, calig={r=.055,br="calig",flow=.95,drip=.20,name="CALIG"}}
const TOOLS={can={name="LATA"},marker={r=.0125,br="mark",flow=1.0,drip=.0,name="MARCADOR"},mop={r=.026,br="mark",flow=1.0,drip=2.6,name="CHORREADOR"}}
static var COLORS=["ffffff","120c1c","fff0c0","ffd23a","ff7a2e","f0326e","ff5fae","b04bff","5a30c0","2f6bff","35d6cf","18a39b","4fd05a","1f7a4a","8a4a2a","9a96b8"]
var w:World; var pl:Player; var camr:Camera3D; var spots:=[]; var cur={}; var tool:="can"; var cap:="soft"; var col:=0; var dist:=.16; var press_:=1.0; var pxm:=170.0; var strokes:=0; var stroke:={}; var tex:={}; var last=null; var lastuv:=Vector2.ZERO; var painting:=false; var target:=Vector3.ZERO; var carry:=0.0; var speedv:=0.0
var canN:Node3D; var canlab:ShaderMaterial; var capn:={}; var markN:Node3D; var marklab:ShaderMaterial; var mopN:Node3D; var moplab:ShaderMaterial; var bookN:Node3D; var guide:ImageTexture; var gon:=false; var gpos:=Vector2.ZERO; var gsize:=2.2; var tm:=0.0; var mist:MeshInstance3D; var mistm:ShaderMaterial; var cone:MeshInstance3D; var conem:ShaderMaterial; var shakeT:=0.0; var capT:=0.0; var nextcap:=""; var used:={}
class Pen extends Node2D:
	var todo:=[]; var drips:=[]; var lay:=[]; var base:Texture2D; var clear:=false; var mat:CanvasItemMaterial
	func _init(): mat=CanvasItemMaterial.new(); mat.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; material=mat
	func _draw():
		if base: draw_texture(base,Vector2.ZERO); base=null
		for l in lay: draw_texture_rect(l[0],l[1],false)
		lay.clear()
		for s in todo: draw_set_transform(s[0],s[3],Vector2.ONE); draw_texture_rect(s[4],Rect2(-s[2],-s[2],2*s[2],2*s[2]),false,s[1])
		draw_set_transform(Vector2.ZERO); todo.clear()
func setup(world:World,p:Player,quality:int):
	w=world; pl=p; pxm=190.0 if quality>1 else 150.0 if quality>0 else 120.0
	for n in ["skinny","soft","fat","calig","mark"]: tex[n]=[]; for i in 4: tex[n].append(World.tx("b_%s%d.png"%[n,i]))
	for s in w.data.spots: _make(s)
	canN=Node3D.new(); add_child(canN); canN.add_child(w.prop("canbody")); canlab=_lab(); canN.add_child(w.prop("canlabel",canlab)); canN.add_child(w.prop("canvalve"))
	for c in CAPS: var m=w.prop("cap_"+c); m.position.y=.096; canN.add_child(m); capn[c]=m
	markN=Node3D.new(); add_child(markN); markN.add_child(w.prop("marker")); marklab=_lab(); markN.add_child(w.prop("marklabel",marklab)); mopN=Node3D.new(); add_child(mopN); mopN.add_child(w.prop("mop")); moplab=_lab(); mopN.add_child(w.prop("moplabel",moplab))
	bookN=Node3D.new(); add_child(bookN); bookN.add_child(w.prop("bookL")); bookN.add_child(w.prop("bookR")); pl.hand_items={can=canN,marker=markN,mop=mopN,book=bookN}; _show("")
	mistm=ShaderMaterial.new(); mistm.shader=load("res://shaders/mist.gdshader"); mistm.render_priority=5; mistm.set_shader_parameter("noise_tex",w.no); mistm.set_shader_parameter("mode",1.0); mist=MeshInstance3D.new(); mist.mesh=QuadMesh.new(); mist.material_override=mistm; mist.cast_shadow=0; mist.visible=false; add_child(mist)
	conem=mistm.duplicate(); conem.set_shader_parameter("mode",0.0); cone=MeshInstance3D.new(); cone.mesh=ImmediateMesh.new(); cone.material_override=conem; cone.cast_shadow=0; cone.extra_cull_margin=50; add_child(cone); set_color(5)
func _lab()->ShaderMaterial: var m=w.toon(0); m.set_shader_parameter("ambient_col",Color(1.0,.95,1.1)); return m
func _make(s):
	var n=Vector3(s.n[0],s.n[1],s.n[2]); var o=Vector3(s.o[0],s.o[1],s.o[2])+n*.012; var sz=Vector2(s.w,s.h); var m=ShaderMaterial.new(); m.shader=load("res://shaders/spot.gdshader"); var sh=String(s.name).begins_with("Persiana"); m.set_shader_parameter("base",World.tx("shutter.jpg" if sh else "wall.jpg")); m.set_shader_parameter("btile",Vector2(.8,.8) if sh else Vector2(.156,.312)); m.set_shader_parameter("noise_tex",w.no); m.set_shader_parameter("size",sz); w.mats.append(m)
	var q=MeshInstance3D.new(); var qm=QuadMesh.new(); qm.size=sz; q.mesh=qm; q.material_override=m; q.cast_shadow=0; q.transform=Transform3D(Basis(Vector3.UP.cross(n),Vector3.UP,n),o+Vector3.UP*sz.y/2); add_child(q)
	spots.append({id=spots.size(),name=s.name,o=o,n=n,u=Vector3.UP.cross(n),sz=sz,m=m,vp=null,pen=null,hist=[],cov={},done=false,node=q,own="",over=false})
	var f="user://spot_%d.png"%(spots.size()-1); if FileAccess.file_exists(f): var im=Image.load_from_file(f); if im: _canvas(spots[-1]); spots[-1].b0=ImageTexture.create_from_image(im); spots[-1].pen.base=spots[-1].b0; _flush(spots[-1])
func _canvas(s):
	if s.vp: return
	var vp=SubViewport.new(); vp.size=Vector2i(s.sz*pxm); vp.transparent_bg=true; vp.disable_3d=true; vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE; vp.render_target_update_mode=SubViewport.UPDATE_ONCE; var p=Pen.new(); vp.add_child(p); add_child(vp); s.vp=vp; s.pen=p; s.m.set_shader_parameter("paint",vp.get_texture()); s.m.set_shader_parameter("has",1.0)
func _flush(s): s.pen.queue_redraw(); s.vp.render_target_update_mode=SubViewport.UPDATE_ONCE
func near_spot(p:Vector3)->Dictionary:
	var b={}; var bd=1.9
	for s in spots: var r=p-s.o; var d=r.dot(s.n); var x=r.dot(s.u); if d>-.1 and d<bd and absf(x)<s.sz.x/2+.3 and r.y>-.7 and r.y<s.sz.y: b=s; bd=d
	return b
func open(s):
	cur=s; _canvas(s); s.cov={}; if s.over: _bake_over(s)
	var x=clampf((pl.global_position-s.o).dot(s.u),-s.sz.x/2+.3,s.sz.x/2-.3); pl.velocity=Vector3.ZERO; pl.set_state(Player.PAINT); pl.pt.n=s.n; target=s.o+s.u*x+Vector3.UP*clampf(1.35-(s.o.y-pl.global_position.y),.2,s.sz.y-.2); pl.pt.target=target; _stand(); pl.pt.tool=tool; _show(tool); pl.rig.set_mask(tool=="can"); shakeT=1.1 if tool=="can" and press_<.98 else 0.0
func close():
	if cur.is_empty(): return
	if painting: end()
	_save(cur); var s=cur; cur={}; pl.set_state(Player.GROUND); _show(""); pl.rig.set_mask(false); mist.visible=false; cone.mesh.clear_surfaces(); used.clear()
	var c=float(s.cov.size())/maxf(1.0,s.sz.x*s.sz.y*16.0); if strokes>0: piece_done.emit(s,c)
	strokes=0
func _save(s): if s.vp and strokes>0: var im=s.vp.get_texture().get_image(); if im: im.save_png("user://spot_%d.png"%s.id)
func _show(t): canN.visible=t=="can"; markN.visible=t=="marker" or t=="book"; mopN.visible=t=="mop"; bookN.visible=t=="book"
var idle:=0.0
static var PRE:={}
static func rival_tex(k:String,pre:=false)->Texture2D:
	if not pre: return load("res://tex/gp_%s.png"%k)
	if not PRE.has(k): var im:Image=load("res://tex/gp_%s.png"%k).get_image(); im.premultiply_alpha(); PRE[k]=ImageTexture.create_from_image(im)
	return PRE[k]
func set_rival(s,k:String,over:=false,anim:=false): # bomba de una pandilla: debajo (muro ajeno) o encima (te tacharon)
	s.over=over; if k=="": s.m.set_shader_parameter("rk",0.0); return
	s.rk=k; s.m.set_shader_parameter("rtex",rival_tex(k)); s.m.set_shader_parameter("over",1.0 if over else 0.0)
	if anim: var t=create_tween(); t.tween_method(func(v): s.m.set_shader_parameter("rk",v),0.0,1.0,3.0)
	else: s.m.set_shader_parameter("rk",1.0)
func _bake_over(s): # al abrir un muro tachado, el tachon pasa a ser parte del lienzo y se pinta encima
	var rh=minf(s.sz.y*.98,s.sz.x*.333)*pxm; var c=Vector2(s.sz)*pxm*.5; s.pen.lay.append([rival_tex(s.rk,true),Rect2(c-Vector2(rh*1.5,rh*.5),Vector2(rh*3,rh))]); _flush(s); s.over=false; s.m.set_shader_parameter("rk",0.0); s.hist.clear(); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	if s.vp and s.hist.is_empty(): var im=s.vp.get_texture().get_image(); if im: s.b0=ImageTexture.create_from_image(im)
func unlock(k:String,_q:=false):
	var c={kuro="e8b84a",kitsu="ff2fd0",doku="b6ff2e"}[k]
	if not COLORS.has(c): COLORS.append(c)
func cover()->float: return clampf(cur.cov.size()/need(cur),0,1) if not cur.is_empty() else 0.0
func need(s)->float: return minf(44.0,s.sz.x*s.sz.y*16.0*.22) # celdas de 25 cm
func _stand(): # al dejar de pintar, Kai sale del encuadre de la pieza por el lado mas cercano
	var aside=smoothstep(1.1,1.5,idle); var x=(target-cur.o).dot(cur.u); var ax=x-1.1
	if aside>0 and not cur.cov.is_empty():
		var a=1e9; var b=-1e9
		for k in cur.cov: a=minf(a,k.x*.25); b=maxf(b,k.x*.25+.25)
		a-=cur.sz.x/2+.60; b+=.60-cur.sz.x/2; var lim=cur.sz.x/2+.15; var okA=a>-lim and absf(a-x)<3.2; var okB=b<lim and absf(b-x)<3.2
		if okA and (not okB or absf(a-x)<=absf(b-x)): ax=a
		elif okB: ax=b
	var p=cur.o+cur.u*lerpf(x-.40,ax,aside)+pl.pt.n*lerpf(.64,.80,aside); pl.pt.stand=Vector3(p.x,0,p.z)
func set_color(i:int): col=i; var c=Color(COLORS[i]); for m in [canlab,marklab,moplab]: m.set_shader_parameter("tint",Vector3(c.r,c.g,c.b))
func set_cap(c:String):
	if tool!="can" or c==cap or capT>0: return
	nextcap=c; capT=.001; pl.fx.emit("cap",pl.global_position+Vector3.UP,.5)
func set_tool(t:String):
	if painting: end()
	tool=t; pl.pt.tool=t; if not cur.is_empty(): _show(t); pl.rig.set_mask(t=="can")
func shake(): if tool=="can" and shakeT<=0: shakeT=1.15
func spec()->Dictionary: return CAPS[cap] if tool=="can" else TOOLS[tool]
func radius()->float: var s=spec(); return s.r*(lerpf(.62,1.75,clampf((dist-.05)/.35,0,1)) if tool=="can" else 1.0)
func uv_of(ro:Vector3,rd:Vector3): # punto (m) dentro del panel
	var d=rd.dot(cur.n); if d>-.02: return null
	var t=(cur.o-ro).dot(cur.n)/d; if t<0: return null
	var p=ro+rd*t-cur.o; return Vector2(p.dot(cur.u)+cur.sz.x/2,cur.sz.y-p.y)
func begin(m:Vector2):
	if cur.is_empty() or shakeT>0 or capT>0: return
	painting=true; stroke={s=[],c=Color(COLORS[col])}; last=null; carry=0; move(m)
func aim(m:Vector2): m=m.clamp(Vector2(.02,.02),cur.sz-Vector2(.02,.02)); target=cur.o+cur.u*(m.x-cur.sz.x/2)+Vector3.UP*(cur.sz.y-m.y)
func move(m:Vector2):
	aim(m); if not painting: return
	if last==null: last=m; _stamp(m); return
	var L=last.distance_to(m); var r=radius(); var sp=maxf(.004,r*(.16 if tool=="can" else .22)); var d=sp-carry
	while d<=L: _stamp(last.lerp(m,d/L)); d+=sp
	carry=L-(d-sp); speedv=L; last=m
func _stamp(m:Vector2,k:=1.0):
	var s=spec(); var r=radius()*randf_range(.96,1.04)*pxm; var a:float=s.flow
	if tool=="can":
		a*=lerpf(1.0,.34,clampf((dist-.05)/.35,0,1)); press_=maxf(0,press_-.00006*(1.0+s.r*22)); if press_<.22: if randf()<.45*(1.0-press_/.22): return
		if press_<.22: a*=.6
	var c:Color=stroke.c; var br=tex[s.br][randi()%4]; var e=[m*pxm,Color(c.r*a*k,c.g*a*k,c.b*a*k,a*k),r*1.28,0.0 if s.br=="calig" else randf()*TAU,br]; cur.pen.todo.append(e); stroke.s.append(e); cur.cov[Vector2i(m*4.0)]=true; strokes+=1
	if randf()<s.drip*(.012 if tool=="can" else .016)*(1.6-clampf(dist*3,0,1.2) if tool=="can" else 1.0) and m.y<cur.sz.y-.1: cur.pen.drips.append({p=m+Vector2(randf_range(-.4,.4)*r/pxm,r/pxm*.4),l=randf_range(.10,.42)*(1.0 if tool=="can" else 1.7),t=0.0,w=randf_range(.004,.0075)*(1.0 if tool=="can" else 1.5),c=c,y=0.0,s=stroke.s})
func hold(dt:float): # mantener el dedo quieto acumula pintura y chorrea
	if painting and last!=null and speedv<.002: _stamp(last,minf(1,dt*18))
	speedv=0
func end():
	painting=false; if stroke.is_empty() or stroke.s.is_empty(): return
	cur.hist.append(stroke.s); var tot=0; for h in cur.hist: tot+=h.size()
	if tot>30000: await RenderingServer.frame_post_draw; if not cur.is_empty() and not painting: var im=cur.vp.get_texture().get_image(); cur.b0=ImageTexture.create_from_image(im); cur.hist.clear() # consolida lo pintado
	stroke={}
func undo():
	if cur.is_empty() or cur.hist.is_empty(): return
	cur.hist.pop_back(); cur.pen.todo.clear(); cur.pen.drips.clear(); cur.vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE; for h in cur.hist: cur.pen.todo.append_array(h)
	if cur.has("b0"): cur.pen.base=cur.b0
	_flush(cur)
func _process(dt):
	tm+=dt
	for s in spots:
		var d=pl.global_position.distance_to(s.o) if pl else 99.0; s.m.set_shader_parameter("tm",tm); s.m.set_shader_parameter("hint",clampf((14.0-d)/8.0,0,1)*(0.0 if not cur.is_empty() else .9)); s.m.set_shader_parameter("gon",0.0)
	if cur.is_empty(): return
	pl.pt.aside=lerpf(pl.pt.get("aside",0.0),smoothstep(1.1,1.5,idle),1-exp(-7*dt))
	if gon and guide: cur.m.set_shader_parameter("gon",.62); cur.m.set_shader_parameter("guide",guide); cur.m.set_shader_parameter("gpos",gpos); cur.m.set_shader_parameter("gsize",Vector2(gsize,gsize*.72))
	idle=0.0 if painting or shakeT>0 or capT>0 else idle+dt; hold(dt); _stand(); pl.pt.target=pl.pt.target.lerp(target,1-exp(-26*dt)); pl.pt.press=move_toward(pl.pt.press,1.0 if painting else 0.0,dt*14); pl.pt.dist=dist*.5
	shakeT=maxf(0,shakeT-dt); pl.pt.shake=smoothstep(0,.15,shakeT); if shakeT>0 and tool=="can": press_=minf(1,press_+dt*.95)
	if capT>0: capT+=dt/.85; if capT>.5 and nextcap!="": cap=nextcap; nextcap=""; pl.fx.emit("cap",pl.global_position+Vector3.UP,.8)
	if capT>=1: capT=0
	pl.pt.capk=capT; for c in capn: capn[c].visible=c==cap; 
	if capT>0: capn[cap].position=Vector3(0,.096,0)+Vector3(-.05,.01,.02)*sin(clampf((capT-.30)/.40,0,1)*PI)*2.0
	else: capn[cap].position=Vector3(0,.096-.003*pl.pt.press,0)
	var pen:Pen=cur.pen
	for d in pen.drips:
		d.t+=dt; var ny=d.l*(1-pow(1-clampf(d.t/2.4,0,1),2.2)); var r=d.w*pxm*1.5; var c=d.c; var y=d.y; while y<ny: var de=[(d.p+Vector2(sin(y*40)*.0012,y))*pxm,Color(c.r,c.g,c.b,1),r*lerpf(1.0,.7,y/d.l),0.0,tex.mark[0]]; pen.todo.append(de); d.s.append(de); y+=d.w*.45
		d.y=y
	pen.drips=pen.drips.filter(func(d): return d.t<2.4)
	if not pen.todo.is_empty(): _flush(cur)
	var on=painting and tool=="can" and shakeT<=0; mist.visible=on; var im:ImmediateMesh=cone.mesh; im.clear_surfaces()
	if on:
		var cc=Color(COLORS[col]).lerp(Color.WHITE,.30); var cam=camr; var N=canN.global_transform*Vector3(0,.104,.010); var S=pl.pt.target; var up=(S-N).cross(cam.global_position-N).normalized(); var rr=radius()*1.1; im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[N-up*.004,Vector2(.3,0)],[N+up*.004,Vector2(.7,0)],[S+up*rr,Vector2(1,1)],[N-up*.004,Vector2(.3,0)],[S+up*rr,Vector2(1,1)],[S-up*rr,Vector2(0,1)]]: im.surface_set_uv(q[1]); im.surface_add_vertex(q[0])
		im.surface_end(); cc.a=.60; conem.set_shader_parameter("col",cc); conem.set_shader_parameter("tm",tm); cc.a=.30; mistm.set_shader_parameter("col",cc); mistm.set_shader_parameter("tm",tm); mist.global_transform=Transform3D(Basis(cur.u,Vector3.UP,cur.n).scaled(Vector3.ONE*(rr*4+.12)),S+cur.n*.05)
