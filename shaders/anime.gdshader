shader_type spatial;
// Personajes: sombreado de anime moderno. Dos tonos con borde suave, sombra de color, luz de neon en el filo y brillo de pelo.
render_mode cull_disabled, specular_disabled, unshaded;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 ldir=vec3(0.35,0.75,0.55); uniform vec3 lit=vec3(1.0); uniform vec3 shade=vec3(0.50,0.44,0.74); uniform vec3 rimd=vec3(-0.6,0.3,-0.6); uniform vec3 rimc=vec3(0.9,0.3,0.7); uniform vec3 tint=vec3(1.0); uniform vec4 bandana=vec4(0.0); uniform float dim=1.0;
varying vec3 wn; varying vec3 wp; varying vec3 mn;
void vertex(){ wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; mn=NORMAL; }
void fragment(){
	vec4 t=texture(tex,UV); float reg=floor(COLOR.r*8.5+0.5); if(t.a<0.42) discard;
	vec3 n=normalize(wn); if(!FRONT_FACING&&reg>0.5&&reg<5.0) n=-n; vec3 V=normalize(CAMERA_POSITION_WORLD-wp); vec3 c=t.rgb; vec3 L=normalize(ldir);
	bool eye=reg>4.5&&reg<6.5; bool face=COLOR.b>0.5;
	if(face&&bandana.a>0.5){ vec2 f=UV*2.0; float top=0.295+abs(f.x-0.5)*0.10; if(f.y>top&&f.y<0.60&&abs(f.x-0.5)<0.43){ float fo=0.5+0.5*sin((f.y-top)*70.0+sin(f.x*21.0)*2.0); c=bandana.rgb*(0.80+0.20*fo); if(f.y<top+0.014) c*=0.62; } }
	if(face||eye) L=normalize(vec3(L.x,0.12,L.z)); float h=dot(n,L)*0.5+0.5; float s=smoothstep(0.47,0.545,h); if(eye) s=0.75; if(face) s=max(s,0.18);
	vec3 b=pow(c,vec3(2.0)); vec3 skin=mix(vec3(1.0),vec3(1.10,0.92,0.90),reg<0.5?1.0:0.0);
	vec3 col=b*mix(shade*skin,lit,s); col+=b*vec3(0.20,0.05,0.04)*(reg<0.5?1.0:0.0)*smoothstep(0.42,0.50,h)*smoothstep(0.60,0.52,h);
	float nv=max(dot(n,V),0.0); float r=smoothstep(0.62,0.78,1.0-nv)*smoothstep(-0.05,0.45,dot(n,normalize(rimd))); if(!eye) col+=(b*0.55+0.10)*rimc*r*(face?0.35:1.05);
	if(reg>0.5&&reg<1.5){ float hh=dot(n,normalize(V+vec3(0.0,0.75,0.0))); col+=b*lit*smoothstep(0.93,0.97,hh)*0.9+rimc*0.05*smoothstep(0.90,0.98,hh); }
	ALBEDO=col*tint*dim;
}
