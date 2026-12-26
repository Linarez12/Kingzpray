extends Node3D
# elenco: who=a,b clip=idle cy= d= ry= t= ex=
func _ready():
	var arg={}; for a in OS.get_cmdline_user_args(): var k=a.split("="); arg[k[0]]=k[1] if k.size()>1 else "1"
	var W=arg.get("who","kai").split(","); var ry=arg.get("ry","0.35").split(","); var c=arg.get("clip","idle").split(","); var ex=arg.get("ex","neutral").split(","); var K=maxi(W.size(),ry.size()); var sp=float(arg.get("sp","0.95"))
	for i in K:
		var r=KaiRig.new(); add_child(r); r.build(W[i%W.size()],int(arg.get("lod","0"))); r.position.x=(i-(K-1)*.5)*sp; r.rotation.y=float(ry[i%ry.size()]); r.clip=c[i%c.size()]; r.ct=float(arg.get("t",".4")); r.advance(0,true); r.springs(.01,Vector3.ZERO); r.grip("L","relax"); r.grip("R","relax"); r.fk(); r.blink=9; r.expr=ex[i%ex.size()]; r.commit(9)
		if arg.has("mask"): r.set_mask(true)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.30,.32,.50); add_child(e)
	var cam=Camera3D.new(); cam.fov=float(arg.get("fov","24")); cam.position=Vector3(0,float(arg.get("cy","0.95")),float(arg.get("d","5.2"))); cam.near=.05; add_child(cam)
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/w/v.png"); get_tree().quit()
