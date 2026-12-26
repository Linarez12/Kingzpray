shader_type canvas_item;
uniform sampler2D map : filter_linear; uniform vec2 c=vec2(0.5); uniform float rot=0.0; uniform float zoom=0.30; uniform vec3 ring=vec3(1.0,0.3,0.6);
void fragment(){ vec2 q=UV*2.0-1.0; float r=length(q); float e=fwidth(r); float s=sin(rot),k=cos(rot); vec2 p=mat2(vec2(k,s),vec2(-s,k))*q*0.5*zoom+c; vec3 m=texture(map,p).rgb; if(p.x<0.0||p.y<0.0||p.x>1.0||p.y>1.0) m=vec3(0.05,0.07,0.15);
	m*=1.0-0.35*smoothstep(0.55,1.0,r); m=mix(m,vec3(1.0),smoothstep(0.90-e,0.90,r)*0.85); float a=1.0-smoothstep(0.955-e,0.955,r); COLOR=vec4(m,a*0.92); }
