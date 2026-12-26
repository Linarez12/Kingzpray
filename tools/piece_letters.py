# Pieza "SUMI": todo son trazos (color, ancho de boquilla, puntos). El juego los pinta con el mismo motor de aerosol.
import json,math,numpy as np
from shapely.geometry import Polygon,LineString,Point,MultiPolygon
from shapely.ops import unary_union
from shapely import affinity as af
rng=np.random.default_rng(8)
L={'S':[(240,-5),(60,5),(0,70),(0,180),(50,228),(150,235),(150,288),(-30,280),(-70,400),(170,398),(240,330),(240,190),(182,148),(88,142),(88,98),(265,104)],
'U':[(-25,0),(98,-14),(98,268),(150,268),(150,5),(270,-22),(250,330),(195,395),(55,402),(0,335)],
'M':[(-6,400),(0,0),(100,-18),(152,125),(207,-18),(306,0),(318,400),(218,400),(212,195),(168,305),(134,305),(92,195),(95,400)],
'I':[(-10,400),(4,140),(-62,150),(52,-70),(172,120),(104,128),(118,290),(178,300),(120,430)]}
def mk(k,x,y,s,rot,sh): 
    p=Polygon(L[k]).buffer(0); p=af.skew(p,xs=sh,origin=(120,200)); p=af.rotate(p,rot,origin=(120,200)); p=af.scale(p,s,s,origin=(0,0)); p=af.translate(p,x,y); return p.buffer(-7).buffer(15).buffer(-8)
S=mk('S',395,300,1.42,-4,-5);U=mk('U',775,335,1.36,3,-4);M=mk('M',1150,300,1.40,-3,-4);I=mk('I',1640,320,1.36,5,-6)
LT=[S,U,M,I]
vis=[]  # letras con superposicion: cada letra tapa a la siguiente
cov=Polygon()
for p in LT: vis.append(p.difference(cov.buffer(9))); cov=cov.union(p)
allp=unary_union(LT)
ext=unary_union([af.translate(allp,-d*.9,d*.75) for d in range(0,62,3)])
def geoms(g): return [q for q in (g.geoms if hasattr(g,'geoms') else [g]) if not q.is_empty]
