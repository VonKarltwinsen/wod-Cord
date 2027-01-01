"""El patio de la mancomunidad y su pórtico, según los vídeos de carlos: lo que se ve desde arriba. En 3D lo levanta ObraPatio."""
import random,math
from lienzo import *
from arte_objetos import obj,O,sombra_suelo
HIE=('#121317','#24262d','#3a3d47','#565b67')
@obj
def verja():             # el cierre de un paso: tres pilares y dos tramos de barrotes; la puerta, a la derecha
    l=L(144,54)
    for x in(0,66,134): l.r(x,0,10,54,'b1'); l.vl(x,0,54,'b3'); l.vl(x+9,0,54,'b0'); l.r(x,46,10,8,'#4a2f26')
    l.r(0,0,144,7,'b1'); l.hl(0,0,144,'b3'); l.hl(0,6,144,'b0')
    for x0,x1 in((10,66),(76,134)):
        for x in range(x0,x1,4): l.vl(x,7,46,'#4a2f26'); l.vl(x+1,7,46,'#2e1c18')
        for y in(7,26,50): l.hl(x0,y,x1-x0,'#5f3d30'); l.hl(x0,y+1,x1-x0,'#2e1c18')
    for x in(92,118): l.r(x,7,3,47,'#5f3d30'); l.vl(x+2,7,47,'#2e1c18')
    l.r(94,26,4,5,'k4'); return l
@obj
def pergola(): l=L(144,8); l.r(0,0,144,6,'b2'); l.hl(0,0,144,'b4'); l.hl(0,5,144,'b0'); l.hl(0,6,144,(10,7,16,110)); l.hl(0,7,144,(10,7,16,60)); return l
@obj
def pilar(): l=L(14,54); l.r(0,0,14,53,'b1'); l.r(0,0,10,53,'b2'); l.vl(0,0,53,'b4'); l.r(0,0,14,9,'b4'); l.r(1,1,12,7,'b3'); l.r(0,46,14,7,'b0'); l.hl(0,53,14,(8,5,14,120)); return l
@obj
def banco_hierro():      # fundición negra, con volutas; mira al sur
    l=L(30,20); [l.hl(1,y,28,HIE[2]) or l.hl(1,y+1,28,HIE[0]) for y in(1,4,7)]; l.r(1,10,28,4,HIE[1]); l.hl(1,10,28,HIE[3]); l.hl(1,14,28,HIE[0])
    for x in(2,26): l.r(x,8,2,11,HIE[1]); l.p(x-1,18,HIE[1]); l.p(x+2,18,HIE[1]); l.p(x,7,HIE[3])
    sombra_suelo(l,1,19,28); return l
@obj
def banco_hierro_norte(): l=L(30,16); l.r(1,3,28,4,HIE[1]); l.hl(1,3,28,HIE[3]); [l.hl(1,y,28,HIE[2]) or l.hl(1,y+1,28,HIE[0]) for y in(7,10)]; [l.r(x,2,2,13,HIE[1]) for x in(2,26)]; sombra_suelo(l,1,15,28); return l
@obj
def banco_hierro_lado():
    l=L(14,34); l.r(3,4,9,26,HIE[1]); [l.vl(x,4,26,HIE[2]) for x in(4,7,10)]; l.r(0,1,3,29,HIE[2]); l.vl(0,1,29,HIE[3]); [l.r(1,y,12,2,HIE[0]) for y in(3,29)]; [l.r(x,30,2,3,HIE[0]) for x in(2,10)]; return l
@obj
def papelera_poste(): l=L(12,24); l.r(5,6,2,17,HIE[1]); l.r(1,1,10,12,HIE[1]); l.r(2,2,8,3,HIE[0]); l.vl(1,2,11,HIE[3]); [l.vl(x,6,6,HIE[2]) for x in(4,7)]; sombra_suelo(l,3,23,6); return l
@obj
def farola_antigua():    # de las de toda la vida: fuste negro y un farol
    l=L(16,62); l.r(7,16,2,42,HIE[1]); l.vl(7,16,42,HIE[3]); l.r(5,52,6,8,HIE[1]); l.r(4,58,8,3,HIE[0]); l.hl(5,40,6,HIE[2]); l.poli([(4,5),(12,5),(10,15),(6,15)],'#8f9aa0'); l.r(6,6,2,8,'#c5cfd2'); l.r(3,3,10,2,HIE[1]); l.r(6,0,4,3,HIE[1]); l.r(6,15,4,2,HIE[1]); return l
@obj
def farol_luz(): l=L(16,18); l.poli([(4,5),(12,5),(10,15),(6,15)],'#ffe2a0'); l.r(6,7,4,6,'#fff6d8'); return l
@obj
def globo_pared():       # globo blanco con tapa verde
    l=L(11,13); l.r(5,0,2,4,HIE[1]); l.el(5,7,4,4.4,'#dedcd2'); l.el(4,6,2,2,'#f2f0e8'); l.r(1,2,9,2,'#2f6b4a'); l.hl(2,1,7,'#3f8a60'); return l
@obj
def globo_luz(): l=L(11,13); l.el(5,7,4.4,4.8,'#fff3cc'); return l
@obj
def puerta_piscina():    # baja, de barrotes, con su cartel; cerrada en invierno
    l=L(8,48); l.r(2,0,3,48,HIE[1]); l.vl(2,0,48,HIE[3]); [l.hl(1,y,5,HIE[2]) for y in range(2,48,4)]; l.r(0,20,7,8,'#e9e6dc'); l.r(2,22,3,4,'r3'); return l
@obj
def pergola_curva():     # hierro en arco sobre un banco de obra
    l=L(96,64)
    for i in range(25):
        a=math.pi*(i/24); x=48+42*math.cos(a); y=46-26*math.sin(a); l.r(round(x)-4,round(y)+8,8,9,'#cbb089'); l.r(round(x)-4,round(y)+6,8,4,'#e6e2d6')
    for i in range(7):
        a=math.pi*(i/6); x=48+42*math.cos(a); y=46-26*math.sin(a); u=48+30*math.cos(a); v=46-17*math.sin(a); l.ln(round(x),round(y)-16,round(u),round(v)-16,HIE[2]); l.vl(round(x),round(y)-16,24,HIE[1])
    R=random.Random(5); [l.ln(x,y,x+R.randint(-5,5),y+R.randint(-3,3),'#6b5238') for x,y in((48+R.uniform(28,44)*math.cos(t),30-R.uniform(16,27)*math.sin(t)) for t in(R.uniform(0,3.1) for _ in range(40))) for x,y in((round(x),round(y)),)]; return l
@obj
def torre_juegos():      # madera oscura, panel rojo, escalera y barra azul
    l=L(64,58); m='#3b2420'
    for x in(4,24,58): l.r(x,8,3,48,m)
    l.r(4,6,23,4,m); l.r(4,26,23,3,'#5d3a2e'); l.r(7,29,17,22,'r3'); l.r(7,29,17,1,'r4'); l.hl(26,10,34,'#3f6aa8'); l.hl(26,11,34,'#2c4f86'); [l.hl(58,y,6,'#5d3a2e') for y in range(14,54,6)]; l.vl(40,12,30,'#c9b98f'); l.el(40,43,2,2,'#c9b98f'); [l.r(x,54,3,2,'r4') for x in(4,24,58)]; l.r(2,1,27,5,'#2a1a18'); return l
@obj
def balancin(): l=L(30,22); l.r(3,9,24,3,'#d9a83a'); l.hl(3,9,24,'#f0c860'); l.r(13,12,4,7,'k3'); [l.hl(12,y,6,'k5') for y in(13,16)]; l.vl(6,3,7,'r3'); l.vl(23,3,7,'r3'); l.r(11,19,8,2,'k1'); return l
@obj
def tobogan(): l=L(48,40); l.poli([(14,4),(20,4),(44,34),(40,38),(34,36)],'#e0702c'); l.ln(15,4,42,36,'#f59a55'); l.r(4,2,13,4,'#2f6fb5'); l.vl(5,4,35,'#2f6fb5'); l.vl(15,4,35,'#2f6fb5'); [l.hl(5,y,10,'#6aa0d8') for y in range(10,38,5)]; l.borde(); return l
@obj
def podado():            # morera podada en muñón: tronco gordo y puños
    l=L(40,46); l.r(17,16,7,28,'#6f6152'); l.vl(17,16,28,'#8d7d6a'); l.vl(23,16,28,'#4a3f36')
    for x,y in((6,8),(14,3),(24,2),(34,7),(30,14),(9,15)): l.ln(20,20,x,y,'#6f6152'); l.ln(21,20,x+1,y,'#4a3f36'); l.el(x,y,3,2.5,'#5a4d42'); [l.ln(x,y,x+a,y-4,'#4a3f36') for a in(-2,0,2)]
    sombra_suelo(l,14,44,14); return l
@obj
def arbol_oscuro():      # hoja perenne, casi negra
    l=L(52,62); l.r(24,40,5,20,'#4a382c'); R=random.Random(3); l.el(26,24,23,21,'#1c3326'); [l.el(26+R.uniform(-19,19),24+R.uniform(-17,17),3.4,2.6,R.choice(['#24452f','#2f5538','#183022','#3a6343'])) for _ in range(110)]; sombra_suelo(l,16,60,22); return l
@obj
def arbusto_bola(): l=L(28,28); l.el(14,13,13,12,'#1f3a28'); R=random.Random(4); [l.p(14+round(R.gauss(0,6)),12+round(R.gauss(0,5)),R.choice(['#2f5538','#3f6b42'])) for _ in range(140)]; sombra_suelo(l,5,26,18); return l
