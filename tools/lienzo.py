"""Utilidades de dibujo por píxel y paleta única del juego."""
import random
from PIL import Image
PAL=dict(
 n0='#0a0710',n1='#14101c',n2='#211a2b',n3='#2f2540',
 v0='#3b2f4a',v1='#54455f',v2='#726079',v3='#958298',v4='#bba9b8',v5='#ddd0d2',
 h0='#8d8074',h1='#b9ab97',h2='#dccfb8',h3='#f3ead8',
 m0='#1f1216',m1='#351d20',m2='#50302c',m3='#704636',m4='#946246',m5='#bd8a5e',
 r0='#26080f',r1='#4a0e1c',r2='#761726',r3='#a5222f',r4='#d23c3e',r5='#ee7a68',
 s0='#6b3219',s1='#a8561f',s2='#e08a30',s3='#ffc463',s4='#fff0b8',
 g0='#101c1c',g1='#1d302c',g2='#305041',g3='#54744e',g4='#8aa05f',
 a0='#121830',a1='#1f2c4c',a2='#34507a',a3='#5b86a8',a4='#9cc4cf',
 k0='#1b1d26',k1='#2e313d',k2='#4a4f5e',k3='#737987',k4='#a4a9b0',k5='#d5d8d8',
 b0='#7c674c',b1='#a8916c',b2='#c6ae87',b3='#dbc8a2',b4='#ece0c4',
 l0='#54302a',l1='#744236',l2='#8f5544',l3='#ab6f58',
 c0='#67382c',c1='#864a37',c2='#a06046',c3='#bd8463',
 q0='#26272c',q1='#33353b',q2='#42444b',q3='#595c63',
 w0='#77746f',w1='#938f88',w2='#aba69d',w3='#c2bdb2',
 t0='#0f3a44',t1='#1b5a62',t2='#2f8084',t3='#6fb8b0',
 p0='#4b1d3f',p1='#8a2f63',p2='#d6548c',p3='#ff9ec0')
def C(c):
    if c is None: return (0,0,0,0)
    if isinstance(c,tuple): return c if len(c)==4 else c+(255,)
    s=PAL.get(c,c); return (int(s[1:3],16),int(s[3:5],16),int(s[5:7],16),255)
class L:
    """Lienzo pequeño con primitivas sin suavizado."""
    def __init__(s,w,h,c=None): s.w,s.h=w,h; s.im=Image.new('RGBA',(w,h),C(c)); s.px=s.im.load()
    def p(s,x,y,c):
        if 0<=x<s.w and 0<=y<s.h: s.px[int(x),int(y)]=C(c)
    def g(s,x,y): return s.px[x,y] if 0<=x<s.w and 0<=y<s.h else (0,0,0,0)
    def r(s,x,y,w,h,c):
        for j in range(h):
            for i in range(w): s.p(x+i,y+j,c)
    def hl(s,x,y,w,c): s.r(x,y,w,1,c)
    def vl(s,x,y,h,c): s.r(x,y,1,h,c)
    def caja(s,x,y,w,h,c,luz=None,som=None,borde='n0'):
        s.r(x,y,w,h,borde); s.r(x+1,y+1,w-2,h-2,c)
        if luz: s.hl(x+1,y+1,w-2,luz)
        if som: s.hl(x+1,y+h-2,w-2,som)
    def ln(s,x0,y0,x1,y1,c):
        n=max(abs(x1-x0),abs(y1-y0),1)
        for i in range(n+1): s.p(round(x0+(x1-x0)*i/n),round(y0+(y1-y0)*i/n),c)
    def el(s,cx,cy,rx,ry,c):
        for y in range(int(cy-ry)-1,int(cy+ry)+2):
            for x in range(int(cx-rx)-1,int(cx+rx)+2):
                if ((x-cx)/(rx+.01))**2+((y-cy)/(ry+.01))**2<=1: s.p(x,y,c)
    def poli(s,pts,c):
        ys=[p[1] for p in pts]
        for y in range(min(ys),max(ys)+1):
            xs=[]
            for (x0,y0),(x1,y1) in zip(pts,pts[1:]+pts[:1]):
                if (y0<=y<y1) or (y1<=y<y0): xs.append(x0+(y-y0)*(x1-x0)/(y1-y0))
            xs.sort()
            for a,b in zip(xs[::2],xs[1::2]): s.r(round(a),y,round(b)-round(a)+1,1,c)
    def ruido(s,x,y,w,h,c,dens,sem=1):
        R=random.Random(sem)
        for j in range(h):
            for i in range(w):
                if R.random()<dens: s.p(x+i,y+j,c)
    def trama(s,x,y,w,h,c,paso=2,f=0):
        for j in range(h):
            for i in range(w):
                if (i+j+f)%paso==0: s.p(x+i,y+j,c)
    def veta(s,x,y,w,h,c,sem=1,vert=False,dens=.25):
        R=random.Random(sem)
        for _ in range(int(w*h*dens/4)+1):
            n=R.randint(2,5); a,b=R.randrange(w),R.randrange(h)
            for k in range(n):
                i,j=(a,b+k) if vert else (a+k,b)
                if i<w and j<h: s.p(x+i,y+j,c)
    def borde(s,c='n0'):
        """Contorno exterior de 1 px alrededor de lo dibujado."""
        m=[[s.px[x,y][3]>0 for x in range(s.w)] for y in range(s.h)]
        for y in range(s.h):
            for x in range(s.w):
                if not m[y][x] and any(0<=x+a<s.w and 0<=y+b<s.h and m[y+b][x+a] for a,b in((1,0),(-1,0),(0,1),(0,-1))): s.p(x,y,c)
        return s
    def pega(s,o,x,y): s.im.alpha_composite(o.im if isinstance(o,L) else o,(x,y)); s.px=s.im.load()
    def arco(s,x,y,w,h,c,rell=None):
        """Arco ojival (apuntado) de ancho w y alto h."""
        m=(w-1)/2
        for j in range(h):
            t=min(1,(j+1)/(w*.75)); k=round(m*(t**.55))
            a,b=int(m-k+.5),int(m+k)
            if rell: s.r(x+a,y+j,b-a+1,1,rell)
            s.p(x+a,y+j,c); s.p(x+b,y+j,c)
        s.p(x+int(m),y,c); s.p(x+int(m+.5),y,c)
