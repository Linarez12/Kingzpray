import sys,os,runpy,math,cairocffi as cairo,numpy as np,cv2
H=os.path.dirname(os.path.abspath(__file__));src=open(H+'/piece_letters.py').read();exec(src)
W_,H_=1500,760;s=cairo.ImageSurface(cairo.FORMAT_ARGB32,W_,H_);c=cairo.Context(s);x0,y0,x1,y1=ext.union(allp).bounds;k=min((W_-70)/(x1-x0),(H_-70)/(y1-y0));c.translate(35-x0*k,35-y0*k);c.scale(k,k);hx=lambda h:[int(h[i:i+2],16)/255 for i in(0,2,4)]
def path(g):
    for q in geoms(g):
        for r in [q.exterior]+list(q.interiors):
            for i,(x,y) in enumerate(r.coords): (c.move_to if i==0 else c.line_to)(x,y)
            c.close_path()
c.set_line_join(1);path(ext.union(allp).buffer(20));c.set_source_rgb(*hx('ff5fae'));c.fill();path(ext.union(allp).buffer(9));c.set_source_rgb(*hx('120c1c'));c.fill();path(ext);c.set_source_rgb(*hx('3a1f8a'));c.fill()
a,b=allp.bounds[1],allp.bounds[3];g=cairo.LinearGradient(0,a,0,b)
for o,h in((0,'fff3c8'),(.30,'ffd23a'),(.52,'ff7a2e'),(.75,'f0326e'),(1,'a01e9a')): g.add_color_stop_rgb(o,*hx(h))
for p,q in zip(LT,vis): path(q);c.set_source(g);c.fill_preserve();c.set_source_rgb(*hx('120c1c'));c.set_line_width(13);c.stroke()
c.set_source_rgb(1,1,1);c.set_line_width(7);c.set_line_cap(1)
for p,q in zip(LT,vis):
    hl=LineString(max(geoms(p.buffer(-21)),key=lambda z:z.area).exterior.coords);m=af.translate(p.buffer(-24),9,11)
    for g_ in geoms(hl.difference(m).intersection(q.buffer(-10))):
        if g_.geom_type=='LineString' and g_.length>40:
            for i,(x,y) in enumerate(g_.coords): (c.move_to if i==0 else c.line_to)(x,y)
            c.stroke()
a=np.ndarray((H_,W_,4),np.uint8,s.get_data()).copy();al=a[...,3:4]/255.;a[...,:3]=np.where(al>0,a[...,:3]/np.maximum(al,1e-3),0).clip(0,255);cv2.imwrite(H+'/../tex/logo.png',a)
# icono: solo la S
vis_,LT_,ext_,all_=vis,LT,ext,allp
S1=af.translate(LT[0],0,0);LT=[S1];vis=[S1];allp=S1;ext=unary_union([af.translate(S1,-d*.9,d*.75) for d in range(0,62,3)])
N=512;s=cairo.ImageSurface(cairo.FORMAT_RGB24,N,N);c=cairo.Context(s);g=cairo.LinearGradient(0,0,0,N);g.add_color_stop_rgb(0,*hx('140a3c'));g.add_color_stop_rgb(.6,*hx('5a2590'));g.add_color_stop_rgb(1,*hx('f0428e'));c.set_source(g);c.paint()
x0,y0,x1,y1=ext.bounds;k=min(N*.80/(x1-x0),N*.80/(y1-y0));c.translate(N/2-(x0+x1)/2*k,N/2-(y0+y1)/2*k);c.scale(k,k);c.set_line_join(1)
path(ext.buffer(24));c.set_source_rgb(*hx('ff5fae'));c.fill();path(ext.buffer(12));c.set_source_rgb(*hx('120c1c'));c.fill();path(ext);c.set_source_rgb(*hx('3a1f8a'));c.fill();a,b=S1.bounds[1],S1.bounds[3];g=cairo.LinearGradient(0,a,0,b)
for o,h in((0,'fff3c8'),(.30,'ffd23a'),(.52,'ff7a2e'),(.75,'f0326e'),(1,'a01e9a')): g.add_color_stop_rgb(o,*hx(h))
path(S1);c.set_source(g);c.fill_preserve();c.set_source_rgb(*hx('120c1c'));c.set_line_width(16);c.stroke();s.write_to_png(H+'/../icon.png')
