shader_type spatial;
render_mode cull_back, specular_disabled;
uniform sampler2D t : filter_linear_mipmap; uniform float gain=1.35; uniform float tm=0.0; uniform bool scr=false; uniform vec3 amb=vec3(0.34,0.28,0.55);
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 u=UV; float fl=1.0;
	if(scr){ vec2 c=floor(u*vec2(4.0,2.0)); vec2 f=fract(u*vec2(4.0,2.0)); float id=c.x+c.y*4.0; float s=floor(tm/7.0+id*0.37); float k=fract(tm/7.0+id*0.37);
		id=mod(id+s*3.0,8.0); if(k>0.94){ float b=floor(f.y*18.0); f.x=fract(f.x+(fract(sin(b*91.7+floor(tm*14.0))*437.0)-0.5)*0.35); fl=1.25; }
		f=clamp(f,0.004,0.996); u=(vec2(mod(id,4.0),floor(id/4.0))+f)*vec2(0.25,0.5); fl*=0.93+0.07*sin(f.y*380.0+tm*9.0); }
	else { float h=fract(sin(dot(floor(wp*0.35),vec3(12.9,78.2,37.7)))*437.5); if(h>0.88&&fract(tm*(1.7+h)+h*7.0)>0.88) fl=0.35; }
	vec3 c=pow(texture(t,u).rgb,vec3(1.9)); float e=step(0.01,COLOR.a); ALBEDO=c*(1.0-e)*0.4; EMISSION=c*mix(amb,vec3(gain*fl*max(COLOR.a,0.6)),e); ROUGHNESS=1.0; }
