"""Personas de pocos polígonos, a la manera de Quake, Messiah u Omikron: cuerpo por anillos, textura pequeña pintada por programa y las mismas
poses que los personajes dibujados (arte_gente.py). Nada lleva esqueleto vivo: los huesos de cada fotograma van en una imagen y los lee el sombreador.
python3 tools/gente3d.py"""
import os,sys,json,math
import numpy as np
from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import arte_gente as AG
from arte_gente import V,rot,rodilla
TX=3.0                                           # píxeles de textura por unidad (16 unidades = una casilla)
HUESOS=['cad','pecho','cab','brazo0','ante0','mano0','brazo1','ante1','mano1','muslo0','pierna0','pie0','muslo1','pierna1','pie1']; HB={h:i for i,h in enumerate(HUESOS)}
MAT=dict(nada=0,piel=1,pelo=2,abrigo=3,camisa=4,pantalon=5,zapato=6,claro=7)
u_=lambda v: v/max(float(np.linalg.norm(v)),1e-6)
def minima(a,b):                                 # el giro más corto que lleva a hasta b
    a,b=u_(a),u_(b); v=np.cross(a,b); c=float(a@b)
    if c<-.9999: return -np.eye(3)
    k=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+k+k@k/(1+c)
def base(y,z): y=u_(y); x=u_(np.cross(y,z)); return np.stack([x,y,np.cross(x,y)],1)      # columnas
def marcos(J):
    """Un marco (giro, sitio) por hueso. Todos cuelgan del anterior por el giro más corto: así ninguna muñeca se retuerce."""
    M={}; arr=J['arr']; f=lambda g: rot(V(0,0,1),g)
    M['cad']=(base(arr,f(J['gc'])),J['cad']); M['pecho']=(base(arr,f(J['gh'])),J['cin']); M['cab']=(base(u_(J['cab']-J['cuello'])+V(0,.6,0),f(J['gcab']+J['gh']*.25)+V(0,-J.get('agacha',0),0)),J['cuello'])
    for s in(0,1):
        R=M['pecho'][0]; d1=J['codo'][s]-J['hom'][s]; R1=minima(R@V(0,-1,0),d1)@R; d2=J['mano'][s]-J['codo'][s]; R2=minima(R1@V(0,-1,0),d2)@R1
        M['brazo%d'%s]=(R1,J['hom'][s]); M['ante%d'%s]=(R2,J['codo'][s]); M['mano%d'%s]=(R2,J['mano'][s])
        R=M['cad'][0]; R1=minima(R@V(0,-1,0),J['rod'][s]-J['ing'][s])@R; R2=minima(R1@V(0,-1,0),J['tob'][s]-J['rod'][s])@R1
        M['muslo%d'%s]=(R1,J['ing'][s]); M['pierna%d'%s]=(R2,J['rod'][s]); M['pie%d'%s]=(base(np.cross(J['pun'][s]-J['tob'][s]+V(0,.7,0),f(J['gc'])@np.array([[0,0,1],[0,1,0],[-1,0,0]])),J['pun'][s]-J['tob'][s]+V(0,.7,0)) if 0 else marco_pie(J,s),J['tob'][s])
    return M
def marco_pie(J,s):
    z=u_(J['pun'][s]-J['tob'][s]+V(0,.7,0)); x=rot(V(1,0,0),J['gc']); x=u_(x-z*(x@z)); return np.stack([x,np.cross(z,x),z],1)
# ---------------------------------------------------------------- poses nuevas: manos llevadas a un sitio
def brazo_a(J,c,s,meta,codo,puno=0):
    h=J['hom'][s]; e,m=rodilla(h,np.array(meta,np.float32),5.6+c.alto*.4,5.0+c.alto*.4,u_(np.array(codo,np.float32))); J['codo'][s]=e; J['mano'][s]=m
def mezcla(a,b,k): return {q:a[q]+(b[q]-a[q])*k for q in a}
GUARDIA=dict(baja=1.1,inc=.10,gc=.30,gh=.42,cx=0.,cz=0.,ag=.12,i=V(-1.7,25.2,6.4),d=V(2.3,24.6,4.6),pi=V(-1.5,0,3.4),pd=V(2.3,0,-3.4),pt=.35)
JAB=dict(GUARDIA,baja=1.4,inc=.16,gc=.10,gh=-.05,cz=1.6,i=V(-.5,26.2,13.6),d=V(2.5,25.2,4.6),pi=V(-1.3,0,5.2))
CARGA=dict(GUARDIA,baja=1.9,inc=.06,gc=.46,gh=.82,cz=-.9,i=V(-1.6,25.6,6.0),d=V(4.4,22.6,1.0))
CRUZADO=dict(GUARDIA,baja=1.7,inc=.24,gc=-.42,gh=-.85,cz=2.6,i=V(-2.4,24.6,3.4),d=V(.2,26.0,14.2),pi=V(-1.5,0,5.0),pt=.9)
def figura(c,k):
    J={}; arr=V(0,math.cos(k['inc']),math.sin(k['inc'])); al=c.alto; cad=V(k['cx'],16.6+al-k['baja'],k['cz']-.2); J.update(cad=cad,gc=k['gc'],gh=k['gh'],arr=arr,cin=cad+arr*2.6,pecho=cad+arr*(7.5+al*.3),cuello=cad+arr*(10.4+al*.3),gcab=0,agacha=k['ag'])
    J['cab']=J['cuello']+arr*3.0+V(0,-.1,.5)
    for q in('hom','codo','mano','ing','rod','tob','pun'): J[q]=[None,None]
    for s,sg in((0,-1),(1,1)):
        J['hom'][s]=J['pecho']+arr*.75+rot(V(sg*(c.hombro-c.brazo*.55),0,0),k['gh']); brazo_a(J,c,s,k['i' if s==0 else 'd'],V(sg*.9,-1,-.25))
        ing=cad+rot(V(sg*c.cadera,-.3,0),k['gc']); pt=0 if s==0 else k['pt']; tob=k['pi' if s==0 else 'pd']+V(0,1.55+pt*1.2,0); r,tb=rodilla(ing,tob,7.55+al*.5,7.55+al*.5,rot(V(sg*.25,0,1),k['gc']*.8)); J['ing'][s]=ing; J['rod'][s]=r; J['tob'][s]=tb
        J['pun'][s]=tb+rot(V(sg*.3,-.7-2.1*math.sin(pt),.3+2.2*math.cos(pt)),.12 if s==0 else .55)
    return J
def suave(t): return t*t*(3-2*t)
def pelea(c,anim,i,n):
    t=i/n
    if anim=='guardia': w=math.sin(2*math.pi*t); k=dict(GUARDIA); k['baja']+=.28*w; k['i']=k['i']+V(0,.3*w,.15*w); k['d']=k['d']+V(0,-.25*w,.1*w); return figura(c,k)
    if anim=='jab':
        p=[(0,GUARDIA),(.18,mezcla(GUARDIA,CARGA,.25)),(.38,JAB),(.50,JAB),(1,GUARDIA)]
    else: p=[(0,GUARDIA),(.34,CARGA),(.44,CARGA),(.60,CRUZADO),(.72,CRUZADO),(1,GUARDIA)]
    for (a,A),(b,B) in zip(p,p[1:]):
        if t<=b: q=(t-a)/(b-a); return figura(c,mezcla(A,B,q**1.8 if B in(JAB,CRUZADO) and B is not A else suave(q)))
    return figura(c,GUARDIA)
ANIM=dict(quieto=12,hablar=16)                    # los demás gestos vienen de capturas de movimiento (tools/mocap_trozos.py)
CAPTADOS=('andar','trote','correr','guardia','jab','cruzado','gancho','cuerpo','caida','levanta','salto')
PADRE=dict(pecho='cad',cab='pecho',brazo0='pecho',ante0='brazo0',mano0='ante0',brazo1='pecho',ante1='brazo1',mano1='ante1',muslo0='cad',pierna0='muslo0',pie0='pierna0',muslo1='cad',pierna1='muslo1',pie1='pierna1')
ORDEN=['cad','pecho','cab']+[h+str(q) for q in(0,1) for h in('brazo','ante','mano','muslo','pierna','pie')]
GRUESO=dict(cad=2.3,pecho=2.2,cab=2.2,ante0=.9,ante1=.9,mano0=.8,mano1=.8,pierna0=1.1,pierna1=1.1,pie0=1.5,pie1=1.5)
_cap={}
def captado(c,R0,a):
    """Los marcos de un gesto captado, sobre el esqueleto de este cuerpo: los giros son de la captura y los largos, suyos."""
    if a not in _cap: _cap[a]=dict(np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)),'mocap',a+'.npz')))
    q=_cap[a]; l=np.linalg.norm; pierna=l(R0['pierna0'][1]-R0['muslo0'][1])+l(R0['pie0'][1]-R0['pierna0'][1]); F=[]
    loc={h:R0[p][0].T@(R0[h][1]-R0[p][1]) for h,p in PADRE.items()}
    for h in loc:
        if h[:-1] in('ante','mano','pierna','pie'): loc[h]=V(0,-l(loc[h]),0)
    for i in range(len(q['giros'])):
        G=dict(zip(ORDEN,q['giros'][i])); M={'cad':(G['cad'],q['cadera'][i]*pierna)}
        for h in HUESOS[1:]:
            R=G[h]
            if h.startswith('mano'): R=G['ante'+h[-1]]                    # la muñeca captada tiembla: se deja recta
            p=PADRE[h]; M[h]=(R,M[p][1]+M[p][0]@loc[h])
        F.append(M)
    pies=np.array([min(M['pie0'][1][1],M['pie1'][1][1]) for M in F]); ref=pies[-1] if a=='levanta' else pies[0] if a in('caida','salto') else np.percentile(pies,8); sube=1.5-ref
    for M in F:
        y=sube+max(0,max(g-M[h][1][1]-sube for h,g in GRUESO.items()))
        for h in M: M[h]=(M[h][0],M[h][1]+V(0,y,0))
    return F,float(q['paso'])*pierna
def pose(c,a,i):
    n=ANIM[a]
    if a in('guardia','jab','cruzado'): return pelea(c,a,i,n)
    v=AG.ANIM[a]; AG.ANIM[a]=n; J=AG.pose(c,a,i); AG.ANIM[a]=v; return J
# ---------------------------------------------------------------- malla
class Malla:
    def __init__(s,c): s.c=c; s.v=[]; s.uv=[]; s.h=[]; s.t=[]; s.parte=[]; s.cajas=[]; s.np=0; s.M=marcos(reposo(c))
    def pon(s,b,p): R,o=s.M[b]; return o+R@np.array(p,np.float32)
    def caja(s,w,h,pinta): s.cajas.append([max(4,int(math.ceil(w*TX))),max(3,int(math.ceil(h*TX))),pinta]); return len(s.cajas)-1
    def tubo(s,anillos,pinta,cerrado=True,tapa=(False,False),lados=None):
        """anillos: [(hueso, hueso2, peso2, [puntos en el espacio del primer hueso])...], de arriba abajo; el punto 0 es la costura, atrás."""
        s.np+=1; n=len(anillos[0][3]); P=[]; W=[]
        for b,b2,w,pts in anillos:
            fila=[s.pon(b,p) for p in pts]; P.append(fila); W.append((HB[b],HB[b2 or b],w if b2 else 0))
        P=np.array(P); cols=n+1 if cerrado else n
        Q=np.concatenate([P,P[:,:1]],1) if cerrado else P
        anc=max(float(np.linalg.norm(np.diff(f,axis=0),axis=1).sum()) for f in Q); dv=np.linalg.norm(np.diff(Q,axis=0),axis=2).mean(1); alt=float(dv.sum()); va=np.concatenate([[0],np.cumsum(dv)])/max(alt,1e-6)
        k=s.caja(anc,alt,pinta); i0=len(s.v)
        for r in range(len(Q)):
            L=np.linalg.norm(np.diff(Q[r],axis=0),axis=1); ua=np.arange(cols)/(cols-1)
            for q in range(cols): s.v.append(Q[r,q]); s.uv.append((k,ua[q],va[r])); s.h.append(W[r]); s.parte.append(s.np)
        for r in range(len(Q)-1):
            for q in range(cols-1): a=i0+r*cols+q; s.t+=[(a,a+1,a+cols+1),(a,a+cols+1,a+cols)]
        for lado,r in((0,0),(1,len(Q)-1)):
            if not tapa[lado]: continue
            m=len(s.v); s.v.append(Q[r,:n].mean(0)); s.uv.append((k,.5,va[r])); s.h.append(W[r]); s.parte.append(s.np)
            for q in range(cols-1): a=i0+r*cols+q; s.t.append((m,a+1,a) if lado==0 else (m,a,a+1))
def reposo(c): J=AG.pose(c,'quieto',0); return J
def elip(n,rx,rf,rb,cx=0,cy=0,cz=0,p=2.0,incl=0):
    r=[]
    for i in range(n):
        a=2*math.pi*i/n; s,co=math.sin(a),-math.cos(a); k=(abs(s)**p+abs(co)**p)**(-1/p); z=co*k*(rf if co>0 else rb); x=-s*k*rx; r.append((cx+x,cy+incl*z,cz+z))
    return r
# ---------------------------------------------------------------- pintar: a (0 atrás, .5 delante, 1 atrás), v (0 arriba, 1 abajo) -> luz y material
rng=np.random.RandomState(7)
def tela(a,v,m,g=.05,pliegues=(),osc=.0):
    h,w=a.shape; L=.88+rng.rand(h,w)*g-g/2
    for cv,fu in pliegues: L+=-fu*np.clip(1-np.abs(((v-cv)*h+np.sin(a*9+cv*20)*1.6))/1.3,0,1)+fu*.6*np.clip(1-np.abs(((v-cv)*h+np.sin(a*9+cv*20)*1.6)-1.8)/1.2,0,1)
    L*=1-osc*v; return np.stack([L,L,L,np.full((h,w),MAT[m],float)],2)
def linea(T,c,k): T[c,:3]*=k; return T
def crudo(T,c,rgb): T[c]=(*rgb,0); return T
def p_manga(m,puno=None,corta=0):
    def f(a,v):
        T=tela(a,v,m,.05,((.30,.10),(.47,.16),(.53,.12),(.60,.08),(.90,.12)),.06); linea(T,v<.05,.82)
        if puno: T[v>.95]=(*[.9]*3,MAT[puno])
        else: linea(T,v>.955,.72)
        return T
    return f
def p_pierna(a,v):
    T=tela(a,v,'pantalon',.07,((.06,.12),(.46,.14),(.52,.12),(.57,.08),(.90,.14),(.95,.10)),.05); linea(T,(np.abs(a-.25)<.02)|(np.abs(a-.75)<.02),.80); T[...,:3]*=(1+.10*np.clip(1-np.abs(a-.5)/.16,0,1)*np.clip(1-np.abs(v-.25)/.3,0,1))[...,None]; return linea(T,v>.97,.7)
def p_piel(a,v): return tela(a,v,'piel',.03)
def p_zapato(a,v): T=tela(a,v,'zapato',.06); T[...,:3]*=1.05; return linea(T,(v>.45)&(v<.52),.7)
def p_suela(a,v): T=tela(a,v,'zapato',.05); T[...,:3]*=.55; return T
def p_pelo(a,v): T=tela(a,v,'pelo',.05); h,w=a.shape; T[...,:3]*=(.82+.30*(np.sin(np.arange(w)*2.1+np.sin(np.arange(w)*.7)*2)>.1))[None,:,None]; T[...,:3]*=(1.12-.35*v)[...,None]; return T
def p_cabeza(c):
    f=c.tipo=='f'
    def g(a,v):
        h,w=a.shape; T=tela(a,v,'piel',.03); x=(a-.5)*w; y=v*h; cara=(np.abs(x)<w*.20); mit=lambda q: q*h
        T[...,:3]*=(1-.10*np.clip((v-.72)/.1,0,1))[...,None]*1.05                                                     # bajo la mandíbula
        X=np.floor(a*w).astype(int)-w//2; X=np.where(X<0,-1-X,X); Y=np.floor(y).astype(int); o=int(mit(.47)); na=int(mit(.605)); b=int(mit(.69))      # X: columnas desde el centro, igual a los dos lados
        en=lambda x0,x1,y0,y1: (X>=x0)&(X<=x1)&(Y>=y0)&(Y<=y1)
        T[en(1,6,o-2,o+2),:3]*=.92; T[en(2,5,o+2,o+2),:3]*=.93                                                          # cuenca y ojera
        crudo(T,en(2,5,o,o+1),(.84,.82,.78)); crudo(T,en(3,4,o,o+1),(.27,.18,.14)); crudo(T,en(3,3,o,o),(.10,.07,.08)); crudo(T,en(2,5,o-1,o-1),(.15,.09,.10))
        if f: crudo(T,en(6,6,o-1,o-1),(.15,.09,.10)); T[en(2,5,o-2,o-2),:3]*=(.93,.84,.86)
        ceja=en(2,5,o-4,o-4)|en(6,6,o-3,o-3) if f else en(2,6,o-4,o-4)|en(2,3,o-3,o-3); T[ceja]=(.78,.78,.78,MAT['pelo'])
        T[en(1,1,na,na),:3]*=.58; T[en(0,0,na,na),:3]*=.80; T[en(2,2,na-1,na),:3]*=.86; T[en(0,0,o,na-2),:3]*=1.06; T[en(1,1,o+1,na-2),:3]*=.95      # nariz
        an=2 if not f else 1
        T[en(0,an,b,b)]=(.50,.28,.27,0) if not f else (.52,.22,.25,0); T[en(0,an-1,b+1,b+1),:3]*=(.98,.80,.78); T[en(0,1,b+3,b+3),:3]*=.88; T[en(0,0,na+1,b-1),:3]*=.93
        if f: T[en(0,1,b+1,b+1)]=(.72,.36,.36,0)
        else: T[en(0,8,b-2,b+5)&((X+Y)%2==0)&~en(0,an,b,b+1),:3]*=.93                                                    # barba de un día
        T[en(5,7,na-1,na+1),:3]*=(1.03,.95,.94)
        return T
    return g
def p_torso(tipo,c):
    def g(a,v):
        h,w=a.shape; x=(a-.5)*w; y=v*h
        if tipo=='abrigo':                                             # abrigo abierto sobre camiseta
            T=tela(a,v,'abrigo',.05,((.34,.07),(.62,.08),(.70,.10)),.04); ab=w*(.050+.030*v); d=np.abs(x)<ab; S=tela(a,v,'camisa',.04,((.35,.10),(.55,.10),(.72,.10)),.10); T[d]=S[d]
            T[(np.abs(x)<w*.045)&(v<.085)&(v<.085-.5*np.abs(x)/w)]=(.95,.95,.95,MAT['piel']); T[np.abs(np.abs(x)-ab-.5)<.75,:3]*=.62
            sol=(np.abs(x)>ab+1)&(np.abs(x)<ab+1+w*.070*np.clip(1-v/.42,0,1)); T[sol,:3]*=1.20; T[np.abs(np.abs(x)-(ab+1.4+w*.070*np.clip(1-v/.42,0,1)))*(v<.42)+9*(v>=.42)<.6,:3]*=.66
            for bv in(.50,.66,.82): crudo(T,(np.abs(x-ab-2.6)<.75)&(np.abs(y-bv*h)<.75),(.10,.09,.11))
            for s in(-1,1): T[(np.abs(x-s*w*.155)<3.2)&(np.abs(y-.80*h-s*x*.12+s*s*.0)<.6),:3]*=.62
        if tipo=='sudadera':
            T=tela(a,v,'abrigo',.06,((.45,.08),(.70,.10),(.86,.14)),.03); linea(T,v>.93,.84); T[(v>.93)&((np.arange(w)%3)==0)[None,:],:3]*=.85
            bol=(np.abs(x)<w*.13)&(v>.62)&(v<.86); borde=bol&((np.abs(np.abs(x)-w*.13)<1)|(v<.645)); T[borde,:3]*=.68
            for s in(-1,1): T[(np.abs(x-s*1.9)<.55)&(v>.10)&(v<.34+.03*s)]=(.95,.95,.95,MAT['claro'])
        T[(np.abs(a-.25)<.012)|(np.abs(a-.75)<.012),:3]*=.84; return T
    return g
def p_falda(a,v): T=tela(a,v,'abrigo',.05,((.15,.06),),.05); h,w=a.shape; T[...,:3]*=(1-.10*(np.sin(a*2*math.pi*5)>.55))[...,None]; linea(T,v>.96,.72); linea(T,(np.abs(a-.0)<.02)|(np.abs(a-1)<.02),.7); return T
def p_liso(m,k=1): return lambda a,v: tela(a,v,m,.05)*np.array([k,k,k,1])
# ---------------------------------------------------------------- las partes
PERF=[(2.72,[(0,.9),(.5,.75),(.8,.25),(.85,-.3),(.7,-.95),(0,-1.2)]),(2.25,[(0,1.75),(.85,1.5),(1.35,.6),(1.45,-.4),(1.2,-1.6),(0,-2.0)]),(1.5,[(0,2.18),(.98,1.92),(1.68,.85),(1.82,-.4),(1.5,-2.05),(0,-2.45)]),(.62,[(0,2.36),(1.0,2.10),(1.80,.95),(1.93,-.4),(1.62,-2.2),(0,-2.62)]),
 (.12,[(0,2.28),(.85,2.02),(1.80,.95),(1.95,-.4),(1.60,-2.2),(0,-2.60)]),(-.62,[(0,2.95),(.80,2.12),(1.80,.90),(1.90,-.4),(1.50,-2.1),(0,-2.50)]),(-.86,[(0,2.42),(.85,2.12),(1.75,.85),(1.86,-.4),(1.42,-2.0),(0,-2.35)]),(-1.35,[(0,2.44),(.90,2.02),(1.62,.75),(1.76,-.4),(1.30,-1.85),(0,-2.15)]),
 (-2.0,[(0,2.30),(.82,1.92),(1.42,.65),(1.50,-.4),(1.12,-1.65),(0,-1.9)]),(-2.45,[(0,1.95),(.58,1.62),(1.05,.45),(1.20,-.4),(1.0,-1.45),(0,-1.7)]),(-2.75,[(0,.95),(.62,.85),(1.0,.30),(1.10,-.4),(.95,-1.3),(0,-1.55)]),(-4.3,[(0,.85),(.66,.75),(1.02,.25),(1.12,-.4),(.95,-1.25),(0,-1.45)])]
def vuelta(m,k=1,kx=1,cy=0,cz=0): d=[(m[q][0]*kx,m[q][1]) for q in range(6)]; r=[(0,d[5][1])]+[(-d[q][0],d[q][1]) for q in(4,3,2,1)]+[(0,d[0][1])]+[d[q] for q in(1,2,3,4)]; return [(x*k,cy,z*k+cz) for x,z in r]
def cabeza(M):
    c=M.c; kx=.93 if c.tipo=='f' else 1.0; kz=.95 if c.tipo=='f' else 1.0; CY=2.85
    M.tubo([('cab','pecho',.75 if y<-4 else 0,[(x,y_,z) for x,y_,z in vuelta([(a*kx,b*kz) for a,b in m],1,1,CY+y*(.97 if c.tipo=='f' else 1),.25)]) for y,m in PERF],p_cabeza(c),tapa=(True,False))
    for s in(-1,1): M.tubo([('cab',None,0,[(s*(1.78*kx+e),CY+.35-h,-.35+z) for e,h,z in((0,0,-.35),(.42,0,-.55),(.30,0,.15),(0,0,.25))]),('cab',None,0,[(s*(1.72*kx+e),CY+.35-h,-.35+z) for e,h,z in((0,1.35,-.30),(.18,1.35,-.35),(.15,1.3,.05),(0,1.3,.1))])],p_piel,tapa=(True,True))
def pelo(M,q):
    c=M.c; kx=.93 if c.tipo=='f' else 1.0; CY=2.85; f=lambda y,k,cae=0,alza=0: [(x,CY+y+alza*(1 if z>0 else 0)+cae*(1 if z<-1 else 0),z) for x,_,z in vuelta([(a*kx,b) for a,b in next(m for yy,m in PERF if yy<=y+.01)],k,1,0,.25)]
    if q=='corto':
        M.tubo([('cab',None,0,f(2.72,1.5,0,.35)),('cab',None,0,f(2.25,1.20,0,.35)),('cab',None,0,f(1.5,1.13,0,.1))],p_pelo,tapa=(True,False))
        an=[f(1.5,1.13,0,.1),f(.62,1.10),f(-.62,1.08),f(-1.9,1.06)]; 
        M.tubo([('cab',None,0,[a[i] for i in(8,9,0,1,2)]) for a in an[:4]],p_pelo,cerrado=False)
        M.tubo([('cab',None,0,[an[0][i] for i in(7,8)]),('cab',None,0,[an[1][i] for i in(7,8)]),('cab',None,0,[(an[2][7][0]*.99,an[2][7][1]+.5,an[2][7][2]-.55),an[2][8]])],p_pelo,cerrado=False); M.tubo([('cab',None,0,[an[0][i] for i in(2,3)]),('cab',None,0,[an[1][i] for i in(2,3)]),('cab',None,0,[an[2][2],(an[2][3][0]*.99,an[2][3][1]+.5,an[2][3][2]-.55)])],p_pelo,cerrado=False)
        M.tubo([('cab',None,0,[(-1.9,CY+2.3,1.3),(-.8,CY+2.85,2.1),(.5,CY+2.9,2.15),(1.9,CY+2.3,1.3)]),('cab',None,0,[(-1.95,CY+1.25,1.25),(-.9,CY+1.15,2.55),(.3,CY+1.55,2.65),(1.9,CY+1.5,1.3)])],p_pelo,cerrado=False)
    if q=='coleta':
        M.tubo([('cab',None,0,f(2.72,1.45,0,.3)),('cab',None,0,f(2.25,1.16,0,.3)),('cab',None,0,f(1.5,1.09,0,.25))],p_pelo,tapa=(True,False)); an=[f(1.5,1.09,0,.25),f(.62,1.07),f(-.62,1.05),f(-1.7,1.03)]
        M.tubo([('cab',None,0,[a[i] for i in(8,9,0,1,2)]) for a in an],p_pelo,cerrado=False)
        for g in((7,8),(2,3)): M.tubo([('cab',None,0,[a[i] for i in g]) for a in an[:3]],p_pelo,cerrado=False)
        M.tubo([('cab',None,0,elip(6,.35,.35,.35,0,CY+1.6,-2.5)),('cab',None,0,elip(6,.95,.8,.9,0,CY+1.2,-3.5)),('cab',None,0,elip(6,.9,.7,.8,0,CY-1.2,-4.0)),('cab','pecho',.35,elip(6,.35,.3,.3,0,CY-4.2,-3.7))],p_pelo,tapa=(False,True))
def brazos(M,m,g,puno=None):
    c=M.c; b=c.brazo*g; L1=float(np.linalg.norm(M.M['brazo0'][1]-M.M['ante0'][1])); L2=float(np.linalg.norm(M.M['ante0'][1]-M.M['mano0'][1]))
    for s in(0,1):
        sg=(-1,1)[s]; B,A,H='brazo%d'%s,'ante%d'%s,'mano%d'%s; E=lambda r,y,k=1.0,x=0,z=0: elip(7,r,r*k,r*k,x,y,z)
        M.tubo([(B,'pecho',.55,E(b*.55,1.15,1.1,-sg*.55)),(B,'pecho',.35,E(b*1.14,.45,1.12,-sg*.25)),(B,None,0,E(b*1.18,-1.1,1.1)),(B,None,0,E(b*1.05,-L1*.62,1.08)),(B,A,.5,E(b*.98,-L1+.35,1.08)),(A,B,.25,E(b*1.0,-.9,1.1)),(A,None,0,E(b*.95,-L2*.45,1.05)),(A,None,0,E(b*.80,-L2+.15,1.0))],p_manga(m,puno),tapa=(True,True))
        r=.62 if c.tipo=='f' else .74                                   # mano cerrada a medias: palma, dedos y pulgar
        M.tubo([(A,H,.5,elip(6,r*.72,r*.8,r*.8,0,-L2+.3,0)),(H,None,0,elip(6,r*.80,r*1.15,r*1.15,0,-.45,.05)),(H,None,0,elip(6,r*.78,r*1.30,r*1.2,-sg*.05,-1.35,.15)),(H,None,0,elip(6,r*.62,r*1.1,r*.95,-sg*.35,-2.05,.25))],p_piel,tapa=(False,True))
        M.tubo([(H,None,0,elip(4,.28,.28,.28,-sg*.25,-.5,r*1.05)),(H,None,0,elip(4,.24,.26,.26,-sg*.55,-1.45,r*1.35))],p_piel,tapa=(True,True))
def piernas(M,g=1.0):
    c=M.c; m=c.muslo*g+.10; L1=float(np.linalg.norm(M.M['muslo0'][1]-M.M['rod' if 0 else 'pierna0'][1])); L2=float(np.linalg.norm(M.M['pierna0'][1]-M.M['pie0'][1]))
    for s in(0,1):
        sg=(-1,1)[s]; A,B,P='muslo%d'%s,'pierna%d'%s,'pie%d'%s; E=lambda r,y,kf=1.0,kb=1.0,x=0,z=0: elip(8,r,r*kf,r*kb,x,y,z)
        M.tubo([(A,'cad',.55,E(m*1.06,.5,1.05,1.22 if g!=1.0 else 1.0,sg*.05,-.1)),(A,'cad',.2,E(m*1.06,-1.0,1.08,1.15 if g!=1.0 else 1.0)),(A,None,0,E(m*.94,-L1*.5,1.08,1.05)),(A,B,.35,E(m*.80,-L1+.9,1.05,1.0)),(B,A,.35,E(m*.76,-.7,1.08,1.0)),(B,None,0,E(m*.78,-L2*.35,.95,1.18)),(B,None,0,E(m*.66,-L2*.75,1,1.05)),(B,P,.3,E(m*.74,-L2+.35,1.15,1.0,0,.05))],p_pierna)
        # zapato: del talón a la punta
        an=[(-1.55,.62,.55),(-1.0,.82,1.15),(.1,.84,1.25),(1.2,.96,.80),(2.3,.92,.50),(3.0,.55,.30)]; f=[]
        for z,w,h in an: f.append((P,None,0,[(0,-1.45,z),(-w,-1.45,z),(-w*.98,-1.0,z),(-w*.6,-1.2+h,z),(w*.6,-1.2+h,z),(w*.98,-1.0,z),(w,-1.45,z)]))
        M.tubo(f,lambda a,v: p_zap(a,v),tapa=(True,True))
def p_zap(a,v): T=tela(a,v,'zapato',.06); T[...,:3]*=1.08; s=(a<.16)|(a>.84); T[s,:3]*=.5; T[(np.abs(a-.5)<.10)&(v>.35)&(v<.62)&((np.indices(a.shape)[0]%2)==0)]=(.8,.8,.8,MAT['claro']); return T
def torso(M,q):
    c=M.c; a,b=c.torso; g=1.13 if q=='abrigo' else 1.12; X=1.50; f=c.tipo=='f'; AL=7.5+c.alto*.3-2.6; n=12
    E=lambda r,y,kf=1,kb=1,x=X,z=0,p=2.3: elip(n,r*g*x,r*g*kf,r*g*kb,0,y,z,p)
    an=[('pecho',None,0,E(1.25,AL+2.35,1.0,1.1,1.05,-.25,2)),('pecho',None,0,E(1.62,AL+1.75,.95,1.1,1.45,-.25,2)),('pecho',None,0,E(a*.90,AL+1.05,.80,1.0,1.58,-.1)),('pecho',None,0,E(a*1.0,AL-.3,1.0 if not f else 1.0,1.0,1.50)),('pecho',None,0,E(a*1.02,AL-2.2,1.04 if not f else 1.36,.98,1.44))]
    an+=[('pecho','cad',.3,E(b*1.02,AL-4.3,1.0,.95,1.48)),('cad','pecho',.4,E(b*.98 if not f else b*.94,2.0,1.0,.95,1.50)),('cad',None,0,E((b if not f else b*1.10)*1.06,.2,1.0,1.15,1.50)),('cad',None,0,E((b if not f else b*1.12)*1.05,-1.1,1.0,1.18,1.46))]
    if q=='abrigo': an[-2:]=[(b1,b2,w,[(x*.86,y,z*.80) for x,y,z in P]) for b1,b2,w,P in an[-2:]]      # por debajo del faldón
    M.tubo(an,p_torso(q,c),tapa=(True,True))
    if q=='abrigo':
        L=7.0                                                           # faldón abierto por delante: cada mitad sigue a su pierna
        for s in(0,1):
            sg=(-1,1)[s]; A='muslo%d'%s; f=[]
            for k,(y,w,r) in enumerate(((2.6,.95,.90),(.4,.82,1.0),(-2.4,.52,1.10),(-5.0,.34,1.19),(-L-.9,.26,1.27))):
                pts=[]; ang=[-.05,.12,.28,.44,.60,.78,.92] 
                for t in ang: al=math.pi*t; rx=b*g*X*1.07*r; rz=b*g*(1.16 if t<.5 else 1.16+.16*(k>1))*r; x=sg*math.sin(al)*rx; z=-math.cos(al)*rz*(1.02 if t<.5 else 1); pts.append((x-sg*c.cadera*(1 if 1 else 0),y+.3,z))
                f.append((A,'cad',w,pts if s==0 else pts[::-1]))
            M.tubo(f,p_falda,cerrado=False)
        M.tubo([('pecho',None,0,[(x*1.0,AL+y,z) for x,y,z in((-1.25,2.0,1.35),(-2.0,2.5,.2),(-1.35,2.9,-1.55),(0,3.0,-1.95),(1.35,2.9,-1.55),(2.0,2.5,.2),(1.25,2.0,1.35))]),('pecho',None,0,[(x,AL+y,z) for x,y,z in((-1.7,1.0,2.2),(-2.9,1.35,.3),(-1.9,1.5,-2.1),(0,1.5,-2.5),(1.9,1.5,-2.1),(2.9,1.35,.3),(1.7,1.0,2.2))])],lambda a,v: p_liso('abrigo',1.12)(a,v),cerrado=False)
    if q=='sudadera':
        M.tubo([('pecho',None,0,elip(8,1.75,1.5,1.5,0,AL+2.3,-.3,2,-.15)),('pecho',None,0,elip(8,2.2,1.95,2.5,0,AL+1.9,-.45,2,-.15)),('pecho',None,0,elip(8,2.0,1.6,2.9,0,AL+.9,-.6,2,-.25)),('pecho',None,0,elip(8,1.2,.8,2.4,0,AL+.1,-.6,2,-.1))],p_liso('abrigo',.95),tapa=(False,False))
# ---------------------------------------------------------------- montar y guardar
def monta(nombre,tipo,partes):
    c=AG.Cuerpo(tipo); M=Malla(c); partes(M); v=np.array(M.v,np.float32); t=np.array(M.t); parte=np.array(M.parte)
    N=np.zeros_like(v); fn=np.cross(v[t[:,2]]-v[t[:,0]],v[t[:,1]]-v[t[:,0]])
    clave={}; rep=np.zeros(len(v),int)
    for i,p in enumerate(v): rep[i]=clave.setdefault((parte[i],)+tuple(np.round(p,2)),i)
    for k in range(3): np.add.at(N,rep[t[:,k]],fn)
    N=N[rep]; N/=np.maximum(np.linalg.norm(N,axis=1),1e-6)[:,None]
    # cada parte mira hacia fuera
    # atlas por estantes
    W=128; orden=sorted(range(len(M.cajas)),key=lambda k:-M.cajas[k][1]); sitio={}; x=y=alto=0
    for k in orden:
        w,h,_=M.cajas[k]; w=min(w,W)
        if x+w>W: x=0; y+=alto; alto=0
        sitio[k]=(x,y,w,h); x+=w; alto=max(alto,h)
    H=1
    while H<y+alto: H*=2
    A=np.zeros((H,W,4),np.uint8)
    for k,(x,y,w,h) in sitio.items():
        a,vv=np.meshgrid((np.arange(w)+.5)/w,(np.arange(h)+.5)/h); T=M.cajas[k][2](a,vv); A[y:y+h,x:x+w,:3]=np.clip(T[...,:3]*200,0,255); A[y:y+h,x:x+w,3]=255-T[...,3]*16
    uv=np.array([((sitio[k][0]+.05+u*(sitio[k][2]-.1))/W,(sitio[k][1]+.05+q*(sitio[k][3]-.1))/H) for k,u,q in M.uv],np.float32)
    # huesos por fotograma
    R0={h:M.M[h] for h in HUESOS}; filas=[]; col={}; n=0
    gestos={a:([marcos(pose(c,a,i)) for i in range(q)],0) for a,q in ANIM.items()}; gestos.update({a:captado(c,R0,a) for a in CAPTADOS})
    for a,(G,paso) in gestos.items():
        q=len(G); col[a]=[n,q,round(float(paso),2)]; n+=q
        for F in G:
            fila=[]
            for h in HUESOS:
                (Ra,oa),(Rb,ob)=R0[h],F[h]; R=Rb@Ra.T; o=(ob-R@oa)/16; fila+=[[*R[0],o[0]],[*R[1],o[1]],[*R[2],o[2]]]
            filas.append(fila)
    B=np.array(filas,np.float32); d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art','gente3d'); os.makedirs(d,exist_ok=True)
    Image.fromarray(A,'RGBA').save('%s/%s.png'%(d,nombre))
    r=lambda q: [round(float(z),4) for z in np.array(q).ravel()]
    json.dump(dict(v=r(v/16),n=r(N),uv=r(uv),h=[int(z) for a,b,_ in M.h for z in(a,b)],w=r([w for *_,w in M.h]),t=[int(z) for z in t.ravel()],anim=col,huesos=len(HUESOS),filas=len(B)),open('%s/%s.json'%(d,nombre),'w'),separators=(',',':'))
    B.tofile('%s/%s.bin'%(d,nombre)); print(nombre,len(v),'vértices',len(t),'triángulos, textura',W,H)
def el(M): torso(M,'abrigo'); brazos(M,'abrigo',1.16); piernas(M); cabeza(M); pelo(M,'corto')
def ella(M): torso(M,'sudadera'); brazos(M,'abrigo',1.20); piernas(M,.94); cabeza(M); pelo(M,'coleta')
if __name__=='__main__': monta('el','m',el); monta('ella','f',ella)
