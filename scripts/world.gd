class_name World extends Node3D
# Carga el barrio, crea cada colision, mueve luces, gente, taxis y tren
var mats:=[]; var signm:ShaderMaterial; var scrm:ShaderMaterial; var wet:ShaderMaterial; var skym:ShaderMaterial; var no:Texture2D
var data:Dictionary; var lights:=[]; var maxl:=16; var key:Vector3; var sun:DirectionalLight3D; var refl:SubViewport; var rcam:Camera3D
var props:Dictionary; var pblob:PackedByteArray; var pcache:={}
var cars:=[]; var train:Node3D; var ttrain:=18.0; var body:StaticBody3D; var tm:=0.0; var lt:=0.0; var focus:=Vector3.ZERO
static func tx(p:String)->Texture2D: return load("res://tex/"+p)
func mesh_at(b:PackedByteArray,o:int,nv:int,ni:int,col8:=true)->ArrayMesh:
	var A=[]; A.resize(Mesh.ARRAY_MAX); A[0]=b.slice(o,o+nv*12).to_vector3_array(); o+=nv*12; A[1]=b.slice(o,o+nv*12).to_vector3_array(); o+=nv*12
	if col8:
		var C:=PackedColorArray(); C.resize(nv)
		for i in nv: C[i]=Color8(b[o+i*4],b[o+i*4+1],b[o+i*4+2],b[o+i*4+3])
		A[Mesh.ARRAY_COLOR]=C; o+=nv*4
	A[Mesh.ARRAY_TEX_UV]=b.slice(o,o+nv*8).to_vector2_array(); o+=nv*8; A[Mesh.ARRAY_INDEX]=b.slice(o,o+ni*4).to_int32_array()
	var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A); return m
func city_mesh(b:PackedByteArray,e:Array)->ArrayMesh:
	var o=int(e[0]); var nv=int(e[1]); var ni=int(e[2]); var A=[]; A.resize(Mesh.ARRAY_MAX); A[0]=b.slice(o,o+nv*12).to_vector3_array(); o+=nv*12; A[1]=b.slice(o,o+nv*12).to_vector3_array(); o+=nv*12
	A[Mesh.ARRAY_CUSTOM0]=b.slice(o,o+nv*16).to_float32_array(); o+=nv*16; A[Mesh.ARRAY_TEX_UV]=b.slice(o,o+nv*8).to_vector2_array(); o+=nv*8; A[Mesh.ARRAY_TEX_UV2]=b.slice(o,o+nv*8).to_vector2_array(); o+=nv*8; A[Mesh.ARRAY_INDEX]=b.slice(o,o+ni*4).to_int32_array()
	var fl=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A,[],{},fl); return m
var citym:ShaderMaterial
func _citymat()->ShaderMaterial:
	var im:=[]
	for i in 8:
		var t:Image=tx("mat%d.png"%i).get_image(); if t.is_compressed(): t.decompress()
		t.convert(Image.FORMAT_RGB8); t.clear_mipmaps(); t.generate_mipmaps(); im.append(t)
	var ta=Texture2DArray.new(); ta.create_from_images(im); citym=ShaderMaterial.new(); citym.shader=load("res://shaders/city.gdshader"); citym.set_shader_parameter("mats",ta); citym.set_shader_parameter("wins",tx("win.png")); citym.set_shader_parameter("noise_tex",no); return citym
var hq:=1; var chars:=[]; var gimg:Image; var cl:={}
# luz de personajes: se calcula una vez por personaje (no por pixel) y se suaviza
func char_light(m:ShaderMaterial,p:Vector3,dt:float,snap:=false):
	var C:=Vector3.ZERO; var D:=Vector3.ZERO; var best:=0.0; var bd:=Vector3(-.6,.3,-.6); var bc:=Vector3(.35,.25,.55); var q=p+Vector3.UP*1.2
	for l in lights:
		var d:Vector3=l[0]-q; var L=d.length(); if L>=l[3]: continue
		var k=1.0-L/l[3]; k=k*k*l[2]; var c=Vector3(l[1].r,l[1].g,l[1].b)*k; C+=c; D+=d/L*k
		if k>best: best=k; bd=d/L; bc=c
	var am=clampf((C.x+C.y+C.z)*.55,0,1); var litc=Vector3(.86,.88,1.04).lerp(Vector3(1.0,.95,.96),am)+C*.20; var sh=Vector3(.40,.36,.62)+C*.12; var dir=(key*1.0+D.normalized()*minf(D.length(),1.0)*.8); dir.y=maxf(dir.y,.30); dir=dir.normalized()
	var o=cl.get(m); var k2=1.0 if o==null or snap else 1.0-exp(-dt*5.0)
	if o==null: o=[litc,sh,dir,bd,bc]; cl[m]=o
	else: o[0]=o[0].lerp(litc,k2); o[1]=o[1].lerp(sh,k2); o[2]=o[2].lerp(dir,k2).normalized(); o[3]=o[3].lerp(bd,k2); o[4]=o[4].lerp(bc,k2)
	m.set_shader_parameter("lit",o[0]); m.set_shader_parameter("shade",o[1]); m.set_shader_parameter("ldir",o[2]); m.set_shader_parameter("rimd",o[3]); m.set_shader_parameter("rimc",o[4]*1.1+Vector3(.10,.10,.18))
func toon(kind:int)->ShaderMaterial:
	var m=ShaderMaterial.new(); m.shader=load("res://shaders/toon.gdshader"); m.set_shader_parameter("noise_tex",no); m.set_shader_parameter("kind",kind); m.set_shader_parameter("key_dir",key)
	m.set_shader_parameter("key",.46 if kind>0 else .42); m.set_shader_parameter("ambient_col",Color(.42,.34,.70) if kind>0 else Color(.37,.33,.66)); mats.append(m); return m
func prop(n:String,mat:Material=null)->MeshInstance3D:
	if not pcache.has(n): var p=props[n]; pcache[n]=mesh_at(pblob,int(p[0]),int(p[1]),int(p[2]))
	var mi=MeshInstance3D.new(); mi.mesh=pcache[n]; mi.material_override=mat if mat else pmat(); return mi
var _pm:ShaderMaterial
func pmat()->ShaderMaterial:
	if not _pm: _pm=toon(0); _pm.set_shader_parameter("ambient_col",Color(.60,.50,.95)); _pm.set_shader_parameter("key",.8)
	return _pm
func piv(n:String)->Vector3: var p=props[n]; return Vector3(p[3],p[4],p[5])
func build(quality:int):
	no=tx("noise.png"); data=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); props=JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")); pblob=FileAccess.get_file_as_bytes("res://data/props.bin")
	maxl=8 if quality>1 else 5; hq=quality
	sun=DirectionalLight3D.new(); sun.rotation=Vector3(-.95,.62,0); sun.light_color=Color(.93,.86,1.0); sun.light_energy=.60; sun.shadow_enabled=true; sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance=30 if quality>0 else 18; sun.shadow_bias=.04; sun.shadow_normal_bias=1.2; add_child(sun); key=sun.basis.z
	var wm=_citymat()
	for k in [["w",wm],["ws",null],["wb",null]]:
		var b=FileAccess.get_file_as_bytes("res://data/%s.bin"%k[0]); var mt=k[1]
		if k[0]=="ws": signm=ShaderMaterial.new(); signm.shader=load("res://shaders/sign.gdshader"); signm.set_shader_parameter("t",tx("signs.png")); mt=signm
		if k[0]=="wb": scrm=ShaderMaterial.new(); scrm.shader=load("res://shaders/sign.gdshader"); scrm.set_shader_parameter("t",tx("screens.png")); scrm.set_shader_parameter("scr",true); scrm.set_shader_parameter("gain",1.15); mt=scrm
		for e in data.mesh[{w="w",ws="s",wb="b"}[k[0]]]: var mi=MeshInstance3D.new(); mi.mesh=city_mesh(b,e) if k[0]=="w" else mesh_at(b,int(e[0]),int(e[1]),int(e[2])); mi.material_override=mt; mi.cast_shadow=0; add_child(mi)
	# colisiones exactas
	body=StaticBody3D.new(); add_child(body); var c=FileAccess.get_file_as_bytes("res://data/col.bin").to_float32_array(); var cache:={}
	for i in range(0,c.size(),17):
		var s:Shape3D; var kk="%d_%.3f_%.3f_%.3f"%[c[i],c[i+4],c[i+5],c[i+6]]
		if cache.has(kk): s=cache[kk]
		elif c[i]<.5: s=BoxShape3D.new(); s.size=Vector3(c[i+4],c[i+5],c[i+6])*2; s.margin=.01; cache[kk]=s
		else: s=CylinderShape3D.new(); s.radius=c[i+4]; s.height=c[i+5]*2; s.margin=.01; cache[kk]=s
		var cs=CollisionShape3D.new(); cs.shape=s; cs.transform=Transform3D(Basis(Vector3(c[i+7],c[i+8],c[i+9]),Vector3(c[i+10],c[i+11],c[i+12]),Vector3(c[i+13],c[i+14],c[i+15])).orthonormalized(),Vector3(c[i+1],c[i+2],c[i+3])); body.add_child(cs)
	for q in [Vector4(0,-52.9,54,.4)]: pass
	for w in [[Vector3(0,20,-52),Vector3(130,60,1)],[Vector3(0,20,60.5),Vector3(130,60,1)],[Vector3(-60.5,20,0),Vector3(1,60,130)],[Vector3(60.5,20,0),Vector3(1,60,130)]]: var cs=CollisionShape3D.new(); cs.shape=BoxShape3D.new(); cs.shape.size=w[1]; cs.position=w[0]; body.add_child(cs)
	body.collision_layer=1
	# cielo y calle
	var dome=MeshInstance3D.new(); dome.mesh=SphereMesh.new(); dome.mesh.radius=400; dome.mesh.height=800; skym=ShaderMaterial.new(); skym.shader=load("res://shaders/sky.gdshader"); skym.set_shader_parameter("t",tx("sky.jpg")); dome.material_override=skym; dome.cast_shadow=0; add_child(dome)
	wet=ShaderMaterial.new(); wet.shader=load("res://shaders/wet.gdshader"); wet.set_shader_parameter("noise_tex",no); wet.set_shader_parameter("gl",tx("ground.png")); var g=MeshInstance3D.new(); g.mesh=PlaneMesh.new(); g.mesh.size=Vector2(420,420); g.material_override=wet; g.layers=2; g.cast_shadow=0; add_child(g)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.02,.01,.05); add_child(e)
	if quality>0:
		refl=SubViewport.new(); refl.size=Vector2i(get_viewport().get_visible_rect().size*.5); refl.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(refl); rcam=Camera3D.new(); rcam.near=.05; rcam.far=260 if quality>1 else 90; rcam.cull_mask=1; refl.add_child(rcam); rcam.current=true; wet.set_shader_parameter("refl",refl.get_texture()); wet.set_shader_parameter("mirror",true)
	for l in data.lights: lights.append([Vector3(l[0],l[1],l[2]),Color(l[3],l[4],l[5]),l[6],l[7]])
	_traffic()
# rutas de acera para la gente (calle.gd)
const ROUTES=[[[-8.0,-52],[-8.0,-9],[-8.0,-9]],[[8.0,54],[8.0,30],[8.0,9.0]],[[-8.0,54],[-8.0,35.5],[-8.6,9]],[[8.2,-46],[8.2,-24],[8.2,-9]],[[-54,8.0],[-30,8.0],[-9,8.0]],[[54,8.0],[30,8.0],[9,8.0]],[[-54,-8.0],[-30,-8.0],[-9,-8.0]],[[54,-8.0],[30,-8.0],[9,-8.0]],[[19.6,12],[20.2,28],[20.0,48]],[[-14,-22.0],[-24,-21.8],[-33,-21]]]
func _traffic():
	for i in 6:
		var n=prop("car%d"%(i%4)); add_child(n); var b=AnimatableBody3D.new(); b.sync_to_physics=false; var cs=CollisionShape3D.new(); cs.shape=BoxShape3D.new(); cs.shape.size=Vector3(1.72,1.40,4.24); cs.position.y=.80; b.add_child(cs); b.collision_layer=4; b.collision_mask=0; n.add_child(b)
		cars.append({n=n,ax=i%2,s=1 if (i/2)%2==0 else -1,p=-50.0+i*19.0,v=0.0,stop=0.0})
	train=Node3D.new(); for q in 4: var t=prop("train"); t.position=Vector3(0,7.42,q*18.1-27); train.add_child(t)
	train.rotation.y=PI/2; train.position=Vector3(-200,0,-46); add_child(train)
func _physics_process(dt):
	for c in cars:
		var lane=-2.4*c.s if c.ax==0 else 2.4*c.s; var P=Vector3(lane,0,c.p*c.s) if c.ax==0 else Vector3(c.p*c.s,0,lane); var F=Vector3(0,0,c.s) if c.ax==0 else Vector3(c.s,0,0); var rel=focus-P; var ah=rel.dot(F); var sd=(rel-F*ah); sd.y=0; var tgt=9.0
		if ah>-1.5 and ah<11 and sd.length()<1.9 and focus.y<2.0: tgt=0.0
		for o in cars: if o!=c and o.ax==c.ax and o.s==c.s: var g=fposmod(o.p-c.p,116.0); if g<9.0: tgt=minf(tgt,o.v*.8)
		var red=fmod(tm,24.0)<12.0; if (red==(c.ax==0)) and c.p>-14 and c.p<-10.5: tgt=0.0
		c.v=move_toward(c.v,tgt,dt*(9.0 if tgt<c.v else 3.5)); c.p+=c.v*dt; if c.p>58: c.p-=116
		c.n.position=P; c.n.rotation.y=atan2(F.x,F.z); c.n.visible=absf(c.p)<57.5
	ttrain-=dt; if ttrain<0: train.position.x+=dt*23; if train.position.x>220: train.position.x=-220; ttrain=26
func set_mirror(on:bool): wet.set_shader_parameter("mirror",on and refl!=null); if refl: refl.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
func update(cam:Camera3D,foc:Vector3,dt:float,shadow_r:float):
	focus=foc; tm+=dt; lt-=dt
	for m in [signm,scrm,skym,wet]: m.set_shader_parameter("tm",tm)
	wet.set_shader_parameter("sp",Vector4(foc.x,foc.z,0,shadow_r))
	if lt<=0:
		lt=.10; var c=foc.lerp(cam.global_position-cam.global_basis.z*9.0,.5); var L=[]; for l in lights: L.append([l[0].distance_squared_to(c),l])
		for q in cars: if absf(q.p)<50: var F=q.n.basis.z; L.append([q.n.position.distance_squared_to(c),[q.n.position+F*3.6+Vector3.UP*.7,Color(1,.92,.72),1.0,6.0]])
		L.sort_custom(func(a,b): return a[0]<b[0]); var n=mini(maxl,L.size()); var far=sqrt(L[mini(n,L.size()-1)][0]); var P=[]; var C=[]
		for i in n: var l=L[i][1]; var k=l[2]*clampf((far-sqrt(L[i][0]))/6.0,0,1); P.append(Vector4(l[0].x,l[0].y,l[0].z,l[3])); C.append(Vector4(l[1].r,l[1].g,l[1].b,k))
		while P.size()<16: P.append(Vector4(0,-99,0,1)); C.append(Vector4.ZERO)
		for m in mats+[wet]: m.set_shader_parameter("nl",n); m.set_shader_parameter("lp",P); m.set_shader_parameter("lc",C)
	if refl:
		var b=cam.global_basis; var o=cam.global_position; rcam.fov=cam.fov
		rcam.global_transform=Transform3D(Basis(_mx(b.x),-_mx(b.y),_mx(b.z)),_mx(o))
static func _mx(v:Vector3)->Vector3: return Vector3(v.x,-v.y,v.z)
