shader_type canvas_item;
// Ultimo paso: suaviza bordes, enfoca al ampliar, resplandor de neon, color y grano. Todo a la resolucion de la pantalla.
uniform sampler2D view : filter_linear; uniform sampler2D bloom : filter_linear; uniform sampler2D bloom2 : filter_linear; uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float film=1.0; uniform float tm=0.0; uniform float speed=0.0; uniform float sharp=0.55; uniform float glow=1.0; uniform vec2 vs=vec2(1280.0,720.0);
float lu(vec3 c){ return dot(c,vec3(0.299,0.587,0.114)); }
void fragment(){
	vec2 u=UV; vec2 p=1.0/vs; vec2 q=u-0.5; vec3 m=texture(view,u).rgb; vec3 a=texture(view,u+vec2(-0.75,-0.75)*p).rgb,b=texture(view,u+vec2(0.75,-0.75)*p).rgb,c=texture(view,u+vec2(-0.75,0.75)*p).rgb,d=texture(view,u+vec2(0.75,0.75)*p).rgb;
	float la=lu(a),lb=lu(b),lc=lu(c),ld=lu(d),lm=lu(m); float mn=min(lm,min(min(la,lb),min(lc,ld))),mx=max(lm,max(max(la,lb),max(lc,ld)));
	vec2 dir=vec2(-((la+lb)-(lc+ld)),((la+lc)-(lb+ld))); float rd=max((la+lb+lc+ld)*0.03125,0.0078); float ri=1.0/(min(abs(dir.x),abs(dir.y))+rd); dir=clamp(dir*ri,-8.0,8.0)*p;
	vec3 A=0.5*(texture(view,u+dir*(1.0/3.0-0.5)).rgb+texture(view,u+dir*(2.0/3.0-0.5)).rgb); vec3 B=A*0.5+0.25*(texture(view,u-dir*0.5).rgb+texture(view,u+dir*0.5).rgb); float lB=lu(B); vec3 aa=(lB<mn||lB>mx)?A:B;
	float con=mx-mn; vec3 col=mix(m,aa,smoothstep(0.03,0.10,con)); vec3 bl=(a+b+c+d)*0.25; col=clamp(col+(m-bl)*sharp*(1.0-smoothstep(0.10,0.45,con)),vec3(0.0),vec3(1.0));
	if(speed>0.02){ vec3 s=col; for(int i=1;i<5;i++) s+=texture(view,u-q*float(i)*0.012*speed).rgb; col=mix(col,s*0.2,smoothstep(0.16,0.55,length(q))); }
	vec3 g=texture(bloom,u).rgb*0.62+texture(bloom2,u).rgb*0.85; col=1.0-(1.0-col)*(1.0-clamp(g*glow,0.0,1.0));
	float l=lu(col); col=mix(vec3(l),col,1.10); col+=vec3(0.008,0.010,0.030)*(1.0-smoothstep(0.0,0.32,l)); col=mix(col,col*col*(3.0-2.0*col),0.30);
	float ft=floor(tm*12.0); float gr=texture(noise_tex,u*vec2(3.4,1.9)+vec2(fract(ft*0.37),fract(ft*0.61))).b-0.5; col*=1.0+gr*0.022*film; col*=1.0-dot(q,q)*0.24;
	COLOR=vec4(col,1.0);
}
