shader_type canvas_item;
uniform sampler2D src : filter_linear; uniform vec2 px=vec2(0.002); uniform float thr=0.62; uniform float first=1.0;
vec3 s(vec2 u){ vec3 c=textureLod(src,clamp(u,vec2(0.001),vec2(0.999)),0.0).rgb; if(first>0.5){ float m=max(c.r,max(c.g,c.b)); c*=smoothstep(thr,thr+0.38,m)*0.85; } return c; }
void fragment(){ vec2 u=UV; vec3 c=s(u)*0.16; for(int i=0;i<8;i++){ float a=float(i)*0.785398; vec2 d=vec2(cos(a),sin(a)); c+=s(u+d*px*1.7)*0.065+s(u+d*px*3.9)*0.040; } COLOR=vec4(c,1.0); }
