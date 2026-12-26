# Letreros, pantallas y anuncios originales estilo city pop
from PIL import Image,ImageDraw,ImageFont,ImageFilter
import json,random,math,numpy as np,os
HERE=os.path.dirname(__file__)
F='/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc';S='/usr/share/fonts/opentype/noto/NotoSerifCJK-Black.ttc'
fn=lambda p,s:ImageFont.truetype(p,s,index=0)
W=2048;A=Image.new('RGB',(W,W),(20,18,30));reg={};random.seed(3)
def put(im,name,x,y): A.paste(im,(x,y));reg[name]=[x/W+.0006,y/W+.0006,(x+im.width)/W-.0006,(y+im.height)/W-.0006]
def glow(im,xy,t,f,col,core=(255,250,240)):
    g=Image.new('RGB',im.size,(0,0,0));d=ImageDraw.Draw(g);d.text(xy,t,font=f,fill=col,anchor='mm',stroke_width=5,stroke_fill=col);g=g.filter(ImageFilter.GaussianBlur(7))
    im2=Image.fromarray(np.clip(np.asarray(im).astype(int)+np.asarray(g),0,255).astype(np.uint8));ImageDraw.Draw(im2).text(xy,t,font=f,fill=core,anchor='mm',stroke_width=2,stroke_fill=col);return im2
V=[('夜市',(255,60,120),(38,10,40)),('音楽',(40,240,230),(8,30,50)),('ラーメン',(255,210,60),(150,24,24)),('酒場',(255,120,50),(40,14,20)),('喫茶店',(255,120,220),(40,10,60)),('レコード',(255,80,200),(24,12,60)),('麻雀',(255,240,120),(60,20,90)),('銭湯',(90,190,255),(14,24,80)),('焼き鳥',(255,250,230),(190,40,30)),('月光',(250,230,140),(40,20,90)),('電気',(150,130,255),(16,10,50)),('墨',(255,70,90),(245,235,215))]
for i,(t,c,b) in enumerate(V):
    im=Image.new('RGB',(160,560),b);ImageDraw.Draw(im).rectangle((6,6,153,553),outline=c,width=6);h=520/len(t);f=fn(F,int(min(128,h*.95)))
    for k,ch in enumerate(t): im=glow(im,(80,20+h*(k+.5)),{'ー':'｜'}.get(ch,ch),f,c,(255,252,240) if t!='墨' else (30,20,40))
    put(im,f'v{i}',i*168,0)
H=[('らーめん 龍の尾',(255,220,90),(170,30,28)),('カラオケ 夢',(255,90,210),(40,12,70)),('レコード 四五回転',(60,240,240),(14,26,76)),('深夜食堂街',(255,150,70),(50,18,46)),('コインランドリー',(150,230,255),(20,40,110)),('ゲーム 電脳城',(180,130,255),(16,14,60)),('古着 灰猫',(255,240,220),(60,50,76)),('花札 茶屋',(255,120,130),(50,24,60)),('たばこ',(255,255,255),(200,50,60)),('塗料 墨屋',(255,230,120),(24,24,44)),('ナイト24',(255,255,255),(40,90,200)),('ホテル 月',(255,120,200),(60,14,60))]
for i,(t,c,b) in enumerate(H):
    im=Image.new('RGB',(500,150),b);ImageDraw.Draw(im).rectangle((5,5,494,144),outline=c,width=5);im=glow(im,(250,72),t,fn(F,min(100,int(440/len(t.replace(' ','')+'.')*1.02))),c);put(im,f'h{i}',(i%4)*508,570+(i//4)*158)
P=[(240,90,80),(250,200,90),(70,190,190),(240,235,215),(90,90,160),(230,120,170)]
def shop(seed,base,ac):
    r=random.Random(seed);im=Image.new('RGB',(500,280),base);d=ImageDraw.Draw(im)
    for y in(70,130,190):
        d.rectangle((0,y,500,y+7),fill=tuple(int(c*.45) for c in base));x=6
        while x<490: w=r.randint(12,34);h=r.randint(26,50);d.rectangle((x,y-h,x+w,y),fill=r.choice(ac),outline=(30,18,34),width=2);x+=w+r.randint(2,10)
    d.rectangle((0,215,500,280),fill=tuple(int(c*.6) for c in base));
    if seed%2: # clientes en silueta
        for k in range(3): x=r.randint(40,440);d.ellipse((x-17,96,x+17,134),fill=(40,24,50));d.rounded_rectangle((x-30,132,x+30,280),18,fill=(40,24,50))
    for x in(0,166,333,494): d.rectangle((x,0,x+6,280),fill=(28,22,34))
    return im
for i,b in enumerate([(255,214,130),(150,215,245),(255,150,140),(225,180,255)]): put(shop(i,b,P),f's{i}',i*508,1050)
for i in range(8):
    r=random.Random(i+20);b=r.choice(P);im=Image.new('RGB',(200,280),b);d=ImageDraw.Draw(im);c2=r.choice([p for p in P if p!=b])
    if i%4==0: d.ellipse((30,50,170,190),fill=c2);d.ellipse((85,105,115,135),fill=b)
    elif i%4==1: [d.polygon([(100,120),(100+140*np.cos(a),120+140*np.sin(a)),(100+140*np.cos(a+.2),120+140*np.sin(a+.2))],fill=c2) for a in np.arange(0,6.28,.4)]
    elif i%4==2: d.rectangle((20,30,180,180),fill=c2);d.line((20,180,180,30),fill=(30,20,40),width=12)
    else: [d.rectangle((0,y,200,y+14),fill=c2) for y in range(20,200,30)]
    d.text((100,225),['祭','拳','音','走','夜','猫','風','墨'][i],font=fn(S,76),fill=(30,20,40),anchor='mm');put(im,f'p{i}',i*208,1340)
for i,b in enumerate([(220,50,50),(60,90,200),(240,235,240)]):
    im=Image.new('RGB',(220,400),b);d=ImageDraw.Draw(im);d.rectangle((14,20,206,230),fill=(235,245,255));r=random.Random(i)
    for y in(84,150,216):
        for x in range(22,196,25): d.rectangle((x,y-48,x+18,y),fill=r.choice(P),outline=(40,30,50),width=2)
        d.rectangle((14,y+2,206,y+10),fill=(255,90,90))
    d.rectangle((30,320,150,372),fill=(30,26,38));d.rectangle((166,260,196,330),fill=(40,36,50));put(im,f'm{i}',i*228,1630)
# persiana y senales
im=Image.new('RGB',(320,400),(120,118,140));d=ImageDraw.Draw(im); [d.rectangle((0,y,320,y+3),fill=(78,76,98)) or d.rectangle((0,y+4,320,y+6),fill=(150,148,170)) for y in range(0,400,16)];put(im,'shut',700,1630)
im=Image.new('RGB',(320,120),(20,40,120));d=ImageDraw.Draw(im);d.rectangle((5,5,314,114),outline=(255,255,255),width=5);d.text((160,60),'紅通り',font=fn(F,62),fill=(255,255,255),anchor='mm');put(im,'st0',1030,1630)
im=Image.new('RGB',(320,120),(230,60,140));d=ImageDraw.Draw(im);d.polygon([(20,60),(80,20),(80,46),(150,46),(150,74),(80,74),(80,100)],fill=(255,255,255));d.text((230,60),'一方',font=fn(F,60),fill=(255,255,255),anchor='mm');put(im,'st1',1030,1760)
A.save(HERE+'/../tex/signs.png');json.dump(reg,open(HERE+'/reg.json','w'))
# ---- pantallas grandes (city pop): 4 de 512x512 + 4
B=Image.new('RGB',(2048,1024))
def grad(w,h,cs): y=np.linspace(0,1,h);a=np.stack([np.interp(y,[c[0] for c in cs],[c[1][k] for c in cs]) for k in range(3)],1);return Image.fromarray(np.repeat(a[:,None],w,1).astype(np.uint8))
def scr(k):
    im=grad(512,512,[(0,(40,14,90)),(.55,(230,60,140)),(.8,(255,170,90)),(1,(255,220,140))] if k in(0,3,5) else [(0,(8,10,50)),(.6,(60,30,140)),(1,(200,50,150))]);d=ImageDraw.Draw(im)
    if k==0: # sol, palmeras y carretera
        d.ellipse((146,150,366,370),fill=(255,232,150)); [d.rectangle((140,y,372,y+4+i*2),fill=(236,80,140)) for i,y in enumerate(range(262,372,20))]
        d.rectangle((0,372,512,512),fill=(38,14,74));[d.line((256,372,x,512),fill=(255,90,190),width=3) for x in range(-400,1000,100)];[d.line((0,y,512,y),fill=(255,90,190),width=3) for y in(384,404,436,480)]
        for x,h in((70,250),(440,280)):
            d.line((x,400,x+10,h-60),fill=(30,8,50),width=9)
            for a in np.arange(-3.4,.5,.5): d.line((x+10,h-60,x+10+80*math.cos(a),h-60+50*math.sin(a)+24),fill=(30,8,50),width=9)
        d.text((256,80),'真夜中',font=fn(F,92),fill=(255,250,235),anchor='mm',stroke_width=6,stroke_fill=(120,20,120))
    if k==1: # cassette
        d.rounded_rectangle((60,130,452,390),22,fill=(255,90,160),outline=(255,240,230),width=8);d.rectangle((96,160,416,290),fill=(255,240,220));d.rounded_rectangle((140,205,372,270),30,fill=(50,20,90))
        for x in(180,332): d.ellipse((x-26,212,x+26,264),fill=(255,240,230));d.ellipse((x-10,228,x+10,248),fill=(50,20,90))
        d.text((256,182),'夜 ミックス',font=fn(F,34),fill=(120,30,130),anchor='mm');d.polygon([(130,390),(160,320),(352,320),(382,390)],fill=(200,50,130));d.text((256,60),'45 RPM',font=fn(F,64),fill=(120,240,255),anchor='mm');d.text((256,455),'深夜ラジオ',font=fn(F,58),fill=(255,230,120),anchor='mm')
    if k==2: # ojo anime original
        d.polygon([(40,250),(150,140),(380,130),(480,210),(400,330),(170,350)],fill=(255,240,245));d.ellipse((190,130,340,345),fill=(150,60,220));d.ellipse((205,190,325,345),fill=(255,110,190));d.ellipse((238,190,292,280),fill=(20,8,40));d.ellipse((275,165,315,210),fill=(255,255,255));d.ellipse((215,290,235,312),fill=(255,255,255))
        d.polygon([(20,262),(140,120),(390,105),(505,190),(385,142),(155,158)],fill=(14,6,34));d.polygon([(90,60),(420,30),(480,70),(410,58),(100,84)],fill=(14,6,34));d.text((256,440),'目を覚ませ',font=fn(F,72),fill=(120,240,255),anchor='mm',stroke_width=4,stroke_fill=(30,10,80))
    if k==3: # auto deportivo de noche
        d.ellipse((330,60,430,160),fill=(255,240,200));[d.rectangle((x,300-h,x+34,330),fill=(50,16,90)) for x,h in zip(range(0,512,36),(80,140,60,190,110,70,160,90,200,120,60,150,90,130,70))]
        d.rectangle((0,330,512,512),fill=(30,10,60));d.polygon([(60,410),(90,370),(170,362),(215,322),(340,322),(392,366),(462,380),(470,420),(60,425)],fill=(240,50,90));d.polygon([(190,362),(224,332),(275,332),(275,364)],fill=(120,220,255));d.polygon([(285,332),(334,332),(372,364),(285,364)],fill=(120,220,255))
        for x in(140,385): d.ellipse((x-34,386,x+34,454),fill=(16,8,26));d.ellipse((x-15,405,x+15,435),fill=(210,210,230))
        d.text((256,470),'東名ドライブ',font=fn(F,50),fill=(255,240,220),anchor='mm')
    if k==4: # refresco
        d.rounded_rectangle((180,90,332,420),26,fill=(120,240,255));d.rectangle((180,190,332,320),fill=(255,70,150));d.ellipse((180,76,332,112),fill=(230,235,250));d.text((256,255),'泡',font=fn(F,96),fill=(255,255,255),anchor='mm');[d.ellipse((x-r,y-r,x+r,y+r),outline=(255,255,255),width=4) for x,y,r in((90,140,26),(420,200,34),(80,330,18),(440,380,22),(120,430,30))];d.text((256,466),'シュワッと',font=fn(F,52),fill=(255,230,120),anchor='mm')
    if k==5: d.text((256,190),'月夜',font=fn(S,200),fill=(255,250,235),anchor='mm');d.text((256,350),'映画館 今夜',font=fn(F,64),fill=(50,14,80),anchor='mm')
    if k==6: 
        d.ellipse((96,96,416,416),fill=(20,10,40));[d.ellipse((96+q,96+q,416-q,416-q),outline=(70,40,110),width=2) for q in range(14,100,12)];d.ellipse((196,196,316,316),fill=(255,90,70));d.ellipse((246,246,266,266),fill=(20,10,40));d.text((256,462),'中古レコード',font=fn(F,54),fill=(255,230,120),anchor='mm')
    if k==7: 
        for i in range(16): h=60+int(180*abs(math.sin(i*1.3)));d.rectangle((24+i*29,380-h,46+i*29,380),fill=(255,int(80+i*10),190));
        d.text((256,90),'音量注意',font=fn(F,86),fill=(255,255,255),anchor='mm')
    a=np.asarray(im).astype(np.float32);a[::4]*=.82;return Image.fromarray(a.astype(np.uint8))
for k in range(8): B.paste(scr(k),((k%4)*512,(k//4)*512))
B.save(HERE+'/../tex/screens.png')
