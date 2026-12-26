extends Node3D
# tira de cuadros de clips: clips=a,b,c -> user://c_<clip>.jpg
func _ready():
	var arg={}; for a in OS.get_cmdline_user_args(): var k=a.split("="); arg[k[0]]=k[1] if k.size()>1 else "1"
	var no=load("res://tex/noise.png"); var sun=DirectionalLight3D.new(); sun.rotation=Vector3(-.8,.55,0); sun.light_energy=.7; add_child(sun); var R=[]; var K=10
	for i in K:
		var m=ShaderMaterial.new(); m.shader=load("res://shaders/toon.gdshader"); m.set_shader_parameter("noise_tex",no); m.set_shader_parameter("kind",1); m.set_shader_parameter("key_dir",sun.basis.z); m.set_shader_parameter("ambient_col",Color(.6,.5,.85))
		var r=KaiRig.new(); add_child(r); r.build(m); r.position.x=(i-(K-1)*.5)*1.5; r.rotation.y=float(arg.get("ry","1.1")); R.append(r)
	var fl=MeshInstance3D.new(); fl.mesh=PlaneMesh.new(); fl.mesh.size=Vector2(30,3); var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.25,.2,.42); fl.material_override=fm; add_child(fl)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.45,.35,.62); add_child(e)
	var cam=Camera3D.new(); cam.projection=1; cam.size=2.35; cam.position=Vector3(0,1.35,8); cam.rotation.x=-.07; add_child(cam)
	for c in arg.clips.split(","):
		var L=R[0].clip_len(c)
		for i in K: var r=R[i]; r.clip=c; r.pclip=""; r.fade=1; r.rate=1; r.ct=L*i/(K-1.0)*.999; r.advance(0,true); r.springs(.01,Vector3.ZERO); r.fk(); r.blink=9; r.commit(0)
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("user://c_%s.jpg"%c,.9)
	get_tree().quit()
