extends Node3D
func _ready():
	var arg={}; for a in OS.get_cmdline_user_args(): var k=a.split("="); arg[k[0]]=k[1] if k.size()>1 else "1"
	var t0=Time.get_ticks_msec(); var w=World.new(); add_child(w); w.build(int(arg.get("q","2"))); print("OUT carga ms ",Time.get_ticks_msec()-t0)
	var cam=Camera3D.new(); cam.near=.05; cam.far=500; cam.fov=60; add_child(cam); cam.current=true
	var q=MeshInstance3D.new(); q.mesh=QuadMesh.new(); var pm=ShaderMaterial.new(); pm.shader=load("res://shaders/post.gdshader"); pm.set_shader_parameter("noise_tex",w.no); q.material_override=pm; q.extra_cull_margin=1e4; q.position.z=-1; q.layers=2; q.cast_shadow=0; cam.add_child(q)
	var kai=KaiRig.new(); add_child(kai); kai.build(w.toon(1))
	var V=[[0,1.5,-11, 0,3.5,20],[-3,1.7,14, 8,4.5,-20],[20.6,1.8,20, 20.6,2.0,45],[-10,3.5,9.5,-34,1.5,30],[20,9,-6,19,4,-32],[-24,1.7,-8.5,-40,2.0,-32],[0,34,-44,0,0,8]]
	for i in V.size():
		var v=V[i]; cam.position=Vector3(v[0],v[1],v[2]); cam.look_at(Vector3(v[3],v[4],v[5])); var f=-cam.basis.z; f.y=0; f=f.normalized(); var kp=cam.position+f*3.4+cam.basis.x*(-.7); kp.y=0.0 if absf(kp.x)<6 else .14; kai.position=kp; kai.rotation.y=atan2(f.x,f.z)+(.5 if i!=2 else 2.6); kai.clip=["idle","walk","idle","jog","arms","idle","idle"][i]; kai.ct=.3; kai.advance(0); kai.springs(.01,Vector3.ZERO); kai.fk(); kai.commit(0)
		w.lt=0; w.update(cam,kp,.05,.35); pm.set_shader_parameter("tm",w.tm)
		for k in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("user://barrio%d.jpg"%i,.9)
	get_tree().quit()
