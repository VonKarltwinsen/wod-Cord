"""Fachadas copiadas de las fotos de carlos (Rafael Pérez de Guzmán y av. Lagartijo), con rótulos inventados.
Cada módulo mide 3 casillas de ancho: 2 de alto en las plantas de pisos y 3 en los bajos. «z» anota lo que se enciende de noche."""
import random
from lienzo import *
from arte_mobiliario import texto,ancho
from arte_calle import hueco,CRIS,piedra
R_=random.Random
ARENA=('#c4aa83','#d3bd98','#a98f6b','#806a4f'); TEJA=('#b27a54','#c48d66','#96613f','#6f452f')
NAR=('#b5673f','#c67b50','#96502f','#6d3722'); OSC=('#7c4636','#8f5644','#633528','#452319')
def liso(l,c,x=0,y=0,w=None,h=None,sem=1):
    w=w or l.w; h=h or l.h; l.r(x,y,w,h,c[0]); l.ruido(x,y,w,h,c[1],.06,sem); l.ruido(x,y,w,h,c[2],.06,sem+1)
def ladrillo(l,c,x=0,y=0,w=None,h=None,sem=1):
    w=w or l.w; h=h or l.h; R=R_(sem); l.r(x,y,w,h,c[0])
    for j in range(0,h,4):
        l.hl(x,y+j+3,w,c[2])
        for i in range(0,w,8): l.vl(x+(i+(4 if j//4%2 else 0))%w,y+j,3,c[2])
        for _ in range(max(1,w//10)): l.hl(x+R.randrange(max(1,w-4)),y+j+R.randrange(3),4,c[1])
def apaga(z,x,y,w,h): z.r(x,y,w,h,(0,0,0,0))
def reja(l,z,x,y,w,h,c='#e6e2d6',paso=3):
    for k in range(x,x+w,paso): l.vl(k,y,h,c); apaga(z,k,y,1,h)
    for yy in(y,y+h-1): l.hl(x,yy,w,c); apaga(z,x,yy,w,1)
def aparato(l,z,x,y): l.r(x,y,11,8,'n1'); l.r(x,y,10,7,'#d9d7cf'); l.el(x+4,y+3,3,3,'#8d9194'); l.el(x+4,y+3,1,1,'#55585c'); l.vl(x+8,y+1,5,'#a9a9a4'); apaga(z,x,y,11,8)
def toldo(l,z,x,y,w,h,a,b):
    for k in range(w): l.vl(x+k,y,h+(1 if k%6 in(2,3) else 0),a if (k//4)%2 else b)
    l.hl(x,y,w,'n2'); l.hl(x,y+h-3,w,(20,10,10,70)); apaga(z,x,y,w,h+2)
ESTILOS={'albero':('ventana','balcon','azul','ciega','corrida'),'naranja':('ventana','balcon','ciega'),'oscuro':('ventana','balcon','ciega')}
def muro(est,l,sem):
    if est=='albero': liso(l,ARENA,sem=sem)
    else: ladrillo(l,NAR if est=='naranja' else OSC,sem=sem)
def modulo(est,tipo,v):
    l=L(48,32); z=L(48,32); c={'albero':ARENA,'naranja':NAR,'oscuro':OSC}[est]; muro(est,l,v*5+len(tipo))
    if est=='albero':
        if tipo=='ventana':                            # paños teja de suelo a techo a los lados de la ventana
            for x in(4,35): liso(l,TEJA,x,0,9,32,sem=x+v); l.vl(x,0,32,TEJA[2]); l.vl(x+8,0,32,TEJA[2])
            hueco(l,14,5,20,19,[3,10,18][v],z if v<2 else None); l.r(12,25,24,2,ARENA[1]); l.hl(12,27,24,ARENA[3])
            if v==1: aparato(l,z,36,19)
        if tipo in('balcon','azul','corrida'):
            hueco(l,8,1,32,26,[0,9,15][v],z)
            if tipo!='corrida' and v==1: toldo(l,z,3,0,42,10,'#4d6b4a','#c9bfa0') if tipo=='azul' else toldo(l,z,3,0,42,10,'#7d4a30','#cbb894')
            if tipo=='corrida' and v==2: [l.ln(x,2,x+4,24,'#ddd8cb') or l.ln(x+4,2,x,24,'#ddd8cb') for x in range(9,38,5)]; apaga(z,8,1,32,26)
            a,b,d=('#2f4a86','#4a6bb0','#1d2f58') if tipo=='azul' else ('#5d3a2a','#7c5340','#38211a')
            x0,w=(0,48) if tipo=='corrida' else (2,44)
            l.r(x0,16,w,12,'#77858a' if tipo!='azul' else d); apaga(z,x0,14,w,18)
            if tipo=='corrida': l.trama(x0,17,w,10,'#687579',2); [l.ln(x,26,x+6,18,'#93a1a4') for x in(4,20,36)]
            elif tipo=='balcon':
                for x in range(x0+1,x0+w,3): l.vl(x,16,12,a)
            else:
                for x in range(x0+1,x0+w,3): l.vl(x,16,12,a); l.vl(x+1,16,12,d)
            l.r(x0,14,w,2,a); l.hl(x0,14,w,b); l.r(x0,27,w,2,a); [l.r(x,14,2,15,a) for x in(x0,x0+w//2,x0+w-2)]
            l.r(0,29,48,3,ARENA[1]); l.hl(0,31,48,ARENA[3]); l.hl(x0,30,w,ARENA[2])
            if v==0 and tipo!='corrida': l.r(30,15,9,7,'#b9443e'); l.r(22,15,6,6,'#d9d3c4')
            if v==2 and tipo=='azul': [l.el(x,13,3,2,q) for x,q in((6,'g3'),(13,'g2'),(40,'g3'))]; l.p(6,12,'r4'); l.p(40,11,'r4'); l.r(3,14,42,3,'#9c5236')
            if v==1 and tipo=='corrida': [l.el(x,6,2.4,2.4,'#e8e2d2') or l.p(x,6,'#4a6bb0') for x in(3,44)]      # platos en la pared
        if tipo=='ciega':
            if v==0: l.vl(23,0,32,ARENA[2]); l.vl(24,0,32,ARENA[1]); l.vl(25,0,32,ARENA[3]); l.hl(22,12,5,ARENA[3])
            if v==1: hueco(l,17,8,13,11,0,z)
            if v==2: liso(l,TEJA,16,0,16,32,sem=4); hueco(l,18,6,12,18,12,z)
    else:
        bl=('#dcd5c6','#efe9dc','#b9b1a1','#8c8577')
        if tipo=='ventana':
            hueco(l,12,5,23,18,[3,8,18][v],z if v<2 else None); l.r(10,24,27,2,bl[0] if est=='naranja' else c[1]); l.hl(10,26,27,c[3])
            if v!=2: aparato(l,z,36 if v==0 else 1,17)
        if tipo=='balcon':
            hueco(l,6,1,36,26,[0,10,14][v],z); apaga(z,0,14,48,18)
            if est=='naranja': l.r(0,14,48,15,bl[0]); l.hl(0,14,48,bl[1]); l.hl(0,15,48,bl[1]); l.ruido(0,16,48,12,bl[2],.07,v); l.r(0,28,48,3,bl[2]); l.hl(0,31,48,bl[3]); l.vl(0,14,17,bl[2]); l.vl(47,14,17,bl[3])
            else:
                l.hl(1,14,46,'n0'); [l.vl(x,14,14,'#241a1c') for x in range(1,47,3)]; l.hl(1,28,46,'n0'); l.r(0,29,48,3,c[1]); l.hl(0,31,48,c[3])
            if v==1: toldo(l,z,2,0,44,11,'#6b3a26','#d6c6a6')
            if v==2: aparato(l,z,34,5); l.r(6,12,7,8,'#a5433a'); l.r(15,13,5,6,'#5b7fa3')
        if tipo=='ciega':
            if est=='naranja': l.r(10,0,28,32,bl[0]); l.ruido(10,0,28,32,bl[2],.05,v); l.vl(10,0,32,bl[1]); l.vl(37,0,32,bl[3])
            if v<2: hueco(l,18,8,12,12,[0,5][v],z)
            if v==2: l.vl(24,0,32,c[3]); l.vl(23,0,32,c[1])
        if tipo!='balcon': l.hl(0,31,48,c[2])
    return l,z
def cornisa(est):
    l=L(16,16); c={'albero':ARENA,'naranja':NAR,'oscuro':OSC}[est]; muro(est,l,3); a='#ded3bb' if est!='oscuro' else c[1]
    l.r(0,0,16,6,a); l.hl(0,0,16,'#efe7d3'); l.hl(0,5,16,c[2]); l.hl(0,6,16,c[3]); return l
# --- bajos ---
class B:
    """Un local de n módulos. El suelo cae en y=47."""
    def __init__(s,n,fondo,sem=1,zoc=None,lad=False):
        s.l=L(48*n,48); s.z=L(48*n,48); s.w=48*n
        if fondo=='piedra':
            for k in range(n): t=L(48,48); piedra(t,sem=8+k); s.l.pega(t,k*48,0)
        elif fondo=='marron':
            l=s.l; R=R_(sem); l.r(0,0,s.w,48,'#4a2d25')
            for y in range(0,48,12):
                for x in range(0,s.w,12): l.r(x,y,11,11,R.choice(['#4f3027','#573529','#44281f','#5d3a2c'])); 
            l.ruido(0,0,s.w,48,'#6b4534',.08,sem)
        else: liso(s.l,fondo if isinstance(fondo,tuple) else (fondo,)*3,sem=sem)
        if zoc: s.l.r(0,38,s.w,10,zoc); s.l.ruido(0,38,s.w,10,'k2',.08,2)
    def cristal(s,x,y,w,h,marco='k4',sem=1,dentro=True):
        l=s.l; l.r(x-1,y-1,w+2,h+2,marco); l.r(x,y,w,h,CRIS); R=R_(sem)
        if dentro:
            for _ in range(w//7): a=R.randrange(x,x+w-4); b=R.randint(4,11); l.r(a,y+h-b,R.randint(3,6),b,R.choice(['#3b4a58','#4d4450','#54605c','#3a3540']))
        for a in range(x+3,x+w-8,18): l.ln(a,y+h-3,a+min(10,w//3),y+2,'#45596b'); l.ln(a+2,y+h-3,a+2+min(10,w//3),y+2,'#3a4d5f')
        s.z.r(x,y,w,h,'#ffffff')
    def puerta(s,x,marco='k4',w=18,y=14): s.cristal(x,y,w,47-y,marco,x); s.l.vl(x+w//2,y,47-y,marco); s.l.r(x+w//2+2,30,1,6,'k5'); apaga(s.z,x+w//2,y,1,47-y)
    def cierre(s,x,y,w,c=('k4','k5','k2')):
        s.l.r(x-1,y-1,w+2,49-y,'n0'); s.l.r(x,y,w,47-y,c[0])
        for j in range(y,47,3): s.l.hl(x,j,w,c[1]); s.l.hl(x,j+2,w,c[2])
    def rejilla(s,x,y,w,h,c='k3'):
        s.l.r(x-1,y-1,w+2,h+2,'n0')
        for j in range(y,y+h,3): s.l.hl(x,j,w,c); s.l.hl(x,j+1,w,'k2')
    def rotulo(s,x,y,w,h,t,f,c,lz=True,esc=1,raya=None):
        a=ancho(t,esc)
        if a+8>w: x-=(a+8-w)//2; w=a+8
        s.l.caja(x,y,w,h,f,borde='n1'); tx=x+(w-a)//2; texto(s.l,tx,y+(h-7*esc)//2+(0 if esc==1 else 2),t,c,esc)
        if raya: s.l.hl(x+2,y+h-2,w-4,raya)
        if lz:
            for j in range(y,y+h):
                for i in range(tx-1,tx+a+1):
                    if s.l.g(i,j)==C(c): s.z.p(i,j,'#ffffff')
    def fin(s): s.l.hl(0,0,s.w,ARENA[3]); s.l.hl(0,1,s.w,ARENA[1]); s.l.r(0,47,s.w,1,'w0'); return s.l,s.z
def portal(n):
    b=B(1,ARENA,n); l,z=b.l,b.z
    for y in range(8,47,7): l.hl(0,y,10,'#9a8260'); l.hl(38,y,10,'#9a8260')
    l.r(9,10,30,37,'#3a2018'); l.r(11,13,26,34,CRIS); z.r(11,13,26,34,'#ffffff')
    for x in range(11,37,4): l.vl(x,13,34,'#6b3a26'); l.vl(x+1,13,34,'#4a2519'); apaga(z,x,13,2,34)
    for y in(13,20,33,45): l.r(11,y,26,2,'#6b3a26'); apaga(z,11,y,26,2)
    l.vl(23,13,34,'#2a150f'); l.vl(24,13,34,'#2a150f'); l.r(25,30,2,4,'s3'); l.caja(40,20,6,11,'k4'); [l.p(42+i%2,22+i,'k1') for i in range(7)]; l.caja(2,20,6,9,ARENA[2],borde=ARENA[3])
    t=str(n) if n else ''; t and texto(l,24-ancho(t)//2,3,t,'#4a3524'); l.r(9,46,30,2,'w3'); return b.fin()
def ojo():
    b=B(1,ARENA,4); l,z=b.l,b.z
    for y in range(30,47,7): l.hl(0,y,48,'#9a8260')
    l.el(24,20,9,9,'#a98f6b'); l.el(24,20,7.5,7.5,'#e4ddcc'); l.el(24,20,5.5,5.5,CRIS); l.r(18,19,13,2,'#e4ddcc'); z.el(24,20,5.5,5.5,'#ffffff'); apaga(z,18,19,13,2); return b.fin()
def cafe():
    b=B(3,('#8d5240','#a0614c','#6f3d2f')); l=b.l
    for x in(0,46,94,140): l.r(x,0,5,48,'#a5664f'); l.vl(x+4,0,48,'#5d3226'); [l.hl(x,y,5,'#6f3d2f') for y in range(9,48,10)]
    b.rotulo(4,1,92,13,'LA TAHONA','#2b1a16','#f0e4cc',esc=1); b.rotulo(97,1,44,13,'CAFÉ','#2b1a16','#f0e4cc'); b.cristal(6,16,38,26,'#2b1a16',3); l.hl(8,38,34,'#c48d4e'); [l.el(x,36,2,1.4,'#d9a050') for x in range(10,42,6)]; [l.hl(10,y,16+y%5,'#c9c2a4') for y in(20,23,26)]
    b.cristal(53,16,18,31,'#2b1a16',5); b.puerta(74,'#2b1a16',18,16); b.cierre(100,16,38); return b.fin()
def agencia():
    b=B(6,'marron',3)
    b.rejilla(12,26,28,20); b.rejilla(250,26,28,20,'#8a6a5a')
    b.rotulo(52,2,40,13,'DISEÑO','#26343a','#dfe8e8'); b.puerta(60,'#1b1d26',26,16); b.rotulo(98,2,72,13,'IDEAS DIGITALES','#26343a','#8fd6dc'); b.cristal(100,17,68,29,'#1b1d26',9)
    l=b.l; l.r(101,33,66,13,'#dfe3e3'); texto(l,104,36,'EL FUTURO','#26343a'); l.el(156,32,8,8,'#e9eef0'); l.el(157,32,5,5,'#27424e'); l.r(150,39,14,7,'#cdd6da'); b.z.r(101,33,66,13,'#ffffff')
    b.rotulo(174,2,34,13,'PIX','#e6e6e2','#26343a',False); b.puerta(178,'#e9e9e4',26,16); b.rotulo(212,2,34,13,'WEB','#26343a','#8fd6dc'); b.cristal(216,16,24,30,'k5',4); return b.fin()
def rejas():
    b=B(2,('#e0ddd4','#ebe8df','#cbc8be'),2,'#7f8a92')
    for x in(8,54): b.cristal(x,12,34,24,'#b9b6ac',x,False); reja(b.l,b.z,x-1,11,36,27,'#f1efe8',4)
    return b.fin()
def clinica():
    b=B(2,('#bdb6ab','#c9c3b8','#a59e93')); b.rotulo(14,2,68,12,'CONSULTA DENTAL','#1b2436','#e8ecf0'); b.cierre(8,18,42,('#8a7f74','#a0958a','#5f564d')); b.l.r(60,16,26,5,'#8a7f74'); b.cristal(60,22,26,25,'k5',3); b.l.vl(73,22,25,'k5'); b.l.r(53,24,5,6,'#5b7fa3'); return b.fin()
def fisio():
    b=B(2,('#e4e1d8','#efece3','#cfccc2'),3,'#6f8796'); l=b.l; b.rejilla(4,3,22,7,'#1f6e70'); texto(l,36,4,'FISIOTERAPIA','#26343a'); b.cierre(6,14,24,('#2b8a8c','#3fa5a5','#1a5c60'))
    b.cristal(44,15,46,26,'#8fa3a8',2,False); l.el(67,28,15,10,'#1f9486'); [l.ln(60+i*4,30,56+i*6,21,'#d9efe6') for i in range(5)]; l.r(60,30,16,4,'#d9efe6'); return b.fin()
def tinta():
    b=B(2,('#e6e3da','#f0ede5','#d0cdc4')); l=b.l; b.rotulo(22,1,54,12,'TINTA NEGRA','#1a1222','#d07ae0')
    for x,w in((4,16),(26,38),(72,18)): b.cristal(x,16,w,30 if w!=38 else 24,'#5b2a78',x); l.vl(x-2,15,32,'#7a3a9c')
    cx=45; l.el(cx,27,7,7,'#9a5ab0'); l.el(cx,27,5.4,5.4,CRIS); [l.ln(cx-7+a,27-7+c,cx+7-a,27+7-c,'#9a5ab0') for a,c in((0,7),(7,0),(2,2))]; l.ln(cx-5,32,cx+5,22,'#9a5ab0'); return b.fin()
def zapatos():
    b=B(4,('#cfc4ae','#dbd1bc','#b5a98f')); l=b.l; b.rejilla(4,3,40,13,'k4'); l.r(3,18,44,29,'#f0eee6'); [texto(l,7+i*8,25,t,q) for i,(t,q) in enumerate(zip('PISA',('#3f9a50','#3a7fc0','#e0a030','#d8503f')))]; [texto(l,12+i*8,34,t,q) for i,(t,q) in enumerate(zip('PIES',('#d8503f','#e0a030','#3a7fc0','#3f9a50')))]
    l.el(41,24,2,2,'#e0b090'); l.ln(41,26,41,32,'#8a63b0')
    for x,w in((52,62),(120,66)):
        b.cristal(x,4,w,42,'#8f979a',x,False); l.r(x,16,w,1,'#8f979a')
        for y in(30,38): l.r(x+2,y+5,w-4,2,'#e6e4de'); [l.r(a,y+2,5,3,q) or l.r(a+3,y,2,3,q) for a,q in zip(range(x+4,x+w-8,8),('#d8503f','#3a7fc0','#e6e4de','#e0a030','#8a63b0','#3f9a50','#d6548c','#3a7fc0'))]
    return b.fin()
def bar():
    b=B(3,('#d9c3a0','#e3d0b0','#c2aa84'),1,'#b8582e'); l=b.l; toldo(l,b.z,4,12,86,7,'#a8501f','#e2cda4'); b.rotulo(14,1,62,11,'BAR LUCERO','#4a1f14','#ffb070'); b.cristal(6,20,50,20,'#5d3226',3); b.puerta(62,'#5d3226',24,20)
    [l.r(x,32,3,8,q) for x,q in zip(range(9,54,4),('#3f6b45','#c9a24a','#8a3a2a','#3f6b45','#b0b6b0','#c9a24a','#8a3a2a','#3f6b45','#c9a24a','#b0b6b0','#8a3a2a'))]; l.r(100,14,38,33,'#26343a'); l.r(102,16,34,31,'#2c4560'); l.r(104,20,30,10,'#3a5674'); l.r(104,33,30,12,'#3a5674'); l.r(131,31,2,4,'s3'); return b.fin()
def mural():
    b=B(1,('#c9a27e','#d5b08d','#b08a66')); b.cristal(4,8,40,36,'#4a3a2e',3,False); l=b.l; l.el(18,30,8,11,'#e6cfae'); l.el(32,26,6,9,'#c47a52'); l.ln(10,40,40,14,'#3f6b45'); l.ln(12,42,42,18,'#3f6b45'); return b.fin()
def ropa():
    b=B(3,('#ddd6c6','#e9e3d5','#c6bfae')); l=b.l; b.rotulo(40,1,64,11,'MODAS LOLA','#e9e3d5','#5d3a2a',False)
    for x in(4,52,100): b.cristal(x,18,40 if x!=52 else 18,28,'#6b5a4a',x,False); toldo(l,b.z,x-2,12,44,8,'#e9dfc4','#d9cba6')
    b.puerta(72,'#6b5a4a',20,20)
    for x in(12,26,110,124): l.r(x,28,7,12,{12:'#8a3a4a',26:'#3a5674',110:'#c9a24a',124:'#4d6b4a'}[x]); l.el(x+3,25,2,2,'#e0c0a0')
    return b.fin()
def farmacia():
    b=B(2,('#d5dcd4','#e2e8e0','#bcc6bc')); b.rotulo(20,1,56,12,'FARMACIA','#1f4a34','#7ef0a0'); l=b.l; b.cristal(5,16,50,26,'#e6ebe4',3); b.puerta(64,'#e6ebe4',24,16); l.r(26,20,5,15,'#4fb56a'); l.r(21,25,15,5,'#4fb56a'); return b.fin()
def naranja2():
    b=B(2,('#c9c2b6','#d6d0c5','#b0a99d')); l=b.l; b.rotulo(4,1,88,13,'MUÉVETE','#d9622b','#fbeedd'); b.cristal(4,16,54,30,'#3a3430',2); l.el(24,36,18,13,'#d9622b'); [l.hl(14,y,20,'#fbeedd') for y in(32,36,40)]; b.z.el(24,36,18,13,'#ffffff'); b.puerta(66,'#3a3430',22,16); return b.fin()
def toldoverde():
    b=B(2,('#d2c8b4','#dcd3c0','#bab09b')); l=b.l; b.cristal(5,16,26,28,'#b9b1a1',3,False); b.cristal(68,16,24,28,'#b9b1a1',5,False); l.r(36,14,27,33,CRIS); [l.ln(x,15,x+4,46,'#e6e2d6') or l.ln(x+4,15,x,46,'#e6e2d6') for x in range(37,60,5)]; toldo(l,b.z,2,6,92,9,'#4d6b4a','#d6cdb0'); return b.fin()
def turquesa():
    b=B(4,('#e9e8e2','#f2f1ec','#d6d5ce'),2,'#2ba39a'); l=b.l; b.rotulo(8,2,60,12,'HILOS ROSI','#e9e8e2','#1f8a86',False); b.cristal(8,16,40,21,'#e9e8e2',2); b.cierre(58,14,28); b.cristal(98,14,36,23,'#e9e8e2',6); b.cristal(144,14,36,23,'#e9e8e2',7)
    for x in(12,22,32,102,112,122,148,158,168): l.r(x,26,6,9,R_(x).choice(['#d6548c','#e0a030','#5b7fa3','#8a63b0','#d8503f'])); l.el(x+2.5,24,2,2,'#e0c0a0')
    return b.fin()
def oficina():
    b=B(3,('#5a5a5c','#68686a','#48484a')); b.rotulo(4,1,136,13,'SEGUROS LA ERMITA','#1d3f86','#e8ecf0'); [b.cristal(x,16,w,26,'#2b56b0',x,False) for x,w in((5,40),(74,64))]; b.puerta(50,'#2b56b0',18,16); l=b.l; l.r(96,22,18,14,'#e9e8e2'); l.r(99,25,12,6,'#3f9a50'); return b.fin()
def granate():
    b=B(2,('#e6e0d6','#f0ebe2','#cfc8bc'),2,'#7a2030'); b.rotulo(8,1,80,12,'BAR EL ANDÉN','#7a2030','#f0e0c0'); b.cristal(6,16,46,20,'#7a2030',4); b.puerta(64,'#7a2030',24,16); return b.fin()
def cerrado(v):
    b=B(1,[('#c9bda6','#d5cab4','#b1a58d'),('#b9683f','#c67b50','#96502f'),('#a8a198','#b5aea5','#938c83')][v]); b.cierre(4,12,40); l=b.l; l.r(4,8,40,4,'k2')
    if v==0: [l.ln(a,c,d,e,'#7a3a9c') or l.ln(a+1,c,d+1,e,'#a06ac0') for a,c,d,e in((8,38,14,18),(14,18,20,36),(20,36,27,20),(27,20,33,38),(33,38,40,16))]
    if v==1: l.ln(8,20,20,40,'#9cc4cf'); l.ln(20,40,38,18,'#9cc4cf'); l.hl(10,30,26,'#5b86a8'); l.ln(10,24,30,24,'#d8503f')
    if v==2: l.r(18,22,13,9,'#efece3'); l.hl(20,25,9,'#b9443e'); l.hl(20,28,6,'n0')
    return b.fin()
def rejabaja(v):                                       # vivienda en bajo: ventana enrejada
    b=B(1,NAR if v==0 else OSC,3); ladrillo(b.l,NAR if v==0 else OSC,sem=9); b.cristal(10,10,28,22,'#dcd5c6',3,False); reja(b.l,b.z,9,9,30,25,'#2a2426',4); aparato(b.l,b.z,36,34) if v==0 else None; b.l.r(0,40,48,7,'#8c8577'); return b.fin()
def mayores(v):                                        # centro de mayores de enfrente: bajo, gris y con lamas
    b=B(1,('#b7b2a6','#c3beb2','#a39e92'),v+5); l=b.l; l.r(0,2,48,3,'#d6d1c4'); l.r(0,16,48,9,'#3a3e44'); [l.vl(x,16,9,'#7d8288') for x in range(0,48,4)]; l.hl(0,15,48,'#8d887c'); l.hl(0,25,48,'#d0cbbf'); [l.vl(x,26,22,'#a8a397') for x in(0,24)]
    if v==1: l.ln(10,40,16,32,'#7a3a9c'); l.ln(16,32,20,42,'#7a3a9c'); l.ln(24,32,24,42,'#7a3a9c'); l.ln(24,37,30,37,'#7a3a9c'); l.ln(31,32,31,42,'#7a3a9c')
    if v==2: l.r(10,28,28,20,'#2c3a46'); l.r(12,30,24,18,CRIS); l.vl(24,30,18,'#9aa0a6'); b.z.r(13,31,10,16,'#ffffff'); texto(l,24-ancho('MAYOR')//2,7,'MAYOR','#4a4640')
    return b.fin()
BAJOS=dict(cafe=cafe,agencia=agencia,rejas=rejas,clinica=clinica,fisio=fisio,tinta=tinta,zapatos=zapatos,bar=bar,mural=mural,ropa=ropa,farmacia=farmacia,muevete=naranja2,toldoverde=toldoverde,turquesa=turquesa,oficina=oficina,granate=granate,ojo=ojo)
for n in(0,1,3,5,7,9): BAJOS[f'portal{n}']=(lambda n=n:portal(n))
for v in range(3): BAJOS[f'cerrado{v}']=(lambda v=v:cerrado(v)); BAJOS[f'mayores{v}']=(lambda v=v:mayores(v))
for v in range(2): BAJOS[f'rejabaja{v}']=(lambda v=v:rejabaja(v))
def casillas(trocea,luz):
    """Devuelve [(nombre, dibujo)]. Los locales se cortan en módulos: bajo/<local>/<k>."""
    it=[]
    for est,tipos in ESTILOS.items():
        it.append((f'fachada/{est}/cornisa',cornisa(est)))
        for t in tipos:
            for v in range(3):
                l,z=modulo(est,t,v); it+=trocea(f'fachada/{est}/{t}/{v}',l)
                for c in('calida','blanca','tele'):
                    q=luz(z,c)
                    if q: it+=trocea(f'luz/{est}/{t}/{v}/{c}',q)
    for n,f in BAJOS.items():
        l,z=f(); q=luz(z,'blanca' if n.startswith('portal') else 'calida')
        for k in range(l.w//48):
            for img,pre in((l,'bajo'),(q,'luz/bajo')):
                if img is None: continue
                t=L(48,48); t.pega(img.im.crop((k*48,0,k*48+48,48)),0,0); it+=trocea(f'{pre}/{n}/{k}'+('/calida' if pre!='bajo' else ''),t)
    return it
if __name__=='__main__':
    fil=[]; 
    for est,tt in ESTILOS.items(): fil.append([modulo(est,t,v)[0] for t in tt for v in range(3)])
    bb=[f()[0] for f in BAJOS.values()]; cur=[]; w=0
    for b in bb:
        if w+b.w>720: fil.append(cur); cur=[]; w=0
        cur.append(b); w+=b.w+4
    fil.append(cur); W=L(730,sum(max(x.h for x in f)+4 for f in fil),'n0'); y=0
    for f in fil:
        x=0
        for m in f: W.pega(m,x,y); x+=m.w+(0 if m.h==32 else 4)
        y+=max(q.h for q in f)+4
    W.im.resize((W.w*2,W.h*2),0).save('/tmp/c.png')
