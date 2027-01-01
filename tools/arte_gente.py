"""Personas: un esqueleto con volumen, retratado en pixel art desde ocho lados. Cada prenda es una hoja aparte con profundidad,
así que se combinan sin que nada se monte mal; el juego les pone el color (systems/mapas/sastre.gd).

Hoja: una fila por lado (de frente, tres cuartos, perfil, tres cuartos de espaldas, espaldas; los otros tres son el espejo) y una
columna por fotograma. En cada píxel: rojo, qué es (MAT); verde, luz de 0 a 3; azul, profundidad.
python3 tools/arte_gente.py [filtro]   (unos minutos; solo hace falta al cambiar el cuerpo, la ropa o los gestos)"""
import os,sys,json,math
import numpy as np
from PIL import Image
K=2                                              # 1: para verse desde arriba; 2: para primera persona, con el doble de detalle
W,H=24,40; S=4                                   # casilla de dibujo, en unidades (16 = una casilla del mapa), y muestras por píxel
PIE=3.0                                          # el suelo, desde abajo
TILT=math.radians(13)
MAT=dict(piel=1,pelo=2,abrigo=3,camisa=4,pantalon=5,zapato=6,detalle=7,ojo=8,labio=9,extra=10,blanco=11,claro=12)
ANIM=dict(quieto=6,andar=12,correr=10,sentado=4,hablar=8,movil=4)
COL={}; n=0
for a,k in ANIM.items(): COL[a]=n; n+=k
COLS=n; LADOS=5
HUNDIR=dict(cuerpo=.45,bajo=.25)                # lo de dentro, un poco más al fondo: la ropa siempre gana
V=lambda *a: np.array(a,np.float32)
def rot(v,ang):                                  # giro en torno a la vertical: positivo, hacia la izquierda de la persona
    c,s=math.cos(ang),math.sin(ang); return V(v[0]*c+v[2]*s,v[1],-v[0]*s+v[2]*c)
# ---------------------------------------------------------------- esqueleto
class Cuerpo:
    def __init__(s,tipo):
        s.tipo=tipo; f=tipo=='f'; g=tipo=='g'
        s.hombro=3.55 if f else (4.5 if g else 4.35); s.cadera=1.75; s.alto=-.9 if f else 0
        s.torso=(2.1,1.72) if f else ((3.0,3.3) if g else (2.62,2.08)); s.brazo=.88 if f else (1.3 if g else 1.12); s.muslo=1.62 if f else (1.95 if g else 1.68); s.cab=3.75; s.ec=.60 if f else .635
def rodilla(h,a,l1,l2,adel):
    d=a-h; L=min(float(np.linalg.norm(d)),l1+l2-.05); u=d/max(float(np.linalg.norm(d)),1e-6); x=(l1*l1-l2*l2+L*L)/(2*L); y=math.sqrt(max(0,l1*l1-x*x))
    n=adel-u*float(np.dot(adel,u)); n/=max(float(np.linalg.norm(n)),1e-6); return h+u*x+n*y,h+u*L
def pose(c,anim,i):
    n=ANIM[anim]; t=i/n; T=2*math.pi; J={}
    baja=0; inclina=0; gc=gh=0; cab=V(0,0,0); gira=0
    pies=[V(s*1.6,0,0) for s in(-1,1)]; punta=[0,0]; br=[]
    if anim in('quieto','hablar','movil'):
        resp=.5-.5*math.cos(T*t); br=[(.05,.14+.03*resp,.26,-.05)]*2                     # (adelante, abierto, codo, gira)
        baja=.18*resp; cab=V(0,0,0); pies=[V(-1.65,0,.4),V(1.75,0,-.6)]
        if anim=='hablar':
            a=math.sin(T*t); b=math.sin(T*t*2+.6); br=[(.10,.06,.2,0),(.20+.14*a,.20+.08*b,1.75+.35*b,.15)]; gira=.10*math.sin(T*t); cab=V(0,.15*b,.2)
        if anim=='movil': br=[(.12,.05,.2,0),(.72,.02,1.75+.04*math.sin(T*t),-.55)]; cab=V(0,-.35,1.0)
    elif anim=='andar' or anim=='correr':
        corre=anim=='correr'; D,apoyo,sube=(50,.34,4.0) if corre else (22.5,.56,1.7); A=D*apoyo/2
        for s in(0,1):
            p=(t+.5*s)%1
            if p<apoyo: q=p/apoyo; z=A-2*A*q; y=max(0,(q-.72)/.28)**2*1.5; punta[s]=-.35*max(0,1-q*4)+.95*max(0,(q-.7)/.3)
            else: q=(p-apoyo)/(1-apoyo); e=q*q*(3-2*q); z=-A+2*A*e; y=sube*math.sin(math.pi*min(1,q*1.06))**1.2+1.5*max(0,1-q*3)**2; punta[s]=.95*max(0,1-q*2.2)-.35*max(0,(q-.6)/.4)
            pies[s]=V((-1,1)[s]*(1.0 if corre else 1.15),max(0,y),z+(1.2 if corre else .3))
        f=math.cos(T*t); baja=(.95 if corre else .55)+(.95 if corre else .42)*math.cos(2*T*t+(2.4 if corre else 0)); inclina=.24 if corre else .05
        gc=-.16*f; gh=.20*f; k=(.80,1.5) if corre else (.40,.28)
        br=[(-k[0]*f*(1 if s==0 else -1)+(.1 if corre else .06),.10 if corre else .07,k[1]+(.25*max(0,-f*(1 if s==0 else -1))),.1 if corre else 0) for s in(0,1)]
        cab=V(0,0,.5 if corre else .2)
    elif anim=='sentado':
        resp=.5-.5*math.cos(T*t); baja=8.2-.1*resp; pies=[V(-1.9,0,6.4),V(2.0,0,6.0)]; br=[(.62,.10,.55,-.15),(.58,.10,.6,-.15)]; inclina=.02
    al=c.alto; zc=-1.2 if anim=='sentado' else 0
    cad=V(0,16.6+al-baja,zc); J['cad']=cad; J['gc']=gc; J['gh']=gh
    arr=V(0,math.cos(inclina),math.sin(inclina)); J['cin']=cad+arr*2.6; J['pecho']=cad+arr*(7.5+al*.3); J['cuello']=cad+arr*(10.4+al*.3); J['arr']=arr
    J['cab']=J['cuello']+arr*3.0+cab*.7; J['gcab']=gira
    J['hom']=[]; J['codo']=[]; J['mano']=[]; J['ing']=[]; J['rod']=[]; J['tob']=[]; J['pun']=[]
    for s,sg in((0,-1),(1,1)):
        h=J['pecho']+arr*.75+rot(V(sg*(c.hombro-c.brazo*.55),0,0),gh); a,ab,co,gi=br[s]
        d1=V(sg*math.sin(ab),-math.cos(ab)*math.cos(a),math.sin(a)*math.cos(ab)); d1=rot(d1,gh*.6); e=h+d1*(5.6+al*.4)
        a2=a+co; d2=V(sg*(math.sin(ab*.5)+gi),-math.cos(a2),math.sin(a2)); d2/=np.linalg.norm(d2); d2=rot(d2,gh*.6); m=e+d2*(5.0+al*.4)
        J['hom'].append(h); J['codo'].append(e); J['mano'].append(m)
        ing=cad+rot(V(sg*c.cadera,-.3,0),gc); tob=pies[s]+V(0,1.55,0)+rot(V(0,0,0),gc); pt=punta[s]
        if pt>0: tob=tob+V(0,pt*1.2,0)
        r,tb=rodilla(ing,tob,7.55+al*.5,7.55+al*.5,V(sg*.08,0,1)); J['ing'].append(ing); J['rod'].append(r); J['tob'].append(tb); J['pun'].append(tb+V(sg*.4,-.7-2.1*math.sin(pt),.3+2.2*math.cos(pt)))
    return J
# ---------------------------------------------------------------- volúmenes: cada uno es (material, función de distancia)
def cap(a,b,ra,rb): 
    ba=b-a; L=max(float(np.dot(ba,ba)),1e-6)
    def f(P): q=P-a; h=np.clip(q@ba/L,0,1); return np.linalg.norm(q-h[:,None]*ba,axis=1)-(ra+(rb-ra)*h)
    return f
def eli(c,r,g=0,x=0):
    r=np.array(r,np.float32); cg,sg=math.cos(-g),math.sin(-g); cx,sx=math.cos(-x),math.sin(-x)
    M=np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]],np.float32)@np.array([[cg,0,sg],[0,1,0],[-sg,0,cg]],np.float32)
    def f(P): q=(P-c)@M.T; k0=np.linalg.norm(q/r,axis=1); k1=np.linalg.norm(q/(r*r),axis=1); return k0*(k0-1)/np.maximum(k1,1e-6)
    return f
def tor(a,b,ra,rb,g,ancho,hinch=0):               # torso: cápsula ensanchada a los lados y girada
    ba=b-a; L=max(float(np.dot(ba,ba)),1e-6); ex=rot(V(1,0,0),g)
    def f(P): q=P-a; x=q@ex; q=q-(x*(1-1/ancho))[:,None]*ex; h=np.clip(q@ba/L,0,1); return (np.linalg.norm(q-h[:,None]*ba,axis=1)-(ra+(rb-ra)*h)-hinch*np.sin(h*math.pi))*.9
    return f
def menos(f,g): return lambda P: np.maximum(f(P),-g(P))
def y_(f,g): return lambda P: np.maximum(f(P),g(P))
def suave(fs,k=.7):
    def f(P):
        d=fs[0](P)
        for g in fs[1:]: e=g(P); h=np.clip(.5+.5*(e-d)/k,0,1); d=e+(d-e)*h-k*h*(1-h)
        return d
    return f
def plano(p,n): n=n/np.linalg.norm(n); return lambda P: (P-p)@n
# ---------------------------------------------------------------- cuerpo desnudo de lo que tapa la ropa, y la cara
def menuda(c,J,f):                                 # la cabeza y lo que lleva puesto se modelan en grande y se reducen a su proporción
    e=c.ec; h=J['cab']; x=rot(V(1,0,0),J['gcab'])
    def g(P): q=(P-h)/e; q=q+((q@x)*.06)[:,None]*x; return f(q+h)*e*.9
    return g
def cara(c,J): return rot(V(0,0,1),J['gcab']),rot(V(1,0,0),J['gcab'])
def cuerpo(c,J):
    R=c.cab; h=J['cab']; z,x=cara(c,J); b=c.brazo*.78
    cabeza=suave([eli(h+V(0,.35,0),(R,R*1.08,R*1.0),J['gcab']),eli(h+V(0,-1.9,0)+z*.75,(R*.72,R*.70,R*.72),J['gcab'])],1.2)
    L=[('piel',menuda(c,J,cabeza)),('piel',cap(J['cuello']+V(0,-1.2,0),h+V(0,-1.2,-.3),1.25 if c.tipo!='f' else .95,1.15 if c.tipo!='f' else .88)),('piel',menuda(c,J,eli(h+V(0,-1.0,0)+z*(R+.05),(.55,.8,.85))))]
    for s in(0,1):
        L+=[('piel',menuda(c,J,eli(h+V(0,-.5,-.2)+x*(-1,1)[s]*(R-.05),(.55,1.1,.8)))),('piel',suave([cap(J['hom'][s],J['codo'][s],b,b*.85),cap(J['codo'][s],J['mano'][s],b*.85,b*.65)],.3)),('piel',eli(J['mano'][s]+(J['mano'][s]-J['codo'][s])*.16,(.72,1.05,.95)))]
        L+=[('piel',suave([cap(J['ing'][s],J['rod'][s],c.muslo*.72,1.0),cap(J['rod'][s],J['tob'][s],1.0,.72)],.3))]
    return L
# La cara se dibuja a mano, píxel a píxel, para cada lado: o, ojo; b, blanco del ojo; c, ceja; l, labio; 1 y 3, piel en sombra y con luz.
# El centro de la cabeza cae en la fila 5; en los lados que miran a un costado, la cara mira a la derecha.
CARA={('m',0):((-4,),"""
.cc..cc.
........
.oo..oo.
.bo..ob.
....3...
...31...
........
..llll..
...11...""",1),('f',0):((-4,),"""
..c..c..
........
.oo..oo.
.ob..bo.
........
...11...
........
...ll...
........""",1),('m',1):((-2,),"""
.cc.cc
......
.oo.oo
.bo.bo
...3..
...31.
......
..lll.
..11..""",1),('f',1):((-2,),"""
.cc.c.
......
.oo.oo
.bo.bo
......
...1..
......
...ll.
......""",1),('m',2):((1,),"""
.cc
...
.oo
.bo
...
..1
...
..l
.1.""",1),('f',2):((1,),"""
.cc
...
.oo
.bo
...
...
...
..l
...""",1)}
CHICA={0:[(-1,0),(1,0)],1:[(0,0),(2,0)],2:[(2,0)]}                 # desde arriba: dos puntos
LETRA=dict(o=('ojo',1),b=('blanco',2),c=('pelo',0),l=('labio',2)); LETRA.update({'1':('piel',1),'3':('piel',3)})
def rasgos(c,J):
    z,x=cara(c,J); return (J['cab'],z,'f' if c.tipo=='f' else 'm',c.cab*c.ec)
# ---------------------------------------------------------------- ropa
def mangas(c,J,m,g,corta=False,puno=None):
    L=[]
    for s in(0,1):
        b=c.brazo*g; h,e,w=J['hom'][s],J['codo'][s],J['mano'][s]
        if corta: L.append((m,cap(h,h+(e-h)*.72,b*1.05,b*1.1)))
        else: L.append((m,suave([cap(h,e,b*1.08,b),cap(e,e+(w-e)*.93,b,b*.95)],.35)))
        if puno: L.append((puno,cap(e+(w-e)*.90,w,b*.9,b*.9)))
    return L
def tronco(c,J,g=1.0,bajo=-1.2,hinch=None):
    a,b=c.torso; k=J['arr']; hi=(1.0 if c.tipo=='g' else 0) if hinch is None else hinch
    f=[tor(J['cad']+k*(bajo+1.9),J['pecho']+k*.1,b*g,a*g*.84,J['gh']*.5,1.5 if c.tipo!='g' else 1.3,hi)]+[cap(J['cuello']+k*-.9,J['hom'][s]+k*.1,b*g*.62,c.brazo*g*.95) for s in(0,1)]
    if bajo<-2: f.append(tor(J['cad']+k*(bajo+1.9),J['cad']+k*3,b*g*1.02,b*g*.98,J['gc']*.5,1.5))
    if c.tipo=='f': f+=[eli(J['pecho']+k*-.6+rot(V(s*1.25,0,1.35*g),J['gh']),(1.45,1.3,1.35)) for s in(-1,1)]
    return suave(f,.8)
def escote(c,J,prof=3.2,ancho=1.5): return eli(J['cuello']+V(0,-.6,2.0),(ancho,prof,2.6))
def frente_abierto(c,J,ancho=1.25):                                     # la banda del pecho por donde asoma la camiseta
    x=rot(V(1,0,0),J['gh']*.6); z=rot(V(0,0,1),J['gh']*.6)
    return lambda P: np.maximum(np.abs((P-J['pecho'])@x)-ancho-np.clip((P[:,1]-J['cin'][1])*.10,-.3,1.4),-((P-J['pecho'])@z)+.2)
def top(c,J,q):
    L=[]; k=J['arr']
    if q=='camiseta': L=[('camisa',menos(tronco(c,J),escote(c,J,2.0,1.4)))]+mangas(c,J,'camisa',1.02,True)
    if q=='camisa':
        L=[('camisa',menos(tronco(c,J,1.04),escote(c,J,2.4,1.0)))]+mangas(c,J,'camisa',1.06)+[('claro',cap(J['cuello']+V(0,-.7,0),J['cuello']+V(0,-.3,0),1.95,1.85)),('claro',y_(tronco(c,J,1.07),lambda P: np.abs(P[:,0]-J['pecho'][0])-.34+1e3*(P[:,2]<J['pecho'][2])))]
    if q=='jersey': L=[('abrigo',menos(tronco(c,J,1.1),escote(c,J,1.6,1.2)))]+mangas(c,J,'abrigo',1.14)+[('abrigo',cap(J['cuello']+V(0,-.9,0),J['cuello']+V(0,-.4,0),2.0,1.9))]
    if q=='sudadera':
        L=[('abrigo',tronco(c,J,1.17,-1.0))]+mangas(c,J,'abrigo',1.22)+[('abrigo',eli(J['cuello']+V(0,-.9,-1.6),(2.7,1.7,1.5),J['gh'])),('abrigo',cap(J['cuello']+V(0,-1.2,0),J['cuello']+V(0,-.9,0),2.1,1.95)),('claro',cap(J['cuello']+V(-.8,-1.4,2.1),J['pecho']+V(-.9,-1.2,2.9),.28,.28)),('claro',cap(J['cuello']+V(.8,-1.4,2.1),J['pecho']+V(.9,-1.8,2.9),.28,.28))]
    if q in('cazadora','abrigo','americana'):
        g=1.14; bajo=-1.0 if q=='cazadora' else -2.6; ab=frente_abierto(c,J,1.0 if q!='americana' else .8)
        L=[('camisa',menos(tronco(c,J,1.0),escote(c,J,1.6,1.1))),('abrigo',menos(tronco(c,J,g,bajo),ab))]+mangas(c,J,'abrigo',1.2)
        L+=[('abrigo',menos(cap(J['cuello']+V(0,-1.2,-.3),J['cuello']+V(0,.1,-.5),2.5,2.15),plano(J['cuello']+V(0,0,1.0),V(0,0,-1))))]
        if q=='cazadora': L+=[('detalle',cap(J['cad']+V(-.9,-.2,2.9),J['cad']+V(.9,-.2,2.9),.4,.4))]
        if q=='abrigo':                                                  # faldón hasta la rodilla: sigue a las piernas
            de_pie=J['rod'][0][1]<J['cad'][1]-4
            for s,sg in((0,-1),(1,1)):
                i,r=J['ing'][s],J['rod'][s]; fin=i+(r-i)*.95+V(sg*.5,-.9,-.5)
                L.append(('abrigo',cap(i+V(sg*.35,1.4,-.25),fin,c.muslo*1.28,c.muslo*(1.22 if de_pie else 1.05))))
            if de_pie: L.append(('abrigo',cap(J['cad']+V(0,.5,-1.0),(J['rod'][0]+J['rod'][1])/2+V(0,-.3,-1.9),2.5,2.0)))
    if q=='vestido':
        m=(J['rod'][0]+J['rod'][1])/2; L=[('abrigo',menos(tronco(c,J,1.05),escote(c,J,2.4,1.5)))]+mangas(c,J,'abrigo',1.05,True)+[('abrigo',suave([cap(J['cad']+V(0,.8,0),m+V(0,.3,0),2.5,3.4)]+[cap(J['ing'][s],J['rod'][s]+V(0,.6,0),2.2,2.5) for s in(0,1)],1.2))]
    return L
def bajo(c,J,q):
    L=[]; k=J['arr']; g=dict(vaquero=1.0,pitillo=.86,chandal=1.16,falda=.8,corto=1.08,vestir=1.06)[q]
    if q!='falda':
        L.append(('pantalon',tor(J['cad']+V(0,-.4,0),J['cad']+k*1.6,c.muslo*1.12*(1 if c.tipo!='g' else 1.15),c.torso[1]*1.0,J['gc'],1.45)))
        for s in(0,1):
            i,r,t=J['ing'][s],J['rod'][s],J['tob'][s]; m=c.muslo*g+.12
            L.append(('pantalon',cap(i,i+(r-i)*.95,m,m*.86)) if q=='corto' else ('pantalon',suave([cap(i,r,m,m*.78),cap(r,t+(r-t)*.08,m*.78,m*(.62 if q=='pitillo' else .74))],.4)))
            if q=='chandal': L.append(('claro',y_(suave([cap(i,r,m*1.05,m*.84),cap(r,t,m*.84,m*.80)],.4),(lambda sg,i:(lambda P: np.abs(P[:,2]-np.interp(P[:,1],[t[1],r[1],i[1]],[t[2],r[2],i[2]]))-.42+1e3*((P[:,0]-i[0])*sg<0)))((-1,1)[s],i))))
        L.append(('detalle',y_(tor(J['cad']+k*1.2,J['cad']+k*1.9,c.torso[1]*1.06,c.torso[1]*1.06,J['gc'],1.5),lambda P: np.abs(P[:,0])-.55+1e3*(P[:,2]<J['cad'][2]))))
    else:
        m=(J['rod'][0]+J['rod'][1])/2; L.append(('pantalon',suave([cap(J['cad']+V(0,1.2,0),m+V(0,1.2,0),2.3,3.0)]+[cap(J['ing'][s],J['rod'][s]+V(0,1.4,0),2.0,2.1) for s in(0,1)],1.0)))
    for s in(0,1):
        t,p=J['tob'][s],J['pun'][s]; L+=[('zapato',suave([cap(t+V(0,-.45,-.45),p,.98,.80),cap(t+V(0,.7,0),t+V(0,-.4,0),.95,1.0)],.5)),('claro',cap(t+V(0,-1.05,-.5),p+V(0,-.25,-.2),.42,.30))]
    return L
# ---------------------------------------------------------------- pelo y complementos
def pelo(c,J,q):
    R=c.cab; h=J['cab']; z,x=cara(c,J); g=J['gcab']; f=lambda a,b,d: h+x*a+V(0,b,0)+z*d
    patilla=lambda P: np.maximum(R*.12-(P-h)@z,(P[:,1]-h[1])-1.9)      # la cara y la sien, despejadas
    casco=lambda e,abre=1.0: menos(menos(eli(f(0,.75,-.35),(R+e*.8,R*1.08+e,R+e),g),eli(f(0,-1.15*abre,R*.95),(R*1.08,R*.98,R*.95),g)),patilla)
    L=[]
    if q=='corto': L=[casco(.45),eli(f(-.9,3.5,1.9),(2.6,1.3,1.7),g),eli(f(1.4,3.6,1.5),(1.9,1.1,1.8),g)]; L=[menos(suave(L,.5),plano(f(0,-1.9,-1),V(0,1,0)))]
    if q=='rapado': L=[menos(casco(.16,.9),plano(f(0,-1.2,0),V(0,1,0)))]
    if q=='tupe': L=[menos(casco(.3),plano(f(0,-1.3,0),V(0,1,0))),eli(f(0,4.1,1.6),(2.7,1.5,2.4),g),eli(f(.6,4.9,.4),(2.2,1.1,2.2),g)]
    if q=='raya': L=[menos(casco(.4),plano(f(0,-2.2,-1),V(0,1,0))),eli(f(-1.5,3.3,1.7),(2.5,1.5,1.9),g),eli(f(1.9,2.9,1.3),(1.6,1.5,1.9),g)]
    if q=='largo':
        L=[casco(.55),suave([cap(f(0,1,-1.9),f(0,-6.2,-2.5),R*.82,2.3),cap(f(-2.9,.5,-.4),f(-3.0,-5.6,-.3),1.25,.9),cap(f(2.9,.5,-.4),f(3.0,-5.6,-.3),1.25,.9)],.8),eli(f(-1.3,3.2,1.9),(2.4,1.2,1.7),g),eli(f(1.5,3.2,1.8),(2.0,1.2,1.7),g)]
    if q=='media': L=[casco(.55),suave([cap(f(0,1,-1.5),f(0,-3.2,-1.7),R*.9,2.8),cap(f(-3.0,.5,-.2),f(-3.1,-3.0,.2),1.3,1.15),cap(f(3.0,.5,-.2),f(3.1,-3.0,.2),1.3,1.15)],.8),eli(f(0,3.3,1.9),(3.0,1.1,1.6),g)]
    if q=='mono': L=[menos(casco(.35),plano(f(0,-2.0,-1),V(0,1,0))),eli(f(0,4.0,-2.3),(2.0,1.9,1.9),g)]
    if q=='coleta': L=[menos(casco(.35),plano(f(0,-2.0,-1),V(0,1,0))),eli(f(0,1.8,-R-.6),(1.1,1.1,1.1)),suave([cap(f(0,1.7,-R-1.0),f(0,-3.5,-R-1.5),1.25,.7)],.3)]
    if q=='rizos': L=[menos(suave([eli(f(a,b,d),(1.9,1.8,1.9)) for a,b,d in((0,4.0,0),(-2.2,3.3,.8),(2.2,3.3,.8),(-3.2,1.2,-.3),(3.2,1.2,-.3),(0,3.2,2.2),(-1.9,2.4,-2.4),(1.9,2.4,-2.4),(0,.3,-3.2),(-2.6,-1.3,-1.6),(2.6,-1.3,-1.6),(0,-1.6,-2.6))]+[casco(.3)],.5),eli(f(0,-2.4,R),(R*.85,R*.95,R*.8),g))]
    if q=='cresta': L=[menos(casco(.10,.9),plano(f(0,-.6,0),V(0,1,0)))]+[eli(f(0,b,d),(.8,1.9,1.5)) for b,d in((4.6,2.0),(5.3,.3),(4.7,-1.6),(2.9,-3.1))]
    if q=='calva': L=[menos(menos(casco(.3),plano(f(0,-1.9,-1),V(0,1,0))),plano(f(0,1.7,0),V(0,-1,0)))]
    return [('pelo',menuda(c,J,k)) for k in L]
def extra(c,J,q):
    R=c.cab; h=J['cab']; z,x=cara(c,J); g=J['gcab']; f=lambda a,b,d: h+x*a+V(0,b,0)+z*d
    if q=='gorra': return [(m,menuda(c,J,f_)) for m,f_ in [('extra',menos(eli(f(0,1.1,-.1),(R+.7,R*.98+.6,R+.7),g),plano(f(0,1.3,0),V(0,1,0)))),('extra',eli(f(0,1.5,R+1.0),(2.5,.5,2.2),g,.12))]]
    if q=='gorro': return [(m,menuda(c,J,f_)) for m,f_ in [('extra',menos(eli(f(0,.9,-.2),(R+.75,R*1.15+.5,R+.75),g),plano(f(0,1.0,0),V(0,1,0)))),('claro',y_(eli(f(0,.9,-.2),(R+.95,R*1.15+.7,R+.95),g),lambda P: np.abs(P[:,1]-h[1]-1.4)-.55))]]
    if q=='barba': return [(m,menuda(c,J,f_)) for m,f_ in [('pelo',y_(eli(f(0,-2.1,.75),(R*.80,R*.78,R*.84),g),plano(f(0,-1.7,0),V(0,1,0))))]]
    if q=='bufanda': return [('extra',cap(J['cuello']+V(0,-.9,0),J['cuello']+V(0,.3,.1),2.6,2.4)),('extra',cap(J['cuello']+V(1.2,-1.0,2.2),J['pecho']+V(1.5,-2.6,3.0),.95,.9))]
    if q=='mochila': return [('extra',tor(J['cin']+V(0,1.2,-3.7),J['pecho']+V(0,.6,-3.5),1.9,1.8,J['gh']*.6,1.5))]+[('extra',cap(J['pecho']+V(s*2.3,1.7,1.9),J['cin']+V(s*2.5,1.5,1.9),.55,.55)) for s in(-1,1)]
    if q=='bolso': m=J['cad']+V(4.0,-1.2,.2); return [('extra',eli(m,(1.3,1.9,2.2))),('extra',cap(m+V(0,1.4,0),J['hom'][0]+V(.6,1.0,0),.4,.4))]
    if q=='bolsa': m=J['mano'][0]; return [('claro',eli(m+V(-.2,-3.6,0),(1.3,2.5,2.0))),('claro',cap(m+V(0,-.4,0),m+V(0,-1.8,0),.35,.5))]
    if q=='gafas': return [('detalle',menuda(c,J,f_)) for f_ in [eli(f(s*1.65,-.35,R*.93),(1.15,.85,.5),g) for s in(-1,1)]+[cap(f(s*2.6,-.1,R*.8),f(s*3.6,0,-.4),.22,.22) for s in(-1,1)]]
    if q=='telefono': m=J['mano'][1]; return [('extra',cap(m+V(-.5,.5,.9),m+V(-.7,1.7,1.3),.75,.75))]
    return []
# ---------------------------------------------------------------- el retrato
def retrato(L,lado,puntos=(),hundir=0):
    S_=S if K==1 else 3; PW,PH=W*K,H*K
    a=-lado*math.pi/4; c=V(math.sin(a),0,math.cos(a)); der=V(math.cos(a),0,-math.sin(a)); ct,st=math.cos(TILT),math.sin(TILT)
    vista=c*ct+V(0,st,0); arr=V(0,ct,0)-c*st; luz=-der*.48+V(0,.74,0)+c*.47; luz/=np.linalg.norm(luz)
    w,h=PW*S_,PH*S_; X,Y=np.meshgrid((np.arange(w)+.5)/(S_*K)-W/2,H-PIE-(np.arange(h)+.5)/(S_*K)); O=(X.ravel()[:,None]*der+Y.ravel()[:,None]*arr).astype(np.float32); N=w*h
    sal=np.zeros((PH,PW,4),np.uint8)
    if L:
        t=np.full(N,16.,np.float32); vivo=np.ones(N,bool); toca=np.zeros(N,bool)
        for _ in range(26):
            q=np.nonzero(vivo)[0]
            if not len(q): break
            P=O[q]+t[q,None]*vista; d=np.min([f(P) for _,f in L],axis=0); t[q]-=np.maximum(d,.04)*.92
            ya=d<.05; toca[q[ya]]=True; vivo[q[ya]]=False; vivo[q[t[q]<-16]]=False
        q=np.nonzero(toca)[0]
        if len(q):
            P=O[q]+t[q,None]*vista; D=np.array([f(P) for _,f in L]); cual=D.argmin(0); ids=np.array([MAT[m] for m,_ in L])[cual]
            e=.10; G=np.zeros_like(P); T4=np.array([[1,-1,-1],[-1,-1,1],[-1,1,-1],[1,1,1]],np.float32)
            for v in T4: G+=v*np.min([f(P+e*v) for _,f in L],axis=0)[:,None]
            G/=np.maximum(np.linalg.norm(G,axis=1),1e-6)[:,None]; lz=G@luz
            M=np.zeros(N,np.uint8); M[q]=ids; Z=np.zeros(N,np.float32); Z[q]=t[q]; B=np.zeros(N,np.float32); B[q]=lz
            junta=lambda A: A.reshape(PH,S_,PW,S_).transpose(0,2,1,3).reshape(PH,PW,S_*S_)
            M,Z,B=junta(M),junta(Z),junta(B); cuenta=np.stack([(M==i).sum(2) for i in range(13)],2); cuenta[...,0]=0
            i=cuenta.argmax(2); n=(M>0).sum(2); s=M==i[...,None]; k=np.maximum(s.sum(2),1); b=(B*s).sum(2)/k; b=b+.22*(i==MAT['piel']); z=(Z*s).sum(2)/k-hundir; hay=n>=S_*S_*.44
            sal[...,0]=i*16*hay; sal[...,1]=np.where(b<.02,0,np.where(b<.42,1,np.where(b<.83,2,3)))*64*hay; sal[...,2]=np.clip(128+z*6,1,255)*hay; sal[...,3]=255*hay
    if puntos:                                                          # rasgos: la cara dibujada, encima de la piel
        p,z,sexo,R=puntos; de=float(z@c); lad=float(z@der); k=min((0,1,2),key=lambda q: abs(math.acos(min(1,max(-1,de)))-q*math.pi/4))
        if de>-.3:
            u=int(math.floor((float(p@der)+W/2)*K+.5)); v=int(round((H-PIE-float(p@arr))*K)); sg=-1 if lad<-.1 else 1; zz=float((p+z*R)@vista)+(1.2 if k<2 else 1.9)
            es=lambda a: a if sg>0 else -1-a; l=[(es(a),b,'ojo',1) for a,b in CHICA[k]] if K==1 else [(es(CARA[sexo,k][0][0]+a),b-3,*LETRA[q]) for b,f in enumerate(CARA[sexo,k][1].strip('\n').split('\n')) for a,q in enumerate(f) if q!='.']
            for a,b,m,sh in l:
                if 0<=u+a<PW and 0<=v+b<PH and (sal[v+b,u+a,3] or k<2): sal[v+b,u+a]=(MAT[m]*16,sh*64,int(min(255,int(sal[v+b,u+a,2])+4)) if sal[v+b,u+a,3] else int(np.clip(128+(zz-hundir)*6,1,255)),255)
    return sal
TIPOS=('m','f','g'); TOP=('camiseta','camisa','jersey','sudadera','cazadora','abrigo','americana','vestido'); BAJO=('vaquero','pitillo','chandal','falda','corto','vestir'); PELO=('corto','rapado','tupe','raya','largo','media','mono','coleta','rizos','cresta','calva'); EXTRA=('gorra','gorro','barba','bufanda','mochila','bolso','bolsa','telefono','gafas')
def capa(nombre,c,J):
    k,q=nombre.split('_')[0],nombre.split('_')[-1]
    if k=='cuerpo': return cuerpo(c,J),rasgos(c,J)
    if k=='top': return top(c,J,q),()
    if k=='bajo': return bajo(c,J,q),()
    if k=='pelo': return pelo(c,J,q),()
    return extra(c,J,q),()
def hoja(nombre):
    """p. ej. cuerpo_m, top_f_abrigo, bajo_m_vaquero, pelo_f_largo, extra_m_gorra"""
    c=Cuerpo(nombre.split('_')[1]); w,h=W*K,H*K; im=np.zeros((h*LADOS,w*COLS,4),np.uint8)
    for a,n in ANIM.items():
        if nombre.endswith('telefono') and a!='movil': continue
        for i in range(n):
            L,p=capa(nombre,c,pose(c,a,i))
            for l in range(LADOS): x=(COL[a]+i)*w; im[l*h:(l+1)*h,x:x+w]=retrato(L,l,p,HUNDIR.get(nombre.split('_')[0],0))
    return Image.fromarray(im,'RGBA')
def todas():
    l=['cuerpo_'+t for t in TIPOS]+['top_%s_%s'%(t,q) for t in TIPOS for q in TOP if not(q=='vestido' and t!='f')]+['bajo_%s_%s'%(t,q) for t in TIPOS for q in BAJO if not(q=='falda' and t!='f')]
    return l+['pelo_%s_%s'%(t,q) for t in('m','f') for q in PELO]+['extra_%s_%s'%(t,q) for t in('m','f') for q in EXTRA]
# ---------------------------------------------------------------- vista previa con color, igual que hace el juego
def rampa(h):
    r,g,b=(int(h[i:i+2],16)/255 for i in(1,3,5)); f=lambda k,t: tuple(min(1,max(0,c*k*(1-t[3])+t[i]*t[3])) for i,c in enumerate((r,g,b)))
    return [f(.46,(.10,.04,.22,.18)),f(.74,(.16,.08,.26,.08)),f(1,(0,0,0,0)),f(1.16,(1,.86,.66,.10))]
def viste(capas,col,x,lado):
    W,H=globals()['W']*K,globals()['H']*K
    Z=np.zeros((H,W)); I=np.zeros((H,W),int); G=np.zeros((H,W),int)
    for im in capas:
        q=im[lado*H:(lado+1)*H,x*W:(x+1)*W]; m=(q[...,3]>0)&(q[...,2]>Z); Z[m]=q[...,2][m]; I[m]=q[...,0][m]//16; G[m]=q[...,1][m]//64
    out=np.zeros((H,W,4),np.uint8); R={MAT[k]:rampa(v) for k,v in col.items()}
    for y in range(H):
        for x_ in range(W):
            v=[(y+d,x_+e) for d,e in((0,1),(0,-1),(1,0),(-1,0)) if 0<=y+d<H and 0<=x_+e<W]
            if I[y,x_]:
                k=1.0; cara_=(MAT['piel'],MAT['ojo'],MAT['labio'],MAT['blanco'],MAT['pelo'])
                if any(I[a] and Z[a]-Z[y,x_]>10 and not(I[y,x_] in cara_ and I[a] in cara_) for a in v): k=.62
                c=R[I[y,x_]][G[y,x_]]; out[y,x_]=tuple(int(255*q*k) for q in c)+(255,)
            else:
                l=[a for a in v if I[a]]
                if l: c=R[I[l[0]]][0]; out[y,x_]=tuple(int(255*q*.38) for q in c)+(255,)
    return Image.fromarray(out,'RGBA')
BASE=dict(piel='#e0b29c',pelo='#2b2024',abrigo='#332d3c',camisa='#8a1c2a',pantalon='#2c3350',zapato='#1d1a22',detalle='#a9a6b0',ojo='#1a1020',labio='#a8605a',extra='#6a2430',blanco='#e8e2d8',claro='#cfc7ba')
if __name__=='__main__':
    from multiprocessing import Pool
    d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art','gente'); os.makedirs(d,exist_ok=True); f=sys.argv[1].split(',') if len(sys.argv)>1 else ['']
    l=[n for n in todas() if any(q in n for q in f)]
    def una(n): hoja(n).save('%s/%s.png'%(d,n),optimize=True)
    with Pool(4) as p: p.map(una,l,chunksize=1)
    json.dump(dict(ancho=W,alto=H,pie=PIE,anim={a:[COL[a],k] for a,k in ANIM.items()},material=MAT),open(d+'/gente.json','w')); print(len(l),'hojas')
