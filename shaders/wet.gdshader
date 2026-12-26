shader_type spatial;
// Calle mojada: reflejo real (alta) o estelas de neon calculadas (cel)
render_mode unshaded, shadows_disabled;
uniform sampler2D refl : filter_linear; uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap; uniform float tm=0.0; uniform bool mirror=false; uniform sampler2D gl : filter_linear;
uniform int nl=0; uniform vec4 lp[16]; uniform vec4 lc[16]; uniform vec4 fog_col=vec4(0.130,0.185,0.400,0.0062); uniform vec4 sp=vec4(0.0);
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float a=texture(noise_tex,wp.xz*0.07).r; float g=texture(noise_tex,wp.xz*0.8).b; float puddle=smoothstep(0.38,0.52,a); vec3 v3=wp-CAMERA_POSITION_WORLD; float dist=length(v3); vec3 V=v3/dist;
	vec3 c=vec3(0.050,0.066,0.125)*(0.75+0.5*g); float f=mix(0.30,1.0,pow(1.0-abs(V.y),2.0))*mix(0.38,0.95,puddle);
	if(mirror){
		vec2 rip=(vec2(texture(noise_tex,wp.xz*0.5+vec2(tm*0.03,0.0)).b,texture(noise_tex,wp.xz*0.5+vec2(0.5,tm*0.02)).b)-0.5)*vec2(0.010,0.05)*mix(2.2,0.55,puddle);
		vec2 uv=clamp(vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+rip,vec2(0.001),vec2(0.999));
		vec3 r=texture(refl,uv).rgb*0.5+0.25*(texture(refl,uv+vec2(0.0,0.02)).rgb+texture(refl,uv-vec2(0.0,0.02)).rgb); c+=pow(r,vec3(2.0))*f;
	}
	vec3 R=vec3(V.x,-V.y,V.z); vec3 R2=vec3(R.x+(g-0.5)*0.06,R.y,R.z+(g-0.5)*0.06);
	for(int i=0;i<nl;i++){ vec3 L=lp[i].xyz-wp; float ld=length(L.xz); vec2 h=normalize(R2.xz); float side=abs(L.x*h.y-L.z*h.x); float al=dot(L.xz,h); if(al<0.0) continue;
		float w=0.35+ld*0.05; float vy=R.y/max(length(R.xz),0.02)*al; float dy=vy-L.y; float s=exp(-side*side/(w*w))*exp(-dy*dy/(mirror?3.0:14.0)); c+=lc[i].rgb*lc[i].a*s*f*(mirror?0.10:0.42);
 }
	vec4 lm=texture(gl,clamp(wp.xz/120.0+0.5,0.0,1.0)); vec3 ne=lm.rgb*lm.rgb*3.0; float in_=step(max(abs(wp.x),abs(wp.z)),60.0); c+=(vec3(0.13,0.13,0.17)*(0.70+0.45*g))*ne*1.5*in_; c*=mix(1.0,0.35+0.65*lm.a,in_);
	if(!mirror) c+=vec3(0.10,0.12,0.30)*f*0.35*smoothstep(0.35,0.0,abs(V.y));
	c*=1.0-0.62*smoothstep(sp.w,sp.w*0.45,length(wp.xz-sp.xy))*step(0.01,sp.w);
	c=mix(c,fog_col.rgb,clamp(1.0-exp(-dist*fog_col.a),0.0,0.85)); ALBEDO=c;
}
