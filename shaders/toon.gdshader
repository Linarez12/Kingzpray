shader_type spatial;
// SUMI: cel de anime noventero. Dos tonos duros, sombra violeta, tinta y neones calculados aqui (barato en cel).
render_mode cull_disabled, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D face_tex : filter_linear_mipmap;
uniform int kind = 0; // 0 mundo, 1 personaje, 2 objeto
uniform vec2 expr = vec2(0.0);
uniform vec3 key_dir = vec3(0.35,0.75,0.55);
uniform vec3 ambient_col = vec3(0.30,0.24,0.52);
uniform float key = 1.0;
uniform vec4 fog_col = vec4(0.115,0.050,0.225,0.0068);
uniform float emis_gain = 1.25;
uniform int nl = 0;
uniform vec4 lp[16];
uniform vec4 lc[16];
uniform vec3 tint = vec3(1.0);
uniform float self_lit = 0.0;
varying vec3 wp; varying vec3 wn; varying vec3 mn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); mn=NORMAL; }
void fragment(){
	vec3 n=normalize(wn); if(!FRONT_FACING&&kind==0) n=-n;
	vec3 V=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 col=COLOR.rgb*tint; float em=0.0; vec3 extra=vec3(0.0);
	if(kind==1){
		float by=1.78-UV.y*0.28; float s=UV2.x; float id=UV2.y;
		if(COLOR.a>0.5){ vec4 f=texture(face_tex,UV*0.5+expr); col=mix(col,f.rgb,f.a); }
		else if(id>3.9){ // pelo: mechas a la punta y brillo en zigzag
			col=mix(col,vec3(0.62,0.13,0.46),smoothstep(0.70,0.74,s)); col=mix(col,vec3(0.95,0.36,0.62),smoothstep(0.90,0.92,s));
			float a=atan(n.x,n.z)*7.0+s*3.0; float z=abs(fract(a)-0.5)*2.0; float h=dot(n,normalize(V+vec3(0.0,0.9,0.0)));
			if(h>0.900+z*0.075&&s<0.66) extra=vec3(0.16,0.34,0.62);
		}
		else if(id>2.9){ if(abs(s-0.004)<0.0085) col=vec3(0.94,0.92,0.88); }
		else if(id>1.9&&id<2.1){ if(s<-0.052&&by>0.095) col=vec3(0.87,0.20,0.20); if(s>0.012&&s<0.026&&by<0.13) col=vec3(0.74,0.76,0.82); if(s>0.150) col=vec3(0.90,0.91,0.95); }
		else if(id>0.5&&id<1.1){ // chamarra varsity
			float bx=abs(UV.x*0.22-0.11);
			if(by>1.425&&bx<0.098&&UV.y>-1.0&&(by>1.452||bx<0.080)) col=vec3(0.87,0.20,0.20);
			else if(bx>0.146+max(0.0,1.40-by)*0.34){ col=vec3(0.95,0.91,0.82); if(id>0.93){ if(s>0.448) col=vec3(0.16,0.27,0.60); if((s>0.456&&s<0.463)||(s>0.470&&s<0.477)) col=vec3(0.95,0.91,0.82); if(s>0.115&&s<0.150) col=vec3(0.87,0.20,0.20); } }
			else { if(by<0.998) col=vec3(0.13,0.20,0.47); if((by>0.972&&by<0.978)||(by>0.986&&by<0.992)) col=vec3(0.95,0.91,0.82); }
		}
	} else if(kind==0){
		em=COLOR.a; vec3 an=abs(n); vec2 uv=an.y>0.6?wp.xz:(an.x>an.z?wp.zy:wp.xy);
		float a=texture(noise_tex,uv*0.13).r, b=an.y>0.6?0.5:texture(noise_tex,uv*vec2(0.10,0.035)).g, g=texture(noise_tex,uv*0.6).b;
		float m=1.0+(smoothstep(0.35,0.62,a)-0.6)*0.20+(smoothstep(0.40,0.60,b)-0.5)*0.12+(g-0.5)*0.15;
		col*=mix(m,1.0,clamp(em,0.0,1.0));
	} else em=self_lit;
	vec3 neon=vec3(0.0);
	for(int i=0;i<nl;i++){
		vec3 d=lp[i].xyz-wp; float L=length(d); float k=clamp(1.0-L/lp[i].w,0.0,1.0); if(k<=0.0) continue;
		k=k*k*(0.22+0.78*max(dot(n,d/L),0.0)); k=floor(k*5.0+0.55)/5.0*0.65+k*0.35; neon+=lc[i].rgb*lc[i].a*k;
	}
	float hard=dot(n,key_dir);
	vec3 base=pow(col,vec3(2.0)); ALBEDO=base*key;
	vec3 amb=ambient_col;
	if(kind>=1){ amb*=1.55; amb*=mix(1.0,0.50,smoothstep(-0.28,-0.32,hard)); neon=min(neon*0.55,vec3(0.62));
		float rim=1.0-max(dot(n,V),0.0); extra+=vec3(0.85,0.25,0.75)*smoothstep(0.70,0.74,rim)*step(0.1,dot(n,normalize(vec3(-key_dir.x,0.35,-key_dir.z))))*0.40; }
	if(kind>=1){ vec3 li=amb+neon; float mx=max(li.r,max(li.g,li.b)); li*=min(1.0,0.86/max(mx,0.01)); amb=li; neon=vec3(0.0); }
	EMISSION=base*amb+base*neon+base*em*emis_gain+extra;
	float f=clamp(1.0-exp(-length(wp-CAMERA_POSITION_WORLD)*fog_col.a),0.0,0.88)*float(kind==0);
	EMISSION=mix(EMISSION,fog_col.rgb,f*(1.0-clamp(em,0.0,1.0)*0.6)); ALBEDO*=1.0-f;
	ROUGHNESS=1.0;
}
void light(){ float k=smoothstep(0.02,0.06,dot(NORMAL,LIGHT))*smoothstep(0.35,0.65,ATTENUATION); DIFFUSE_LIGHT+=k*LIGHT_COLOR/PI; }
