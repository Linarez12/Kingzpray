shader_type spatial;
// Tinta, resplandor, grano de cinta, rayones de pelicula y fuga de luz
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D dep : hint_depth_texture, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float ink=0.30; uniform float glow=0.15; uniform float tm=0.0; uniform float sat=1.10; uniform int hq=1; uniform float speed=0.0; uniform float film=1.0;
void vertex(){ POSITION=vec4(VERTEX.xy*2.0,1.0,1.0); }
#define D(u) texture(dep,u).r
void fragment(){
	vec2 u=SCREEN_UV; vec2 px=1.0/VIEWPORT_SIZE;
	float wob=(texture(noise_tex,u*vec2(1.7,1.0)*1.6).b-0.5); vec2 uu=u+px*wob*2.0;
	float d=D(uu); float z=0.05/max(d,1e-6); float w=max(1.0,floor(VIEWPORT_SIZE.y/720.0*mix(1.45,0.72,smoothstep(4.0,28.0,z))+0.5)); vec2 o=px*w;
	float th=0.0045+0.00025*z; float edge=0.0; float m=d; int N=hq>0?4:1;
	for(int i=0;i<N;i++){ vec2 v=(floor((uu+vec2(float(i&1),float(i>>1))*px)/px)+0.5)*px; float dd=D(v);
		float l=D(v-vec2(o.x,0.0)),r=D(v+vec2(o.x,0.0)),t=D(v-vec2(0.0,o.y)),b=D(v+vec2(0.0,o.y)); m=max(dd,max(max(l,r),max(t,b)));
		edge+=smoothstep(th,th*2.6,(abs(l+r-2.0*dd)+abs(t+b-2.0*dd))/m)/float(N); }
	edge*=(1.0-smoothstep(55.0,130.0,0.05/max(m,1e-6)))*(0.74+0.5*smoothstep(0.35,0.55,texture(noise_tex,u*vec2(3.1,1.7)).r));
	vec3 c=textureLod(scr,u,0.0).rgb; c=1.0-exp(-c*2.45); c=pow(max(c,vec3(0.0)),vec3(1.0/1.75));
	c=mix(c,vec3(0.040,0.040,0.110),clamp(edge*ink,0.0,0.96)); ALBEDO=pow(c,vec3(2.2)); // tono y tinta; el resto va en final.gdshader
}
