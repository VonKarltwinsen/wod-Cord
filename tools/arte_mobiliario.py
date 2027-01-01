"""Objetos de la calle, el patio, el portal, la azotea y las cocheras. Se suman al mismo atlas que los muebles."""
import random,math
from lienzo import *
from arte_objetos import obj,O,sombra_suelo
from fuente import M
R_=random.Random
def texto(l,x,y,s,c,esc=1):
    for ch in s:
        if ch==' ': x+=3*esc; continue
        m=M[ch]
        for j,f in enumerate(m):
            for i,v in enumerate(f):
                if v: l.r(x+i*esc,y+(j-3)*esc,esc,esc,c)
        x+=(len(m[0])+1)*esc
    return x
def ancho(s,esc=1): return sum(3*esc if c==' ' else (len(M[c][0])+1)*esc for c in s)-esc
# --- vehículos de perfil ---
def coche(forma,c):
    """c=(medio,luz,sombra). Mira a la derecha."""
    w,h={'util':(60,30),'berlina':(68,28),'furgon':(74,40),'camper':(84,46),'mini':(44,30)}[forma]
    l=L(w,h); m,luz,som=c; b=h-6
    if forma=='util': techo=[(8,12),(16,3),(38,3),(48,13)]; cap=13
    elif forma=='berlina': techo=[(10,12),(22,3),(42,3),(53,12)]; cap=12
    elif forma=='mini': techo=[(3,14),(8,3),(28,3),(38,14)]; cap=14
    elif forma=='furgon': techo=[(1,12),(2,2),(50,2),(63,17)]; cap=18
    else: techo=[(1,12),(2,2),(76,2),(78,10),(66,12),(74,24)]; cap=24
    if forma in('furgon','camper'):
        l.r(1,2,52 if forma=='furgon' else 66,b-2,m); l.poli([(50,2),(56,2),(65,18),(50,18)],m) if forma=='furgon' else l.r(1,2,78,11,m); l.r(40,cap,w-42,b-cap,m); l.r(w-5,cap+3,3,b-cap-3,m)
        l.hl(2,2,50 if forma=='furgon' else 76,luz); l.hl(2,3,48 if forma=='furgon' else 76,luz)
        if forma=='furgon': l.poli([(50,6),(55,6),(62,18),(50,18)],'#2a3a4c'); l.ln(53,8,58,17,'#5d7488'); [l.vl(x,5,b-7,som) for x in(18,34,48)]; l.hl(2,22,46,som)
        else: l.r(8,16,14,9,'#2a3a4c'); l.r(28,16,10,9,'#2a3a4c'); l.hl(1,13,78,som); l.r(4,28,60,2,'r3'); l.r(4,31,60,1,'s2'); l.poli([(66,15),(70,15),(76,25),(66,25)],'#2a3a4c'); l.r(44,15,10,22,luz); l.r(45,16,8,20,m)
    else:
        l.r(1,cap,w-2,b-cap,m); l.poli(techo,m); l.hl(techo[1][0],3,techo[2][0]-techo[1][0],luz)
        a=techo[0][0]+4; z=techo[3][0]-4; l.poli([(a+1,cap),(techo[1][0]+1,6),(techo[2][0]-1,6),(z,cap)],'#2a3a4c'); k=(techo[1][0]+techo[2][0])//2; l.r(k-1,4,3,cap-3,m); l.ln(a+6,cap-1,a+10,7,'#5d7488'); l.ln(k+5,cap-1,k+9,7,'#5d7488')
        l.hl(2,cap,w-4,luz); l.hl(1,cap+6,w-2,som); l.vl(k,cap,b-cap-1,som); l.r(k-8,cap+2,4,1,som)
        for x,y in((0,cap),(w-1,cap),(0,b-1),(w-1,b-1)): l.p(x,y,(0,0,0,0))
    l.r(1,b-3,w-2,3,som); l.r(0,b-5,3,3,'k2'); l.r(w-3,b-5,3,3,'k2'); l.r(w-4,b-10,3,3,'s4'); l.r(1,b-11,2,4,'r4'); l.r(w-12,b-7,1,1,luz)
    for x in(round(w*.2),round(w*.79)):
        l.el(x,b,6,5.6,'n0'); l.el(x,b,4.2,4,'k2'); l.el(x,b,2,2,'k4'); l.p(x,b,'k1')
    l.borde()
    return l
COL={'blanco':('#c9c9c4','#eeeeea','#8f9094'),'gris':('#82868c','#a9adb1','#56595f'),'negro':('#2b2d34','#4f535d','#17181d'),'rojo':('#9c2b2b','#c9504a','#5f171c'),'azul':('#33506f','#5b7fa3','#1e3048'),'verde':('#3f5d4a','#64846a','#263a2f')}
for f,cs in(('util',('blanco','gris','rojo','azul')),('berlina',('negro','gris','verde')),('furgon',('blanco',)),('camper',('blanco',)),('mini',('blanco','azul'))):
    for c in cs: O[f'coche_{f}_{c}']=(lambda f=f,c=c:coche(f,COL[c]))
COL['celeste']=('#86a9b8','#b4ced6','#577b8b')
def picasso(c=COL['celeste']):       # el coche del protagonista
    l=L(62,35); m,luz,som=c; b=29
    l.poli([(3,18),(8,9),(17,3),(24,2),(34,2),(43,5),(52,15),(58,18),(61,22),(61,28),(1,28),(1,21)],m); l.hl(18,3,18,'#6d7f88'); l.hl(20,2,14,'#8d9aa0')
    l.poli([(7,17),(11,10),(17,6),(17,17)],'#2a3a4c'); l.poli([(19,17),(19,6),(29,5),(29,17)],'#2a3a4c'); l.poli([(31,17),(31,5),(36,5),(43,9),(47,17)],'#2a3a4c'); l.poli([(49,17),(45,10),(51,16)],'#2a3a4c')
    for x0 in(9,21,33): l.ln(x0+2,16,x0+6,8,'#5d7488')
    l.hl(3,18,54,luz); l.hl(2,24,57,som); l.r(8,24,44,2,'#4b6370'); l.vl(30,18,8,som); l.vl(18,18,6,som); l.r(21,20,4,1,som); l.r(33,20,4,1,som); l.r(55,19,5,3,'s4'); l.r(1,18,2,6,'r4'); l.r(1,27,60,2,som); l.r(46,15,3,3,'#3b4d58')
    for x in(12,49): l.el(x,b,6,5.6,'n0'); l.el(x,b,4.4,4.2,'k4'); l.el(x,b,2,2,'k5'); l.p(x,b,'k1'); l.hl(x-3,b,7,'k2'); l.vl(x,b-3,7,'k2')
    l.borde(); return l
O['coche_picasso_celeste']=picasso
def coche_v(forma,c,norte):          # visto a lo largo: norte=True enseña la trasera; si no, el morro
    w,n,hb=dict(util=(29,50,13),berlina=(29,56,12),furgon=(32,62,17),camper=(35,70,22),mini=(25,36,13),picasso=(30,52,15))[forma]; m,luz,som=c; H=n+hb; l=L(w,H); cr='#2a3a4c'
    l.r(1,0,w-2,H-3,m); [l.p(x,y,(0,0,0,0)) for x in(1,2,w-3,w-2) for y in(0,1) if x in(1,w-2) or y==0]; l.vl(1,2,H-6,luz); l.vl(w-2,2,H-6,som)
    alto=forma in('furgon','camper'); y=H-hb                 # y: arista entre la cara que se ve y el techo
    l.r(1,y,w-2,hb-2,m); l.hl(2,y,w-4,luz)
    if norte:
        ca=8 if forma!='berlina' else 15                      # luneta (con maletero delante en la berlina)
        if alto: l.r(4,y+3,w-8,6,cr); l.vl(w//2,y+1,hb-4,som)
        else:
            if forma=='berlina': l.hl(2,y-7,w-4,som); y-=7
            l.poli([(5,y-7),(w-6,y-7),(w-4,y),(3,y)],cr); l.ln(7,y-1,10,y-6,'#5d7488'); l.hl(5,y-8,w-10,som)
        for x in(2,w-5): l.r(x,H-hb+3,3,5,'r4')
        if not alto: l.hl(4,9,w-8,som); l.poli([(4,10),(w-5,10),(w-6,13),(5,13)],cr)        # asoma el parabrisas
    else:
        if alto: l.poli([(4,y-2),(w-5,y-2),(w-4,y+6),(3,y+6)],cr); l.ln(7,y+5,10,y-1,'#5d7488')
        else:
            cap=10 if forma in('mini','picasso') else 14; l.hl(3,y-cap,w-6,som); l.poli([(5,y-cap-9),(w-6,y-cap-9),(w-4,y-cap),(3,y-cap)],cr); l.ln(7,y-cap-1,11,y-cap-8,'#5d7488'); l.vl(w//2-4,y-cap+2,cap-3,luz); l.vl(w//2+4,y-cap+2,cap-3,som)
        for x in(2,w-7): l.r(x,H-hb+2,5,4,'s4')
        l.r(8,H-hb+4,w-16,3,'k1')
    l.r(1,H-6,w-2,3,som); l.r(w//2-5,H-7,10,3,'k5')
    for x in(2,w-7): l.r(x,H-3,5,3,'n0')
    if forma=='picasso': [l.vl(x,16,H-hb-26,'#6d7f88') for x in(4,w-5)]
    l.borde(); return l
for _n in [k for k in O if k.startswith('coche_')]:
    _f,_c=_n.split('_')[1:]
    for _s in 'ns': O[f'{_n}_{_s}']=(lambda f=_f,c=_c,s=_s:coche_v(f,COL[c],s=='n'))
@obj
def cubeta():            # cubeta de obra con escombros
    l=L(68,26); R=R_(5); l.poli([(6,8),(61,8),(67,10),(58,25),(9,25),(1,10)],'#2f4a78'); l.hl(1,9,66,'#5b7fb0'); l.hl(1,10,66,'#1d2f52')
    for _ in range(46): x=R.randint(5,58); y=R.randint(2,8); l.r(x,y,R.randint(2,6),R.randint(1,3),R.choice(['#c9b49a','#a98f78','#8d8074','#d9d0c0','#9a6a50']))
    l.r(2,10,7,5,'#c9982f'); l.r(59,10,7,5,'#c9982f'); l.r(20,14,26,5,'#24395f'); l.ruido(8,12,52,12,'#7a4a34',.1,3); l.borde(); return l
@obj
def naranjas(): l=L(34,16); R=R_(8); [ (l.r(x,y,2,2,'s2'),l.p(x,y,'s3')) for x,y in((R.randrange(31),R.randrange(13)) for _ in range(6))]; l.r(20,6,4,2,'s1'); l.hl(19,8,6,'s0'); return l
@obj
def bolardo_gris(): l=L(6,20); l.r(1,1,4,18,'k2'); l.r(1,3,4,3,'h3'); l.vl(4,6,13,'k1'); l.borde(); return l
@obj
def senal_peatones(): l=L(15,46); l.vl(7,13,32,'k4'); l.vl(8,13,32,'k2'); l.caja(0,0,15,15,'#2f5fb0','#5b8fd0'); l.poli([(7,2),(12,12),(2,12)],'h3'); l.vl(7,5,4,'n1'); l.ln(7,9,5,11,'n1'); l.ln(7,9,9,11,'n1'); return l
@obj
def senal_ceda(): l=L(15,46); l.vl(7,10,35,'k4'); l.vl(8,10,35,'k2'); l.poli([(0,0),(14,0),(7,12)],'r3'); l.poli([(4,2),(10,2),(7,8)],'h3'); return l
def marquesina(n,c,d):   # lo que asoma de un local cuya fachada da al norte
    l=L(48*n,9)
    for x in range(1,48*n-1): l.vl(x,1,6,c if (x//6)%2 or c==d else d)
    l.hl(1,1,48*n-2,'h1'); l.hl(1,7,48*n-2,(10,7,16,120)); l.hl(1,8,48*n-2,(10,7,16,60)); return l
for _n,_w,_c,_d in(('cafe',3,'#4a2d22','#4a2d22'),('agencia',6,'#26343a','#26343a'),('clinica',2,'#1b2436','#1b2436'),('fisio',2,'#1f9486','#e4e1d8'),('tinta',2,'#5b2a78','#5b2a78'),('zapatos',4,'#8f979a','#8f979a'),('generica',1,'#8f5644','#c6ae87')): O['marq_'+_n]=(lambda n=_w,c=_c,d=_d:marquesina(n,c,d))
@obj
def faros_v():
    l=L(30,40)
    for y in range(40):
        for x in range(30):
            if min(abs(x-7),abs(x-22))<2+y*.2 and (x+y)%2==0: l.p(x,y,(255,240,190,max(0,150-y*4)))
    return l
@obj
def faros():
    l=L(40,20)
    for x in range(40):
        k=2+x*.22
        for y in range(20):
            if abs(y-9.5)<k and (x+y)%2==0: l.p(x,y,(255,240,190,max(0,150-x*4)))
    return l
@obj
def moto():
    l=L(36,28); 
    for x in(7,28): l.el(x,21,6,5.6,'n0'); l.el(x,21,3.6,3.4,'k2'); l.p(x,21,'k4')
    l.poli([(4,12),(17,11),(20,16),(26,14),(29,6),(32,7),(30,18),(22,22),(10,20)],'k1'); l.hl(5,11,13,'n0'); l.hl(5,12,12,'k3'); l.ln(29,4,26,2,'k4'); l.p(33,9,'s4'); l.r(2,13,2,2,'r4'); l.ln(20,16,28,9,'k2'); l.borde(); return l
# --- arbolado ---
def copa(l,cx,cy,rx,ry,cs,sem,dens=1):
    R=R_(sem); l.el(cx,cy,rx,ry,cs[0])
    for _ in range(int(rx*ry*1.1*dens)):
        a,b=R.uniform(-1,1),R.uniform(-1,1)
        if a*a+b*b>.92: continue
        k=2 if b<-.15-(a*.3) else (1 if b<.45 else 0); k=max(0,min(2,k-(R.random()<.3)))
        x,y=int(cx+a*rx),int(cy+b*ry); l.p(x,y,cs[k+1]); l.p(x+1,y,cs[k+1]); l.p(x,y+1,cs[k])
def tronco(l,x,y0,y1,w=3): l.r(x,y0,w,y1-y0,'m2'); l.vl(x,y0,y1-y0,'m4'); l.vl(x+w-1,y0,y1-y0,'m1')
VE=['g1','g2','#47683f','#6d8a4c']
@obj
def naranjo():
    l=L(38,54); tronco(l,18,32,51); copa(l,19,18,17,16,VE,4); R=R_(9)
    for _ in range(15):
        a,b=R.uniform(-.8,.8),R.uniform(-.7,.8)
        if a*a+b*b<.75: x,y=int(19+a*17),int(18+b*16); l.r(x,y,2,2,'s2'); l.p(x,y,'s3'); l.p(x+1,y+2,'g1')
    l.borde(); [l.p(x,52,'m1') for x in range(14,25)]; return l
@obj
def platano():           # desnudo en invierno
    l=L(54,88); tronco(l,23,50,86,4); R=R_(3)
    def rama(x,y,a,n,w):
        import math
        for i in range(n):
            x+=math.cos(a); y-=math.sin(a); a+=R.uniform(-.12,.12); l.p(int(x),int(y),'m2'); 
            if w>1: l.p(int(x)+1,int(y),'m1')
            if w>2: l.p(int(x)-1,int(y),'m4')
            if i>3 and R.random()<.13 and n>6: rama(x,y,a+R.choice([-.7,.7]),int(n*.6),w-1)
    for a,n in((1.57,30),(1.1,28),(2.05,28),(.7,24),(2.45,24),(1.35,26),(1.8,26)): rama(25,53,a,n,3)
    for _ in range(14): x,y=R.randrange(6,48),R.randrange(6,48); (l.r(x,y,2,2,'s1') if l.g(x,y)[3] or l.g(x+1,y)[3] else None)
    l.vl(24,60,6,'h1'); l.vl(25,72,5,'h1'); return l
@obj
def palmera():
    l=L(56,84); 
    for y in range(26,81): w=5 if y<74 else 7; l.r(28-w//2,y,w,1,'m2' if y%4 else 'm1'); l.p(28-w//2,y,'m4'); l.p(28+w//2,y,'m1')
    for dx,dy,c in((-26,10,'g1'),(26,10,'g1'),(-22,24,'g1'),(22,24,'g1'),(-25,-2,'g2'),(25,-2,'g2'),(-16,-14,'g3'),(16,-14,'g3'),(-5,-19,'g3'),(6,-19,'g2'),(-12,26,'g2'),(12,26,'g2')):
        for i in range(26):
            t=i/25; x=28+dx*t; y=22+dy*t*1.0+(t*t)*8-t*6; l.p(int(x),int(y),'g4' if i%5==0 else c)
            for k in range(1,1+int(5*(1-abs(t-.45)))): l.p(int(x),int(y)+k,c); 
    l.el(28,25,4,3,'s1'); l.p(26,27,'s2'); l.p(30,27,'s2'); return l
@obj
def cipres():
    l=L(18,62); l.r(8,54,3,7,'m1'); copa(l,9,30,7,27,VE,6); l.borde(); return l
@obj
def seto():
    l=L(32,18); l.r(1,3,30,14,'g1'); R=R_(2); [l.r(R.randrange(1,30),R.randrange(2,12),2,1,R.choice(['g2','g3','g2'])) for _ in range(70)]; l.hl(2,2,28,'g3'); l.borde(); return l
@obj
def jardinera():
    l=L(36,30); [l.ln(18,16,a,b,c) for a,b,c in((4,6,'g2'),(10,2,'g3'),(18,0,'g2'),(26,3,'g3'),(32,7,'g2'),(14,4,'g1'),(23,6,'g1'))]; copa(l,18,12,13,6,VE,8); l.caja(0,16,36,13,'w2','w3','w1'); l.hl(2,22,32,'w1'); return l
# --- mobiliario urbano ---
@obj
def farola():
    l=L(30,92); l.vl(4,6,84,'k3'); l.vl(5,6,84,'k2'); l.vl(6,6,84,'k1'); l.r(3,84,5,7,'k1'); l.hl(3,84,5,'k3'); l.ln(5,6,10,2,'k3'); l.hl(10,1,10,'k3'); l.hl(10,2,10,'k1'); l.r(19,0,9,4,'k2'); l.hl(19,0,9,'k4'); l.r(20,4,7,1,'s4'); return l
@obj
def farola_luz():
    l=L(9,3,'#fff0b8'); l.hl(0,0,9,'#ffc463'); return l
@obj
def farola_globos():
    l=L(26,62); l.vl(12,12,48,'k2'); l.vl(13,12,48,'n0'); l.r(10,56,6,5,'k1'); l.hl(4,16,18,'k1'); l.hl(7,10,12,'k1')
    for x,y in((4,12),(21,12),(9,6),(17,6)): l.el(x,y,3.6,3.6,'k4'); l.el(x-1,y-1,1.5,1.5,'k5')
    return l
@obj
def globos_luz():
    l=L(26,18)
    for x,y in((4,12),(21,12),(9,6),(17,6)): l.el(x,y,3.6,3.6,'#ffe6a8'); l.el(x-1,y-1,1.5,1.5,'#fffbe6')
    return l
@obj
def banco():
    l=L(36,22); [l.hl(1,y,34,'m4') or l.hl(1,y+1,34,'m3') or l.hl(1,y+2,34,'n0') for y in(1,5)]; l.r(1,10,34,4,'m4'); l.hl(1,12,34,'m2'); l.hl(1,14,34,'n0'); [l.r(x,9,2,12,'k1') for x in(3,31)]; sombra_suelo(l,2,20,32); return l
@obj
def papelera():
    l=L(13,24); l.vl(6,0,23,'k2'); l.caja(1,4,11,15,'g2','g3','g1'); l.r(3,5,7,2,'n0'); l.r(4,10,4,4,'g4'); return l
def contenedor(a,b,c):
    l=L(36,34); l.caja(1,8,34,22,a,b,c); l.r(0,3,36,6,b); l.hl(0,3,36,'k4'); l.hl(0,9,36,'n0'); [l.vl(x,12,16,c) for x in(9,18,27)]; l.r(13,14,10,8,'h2'); l.r(15,16,6,4,c); [l.el(x,31,2,2,'n0') for x in(5,30)]; return l
@obj
def contenedor_verde(): return contenedor('g2','g3','g1')
@obj
def contenedor_azul(): return contenedor('a2','a3','a1')
@obj
def contenedor_gris(): return contenedor('k2','k3','k1')
@obj
def contenedor_amarillo(): return contenedor('#b8923a','#d9b75a','#7f6224')
@obj
def bolsas(): 
    l=L(26,16); l.el(7,10,6,5,'n2'); l.el(17,9,7,6,'k1'); l.ln(5,6,8,3,'n3'); l.p(17,3,'k3'); l.hl(14,6,4,'k3'); l.hl(4,8,3,'v1'); l.borde(); return l
@obj
def bolardo(): l=L(7,20); l.r(1,1,5,18,'h3'); l.r(1,4,5,4,'r3'); l.r(1,11,5,4,'r3'); l.vl(5,1,18,'h0'); l.borde(); return l
@obj
def senal_prohibido(): l=L(15,46); l.vl(7,13,32,'k4'); l.vl(8,13,32,'k2'); l.el(7,7,6.5,6.5,'r3'); l.el(7,7,4.6,4.6,'h3'); return l
@obj
def senal_parking(): l=L(15,46); l.vl(7,13,32,'k4'); l.vl(8,13,32,'k2'); l.caja(0,0,15,15,'a2','a3'); texto(l,5,3,'P','h3'); return l
@obj
def semaforo(): l=L(13,62); l.vl(6,14,47,'k2'); l.vl(7,14,47,'k1'); l.caja(2,0,9,20,'n1','k2'); l.el(6,4,2,2,'r1'); l.el(6,9,2,2,'s0'); l.el(6,15,2,2,'g1'); return l
@obj
def parada_bus():                                      # parada de autobús
    l=L(56,44); l.r(1,2,54,5,'#3b4a58'); l.hl(1,2,54,'#5b6f82'); l.hl(1,7,54,'n0'); [l.vl(x,7,36,'#4a5866') for x in(3,4,51,52)]
    l.r(6,10,34,24,(150,190,205,90)); [l.hl(6,y,34,'#9fb6c0') for y in(10,33)]; l.ln(12,30,24,12,'#d5e6ea'); l.ln(14,30,26,12,'#d5e6ea'); l.r(41,9,9,28,'#e9e3d5'); l.r(42,10,7,20,'#7a3a5a'); l.r(43,12,5,6,'#f0c878'); l.hl(43,22,5,'#f0e4cc'); l.hl(43,25,5,'#f0e4cc')
    l.r(8,34,30,3,'#8a5f43'); l.hl(8,34,30,'#a87a58'); [l.vl(x,37,6,'#3b4a58') for x in(11,34)]; l.r(20,0,16,3,'#2f8a5a'); return l
@obj
def valla():
    l=L(48,28)
    for y in(2,20): l.hl(1,y,46,'k4'); l.hl(1,y+1,46,'k2')
    for x in range(1,47,4): l.vl(x,2,20,'k3')
    l.vl(0,1,26,'k4'); l.vl(47,1,26,'k4'); l.hl(0,26,6,'k2'); l.hl(42,26,6,'k2'); l.r(12,7,24,9,'h3'); l.r(13,8,22,7,'a2'); l.hl(16,10,16,'h3'); l.hl(18,12,12,'h3'); return l
@obj
def valla_lado():
    l=L(8,48); l.vl(3,0,46,'k4'); l.vl(4,0,46,'k2'); [l.hl(1,y,6,'k3') for y in(0,15,30,46)]; l.r(1,17,6,10,'a2'); l.r(2,19,4,6,'h3'); return l
@obj
def paso_rodada(): l=L(20,3,'w3'); l.ruido(0,0,20,3,'q2',.25,3); return l
@obj
def alcantarilla(): l=L(14,10); l.el(6.5,4.5,6.5,4.3,'n1'); l.el(6.5,4.5,5,3.2,'k1'); l.trama(3,3,8,4,'k2',2); return l
@obj
def hojas(): l=L(30,16); R=R_(4); [l.r(R.randrange(28),R.randrange(15),2,1,R.choice(['s1','c2','c1','s0'])) for _ in range(18)]; return l
@obj
def charco():
    l=L(44,16); l.el(18,8,17,6,'#1f2c3c'); l.el(31,10,11,4,'#1f2c3c'); l.el(16,7,12,3,'#31465a'); l.hl(8,6,10,'#6d8798'); l.hl(26,9,7,'#4d6678'); return l
@obj
def toldo_bar():
    l=L(96,20); 
    for x in range(96): l.vl(x,0,14+(x%8 in(2,3,4,5))*2,'r2' if (x//8)%2 else 'b3')
    l.trama(0,10,96,4,'n1',4); l.hl(0,0,96,'k2'); return l
@obj
def toldo_tienda(): l=L(96,16); [l.vl(x,0,12+(x%6 in(2,3)),'h2' if (x//24)%2 else 'h1') for x in range(96)]; l.hl(0,0,96,'k3'); l.hl(0,11,96,'h0'); return l
@obj
def mesa_bar(): l=L(40,26); [ (l.r(x,4,9,2,'k4'),l.vl(x,4,18,'k3'),l.vl(x+8,10,12,'k2'),l.r(x,12,9,3,'k3')) for x in(1,30)]; l.el(20,9,9,4,'n0'); l.el(20,8,8,3,'k4'); l.vl(20,12,11,'k2'); l.hl(16,23,9,'k2'); l.r(18,5,2,3,'s2'); l.r(22,6,4,2,'h3'); return l
@obj
def sombrilla(): l=L(15,50); l.vl(7,0,48,'m4'); l.poli([(5,4),(9,4),(12,30),(3,30)],'h1'); l.vl(5,8,22,'h2'); l.vl(10,12,18,'h0'); l.hl(4,20,8,'m3'); l.r(3,46,9,3,'k2'); l.borde(); return l
@obj
def pizarra(): l=L(18,24); l.caja(1,0,16,20,'m3','m4'); l.r(3,2,12,15,'n1'); l.hl(5,5,8,'h1'); l.hl(5,8,6,'s3'); l.hl(5,11,7,'h1'); l.ln(1,20,0,23,'m2'); l.ln(16,20,17,23,'m2'); return l
@obj
def kiosco():
    l=L(54,56); l.caja(4,16,46,38,'g2','g3','g1'); l.r(7,22,40,16,'n0'); l.r(8,23,38,14,'k4'); [l.hl(8,y,38,'k2') for y in range(25,37,3)]; l.poli([(0,16),(8,4),(46,4),(53,16)],'g1'); l.hl(8,4,38,'g3'); l.hl(0,16,54,'n0'); l.r(18,0,18,7,'n1'); l.r(19,1,16,5,'g3'); l.r(6,40,42,11,'g2'); [l.r(x,41,7,9,c) for x,c in((8,'h2'),(17,'r3'),(26,'a3'),(36,'s2'))]; return l
@obj
def abeto():             # el árbol de Navidad de la plaza
    l=L(66,110)
    for y,w in((16,10),(32,16),(50,22),(68,27),(86,32)): l.poli([(33,y-16),(33+w,y+12),(33-w,y+12)],'g1'); l.ruido(33-w,y,w*2,12,'g2',.0,1); [l.ln(33+k//2,y-2,33+k,y+11,'g2' if k%2 else 'g1') for k in range(-w+2,w-1,3)]; l.trama(33-w+3,y+10,w*2-5,2,'#47683f',3)
    l.r(30,98,7,8,'m2'); l.r(20,103,27,6,'k2'); l.hl(20,103,27,'k4'); l.borde(); return l
@obj
def abeto_luces():
    l=L(132,110); R=R_(21); n=0
    for y in range(8,98,6):
        w=int(4+y*.29)
        for x in range(-w+2,w-1,7):
            xx=33+x+(y//6%2)*3; n+=1
            for f in(0,1):
                if (n+f)%2: l.r(xx+f*66,y,2,2,['#ffd98a','#ff7a6b','#fff0c0','#8fd0e0'][n%4])
    for f in(0,1): l.r(32+f*66,0,3,7,'#fff0c0'); l.r(30+f*66,2,7,3,'#ffd98a')
    return l
# --- rótulos ---
def rotulo(t,f,c,neon=False,esc=1,icono=None):
    w=ancho(t,esc)+12; h=10*esc+6; l=L(w,h); l.caja(0,0,w,h,f); texto(l,6,4 if esc==1 else 5,t,c,esc)
    if neon: l.r(1,1,w-2,1,c); l.r(1,h-2,w-2,1,c)
    return l
ROT={'bar':('BAR LUCERO','r1','#ff8f6a'),'tinta':('TINTA NEGRA','n1','#d07ae0'),'farmacia':('FARMACIA','g1','#7ef0a0'),'fisio':('FISIO','b4','a2'),'imprenta':('COPISTERÍA','a1','h2'),'pan':('OBRADOR','m1','s3'),'outlet':('SALDOS','r3','h3'),'centro':('CENTRO COMERCIAL','k0','#ffe0a0'),'pelu':('PELUQUERÍA','n2','p3'),'locutorio':('LOCUTORIO 24 H','n0','#7fd6e8'),'gym':('GIMNASIO','k0','s2')}
for n,(t,f,c) in ROT.items(): O['rotulo_'+n]=(lambda t=t,f=f,c=c:rotulo(t,f,c,f in('r1','n1','n0')))
for n in(1,3,5,7,9,11,13): O[f'numero_{n}']=(lambda n=n:rotulo(str(n),'a2','h3'))
def cruz(l,x):
    l.r(x+5,0,6,16,'#35c46a'); l.r(x,5,16,6,'#35c46a'); l.r(x+6,1,4,14,'#0c2018'); l.r(x+1,6,14,4,'#0c2018')
@obj
def cruz_farmacia():
    l=L(48,16)
    for f in range(3): cruz(l,f*16); k=f*2+1; l.r(f*16+8-k,7,k*2,2,'#9affc0'); l.r(f*16+7,8-k,2,k*2,'#9affc0')
    return l
@obj
def grafiti_a(): l=L(40,20); pts=[(2,16,7,3),(7,3,12,16),(4,11,10,11),(16,3,16,16),(16,16,23,15),(27,4,27,16),(27,4,34,4),(27,10,33,10),(27,16,35,16)]; [l.ln(a,b,c,d,'#6f3f88') or l.ln(a+1,b,c+1,d,'#9a5ab0') for a,b,c,d in pts]; return l
# --- verjas y pérgola ---
@obj
def verja():             # 96 px de ancho: dos tramos con puerta de dos hojas en el centro
    l=L(96,54)
    for x in(0,90): l.caja(x,0,6,54,'b1','b3','b0')
    l.r(0,0,96,8,'b1'); l.hl(0,0,96,'b3'); l.hl(0,7,96,'b0')
    for x0,x1 in((6,29),(30,47),(49,66),(67,90)):        # cerrada: solo pasan los vecinos, con llave
        for x in range(x0,x1,4): l.vl(x,8,45,'#4a2f26'); l.vl(x+1,8,45,'#2e1c18')
        for y in(8,28,50): l.hl(x0,y,x1-x0,'#5f3d30'); l.hl(x0,y+1,x1-x0,'#2e1c18')
    for x in(29,47,66): l.r(x,8,2,46,'#5f3d30'); l.vl(x+1,8,46,'#2e1c18')
    l.r(45,28,6,6,'#9a8a5a'); l.p(48,31,'n0')
    return l
@obj
def pergola(): l=L(96,7); l.r(0,0,96,5,'b2'); l.hl(0,0,96,'b4'); l.hl(0,4,96,'b0'); l.hl(0,5,96,(10,7,16,110)); l.hl(0,6,96,(10,7,16,60)); return l
@obj
def aplique(): l=L(7,9); l.r(2,0,3,2,'k2'); l.r(1,2,5,5,'#ffe2a6'); l.vl(3,2,5,'#fff4d6'); l.borde(); return l
@obj
def raya_v(): l=L(3,20,'w3'); l.ruido(0,0,3,20,'q2',.25,3); return l
@obj
def rampa(): l=L(48,20); l.r(0,4,48,16,'w1'); l.hl(0,4,48,'w3'); l.r(4,0,40,20,'k2'); [l.hl(5,y,38,'k1') for y in range(2,20,3)]; l.vl(4,0,20,'#b9a24a'); l.vl(43,0,20,'#b9a24a'); l.r(6,0,36,3,'n1'); return l
# --- patio ---
@obj
def fuente_patio():
    l=L(62,46); l.el(30.5,27,30,17,'w0'); l.el(30.5,25,30,17,'w2'); l.el(30.5,24,26,14,'w0'); l.el(30.5,25,25,13,'t1'); R=R_(3); [l.hl(R.randrange(10,46),R.randrange(17,34),3,'t2') for _ in range(14)]; l.r(27,10,8,18,'w2'); l.vl(27,10,18,'w3'); l.vl(34,10,18,'w0'); l.el(30.5,10,10,4,'w1'); l.el(30.5,9,9,3,'w3'); l.el(30.5,9,7,2,'t2'); l.r(29,1,4,8,'w2'); l.p(30,0,'w3'); return l
@obj
def chorro():
    l=L(62,46)
    for f in range(2): 
        o=f*31
        for k in range(8): l.p(o+15+[-6,-5,-4,-3,3,4,5,6][k]-(0),12+((k*3+f*2)%8),'a4'); l.p(o+15+[-6,-5,-4,-3,3,4,5,6][k],16+((k*5+f*3)%7),'t3')
    return l
@obj
def columpio():
    l=L(58,44); [l.ln(a,b,c,d,'#b04a3a') for a,b,c,d in((2,42,8,2),(14,42,8,2),(44,42,50,2),(56,42,50,2))]; l.r(7,1,45,3,'a2'); l.hl(7,1,45,'a3')
    for x in(18,34): l.vl(x,4,26,'k3'); l.vl(x+8,4,26,'k3'); l.r(x-1,29,11,3,'n1'); l.hl(x-1,29,11,'k2')
    l.borde(); return l
@obj
def tobogan(): l=L(48,40); l.poli([(14,4),(20,4),(44,34),(40,38),(34,36)],'#b8923a'); l.ln(15,4,42,36,'#d9b75a'); l.vl(8,2,37,'a2'); l.vl(15,2,37,'a2'); [l.hl(8,y,8,'a3') for y in range(6,38,5)]; l.borde(); return l
@obj
def caballito(): l=L(20,24); l.poli([(2,8),(8,6),(13,1),(17,3),(15,8),(14,14),(4,14)],'r3'); l.hl(4,8,8,'r4'); l.p(14,4,'n0'); [l.p(9+(i%2),15+i,'k3') or l.p(10-(i%2),15+i,'k2') for i in range(7)]; l.r(6,22,8,2,'k1'); l.borde(); return l
@obj
def hamaca(): l=L(40,18); l.ln(2,12,30,12,'h3'); l.ln(2,13,30,13,'k4'); l.ln(30,12,38,2,'h3'); l.ln(31,12,39,2,'k4'); [l.vl(x,13,4,'k4') for x in(6,26)]; l.borde(); return l
@obj
def ducha(): l=L(14,48); l.vl(4,2,44,'k5'); l.vl(5,2,44,'k3'); l.hl(4,2,8,'k5'); l.r(9,3,4,2,'k4'); l.r(1,44,9,3,'w1'); return l
@obj
def valla_piscina(): l=L(16,20); l.hl(0,2,16,'k4'); l.hl(0,16,16,'k3'); [l.vl(x,1,18,'k4') or l.vl(x+1,1,18,'k2') for x in(1,5,9,13)]; return l
@obj
def valla_piscina_v(): l=L(4,20); l.vl(1,0,20,'k4'); l.vl(2,0,20,'k2'); l.p(1,2,'k5'); return l
@obj
def gato():              # 2 fotogramas: mueve la cola
    l=L(36,15)
    for f in(0,1):
        o=f*18; l.el(o+7,10,5,4,'n1'); l.el(o+11,5,3,3,'n1'); l.p(o+9,1,'n1'); l.p(o+13,1,'n1'); l.p(o+10,5,'s3'); l.p(o+12,5,'s3'); l.ln(o+2,11,o+0,5 if f else 8,'n1'); l.hl(o+4,13,8,'n1')
    return l
@obj
def porche():            # salida del portal al patio, vista desde arriba
    l=L(48,20); l.r(0,4,48,16,'w1'); l.hl(0,4,48,'w3'); l.r(2,6,44,12,'w2'); l.ruido(2,6,44,12,'w1',.15,2); l.r(14,0,20,6,'#ffe2a6'); l.r(14,0,20,1,'n0'); l.vl(14,0,6,'n0'); l.vl(33,0,6,'n0'); return l
# --- cubiertas ---
@obj
def antena_torre():      # torre de comunicaciones del centro comercial
    l=L(50,110); l.caja(8,78,34,32,'c2','c3','c1'); l.hl(8,86,34,'b3'); 
    for y in range(8,78):
        k=3+(y-8)*.11; a,b=int(25-k),int(25+k); l.p(a,y,'k4'); l.p(b,y,'k3')
        if y%8==0: l.hl(a,y,b-a,'k3')
        l.p(int(a+(y%8)/8*(b-a)),y,'k2'); l.p(int(b-(y%8)/8*(b-a)),y,'k2')
    l.vl(25,0,9,'k4')
    for x,y in((14,30),(36,34),(12,46),(38,50),(25,26),(25,42)): l.el(x,y,6,6,'k1'); l.el(x-1,y-1,5,5,'k5'); l.el(x,y,2,2,'k3')
    l.r(20,56,11,11,'k5'); l.borde(); return l
@obj
def baliza(): l=L(4,4,'#ff5a4a'); return l
@obj
def antena_tele(): l=L(28,40); l.vl(13,4,35,'k3'); l.vl(14,4,35,'k1'); [l.hl(3+i,5+i*4,22-i*2,'k4') for i in range(4)]; l.ln(3,2,24,20,'k2'); return l
@obj
def parabolica(): l=L(20,22); l.el(9,8,8,7,'k2'); l.el(8,8,7,6,'k5'); l.el(9,9,4,3,'k4'); l.ln(9,9,15,3,'k1'); l.vl(10,14,7,'k2'); l.hl(6,20,9,'k1'); return l
@obj
def chimenea(): l=L(18,30); l.caja(2,8,14,21,'b3','b4','b1'); l.r(0,4,18,5,'c2'); l.hl(0,4,18,'c3'); l.r(4,0,10,5,'n0'); l.hl(4,0,10,'c3'); return l
@obj
def deposito(): l=L(34,34); l.r(3,4,28,26,'w2'); l.vl(3,4,26,'w3'); l.r(25,4,6,26,'w1'); l.el(16.5,4,13.5,3,'w3'); [l.hl(3,y,28,'w0') for y in(12,21)]; l.r(5,30,3,4,'k1'); l.r(26,30,3,4,'k1'); l.borde(); return l
@obj
def claraboya(): l=L(34,24); l.caja(0,3,34,20,'k2','k4'); l.r(3,6,28,13,'a1'); l.trama(3,6,28,13,'a2',3); l.vl(16,6,13,'k3'); l.ln(5,17,13,7,'a3'); return l
@obj
def extractor(): l=L(16,20); l.r(5,8,6,11,'k3'); l.vl(5,8,11,'k5'); l.el(7.5,6,7,5,'k4'); [l.vl(x,3,7,'k2') for x in(3,6,9,12)]; l.borde(); return l
@obj
def ropa_tendida():
    l=L(80,34); l.vl(1,0,33,'k3'); l.vl(78,0,33,'k3'); l.hl(1,3,78,'k5')
    for x,w,h,c,d in((5,18,22,'h3','h1'),(26,8,12,'r3','r2'),(36,10,16,'a2','a1'),(49,16,20,'h2','h0'),(68,8,14,'k2','k1')): l.r(x,4,w,h,c); l.vl(x+w-3,4,h,d); l.p(x+1,3,'s2'); l.p(x+w-2,3,'s2')
    return l
@obj
def pretil(): l=L(16,14); l.r(0,0,16,11,'b4'); l.r(0,0,16,4,'c2'); l.hl(0,0,16,'c3'); l.hl(0,3,16,'c0'); l.hl(0,10,16,'w1'); l.hl(0,11,16,'n1'); return l
@obj
def puerta_metal(): l=L(28,36); l.r(0,0,28,36,'n0'); l.r(1,1,26,35,'k2'); l.r(3,3,22,33,'k3'); l.vl(3,3,33,'k4'); l.hl(3,18,22,'k2'); l.r(20,20,3,2,'k5'); l.ruido(3,24,22,12,'c1',.14,5); return l
# --- portal y plantas ---
@obj
def buzones():
    l=L(52,26); l.caja(0,0,52,26,'m3','m4','m1')
    for i in range(10): x,y=2+(i%5)*10,2+(i//5)*12; l.r(x,y,9,10,'s1'); l.hl(x,y,9,'s3'); l.hl(x+2,y+3,5,'n0'); l.p(x+4,y+7,'n0'); 
    l.r(23,5,6,3,'h3'); l.r(33,4,5,5,'h2'); return l
@obj
def espejo_portal(): l=L(40,26); l.caja(0,0,40,26,'s1','s3','s0'); l.r(2,2,36,22,'a3'); [l.ln(a,22,a+12,3,'a4') for a in(5,7,18)]; l.r(2,18,36,6,'a2'); return l
@obj
def puerta_calle():      # puerta del portal por dentro
    l=L(44,38); l.r(0,0,44,38,'n0'); l.r(1,1,42,37,'m1')
    for x in(3,23): l.r(x,3,18,35,CR:='#3a4f63'); l.ln(x+2,30,x+14,8,'#6d8798'); [l.vl(x+k,3,35,'m3') for k in(0,6,12,17)]; l.hl(x,20,18,'m3'); l.hl(x,3,18,'m4')
    l.r(20,18,4,6,'s3'); return l
@obj
def luz_suelo():         # claridad que entra por la puerta de la calle
    l=L(48,26)
    for y in range(26):
        for x in range(48):
            if abs(x-23.5)<10+y*.5 and (x+y)%2==0: l.p(x,y,(235,225,200,int(90*(y+6)/32)))
    return l
@obj
def umbral(): l=L(32,16); l.r(0,0,32,16,'w2'); l.ruido(0,0,32,16,'w1',.2,2); l.r(3,2,26,11,'m2'); l.r(4,3,24,9,'m3'); l.trama(4,3,24,9,'m2',2); return l
@obj
def tablon(): l=L(28,22); l.caja(0,0,28,22,'m3','m4'); l.r(2,2,24,18,'#a9804f'); l.r(4,3,9,11,'h3'); l.hl(5,5,6,'k2'); l.hl(5,7,6,'k2'); l.r(15,4,8,7,'s3'); l.r(16,13,7,6,'h2'); l.p(8,3,'r4'); l.p(19,4,'r4'); return l
@obj
def bici(): l=L(38,26); [ (l.el(x,18,7,7,'k1'),l.el(x,18,5.6,5.6,(0,0,0,0)),l.p(x,18,'k4')) for x in(8,29)]; [l.ln(a,b,c,d,'r3') for a,b,c,d in((8,18,14,8),(14,8,26,8),(26,8,18,18),(18,18,8,18),(14,8,18,18),(26,8,29,18))]; l.hl(11,6,6,'n0'); l.ln(26,8,25,3,'k3'); l.hl(23,3,6,'k4'); return l
@obj
def carrito(): l=L(20,28); l.caja(2,6,15,18,'a2','a3'); l.trama(3,8,13,14,'r3',5); l.hl(4,1,12,'k3'); l.vl(4,1,6,'k3'); l.vl(15,1,6,'k3'); l.el(5,25,2,2,'n0'); l.el(14,25,2,2,'n0'); return l
@obj
def paraguero(): l=L(14,32); l.caja(1,16,12,15,'k2','k3'); l.ln(5,16,4,3,'r3'); l.ln(8,16,10,2,'n1'); l.p(4,2,'m4'); l.p(10,1,'m4'); return l
@obj
def azulejo_virgen(): l=L(18,22); l.caja(0,0,18,22,'a3','a4','a2'); l.arco(4,3,10,16,'s2','h3'); l.el(9,8,2,2,'h1'); l.poli([(7,10),(11,10),(13,17),(5,17)],'a2'); l.p(2,2,'r3'); l.p(15,2,'r3'); return l
@obj
def cartas_suelo(): l=L(22,10); l.r(1,3,8,5,'h3'); l.r(7,1,8,5,'h2'); l.r(13,4,8,5,'h3'); l.hl(8,3,4,'r3'); l.hl(3,5,4,'k2'); return l
@obj
def ascensor_limpio(): l=O['ascensor'](); l.r(5,8,13,30,'k2'); l.r(19,8,12,30,'k2'); l.r(18,8,1,30,'n0'); l.vl(5,8,30,'k4'); l.vl(19,8,30,'k3'); l.r(15,13,2,7,'#3a4f63'); l.r(20,13,2,7,'#3a4f63'); return l
@obj
def puerta_sellada():    # 3.º 2, vacío
    l=L(28,36); l.r(0,0,28,36,'n0'); l.r(1,1,26,35,'k1'); l.r(3,3,22,33,'m1'); l.vl(3,3,33,'m2'); l.r(6,6,16,11,'m0'); l.r(6,20,16,12,'m0'); l.r(20,18,2,4,'k2'); l.r(9,2,10,6,'h2'); l.hl(10,4,8,'k2'); l.hl(3,35,22,'n0'); return l
for i,(m,c) in enumerate((('a2','a3'),('g2','g3'),('m3','m5'),('k3','k4'))):
    def _p(m=m,c=c):
        l=L(28,36); l.r(0,0,28,36,'n0'); l.r(1,1,26,35,'m0'); l.r(3,3,22,33,m); l.vl(3,3,33,c); 
        for y in(6,20): l.r(6,y,16,11,m); l.hl(6,y,16,'n1'); l.vl(6,y,11,'n1'); l.hl(7,y+10,15,c)
        l.r(20,18,2,4,'s2'); l.p(13,10,'s3'); return l
    O[f'puerta_{i}']=_p
# --- cocheras ---
@obj
def pilar(): l=L(20,56); l.caja(0,0,20,55,'k3','k4'); l.vl(1,1,53,'k4'); l.r(1,32,18,16,'#b9a24a'); [l.p(x,y,'k0') for x in range(1,19) for y in range(32,48) if (x+y)%10<5]; l.r(1,0,18,6,'k2'); return l
@obj
def fluorescente(): l=L(34,7); l.r(0,0,34,4,'k2'); l.r(2,3,30,3,'#e6f4e6'); return l
@obj
def mancha(): l=L(26,14); l.el(12,7,11,5,'k1'); l.el(10,6,6,3,'n1'); l.p(20,11,'k1'); return l
@obj
def pozo(): l=L(40,34); l.el(19.5,20,19,12,'n0'); l.el(19.5,18,19,12,'b0'); l.el(19.5,17,16,9.5,'w0'); l.ruido(6,9,28,17,'k2',.14,3); l.ln(9,12,17,19,'n0'); l.ln(17,19,15,25,'n0'); l.ln(17,19,29,16,'n0'); [l.vl(x,10,3,'b1') for x in range(3,37,6)]; return l
@obj
def puerta_rampa(): l=L(80,46); l.r(0,0,80,46,'n0'); l.r(2,2,76,44,'k2'); [l.hl(2,y,76,'k3') or l.hl(2,y+1,76,'k1') for y in range(4,46,5)]; l.r(30,30,20,14,'n1'); l.hl(30,30,20,'s3'); return l
@obj
def trastero(): l=L(28,36); l.r(0,0,28,36,'n0'); l.r(1,1,26,35,'k1'); [l.hl(3,y,22,'k2') for y in range(4,34,3)]; l.r(20,18,4,5,'s1'); return l
if __name__=='__main__':
    import sys; from PIL import Image
    ns=[n for n in O if O[n].__module__==__name__ or n.startswith(('coche','rotulo','numero'))]; x=y=al=0; W=Image.new('RGBA',(620,620),C('w0'))
    for n in ns:
        q=O[n]().im
        if x+q.width+3>620: x=0; y+=al+3; al=0
        W.alpha_composite(q,(x,y)); x+=q.width+3; al=max(al,q.height)
    W.crop((0,0,620,y+al)).resize((1860,(y+al)*3),0).save('/tmp/o.png'); print(len(ns),y+al)
# sombrillas gigantes de la plaza de Olivos Borrachos: el poste, y aparte la tela, que deja ver lo que hay debajo
TOLDOS=[['#c8433a','#e8a23a','#3f8a5a'],['#3a6ea8','#e0c03e','#b0487e']]
for r in range(3,8):
    for c in range(3):
        def poste(r=r,c=c):
            h={3:4,4:5,5:5,6:6,7:6}[r]*16; l=L(8,h); l.vl(3,0,h,'k4'); l.vl(4,0,h,'k3'); l.r(1,h-3,6,3,'k2'); return l
        def tela(r=r,c=c):
            k=TOLDOS[r%2][c]; q=tuple(int(k[i:i+2],16) for i in(1,3,5)); n=r*32; l=L(n,n)
            for y in range(n):
                for x in range(n):
                    a,b=x+.5-n/2,y+.5-n/2; d=math.hypot(a,b)
                    if d<n/2: z=.86 if int((math.atan2(b,a)+math.pi)/math.tau*16)%2 else 1; z*=1.12-.3*(a+b+n/2)/n if d<n/2-2 else .6; l.p(x,y,tuple(min(255,int(v*z)) for v in q)+(185 if d<n/2-2 else 235,))
            l.el(n//2,n//2,2,2,'k5'); return l
        poste.__name__=f'parasol{r}_{c}'; tela.__name__=f'toldo{r}_{c}'; obj(poste); obj(tela)
