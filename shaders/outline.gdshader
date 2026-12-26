shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable; uniform float w=0.0021; uniform float dim=1.0;
void vertex(){ float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz); VERTEX+=NORMAL*w*COLOR.g*clamp(d*0.30,0.35,2.6); if(COLOR.g<0.5) VERTEX=vec3(0.0,-50.0,0.0); }
void fragment(){ vec4 t=texture(tex,UV); if(t.a<0.42) discard; ALBEDO=pow(t.rgb,vec3(2.6))*vec3(0.22,0.15,0.26)*dim+vec3(0.004,0.002,0.010); }
