"""Vistas desde el balcón (norte: bloques, campanario y Sierra Morena), interfaz y luces."""
import os,random,math
from PIL import Image
from lienzo import *
from fuente import M
W,H=560,150
def texto_v(l,x,y,s,c):
    for ch in s:
        m=M[ch]
        for j,f in enumerate(m):
            for i,v in enumerate(f):
                if v: l.p(x+i,y+j-3,c)
        y+=10
def sierra():
    l=L(W,H); R=random.Random(2); h=[0]*W
    for x in range(W): h[x]=int(36+5*math.sin(x/83+1)+3*math.sin(x/37))      # campiña: lomas suaves hacia el sur
    for x in range(W): l.vl(x,H-h[x]-46,h[x]+46,'#1b1a33'); l.p(x,H-h[x]-46,'#2b2a4a')
    for _ in range(26): x=R.randrange(W); l.p(x,H-46-R.randint(4,24),'#c98a45')
    for x in(300,301): l.vl(x,H-h[x]-58,13,'#1b1a33')       # antena
    l.p(300,H-h[300]-59,'#d23c3e'); return l
def bloque(l,m,x,base,w,pisos,tono,R,cerca):
    fh=14 if cerca else 9; h=pisos*fh+6; y=base-h; pared,luz,osc=tono
    l.r(x,y,w,h+60,pared); l.vl(x,y,h+60,luz); l.vl(x+w-1,y,h+60,osc); l.r(x-1,y-2,w+2,3,osc); l.hl(x-1,y-2,w+2,luz)
    for p in range(pisos+4):
        yy=y+5+p*fh; 
        if cerca: l.hl(x,yy+11,w,osc)
        k=x+4
        while k<x+w-8:
            ww,hh=(7,8) if cerca else (4,5)
            l.r(k,yy,ww,hh,'#0d0c18')
            if yy+hh<H: m.r(k,yy,ww,hh,(R.randint(1,255),R.randint(0,255),0,255))
            if cerca:
                pe=R.choice([0,0,2,4,7]); l.r(k,yy,ww,pe,luz)         # persiana a medias
                if pe: m.r(k,yy,ww,pe,(0,0,0,0))
                if R.random()<.28: l.poli([(k-1,yy-1),(k+ww,yy-1),(k+ww+1,yy+4),(k-2,yy+4)],R.choice(['#26392f','#26392f','#3c2a22'])); m.r(k-2,yy-1,ww+4,6,(0,0,0,0))
                if R.random()<.5: l.hl(k-1,yy+8,ww+2,'#05040a'); [l.p(q,yy+6,'#05040a') or l.p(q,yy+7,'#05040a') for q in range(k-1,k+ww+1,2)]
                if R.random()<.14: l.r(k+ww+1,yy+4,4,4,'#4a4758')
            k+=ww+(7 if cerca else 5)
    for _ in range(3 if cerca else 1):                     # antenas
        a=x+R.randint(3,w-4); n=R.randint(6,13); l.vl(a,y-2-n,n,osc); l.hl(a-3,y-1-n,7,osc); l.hl(a-2,y+1-n,5,osc)
    if R.random()<.6: l.r(x+w//2,y-9,9,8,osc); l.hl(x+w//2,y-9,9,luz)
def genera(d):
    os.makedirs(f'{d}/ciudad',exist_ok=True); os.makedirs(f'{d}/interfaz',exist_ok=True)
    sierra().im.save(f'{d}/ciudad/sierra.png'); R=random.Random(1927)
    l=L(W,H); m=L(W,H); ton=[('#2a2740','#37334f','#1f1c31'),('#2f2a3c','#3c364a','#221e2d'),('#26263c','#323250','#1b1b2c')]; x=-4
    l.r(0,92,W,H-92,'#1f1c31')                                  # entre bloque y bloque se ve más ciudad, no el cielo
    while x<W:
        w=R.randint(26,46); bloque(l,m,x,H-26,w,R.randint(4,7),R.choice(ton),R,False); x+=w+R.randint(-2,5)
    # campanario con cruz
    c='#211d30'; l.r(196,42,16,80,c); l.vl(196,42,80,'#3a3450'); l.poli([(194,42),(213,42),(204,20)],c); l.vl(204,10,11,c); l.hl(201,13,7,c); l.arco(200,48,8,14,'#3a3450','#0a0814'); l.r(203,55,2,4,'#6b5a3a')
    l.im.save(f'{d}/ciudad/lejos.png'); m.im.save(f'{d}/ciudad/lejos_ventanas.png')
    l=L(W,H); m=L(W,H); ton=[('#3b2a33','#52394a','#2a1d27'),('#36323f','#4a4456','#26232f'),('#40302f','#573f3f','#2c2022')]
    for x,w,p in((-6,64,5),(66,76,6),(150,52,4),(232,84,5),(322,60,7),(388,78,5),(474,92,6)): bloque(l,m,x,H-6,w,p,R.choice(ton),R,True)
    l.r(305,44,13,66,'#0a0710'); l.r(317,50,6,2,'#26232f'); l.r(317,100,6,2,'#26232f')
    l.im.save(f'{d}/ciudad/cerca.png'); m.im.save(f'{d}/ciudad/cerca_ventanas.png')
    # el otro lado del patio, visto desde el balcón del 2.º 1
    l=L(W,H); m=L(W,H); R=random.Random(33); y0=36; pie=121
    l.r(0,y0,W,9,'#7d4634'); [l.vl(x,y0,9,'#61342a') for x in range(0,W,4)]; l.hl(0,y0,W,'#9c5e47'); l.r(0,y0+9,W,pie-y0-9,'#a8916c'); l.ruido(0,y0+9,W,pie-y0-9,'#97805d',.1,3); l.hl(0,y0+9,W,'#c6ae87'); l.hl(0,y0+10,W,'#6b573f')
    for k in range(0,W,17):
        t=['v','b','b','v'][k//17%4]
        for p in range(5):
            yy=y0+13+p*15; x=k+3; l.hl(k,yy+11,17,'#85704f'); w=10 if t=='v' else 13; x=k+(17-w)//2; l.r(x,yy,w,8 if t=='v' else 10,'#0d0c18'); m.r(x,yy,w,8 if t=='v' else 7,(R.randint(1,255),R.randint(0,255),0,255)); pe=R.choice([0,0,2,3,6]); l.r(x,yy,w,pe,'#b9ab97'); m.r(x,yy,w,pe,(0,0,0,0))
            if t=='b':
                l.r(k,yy+6,17,5,'#4c5c62'); l.hl(k,yy+6,17,'#8d979a'); m.r(k,yy+6,17,5,(0,0,0,0))
                if R.random()<.2: l.r(k+1,yy-1,15,4,R.choice(['#2f4f3c','#7c674c'])); m.r(k+1,yy-1,15,4,(0,0,0,0))
    l.r(0,pie,W,H-pie,'#6a4334'); l.ruido(0,pie,W,H-pie,'#59382c',.15,4); l.r(20,pie+6,190,23,'#2c4232'); l.r(44,pie+9,104,13,'#a59f92'); l.r(46,pie+11,100,10,'#1f5f68'); [l.hl(R.randrange(48,134),R.randrange(pie+12,pie+20),R.randint(4,9),'#4b9a9b') for _ in range(14)]
    for x in list(range(8,W,46)): 
        if 40<x<150: continue
        l.r(x,pie+2,2,12,'#33211d'); l.el(x,pie-3,9,8,'#243a2c'); l.el(x-2,pie-5,5,4,'#35523a'); [l.p(x+R.randint(-7,7),pie-3+R.randint(-5,5),'#c9782c') for _ in range(5)]
    l.im=Image.blend(Image.new('RGBA',(W,H),(4,4,16,255)),l.im,.42); [l.im.putpixel((x,y),(0,0,0,0)) for y in range(y0) for x in range(W)]      # el motor lo aclara de día
    l.im.save(f'{d}/ciudad/enfrente.png'); m.im.save(f'{d}/ciudad/enfrente_ventanas.png')
    n=L(13,66); [n.vl(x,0,66,'#5a1020') for x in(0,12)]; n.hl(0,0,13,'#5a1020'); n.hl(0,65,13,'#5a1020'); texto_v(n,4,5,'HOSTAL','#ff5a78'); n.im.save(f'{d}/ciudad/neon.png')
    # luces (radiales, en escalones para que parezcan pixel art)
    for nom,t in(('luz_farola',256),('luz_grande',160),('luz_media',96),('luz_chica',48)):
        im=Image.new('RGBA',(t,t)); px=im.load()
        for y in range(t):
            for x in range(t):
                r=math.hypot(x-t/2+.5,(y-t/2+.5)*1.12)/(t/2); v=max(0,1-r)**1.5; px[x,y]=(255,255,255,int(255*v))
        im.save(f'{d}/interfaz/{nom}.png')
    im=Image.new('RGBA',(96,112)); px=im.load()            # haz de ventana
    for y in range(112):
        k=18+y*.22
        for x in range(96):
            u=abs(x-47.5); v=max(0,1-y/112)**1.1*(1 if u<k else max(0,1-(u-k)/5)); v*=.45 if abs(u-1)<2 or 30<y<34 else 1; px[x,y]=(255,255,255,int(210*v))
    im.save(f'{d}/interfaz/luz_ventana.png')
    # marco gótico 9 piezas (24x24, borde 8)
    l=L(24,24); l.r(1,1,22,22,'#0d0913'); l.r(0,3,24,18,'#0d0913'); l.r(3,0,18,24,'#0d0913')
    for a in(0,1):
        f=(lambda x,y:(x,y)) if a==0 else (lambda x,y:(y,x))
        for k in range(3,21):
            for z,c in((0,'#050308'),(1,'#8d8074'),(2,'#26080f'),(23,'#050308'),(22,'#5d5148'),(21,'#26080f')): l.p(*f(k,z),c)
    for sx in(0,1):
        for sy in(0,1):
            q=lambda x,y,c: l.p(23-x if sx else x,23-y if sy else y,c)
            for x in range(8):
                for y in range(8):
                    if x+y<3: q(x,y,(0,0,0,0))
            for x,y,c in((0,3,'#050308'),(3,0,'#050308'),(1,2,'#050308'),(2,1,'#050308'),(1,3,'#b9ab97'),(3,1,'#b9ab97'),(2,2,'#b9ab97'),(3,3,'#a5222f'),(4,4,'#d23c3e'),(5,5,'#761726'),(4,3,'#761726'),(3,4,'#761726'),(5,3,'#b9ab97'),(3,5,'#b9ab97'),(6,4,'#8d8074'),(4,6,'#8d8074')): q(x,y,c)
    l.im.save(f'{d}/interfaz/marco.png')
    l=L(24,24,'#1a0a12'); l.hl(0,0,24,'#4a0e1c'); l.hl(0,23,24,'#4a0e1c'); l.r(0,1,2,22,'#d23c3e'); l.im.save(f'{d}/interfaz/seleccion.png')
    # icono
    i=L(32,32,'#0d0913'); i.el(16,16,14,14,'#761726'); i.el(16,16,13,13,'#1b1024'); i.arco(8,5,16,24,'#dccfb8','#a5222f'); i.r(15,9,2,17,'#0d0913'); i.r(11,14,10,2,'#0d0913'); i.im.resize((256,256),0).save(f'{d}/icono.png')
if __name__=='__main__':
    d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art'); genera(d)
    v=Image.new('RGBA',(W,H),C('#141328'))
    for n in('sierra','lejos','cerca'): v.alpha_composite(Image.open(f'{d}/ciudad/{n}.png'))
    for n in('lejos','cerca'):
        q=Image.open(f'{d}/ciudad/{n}_ventanas.png'); p=q.load()
        # solo vista previa
        for y in range(H):
            for x in range(W):
                if p[x,y][3] and p[x,y][0]<70 and (n=='cerca' or Image.open): v.putpixel((x,y),C('s2' if p[x,y][1]<180 else 'a3'))
    v.alpha_composite(Image.open(f'{d}/ciudad/neon.png'),(305,44)); v.resize((W*3,H*3),0).save('/tmp/v.png')
