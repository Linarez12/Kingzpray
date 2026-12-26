shader_type spatial;
// Barrio: luz horneada con sombras (CUSTOM1), materiales pintados y ventanas vivas. Sin ciclos de luces: barato en cel.
render_mode cull_back, specular_disabled;
uniform sampler2DArray mats : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wins : filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 ambient_col=vec3(0.46,0.52,0.86); uniform vec3 moon_col=vec3(0.52,0.66,1.05);
uniform vec4 fog_col=vec4(0.130,0.185,0.400,0.0062); uniform float emis_gain=1.55; uniform float tm=0.0; uniform float detail=1.0;
varying vec3 wp; varying vec3 wn; varying vec4 al; varying vec4 li; varying vec4 qd;
vec3 up(float f){ return vec3(floor(f/65536.0),floor(mod(f,65536.0)/256.0),mod(f,256.0))/255.0; }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL; vec3 a=up(CUSTOM0.x),l=up(CUSTOM0.y),e=up(CUSTOM0.z); al=vec4(a,e.x); li=vec4(l,e.y); qd=vec4(UV2,CUSTOM0.w,e.z); }
void fragment(){
	vec3 n=normalize(wn); vec3 v3=wp-CAMERA_POSITION_WORLD; float dist=length(v3); vec3 V=v3/max(dist,0.001); float mt=floor(qd.z+0.5); float em=al.a; vec3 col=al.rgb; vec3 extra=vec3(0.0); float gloss=0.0;
	if(mt>19.5){ // ventana: cuarto pintado con un poco de paralaje
		float k=mt-20.0; vec2 q=UV; vec3 tt=normalize(cross(vec3(0.0,1.0,0.0),n)); vec2 par=vec2(dot(V,tt),-V.y)/max(0.35,-dot(V,n)); vec2 u2=clamp(q+par*0.055*step(k,11.5),0.012,0.988);
		vec3 w=texture(wins,(vec2(mod(k,4.0),floor(k*0.25))+u2)*0.25).rgb; vec3 fr=texture(wins,(vec2(mod(k,4.0),floor(k*0.25))+clamp(q,0.012,0.988))*0.25).rgb; float ed=min(min(q.x,1.0-q.x),min(q.y,1.0-q.y)); if(ed<0.022||abs(q.x-0.5)<0.013) w=fr;
		if(k<11.5){ col=w*mix(vec3(1.0),al.rgb,0.72); em=0.92; } else { col=w*0.62; em=0.0; float fre=pow(1.0-abs(dot(V,n)),3.0); extra=vec3(0.20,0.30,0.55)*fre*0.8; }
	} else if(mt>7.5&&mt<8.5){ // follaje: manchas de hojas en tres tonos
		float lf=texture(noise_tex,wp.xz*1.7+wp.y*vec2(1.3,0.9)).b*0.6+0.22*n.y+0.20; col=al.rgb*mix(0.72,1.38,smoothstep(0.34,0.66,lf));
	} else if(em<0.5){
		vec3 an=abs(n); vec2 uv=an.y>0.6?wp.xz:(an.x>an.z?vec2(wp.z*sign(n.x),-wp.y):vec2(-wp.x*sign(n.z),-wp.y)); float sc=mt<0.5?0.17:mt<1.5?0.42:mt<2.5?0.62:mt<3.5?0.55:mt<4.5?0.85:mt<5.5?0.167:0.30;
		float fd=smoothstep(46.0,16.0,dist)*detail; vec3 t=texture(mats,vec3(uv*sc,mt)).rgb; vec3 g=vec3(texture(noise_tex,uv*0.035).r); g.g=texture(noise_tex,uv*0.09+0.3).r;
		col*=mix(1.0,0.80+t.r*0.40,mix(0.45,1.0,fd)); col+=al.rgb*t.g*0.25*fd;
		// escurridos y mugre: mas al pie y bajo los bordes
		float hw=qd.y-UV.y; float dirt=smoothstep(0.42,0.66,g.g+(an.y<0.5?0.18*smoothstep(1.2,0.0,min(hw,UV.y)):0.0)); col*=1.0-0.10*dirt; col*=mix(vec3(0.93,0.96,1.04),vec3(1.05,1.02,0.97),smoothstep(0.30,0.65,g.r));
		// filo claro en aristas, como pincelada
		float d=min(min(UV.x,qd.x-UV.x),min(UV.y,qd.y-UV.y)); float big=step(0.25,min(qd.x,qd.y)); float hl=smoothstep(0.034,0.018,d)*big*fd*(0.55+0.45*step(0.45,t.b)); col=mix(col,al.rgb*1.55+0.05,hl*0.55);
		if(an.y>0.6&&wp.y<1.2){ gloss=0.40*smoothstep(0.36,0.56,g.r); }
	}
	vec3 base=pow(max(col,vec3(0.0)),vec3(2.0)); vec3 ne=li.rgb*li.rgb*3.0; float ao=li.a;
	// neon en escalones suaves: se lee como cel, no como degradado de plastico
	float L=max(ne.r,max(ne.g,ne.b)); float nz=(texture(noise_tex,wp.xz*0.06+wp.y*0.05).r-0.5)*0.12; float s=L*4.0+nz; float st=(floor(s)+smoothstep(0.32,0.68,fract(s)))/4.0; ne*=mix(1.0,st/max(L,0.02),0.30*smoothstep(0.03,0.12,L));
	float moon=smoothstep(0.42,0.58,qd.w+nz*0.6)*max(dot(n,vec3(0.338,0.813,0.473)),0.0);
	float up_=0.5+0.5*n.y; vec3 lit=ambient_col*(0.34+0.80*ao*ao)*mix(vec3(1.06,0.92,0.98),vec3(0.94,1.04,1.06),up_)+moon_col*moon*0.95+ne*1.15; lit*=mix(0.80,1.05,smoothstep(0.0,5.0,wp.y)); float lm_=max(lit.r,max(lit.g,lit.b)); lit*=min(1.0,(0.62+0.50*(1.0-exp(-max(lm_-0.62,0.0)*1.4)))/max(lm_,0.01)); EMISSION=base*lit*(1.0-em)+base*em*emis_gain+extra;
	float fr=pow(1.0-abs(dot(V,n)),4.0); EMISSION+=(ne*0.35+vec3(0.10,0.14,0.30))*fr*(0.10+gloss)*(1.0-em)*step(0.6,n.y);
	float f=clamp(1.0-exp(-dist*fog_col.a),0.0,0.86); vec3 fc=mix(fog_col.rgb,vec3(0.42,0.22,0.46),smoothstep(26.0,-2.0,wp.y)*0.35); EMISSION=mix(EMISSION,fc,f*(1.0-em*0.62));
	ALBEDO=vec3(0.0); ROUGHNESS=1.0;
}
