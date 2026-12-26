extends Node3D
func _ready():
	var arg={}; for a in OS.get_cmdline_user_args(): var k=a.split("="); arg[k[0]]=k[1] if k.size()>1 else "1"
	var no=ImageTexture.create_from_image(Image.load_from_file("res://tex/noise.png")); var fi=Image.load_from_file("res://tex/face.png"); fi.generate_mipmaps(); var ft=ImageTexture.create_from_image(fi)
	var sun=DirectionalLight3D.new(); sun.rotation=Vector3(-.8,.55,0); sun.shadow_enabled=true; sun.light_energy=.62; sun.light_color=Color(1,.93,.97); add_child(sun)
	var cl=arg.get("clips","idle,walk,jog,sprint,air,roll,slide,climb").split(","); var tt=arg.get("t","0.2").split(",")
	for i in cl.size():
		var m=ShaderMaterial.new(); m.shader=load("res://shaders/toon.gdshader"); m.set_shader_parameter("noise_tex",no); m.set_shader_parameter("face_tex",ft); m.set_shader_parameter("kind",1); m.set_shader_parameter("key_dir",sun.basis.z)
		var r=KaiRig.new(); add_child(r); r.build(m); r.clip=cl[i]; r.ct=float(tt[i%tt.size()]); r.advance(0); r.springs(.01,Vector3.ZERO); r.fk(); r.blink=9; r.expr=arg.get("ex","neutral").split(",")[i%arg.get("ex","neutral").split(",").size()]
		if arg.has("grip"): r.grip("R",arg.grip.split(",")[i%arg.grip.split(",").size()]); r.grip("L",arg.grip.split(",")[i%arg.grip.split(",").size()])
		r.commit(0); r.position.x=(i-(cl.size()-1)*.5)*float(arg.get("dx","1.1")); r.rotation.y=float(arg.get("ry","0.5").split(",")[i%arg.get("ry","0.5").split(",").size()])
	var fl=MeshInstance3D.new(); fl.mesh=PlaneMesh.new(); fl.mesh.size=Vector2(30,30); var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.25,.2,.42); fl.material_override=fm; add_child(fl)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.30,.18,.50); add_child(e)
	var cam=Camera3D.new(); cam.fov=float(arg.get("fov","30")); cam.near=.05; add_child(cam); var cy=float(arg.get("cy","0.95")); cam.position=Vector3(float(arg.get("cx","0")),cy+float(arg.get("up",".2")),float(arg.get("d","9"))); cam.look_at(Vector3(float(arg.get("cx","0")),cy,0))
	var q=MeshInstance3D.new(); q.mesh=QuadMesh.new(); var pm=ShaderMaterial.new(); pm.shader=load("res://shaders/post.gdshader"); pm.set_shader_parameter("noise_tex",no); q.material_override=pm; q.extra_cull_margin=1e4; q.position.z=-1; cam.add_child(q)
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://kai.png"); get_tree().quit()
