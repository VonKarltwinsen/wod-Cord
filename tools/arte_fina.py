"""Los mismos suelos y fachadas al doble de detalle, solo para la vista en 3D: 32 píxeles por casilla y huecos con fondo.
Cada dibujo lleva el nombre del pequeño (art/casillas.json); el que no está aquí se ve en 3D con el pequeño. Hoja: art/finas.png + art/finas.json."""
import json,random
import numpy as np
from PIL import Image,ImageDraw
from lienzo import L,C
from arte_mobiliario import texto,ancho
R_=random.Random; N=32
def mezcla(a,b,t): a,b=C(a),C(b); return tuple(round(a[i]+(b[i]-a[i])*t) for i in range(3))+(255,)
def luzea(c,k): c=C(c); return tuple(max(0,min(255,round(v*k))) for v in c[:3])+(255,)
class F(L):
    """Lienzo con rectángulos rápidos, grano de verdad y la lista de huecos y salientes que levantará el 3D."""
    def __init__(s,w,h,c=None): L.__init__(s,w,h,c); s.d=ImageDraw.Draw(s.im); s.huecos=[]
    def r(s,x,y,w,h,c):
        if w>0 and h>0: s.d.rectangle((round(x),round(y),round(x+w)-1,round(y+h)-1),fill=C(c))
    def ln(s,x0,y0,x1,y1,c,g=1): s.d.line((x0,y0,x1,y1),fill=C(c),width=g)
    def el(s,cx,cy,rx,ry,c): s.d.ellipse((cx-rx,cy-ry,cx+rx,cy+ry),fill=C(c))
    def pol(s,p,c): s.d.polygon([tuple(q) for q in p],fill=C(c))
    def grano(s,x,y,w,h,sem,fuerza=.05,manchas=.04,paso=8):
        """Aclara y oscurece por puntos y por manchas grandes; no toca lo transparente."""
        x,y,w,h=int(x),int(y),int(w),int(h); g=np.random.default_rng(abs(sem)*7+3); a=np.asarray(s.im.crop((x,y,x+w,y+h))).astype(float); k=1+g.normal(0,fuerza,(h,w)).round(2)
        if manchas: m=g.normal(0,manchas,(h//paso+2,w//paso+2)); m[:,-1]=m[:,0]; k+=np.kron(m,np.ones((paso,paso)))[:h,:w]
        a[...,:3]=np.clip(a[...,:3]*k[...,None],0,255); s.im.paste(Image.fromarray(a.astype('uint8'),'RGBA'),(x,y)); s.px=s.im.load(); s.d=ImageDraw.Draw(s.im)
    def som(s,x,y,w,h,k):
        x,y,w,h=int(x),int(y),int(w),int(h)
        for j in range(max(y,0),min(y+h,s.h)):
            for i in range(max(x,0),min(x+w,s.w)): p=s.px[i,j]; s.px[i,j]=tuple(min(255,int(v*k)) for v in p[:3])+(p[3],)
    def hueco(s,x,y,w,h,fondo,canto='#6b6258'): s.huecos.append([x,y,w,h,fondo,canto])
    def t(s,x,y,t,c,esc=1): texto(s,x,y,t,c,esc)
    def centro(s,x,w,y,t,c,esc=1): s.t(x+(w-ancho(t,esc))//2,y,t,c,esc)
# --- materiales ---
def enlucido(l,c,x=0,y=0,w=None,h=None,sem=1): w=w or l.w; h=h or l.h; l.r(x,y,w,h,c); l.grano(x,y,w,h,sem,.035,.025)
def ladrillo(l,c,x=0,y=0,w=None,h=None,sem=1):
    w=w or l.w; h=h or l.h; R=R_(sem); junta=mezcla(c,'#b9a58e',.45) if sum(C(c)[:3])<330 else mezcla(c,'#8a6a50',.45); l.r(x,y,w,h,junta)
    for j in range(0,h,4):
        for i in range(-12,w,12):
            a=i+(6 if j//4%2 else 0); b=max(a,0); l.r(x+b,y+j,min(a+11,w)-b,min(3,h-j),luzea(c,R.uniform(.86,1.12)))
    l.grano(x,y,w,h,sem,.03,.02)
def sillar(l,x,y,w,h,c,sem,alto=16,largo=48,junta='#8d8a86'):
    """Aplacado de piedra de la mancomunidad: piezas grandes, juntas finas azuladas."""
    R=R_(sem); l.r(x,y,w,h,junta)
    for f,j in enumerate(range(0,h,alto)):
        for i in range(-largo,w,largo):
            a=i+(largo//2 if f%2 else 0); b=max(a,0); l.r(x+b,y+j,min(a+largo-1,w)-b,min(alto-1,h-j),luzea(c,R.uniform(.95,1.05)))
    l.grano(x,y,w,h,sem,.045,.03,6)
def granito(l,x,y,w,h,sem=1,c='#8f9398'): l.r(x,y,w,h,c); l.grano(x,y,w,h,sem,.13,0)
def cristal(l,z,x,y,w,h,sem=1,tinte='#26333f',enciende=True,visillo=False):
    for j in range(int(h)): l.r(x,y+j,w,1,mezcla(tinte,'#55697a',.42*(1-j/h)))
    R=R_(sem)
    for k in range(max(1,int(w)//26)):
        a=x+R.randrange(max(1,int(w)-8)); g=R.randint(2,5); p=[(a,y+h-1),(a+g,y+h-1),(min(x+w-1,a+g+h*.55),y),(min(x+w-1,a+h*.55),y)]; m=F(l.w,l.h); m.pol(p,'#8fa6b4'); v=Image.new('L',(l.w,l.h)); v.paste(46,(int(x),int(y),int(x+w),int(y+h))); al=m.im.getchannel('A'); l.im.paste(m.im,(0,0),Image.composite(v,Image.new('L',(l.w,l.h)),al)); l.px=l.im.load(); l.d=ImageDraw.Draw(l.im)
    if visillo: [l.r(x+i,y,1,h,'#a9aca6' if i%3 else '#8b9090') for i in range(0,int(w),2)]
    l.r(x,y,w,2,luzea(tinte,.55)); l.r(x,y,1,h,luzea(tinte,.7))
    if z and enciende: z.r(x,y,w,h,'#ffffff')
def tapa(z,x,y,w,h): z.r(x,y,w,h,(0,0,0,0))
def ventana(l,z,x,y,w,h,per=0,sem=1,marco='#dcdad3',fondo=.16,enciende=True,hojas=2):
    """Corredera de aluminio con la persiana bajada «per» píxeles, metida en el muro."""
    l.hueco(x,y,w,h,fondo); l.r(x,y,w,h,luzea(marco,.72)); l.r(x+1,y+1,w-2,h-2,marco); a=(w-4)/hojas
    for k in range(hojas): cristal(l,z,round(x+3+k*a),y+3,round(a)-2,h-6,sem+k,enciende=enciende,visillo=sem%3==k)
    for k in range(1,hojas): l.r(round(x+1+k*a),y+2,3,h-4,luzea(marco,.93)); l.r(round(x+3+k*a),y+2,1,h-4,luzea(marco,.6)); tapa(z,round(x+1+k*a),y,3,h)
    if per:
        for j in range(0,per,3): l.r(x+2,y+1+j,w-4,2,luzea('#cfcbbf',1.02 if j%2 else .98)); l.r(x+2,y+3+j,w-4,1,'#9a968b')
        l.r(x+2,y+1+per,w-4,2,'#e6e2d8'); l.som(x+2,y+3+per,w-4,3,.7); tapa(z,x,y,w,per+3)
    l.r(x+w-5,y+h//2,1,5,'#8f8d87')
def reja(l,z,x,y,w,h,c='#e4e0d4',paso=6,saliente=True):
    for k in range(x,x+w,paso): l.r(k,y,2,h,c); l.r(k+1,y,1,h,luzea(c,.7)); tapa(z,k,y,2,h)
    for yy in(y,y+h//2,y+h-2): l.r(x,yy,w,2,c); l.r(x,yy+1,w,1,luzea(c,.72)); tapa(z,x,yy,w,2)
def aparato(l,z,x,y):
    l.hueco(x,y,23,17,-.28,'#b9b6ad'); l.r(x,y,23,17,'#dcdad2'); l.r(x,y+16,23,1,'#9a978d'); l.el(x+8,y+8,7,7,'#9ba0a2'); l.el(x+8,y+8,5,5,'#5c6266'); [l.ln(x+8,y+8,x+8+a,y+8+b,'#8b9194') for a,b in((5,0),(-5,0),(0,5),(0,-5))]; [l.r(x+17,y+3+k*3,4,1,'#a9a69c') for k in range(4)]; tapa(z,x,y,23,17)
def toldo(l,z,x,y,w,h,a,b,vuelo=.75):
    """De lona a rayas; «vuelo» lo saca hacia la calle."""
    l.hueco(x,y,w,h,-vuelo,'toldo')
    for k in range(0,w,8): l.r(x+k,y,4,h,a); l.r(x+k+4,y,4,h,b)
    l.grano(x,y,w,h,x+w,.03,.02); l.r(x,y+h-5,w,1,luzea(a,.55)); l.som(x,y+h-4,w,4,.85); tapa(z,x,y,w,h)
def cierre(l,x,y,w,h,c='#9ea3a6',sem=1,fondo=.12):
    l.hueco(x,y,w,h,fondo); l.r(x,y,w,h,c)
    for j in range(0,h,4): l.r(x,y+j,w,1,luzea(c,1.14)); l.r(x,y+j+3,w,1,luzea(c,.66))
    l.grano(x,y,w,h,sem,.02,.03); l.r(x,y+h-4,w,4,luzea(c,.8)); l.r(x+w//2-4,y+h-3,8,2,'#3a3c40'); l.som(x,y,w,3,.55)
def rejilla(l,x,y,w,h,c='#7f858a',fondo=.05):
    l.hueco(x,y,w,h,fondo); l.r(x,y,w,h,luzea(c,.45)); [l.r(x+2,y+2+j,w-4,2,c) or l.r(x+2,y+2+j,w-4,1,luzea(c,1.2)) for j in range(0,h-4,4)]; l.r(x+w//2,y+1,2,h-2,luzea(c,.8))
def letrero(l,z,x,y,w,h,t,f,c,esc=2,lz=True,sale=-.08,canto=None):
    while esc>1 and ancho(t,esc)+6>w: esc-=1
    if sale: l.hueco(x,y,w,h,sale,canto or '#'+''.join('%02x'%v for v in luzea(f,.6)[:3]))
    l.r(x,y,w,h,f); l.grano(x,y,w,h,w,.02,0); l.r(x,y,w,1,luzea(f,1.25)); l.r(x,y+h-1,w,1,luzea(f,.6)); tx=x+(w-ancho(t,esc))//2; ty=y+(h-7*esc)//2; l.t(tx,ty,t,c,esc)
    if lz and z: z.t(tx,ty,t,'#ffffff',esc)
def puerta_cristal(l,z,x,y,w,h,marco='#2b2d33',sem=1,fondo=.2):
    l.hueco(x,y,w,h,fondo); l.r(x,y,w,h,marco); m=w//2
    for a in((0,1) if w>=40 else (0,)): q=m if w>=40 else w; cristal(l,z,x+3+a*m,y+3,q-5,h-8,sem+a)
    l.r(x+(m-4 if w>=40 else w-7),y+h//2,2,12,'#c9ccce'); tapa(z,x+(m-4 if w>=40 else w-7),y+h//2,2,12)
def escaparate(l,z,x,y,w,h,marco,sem=1,fondo=.14,tinte='#26333f',partes=0):
    l.hueco(x,y,w,h,fondo); l.r(x,y,w,h,marco); l.r(x,y,w,1,luzea(marco,1.3)); cristal(l,z,x+2,y+2,w-4,h-5,sem,tinte)
    for k in range(1,partes): a=x+round(k*w/partes); l.r(a-1,y,2,h,marco); tapa(z,a-1,y,2,h)
def genero(l,x,y,w,h,tipo,sem):
    """Lo que se ve tras el cristal."""
    R=R_(sem)
    if tipo=='ropa':
        for a in range(x+4,x+w-16,22): c=R.choice(['#8a3a4a','#3a5674','#c9a24a','#4d6b4a','#d9d4c8','#5d3a2a','#23262e']); l.pol([(a+2,y+h-26),(a+11,y+h-26),(a+15,y+h-17),(a+12,y+h-15),(a+11,y+h-5),(a+2,y+h-5),(a+1,y+h-15),(a-2,y+h-17)],c); l.el(a+6.5,y+h-31,3,4,'#e0c8ac'); l.r(a+6,y+h-5,2,5,'#8f8a80')
    if tipo=='zapatos':
        for j in range(y+6,y+h-7,9):
            l.r(x+2,j+6,w-4,1,'#c9c6bd')
            for a in range(x+4,x+w-9,9): c=R.choice(['#1f2126','#5d3a2a','#8a5a38','#b9b3a6','#31466b','#8a2f34','#6b6e75']); l.r(a,j+3,7,3,c); l.r(a,j+1,3,2,c); l.r(a,j+5,7,1,luzea(c,.6))
    if tipo=='cajas':
        for j in range(y+10,y+h-8,14): l.r(x+2,j+9,w-4,2,'#d9d6cc'); [l.r(a,j+9-k,7,k,R.choice(['#d8503f','#3a7fc0','#e6e4de','#e0a030','#8a63b0','#3f9a50','#d6548c'])) for a in range(x+4,x+w-9,10) for k in(R.randint(4,8),)]
    if tipo=='botellas':
        l.r(x+2,y+h-10,w-4,2,'#8a5a34'); [l.r(a,y+h-20,4,10,c) or l.r(a+1,y+h-23,2,3,c) for a in range(x+4,x+w-5,7) for c in(R.choice(['#3f6b45','#c9a24a','#8a3a2a','#b0b6b0']),)]
    if tipo=='dulces':
        l.r(x+2,y+h-9,w-4,2,'#c9c2b0'); l.r(x+2,y+h-20,w-4,1,'#c9c2b0'); [l.el(a,y+h-12,3.4,2.4,R.choice(['#d9a050','#b9743a','#e6c98a','#7a4a2c'])) or l.el(a+3,y+h-23,3,2.4,R.choice(['#d9a050','#b9743a','#f0e0c0'])) for a in range(x+7,x+w-6,10)]
    if tipo=='carteles':
        for a in range(x+5,x+w-14,20): l.r(a,y+R.randint(6,14),13,17,R.choice(['#e9e6dc','#dfe6e8','#e8d9b8'])); l.r(a+2,y+18,9,1,'#8b8f94'); l.r(a+2,y+21,7,1,'#8b8f94')
# --- suelos ---
def _baldosas(l,tam,c,junta,sem,var=.06,g=1,traba=False):
    R=R_(sem); l.r(0,0,N,N,junta); tonos=[R.uniform(1-var,1+var) for _ in range(99)]
    for j in range(0,N,tam):
        for i in range(-tam,N,tam): a=i+(tam//2 if traba and j//tam%2 else 0); k=((a%N)//max(1,tam//2)*7+j//tam*13)%99; l.r(max(a,0),j,min(a+tam-g,N)-max(a,0),tam-g,luzea(c,tonos[k]))
def acera(v):                    # panot gris de pastillas, con la junta de cada baldosa más marcada
    l=F(N,N,'#77756f'); R=R_(v+5)
    for y in(0,16):
        for x in(0,16):
            k=R.uniform(.95,1.05)
            for j in range(4):
                for i in range(4): l.r(x+i*4,y+j*4,3,3,luzea('#a3a19b',k*R.uniform(.97,1.03)))
            l.r(x,y+15,16,1,'#63615c'); l.r(x+15,y,1,16,'#63615c')
    l.grano(0,0,N,N,v+1,.035,.02); 
    if v==1: l.el(9,21,2,1.5,'#5f5d59'); l.el(25,7,1.5,1,'#6a6864')      # chicles pisados
    if v==2: l.som(4,2,22,14,.93)
    return l
def rosa(v): l=F(N,N); _baldosas(l,8,'#ad7f74','#7d574f',v+7,.10); l.grano(0,0,N,N,v,.05,.03); [l.r(x,y,1,3,'#6f7a4a') for x,y in((7,5),(15,20),(23,11))] if v==2 else None; return l
def rojizo(v):                   # franja central del callejón: adoquín rojizo a lo largo
    l=F(N,N,'#6f4a3c'); R=R_(v+3)
    for j in range(0,N,5):
        for i in range(-10,N,10): a=i+(5 if j//5%2 else 0); b=max(a,0); l.r(b,j,min(a+9,N)-b,min(4,N-j),luzea('#a06a55',R.uniform(.86,1.1)))
    l.grano(0,0,N,N,v,.05,.02); return l
def adoquin(v):                  # aparcamiento: pieza rectangular rojo oscuro
    l=F(N,N,'#35262a'); R=R_(v+9)
    for j in range(0,N,4):
        for i in range(-8,N,8): a=i+(4 if j//4%2 else 0); b=max(a,0); l.r(b,j,min(a+7,N)-b,3,luzea('#7a4c44',R.uniform(.8,1.12)))
    l.grano(0,0,N,N,v,.06,.03); [l.r(x,y,2,1,'#55603a') for x,y in((7,3),(20,11),(12,23),(28,19))] if v==1 else None; return l
def losa(v): l=F(N,N); _baldosas(l,16,'#b4aa9e','#8b8176',v+11,.04); l.grano(0,0,N,N,v,.035,.02); return l
def patio(v):                    # baldosa rosada de 40 cm con la junta de cemento; algunas filas, más claras
    l=F(N,N); _baldosas(l,16,['#b8988a','#bfa48f','#b28f85'][v],'#8a786e',v+13,.05); l.grano(0,0,N,N,v,.035,.025); l.r(0,15,N,1,'#998a7e'); l.el(20,9,4,2,'#c6bdb2') if v==2 else None; return l
def porche(v):                   # barro oscuro con cercos blancos de humedad
    l=F(N,N); _baldosas(l,16,'#86695a','#55443a',v+17,.07); l.grano(0,0,N,N,v,.06,.04)
    if v: R=R_(v); [l.el(x+8,y+8,R.uniform(3,6),R.uniform(3,6),mezcla('#86695a','#d6ccbf',.35)) for x,y in((0,0),(16,16))[:v]]; l.grano(0,0,N,N,v+5,.05,0)
    return l
def franja(v): l=F(N,N); _baldosas(l,16,'#b98a80','#8a645c',v+19,.05); l.grano(0,0,N,N,v,.035,.02); return l
def murete(v): l=F(N,N,'#e6e3da'); l.grano(0,0,N,N,v,.025,.02); return l
def jardin(v): l=F(N,N,'#3a2a20'); l.grano(0,0,N,N,v,.12,.05); return l
def asfalto(v,c='#3a3c43'):
    l=F(N,N,c); l.grano(0,0,N,N,v+2,.13,.035); R=R_(v)
    for _ in range(14): x,y=R.randrange(N),R.randrange(N); l.r(x,y,1,1,'#6b6e75')
    if v==1: l.ln(3,0,9,13,'#25262b'); l.ln(9,13,7,31,'#25262b'); l.ln(9,13,24,19,'#25262b')
    if v==2: l.r(6,9,18,13,'#2e3036'); l.grano(6,9,18,13,4,.09,0)
    return l
def _pintura(l,x,y,w,h,v):
    R=R_(v+3); l.r(x,y,w,h,'#c9c9c4'); l.grano(x,y,w,h,v,.05,.04)
    for _ in range(4): a,b=x+R.randrange(w),y+R.randrange(h); l.ln(a,b,min(x+w-1,a+R.randint(2,7)),min(y+h-1,max(y,b+R.randint(-4,4))),'#55575c')
    for _ in range(9): l.r(x+R.randrange(w-1),y+R.randrange(h-1),2,1,'#6b6d72')
def cebra(v): l=asfalto(0); _pintura(l,0,6,32,16,v); return l
def cebra_v(v): l=asfalto(0); _pintura(l,6,0,16,32,v); return l
def cesped(v,c='#3f6438'):
    l=F(N,N,c); l.grano(0,0,N,N,v+4,.10,.06,4); R=R_(v)
    for _ in range(46): x,y=R.randrange(N),R.randrange(N-3); l.r(x,y,1,R.randint(2,3),luzea(c,R.choice([.72,1.18,1.3])))
    [l.r(x,y,2,1,'#a5713a') for x,y in((7,9),(22,20),(13,27))] if v==1 else None; return l
def hierba(v):
    l=cesped(v,'#857f4e'); R=R_(v+8); [l.r(R.randrange(N),R.randrange(N-4),1,3,R.choice(['#5f6a3a','#b5a870','#a89a62'])) for _ in range(20)]; return l
def pista(v): l=F(N,N,'#35603f'); l.grano(0,0,N,N,v,.09,.02,4); return l           # césped artificial
def albero(v): l=F(N,N,'#b0905a'); l.grano(0,0,N,N,v,.07,.05); return l
def hormigon(v): l=F(N,N,'#8b857b'); l.grano(0,0,N,N,v,.04,.05); l.r(0,31,N,1,'#6d685f'); return l
def cubierta(v): l=F(N,N,'#85827b'); l.grano(0,0,N,N,v,.09,.04); return l
def balasto(v):
    l=F(N,N,'#5f5b56'); R=R_(v); [l.el(R.randrange(N),R.randrange(N),R.uniform(1,2.4),R.uniform(1,2),R.choice(['#7d7870','#8f8a80','#6f6a63','#4d4945'])) for _ in range(70)]; return l
def teja(v):
    l=F(N,N,'#9a5a44'); R=R_(v)
    for i in range(0,N,8): l.r(i,0,5,N,'#ab6a50'); l.r(i+1,0,1,N,'#c08066'); l.r(i+6,0,2,N,'#6b3c2e')
    for j in range(0,N,8): l.som(0,j+7,N,1,.72)
    l.grano(0,0,N,N,v,.06,.05,8); [l.r(R.randrange(0,N,8),R.randrange(0,N,8),5,7,'#85503c') for _ in range(2)]; return l
SUELOS=dict(acera=acera,rosa=rosa,rojizo=rojizo,adoquin=adoquin,losa=losa,patio=patio,asfalto=asfalto,cebra=cebra,cebra_v=cebra_v,cesped=cesped,hierba=hierba,pista=pista,albero=albero,hormigon=hormigon,cubierta=cubierta,balasto=balasto,teja=teja,porche=porche,franja=franja,murete=murete,jardin=jardin)
# --- pisos altos: los mismos huecos, en el mismo sitio, que en arte_fachadas ---
MURO={'albero':('#cbb18b',0),'naranja':('#bd6e45',1),'oscuro':('#84503f',1),'ladrillo':('#9d5b45',1),'beis':('#bda488',0),'crema':('#d2c3a5',0),'blanco':('#d6d1c5',0),'reciente':('#bd9a6c',1),'palmera':('#d3b071',0),'cal':('#ece7dc',0)}
def muro(l,est,sem,x=0,y=0,w=None,h=None): c,lad=MURO[est]; (ladrillo if lad else enlucido)(l,c,x,y,w,h,sem)
def maceta(l,x,y,sem=1):
    l.r(x,y,9,6,'#9c5236'); l.r(x,y,9,1,'#b9694a'); R=R_(sem); [l.r(x+R.randint(-1,9),y-R.randint(1,7),2,2,R.choice(['#3f6b3a','#587f45','#2f5030'])) for _ in range(14)]; [l.r(x+R.randint(0,8),y-R.randint(3,7),1,1,R.choice(['#d23c3e','#e7a0b8','#f0e0b0'])) for _ in range(3)]
def piso(est,tipo,v):
    l=F(96,64); z=F(96,64); sem=v*5+len(tipo); muro(l,est,sem); c=MURO[est][0]; bl='#dcd5c6'; neg=luzea(c,.62); lz=z if v<2 else None
    if est not in('albero','cal'): l.r(0,61,96,3,luzea(c,.86)); l.r(0,61,96,1,luzea(c,1.1))
    if tipo=='ventana':
        if est=='albero':                         # paños de enfoscado tostado, de suelo a techo, a los lados
            for x in(8,70): enlucido(l,'#b57f5c',x,0,18,64,sem+x); l.r(x,0,1,64,'#8f6147'); l.r(x+17,0,1,64,'#8f6147')
            X,Y,W,H,per=28,10,40,38,[6,20,36][v]
        elif est in('blanco','reciente'): enlucido(l,'#a06d52' if est=='blanco' and v!=1 else '#8d9296' if est=='blanco' else '#e3dfd5',16,4,64,56 if est=='reciente' else 46,sem); X,Y,W,H,per=26,10,44,38,[4,18,34][v]
        elif est=='cal': X,Y,W,H,per=30,10,36,40,[4,16,32][v]
        else: X,Y,W,H,per=24,10,46,36,[6,16,34][v]
        ventana(l,lz or z,X,Y,W,H,per,sem,enciende=v<2); l.hueco(X-4,Y+H,W+8,4,-.08,'#c9bfa8'); l.r(X-4,Y+H,W+8,4,bl); l.r(X-4,Y+H+3,W+8,1,neg); l.som(X-2,Y+H+4,W+4,3,.86)
        if est=='cal': reja(l,z,X-3,Y-2,W+6,H+4,'#3b3f45',7)
        elif est!='albero' and v==1: reja(l,z,X,Y,W,H,'#e4e0d4' if est!='palmera' else '#5b6a72',7)
        if est in('albero','naranja','oscuro','palmera') and v==(1 if est=='albero' else 0): aparato(l,z,72,38)
        if est=='palmera' and v==0: l.r(12,53,70,1,'#8f979a'); [l.r(x,54,9,9,q) for x,q in((16,'#d8d4cc'),(30,'#5b7fa3'),(46,'#b9443e'),(62,'#e0c060'))]
        if v==2 and est in('albero','naranja'): maceta(l,X+4,Y+H-6,3); maceta(l,X+W-14,Y+H-6,8)
    if tipo in('balcon','azul','corrida'):
        ventana(l,z,16,4,64,52,[4,14,26][v],sem,fondo=.1,hojas=3 if v==2 else 2); tapa(z,0,28,96,36); a={'azul':'#4f2e24','albero':'#5d3a2a'}.get('azul' if tipo=='azul' else est,'#33302f')      # en la calle de carlos todas son marrones
        l.hueco(0,0,0,0,0)
        if tipo!='corrida' and v==1: toldo(l,z,6,2,84,18,*(('#4d6b4a','#c9bfa0') if tipo=='azul' else ('#8a5334','#d6c6a6') if est in('albero','naranja','oscuro') else ('#3f6b5a','#d9d4c8') if est=='blanco' else ('#3a5f8a','#dcd8c8')))
        if tipo=='corrida' and v==2: [l.ln(x,6,x+8,48,'#ddd8cb') or l.ln(x+8,6,x,48,'#ddd8cb') for x in range(18,76,10)]; tapa(z,16,2,64,52)
        l.r(0,58,96,6,luzea(bl,.98) if est!='oscuro' else luzea(c,1.1)); l.r(0,63,96,1,luzea(bl,.6))
    if tipo=='ciega':
        if est=='albero' and v==2: enlucido(l,'#b57f5c',32,0,32,64,7); ventana(l,z,37,12,22,36,24,3)
        elif est=='naranja' and v<2: enlucido(l,bl,20,0,56,64,3); l.r(20,0,1,64,luzea(bl,.7)); l.r(75,0,1,64,luzea(bl,.7)); ventana(l,z,36,16,24,24,[0,10][v],2)
        elif v==1 or est in('naranja','oscuro') and v<2: ventana(l,z,36,16,24,22,[0,8][v%2],2)
        elif v==0: l.r(47,0,1,64,luzea(c,.8)); l.r(48,0,1,64,luzea(c,1.12)); l.r(49,0,1,64,neg)
        elif est=='cal': l.el(48,28,9,9,'#c9793f'); l.el(48,28,6,6,'#e9dfc4')
    l.huecos=[h for h in l.huecos if h[2]>0]; return l,z
def antepecho(est,tipo,v):
    """El frente del balcón, aparte: entre barrotes se ve lo de detrás. Se usan las 28 primeras filas."""
    c=MURO[est][0]; bl='#dcd5c6'; a={'azul':'#4f2e24','albero':'#5d3a2a'}.get('azul' if tipo=='azul' else est,'#33302f'); pleno=est in('naranja','reciente'); l=F(96,32,C(a)[:3]+(0,)); x0,w=0,96
    if pleno: enlucido(l,bl,0,0,96,32,v); l.r(0,0,96,3,luzea(bl,1.08)); l.r(0,3,96,1,luzea(bl,.8)); [l.r(k,8,1,18,luzea(bl,.92)) for k in range(9,96,23)]
    elif est=='blanco': l.r(0,0,96,28,'#7d969d'); [l.pol([(k,28),(k+6,28),(k+22,2),(k+16,2)],'#9ab2b8') for k in(8,48)]; [l.r(k,0,2,28,'#3f464a') for k in(2,47,92)]
    elif tipo=='corrida':                        # el balcón corrido de la foto: cristal ahumado entre perfiles marrones
        l.r(0,0,96,28,'#8b6f5c'); [l.pol([(k,27),(k+9,27),(k+20,3),(k+11,3)],'#a58c78') for k in(2,34,66)]; [l.r(k,0,2,28,a) for k in(0,31,63,94)]; [l.r(0,y,96,1,luzea(a,1.3)) for y in(9,18)]
    else: [l.r(k,0,3,28,a) or l.r(k,0,1,28,luzea(a,1.35)) for k in range(0,96,5)]
    if not pleno: l.r(0,0,96,3,a); l.r(0,0,96,1,luzea(a,1.35)); l.r(0,25,96,3,a)
    if v==0 and not pleno and tipo!='corrida': l.r(60,1,17,16,'#b9443e'); l.r(44,1,13,14,'#d9d3c4'); l.r(60,1,17,1,'#d8706a'); l.som(66,2,1,14,.85)
    if v==2 and tipo!='corrida': maceta(l,10,9,5); maceta(l,72,9,9)
    return l
# --- bajos ---
PIEDRA='#cbb089'
def base(n,c=None,sem=1):
    l=F(96*n,96); z=F(96*n,96)
    if c is None: sillar(l,0,0,l.w,96,PIEDRA,sem)
    elif c=='marron':                            # aplacado de mármol marrón de la foto
        sillar(l,0,0,l.w,96,'#5a382e',sem,24,32,'#3a221c'); R=R_(sem); [l.ln(x,y,x+R.randint(-9,12),y+R.randint(4,14),'#7a5344') for x,y in((R.randrange(l.w),R.randrange(90)) for _ in range(n*12))]
    elif c=='arenisca': arenisca(l,0,0,l.w,96,sem)
    else: enlucido(l,c,sem=sem)
    return l,z
def arenisca(l,x,y,w,h,sem=1):
    R=R_(sem); l.r(x,y,w,h,'#5d3a2c')
    for j in range(0,h,12):
        for i in range(0,w,12): l.r(x+i,y+j,min(11,w-i),min(11,h-j),R.choice(['#b0744e','#9c5f42','#c08a5e','#8a4f3a','#a96a4a']))
    l.grano(x,y,w,h,sem,.06,.03,4)
def fin(l,z,frente=True):
    if frente: l.r(0,0,l.w,3,'#d6c6a6'); l.r(0,3,l.w,1,'#7f6f58'); l.som(0,4,l.w,3,.8)
    l.r(0,94,l.w,2,'#6d6a66'); return l,z
def portal(n):
    """El de la mancomunidad: entrante con jambas de granito, puerta de madera y barrotes a dos hojas, y portero automático."""
    l,z=base(1,None,n); sillar(l,0,0,14,96,PIEDRA,n,12,28,'#8795a3'); sillar(l,82,0,14,96,PIEDRA,n+3,12,28,'#8795a3')
    granito(l,14,14,68,82,n+1); X,Y,W,H=20,20,56,74; l.hueco(X,Y,W,H,.55,'#85898e'); a='#5b3a2a'; l.r(X,Y,W,H,a)
    for x in(X+3,X+W//2+2):
        q=W//2-5
        for y,h in((Y+3,14),(Y+21,24),(Y+49,20)):
            cristal(l,z,x,y,q,h,n+x,'#2b3138'); l.r(x,y,q,1,'#3a2318')
            for k in range(x+1,x+q-1,5): l.r(k,y,2,h,'#8a5f3f'); l.r(k+1,y,1,h,'#4f3120'); tapa(z,k,y,2,h)
    [l.r(X,y,W,2,'#7c5238') for y in(Y+18,Y+46,Y+70)]; l.r(X+W//2-1,Y,2,H,'#38221a'); l.r(X+W//2+2,Y+38,3,8,'#d9b45a'); [l.r(x,y,3,3,'#c9a24a') for x in(X+1,X+W-4) for y in(Y+19,Y+47,Y+71)]
    l.hueco(85,40,8,20,-.05,'#5d6166'); l.r(85,40,8,20,'#aeb3b6'); l.r(85,40,8,1,'#dfe3e4'); [l.r(87+i*3,48+j*3,2,1,'#3a3d42') for i in range(2) for j in range(4)]; l.r(87,42,4,4,'#4a4f55')
    l.hueco(2,42,10,14,-.03,'#8f7a5c'); l.r(2,42,10,14,'#b89c74'); l.r(3,43,8,12,'#c4a881')
    if n: t=str(n); l.t(48-ancho(t)//2,5,t,'#5a4a38')
    return l,z if not fin(l,z) else z
def ojo():                       # ventana redonda con travesaño blanco
    l,z=base(1,None,4); l.el(48,40,18,18,'#a98f6b'); l.el(48,40,16,16,'#e6e2d6'); l.el(48,40,12.5,12.5,'#26333f'); z.el(48,40,12.5,12.5,'#ffffff'); l.pol([(40,48),(46,50),(56,32),(51,29)],'#3d4f5e'); l.r(33,38,31,4,'#efece2'); l.r(33,42,31,1,'#9a978c'); tapa(z,33,38,31,5); return fin(l,z)
def rejilla_(): l,z=base(1,None,6); rejilla(l,14,34,68,50,'#6f757c'); return fin(l,z)
def garaje(): l,z=base(1,None,3); l.hueco(6,14,84,82,.3,'#85705a'); l.r(6,14,84,82,'#4a3026'); [l.r(x,14,1,82,'#2e1d18') or l.r(x+1,14,1,82,'#5d3e32') for x in range(6,90,12)]; l.r(6,52,84,2,'#2e1d18'); l.el(26,32,7,7,'#e9ecee'); l.el(26,32,6,6,'#3a68a8'); l.r(25,28,2,8,'#f0f2f4'); l.r(20,42,12,16,'#d8702f'); l.r(23,45,6,6,'#b02a2a'); l.r(62,26,12,14,'#e9e6dc'); l.r(64,29,8,1,'#55585c'); l.r(64,32,8,1,'#55585c'); return fin(l,z)
def cafe():                      # Pastelería Rochel: pilares de arenisca, faja negra y cristal al ácido
    l,z=base(3,'arenisca',2); f='#2b211f'
    letrero(l,z,12,4,174,24,'CAFETERÍA',f,'#f0e8d8',2); [l.el(x,y,2,1.4,'#8a5a34') for x,y in((150,22),(156,18),(161,23),(168,16),(174,21),(179,24),(164,20))]; l.el(146,13,6,4,'#e9e2d2'); l.r(140,17,12,1,'#e9e2d2')
    l.hueco(12,30,174,64,.18,'#3a2a26'); l.r(12,30,174,64,f)
    for k in range(3): x=15+k*57; cristal(l,z,x,32,55,58,k,'#7d9487'); [l.r(x,y,55,1,'#a9bcb0') for y in(70,73,76,80,84)]
    genero(l,15,40,54,30,'dulces',3)
    puerta_cristal(l,z,129,30,55,66,'#3a2a26',8,.24)
    letrero(l,z,204,4,72,24,'ROCHEL',f,'#f0e8d8',2); cierre(l,204,30,72,66,'#8f8678',2); return fin(l,z)
def agencia():                   # Carsify y Win: mármol marrón, cristaleras y pantallas apagadas
    l,z=base(6,'marron',3); rejilla(l,18,46,60,46,'#3a3538'); letrero(l,z,100,5,74,26,'CARSIFY','#26343a','#e6ecec',2); puerta_cristal(l,z,110,34,56,62,'#1b1d26',2)
    letrero(l,z,190,5,160,26,'SOLUCIONES DIGITALES','#26343a','#e6ecec',1); l.hueco(190,34,160,60,.16,'#1b1d26'); l.r(190,34,160,60,'#1b1d26'); cristal(l,z,193,37,154,54,9,'#3a4650'); l.r(193,64,100,27,'#dfe3e3'); l.t(199,70,'EL FUTURO','#26343a',2); l.el(318,62,17,17,'#b9c2c6'); l.el(321,61,12,11,'#1f2b33'); l.pol([(300,91),(306,78),(330,78),(344,91)],'#cdd6da'); l.ln(314,56,326,53,'#5fd0d8',2)
    letrero(l,z,366,5,86,26,'WIN INNOVACIÓN','#e9e9e4','#26343a',1); puerta_cristal(l,z,376,34,60,62,'#eceae4',5); letrero(l,z,462,5,70,26,'PIXELS','#26343a','#8fd6dc',2); escaparate(l,z,464,34,48,58,'#8b9094',4); rejilla(l,524,46,44,46,'#5d4a42'); return fin(l,z)
def rejas():
    l,z=base(2,'#dedad0',2); l.r(0,74,192,22,'#8b939a'); l.grano(0,74,192,22,4,.08,0)
    for x in(16,108): ventana(l,z,x,26,68,46,10,x,'#c9c6bd',.1); reja(l,z,x-3,23,74,54,'#eeece4',8)
    return fin(l,z)
def clinica():
    l,z=base(2,'#bcb4a8',2); rejilla(l,10,8,26,20,'#8f8a80'); letrero(l,z,42,8,130,22,'CONSULTA MAXILOFACIAL','#1b2436','#e8ecf0',1); cierre(l,14,36,88,60,'#8a8074',3); l.hueco(118,34,58,62,.25); l.r(118,34,58,14,'#8a8074'); [l.r(118,y,58,1,'#6a6258') for y in(38,42,46)]; puerta_cristal(l,z,120,48,54,48,'#8f979a',3,.3); l.r(106,46,9,11,'#5b7fa3'); l.r(107,47,7,2,'#dfe6ea'); return fin(l,z)
def fisio():
    l,z=base(2,'#e8e6de',3); l.r(0,82,192,14,'#7d919c'); rejilla(l,8,7,42,16,'#2f6f6a'); l.t(66,7,'FISIOTERAPIA','#3a4650',2); cierre(l,12,30,46,66,'#2b8a8c',4,.1)
    l.hueco(74,28,106,58,.12,'#6f7f84'); l.r(74,28,106,58,'#8fa3a8'); cristal(l,z,77,31,100,52,2,'#4f6b70'); l.el(128,57,40,22,'#1f9486'); [l.ln(112+i*7,64,104+i*12,42,'#bfe6da',2) for i in range(5)]; l.r(104,62,44,6,'#bfe6da'); l.t(98,80,'ARETÉ','#dff2ea',1); return fin(l,z)
def tinta():                     # Mesana: blanco con las cristaleras moradas y la fila de figuras
    l,z=base(2,'#eceae2',2); l.t(60,6,'MESANA','#6a3a92',2); m='#6a2f8f'
    l.hueco(14,28,164,66,.14,'#4a1f68'); l.r(14,28,164,66,m)
    for x,w in((18,36),(60,66),(132,42)): cristal(l,z,x,31,w,12,x,'#3a3050'); cristal(l,z,x,46,w,45,x,'#4a4460'); l.r(x,58,w,20,'#b9bfc8'); [(l.el(a+3,61,2,2,c),l.r(a,64,6,7,c),l.r(a+1,71,1,5,c),l.r(a+4,71,1,5,c)) for a,c in zip(range(x+3,x+w-7,11),['#6a3a92','#8a4ab0','#5b3a7a','#7a3a9c','#6a3a92','#8a4ab0'])]
    l.r(94,31,3,60,m); tapa(z,94,31,3,60); l.r(98,60,2,10,'#e0d8e8'); return fin(l,z)
def zapatos():                   # Kiddoz: panel blanco con letras de colores y escaparate corrido
    l,z=base(4,'#cdb794',2); rejilla(l,8,5,82,28,'#9aa0a3'); l.hueco(6,35,86,58,-.04,'#cfcdc4'); l.r(6,35,86,58,'#f0eee6'); [l.t(18+i*11,46,t,q,2) for i,(t,q) in enumerate(zip('KIDDOZ',('#3f9a50','#d8503f','#3a7fc0','#e0a030','#8a63b0','#3f9a50')))]; l.t(32,62,'CALZADO','#6b7278',1); l.t(30,72,'INFANTIL','#6b7278',1); l.el(13,50,3,3,'#e0b090'); l.r(11,53,5,8,'#8a63b0'); l.r(10,61,2,5,'#3a7fc0'); l.r(15,61,2,5,'#3a7fc0')
    l.hueco(98,6,280,88,.2,'#8f979a'); l.r(98,6,280,88,'#aeb4b6'); cristal(l,z,101,9,274,26,1,'#50686c')
    for k in range(3): x=101+k*92; cristal(l,z,x,37,90,54,k+3,'#39474e'); l.r(x+40,38,49,20,'#a8383c') if k else None; genero(l,x,54,90,37,'cajas',k+2)
    return fin(l,z)
def bar():                       # El Cortijo: crema con molduras naranja y cierres oscuros
    l,z=base(3,'#e2d6bf',1); n='#c9561f'; l.r(0,70,288,26,n); l.grano(0,70,288,26,3,.05,.03); l.r(0,70,288,2,luzea(n,1.25)); letrero(l,z,60,4,130,18,'EL CORTIJO','#4a1f14','#ffb070',2)
    for x,w,y0,h in((10,82,26,42),(104,58,26,70),(176,60,26,42)): l.hueco(x-6,y0-6,w+12,6,-.08,n); l.r(x-6,y0-6,w+12,h+6,n); l.r(x-6,y0-6,w+12,1,luzea(n,1.3)); l.r(x-6,y0,1,h,luzea(n,.7))
    escaparate(l,z,10,26,82,42,'#4a2a1e',2); genero(l,12,28,78,38,'botellas',4); puerta_cristal(l,z,104,26,58,70,'#4a2a1e',4); escaparate(l,z,176,26,60,42,'#4a2a1e',6); genero(l,178,28,56,38,'botellas',9)
    l.hueco(248,24,34,72,.2,'#8a8074'); l.r(248,24,34,72,'#2b3a55'); [l.r(x,y,12,28,'#34476a') for x in(251,266) for y in(29,62)]; l.r(276,58,2,8,'#d9b45a'); return fin(l,z)
def ropa():
    l,z=base(3,'#d8ccb4',2); letrero(l,z,70,4,140,16,'CLAN LUI OUTLET','#b0282c','#f6efe2',1)
    for k,x in enumerate((8,104,200)): escaparate(l,z,x,26,80,68,'#4a3a30',x); genero(l,x+2,30,76,60,'ropa',k+2) if k!=1 else puerta_cristal(l,z,124,28,40,68,'#4a3a30',3); toldo(l,z,x-2,20,84,13,'#e4d6b4','#cdbb92',.9)
    return fin(l,z)
def farmacia():
    l,z=base(2,'#dbe2da',2); letrero(l,z,36,5,120,20,'FARMACIA','#1f5a3c','#9af0b4',2); escaparate(l,z,10,30,100,60,'#e6ebe4',3,partes=2); genero(l,12,34,96,54,'carteles',3); puerta_cristal(l,z,126,30,52,66,'#e6ebe4',4); l.r(54,38,10,30,'#4fb56a'); l.r(44,48,30,10,'#4fb56a'); return fin(l,z)
def tufisio():                   # Lagartijo: escaparate naranja
    l,z=base(2,'#c9c2b6',2); letrero(l,z,6,4,180,24,'TU FISIO','#d9562b','#fbeedd',2); escaparate(l,z,8,32,112,62,'#3a3430',2); l.pol([(12,90),(14,58),(26,42),(48,40),(66,52),(80,70),(104,90)],'#d9562b'); l.t(26,52,'TU FISIO','#fbeedd',1); [l.r(26,y,34,1,'#f6c8a8') for y in(62,65,68)]; puerta_cristal(l,z,130,32,52,64,'#3a3430',16); return fin(l,z)
def toldoverde():
    l,z=base(2,'#cdc0a8',2); l.r(0,80,192,16,'#a8886c'); l.grano(0,80,192,16,3,.06,.03)
    for x in(10,136): l.hueco(x,30,48,52,.08); l.r(x,30,48,52,'#e6e2d8'); cristal(l,z,x+3,33,42,46,x,'#7d9a98')
    puerta_cristal(l,z,70,28,54,68,'#4a4640',3); [l.ln(x,30,x+10,94,'#dedacd') or l.ln(x+10,30,x,94,'#dedacd') for x in range(72,116,10)]; toldo(l,z,4,10,184,18,'#55704c','#d9d0b4',.8); return fin(l,z)
def cercadeti():                 # la esquina de enfrente: blanca, con ondas mostaza y zócalo de lamas
    l,z=base(4,'#eceae4',2); [l.r(x,76,5,20,'#d9b35c') or l.r(x+5,76,1,20,'#a07f38') for x in range(0,384,6)]; l.r(0,74,384,2,'#c49a44')
    l.t(70,5,'CERCA DE TI','#3a4046',2); z.t(70,5,'CERCA DE TI','#ffffff',2)
    for x,w in((10,84),(150,84),(290,84)): escaparate(l,z,x,28,w,44,'#e9e7e0',x); genero(l,x+2,32,w-4,38,'carteles' if x==150 else 'ropa',x)
    cierre(l,104,24,36,72,'#8d9da6',3); puerta_cristal(l,z,246,24,34,72,'#e9e7e0',5)
    for x in(96,236): l.d.arc((x-16,50,x+14,84),200,350,fill=C('#cf9a3a'),width=4); l.d.arc((x+2,44,x+30,72),20,170,fill=C('#cf9a3a'),width=4)
    toldo(l,z,8,21,92,7,'#f2f0ea','#dad7ce',.35); toldo(l,z,144,21,96,7,'#f2f0ea','#dad7ce',.35); return fin(l,z)
def oficina():
    l,z=base(3,'#77706a',2); ladrillo(l,'#a85f3e',0,0,288,96,3); l.r(6,2,276,94,'#4d4a4c'); letrero(l,z,6,4,276,22,'OCASO SEGUROS','#1d3f86','#e8ecf0',2); [escaparate(l,z,x,30,w,62,'#2b56b0',x,tinte='#6f9a96') for x,w in((12,84),(154,122))]; l.r(200,42,38,28,'#e9e8e2'); l.r(204,46,16,12,'#3f9a50'); l.r(223,47,12,2,'#8b8f94'); l.r(223,52,10,1,'#8b8f94'); puerta_cristal(l,z,104,30,42,66,'#2b56b0',16); return fin(l,z)
def granate(): l,z=base(2,'#e6e0d6',2); l.r(0,72,192,24,'#7a2030'); l.grano(0,72,192,24,2,.05,.02); letrero(l,z,50,5,92,20,'BAR','#7a2030','#f0e0c0',2); escaparate(l,z,12,30,92,40,'#7a2030',4); genero(l,14,32,88,36,'botellas',2); puerta_cristal(l,z,124,30,50,66,'#7a2030',16); return fin(l,z)
def zapateria():                 # la esquina del callejón: la luz más fuerte de la calle, con rebajas, y el panel de rayas
    l,z=base(4,'#b9a38c',2)
    for k,x in enumerate((8,262)):
        l.hueco(x,6,114,86,.18,'#8f979a'); l.r(x,6,114,86,'#dfe2e2'); l.r(x+3,9,108,78,'#f4f3ec'); z.r(x+3,9,108,78,'#ffffff'); genero(l,x+3,10,108,78,'zapatos',k+3); genero(z,x+3,10,108,78,'zapatos',k+3)
        for q in(l,z): q.r(x+3,9,108,7,'#c4272c'); q.r(x+44,17,30,36,'#c4272c'); q.t(x+49,21,'-30',"#fff6ea",1); q.t(x+49,35,'REB.','#fff6ea',1)
    l.r(130,6,124,86,'#e9e7e0'); [l.r(130,y,124,5,'#1f1f22') for y in range(8,92,10)]; l.r(166,26,52,46,'#e9e7e0'); l.el(192,49,20,20,'#1f1f22'); l.el(192,49,17,17,'#e9e7e0'); l.pol([(178,54),(184,44),(192,49),(206,53),(206,57),(178,57)],'#1f1f22'); return fin(l,z)
def arcos():                     # el local de arcos azules del callejón
    l,z=base(2,'#2f4f9e',2); l.grano(0,0,192,96,2,.04,.04)
    for x in(10,72,134): l.hueco(x,34,48,62,.15,'#1d3474'); l.el(x+24,34,24,20,'#1d3474'); l.r(x,34,48,62,'#1d3474'); l.el(x+24,36,19,16,'#2b3340'); cristal(l,z,x+5,36,38,56,x); z.el(x+24,36,19,16,'#ffffff')
    l.r(0,6,192,3,'#d9a84a'); return fin(l,z)
def magenta():
    l,z=base(2,'#a82f74',2); l.grano(0,0,192,96,2,.04,.03)
    for x in(10,70,130): l.hueco(x,26,52,66,.12,'#6f1c4c'); l.r(x,26,52,66,'#6f1c4c'); cristal(l,z,x+3,29,46,60,x,'#5a3a3a'); [l.d.arc((x+6,32+k*17,x+46,58+k*17),200,340,fill=C('#f0c93a'),width=3) for k in range(3)]
    return fin(l,z)
def luminosa():                  # tienda blanca, muy iluminada
    l,z=base(2,'#e9e7e2',2); escaparate(l,z,8,10,112,82,'#dfe2e2',3,tinte='#c9cfd0',partes=2); genero(l,10,20,108,70,'carteles',4); puerta_cristal(l,z,130,10,54,86,'#dfe2e2',5); l.r(130,10,54,5,'#d8503f'); return fin(l,z)
def ovalos():                    # la vuelta de la zapatería: escaparate tras una persiana de óvalos
    l,z=base(2,'#b9a38c',2)
    for x in(6,100):
        l.hueco(x,8,86,86,.16,'#8f979a'); l.r(x,8,86,86,'#f4f3ec'); z.r(x,8,86,86,'#ffffff'); genero(l,x,8,86,86,'zapatos',x); genero(z,x,8,86,86,'zapatos',x)
        if x==6:
            p=F(192,96,'#5b5148'); [p.el(x+8+i*15+(7 if j%2 else 0),16+j*11,6,3.6,(0,0,0,0)) for j in range(8) for i in range(-1,7)]
            for q in(l,z): q.im.paste(p.im.crop((x,8,x+86,94)),(x,8),p.im.getchannel('A').crop((x,8,x+86,94))); q.px=q.im.load(); q.d=ImageDraw.Draw(q.im)
    return fin(l,z)
def generico_escaparate():       # los de toda la ciudad: cinco, uno por módulo
    l,z=base(5,'#c9bca4',4)
    for k,(c,g,a) in enumerate((('#6b5a4a','carteles',0),('#8f979a','cajas',1),('#3a3430','ropa',0),('#e6e2d8','dulces',1),('#4a4f55','carteles',0))):
        x=k*96; enlucido(l,['#c9bca4','#b9b2a6','#a89684','#cfc6b4','#b3aaa0'][k],x,0,96,96,k); escaparate(l,z,x+6,24,56,64,c,k); genero(l,x+8,28,52,56,g,k); puerta_cristal(l,z,x+66,24,26,72,c,k)
        if a: toldo(l,z,x+3,10,90,13,*(('#8a3a34','#e2d6c0') if k==1 else ('#55704c','#d9d0b4')),.7)
        else: l.hueco(x+4,8,88,13,-.07,'#55585c'); l.r(x+4,8,88,13,['#3a5674','','#5d3a2a','','#4a4d52'][k]); l.r(x+4,8,88,1,'#8b9094')
    return fin(l,z)
def generico_cierre():
    l,z=base(3,'#c4b79f',5)
    for k in range(3): x=k*96; enlucido(l,['#c4b79f','#b0a697','#a3917f'][k],x,0,96,96,k); cierre(l,x+8,22,80,74,['#9ea3a6','#7d8388','#8a8074'][k],k); l.r(x+6,14,84,8,'#5f6368'); l.r(x+6,14,84,1,'#9a9ea1')
    return fin(l,z)
def generico_piedra():
    l,z=base(3,None,6); return fin(l,z)
def mural(): l,z=base(1,'#cfa983',2); escaparate(l,z,10,20,76,68,'#4a3a2e',3); l.el(36,58,14,20,'#e6cfae'); l.el(62,52,11,16,'#c47a52'); l.ln(18,80,80,30,'#3f6b45',2); l.ln(22,84,84,38,'#587f45',2); return fin(l,z)
def cerrado(v):
    l,z=base(1,['#cdbb9c','arenisca','#aaa39a'][v],v+2); cierre(l,8,22,80,74,['#9ea3a6','#8b8f92','#7f858a'][v],v); l.hueco(6,14,84,8,-.06,'#55585c'); l.r(6,14,84,8,'#6b6f73'); l.r(6,14,84,1,'#9a9ea1')
    if v==0:
        for a,b in zip(((16,76),(28,40),(40,74),(52,38),(64,78)),((28,40),(40,74),(52,38),(64,78),(80,36))): l.ln(*a,*b,'#6a3590',3); l.ln(a[0]+1,a[1],b[0]+1,b[1],'#a06ac0',1)
    if v==2: l.r(36,42,26,18,'#efece3'); l.r(39,47,20,2,'#b9443e'); l.r(39,52,14,1,'#26272c')
    return fin(l,z)
def rejabaja(v):
    l=F(96,96); z=F(96,96); ladrillo(l,['#bd6e45','#84503f'][v],sem=9); ventana(l,z,20,20,56,44,12,3,fondo=.12); reja(l,z,18,18,60,50,'#2a2426' if v else '#e4e0d4',7); l.r(0,82,96,14,'#99928a'); l.grano(0,82,96,14,2,.06,0); aparato(l,z,70,1) if v==0 else None; l.r(0,94,96,2,'#6d6a66'); return l,z
def mayores(v):                  # el centro de enfrente, según el vídeo: muro liso rosado, zócalo de piedra y la franja de rejillas
    l,z=base(1,'#bcb0a4',v+5); l.r(0,0,96,5,'#a79c91'); l.r(0,5,96,1,'#7f766d'); l.hueco(0,40,96,14,.1,'#8a8178'); l.r(0,40,96,14,'#30343a'); [l.r(0,y,96,1,'#6d747a') for y in range(42,54,3)]; [l.r(x,40,5,14,'#a79c91') for x in(0,48)]
    sillar(l,0,64,96,32,'#c2b7a8',v+3,16,64,'#9a9084')
    if v==1: l.ln(20,86,30,70,'#55585c',2); l.ln(30,70,36,88,'#55585c',2); l.ln(36,88,48,68,'#55585c',2)
    if v==2: l.hueco(20,58,56,38,.2); l.r(20,58,56,38,'#8b9094'); cristal(l,z,24,61,23,35,2); cristal(l,z,50,61,23,35,3); letrero(l,z,16,14,64,16,'MAYORES','#bcb0a4','#4a4640',1,False,0)
    l.r(0,94,96,2,'#6d6a66'); return l,z
def _patio(sem): l,z=base(1,'#d3bb97',sem); l.r(0,88,96,8,'#b59a78'); l.r(0,88,96,1,'#9a8264'); l.grano(0,70,96,26,sem,.03,.05); return l,z
def patio_puerta(n):             # al patio: hondo, dos hojas marrones de cuatro cristales y el portero encendido
    l,z=_patio(n); X,W=14,68; l.hueco(X,8,W,88,1.1,'#c6ae8b'); l.r(X,8,W,88,'#3a241c'); m=W//2
    for a in(0,1):
        for y,h in((13,30),(51,36)): cristal(l,z,X+4+a*(m-1),y,m-7,h,n+a,'#39434a')
        l.r(X+3+a*(m-1),45,m-5,4,'#4f3226')
    l.r(X+m-1,10,2,84,'#241511'); l.r(X+m+2,47,9,3,'#15110f'); l.el(X+m+5,43,1.5,1.5,'#c9ccce'); [l.r(X,y,W,1,'#553a2c') for y in(9,90)]
    return fin(l,z,False)
def patio_ventana(v): l,z=_patio(v+4); ventana(l,z,22,16,52,17,0,v,'#8b8f94',.1,hojas=3); return fin(l,z,False)
def patio_liso(v):               # con su arco ciego
    l,z=_patio(v+7)
    if v: l.hueco(20,30,56,66,.08,'#b59a78'); l.el(48,34,28,22,'#c9b08c'); l.r(20,34,56,62,'#c9b08c')
    return fin(l,z,False)
def mayores_reja(v):             # el resto del centro de enfrente: ventanas estrechas, portón de lamas y reja con su cartel
    l,z=base(1,['#c4bfb6','#8d9196','#bcb0a4'][v],v+5); l.r(0,0,96,5,'#a79c91'); l.r(0,5,96,1,'#7f766d')
    if v==0: [ventana(l,z,x,18,14,56,0,x,'#8b9094',.1,hojas=1) for x in(12,70)]; sillar(l,0,80,96,16,'#8f8a82',3,16,64,'#77726a')
    if v==1: l.hueco(0,10,96,86,.12,'#6d7176'); [l.r(x,10,1,86,'#6d7176') or l.r(x+1,10,1,86,'#a5a9ad') for x in range(0,96,6)]; l.r(47,10,2,86,'#565a5f')
    if v==2: l.hueco(6,12,62,84,.15,'#8a8178'); l.r(6,12,62,84,'#3a3d42'); [l.r(6,y,62,2,'#7b8086') for y in range(12,96,5)]; l.r(36,12,2,84,'#55595f'); l.hueco(72,26,22,18,-.1,'#8fa39a'); l.r(72,26,22,18,'#2f8a6a'); l.r(72,26,22,6,'#e9ece9')
    l.r(0,94,96,2,'#6d6a66'); return l,z
BAJOS=dict(cafe=cafe,agencia=agencia,rejas=rejas,clinica=clinica,fisio=fisio,tinta=tinta,zapatos=zapatos,bar=bar,mural=mural,ropa=ropa,farmacia=farmacia,muevete=tufisio,toldoverde=toldoverde,turquesa=cercadeti,oficina=oficina,granate=granate,ojo=ojo,rejilla=rejilla_,garaje=garaje,
    zapateria=zapateria,arcos=arcos,magenta=magenta,luminosa=luminosa,ovalos=ovalos,escaparate=generico_escaparate,cierre=generico_cierre,piedra=generico_piedra,portal=lambda:portal(0))
for n in(0,1,3,5,7,9): BAJOS[f'portal{n}']=(lambda n=n:portal(n))
for v in range(3): BAJOS[f'cerrado{v}']=(lambda v=v:cerrado(v)); BAJOS[f'mayores{v}']=(lambda v=v:mayores(v))
for n in(0,1,3,5,7,9): BAJOS[f'patio_p{n}']=(lambda n=n:patio_puerta(n))
for v in range(2): BAJOS[f'patio_v{v}']=(lambda v=v:patio_ventana(v)); BAJOS[f'patio_l{v}']=(lambda v=v:patio_liso(v))
for v in range(3): BAJOS[f'mayores{v+3}']=(lambda v=v:mayores_reja(v))
for v in range(2): BAJOS[f'rejabaja{v}']=(lambda v=v:rejabaja(v))
ENCIENDE={'calida':('#ffd488','#f0a850'),'blanca':('#f5eed6','#d2ccae'),'tele':('#85bce6','#4373ab')}
def encendida(z,c):
    a=np.asarray(z.im).copy(); m=a[...,3]>0
    if not m.any(): return None
    y=np.where(m.any(1))[0]; k=((np.arange(a.shape[0])-y[0])/max(1,y[-1]-y[0]))[:,None,None]; A,B=(np.array(C(q)[:3],float) for q in ENCIENDE[c]); t=A*(1-k*.8)+B*k*.8
    a[...,:3]=np.where(m[...,None],np.clip(t*(a[...,:3]/255.),0,255),0); a[...,3]=np.where(m,255,0); q=F(z.w,z.h); q.im=Image.fromarray(a.astype('uint8'),'RGBA'); return q
def genera(d):
    hoja={}; orden=[]; idx={}; huecos={}
    def guarda(n,im):
        if not im.getbbox(): return
        b=im.tobytes()
        if b not in hoja: hoja[b]=len(orden); orden.append(im)
        idx[n]=hoja[b]
    def corta(n,l,x0=0):
        for y in range(l.h//N):
            for x in range(3): guarda(f'{n}/{x}/{y}',l.im.crop((x0+x*N,y*N,x0+x*N+N,y*N+N)))
    m=F(N,N); enlucido(m,'#e9e6dd',sem=3); enlucido(m,'#cdb083',0,17,N,15,4); m.r(0,16,N,1,'#a9a294'); m.r(0,29,N,3,'#a98d66'); m.r(0,0,N,1,'#f6f4ec'); guarda('muro/poyete/0',m.im)
    for n,f in SUELOS.items():
        for v in range(3): guarda(f'suelo/{n}/{v}',f(v).im)
    for est in MURO:
        for t in('ventana','balcon','ciega')+(('azul','corrida') if est=='albero' else ()):
            for v in range(3):
                l,z=piso(est,t,v); corta(f'fachada/{est}/{t}/{v}',l)
                if t in('balcon','azul','corrida'): corta(f'vuelo/{est}/{t}/{v}',antepecho(est,t,v))
                if l.huecos: huecos[f'fachada/{est}/{t}/{v}']=l.huecos
                for c in ENCIENDE:
                    q=encendida(z,c)
                    if q: corta(f'luz/{est}/{t}/{v}/{c}',q)
    for n,f in BAJOS.items():
        l,z=f(); q=encendida(z,'blanca' if n.startswith(('portal','patio_p','zapateria','luminosa')) else 'calida')
        for k in range(l.w//96):
            corta(f'bajo/{n}/{k}',l,k*96); h=[[x-k*96,*r] for x,*r in l.huecos if x<k*96+96 and x+r[1]>k*96]
            if h: huecos[f'bajo/{n}/{k}']=h
            if q: corta(f'luz/bajo/{n}/{k}/calida',q,k*96)
    W=64; A=Image.new('RGBA',(W*N,-(-len(orden)//W)*N),(0,0,0,0)); [A.paste(im,(i%W*N,i//W*N)) for i,im in enumerate(orden)]
    A.save(f'{d}/finas.png'); json.dump(dict(casillas={n:[i%W,i//W] for n,i in idx.items()},huecos=huecos),open(f'{d}/finas.json','w'),separators=(',',':')); print('finas',len(idx),'casillas,',len(orden),'distintas',A.size)
if __name__=='__main__':
    import os,sys
    g=[[piso(e,t,v)[0] for t in('ventana','balcon','ciega')+(('azul','corrida') if e=='albero' else ()) for v in range(3)] for e in('albero','naranja','oscuro','blanco')]; cur=[]; w=0
    for n,f in BAJOS.items():
        b=f()[0]
        if w+b.w>1440: g.append(cur); cur=[]; w=0
        cur.append(b); w+=b.w+4
    g.append(cur); g.append([f(v) for f in SUELOS.values() for v in range(3)][:45]); S=F(1460,sum(r[0].h+4 for r in g),'#101014'); y=0
    for f in g:
        x=0
        for m in f: S.im.paste(m.im,(x,y)); x+=m.w+(4 if m.h==96 else 0)
        y+=f[0].h+4
    S.im.save('/tmp/h.png')
