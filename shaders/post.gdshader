shader_type spatial;
// Tinta, resplandor, grano de cinta, rayones de pelicula y fuga de luz
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D dep : hint_depth_texture, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float ink=1.0; uniform float glow=0.15; uniform float tm=0.0; uniform float sat=1.10; uniform int hq=1; uniform float speed=0.0; uniform float film=1.0;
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
	vec2 q=u-0.5; float ca=0.0012+0.004*speed; vec3 c=texture(scr,u).rgb; if(hq>0){ c.r=texture(scr,u+q*ca).r; c.b=texture(scr,u-q*ca).b; }
	if(speed>0.02){ vec3 s=c; for(int i=1;i<4;i++) s+=texture(scr,u-q*float(i)*0.012*speed).rgb; c=mix(c,s*0.25,smoothstep(0.12,0.5,length(q))); }
	vec3 g=vec3(0.0); for(int i=2;i<(hq>0?7:6);i++) g+=max(textureLod(scr,u,float(i)).rgb-0.30,0.0);
	if(hq>0) for(int i=1;i<4;i++){ float f=float(i)*0.013; g+=max(textureLod(scr,u+vec2(f,0.0),3.0).rgb-0.55,0.0)*0.5+max(textureLod(scr,u-vec2(f,0.0),3.0).rgb-0.55,0.0)*0.5; }
	c+=g*glow; c=mix(c,vec3(0.018,0.008,0.040),clamp(edge*ink,0.0,0.97));
	float gy=dot(c,vec3(0.3,0.59,0.11)); c=mix(vec3(gy),c,sat); c+=vec3(0.030,0.006,0.052)*(1.0-smoothstep(0.0,0.35,gy));
	float ft=floor(tm*12.0); float gr=texture(noise_tex,u*vec2(2.6,1.46)+vec2(fract(ft*0.37),fract(ft*0.61))).b-0.5; c*=1.0+gr*0.17*film;
	if(film>0.5){ float sx=fract(ft*0.713); if(fract(ft*0.219)>0.86) c+=0.10*smoothstep(0.0009,0.0,abs(u.x-sx-0.01*sin(u.y*9.0))); c+=vec3(0.16,0.02,0.10)*smoothstep(0.42,0.0,length(u-vec2(0.02+0.05*sin(tm*0.21),0.92)))*0.35; }
	c*=1.0-dot(q,q)*0.60; ALBEDO=pow(max(c,vec3(0.0)),vec3(1.0/1.55));
}
