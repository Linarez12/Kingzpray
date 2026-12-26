shader_type spatial;
// Firmas rapidas: atlas de 8x4, aparecen de izquierda a derecha como si las estuvieran trazando
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D t : filter_linear_mipmap; uniform sampler2D mine : filter_linear; uniform float hasmine=0.0; uniform sampler2D noise_tex : repeat_enable, filter_linear; uniform float tm=0.0;
varying flat vec4 cu;
void vertex(){ cu=INSTANCE_CUSTOM; }
void fragment(){
	vec2 u=UV; vec4 c; float row=floor(cu.y+0.5); if(row<-0.5) discard;
	if(hasmine>0.5&&row<0.5&&mod(cu.x,2.0)<0.5){ c=texture(mine,u); c.rgb/=max(c.a,0.01); } else c=texture(t,(vec2(cu.x,row)+clamp(u,0.01,0.99))/vec2(8.0,4.0));
	float w=u.x*0.8+texture(noise_tex,u*0.7).b*0.25; c.a*=smoothstep(w-0.04,w,cu.z*1.12); ALBEDO=pow(c.rgb,vec3(2.0))*0.86; ALPHA=c.a;
}
