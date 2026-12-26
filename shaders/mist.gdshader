shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col:source_color=vec4(1.0); uniform sampler2D noise_tex:repeat_enable; uniform float tm=0.0; uniform float mode=0.0;
void fragment(){ float n=texture(noise_tex,UV*vec2(0.6,0.5)+vec2(tm*0.7,-tm*1.9)).b; float a;
	if(mode<0.5){ float e=abs(UV.x-0.5)*2.0; a=smoothstep(1.0,0.2,e)*mix(0.75,0.25,UV.y)*smoothstep(0.25,0.75,n); }
	else { float r=length(UV-0.5)*2.0; a=smoothstep(1.0,0.0,r)*smoothstep(0.30,0.7,n+0.15*(1.0-r)); }
	ALBEDO=pow(col.rgb,vec3(1.6)); ALPHA=a*col.a; }
