import cairocffi as cairo,numpy as np,cv2,math,os
T=os.path.join(os.path.dirname(__file__),'../tex/');hx=lambda h:[int(h[i:i+2],16)/255 for i in(0,2,4)];W,H=4096,2048;s=cairo.ImageSurface(cairo.FORMAT_RGB24,W,H);c=cairo.Context(s);r=np.random.default_rng(11)
g=cairo.LinearGradient(0,0,0,1024)
for o,k in[(0,'05041a'),(.40,'0e0a34'),(.66,'2a1768'),(.82,'6a2590'),(.93,'c03a92'),(1,'f0708a')]: g.add_color_stop_rgb(o,*hx(k))
c.set_source(g);c.paint()
for i in range(1100):
    x,y=r.random()*W,r.random()**1.25*860;c.arc(x,y,.7+1.5*r.random()**2,0,7);c.set_source_rgba(.85,.85,1,.25+.65*r.random()*(1-y/1000));c.fill()
for i in range(46):
    x,y,q=r.random()*W,60+r.random()*640,4+9*r.random();k=hx(['ff4a6a','6a8aff','b05aff','ffd0ff','60d0ff'][r.integers(5)]);gg=cairo.RadialGradient(x,y,0,x,y,q*2.6);gg.add_color_stop_rgba(0,1,1,1,.95);gg.add_color_stop_rgba(.22,*k,.7);gg.add_color_stop_rgba(1,*k,0);c.set_source(gg);c.arc(x,y,q*2.6,0,7);c.fill()
def comet(x,y,L,a,w):
    c.save();c.translate(x,y);c.rotate(a);g=cairo.LinearGradient(0,0,L,0);g.add_color_stop_rgba(0,1,.95,1,.95);g.add_color_stop_rgba(.12,.85,.5,1,.8);g.add_color_stop_rgba(1,.5,.2,.9,0);c.set_source(g);c.move_to(0,0);c.curve_to(L*.2,-w,L*.6,-w*1.3,L,-w*.5);c.line_to(L,w*.8);c.curve_to(L*.6,w*.5,L*.2,w*.6,0,0);c.fill()
    for k in range(6): c.set_source_rgba(1,.75,1,.35);c.set_line_width(1.4);c.move_to(6,0);c.line_to(L*(.5+.4*r.random()),(k-2.5)*w*.32);c.stroke()
    c.restore()
comet(2250,470,760,-.42,24);comet(2080,360,560,-.40,15);comet(400,420,600,-.36,16)
c.arc(3260,330,74,0,7);c.set_source_rgb(*hx('ffe6d8'));c.fill();c.arc(3283,318,62,0,7);c.set_source_rgb(*hx('fff6ec'));c.fill()
a=np.ndarray((H,W,4),np.uint8,s.get_data())[...,:3].copy().astype(np.float32)
# nubes pintadas: ruido fractal estirado, cortado en tonos planos con luz desde abajo-derecha (la ciudad)
def fbm(seed):
    q=np.random.default_rng(seed);o=np.zeros((1024,W),np.float32)
    for f,am in((4,1),(8,.62),(16,.40),(32,.26),(64,.17),(128,.10)):
        g=q.random((max(3,int(f*1.1)),f*2)).astype(np.float32);g=np.concatenate([g,g[:,:3]],1);o+=am*cv2.resize(g,(int(W*(f*2+3)/(f*2)),1024),interpolation=cv2.INTER_CUBIC)[:, :W]
    o-=o.min();return o/o.max()
yy=np.linspace(0,1,1024,dtype=np.float32)[:,None];n=fbm(4);n2=fbm(9);n=n*.75+n2*.25
sh=np.roll(np.roll(n,14,0),-18,1)
cov=.60-.13*np.exp(-((yy-.62)/.20)**2)-.05*np.exp(-((yy-.92)/.08)**2)+.10*(yy<.25)
m=np.clip((n-cov)*60,0,1);lit=np.clip((n-sh+.004)*140,0,1);deep=np.clip((n-cov-.075)*50,0,1);w=np.clip((yy-.50)/.42,0,1)
bgr=lambda h:np.array(hx(h)[::-1],np.float32)*255
c0=bgr('251a63')*(1-w[...,None])+bgr('5c2688')*w[...,None];c1=bgr('3f2f96')*(1-w[...,None])+bgr('a83e9e')*w[...,None];c2=bgr('6a55c8')*(1-w[...,None])+bgr('f07ab0')*w[...,None]
col=c1*(1-deep[...,None])+c0*deep[...,None];col=col*(1-lit[...,None]*.85)+c2*lit[...,None]*.85
a[:1024]=a[:1024]*(1-m[...,None]*.94)+col*m[...,None]*.94;a+=r.normal(size=(H,W,1)).astype(np.float32)*3.2;a[1024:]=a[1023:1024];cv2.imwrite(T+'sky.jpg',cv2.resize(a.clip(0,255).astype(np.uint8)[:1200],(4096,1200)),[cv2.IMWRITE_JPEG_QUALITY,90])
