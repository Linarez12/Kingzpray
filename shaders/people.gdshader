shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 ambient_col=vec3(0.44,0.34,0.72); uniform vec3 key_dir=vec3(0.35,0.75,0.55); uniform int nl=0; uniform float nearr=1.1; uniform vec3 campos=vec3(0.0,99.0,0.0); uniform vec4 lp[16]; uniform vec4 lc[16];
varying flat vec4 cu; varying vec3 wp; varying vec3 wn; varying flat float cid;
void vertex(){ // INSTANCE_CUSTOM: fase, paso(0-1), color ropa, color pelo
	cu=INSTANCE_CUSTOM; float part=UV.x; cid=UV.y; float ph=cu.x*6.2831853; float s=sign(VERTEX.x); float amp=cu.y;
	if(part>0.5){ vec3 piv=part<1.5?vec3(0.09*s,0.90,0.0):vec3(0.18*s,1.34,0.0); float a=sin(ph+(s>0.0?0.0:3.14159))*(part<1.5?0.52:-0.42)*amp; float kn=part<1.5?max(0.0,sin(ph+(s>0.0?0.0:3.14159)+1.4))*0.85*amp*smoothstep(0.50,0.44,VERTEX.y):0.0;
		vec3 p=VERTEX-piv; if(kn>0.0){ vec3 k=p-vec3(0.0,-0.44,0.0); k.yz=mat2(vec2(cos(kn),sin(kn)),vec2(-sin(kn),cos(kn)))*k.yz; p=k+vec3(0.0,-0.44,0.0);} mat2 r=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a))); p.yz=r*p.yz; VERTEX=p+piv; NORMAL.yz=r*NORMAL.yz; }
	VERTEX.y+=abs(cos(ph))*0.025*amp; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); if(distance(MODEL_MATRIX[3].xz,campos.xz)<nearr&&abs(MODEL_MATRIX[3].y-campos.y)<3.0) VERTEX=vec3(0.0,-50.0,0.0); }
vec3 pal(float t){ return 0.42+0.36*cos(6.2831*(t*vec3(1.0,1.0,0.8)+vec3(0.0,0.33,0.60))); }
void fragment(){ vec3 n=normalize(wn); vec3 c=cid<0.5?pal(cu.z):cid<1.5?pal(cu.z*2.7+0.4)*0.45+0.05:cid<2.5?vec3(0.75,0.72,0.8):cid<3.5?vec3(0.96,0.80,0.70):cid<4.5?mix(vec3(0.14,0.12,0.2),pal(cu.w),step(0.72,cu.w)):pal(cu.z*1.9+0.2)*0.8;
	vec3 neon=vec3(0.0); for(int i=0;i<nl;i++){ vec3 d=lp[i].xyz-wp; float L=length(d); float k=clamp(1.0-L/lp[i].w,0.0,1.0); k=k*k*(0.25+0.75*max(dot(n,d/L),0.0)); neon+=lc[i].rgb*lc[i].a*(floor(k*4.0+0.5)/4.0); }
	vec3 b=pow(c,vec3(2.0)); ALBEDO=vec3(0.0); EMISSION=b*(ambient_col*mix(0.55,1.5,step(0.05,dot(n,key_dir)))+neon*0.7); ROUGHNESS=1.0; }
