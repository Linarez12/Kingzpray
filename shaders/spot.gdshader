shader_type spatial;
// Panel pintable: pared + pintura del lienzo + guia proyectada
render_mode unshaded, cull_back;
uniform sampler2D base : repeat_enable, filter_linear_mipmap; uniform sampler2D paint : filter_linear_mipmap; uniform sampler2D guide : filter_linear; uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size=vec2(6.0,2.8); uniform vec2 gsize=vec2(2.4,1.8); uniform vec2 gpos=vec2(0.0); uniform float gon=0.0; uniform vec2 btile=vec2(0.31,0.36); uniform vec3 btint=vec3(1.12,1.08,1.16); uniform float hint=0.0; uniform float tm=0.0; uniform float has=0.0; uniform sampler2D rtex : filter_linear_mipmap; uniform float rk=0.0; uniform float over=0.0; uniform vec2 rpos=vec2(0.5);
uniform int nl=0; uniform vec4 lp[16]; uniform vec4 lc[16]; uniform vec3 ambient_col=vec3(0.66,0.70,0.92);
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec2 m=UV*size; vec3 b=texture(base,m*btile).rgb*btint; vec4 p=has>0.5?texture(paint,UV):vec4(0.0);
	float g=texture(noise_tex,m*0.9).b; float rh=min(size.y*0.98,size.x*0.333); vec2 ru=(m-vec2(size.x*rpos.x,size.y*0.5))/vec2(rh*3.0,rh)+0.5; vec4 rv=(rk>0.0&&ru.x>0.0&&ru.x<1.0&&ru.y>0.0&&ru.y<1.0)?texture(rtex,ru):vec4(0.0); rv.a*=smoothstep(ru.x*0.8,ru.x*0.8+0.15,rk*1.1);
	vec3 col=b; if(over<0.5) col=mix(col,rv.rgb,rv.a); col=col*(1.0-p.a)+p.rgb*(0.94+0.12*g); if(over>0.5) col=mix(col,rv.rgb,rv.a); p.a=max(p.a,rv.a);
	vec3 c=pow(max(col,vec3(0.0)),vec3(1.9)); vec3 ne=vec3(0.0);
	for(int i=0;i<nl;i++){ vec3 d=lp[i].xyz-wp; float L=length(d); float k=clamp(1.0-L/lp[i].w,0.0,1.0); ne+=lc[i].rgb*lc[i].a*k*k*(0.3+0.7*max(dot(wn,d/L),0.0)); }
	vec3 o=c*(mix(ambient_col,vec3(0.86,0.86,0.94),p.a)+min(ne*0.8,vec3(0.9)));
	if(gon>0.0){ vec2 q=(m-gpos)/gsize+0.5; if(q.x>0.0&&q.x<1.0&&q.y>0.0&&q.y<1.0){ vec4 s=texture(guide,q); vec3 sc=s.rgb/max(s.a,0.01); float lum=dot(sc,vec3(0.33)); vec3 holo=mix(vec3(0.20,0.85,1.0),sc,smoothstep(0.15,0.45,lum)); float scan=0.80+0.20*step(0.5,fract(m.y*40.0+tm)); o=mix(o,holo*scan,s.a*gon*(1.0-p.a*0.55)); } }
	if(hint>0.0){ vec2 e=min(m,size-m); float L=0.34; float bd=max(step(e.x,0.035)*step(e.y,L),step(e.y,0.035)*step(e.x,L)); o+=vec3(1.0,0.28,0.62)*bd*hint*(0.6+0.4*sin(tm*4.0)); }
	ALBEDO=o; }
