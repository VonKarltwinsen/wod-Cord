"""Muebles y objetos. Cada función devuelve un lienzo; el ancla es la esquina inferior izquierda."""
import os,json,random
from PIL import Image
from lienzo import *
O={}
def obj(f): O[f.__name__]=f; return f
def sombra_suelo(l,x,y,w):
    for i in range(w):
        if l.g(x+i,y)[3]==0: l.p(x+i,y,(8,5,14,120))
@obj
def cama():
    l=L(32,58)
    # cabecero de forja con arcos ojivales
    l.r(1,2,2,20,'k1'); l.r(29,2,2,20,'k1'); l.vl(1,2,20,'k3'); l.vl(29,2,20,'k3'); l.r(1,0,2,2,'k3'); l.r(29,0,2,2,'k3')
    l.arco(3,2,13,14,'k2'); l.arco(16,2,13,14,'k2'); l.hl(3,8,26,'k1'); l.vl(9,4,10,'k2'); l.vl(22,4,10,'k2'); l.p(15,1,'k4'); l.p(16,1,'k4'); l.vl(15,2,3,'k3'); l.vl(16,2,3,'k2')
    l.caja(1,13,30,42,'r2')
    l.r(2,14,28,11,'h1'); l.hl(2,14,28,'h2'); l.caja(4,13,24,9,'h2','h3','h1'); l.ln(9,16,12,19,'h1'); l.ln(20,15,17,18,'h1'); l.p(15,18,'h0')
    l.r(2,24,28,23,'r2'); l.hl(2,24,28,'r4'); l.hl(2,25,28,'r3')
    for a,b,c,d in((4,28,9,40),(9,40,7,46),(14,27,12,35),(21,28,25,38),(25,38,22,46),(17,36,20,45)): l.ln(a,b,c,d,'r1'); l.ln(a+1,b,c+1,d,'r3')
    l.poli([(18,23),(30,23),(30,31),(24,29)],'h1'); l.ln(18,23,24,29,'h3'); l.ln(24,29,29,31,'h0')
    l.trama(2,42,28,4,'r1',3); l.r(2,47,28,7,'r1'); l.hl(2,47,28,'r2'); l.trama(2,50,28,4,'r0',2)
    l.r(1,55,2,3,'k1'); l.r(29,55,2,3,'k1'); sombra_suelo(l,3,55,26); return l
@obj
def mesilla():
    l=L(16,22); l.caja(1,6,14,15,'m2'); l.r(2,7,12,5,'m3'); l.hl(2,7,12,'m4'); l.hl(2,12,12,'n0'); l.r(3,14,10,4,'m1'); l.p(8,15,'s2'); l.hl(2,19,12,'m1'); return l
@obj
def lampara():
    l=L(12,18); l.poli([(3,0),(8,0),(11,7),(0,7)],'s2'); l.hl(0,7,12,'s1'); l.ln(3,0,0,7,'s3'); l.r(4,2,3,4,'s3'); l.vl(5,8,6,'k2'); l.vl(6,8,6,'k1'); l.r(3,14,6,2,'k2'); l.hl(3,14,6,'k3'); return l
@obj
def armario():
    l=L(32,52); l.caja(0,3,32,47,'m1'); l.r(1,0,30,4,'n0'); l.r(2,1,28,2,'m3'); l.hl(2,1,28,'m4'); l.r(1,4,30,3,'m2'); l.hl(1,7,30,'n0')
    for x in(2,17):
        l.r(x,9,13,36,'m2'); l.vl(x,9,36,'m3'); l.arco(x+2,12,9,14,'m0','m1'); l.r(x+2,28,9,13,'m1'); l.hl(x+2,28,9,'m0'); l.vl(x+2,28,13,'m0')
    l.vl(15,8,38,'n0'); l.vl(16,8,38,'n0'); l.r(13,26,2,4,'s1'); l.r(17,26,2,4,'s1'); l.p(13,26,'s3'); l.p(17,26,'s3')
    l.r(1,45,30,4,'m1'); l.hl(1,45,30,'m3'); l.r(1,50,3,2,'n0'); l.r(28,50,3,2,'n0'); sombra_suelo(l,4,50,24); return l
@obj
def escritorio():
    l=L(48,38); l.caja(0,12,48,24,'m2'); l.r(1,13,46,12,'m3'); l.hl(1,13,46,'m4'); l.veta(1,14,46,10,'m2',5); l.hl(1,25,46,'n0'); l.r(3,27,13,8,'m1'); l.hl(3,27,13,'m3'); l.p(9,30,'s2'); l.r(18,26,27,10,'n1'); l.r(44,26,3,10,'m1')
    l.caja(14,1,19,14,'k1','k3'); l.r(16,3,15,9,'a1'); l.r(13,15,21,6,'k2'); l.hl(13,15,21,'k4'); l.hl(13,20,21,'k0'); l.trama(15,16,17,3,'k0',2)
    for a,b,c in((3,14,0),(6,17,1)): l.caja(a,b,9,8,'h2','h3',None,'h0'); l.hl(a+2,b+3,5,'h0'); l.hl(a+2,b+5,4,'h0')
    l.r(37,10,7,8,'h1'); l.hl(38,9,5,'h2'); l.p(38,13,'n0'); l.p(39,13,'n0'); l.p(41,13,'n0'); l.p(42,13,'n0'); l.p(40,15,'n0'); l.hl(38,17,5,'h0'); l.vl(39,16,2,'n0'); l.vl(41,16,2,'n0')   # taza calavera
    l.hl(38,20,6,'r3'); l.p(44,20,'h1'); return l
@obj
def pantalla_portatil():
    l=L(15,9,'a1'); l.r(1,1,13,7,'a2'); l.hl(2,2,6,'a4'); l.hl(2,4,9,'a3'); l.hl(2,6,7,'a3'); return l
@obj
def silla():
    l=L(16,26); l.caja(3,0,10,13,'m2'); l.r(5,2,6,8,'n0'); l.arco(5,2,6,8,'m3','n1'); l.caja(2,12,12,7,'r1','r2'); l.r(2,19,2,6,'m1'); l.r(12,19,2,6,'m1'); l.hl(4,20,8,'m0'); sombra_suelo(l,4,24,8); return l
@obj
def estanteria():
    l=L(32,52); R=random.Random(7); l.caja(0,0,32,50,'m1'); l.r(1,1,30,3,'m3'); l.hl(1,1,30,'m4')
    cs=['r2','r1','g2','a1','a2','n3','m3','h0','v1','p0','s1','k2']
    for f in range(4):
        y=5+f*11; l.r(2,y,28,10,'n0'); x=3
        while x<28:
            w=R.randint(2,4); h=R.randint(6,9); c=R.choice(cs)
            if R.random()<.12 and x<24: l.poli([(x,y+9),(x+2,y+9),(x+6,y+2),(x+4,y+1)],c); x+=7; continue
            if x+w>29: break
            l.r(x,y+10-h,w,h,c); l.p(x,y+10-h+1,'h1'); 
            if w>2: l.hl(x,y+10-h+2,w,'s1')
            x+=w
        l.hl(2,y+10,28,'m3')
    l.r(21,20,7,6,'n0'); l.el(24,20,3,3,'h2'); l.p(23,20,'n0'); l.p(25,20,'n0'); l.hl(23,23,3,'h1')   # calavera
    l.r(1,50,3,2,'n0'); l.r(28,50,3,2,'n0'); sombra_suelo(l,4,50,24); return l
@obj
def sofa():              # visto de espaldas, mira a la tele
    l=L(50,30); l.caja(0,6,50,22,'k1'); l.r(3,1,44,7,'n0'); l.r(4,2,42,8,'k2'); l.hl(4,2,42,'k3'); l.r(1,7,6,20,'k2'); l.r(43,7,6,20,'k2'); l.hl(1,7,6,'k3'); l.hl(43,7,6,'k3')
    l.r(7,10,36,17,'k1'); l.hl(7,10,36,'n0'); l.vl(25,10,17,'k0'); l.ln(12,14,15,22,'k0'); l.ln(33,13,36,24,'k0'); l.ln(34,13,37,24,'k3')
    l.hl(36,17,4,'h0'); l.hl(36,20,4,'h0')      # cinta aislante
    l.poli([(8,1),(22,1),(24,15),(18,17),(10,15)],'r2'); 
    for k in range(3): l.ln(9+k*5,2,11+k*5,15,'r1'); 
    l.hl(9,6,14,'s1'); l.hl(10,11,14,'s1'); l.ln(8,1,10,15,'r4'); l.trama(10,16,9,2,'r1',2); sombra_suelo(l,1,28,48); return l
@obj
def mesa_baja():
    l=L(34,24); l.caja(0,5,34,13,'m2'); l.r(1,6,32,9,'m3'); l.hl(1,6,32,'m4'); l.veta(1,7,32,8,'m2',3); l.r(1,18,3,5,'m1'); l.r(30,18,3,5,'m1'); l.hl(1,15,32,'n0')
    l.r(5,0,4,11,'g1'); l.vl(5,2,9,'g3'); l.r(6,-1,2,3,'s2'); l.r(5,5,4,3,'s2'); l.p(6,6,'s4')   # cava
    l.el(15,11,4,2,'h2'); l.el(15,11,2,1,'h0'); [l.p(x,y,'g4') for x,y in((14,10),(16,10),(15,11),(13,11),(17,11))]   # uvas
    l.r(22,9,6,4,'k3'); l.hl(22,9,6,'k5'); l.r(23,10,4,2,'k1'); l.p(24,10,'s2'); l.ln(26,9,28,7,'h3')     # cenicero
    l.r(29,11,2,3,'a4'); return l
@obj
def tele():
    l=L(34,34); l.caja(0,19,34,14,'m1'); l.r(1,20,32,3,'m3'); l.hl(1,20,32,'m4'); l.r(2,25,14,6,'n0'); l.r(18,25,14,6,'m2'); l.p(20,28,'s2'); l.r(4,27,8,2,'k2'); l.p(10,27,'r4')
    l.caja(3,1,28,18,'k1','k3'); l.r(5,3,24,13,'n0'); l.r(14,19,6,2,'k1'); l.p(29,17,'r3'); return l
@obj
def pantalla_tele():     # 4 fotogramas
    l=L(24*4,13); R=random.Random(3)
    for f in range(4):
        x=f*24; l.r(x,0,24,13,'a2'); l.r(x,8,24,5,'a1'); l.el(x+8,6,3,3,'h1'); l.r(x+4,9,9,4,'r2'); l.hl(x+15,3,7,'a4'); l.hl(x+15,5,5,'a3'); l.hl(x+1,11,22,'h2'); l.hl(x+2+f*2,11,8,'r3')
        for _ in range(26): l.p(x+R.randrange(24),R.randrange(13),R.choice(['a4','a0','a3']))
    return l
@obj
def tocadiscos():
    l=L(32,34); l.caja(0,11,32,21,'m1'); l.r(1,12,30,6,'m3'); l.hl(1,12,30,'m4')
    R=random.Random(5); x=2
    l.r(2,20,28,11,'n0')
    while x<29: l.vl(x,20+R.randint(0,1),10,R.choice(['r2','k3','a2','h1','n3','s1','g2','p1'])); x+=1
    l.caja(4,7,21,9,'k1','k3'); l.el(12,10,6,2,'n0'); l.el(12,10,2,0,'r3'); l.ln(21,8,17,11,'k4'); l.p(23,13,'r4'); return l
@obj
def arbol():
    l=L(26,42)
    for i,(y,w) in enumerate(((4,5),(10,8),(17,11),(25,12))):
        l.poli([(13,y-4),(13+w,y+9),(13-w,y+9)],'g1')
        for k in range(-w+2,w-1,3): l.ln(13+k//2,y+2,13+k,y+8,'g2'); 
        l.trama(13-w+2,y+7,w*2-3,2,'g2',3)
    l.r(11,34,4,3,'m1'); l.caja(7,36,12,6,'r2','r3'); l.p(13,0,'s3'); l.hl(12,1,3,'s3'); l.p(13,2,'s2')
    l.ln(5,13,20,17,'s1'); l.ln(4,23,21,20,'s1'); l.ln(3,32,23,29,'s1'); l.borde(); return l
@obj
def luces_arbol():       # 2 fotogramas
    l=L(52,42); ps=[(13,8),(9,14),(17,16),(7,22),(13,21),(19,20),(5,31),(11,30),(17,29),(21,30)]
    for f in(0,1):
        for i,(x,y) in enumerate(ps):
            if (i+f)%2: l.p(x+f*26,y,['r5','s3','p3','a4'][i%4]); l.p(x+f*26,y+1,['r3','s2','p2','a3'][i%4])
    return l
@obj
def estufa():            # butano, tres placas
    l=L(20,28); l.caja(0,2,20,24,'k2'); l.hl(1,3,18,'k4'); l.r(1,4,18,2,'k3'); l.caja(3,8,14,11,'s1'); 
    for x in(4,8,12): l.r(x,9,4,9,'s2'); l.vl(x,9,9,'s1'); l.p(x+1,11,'s4'); l.p(x+2,14,'s3')
    l.trama(4,9,12,9,'r3',3); l.hl(3,13,14,'k1'); l.r(2,21,16,3,'k1'); l.p(16,22,'r4'); l.r(1,26,3,2,'n0'); l.r(16,26,3,2,'n0'); return l
@obj
def bajo():              # bajo eléctrico apoyado
    l=L(14,38); l.r(6,0,3,5,'n0'); l.p(5,1,'k4'); l.p(9,3,'k4'); l.r(6,5,3,18,'m3'); l.vl(6,5,18,'m5'); [l.hl(6,y,3,'k3') for y in range(7,22,3)]
    l.poli([(2,20),(5,24),(9,24),(13,19),(12,28),(13,35),(7,37),(1,35),(2,28)],'r2'); l.ln(2,20,2,34,'r4'); l.r(5,27,5,2,'k1'); l.r(5,31,5,2,'k3'); l.vl(7,22,11,'k4'); l.borde(); return l
@obj
def ampli():
    l=L(24,26); l.caja(0,1,24,24,'k0'); l.r(1,2,22,5,'k2'); l.hl(1,2,22,'k3'); [l.p(x,4,'h2') for x in(4,7,10,13)]; l.p(19,4,'r4'); l.r(2,8,20,15,'k1'); l.trama(2,8,20,15,'n0',2); l.hl(5,12,8,'h0'); l.ln(6,10,9,15,'h0'); l.ln(12,10,9,15,'h0'); return l
# --- pared (planos) ---
@obj
def cartel_banda():
    l=L(18,24,'n0'); l.r(1,1,16,22,'h1'); l.r(2,2,14,13,'n1'); l.el(9,8,4,4,'r3'); l.el(9,8,2,2,'n1'); l.ln(4,13,9,4,'r4'); l.ln(14,13,9,4,'r4'); l.hl(3,17,12,'n0'); l.hl(3,18,12,'n0'); l.hl(5,20,8,'r2'); l.p(1,1,'v2'); l.p(16,22,'n0'); return l
@obj
def cartel_concierto():
    l=L(16,22,'r2'); l.r(1,1,14,20,'r3'); l.r(3,3,10,9,'n1'); l.arco(5,4,6,8,'h2','n0'); l.hl(3,14,10,'h2'); l.hl(3,16,7,'h2'); l.hl(3,18,9,'n1'); l.ln(0,21,3,19,'h1'); return l
@obj
def cuadro_abuela():
    l=L(16,20); l.caja(0,0,16,20,'s1','s3','s0'); l.r(3,3,10,14,'n2'); l.el(8,8,2,3,'h1'); l.r(5,11,7,6,'n0'); l.hl(6,5,5,'k4'); l.p(7,8,'n0'); l.p(9,8,'n0'); l.p(8,13,'s2'); return l
@obj
def espejo():
    l=L(18,22); l.caja(0,0,18,22,'k3','k5','k2'); l.r(2,2,14,18,'a3'); l.ln(3,10,10,3,'a4'); l.ln(4,12,13,3,'a4'); l.ln(9,8,2,17,'n1'); l.ln(9,8,15,13,'n1'); l.ln(9,8,11,2,'n1'); l.ln(9,8,10,19,'n1'); return l
@obj
def ventana():           # con rejas; el cristal lo ilumina el motor
    l=L(36,28); l.caja(0,0,36,26,'h0','h1'); l.r(3,3,30,20,'a0'); l.vl(17,3,20,'h0'); l.vl(18,3,20,'n0'); l.hl(0,25,36,'h2'); l.r(1,26,34,2,'n1'); return l
@obj
def cristal():
    l=L(30,20,'a2'); l.r(15,0,1,20,(0,0,0,0)); l.r(0,0,30,20,'a2')
    for y in range(20): l.hl(0,y,30,['a1','a1','a2','a2','a3'][min(4,y//4)])
    for x in(4,10,20,26): l.vl(x,0,20,'n1')
    l.hl(0,9,30,'n1'); l.r(14,0,2,20,'h0'); return l
@obj
def cortina():
    l=L(46,30); 
    for x0 in(0,37):
        for x in range(9): l.vl(x0+x,2,26+(x%3),['r1','r2','r2','r3','r1','r0','r2','r3','r1'][x])
    l.hl(0,0,46,'k3'); l.hl(0,1,46,'k1'); return l
@obj
def guirnalda():         # 2 fotogramas, 64 px de ancho
    l=L(128,12)
    for f in(0,1):
        for x in range(64):
            y=round(2+6*(1-((x%32-16)/16)**2)); l.p(x+f*64,y,'g1')
            if x%8==4: l.p(x+f*64,y+1,(['r5','s3','p3','a4'] if (x//8+f)%2 else ['r2','s1','p1','a2'])[x//8%4]); l.p(x+f*64,y+2,(['r3','s2','p2','a3'] if (x//8+f)%2 else ['r1','s0','p0','a1'])[x//8%4])
    return l
@obj
def pintada():           # pintada a espray sobre el salón
    l=L(44,20); pts=[(2,16,10,2),(10,2,18,16),(5,10,15,10),(24,3,24,16),(24,3,33,16),(33,3,33,16),(38,4,42,4),(38,4,38,16),(38,10,41,10)]
    l.el(10,9,9,9,'r2'); l.el(10,9,7,7,(0,0,0,0)); 
    for a,b,c,d in((4,17,10,1),(10,1,16,17),(2,11,19,10)): l.ln(a,b,c,d,'r3')
    for x,h in((6,4),(13,6),(17,3)): l.vl(x,17-h//2,h//2+2,'r2')
    return l
# --- cocina ---
def mueble_cocina(w):
    l=L(w,32); l.caja(0,4,w,27,'v1'); l.r(0,3,w,1,'n0'); l.r(0,4,w,9,'k4'); l.hl(0,4,w,'k5'); l.ruido(0,5,w,7,'k3',.08,w); l.hl(0,12,w,'k2'); l.hl(0,13,w,'n0')
    for x in range(0,w,16): l.r(x+1,15,14,13,'v0'); l.hl(x+1,15,14,'v2'); l.vl(x+1,15,13,'v2'); l.r(x+3,17,10,9,'v1'); l.p(x+12,20,'s3'); l.p(x+12,21,'s1')
    l.r(0,29,w,2,'n0'); return l
@obj
def encimera(): 
    l=mueble_cocina(16); l.r(3,5,8,4,'m4'); l.hl(3,5,8,'m5'); l.ln(10,4,13,8,'k5'); l.p(5,6,'r3'); l.p(6,7,'r3'); return l
@obj
def fregadero():
    l=mueble_cocina(32); l.r(5,5,20,6,'k2'); l.hl(5,5,20,'k1'); l.hl(5,10,20,'k5'); l.el(11,8,4,2,'h2'); l.el(11,7,3,1,'h1'); l.el(18,7,3,1,'a3'); l.r(20,4,3,4,'s2'); l.vl(15,0,5,'k4'); l.hl(15,0,4,'k5'); l.p(18,1,'k4'); return l
@obj
def cocina_gas():
    l=L(18,32); l.caja(0,3,18,28,'h1'); l.r(1,4,16,8,'k1'); l.hl(1,4,16,'k3'); l.el(5,8,3,2,'k3'); l.el(5,8,1,1,'n0'); l.el(12,8,3,2,'k3'); l.hl(1,12,16,'n0'); [l.p(x,14,'n0') for x in(3,7,11,14)]; l.r(3,17,12,9,'n1'); l.hl(3,17,12,'k3'); l.trama(4,20,10,5,'m1',3); l.hl(1,29,16,'h0')
    l.poli([(10,1),(14,1),(15,8),(9,8)],'k3'); l.vl(10,1,7,'k5'); l.p(12,0,'n0'); l.vl(16,3,3,'n0'); return l     # cafetera
@obj
def nevera():
    l=L(20,50); l.caja(0,0,20,48,'h1','h3','h0'); l.hl(1,16,18,'n0'); l.hl(1,17,18,'h3'); l.vl(1,1,46,'h2'); l.r(16,5,2,8,'k3'); l.r(16,20,2,11,'k3'); l.ruido(2,34,16,12,'h0',.12,3); l.ruido(2,40,16,7,'m4',.06,4)
    l.caja(4,20,7,8,'h3',None,None,'h0'); l.hl(5,22,5,'a2'); l.hl(5,24,4,'a2'); l.p(7,19,'r4'); l.p(4,6,'g3'); l.r(8,5,3,2,'r3'); l.p(5,9,'s2'); l.r(9,10,3,3,'a2'); l.r(1,48,3,2,'n0'); l.r(16,48,3,2,'n0'); return l
@obj
def bombona():
    l=L(14,24); l.caja(1,6,12,16,'s2'); l.vl(2,8,13,'s3'); l.vl(11,8,13,'s1'); l.hl(2,7,10,'s3'); l.hl(2,14,10,'s1'); l.caja(3,1,8,6,'s1'); l.r(5,2,4,4,'n0'); l.r(6,0,2,4,'k3'); l.r(2,22,10,2,'s0'); return l
@obj
def mesa_cocina():
    l=L(34,30); l.caja(0,4,34,16,'h1'); 
    for x in range(1,33):
        for y in range(5,17):
            if (x//3+y//3)%2: l.p(x,y,'r3' if (x//3)%2 else 'r2')
    l.hl(1,16,32,'n0'); l.r(1,17,32,3,'r2'); l.trama(1,18,32,2,'h1',3); l.r(2,20,3,9,'m1'); l.r(29,20,3,9,'m1')
    l.el(9,9,4,2,'h3'); l.el(9,9,2,1,'m4'); l.r(20,4,5,7,'a3'); l.hl(20,4,5,'a4'); l.r(21,6,3,4,'m2'); l.hl(14,12,5,'k4'); return l
@obj
def alacena():
    l=L(48,16); l.caja(0,0,48,16,'v0'); 
    for x in(1,17,33): l.r(x,1,14,13,'v1'); l.hl(x,1,14,'v3'); l.vl(x,1,13,'v2'); l.r(x+3,4,8,7,'v0'); l.p(x+12,10,'s2')
    return l
@obj
def calendario():
    l=L(12,16,'n0'); l.r(1,1,10,14,'h2'); l.r(1,1,10,5,'r2'); l.hl(3,3,6,'s2'); [l.p(x,y,'h0') for x in range(2,11,2) for y in range(8,15,2)]; l.p(8,8,'r4'); l.p(9,8,'r4'); l.p(8,7,'r4'); return l
# --- baño ---
@obj
def banera():
    l=L(34,40); l.caja(0,12,34,26,'k4'); l.hl(1,13,32,'k5'); l.r(3,15,28,12,'k2'); l.r(4,17,26,9,'g1'); l.hl(3,15,28,'k0'); l.trama(4,17,26,3,'k1',2); l.hl(3,27,28,'k5'); l.r(1,28,32,9,'k4'); l.trama(1,33,32,4,'k3',2); l.hl(1,36,32,'k2')
    l.vl(6,20,3,'r2'); l.hl(7,22,3,'r2'); l.p(11,23,'r1')
    l.hl(0,0,34,'k3')
    for x in range(12): l.vl(21+x,1,28+(x%4==0),['h0','h1','h2','h1'][x%4])
    l.trama(21,21,12,8,'g2',3); return l
@obj
def vater():
    l=L(16,28); l.caja(2,0,12,11,'k4','k5'); l.r(6,2,4,2,'k3'); l.el(7.5,16,6,6,'n0'); l.el(7.5,16,5,5,'k5'); l.el(7.5,16,3,3,'k2'); l.el(7.5,17,2,1,'a2'); l.r(4,21,8,6,'n0'); l.r(5,21,6,5,'k4'); return l
@obj
def lavabo():
    l=L(20,28); l.caja(0,4,20,12,'k4','k5'); l.el(10,9,7,3,'k2'); l.el(10,10,5,2,'k1'); l.vl(10,1,5,'k4'); l.hl(9,1,3,'k5'); l.r(7,16,6,11,'n0'); l.r(8,16,4,10,'k3'); l.vl(8,16,10,'k5'); l.r(2,2,2,4,'p2'); l.p(16,5,'a4'); l.p(17,5,'a4'); l.p(7,10,'r2'); l.p(8,11,'r2'); return l
@obj
def lavadora():
    l=L(18,28); l.caja(0,2,18,25,'k4','k5'); l.r(1,3,16,5,'k5'); l.hl(1,8,16,'k3'); l.p(3,10,'n0'); l.hl(9,10,6,'k2'); l.el(8.5,18,6,6,'k2'); l.el(8.5,18,4,4,'n1'); l.el(7,17,1,1,'a2'); l.p(12,21,'r3'); l.p(11,22,'r3'); return l
@obj
def alfombrilla():
    l=L(18,10); l.r(0,1,18,8,'r1'); l.r(1,2,16,6,'r2'); l.trama(1,2,16,6,'r3',3); return l
# --- recibidor y rellano ---
@obj
def puerta_piso():
    l=L(28,36); l.r(0,0,28,36,'n0'); l.r(1,1,26,35,'m1'); l.r(3,3,22,33,'m2'); l.vl(3,3,33,'m4')
    for x in(5,15): l.arco(x,6,8,11,'m0','m1'); l.r(x,20,8,12,'m1'); l.hl(x,20,8,'m0'); l.vl(x,20,12,'m0')
    l.r(21,18,3,5,'s1'); l.p(22,19,'s3'); l.p(13,9,'s3'); l.p(14,9,'s2'); l.ln(18,14,24,15,'k4'); l.r(24,14,2,3,'k3'); return l
@obj
def ascensor():
    l=L(36,38); l.r(0,0,36,38,'n0'); l.r(1,1,34,37,'k3'); l.hl(1,1,34,'k5'); l.r(4,7,28,31,'n0'); l.r(5,8,13,30,'k2'); l.r(19,8,12,30,'k2'); l.vl(5,8,30,'k4'); l.vl(19,8,30,'k3')
    l.r(12,2,12,4,'n0'); l.p(15,3,'s2'); l.p(16,3,'s3'); l.p(17,4,'s2'); l.p(20,3,'r4'); l.r(33,20,2,4,'n0'); l.p(33,21,'s3')
    l.el(18,21,8,8,'r3'); l.el(18,21,6.5,6.5,'k2'); l.vl(18,13,17,'n0')
    for a,b,c,d in((12,28,18,12),(18,12,24,28),(11,23,26,22)): l.ln(a,b,c,d,'r4')
    l.vl(13,29,4,'r2'); l.vl(23,29,3,'r2'); return l
@obj
def puerta_vecina():
    l=L(28,36); l.r(0,0,28,36,'n0'); l.r(1,1,26,35,'m0'); l.r(3,3,22,33,'m3'); l.vl(3,3,33,'m5'); l.r(6,6,16,11,'m2'); l.hl(6,6,16,'m1'); l.r(6,20,16,12,'m2'); l.hl(6,20,16,'m1'); l.r(20,18,2,4,'s2'); l.p(13,10,'s3'); l.r(12,4,5,2,'s2'); return l
@obj
def perchero():
    l=L(18,40); l.vl(8,2,36,'m3'); l.vl(9,2,36,'m1'); l.hl(3,4,12,'m3'); l.p(3,3,'m4'); l.p(14,3,'m4'); l.hl(4,38,10,'m2'); l.poli([(3,6),(9,6),(11,28),(1,29)],'k1'); l.ln(3,7,2,28,'k3'); l.vl(6,8,20,'k0'); l.poli([(11,6),(15,6),(16,20),(11,21)],'r2'); l.ln(12,7,12,19,'r1'); l.borde(); return l
@obj
def zapatero():
    l=L(32,24); l.caja(0,2,32,21,'m2'); l.r(1,3,30,5,'m3'); l.hl(1,3,30,'m4'); l.r(2,10,13,10,'m1'); l.r(17,10,13,10,'m1'); l.hl(2,10,13,'m0'); l.hl(17,10,13,'m0'); l.p(8,13,'s2'); l.p(23,13,'s2')
    l.el(7,4,3,1,'k3'); l.p(6,3,'s3'); l.p(8,4,'s3'); l.r(15,1,7,5,'h2'); l.hl(16,2,5,'r3'); l.hl(16,4,4,'h0'); return l     # llaves y cartas
@obj
def cuadro_luz():
    l=L(14,16); l.caja(0,0,14,16,'h1','h3','h0'); l.r(3,4,8,5,'n1'); [l.vl(x,5,3,'k4') for x in(4,6,8)]; l.p(10,6,'r4'); l.p(3,12,'s2'); return l
@obj
def cajas():
    l=L(28,30); l.caja(4,1,20,13,'m4','m5'); l.r(12,2,3,11,'h0'); l.hl(7,8,5,'m2'); l.caja(0,12,28,17,'m4'); l.r(1,13,26,4,'m5'); l.hl(1,17,26,'m3'); l.r(12,13,4,15,'h0'); l.ln(4,21,9,21,'m2'); l.ln(4,23,8,23,'m2'); return l
@obj
def interruptor():
    l=L(5,6); l.r(0,0,5,6,'h3'); l.r(1,1,3,4,'h2'); l.hl(1,3,3,'h1'); return l
@obj
def piloto():       # la lucecita que se ve a oscuras
    l=L(5,6); l.p(2,4,'#ff9a3c'); return l
@obj
def plafon():       # solo se ve en primera persona: cuelga del techo
    l=L(12,4); l.r(0,0,12,4,'h3'); return l
@obj
def felpudo():
    l=L(20,10); l.r(0,1,20,8,'m2'); l.r(1,2,18,6,'m3'); l.trama(1,2,18,6,'m2',2); l.hl(5,4,10,'n1'); l.hl(7,6,6,'n1'); return l
@obj
def aspidistra():
    l=L(22,34); 
    for a,b,c in((3,8,'g2'),(7,2,'g3'),(11,1,'g2'),(15,4,'g3'),(19,10,'g2'),(1,15,'g1'),(21,17,'g1')): l.ln(11,24,a,b,c); l.ln(12,24,a+1,b+1,'g2'); l.ln(10,24,a,b+2,'g1')
    l.poli([(5,23),(17,23),(15,33),(7,33)],'m3'); l.hl(5,23,13,'m5'); l.vl(8,25,7,'m4'); l.borde(); return l
@obj
def extintor():
    l=L(10,22); l.caja(1,6,8,15,'r3','r4'); l.vl(2,7,13,'r5'); l.r(3,11,4,5,'h2'); l.r(3,2,4,4,'n0'); l.hl(1,2,5,'k3'); l.ln(7,4,9,9,'n0'); return l
@obj
def escalera_sube():
    l=L(48,50,'n0')
    for i in range(8): l.r(3,46-i*6,42,4,'k3' if i<6 else 'k2'); l.hl(3,46-i*6,42,'k4' if i<6 else 'k3'); l.r(3,50-i*6,42,2,'k1'); l.ruido(3,46-i*6,42,4,'k2',.1,i)
    l.trama(3,0,42,12,'n0',2); l.r(0,0,3,50,'n1'); l.r(45,0,3,50,'n1')
    for i in range(7): l.vl(44,4+i*7,6,'k2')
    l.vl(43,0,48,'m3'); l.vl(44,0,48,'m1'); return l
@obj
def escalera_baja():
    l=L(48,36,'n0')
    for i in range(6): c=['k3','k2','k2','k1','k1','n2'][i]; l.r(3,30-i*5,42,3,c); l.hl(3,30-i*5,42,['k4','k3','k3','k2','k2','k1'][i])
    l.r(0,0,3,36,'n1'); l.r(45,0,3,36,'n1'); l.hl(0,35,48,'k4'); l.trama(3,0,42,9,'n0',2); return l
@obj
def belen():             # belén de la comunidad
    l=L(34,26); l.caja(0,10,34,15,'r1'); l.r(1,11,32,5,'g2'); l.trama(1,11,32,5,'g3',3); l.trama(1,20,32,4,'s1',4); l.poli([(9,9),(17,2),(25,9)],'m3'); l.ln(9,9,17,2,'m5'); l.r(11,9,13,4,'n0'); l.p(17,0,'s3'); l.p(17,1,'s2'); l.vl(14,9,4,'a3'); l.p(14,8,'h1'); l.vl(20,9,4,'m4'); l.p(20,8,'h1'); l.hl(16,12,3,'s3'); l.vl(5,10,3,'h1'); l.vl(28,10,3,'h2'); l.p(30,12,'h3'); return l
@obj
def contador():
    l=L(30,18); l.caja(0,0,30,18,'k3','k4'); [l.r(x,3,7,9,'k1') for x in(2,11,20)]; [l.hl(x+1,5,5,'h2') for x in(2,11,20)]; [l.p(x+3,9,'r4') for x in(2,11,20)]; l.hl(2,15,14,'n0'); return l
# --- balcón ---
@obj
def maceta():
    l=L(14,22); [l.ln(7,12,a,b,c) for a,b,c in((2,4,'m2'),(6,1,'g2'),(10,3,'m3'),(12,7,'g1'),(4,7,'g2'))]; l.p(6,1,'r3'); l.p(5,2,'r2'); l.poli([(2,12),(12,12),(10,21),(4,21)],'m4'); l.hl(2,12,11,'m5'); l.vl(4,14,6,'m5'); l.borde(); return l
@obj
def tendedero():
    l=L(36,30); l.ln(2,4,8,28,'k4'); l.ln(33,4,27,28,'k4'); l.ln(8,4,2,28,'k2'); l.ln(27,4,33,28,'k2'); l.hl(1,3,34,'k5'); l.hl(1,6,34,'k3'); l.r(5,4,8,13,'n2'); l.vl(5,4,13,'n3'); l.r(7,8,4,3,'r2'); l.r(15,4,6,9,'h1'); l.r(23,4,7,15,'k1'); l.vl(26,8,11,'n0'); l.borde(); return l
@obj
def aire():
    l=L(28,22); l.caja(0,2,28,18,'h0','h1'); l.el(10,11,7,7,'k1'); l.el(10,11,5,5,'k0'); l.el(10,11,1,1,'k3'); [l.hl(19,y,7,'k2') for y in(5,8,11,14)]; l.vl(24,16,4,'m3'); return l
@obj
def barandilla():        # 16 px repetible, forja
    l=L(16,20); l.hl(0,2,16,'h2'); l.hl(0,3,16,'n0'); l.hl(0,17,16,'h1'); l.hl(0,18,16,'n0')
    for x in(0,8): l.vl(x,3,15,'h1'); l.vl(x+1,3,15,'n0')
    for x in(0,8): l.p(x+4,6,'h2'); l.vl(x+4,7,10,'h1'); l.p(x+3,8,'h1'); l.p(x+5,8,'h1'); l.p(x+3,12,'h0'); l.p(x+5,12,'h0')
    return l
@obj
def barandilla_lado():
    l=L(3,48); l.vl(0,0,48,'h2'); l.vl(1,0,48,'h1'); l.vl(2,0,48,'n0'); [l.hl(0,y,3,'h3') for y in(0,16,32,47)]; return l
@obj
def puerta_balcon():     # marco de la cristalera abierta (32 de hueco)
    l=L(48,38); l.r(0,0,48,3,'h0'); l.hl(0,0,48,'h2'); 
    for x in(0,40): l.caja(x,2,8,35,'h0','h1'); l.r(x+2,5,4,13,'a2'); l.ln(x+2,9,x+5,6,'a4'); l.r(x+2,21,4,13,'a1')
    return l
# --- suelo y sueltos ---
@obj
def alfombra():
    l=L(80,46); l.r(0,1,80,44,'r1'); l.r(2,3,76,40,'r2'); l.r(4,5,72,36,'n2'); l.r(6,7,68,32,'r1')
    for x in range(8,72,8): l.p(x+2,10,'s1'); l.p(x+3,9,'s1'); l.p(x+4,10,'s1'); l.p(x+3,11,'s1'); l.p(x+2,35,'s1'); l.p(x+3,34,'s1'); l.p(x+4,35,'s1'); l.p(x+3,36,'s1')
    for k,c in((14,'r2'),(11,'s1'),(10,'r1'),(6,'s0'),(4,'r3')): l.poli([(40-k*2,22),(40,22-k),(40+k*2,22),(40,22+k)],c)
    for x in range(0,80,2): l.p(x,0,'h0'); l.p(x,45,'h0')
    l.ruido(4,5,72,36,'r0',.06,8); return l
@obj
def ropa():
    l=L(18,12); l.poli([(1,4),(7,1),(13,2),(17,6),(12,11),(4,10)],'n2'); l.ln(3,5,9,8,'n3'); l.ln(8,2,13,6,'v1'); l.r(11,7,4,2,'r2'); return l
@obj
def botellas():
    l=L(16,16); l.r(2,3,3,11,'g1'); l.vl(2,5,9,'g3'); l.r(3,1,1,3,'g2'); l.r(8,10,8,3,'m2'); l.hl(8,10,8,'m4'); l.r(6,11,2,1,'m3'); l.borde(); return l
@obj
def confeti():
    l=L(32,20); R=random.Random(12); [l.p(R.randrange(32),R.randrange(20),R.choice(['r4','s3','p2','a4','h3','g4'])) for _ in range(34)]; return l
@obj
def velas():
    l=L(18,14); [ (l.r(x,y,3,13-y,'h2'),l.vl(x,y,13-y,'h3'),l.p(x+1,y-1,'n0')) for x,y in((2,6),(7,3),(12,7))]; l.hl(1,13,16,'h1'); l.p(4,10,'h1'); l.p(10,12,'h1'); return l
@obj
def llamas():            # 3 fotogramas
    l=L(54,14)
    for f in range(3):
        for i,(x,y) in enumerate(((3,5),(8,2),(13,6))):
            d=(f+i)%3; l.p(x+f*18,y,'s4'); l.p(x+f*18,y-1,'s3' if d else 's2'); 
            if d==1: l.p(x+f*18+1,y-2,'s2')
            if d==2: l.p(x+f*18,y-2,'s2')
    return l
@obj
def marca_puerta():      # lo que aparece si no abres
    l=L(12,14); 
    for x,a,b in((2,0,11),(5,1,13),(8,0,12)): l.ln(x,a,x-1,b,'r3'); l.ln(x+1,a+1,x,b-2,'r1')
    return l
@obj
def sombra():
    l=L(14,6); l.el(6.5,2.5,6,2.4,(6,3,12,130)); return l
@obj
def aviso():             # marca de «puedes interactuar»
    l=L(9,11); l.poli([(4,0),(8,4),(4,8),(0,4)],'n0'); l.poli([(4,1),(7,4),(4,7),(1,4)],'r4'); l.p(3,3,'r5'); l.p(4,10,'n0'); return l
def sin_borde(A):
    """La misma hoja para la vista en 3D: el contorno negro se cambia por una sombra suave del color que rodea."""
    import numpy as np
    from PIL import Image
    a=np.array(A.convert('RGBA')).astype(int); H,W=a.shape[:2]; op=a[...,3]>127; osc=op&(a[...,:3].sum(2)<75)
    P=np.pad(op,1); junto=~(P[:-2,1:-1]&P[2:,1:-1]&P[1:-1,:-2]&P[1:-1,2:])
    borde=osc&junto; buena=op&~borde; r=a.copy(); falta=borde.copy()
    for paso in range(2):
        s=np.zeros((H,W,3)); n=np.zeros((H,W))
        for dy in(-1,0,1):
            for dx in(-1,0,1):
                m=np.roll(buena,(dy,dx),(0,1)); s+=np.roll(r[...,:3],(dy,dx),(0,1))*m[...,None]; n+=m
        q=falta&(n>0); r[q,:3]=(s[q]/n[q][:,None]*.72).astype(int); buena=buena|q; falta&=~q
    return Image.fromarray(r.astype('uint8'))

def genera(d):
    """Empaqueta todo en una sola imagen (atlas) con índice."""
    piezas={n:f() for n,f in O.items()}
    orden=sorted(piezas,key=lambda n:-piezas[n].h); W=512; x=y=alto=0; pos={}
    for n in orden:
        p=piezas[n]
        if x+p.w+1>W: x=0; y+=alto+1; alto=0
        pos[n]=(x,y); x+=p.w+1; alto=max(alto,p.h)
    A=Image.new('RGBA',(W,y+alto+1),(0,0,0,0))
    for n,(a,b) in pos.items(): A.paste(piezas[n].im,(a,b))
    sin_borde(A).save(f'{d}/objetos3d.png')
    A.save(f'{d}/objetos.png'); json.dump({n:[a,b,piezas[n].w,piezas[n].h] for n,(a,b) in sorted(pos.items())},open(f'{d}/objetos.json','w')); return A
if __name__=='__main__':
    d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art'); A=genera(d); print(A.size)
    F=Image.new('RGBA',A.size,C('v0')); F.alpha_composite(A); F=F.resize((A.width*3,A.height*3),0); F.save('/tmp/o.png')
