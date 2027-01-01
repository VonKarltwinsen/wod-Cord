"""El portal de la mancomunidad, como en los vídeos de carlos: mármol crema, granito gris, latón y madera barnizada.
Lo que empieza por «tx_» es material para la primera persona (32 puntos por casilla); el resto, lo que se ve desde arriba.
Ni nombres en los buzones ni en el tablón: los de verdad no salen en el juego."""
import random,math
from lienzo import *
from arte_objetos import obj,O
def mez(a,b,t): a,b=C(a),C(b); return tuple(round(a[i]+(b[i]-a[i])*t) for i in range(3))+(255,)
CREMA=('#c29a63','#dab17c','#e9d3b2','#f3e5cd'); GRAN=('#787d84','#8b9097','#9ca1a7','#adb1b6'); CHOCO=('#2a1712','#43271d','#5b382a','#7a4f3b'); LATON=('#7c5a1e','#b98a33','#e2b955','#fbe6a0')
MIEL=('#5f2f17','#8a4a22','#a8612e','#c5803f'); TEJA=('#6e2f1e','#96432a','#b25535','#c96e48'); ACERO=('#70767c','#979da2','#b9bec1','#dde1e1')
def granito(l,x,y,w,h,sem=3):
    l.r(x,y,w,h,GRAN[2]); l.ruido(x,y,w,h,GRAN[1],.28,sem); l.ruido(x,y,w,h,GRAN[0],.12,sem+1); l.ruido(x,y,w,h,GRAN[3],.16,sem+2)
def piedra(l,w,h,base,osc,cla,sem):
    """Piedra crema de placas grandes: aguas tendidas muy finas y algún poro."""
    R=random.Random(sem); f=[(R.uniform(.02,.07),R.uniform(.12,.3),R.uniform(0,6.3)) for _ in range(4)]
    for j in range(h):
        g=R.uniform(-.12,.12)
        for i in range(w):
            t=sum(math.sin(i*a+j*b+c) for a,b,c in f)/7+.5+g; l.p(i,j,mez(base,cla if t>.5 else osc,min(1,abs(t-.5)*.8)))
    for _ in range(5): a,b=R.randrange(w),R.randrange(h); l.r(a,b,R.choice((1,1,2)),1,mez(base,osc,.9))
# --- materiales de la primera persona ---
for v in range(3):
    def _b(v=v): l=L(64,40); piedra(l,64,40,CREMA[1],CREMA[0],'#e6c592',11+v); l.vl(63,0,40,mez(CREMA[0],'#000000',.08)); return l
    def _c(v=v): l=L(64,40); piedra(l,64,40,CREMA[2],'#dcc09a',CREMA[3],21+v); l.vl(63,0,40,'#d3b88f'); return l
    O[f'tx_marmol_bajo{v}']=_b; O[f'tx_marmol_alto{v}']=_c
@obj
def tx_granito(): l=L(32,32); granito(l,0,0,32,32); return l
@obj
def tx_suelo():          # losas blancas a la palma, de 40 x 80 cm
    l=L(64,64); R=random.Random(5); tono={}
    for y in range(64):
        for x in range(64):
            i,j=x//16,y//16; k=(i-j)%4; q=((i-(k&1))%4,j,'h') if k<2 else (i,(j-(3-k))%4,'v')
            if q not in tono: tono[q]=(R.uniform(0,.5),R.randrange(999))
            l.p(x,y,mez('#efece6','#d8d6d1',tono[q][0]))
    for q,(t,s) in tono.items():
        i,j,o=q; w,h=(32,16) if o=='h' else (16,32); r=random.Random(s)
        for _ in range(7):                                # aguas grises a lo largo de la losa
            a,b=r.randrange(-6,32),r.randrange(16); d=r.choice((-1,1)); f=r.uniform(.15,.5)
            for _ in range(r.randint(8,26)):
                a+=1; b+=d*(r.random()<.28); q,s=(a,b) if o=='h' else (b,a)
                if 0<=q<w and 0<=s<h: u,z=(i*16+q)%64,(j*16+s)%64; l.p(u,z,mez(l.g(u,z),'#878a8e',f))
        for a in range(w): u=(i*16+a)%64; l.p(u,(j*16+h-1)%64,mez(l.g(u,(j*16+h-1)%64),'#77797c',.45))
        for b in range(h): z=(j*16+b)%64; l.p((i*16+w-1)%64,z,mez(l.g((i*16+w-1)%64,z),'#77797c',.45))
    return l
@obj
def tx_miel():
    l=L(32,64,MIEL[2]); R=random.Random(8)
    for x in range(32):
        c=R.random(); [l.p(x,y,mez(MIEL[2],MIEL[1] if c<.5 else MIEL[3],abs(c-.5)*(.6+.25*math.sin(y*.07+x)))) for y in range(64)]
    return l
@obj
def tx_corcho():         # sin una sola palabra legible: los avisos los cuenta quien lo mira
    l=L(56,40); l.r(0,0,56,40,'#b88d58'); l.ruido(0,0,56,40,'#9c7342',.25,1); l.ruido(0,0,56,40,'#d0a873',.15,2)
    for x,y,w,h,c,n in((4,4,15,21,'#f2efe6',6),(22,3,14,10,'#f6e27a',2),(22,17,18,13,'#eef0f0',4),(42,5,11,15,'#dfe8ef',4),(44,24,8,10,'#f0b6a0',2),(6,29,12,8,'#f2efe6',2)):
        l.r(x+1,y+1,w,h,'#7d5a33'); l.r(x,y,w,h,c); [l.hl(x+2,y+3+k*3,w-4-(k*5)%4,'#8a8d92') for k in range(n) if 3+k*3<h-1]; l.p(x+w//2,y+1,'#c8302f')
    return l
def tras(cristal,noche):
    """Lo que se adivina al otro lado del cristal: la calle, al norte, o el patio, al sur."""
    l=L(56,72)
    for y in range(72):
        t=y/71
        if cristal=='calle': c=mez('#c4d8ea','#93a9c0',t) if not noche else mez('#141a30','#232a44',t)
        else: c=mez('#e9f0dc','#b6c49a',t) if not noche else mez('#10182a','#1b2438',t)
        l.hl(0,y,56,c)
    if cristal=='calle':                                # el muro de enfrente, los coches en línea y la acera
        g=(lambda c:c) if not noche else (lambda c:mez(c,'#101425',.72))
        l.r(0,14,56,24,g('#e3e2e4')); l.hl(0,14,56,g('#c4c2c8')); l.r(0,22,56,4,g('#b9b7ae')); l.r(0,34,56,4,g('#c9b8a8')); l.r(0,38,56,34,g('#8d97a6'))      # en el vídeo, el muro de enfrente casi quema
        for x,c in((1,'#e9eaee'),(32,'#b4363c')): l.r(x,38,22,6,g(c)); l.poli([(x+4,38),(x+7,34),(x+16,34),(x+20,38)],g('#56616f')); l.el(x+5,44,2,2,g('#22252e')); l.el(x+17,44,2,2,g('#22252e'))
        for x,c in((0,'#3c4654'),(40,'#2f3947')): l.r(x,49,16,12,g(c)); l.r(x+2,50,12,4,g('#7f8b99')); l.el(x+3+(x>0)*9,60,3,3,g('#14161c'))      # los de esta acera
        l.r(0,62,56,10,g('#aab4c2')); [l.hl(0,y,56,g('#93a0b2')) for y in(64,68)]
        if noche: l.el(44,12,3,3,'#ffd79a'); l.ruido(34,6,20,16,'#6a5c52',.2,3)
    else:                                                # el seto, los árboles y un trozo de jardinera
        g=(lambda c:c) if not noche else (lambda c:mez(c,'#0c1220',.68))
        R=random.Random(4); l.r(18,0,28,46,g('#8fae55')); [l.el(R.randrange(18,46),R.randrange(0,44),R.choice((1,2)),R.choice((2,3)),g(R.choice(('#a3bf62','#b9cf7a','#7c9f48','#98b75a')))) for _ in range(130)]; [l.el(R.choice((R.randrange(0,18),R.randrange(46,56))),R.randrange(4,34),2,2,g(R.choice(('#a9bd8c','#93ab78','#bccba2')))) for _ in range(38)]; l.r(0,40,56,6,g('#5d8444')); l.r(0,46,56,9,g('#e9e2d2')); l.r(0,55,56,17,g('#cfb58c')); [l.hl(0,y,56,g('#b89c74')) for y in(58,63,69)]
        if noche: l.el(12,22,3,3,'#ffe9b0'); l.ruido(4,14,18,18,'#6f6a44',.25,8)
    return l
for q in('calle','patio'):
    for n in(0,1): O[f'tx_{q}{n}']=lambda q=q,n=n:tras(q,n)
# --- desde arriba ---
@obj
def puerta_calle():      # la del portal: dos hojas marrones con barrotes y casquillos de latón
    l=L(44,40); l.r(0,0,44,40,CHOCO[0]); l.r(1,1,42,39,CHOCO[1]); l.hl(1,1,42,CHOCO[3])
    for x in(3,23):
        l.r(x,3,18,36,'#5c7893'); l.r(x,3,18,12,'#7d99b2'); [l.vl(x+k,3,36,CHOCO[1]) for k in(0,4,8,13,17)]; [l.p(x+k,y,LATON[2]) for k in(4,8,13) for y in(4,11,18,25,31,37)]; l.r(x,20,18,4,CHOCO[2]); l.hl(x,20,18,CHOCO[3]); l.r(x,38,18,2,CHOCO[2])
    l.r(21,3,2,36,CHOCO[0]); l.r(17,20,3,4,LATON[1]); l.p(18,21,LATON[3]); return l
@obj
def puerta_miel():       # madera barnizada de dos cuarterones
    l=L(26,38); l.r(0,0,26,38,MIEL[0]); l.r(2,2,22,36,MIEL[2]); l.ruido(2,2,22,36,MIEL[1],.16,3); l.vl(2,2,36,MIEL[3])
    for y,h in((5,12),(20,14)): l.r(5,y,16,h,MIEL[1]); l.r(6,y+1,14,h-2,MIEL[3]); l.r(7,y+2,13,h-3,MIEL[2])
    l.r(21,18,2,6,LATON[1]); l.hl(19,20,3,LATON[3]); return l
@obj
def tablon_laton():
    l=L(30,22); l.r(0,0,30,22,LATON[1]); l.hl(0,0,30,LATON[3]); l.r(1,1,28,20,LATON[2]); l.r(2,2,26,18,'#b88d58'); l.ruido(2,2,26,18,'#9c7342',.2,2)
    for x,y,w,h,c in((4,4,7,11,'h3'),(13,4,7,5,'s3'),(13,11,8,6,'h3'),(22,5,5,8,'k5')): l.r(x,y,w,h,c); l.hl(x+1,y+3,w-2,'k3'); l.p(x+w//2,y,'r4')
    return l
@obj
def papelera_negra(): l=L(10,16); l.r(1,1,8,15,'n1'); l.vl(2,2,13,'k1'); l.hl(1,1,8,'k2'); l.hl(2,0,6,'n0'); return l
def lado(largo,c,luz,som,marcas=(),w=5):
    """Algo plano en una pared lateral, visto desde arriba: solo asoma el canto."""
    def f():
        h=largo*16; l=L(w,h); l.r(0,0,w,h,som); l.r(1,1,w-2,h-2,c); l.vl(1,1,h-2,luz)
        for y,k in marcas: l.hl(0,y,w,k)
        return l
    return f
O['buzones_lado']=lado(2,ACERO[2],ACERO[3],ACERO[0],[(8,ACERO[0]),(16,ACERO[0]),(24,ACERO[0])])
O['armario_lado']=lado(2,'#dcc49a','#f0dfbd','#8d7448',[(16,'#8d7448'),(8,'#b99f70'),(24,'#b99f70')],6)
O['miel_lado']=lado(1,MIEL[2],MIEL[3],MIEL[0],[(12,LATON[2])],4)
O['espejo_lado']=lado(3,'a4','k5',GRAN[0],[(0,GRAN[1]),(47,GRAN[1]),(14,'k5'),(30,'k5')],3)
O['concha_lado']=lado(1,LATON[2],LATON[3],LATON[0],w=4)
@obj
def ascensor_norte():    # mira a la calle: desde arriba se ven el umbral y la luz del indicador
    l=L(32,9); l.r(0,0,32,9,GRAN[0]); l.r(1,0,30,4,TEJA[2]); l.hl(1,0,30,TEJA[3]); l.vl(16,0,4,TEJA[0]); l.r(1,5,30,3,ACERO[2]); l.hl(1,6,30,ACERO[0]); l.r(3,1,3,2,'#5fa8ff'); return l
@obj
def jardinera_arena():
    l=L(14,20); l.r(1,2,12,18,'#a8906a'); l.r(2,3,10,15,'#cdb995'); l.r(3,4,8,13,'#3a281c')
    R=random.Random(4)
    for cy in(7,14):
        for _ in range(26): a=R.uniform(0,6.3); d=R.uniform(0,6.5); x,y=7+math.cos(a)*d*.9,cy+math.sin(a)*d; l.ln(7,cy,round(x),round(y),R.choice(('g2','g3','g2','g4')))
    return l
@obj
def escalera_portal():   # vista desde arriba: tramo corto al oeste, descansillo y tramo largo pegado al sur
    l=L(64,34); l.r(0,0,64,34,GRAN[1])
    for i in range(5): x=46-i*6; l.r(x-6,1,6,15,mez(GRAN[2],GRAN[3],i/5)); l.vl(x-1,1,15,GRAN[0])
    l.r(1,1,15,32,GRAN[3]); l.ruido(1,1,15,32,GRAN[2],.3,2)
    for i in range(8): x=16+i*6; l.r(x,18,6,15,mez(GRAN[3],'#ffffff',i/9)); l.vl(x,18,15,GRAN[1])
    l.r(16,16,48,2,MIEL[2]); l.hl(16,16,48,MIEL[3]); l.vl(46,0,17,MIEL[2]); l.hl(16,0,31,MIEL[2]); return l
@obj
def planta_alta():       # de hojas largas, en un cuenco
    l=L(20,40); R=random.Random(9)
    for k in range(22): a=R.uniform(-1.1,1.1); h=R.randint(16,30); l.ln(10,30,round(10+math.sin(a)*h*.55),round(30-math.cos(a)*h),R.choice(('g2','g3','g3','g4')))
    l.el(9.5,35,7,4,'#8d8a84'); l.hl(4,32,12,'#c4c0b8'); return l
@obj
def puerta_norte():      # una puerta en la pared de abajo: se ve el umbral
    l=L(32,8); l.r(0,0,32,8,GRAN[1]); l.ruido(0,0,32,8,GRAN[2],.3,3); l.r(1,3,30,5,CHOCO[1]); l.hl(1,3,30,CHOCO[3]); l.vl(16,3,5,CHOCO[0]); return l
@obj
def extintor_norte(): l=L(8,6); l.r(1,1,6,4,'r3'); l.hl(1,1,6,'r5'); l.p(3,0,'n0'); return l
@obj
def marco_granito():     # el rectángulo de granito que dibuja el suelo de la entrada
    l=L(40,40); [granito(l,*q) for q in((0,0,40,3),(0,37,40,3),(0,0,3,40),(37,0,3,40))]; return l
@obj
def foco():            # luz empotrada en el techo
    l=L(6,6); l.el(2.5,2.5,2.4,2.4,GRAN[2]); l.el(2.5,2.5,1.3,1.3,'#fff6d8'); return l
@obj
def ojo_buey():          # ventana redonda partida por una barra
    l=L(20,20); l.el(9.5,9.5,9,9,'k3'); l.el(9.5,9.5,7.4,7.4,'a4'); l.hl(2,9,16,'k2'); l.hl(2,10,16,'k4'); return l
@obj
def hueco_escalera():    # la escalera cuadrada de las cocheras, alrededor de su hueco
    l=L(64,50); l.r(0,0,64,50,GRAN[1])
    for i in range(8): x=i*6+8; l.r(x,2,6,13,mez(GRAN[3],GRAN[0],i/9)); l.vl(x,2,13,GRAN[0]); l.r(x,35,6,13,mez('n2',GRAN[0],i/12)); l.vl(x,35,13,'n1')
    for i in range(4): y=15+i*5; l.r(50,y,13,5,mez(GRAN[0],'n2',i/5)); l.hl(50,y,13,'n1')
    l.r(10,15,38,20,'n0'); l.r(9,14,40,2,MIEL[2]); l.hl(9,14,40,MIEL[3]); l.vl(48,14,22,MIEL[2]); l.vl(9,14,22,MIEL[2]); l.hl(9,35,40,MIEL[1]); return l
if __name__=='__main__':
    from PIL import Image
    ns=[n for n in O if O[n].__module__==__name__]; x=y=al=0; W=Image.new('RGBA',(420,420),C('v1'))
    for n in ns:
        q=O[n]().im
        if x+q.width+3>420: x=0; y+=al+3; al=0
        W.alpha_composite(q,(x,y)); x+=q.width+3; al=max(al,q.height)
    W.crop((0,0,420,y+al)).resize((1260,(y+al)*3),0).save('/tmp/o.png'); print(len(ns),y+al)
