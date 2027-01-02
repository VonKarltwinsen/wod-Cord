"""Fachadas copiadas de las fotos de carlos (Rafael Pérez de Guzmán y av. Lagartijo), con rótulos inventados.
Cada módulo mide 3 casillas de ancho: 2 de alto en las plantas de pisos y 3 en los bajos. «z» anota lo que se enciende de noche."""
import json,os,random,zlib
from lienzo import *
from arte_mobiliario import texto,ancho
from arte_calle import hueco,CRIS,piedra
import arte_fina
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
BLANCO=('#d6d1c5','#e4e0d6','#c0baad','#8b8578'); CLARO=('#bd9a6c','#cbab7e','#a38256','#75593a'); CHAPA=('#aeb4b6','#c6cbcc','#8d9497','#5d6468'); OCRE=('#d3b071','#dfc088','#b8944f','#7f6434')
MAS={'blanco':BLANCO,'reciente':CLARO,'nave':CHAPA,'palmera':OCRE}            # barrios de alrededor: colores por confirmar con fotos
ESTILOS={**{k:('ventana','balcon','ciega') for k in MAS},'cal':('ventana','balcon','ciega'),'coso':('ventana','balcon','ciega'),'albero':('ventana','balcon','azul','ciega','corrida'),'naranja':('ventana','balcon','ciega'),'oscuro':('ventana','balcon','ciega')}
def muro(est,l,sem):
    if est=='albero': liso(l,ARENA,sem=sem)
    else: ladrillo(l,NAR if est=='naranja' else OSC,sem=sem)
def barrio(est,tipo,v):
    '''Bloque blanco de los setenta, ladrillo claro reciente, nave de polígono y bloque de Las Palmeras.'''
    c=MAS[est]; l=L(48,32); z=L(48,32); sem=v*7+len(tipo)
    if est=='nave':
        liso(l,c,sem=sem)
        for x in range(0,48,4): l.vl(x,0,32,c[2]); l.vl(x+1,0,32,c[1])       # chapa ondulada
        l.r(0,0,48,3,'#3f5f78' if v!=1 else '#8a4a3a'); l.hl(0,3,48,c[3])
        if tipo=='ventana': l.r(3,8,42,10,c[3]); l.r(4,9,40,8,CRIS); [l.vl(x,9,8,c[1]) for x in range(13,44,10)]; l.ln(8,16,14,9,'#45596b'); z.r(4,9,40,8,'#ffffff') if v==0 else None; [apaga(z,x,9,1,8) for x in range(13,44,10)]
        if tipo=='balcon': l.r(16,7,16,13,c[3]); [l.hl(17,y,14,c[1] if y%3 else c[3]) for y in range(8,19)]
        if tipo=='ciega' and v==2: l.ln(40,4,37,31,'#9a6a4a'); l.ln(41,4,39,24,'#9a6a4a')
        return l,z
    (ladrillo if est=='reciente' else liso)(l,c,sem=sem); bl=('#e3dfd5','#f1eee6','#c4bfb3','#8c8577')
    if est=='blanco' and tipo!='balcon': l.r(0,29,48,3,c[2]); l.hl(0,31,48,c[3])
    if tipo=='ventana':
        if est=='blanco': l.r(8,3,32,23,'#8f5f46' if v!=1 else '#7d858a'); l.hl(8,26,32,c[3])
        if est=='reciente': l.r(9,2,30,27,bl[0]); l.hl(9,29,30,c[3])
        hueco(l,13,5,22,19,[2,9,17][v],z if v<2 else None); l.r(11,25,26,2,bl[1]); l.hl(11,27,26,c[3])
        if est=='palmera':
            reja(l,z,12,4,24,22,'#5b6a72',5) if v==1 else None
            if v==0: l.hl(6,26,36,'#8f979a'); [l.r(x,27,5,5,q) for x,q in((8,'#d8d4cc'),(15,'#5b7fa3'),(23,'#b9443e'),(31,'#e0c060'))]      # ropa tendida
        if v==2 or est=='palmera' and v==1: aparato(l,z,36,20)
    if tipo=='balcon':
        hueco(l,6,1,36,26,[0,8,15][v],z); apaga(z,0,14,48,18)
        if est=='blanco': l.r(1,15,46,13,'#6f8a92'); l.ln(6,27,14,15,'#9ab2b8'); l.ln(26,27,34,15,'#9ab2b8'); l.hl(1,14,46,'#3f464a'); l.hl(1,28,46,'#3f464a'); [l.vl(x,14,14,'#3f464a') for x in(1,24,46)]; l.r(0,29,48,3,bl[0]); l.hl(0,31,48,bl[3])
        elif est=='reciente': l.r(0,14,48,15,bl[0]); l.hl(0,14,48,bl[1]); l.ruido(0,15,48,13,bl[2],.05,v); l.r(0,29,48,2,bl[2]); l.hl(0,31,48,bl[3])
        else: l.hl(1,14,46,'#3f5a4a'); [l.vl(x,14,14,'#3f5a4a') for x in range(1,47,3)]; l.hl(1,28,46,'#3f5a4a'); l.r(0,29,48,3,c[1]); l.hl(0,31,48,c[3]); [l.r(x,15,6,8,q) for x,q in((5,'#d8d4cc'),(13,'#7a4a8a'),(33,'#3f6b8a'))] if v!=1 else None
        if v==1: toldo(l,z,2,0,44,11,*{'blanco':('#3f6b5a','#d9d4c8'),'reciente':('#8a6a3a','#e2d6ba'),'palmera':('#3a5f8a','#dcd8c8')}[est])
    if tipo=='ciega':
        if v==0: l.vl(23,0,32,c[2]); l.vl(24,0,32,c[1]); l.vl(25,0,32,c[3])
        if v==1: hueco(l,18,8,12,12,3,z)
        if v==2 and est!='palmera': l.r(14,0,20,32,bl[0] if est=='reciente' else '#8f5f46'); l.vl(34,0,32,c[3])
    return l,z
def modulo(est,tipo,v):
    if est in MAS: return barrio(est,tipo,v)
    if est in('cal','coso'): return encalado(tipo,v) if est=='cal' else ruedo(tipo,v)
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
            a,b,d=('#4f2e24','#6e4535','#2f1a14') if tipo=='azul' else ('#5d3a2a','#7c5340','#38211a')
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
def encalado(tipo,v):
    '''Casas bajas del norte de Ciudad Jardín: cal, zócalo de color y rejas.'''
    c=('#ece7dc','#f7f4ec','#d8d1c2','#a9a08e'); l=L(48,32); z=L(48,32); liso(l,c,sem=v*3+len(tipo))
    if tipo=='ventana': hueco(l,15,5,18,20,[2,8,16][v],z if v<2 else None); reja(l,z,14,4,20,23,'#3b3f45',4); l.r(11,27,26,2,('#b9793f','#8f9aa6','#a5573b')[v]); l.hl(11,28,26,c[3])
    if tipo=='balcon':
        hueco(l,13,2,22,25,[0,8,14][v],z); l.r(8,27,32,3,'#cfc7b6'); l.hl(8,30,32,c[3])
        for x in range(8,40,3): l.vl(x,14,13,'#2e3238'); apaga(z,x,14,1,13)
        l.hl(8,14,32,'#2e3238'); [l.el(x,24,3,2,q) for x,q in((12,'g3'),(35,'g2'))]; l.p(12,23,'r4'); l.p(34,23,'#d6548c')
    if tipo=='ciega' and v==1: hueco(l,18,10,12,9,0,z)
    if tipo=='ciega' and v==2: l.el(24,14,5,5,'#c9793f'); l.el(24,14,3,3,'#e9dfc4')
    return l,z
def ruedo(tipo,v):
    '''Plaza de toros: arcos ocres sobre muro claro.'''
    c=('#ddd2b8','#e9e0ca','#c6b997','#8f8060'); l=L(48,32); z=L(48,32); liso(l,c,sem=v+len(tipo)); l.hl(0,0,48,c[3]); l.r(0,1,48,2,'#b8893f')
    l.r(12,12,24,20,'#3a3238'); l.el(24,13,12,9,'#3a3238'); l.r(9,13,3,19,'#b8893f'); l.r(36,13,3,19,'#b8893f')
    for a in range(-90,91,6):
        import math; x=24+13.5*math.sin(math.radians(a)); y=13-10*math.cos(math.radians(a)); l.r(int(x)-1,int(y)-1,3,3,'#b8893f')
    l.r(12,26,24,1,c[3]); [l.vl(x,26,6,'#8a7a5a') for x in range(13,36,4)]; l.vl(0,3,29,c[2]); l.vl(47,3,29,c[3]); z.r(12,8,24,17,'#ffffff') if v==1 else None
    return l,z
def cornisa(est):
    if est in('cal','coso'):
        l=L(16,16,'#ece7dc' if est=='cal' else '#ddd2b8'); l.r(0,0,16,5,'#a8583a' if est=='cal' else '#b8893f'); [l.vl(x,0,4,'#7d3d28' if est=='cal' else '#8f6a2c') for x in range(0,16,4)]; l.hl(0,5,16,'#8f8060'); l.hl(0,0,16,'#c9794f' if est=='cal' else '#d8ac62'); return l
    if est in MAS: l=barrio(est,'ciega',1)[0]; l=L(16,16); liso(l,MAS[est],sem=3); l.r(0,0,16,6,MAS[est][1]); l.hl(0,0,16,'#f1eee6'); l.hl(0,5,16,MAS[est][2]); l.hl(0,6,16,MAS[est][3]); return l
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
def casa(v):
    zoc=('#b9793f','#7f8f9f','#a5573b')[v]; b=B(1,('#ece7dc','#f7f4ec','#d8d1c2'),v+2,zoc); l=b.l
    if v==0: l.r(13,11,22,36,'#cfc7b6'); l.r(15,13,18,34,'#5b3424'); [l.vl(x,14,33,'#43261a') for x in(20,24,28)]; l.hl(15,30,18,'#43261a'); l.r(29,31,2,3,'#d9b45a'); l.caja(38,16,7,9,'#3f6fa6'); l.p(41,20,'w3')
    if v==1: b.cristal(13,10,22,22,'#cfc7b6',3); reja(l,b.z,12,9,24,25,'#3b3f45',4); [l.el(x,33,3,2,q) for x,q in((15,'g3'),(24,'g2'),(33,'g3'))]; l.p(15,32,'r4'); l.p(25,32,'#d6548c'); l.p(33,32,'r4')
    if v==2: b.cierre(6,13,36,('#8f9aa0','#a5b0b6','#6b757b')); l.r(4,10,40,3,'#cfc7b6')
    return b.fin()
def coso(v):
    c=('#ddd2b8','#e9e0ca','#c6b997'); b=B(1,c,v+1,'#b8893f'); l=b.l; l.r(10,12,28,35,'#7a2a22'); l.el(24,13,14,9,'#7a2a22'); [l.vl(x,8,39,'#5a1c18') for x in(17,24,31)]; l.r(7,13,3,34,'#b8893f'); l.r(38,13,3,34,'#b8893f'); l.hl(10,28,28,'#5a1c18')
    if v==0: l.r(10,12,28,35,'#8f8468'); l.el(24,13,14,9,'#8f8468'); l.r(12,14,24,33,'#a89c7c'); l.el(24,14,11,7,'#a89c7c')
    return b.fin()
def nave(v):
    b=B(1,CHAPA,v+2); l=b.l; [l.vl(x,0,48,CHAPA[2]) or l.vl(x+1,0,48,CHAPA[1]) for x in range(0,48,4)]
    if v==0: l.r(0,36,48,12,'#8c8a84'); l.ruido(0,36,48,12,'#7a7872',.1,3); l.hl(0,36,48,CHAPA[3])
    else: b.cierre(4,8,40,('#7f6a4a','#98825e','#5c4a32')); l.r(4,5,40,3,CHAPA[3])
    return b.fin()
NEG=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'datos','negocios.json'))) if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)),'datos','negocios.json')) else {}
def negocio(d,k):
    '''Un local real: su nombre con letra propia (ni logotipo ni teléfono) y un escaparate de su ramo.'''
    n=d['n']; R=R_(k*7+5); w=48*n; t=d['t']; cl=d['c']
    fondo=R.choice([('#cbbfa8','#d8cdb8','#b3a68e'),('#b9b4aa','#c6c1b7','#9f9a90'),('#d9d4c8','#e6e2d8','#c1bbad'),('#8f6a55','#a07a64','#775542'),('#6b6e75','#7a7d84','#575a60')]); zoc=R.choice([None,'#6f7a84','#7a4a38','#4a4d52'])
    b=B(n,fondo,k%3+1,zoc); l=b.l
    rot={'comida':[('#7a2030','#f5e2b8'),('#2b1a16','#f0c878'),('#1f4a34','#f0e4cc'),('#c9a24a','#2b1a16')],'belleza':[('#2b2530','#f0b8d8'),('#e9e5de','#8a3a6a'),('#5b2a78','#f0e4f4')],'moda':[('#e9e3d5','#3a2a2a'),('#26343a','#e8dcc0'),('#b9443e','#fbeedd')],
         'salud':[('#e9f0ee','#1f6e70'),('#1f6e8a','#eef6f6'),('#2f8a5a','#eef6ee')],'banco':[('#1d3f86','#e8ecf0'),('#b02a2a','#fbeedd'),('#2b2e36','#e0c060')],'super':[('#2f8a3a','#fff6c0'),('#d8502f','#fff6e0')],'taller':[('#2b2e36','#f0a030'),('#d8a020','#2b2e36')],'deporte':[('#1b1d26','#b8f060'),('#d9622b','#fbeedd')],'tienda':[('#3a5674','#eef0f0'),('#e9e3d5','#5d3a2a'),('#4d6b4a','#f0ead8'),('#26343a','#8fd6dc')]}[cl]
    f,c=R.choice(rot); m=R.choice(['k4','#2b2a30','#6b5a4a','#8f979a'])
    b.rotulo(2,1,w-4,13,t,f,c)
    pu=R.choice([0,n-1])*48+14                       # dónde cae la puerta
    if cl=='taller': b.cierre(6,16,w-34,('#7d8288','#969ba1','#585d63')); b.puerta(w-24,m,18,18)
    else:
        b.puerta(pu,m,20,17)
        for x0,x1 in((5,pu-5),(pu+25,w-5)):
            if x1-x0<12: continue
            b.cristal(x0,17,x1-x0,26,m,k%7+1,cl in('comida','tienda','super','moda'))
            if cl=='moda': [l.r(x,28,7,12,R.choice(['#8a3a4a','#3a5674','#c9a24a','#4d6b4a','#d9d4c8'])) or l.el(x+3,25,2,2,'#e0c0a0') for x in range(x0+4,x1-8,13)]
            if cl=='comida': l.hl(x0+1,38,x1-x0-2,'#c48d4e'); [l.r(x,33,3,5,R.choice(['#3f6b45','#c9a24a','#8a3a2a','#d9d4c8'])) for x in range(x0+3,x1-4,5)]
            if cl=='salud': cx=(x0+x1)//2; l.r(cx-1,24,4,12,c if f[1] in '123' else f); l.r(cx-5,28,12,4,c if f[1] in '123' else f)
            if cl=='super': [l.r(x,30,6,8,R.choice(['#d8503f','#e0a030','#3f9a50','#3a7fc0'])) for x in range(x0+2,x1-6,8)]; l.hl(x0+1,38,x1-x0-2,'#d9d4c8')
            if cl=='banco': l.r(x0+3,22,min(18,x1-x0-6),12,'#e9e8e2'); l.r(x0+5,25,min(12,x1-x0-10),2,f); l.hl(x0+5,30,min(10,x1-x0-10),'#8f979a')
            if cl=='deporte': l.ln(x0+3,40,x1-4,24,c); l.ln(x0+3,41,x1-4,25,c)
            if cl=='belleza': l.el((x0+x1)//2,30,6,7,'#e9d8d0'); l.el((x0+x1)//2,27,7,5,'#4a2a2a')
            if cl=='tienda': [l.r(x,y,5,4,R.choice(['#d6548c','#e0a030','#5b7fa3','#8a63b0','#d8503f','#3f9a50'])) for x in range(x0+3,x1-6,8) for y in(27,36)]
    if cl=='comida' and R.random()<.5: a,q=R.choice([('#a8501f','#e2cda4'),('#4d6b4a','#e2dcc4'),('#7a2030','#e9dfc4')]); toldo(l,b.z,2,13,w-4,7,a,q)
    return b.fin()
def de_la_fina(f):
    """Los bajos dibujados al doble se reducen a la mitad para la vista desde arriba."""
    def g():
        q=[]
        for a in f(): l=L(a.w//2,a.h//2); l.im=a.im.resize((l.w,l.h),0); l.px=l.im.load(); q.append(l)
        return q
    return g
BAJOS={n:de_la_fina(f) for n,f in arte_fina.BAJOS.items()}
for v in range(3): BAJOS[f'casa{v}']=(lambda v=v:casa(v))
for v in range(2): BAJOS[f'coso{v}']=(lambda v=v:coso(v))
for v in range(2): BAJOS[f'nave{v}']=(lambda v=v:nave(v))
for n,d in NEG.items(): BAJOS[n]=(lambda d=d,k=zlib.crc32(n.encode())%9973:negocio(d,k))      # cada local, siempre igual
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
        l,z=f(); q=luz(z,'blanca' if n.startswith(('portal','patio_p','zapateria','luminosa','ovalos')) else 'calida')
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
