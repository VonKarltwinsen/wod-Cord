"""El teléfono en la mano: fondo de pantalla, iconos de las apps y la mano que lo sujeta (art/interfaz/movil_*.png).
Todo va al doble de detalle que los menús: dos píxeles de dibujo por cada píxel de la pantalla del móvil (168x332).
La mano y la manga van en gris: el juego las tiñe con la piel y la ropa de cada cual.  python3 tools/arte_movil.py"""
import os,math
import numpy as np
from PIL import Image,ImageDraw
AQ=os.path.dirname(os.path.abspath(__file__)); DE=AQ+'/../art/interfaz/'
S=4                                     # se dibuja a cuatro veces y se reduce
MANO=(-30,150,300,330)                  # trozo que ocupa la mano, medido desde la esquina del móvil: x, y, ancho, alto
ICONOS=['guasa','navega','camara','mapas','linterna','calendario','notas','fotos','tiempo','ajustes']

def capsulas(l,gris=.86,pasos=7):
    """Volúmenes redondos: cada grupo es una lista de (x0,y0,r0,x1,y1,r1) que se funden como carne, con el borde solo por fuera.
    La luz viene de arriba a la izquierda, del cristal."""
    x0,y0,w,h=MANO; Y,X=np.mgrid[0:h*2,0:w*2]; X=X/2+x0+.25; Y=Y/2+y0+.25; tono=np.zeros(X.shape); hay=np.zeros(X.shape,bool)
    for grupo in l:
        Z=np.full(X.shape,-1.)
        for a,b,r0,c,d,r1 in grupo:
            L=(c-a)**2+(d-b)**2; t=np.clip(((X-a)*(c-a)+(Y-b)*(d-b))/max(L,1e-6),0,1); r=r0+(r1-r0)*t; q=r*r-(X-(a+(c-a)*t))**2-(Y-(b+(d-b)*t))**2; z=np.where(q>0,np.sqrt(np.maximum(q,0)),-1.)
            k=7.; m=np.clip(.5+.5*(z-Z)/k,0,1); Z=np.where((Z<0)|(z<0),np.maximum(Z,z),Z+(z-Z)*m+k*m*(1-m)*.5)      # unión suave
        en=Z>0; zz=np.where(en,Z,0); gy,gx=np.gradient(zz,.5); nl=np.sqrt(gx*gx+gy*gy+1); luz=np.clip(.50+.36*(1/nl)+.30*(gx*.75+gy*.55)/nl,0,1)
        fuera=~en; borde=np.zeros(en.shape,bool)
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): borde|=np.roll(fuera,(dy,dx),(0,1))
        luz=np.where(en&borde,luz*.5,np.round(luz*pasos*2)/pasos/2); tono=np.where(en,luz,tono); hay|=en
    im=np.zeros(X.shape+(4,),np.uint8); im[...,:3]=(np.clip(tono*gris*1.25,0,1)*255)[...,None]; im[...,3]=hay*255
    return Image.fromarray(im)

def mano():
    dedos=[(178,7.5),(197,8.3),(216,8.0),(234,6.8)]
    pulgar=[(206,292,24,202,262,16.5),(202,262,16.5,194,228,12.5),(194,228,12.5,186,206,10.5),(186,206,10.5,183,196,8.5)]
    atras=[[(40,y+6,r+1,-8,y+2,r)] for y,r in dedos]+[pulgar+[(60,290,20,150,300,40),(150,290,40,186,266,25),(150,300,40,196,318,34),(196,318,34,236,390,29),(236,390,29,276,470,31)]]
    delante=[[(-9,y+2,r,-4,y,r-.4)] for y,r in dedos]
    a=capsulas(atras); d=capsulas(delante); solo=capsulas([pulgar]); n=np.array(a); n[np.array(solo)[...,3]==0]=0; d.alpha_composite(Image.fromarray(n))      # el pulgar, el mismo de la mano, pasa por delante
    q=lambda x,y:(int((x-MANO[0])*2),int((y-MANO[1])*2))
    u=Image.new('RGBA',(30,40),(0,0,0,0)); ImageDraw.Draw(u).rounded_rectangle([6,5,22,28],8,fill=(252,244,240,255),outline=(150,138,134,255)); u=u.rotate(14,resample=Image.NEAREST); d.alpha_composite(u,q(177,189))
    g=ImageDraw.Draw(d)
    for k in(0,6): x,y=q(186,222+k); g.arc([x,y,x+30,y+12],205,320,fill=(132,122,118,255))                # los pliegues del nudillo
    a.save(DE+'movil_mano.png'); d.save(DE+'movil_dedos.png'); capsulas([[(222,362,37,290,480,48)]],.9,6).save(DE+'movil_manga.png')

def fondo():
    w,h=336,664; az=np.random.default_rng(7); Y,X=np.mgrid[0:h,0:w]; t=Y/h
    P=[(0,(18,16,44)),(.42,(58,34,82)),(.66,(150,66,88)),(.80,(226,128,86)),(.86,(244,178,110)),(1,(244,178,110))]
    im=np.stack([np.interp(t,[p[0] for p in P],[p[1][k] for p in P]) for k in range(3)],-1); im+=((X//2+Y//2)%2)[...,None]*3-1.5; im=(np.round(im/6)*6).clip(0,255).astype(np.uint8)
    im=Image.fromarray(im); g=ImageDraw.Draw(im)
    for _ in range(70): x,y=int(az.integers(0,w)),int(az.integers(0,300)); c=int(az.integers(120,235)); g.rectangle([x,y,x+(c>215),y+(c>215)],fill=(c,c,min(255,c+20)))
    g.ellipse([276,42,314,80],fill=(250,238,214)); g.ellipse([265,36,301,72],fill=(26,20,54))
    def sierra(y,a,c,n):
        ps=[(0,h)]+[(x,y+a*math.sin(x/47+n)+a*.5*math.sin(x/19+n*3)) for x in range(0,w+8,8)]+[(w,h)]; g.polygon(ps,fill=c)
    sierra(545,14,(122,62,92),1); sierra(566,9,(88,46,80),4)
    c=(38,24,52); b=604                                                       # la torre, los muros y el puente, al otro lado del río
    g.rectangle([0,b-26,w,h],fill=c); [g.rectangle([x,b-32,x+7,b-26],fill=c) for x in range(0,w,13)]
    g.rectangle([196,470,234,b],fill=c); g.rectangle([201,440,229,470],fill=c); g.rectangle([207,418,223,440],fill=c); g.polygon([(205,418),(225,418),(215,398)],fill=c); g.line([215,384,215,400],fill=c,width=2); [g.rectangle([x,478,x+5,494],fill=(250,190,110)) for x in(203,213,223)]; [g.rectangle([x,446,x+4,458],fill=(250,190,110)) for x in(207,218)]
    [g.ellipse([x,548,x+40,600],fill=c) for x in(60,104,148)]; [g.rectangle([x,586,x+2,592],fill=(250,190,110)) for x in range(12,330,29) if not 190<x<240]
    g.rectangle([0,628,w,h],fill=(60,36,70)); [g.rectangle([int(x),int(y),int(x+l),int(y)],fill=(212,128,98)) for x,y,l in zip(az.integers(0,w,60),az.integers(630,h,60),az.integers(4,26,60))]
    im.save(DE+'movil_fondo.png')

def iconos():
    n=52*S; hoja=Image.new('RGBA',(52*len(ICONOS),52),(0,0,0,0)); B='#f6f0e6'
    for k,i in enumerate(ICONOS):
        im=Image.new('RGBA',(n,n),(0,0,0,0)); g=ImageDraw.Draw(im); e=lambda *c:[v*S for v in c]; C={'guasa':('#2f9c6a','#1d6e4c'),'navega':('#3b7cc4','#274f8f'),'camara':('#5b6070','#383c4a'),'mapas':('#e9e2d0','#c9c0a8'),'linterna':('#33384c','#20232f'),'calendario':('#f4efe4','#d8d0c0'),'notas':('#e8bb4c','#c08e2c'),'fotos':('#8a5cb0','#5f3c84'),'tiempo':('#5aa6d6','#3a74ac'),'ajustes':('#7d8496','#555b6c')}[i]
        for y in range(n): t=y/n; a,b=[[int(c[q:q+2],16) for q in(1,3,5)] for c in C]; g.line([0,y,n,y],fill=tuple(int(u+(v-u)*t) for u,v in zip(a,b))+(255,))
        if i=='guasa': g.ellipse(e(9,10,43,39),fill=B); g.polygon([(13*S,32*S),(11*S,44*S),(23*S,37*S)],fill=B); g.ellipse(e(18,19,22,24),fill='#1d6e4c'); g.ellipse(e(30,19,34,24),fill='#1d6e4c'); g.arc(e(17,18,35,33),25,155,fill='#1d6e4c',width=2*S+2)
        elif i=='navega': g.ellipse(e(10,10,42,42),outline=B,width=3*S); g.ellipse(e(19,10,33,42),outline=B,width=2*S+2); g.line(e(10,26,42,26),fill=B,width=2*S+2); g.arc(e(6,-6,46,22),40,140,fill=B,width=2*S); g.arc(e(6,30,46,58),220,320,fill=B,width=2*S)
        elif i=='camara': g.rounded_rectangle(e(8,16,44,41),4*S,fill=B); g.rectangle(e(18,11,31,17),fill=B); g.ellipse(e(17,19,35,37),fill='#383c4a'); g.ellipse(e(21,23,31,33),fill='#6fb0e0'); g.ellipse(e(23,25,26,28),fill=B); g.rectangle(e(38,20,41,22),fill='#d8503f')
        elif i=='mapas': g.polygon([(6*S,12*S),(20*S,8*S),(20*S,42*S),(6*S,46*S)],fill='#8fc07a'); g.polygon([(20*S,8*S),(33*S,12*S),(33*S,46*S),(20*S,42*S)],fill='#a8d090'); g.polygon([(33*S,12*S),(46*S,8*S),(46*S,42*S),(33*S,46*S)],fill='#8fc07a'); g.line(e(6,36,24,24,46,30),fill='#f4d070',width=4*S); g.ellipse(e(22,10,38,26),fill='#d8403a'); g.polygon([(23*S,21*S),(37*S,21*S),(30*S,35*S)],fill='#d8403a'); g.ellipse(e(27,15,33,21),fill=B)
        elif i=='linterna': g.polygon([(17*S,10*S),(35*S,10*S),(31*S,21*S),(21*S,21*S)],fill=B); g.rectangle(e(21,22,31,43),fill=B); g.rectangle(e(24,26,28,31),fill='#33384c'); [g.line(e(26+a,7,26+b,2),fill='#f4d070',width=2*S) for a,b in((-7,-11),(0,0),(7,11))]
        elif i=='calendario': g.rectangle(e(0,0,52,15),fill='#c8403a'); [g.ellipse(e(x,5,x+4,9),fill=B) for x in(13,35)]
        elif i=='notas': g.rectangle(e(12,9,40,43),fill='#fbf3dc'); [g.line(e(16,y,36,y),fill='#b08a4a',width=S+2) for y in(17,23,29)]; g.line(e(16,35,27,35),fill='#b08a4a',width=S+2); g.line(e(30,41,42,25),fill='#8a4a2a',width=4*S)
        elif i=='fotos': g.rectangle(e(8,12,44,40),fill=B); g.rectangle(e(11,15,41,37),fill='#8ec8ea'); g.ellipse(e(31,17,37,23),fill='#f4c84c'); g.polygon([(11*S,37*S),(21*S,24*S),(28*S,33*S),(33*S,28*S),(41*S,37*S)],fill='#4f8a4a')
        elif i=='tiempo': g.ellipse(e(24,9,43,28),fill='#f6ce58'); g.ellipse(e(9,22,27,40),fill=B); g.ellipse(e(18,17,37,38),fill=B); g.ellipse(e(28,25,44,40),fill=B); g.rectangle(e(18,30,36,40),fill=B)
        else:
            for a in range(8): x,y=math.cos(a*math.pi/4),math.sin(a*math.pi/4); g.line([(26+x*8)*S,(26+y*8)*S,(26+x*18)*S,(26+y*18)*S],fill=B,width=7*S)
            g.ellipse(e(13,13,39,39),fill=B); g.ellipse(e(20,20,32,32),fill=C[1])
        m=Image.new('L',(n,n),0); ImageDraw.Draw(m).rounded_rectangle([0,0,n-1,n-1],12*S,fill=255); im.putalpha(m); im=im.resize((52,52),Image.LANCZOS); q=np.array(im); q[...,:3]=(np.round(q[...,:3]/10.)*10).clip(0,255); q[...,3]=np.where(q[...,3]>127,255,0); hoja.paste(Image.fromarray(q),(52*k,0))
    hoja.save(DE+'movil_iconos.png')

def todo(): mano(); fondo(); iconos()
if __name__=='__main__': todo()
