import cairocffi as cairo, math, os
T=os.path.join(os.path.dirname(__file__),'../tex/')
W,H=880,1120; S=cairo.ImageSurface(cairo.FORMAT_ARGB32,W*2,H*2); INK=(.075,.05,.09)
hx=lambda h:[int(h[i:i+2],16)/255 for i in(0,2,4)]
def face(col,row,ex):
    c=cairo.Context(S); c.translate(col*W,row*H); c.rectangle(0,0,W,H); c.clip(); c.scale(4000,4000); c.translate(.11,0); Y=lambda y:1.78-y
    c.set_line_cap(1); c.set_line_join(1); ink=lambda a=1:c.set_source_rgba(*INK,a)
    M=lambda x,y:c.move_to(x,Y(y)); L=lambda x,y:c.line_to(x,Y(y)); Q=lambda a,b,d,e,f,g:c.curve_to(a,Y(b),d,Y(e),f,Y(g))
    # sombra bajo flequillo y pomulo
    c.set_source_rgba(.80,.52,.52,.55); M(-.075,1.70);L(.075,1.70);L(.066,1.650);L(.040,1.662);L(.022,1.648);L(.004,1.664);L(-.018,1.645);L(-.036,1.661);L(-.062,1.646);c.close_path();c.fill()
    for s in(-1,1):
        c.save(); c.scale(s,1); ey=1.6155
        if ex!='blink':
            op=dict(neutral=0,grin=-.0010,effort=.0022)[ex]
            M(.0135,ey-.0035);Q(.020,ey+.0115+op,.040,ey+.0165+op,.0590,ey+.0100+op);Q(.0580,ey-.0045,.050,ey-.0125,.036,ey-.0120);Q(.026,ey-.0118,.018,ey-.0085,.0135,ey-.0035)
            c.set_source_rgb(.985,.97,.95);c.fill_preserve();c.save();c.clip()
            ix=.0365; c.save();c.translate(ix,Y(ey+.0005));c.scale(.0098,.0128);c.arc(0,0,1,0,7);c.restore();c.set_source_rgb(*hx('c8662a'));c.fill()
            c.save();c.translate(ix,Y(ey+.0045));c.scale(.0098,.0100);c.arc(0,0,1,0,7);c.restore();c.set_source_rgb(*hx('6a2418'));c.fill()
            c.save();c.translate(ix,Y(ey+.0005));c.scale(.0043,.0062);c.arc(0,0,1,0,7);c.restore();ink();c.fill()
            c.set_line_width(.0013);c.save();c.translate(ix,Y(ey+.0005));c.scale(.0098,.0128);c.arc(0,0,1,0,7);c.restore();c.stroke()
            c.set_source_rgb(1,1,1);c.arc(ix+.0040*s,Y(ey+.0058),.0027,0,7);c.fill();c.arc(ix-.0045*s,Y(ey-.0062),.0013,0,7);c.fill()
            c.set_source_rgba(.45,.30,.50,.45);M(.01,ey+.022);L(.065,ey+.022);L(.065,ey+.0085+op);L(.040,ey+.0110+op);L(.012,ey+.002);c.close_path();c.fill();c.restore()
            ink(); M(.0112,ey-.0065);Q(.018,ey+.0135+op,.042,ey+.0205+op,.0680,ey+.0150+op);L(.0620,ey+.0100+op);L(.0655,ey+.0065+op);Q(.043,ey+.0135+op,.022,ey+.0085+op,.0112,ey-.0065);c.fill()
            c.set_line_width(.0012);M(.028,ey-.0128);Q(.036,ey-.0142,.047,ey-.0130,.0545,ey-.0070);c.stroke(); c.set_line_width(.0010);M(.0215,ey+.0195+op);Q(.034,ey+.0250+op,.048,ey+.0255+op,.0595,ey+.0215+op);c.stroke()
        else: ink();c.set_line_width(.0026);M(.0125,ey-.0030);Q(.026,ey-.0105,.044,ey-.0105,.0630,ey+.0010);c.stroke();c.set_line_width(.001);M(.022,ey+.010);Q(.034,ey+.0145,.048,ey+.0145,.058,ey+.011);c.stroke()
        # cejas afiladas
        b=dict(neutral=0,blink=.001,grin=.0015,effort=-.0045)[ex]; ink(); M(.0085,1.6385+b);L(.0125,1.6455+b);Q(.030,1.6570+b*.4,.048,1.6640,.0740,1.6590);Q(.050,1.6605,.030,1.6520+b*.4,.0085,1.6385+b);c.fill()
        c.restore()
    ink(); c.set_line_width(.0010); M(.0015,1.6420);L(.0045,1.6330);c.stroke()
    # nariz: linea lateral + sombra
    c.set_source_rgba(.86,.56,.52,.8);M(-.0010,1.6060);L(-.0125,1.5795);L(-.001,1.5770);c.close_path();c.fill(); ink();c.set_line_width(.0013);M(-.0085,1.5800);Q(-.006,1.5765,-.001,1.5765,.0035,1.5785);c.stroke()
    ink()
    if ex=='grin': 
        M(-.0215,1.5590);Q(-.008,1.5545,.012,1.5545,.0275,1.5650);Q(.016,1.5435,-.010,1.5425,-.0215,1.5590);c.set_source_rgb(.99,.98,.96);c.fill_preserve();ink();c.set_line_width(.0016);c.stroke();c.set_line_width(.0010);M(.027,1.5665);L(.0315,1.5625);c.stroke()
    elif ex=='effort':
        M(-.0190,1.5605);L(.0190,1.5605);Q(.017,1.5430,.010,1.5400,0,1.5400);Q(-.010,1.5400,-.017,1.5430,-.0190,1.5605);c.set_source_rgb(.42,.12,.16);c.fill_preserve();ink();c.set_line_width(.0017);c.stroke();c.set_source_rgb(.99,.98,.96);M(-.0165,1.5597);L(.0165,1.5597);L(.0155,1.5560);L(-.0155,1.5560);c.close_path();c.fill()
    else: c.set_line_width(.0017);M(-.0175,1.5535);Q(-.006,1.5515,.010,1.5520,.0225,1.5575);c.stroke()
    ink();c.set_line_width(.0009);M(-.004,1.5455);L(.006,1.5452);c.stroke()
    # curita en la mejilla
    c.save();c.translate(-.055,Y(1.588));c.rotate(-.40);c.rectangle(-.0135,-.0046,.027,.0092);c.set_source_rgb(*hx('f3dcae'));c.fill_preserve();ink();c.set_line_width(.0011);c.stroke();c.rectangle(-.0043,-.0046,.0086,.0092);c.stroke();c.restore()
face(0,0,'neutral');face(1,0,'blink');face(0,1,'grin');face(1,1,'effort')
import numpy as np,cv2
a=np.ndarray((H*2,W*2,4),np.uint8,S.get_data()).copy();al=a[...,3:4].astype(np.float32)/255;a[...,:3]=np.where(al>0,a[...,:3]/np.maximum(al,1e-3),40).clip(0,255);cv2.imwrite(T+'face.png',a)
