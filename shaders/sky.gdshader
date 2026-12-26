shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D t : filter_linear, repeat_enable; uniform float tm=0.0;
varying vec3 d;
void vertex(){ d=VERTEX; }
void fragment(){ vec3 n=normalize(d); vec2 uv=vec2(atan(n.x,n.z)/6.2831853+0.5,min(acos(clamp(n.y,-1.0,1.0))/3.14159265*1.7067,0.995)); vec3 c=textureLod(t,uv,0.0).rgb;
	c*=1.0+0.35*step(0.86,c.r)*step(uv.y,0.6)*sin(tm*3.0+uv.x*900.0); ALBEDO=pow(c,vec3(2.0)); }
