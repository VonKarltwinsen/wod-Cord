"""Casillas de exterior: suelos de calle, tejados, fachadas por módulos y ventanas encendidas."""
import random
from lienzo import *
R_=random.Random
def recorte(l,x,y): t=L(16,16); t.pega(l.im.crop((x,y,x+16,y+16)),0,0); return t
# --- suelos ---
def asfalto(v):
    l=L(16,16,'q1'); l.ruido(0,0,16,16,'q0',.16,100+v); l.ruido(0,0,16,16,'q2',.12,120+v); l.ruido(0,0,16,16,'q3',.02,140+v)
    if v==1: l.ln(2,1,6,7,'q0'); l.ln(6,7,5,14,'q0'); l.ln(6,7,12,10,'q0')
    if v==2: l.r(3,4,9,7,'q0'); l.ruido(3,4,9,7,'q1',.3,7)
    return l
def cebra(v):       # bandas a lo largo del tráfico horizontal
    l=asfalto(0); l.r(0,3,16,8,'w3'); l.ruido(0,3,16,8,'w1',.16,v+3); l.ruido(0,3,16,8,'q2',.05,v+9); return l
def cebra_v(v):
    l=asfalto(0); l.r(3,0,8,16,'w3'); l.ruido(3,0,8,16,'w1',.16,v+3); l.ruido(3,0,8,16,'q2',.05,v+9); return l
def adoquin(v,a='l1',b='l2',c='l0'):   # aparcamiento: adoquín rojizo de la foto
    l=L(16,16,c); R=R_(v+30)
    for f in range(4):
        for k in range(-1,3):
            x=k*8+(4 if f%2 else 0); q=R.choice([a,a,b]); l.r(x,f*4,7,3,q); 
            if q==b: l.hl(x,f*4,7,'l3' if R.random()<.3 else b)
    l.ruido(0,0,16,16,c,.07,v); return l
def acera(v):       # baldosa gris de cuatro pastillas
    l=L(16,16,'w1'); R=R_(v+50)
    for x in(0,8):
        for y in(0,8):
            l.r(x,y,8,8,R.choice(['w1','w1','w1','w2'])); l.hl(x,y+7,8,'w0'); l.vl(x+7,y,8,'w0'); l.hl(x,y,7,'w2')
    l.ruido(0,0,16,16,'w0',.07,v+60)
    if v==1: l.r(8,0,7,7,'w2'); l.p(5,11,'w0')
    if v==2: l.ln(9,9,13,13,'w0'); l.p(10,10,'k3'); l.p(11,3,'w3')
    return l
def losa(v):        # pavimento claro del callejón
    l=L(16,16,'w2'); l.ruido(0,0,16,16,'w3',.12,v+70); l.ruido(0,0,16,16,'w1',.10,v+71); l.hl(0,15,16,'w1'); l.vl(15 if v!=1 else 7,0,16,'w1'); return l
def rojizo(v):      # franja central del callejón: espiga
    l=L(16,16,'c1'); R=R_(v+80)
    for y in range(16):
        for x in range(16):
            k=(x+y)%8; z=(x-y)%8
            l.p(x,y,'c0' if k==0 or (z==0 and k<4) else ('c2' if (x//4+y//4+v)%3==0 else 'c1'))
    l.ruido(0,0,16,16,'c0',.08,v); l.ruido(0,0,16,16,'c3',.03,v+4); return l
def rosa(v):        # acera ancha de Lagartijo: baldosa rosa y roja con hierba en las juntas
    l=L(16,16,'#a97068'); R=R_(v+55)
    for x in(0,8):
        for y in(0,8): l.r(x,y,7,7,R.choice(['#b57c72','#a86c63','#bd8a7e','#9c5f57'])); l.hl(x,y,7,'#c4948a')
    l.ruido(0,0,16,16,'#8a524b',.08,v+56)
    if v==2: [l.p(x,y,'g3') for x,y in((7,3),(7,4),(3,7),(4,7),(7,11),(12,15),(8,7))]
    return l
def patio(v):       # baldosa de barro del patio
    l=L(16,16,'#b99c84'); q=['#b99c84','#ad8f79','#c2a890']
    for x in(0,8):
        for y in(0,8): l.r(x,y,8,8,q[(x//8+y//8*2+v)%3]); l.hl(x,y+7,8,'#8f7565'); l.vl(x+7,y,8,'#8f7565')
    l.ruido(0,0,16,16,'#a08270',.10,v+90); return l
def cesped(v):
    l=L(16,16,'g2'); l.ruido(0,0,16,16,'g1',.22,v+100); l.ruido(0,0,16,16,'g3',.16,v+101); R=R_(v)
    for _ in range(5): x,y=R.randrange(16),R.randrange(14); l.vl(x,y,2,'g3')
    if v==1: l.p(4,5,'c2'); l.p(11,10,'s1'); l.p(12,10,'c2')     # hojas
    return l
def hierba(v):      # campo y solares: hierba seca de invierno, con calvas
    l=L(16,16,'#8a8450'); l.ruido(0,0,16,16,'#6f7440',.22,v+130); l.ruido(0,0,16,16,'#a89a62',.16,v+131); R=R_(v+9)
    for _ in range(6): x,y=R.randrange(16),R.randrange(13); l.vl(x,y,3,R.choice(['#5f6a3a','#b5a870']))
    return l
def balasto(v):     # piedra de la vía
    l=L(16,16,'#77716a'); l.ruido(0,0,16,16,'#5b564f',.3,v+140); l.ruido(0,0,16,16,'#98918a',.2,v+141)
    if v!=2: l.r(0,2+v*6,16,3,'#5a4636'); l.hl(0,5+v*6,16,'#3f3228')
    return l
def albero(v):
    l=L(16,16,'#c79a55'); l.ruido(0,0,16,16,'#b08344',.2,v+110); l.ruido(0,0,16,16,'#dcb673',.1,v+111); l.ruido(0,0,16,16,'b0',.02,v+112); return l
def pista(v):
    l=L(16,16,'#8fa08c'); l.ruido(0,0,16,16,'#7c8d7b',.18,v+115); l.ruido(0,0,16,16,'#a3b29d',.08,v+116); return l
def agua(f):        # cuatro fotogramas
    l=L(16,16,'t1'); R=R_(5)
    for k in range(7):
        x,y,n=R.randrange(16),R.randrange(16),R.randint(3,6); c='t2' if k%2 else 't0'
        for i in range(n): l.p((x+i+(f if k%2 else -f))%16,(y+(1 if (i+f)%4==0 else 0))%16,c)
    for k in range(2): x,y=R.randrange(16),R.randrange(16); [l.p((x+i+f)%16,y,'t3') for i in range(2 if f%2 else 3)]
    return l
def teja(v):
    l=L(16,16,'c1')
    for x in range(0,16,4):
        l.vl(x,0,16,'l0'); l.vl(x+1,0,16,'c2'); l.vl(x+2,0,16,'c1'); l.vl(x+3,0,16,'c1')
        for y in range((x//4%2)*3+1,16,6): l.hl(x+1,y,3,'c0'); l.p(x+1,y+1,'c3')
    l.ruido(0,0,16,16,'c0',.07,v+120); l.ruido(0,0,16,16,'c3',.03,v+121)
    if v==2: l.ruido(0,0,16,16,'g3',.05,v)
    return l
def caballete(v): l=teja(0); l.r(0,5,16,6,'c2'); l.hl(0,5,16,'c3'); l.hl(0,10,16,'c0'); [l.vl(x,5,6,'c0') for x in(0,8)]; return l
def caballete_v(v): l=teja(0); l.r(5,0,6,16,'c2'); l.vl(5,0,16,'c3'); l.vl(10,0,16,'c0'); [l.hl(5,y,6,'c0') for y in(0,8)]; return l
def cubierta(v):
    l=L(16,16,'w0'); l.ruido(0,0,16,16,'k3',.2,v+130); l.ruido(0,0,16,16,'w1',.12,v+131)
    if v==1: l.hl(0,8,16,'k2')
    return l
def rasilla(v):
    l=L(16,16,'c1')
    for y in range(0,16,4):
        l.hl(0,y+3,16,'c0'); l.vl((y//4%2)*8+3,y,4,'c0'); l.vl((y//4%2)*8+11 if y//4%2==0 else 3,y,4,'c0')
    l.ruido(0,0,16,16,'c2',.2,v+140); l.ruido(0,0,16,16,'k2',.05,v+141)
    if v==2: l.ruido(0,0,16,16,'g1',.09,v)
    return l
def placas(v):
    l=L(16,16,'a1'); l.hl(0,0,16,'k4'); l.hl(0,15,16,'k1'); [l.vl(x,1,14,'a2') for x in(0,5,10)]; [l.hl(0,y,16,'a0') for y in(5,10)]; l.ln(3,13,9,2,'a2'); l.vl(15,0,16,'k4'); return l
def hormigon(v):
    l=L(16,16,'k3'); l.ruido(0,0,16,16,'k2',.16,v+150); l.ruido(0,0,16,16,'k4',.06,v+151)
    if v==1: l.el(8,8,4,3,'k2'); l.el(8,8,2,1,'k1')
    if v==2: l.ln(0,4,9,7,'k1'); l.ln(9,7,15,13,'k1')
    return l
def raya(v): l=hormigon(0); l.r(0,0,3,16,'#b9a24a'); l.ruido(0,0,3,16,'k3',.25,4); return l
# --- paredes interiores nuevas ---
def pared_hormigon(v):
    l=L(16,32,'k3'); l.ruido(0,0,16,32,'k2',.10,v+160); l.ruido(0,0,16,32,'k4',.06,v+161); l.hl(0,10,16,'k2')
    for x in range(-4,16,8): l.poli([(x,26),(x+4,26),(x,32),(x-4,32)],'#b9a24a'); 
    l.r(0,31,16,1,'n0'); l.hl(0,25,16,'n1')
    for x in range(16):
        for y in range(26,31): 
            if (x+y)%8<4: l.p(x,y,'#a8923f')
            else: l.p(x,y,'k0')
    if v==1: l.ln(5,0,7,14,'k1'); l.ruido(3,8,7,14,'k2',.3,3)
    if v==2: l.ruido(0,12,16,12,'g1',.1,3)
    for y in range(4): l.trama(0,y,16,1,'n1',y+1)
    return l
def pared_cal(v):
    l=L(16,32,'b4'); l.ruido(0,0,16,32,'b3',.13,v+170); l.ruido(0,18,16,10,'w2',.14,v+171); l.r(0,0,16,3,'c2'); l.hl(0,0,16,'c3'); l.hl(0,2,16,'c0'); l.hl(0,3,16,'w1'); l.r(0,28,16,4,'w1'); l.hl(0,31,16,'n1')
    if v==1: l.poli([(3,12),(9,10),(12,17),(6,20)],'w2'); l.ruido(4,12,7,7,'c2',.2,3)
    if v==2: l.vl(11,4,18,'w2'); l.vl(12,8,20,'w1')
    return l
# --- bordillos: se ponen solos donde una acera toca la calzada ---
def bordillo(m):
    l=L(16,16)
    if m&1: l.r(0,0,16,2,'w3'); l.hl(0,2,16,'w0')
    if m&4: l.r(0,12,16,2,'w3'); l.r(0,14,16,2,'k2'); [l.p(x,12,'w1') or l.p(x,13,'w1') for x in(0,8)]
    if m&2: l.r(13,0,2,16,'w3'); l.vl(15,0,16,'k2')
    if m&8: l.r(1,0,2,16,'w3'); l.vl(0,0,16,'k2')
    return l
def orilla(m):      # borde de piscina sobre el agua
    l=L(16,16)
    if m&1: l.r(0,0,16,4,'w3'); l.hl(0,4,16,'w1'); l.r(0,5,16,3,'t0')
    if m&4: l.r(0,13,16,3,'w3'); l.hl(0,13,16,'b4')
    if m&2: l.r(13,0,3,16,'w3'); l.vl(13,0,16,'w1')
    if m&8: l.r(0,0,3,16,'w3'); l.vl(3,0,16,'w1')
    return l
def alero(m):       # remate claro del tejado sobre la calle o el patio
    l=L(16,16)
    if m&1: l.r(0,0,16,3,'b3'); l.hl(0,0,16,'b4'); l.hl(0,3,16,'c0')
    if m&4: l.r(0,12,16,4,'b2'); l.hl(0,12,16,'b4'); l.hl(0,15,16,'n1'); l.hl(0,11,16,'c0')
    if m&2: l.r(12,0,4,16,'b2'); l.vl(15,0,16,'n1'); l.vl(11,0,16,'c0')
    if m&8: l.r(0,0,4,16,'b3'); l.vl(0,0,16,'n1'); l.vl(4,0,16,'c0')
    return l
# --- fachadas: módulos de 3 casillas de ancho por 2 de alto ---
MUROS={'beis':('b2','b3','b1','b0'),'ladrillo':('l2','l3','l1','l0'),'crema':('b3','b4','b2','b1')}
def muro(l,est,x=0,y=0,w=None,h=None,sem=1):
    w=w or l.w; h=h or l.h; a,luz,osc,neg=MUROS[est]; l.r(x,y,w,h,a)
    if est=='ladrillo':
        R=R_(sem)
        for j in range(0,h,4):
            l.hl(x,y+j+3,w,osc)
            for i in range(0,w,8): l.vl(x+(i+(4 if j//4%2 else 0))%w,y+j,3,osc)
            for _ in range(w//12): l.hl(x+R.randrange(max(1,w-4)),y+j+R.randrange(3),4,luz)
    else: l.ruido(x,y,w,h,luz,.05,sem); l.ruido(x,y,w,h,osc,.09,sem+1)
def forjado(l,est):
    a,luz,osc,neg=MUROS[est]; l.hl(0,l.h-3,l.w,luz); l.hl(0,l.h-2,l.w,osc); l.hl(0,l.h-1,l.w,neg)
CRIS='#2a3a4c'
def hueco(l,x,y,w,h,per,lz=None,puerta=False):
    """Ventana de aluminio con persiana bajada 'per' píxeles. lz: lienzo donde se anota la parte que se enciende."""
    l.r(x-1,y-1,w+2,h+2,'n1'); l.r(x,y,w,h,CRIS); l.ln(x+2,y+h-4,x+w//3,y+4,'#45596b'); l.ln(x+3,y+h-4,x+w//3+1,y+4,'#3a4d5f')
    l.vl(x+w//2,y,h,'w2'); l.vl(x+w//2+1,y,h,'k2'); l.hl(x,y,w,'w2'); l.hl(x,y+h-1,w,'w1'); l.vl(x,y,h,'w2'); l.vl(x+w-1,y,h,'w1')
    for j in range(per): l.hl(x,y+j,w,'w3' if j%2 else 'w1')
    if per: l.hl(x,y+per,w,'k2')
    if lz:
        for yy in range(y+per+1,y+h-1):
            for xx in range(x+1,x+w-1):
                if xx not in(x+w//2,x+w//2+1): lz.p(xx,yy,'#ffffff')
def modulo(est,tipo,v):
    l=L(48,32); z=L(48,32); a,luz,osc,neg=MUROS[est]; muro(l,est,sem=v*5+len(tipo)); forjado(l,est)
    if tipo=='ventana':
        if est!='ladrillo': l.r(7,4,4,20,'c2'); l.vl(7,4,20,'c3'); l.r(37,4,4,20,'c2'); l.vl(40,4,20,'c1')   # paños de color junto a la ventana
        hueco(l,13,5,22,18,[2,9,17][v],z if v<2 else None); l.r(11,24,26,2,luz); l.hl(11,26,26,neg)
        if v==1: l.r(28,18,7,5,'w3'); l.r(29,19,4,3,'k3'); z.r(28,18,7,5,(0,0,0,0))       # aire acondicionado
    if tipo=='balcon':
        hueco(l,9,3,30,26,[0,8,14][v],z); l.r(0,26,48,3,osc)
        if v==1:
            for x in range(4,44): 
                c='g2' if (x//5)%2 else 'b4'; c=c if est!='ladrillo' else ('r2' if (x//5)%2 else 'b4')
                l.vl(x,1,9+(x%5==2),c)
            l.hl(4,1,40,'k2'); z.r(4,0,40,11,(0,0,0,0))
        if est=='ladrillo':
            l.hl(1,17,46,'n0'); l.hl(1,16,46,'k2')
            for x in range(1,47,3): l.vl(x,18,10,'n1')
            l.hl(1,28,46,'n0')
            for x in range(1,47,3): z.vl(x,16,13,(0,0,0,0))
        else:
            l.r(0,16,48,13,'#5d727a'); l.trama(0,17,48,11,'#54686f',2); l.hl(0,15,48,'w2'); l.hl(0,16,48,'n1'); l.hl(0,28,48,'n1')
            for x in(0,16,32,47): l.vl(x,15,14,'k1')
            for x in(4,20,36): l.ln(x+1,26,x+8,18,'#7f959b')
            z.r(0,15,48,14,(0,0,0,0))
        if v==2: [l.el(x,14,3,2,c) for x,c in((5,'g3'),(12,'g2'),(41,'g3'))]; l.p(5,13,'r4'); l.p(41,12,'r4'); l.p(12,13,'p3')
        if v==0: l.r(33,11,9,6,'k5' if est=='ladrillo' else 'a3'); l.r(25,12,5,5,'r3')       # ropa tendida
    if tipo=='ciega':
        if v==0: l.vl(23,0,32,osc); l.vl(24,0,32,luz); l.vl(25,0,32,neg); l.hl(22,12,5,neg)   # bajante
        if v==1: hueco(l,17,8,12,10,0,z)
        if v==2: l.ruido(8,4,30,20,osc,.25,3)
    return l,z
def cornisa(est): l=L(16,16); a,luz,osc,neg=MUROS[est]; muro(l,est); l.r(0,0,16,5,luz); l.hl(0,0,16,'b4' if est!='ladrillo' else 'l3'); l.hl(0,5,16,neg); l.trama(0,6,16,2,osc,2); return l
# plantas bajas: 48x48
def piedra(l,x=0,y=0,w=48,h=48,sem=3):
    R=R_(sem); l.r(x,y,w,h,'b1')
    for j in range(0,h,8):
        k=-R.randint(0,8)
        while k<w:
            n=R.randint(9,16); c=R.choice(['b1','b2','#b08a66','#a87a58','b1']); l.r(max(x,x+k),y+j,min(n,w-k),8,c); l.vl(x+k+n-1,y+j,8,'b0') if k+n-1<w else None; k+=n
        l.hl(x,y+j+7,w,'b0')
    l.ruido(x,y,w,h,'b0',.06,sem); l.r(0,46,48,2,'w0') if h==48 else None
def bajo(tipo,v):
    l=L(48,48); z=L(48,48)
    if tipo=='piedra':
        piedra(l,sem=3+v)
        if v==1: l.ln(8,18,14,34,'r3'); l.ln(14,34,20,18,'r3'); l.ln(20,18,26,34,'r3'); l.hl(10,28,14,'r3')      # pintada
        if v==2: l.caja(18,14,12,16,'w2','w3','w0'); l.hl(20,20,8,'k2'); l.p(28,24,'r3')
    if tipo=='portal':
        piedra(l,sem=8); l.r(7,8,34,40,'n0'); l.r(8,9,32,39,'m1'); l.r(9,10,30,7,CRIS); z.r(10,11,28,5,'#ffffff'); l.hl(9,17,30,'m3')
        for x in(9,25):
            l.r(x,18,14,29,CRIS); z.r(x+1,19,12,27,'#ffffff')
            for k in(0,3,6,9,13): l.vl(x+k,18,29,'m2'); z.vl(x+k,18,29,(0,0,0,0))
            for y in(18,31,46): l.hl(x,y,14,'m3'); z.hl(x,y,14,(0,0,0,0))
        l.vl(23,18,30,'m3'); l.vl(24,18,30,'n0'); l.r(21,30,2,5,'s3'); l.r(42,24,4,9,'k4'); [l.p(43+i%2,26+i,'k1') for i in range(6)]; l.r(7,46,34,2,'w3')
    if tipo=='escaparate':     # v: 0 madera, 1 blanco y morado, 2 verde, 3 rojo de bar, 4 azul
        ma,ma2,fo=[('m2','m4','h1'),('p1','#9a5ab0','b4'),('g2','g3','b3'),('r2','r3','b2'),('a2','a3','w3')][v]
        if v==1: ma='#5b2a78'
        l.r(0,0,48,48,fo); l.ruido(0,0,48,48,'w2',.04,v); l.caja(2,14,26,30,ma,ma2); l.r(4,17,22,24,CRIS); l.caja(29,14,17,34,ma,ma2); l.r(31,17,13,18,CRIS); l.r(31,37,13,9,ma2); l.r(42,28,2,6,'k5')
        z.r(4,17,22,24,'#ffffff'); z.r(31,17,13,18,'#ffffff'); l.ln(6,38,16,19,'#45596b'); l.ln(33,33,40,19,'#45596b'); l.r(0,46,28,2,'w0')
        if v==0: [l.r(x,33,4,8,c) or z.r(x,33,4,8,(0,0,0,0)) for x,c in((6,'r3'),(12,'a3'),(18,'h2'))]
        if v==1: l.el(15,28,6,6,'#9a5ab0'); l.el(15,28,4,4,CRIS); l.ln(11,22,19,34,'#9a5ab0'); l.ln(19,22,11,34,'#9a5ab0')
        if v==2: l.r(13,21,4,14,'g4'); l.r(8,26,14,4,'g4')
        if v==3: [l.r(x,30,3,11,c) or z.r(x,30,3,11,(0,0,0,0)) for x,c in((6,'g1'),(10,'s1'),(14,'g2'),(18,'m1'),(22,'s2'))]; l.hl(4,41,22,'m4')
        if v==4: l.r(8,22,14,10,'b4'); l.hl(10,25,10,'a2'); l.hl(10,28,7,'a2')
    if tipo=='cierre':         # persiana metálica echada
        l.r(0,0,48,48,'b2'); l.ruido(0,0,48,48,'b1',.06,v); l.r(3,10,42,37,'n0'); l.r(4,11,40,35,'k4')
        for y in range(11,46,3): l.hl(4,y,40,'k5'); l.hl(4,y+2,40,'k2')
        l.r(4,8,40,3,'k2')
        if v==0: [l.ln(a,b,c,d,q) for a,b,c,d,q in((8,38,14,18,'p2'),(14,18,20,36,'p2'),(20,36,27,20,'p2'),(27,20,33,38,'p2'),(9,39,15,19,'p1'),(33,38,40,16,'p2'))]
        if v==1: l.ln(8,20,20,40,'a4'); l.ln(20,40,38,18,'a4'); l.hl(10,30,26,'a3')
        if v==2: l.r(18,22,12,10,'h3'); l.hl(20,25,8,'r3'); l.hl(20,28,6,'n0')
    if tipo=='garaje':
        l.r(0,0,48,48,'b2'); l.r(1,9,46,39,'n0'); l.r(2,10,44,37,'g1')
        for x in range(2,46,6): l.vl(x,10,37,'g2'); l.vl(x+5,10,37,'n1')
        l.r(16,3,16,5,'a2'); l.hl(19,5,10,'h3'); l.hl(2,28,44,'n1'); l.r(36,24,5,8,'s3')
    if tipo=='rejilla':
        l.r(0,0,48,48,'b2'); l.ruido(0,0,48,48,'b1',.08,v); l.r(6,18,36,26,'n0')
        for y in range(19,43,3): l.hl(7,y,34,'k3'); l.hl(7,y+1,34,'k2')
        l.r(0,46,48,2,'w0')
    l.hl(0,0,48,'b0'); l.hl(0,1,48,'b3'); return l,z
def centro(v,alto):  # fachada del centro comercial: ladrillo anaranjado y franja
    l=L(16,16,'c2')
    for j in range(0,16,4): l.hl(0,j+3,16,'c1'); [l.vl(x+(4 if j//4%2 else 0),j,3,'c1') for x in(0,8)]
    if alto==0: l.r(0,0,16,6,'b3'); l.hl(0,5,16,'b0')
    if alto==2: l.r(0,2,16,12,CRIS); l.vl(0,2,12,'k3'); l.vl(8,2,12,'k3'); l.hl(0,2,16,'k4'); l.hl(0,13,16,'k2')
    if alto==4: l.r(0,11,16,5,'w1'); l.hl(0,15,16,'n1')
    return l
def muro_ciego(j):   # trasera del centro de mayores: coronación y cubierta
    l=L(16,16,'b2'); l.ruido(0,0,16,16,'b1',.1,j); 
    if j==0: l.r(0,0,16,3,'w3'); l.hl(0,3,16,'b0')
    return l
def luz_modulo(z,col):
    l=L(z.w,z.h); pal={'calida':('#ffcf7a','#f2a64a'),'blanca':('#f3ecd2','#cfc9a8'),'tele':('#7fb6e0','#3f6fa6')}[col]; ys=[y for y in range(z.h) for x in range(z.w) if z.g(x,y)[3]]
    if not ys: return None
    y0,y1=min(ys),max(ys)
    for y in range(z.h):
        for x in range(z.w):
            if z.g(x,y)[3]: l.p(x,y,pal[0] if (y-y0)<(y1-y0)*.55 or (x+y)%2 else pal[1])
    return l
def casillas():
    it=[(f'suelo/agua/{f}',agua(f)) for f in range(4)]
    for n,f in dict(asfalto=asfalto,cebra=cebra,cebra_v=cebra_v,adoquin=adoquin,acera=acera,losa=losa,rojizo=rojizo,rosa=rosa,patio=patio,cesped=cesped,hierba=hierba,balasto=balasto,albero=albero,pista=pista,teja=teja,caballete=caballete,caballete_v=caballete_v,cubierta=cubierta,rasilla=rasilla,placas=placas,hormigon=hormigon,raya=raya).items():
        for v in range(3): it.append((f'suelo/{n}/{v}',f(v)))
    for v in range(3): it.append((f'suelo/negro/{v}',L(16,16,'n1')))
    for k in range(5):
        for v in range(3): it.append((f'suelo/centro{k}/{v}',centro(v,k)))
    for k in range(2):
        for v in range(3): it.append((f'suelo/tapia{k}/{v}',muro_ciego(k)))
    for m in range(1,16): it.append((f'bordillo/{m}',bordillo(m))); it.append((f'orilla/{m}',orilla(m))); it.append((f'alero/{m}',alero(m)))
    def trocea(n,l):
        for y in range(l.h//16):
            for x in range(3): it.append((f'{n}/{x}/{y}',recorte(l,x*16,y*16)))
    for est in MUROS:
        it.append((f'fachada/{est}/cornisa',cornisa(est)))
        for t in('ventana','balcon','ciega'):
            for v in range(3):
                l,z=modulo(est,t,v); trocea(f'fachada/{est}/{t}/{v}',l)
                for c in('calida','blanca','tele'):
                    q=luz_modulo(z,c)
                    if q and est!='crema': trocea(f'luz/{est}/{t}/{v}/{c}',q)
    for t,n in(('piedra',3),('portal',1),('escaparate',5),('cierre',3),('garaje',1),('rejilla',1)):
        for v in range(n):
            l,z=bajo(t,v); trocea(f'bajo/{t}/{v}',l); q=luz_modulo(z,'blanca' if t=='portal' else 'calida')
            if q: trocea(f'luz/bajo/{t}/{v}/calida',q)
    import arte_fachadas
    def t2(n,l): return [(f'{n}/{x}/{y}',recorte(l,x*16,y*16)) for y in range(l.h//16) for x in range(3)]
    return it+arte_fachadas.casillas(t2,luz_modulo)
if __name__=='__main__':
    W=L(48*9,32*3+48+16*3+8,'n0')
    for i,e in enumerate(('beis','ladrillo')):
        for k,t in enumerate(('ventana','balcon','ciega')):
            for v in range(3):
                l,z=modulo(e,t,v); W.pega(l,(k*3+v)*48,i*32)
                if v==0 and k<2: W.pega(luz_modulo(z,'calida'),(k*3+v)*48,i*32)
    for i,(t,v) in enumerate((('piedra',1),('portal',0),('escaparate',0),('escaparate',1),('escaparate',3),('escaparate',2),('cierre',0),('garaje',0),('rejilla',0))): W.pega(bajo(t,v)[0],i*48,64)
    for i,f in enumerate((asfalto,cebra,adoquin,acera,losa,rojizo,patio,cesped,albero,pista,agua,teja,cubierta,rasilla,placas,hormigon)):
        for x in range(2):
            for y in range(3): W.pega(f((x+y)%3 if f is not agua else 0),(i*26)+x*16-x*3,116+y*16)
    W.im.resize((W.w*3,W.h*3),0).save('/tmp/c.png')
