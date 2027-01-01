"""Las zonas de la ciudad (tools/datos/zonas/, hechas con datos-cordoba/mapas/programa) y cómo encaja cada una con las demás.

  Cada zona está girada para que sus calles salgan rectas. «mundo» son metros reales alrededor del Zoco; «datos», casillas de 0,8 m de
  la zona; «juego», las casillas del mapa que se pisa. Donde dos zonas se pisan manda la primera de ORDEN.
  Aquí se decide también el estilo de cada edificio, para que el mismo edificio se vea igual desde las dos zonas que lo comparten."""
import json,gzip,math,os,bisect,random,functools
AQ=os.path.dirname(os.path.abspath(__file__)); M=64                        # casillas de la zona vecina que se ven al otro lado
ORDEN='poniente ciudad_jardin victoria centro norte noroeste oeste sur suroeste ciudad_jardin_sur ciudad_jardin_norte cruz_conde vista_alegre_este cercadilla palmeras parque_azahara miralbaida huerta_isabel_oeste alameda_norte turrunuelos_este turrunuelos_oeste alameda_sur'.split()
NOMBRE=dict(poniente='Poniente',ciudad_jardin='Ciudad Jardín',norte='Olivos Borrachos',noroeste='Electromecánicas',oeste='Polígono de Poniente',sur='Vista Alegre',suroeste='Parque de las Avenidas',ciudad_jardin_sur='Ciudad Jardín sur',ciudad_jardin_norte='Medina Azahara',
  cruz_conde='Parque Cruz Conde',vista_alegre_este='Vista Alegre este',cercadilla='Cercadilla',palmeras='Las Palmeras',parque_azahara='Parque Azahara',miralbaida='Miralbaida',huerta_isabel_oeste='Huerta de Santa Isabel',alameda_norte='Alameda del Obispo',turrunuelos_este='Turruñuelos',turrunuelos_oeste='Camino de Turruñuelos',alameda_sur='La Alameda, hasta el río',victoria='Paseo de la Victoria',centro='Centro')
JUGABLES='poniente sur ciudad_jardin ciudad_jardin_sur norte oeste ciudad_jardin_norte suroeste noroeste cercadilla cruz_conde vista_alegre_este miralbaida parque_azahara huerta_isabel_oeste palmeras alameda_norte turrunuelos_este turrunuelos_oeste alameda_sur'.split()      # las que se pueden pisar: en las demás, valla
MAPA=lambda z: 'manzana' if z=='poniente' else z                           # cómo se llama su mapa en el juego
CUERPO=dict(cubeta=[4,2],fuente_patio=[4,3],valla=[3,1],valla_lado=[1,3],valla_piscina=[1,1],puerta_piscina=[1,3])
def cuerpo(t,s=None):
    """Casillas que cierra un objeto, de ancho y de fondo hacia el norte: las que ocupa lo que se ve (lo comprueba tests/choques.tscn)."""
    return CUERPO.get(t) or ([s[0],2] if s and s[1]==1 and t.startswith('coche_') else s)      # aparcado de lado, un coche mide casi dos casillas de ancho

def tr(v,A):
    k=max(1,min(len(A)-1,bisect.bisect_right([a for a,_ in A],v))); (a,p),(b,q)=A[k-1],A[k]; return p+(v-a)*(q-p)/(b-a)
def inv(v,A): return tr(v,[(q,p) for p,q in A])
class Zona:
    def __init__(s,n):
        s.n=n; s.k=ORDEN.index(n); s.d=d=json.load(gzip.open(f'{AQ}/datos/zonas/{n}.json.gz')); s.w,s.h=d['ancho'],d['alto']; s.suelo=d['suelo']
        g=math.radians(d['giro']); s.co,s.se=math.cos(g),math.sin(g); s.cx,s.cy=d['centro_real']
        if n=='poniente':                          # las calles de la manzana casan con las hechas a mano (manzana.py)
            s.AX=[(0,21-319*.8),(319,21),(349,39),(475,141),(497,168),(s.w,168+(s.w-497)*.8)]; s.AY=[(0,14-317*.8),(317,14),(336,35),(413,95),(428,107),(s.h,107+(s.h-428)*.8)]
        else: s.AX=[(0,0),(s.w,s.w*.8)]; s.AY=[(0,0),(s.h,s.h*.8)]
    @functools.cached_property
    def bid(s):
        """Casilla de datos -> número de edificio en toda la ciudad, o -1."""
        b=[[-1]*s.w for _ in range(s.h)]
        for e in s.d['edificios']:
            for k,f in enumerate(e['filas']):
                for x,n in f: b[e['caja'][1]+k][x:x+n]=[s.k*10000+e['id']]*n
        return b
    def a_mundo(s,x,y): u=(x-s.w/2)*.8; v=(s.h/2-y)*.8; return s.cx+u*s.co-v*s.se,s.cy+u*s.se+v*s.co
    def de_mundo(s,X,Y): X-=s.cx; Y-=s.cy; return (X*s.co+Y*s.se)/.8+s.w/2,s.h/2-(Y*s.co-X*s.se)/.8
    def cabe(s,x,y): return 0<=x<s.w and 0<=y<s.h
    def juego_a_mundo(s,x,y): return s.a_mundo(inv(x,s.AX),inv(y,s.AY))
    def mundo_a_juego(s,X,Y): x,y=s.de_mundo(X,Y); return tr(x,s.AX),tr(y,s.AY)
@functools.lru_cache(None)
def zona(n): return Zona(n)
def dueno(X,Y,entre=ORDEN):
    """De qué zona es un punto del mundo, y en qué punto de sus datos cae."""
    for n in entre:
        z=zona(n); x,y=z.de_mundo(X,Y)
        if z.cabe(x,y): return n,x,y
    return None,0,0
def vecinas(n):
    """Zonas que asoman en el mapa de n, con su margen; n incluida."""
    z=zona(n); m=M/.8+4; r=[]
    for o in ORDEN:
        q=zona(o); ps=[z.a_mundo(x,y) for i in range(41) for x,y in((-m+(z.w+2*m)*i/40,-m),(-m+(z.w+2*m)*i/40,z.h+m),(-m,-m+(z.h+2*m)*i/40),(z.w+m,-m+(z.h+2*m)*i/40))]+[z.a_mundo(z.w*i/8,z.h*j/8) for i in range(9) for j in range(9)]
        if o==n or any(q.cabe(*q.de_mundo(*p)) for p in ps): r.append(o)
    return r
class Lamina:
    """El mapa de una zona con lo que asoma de las vecinas: letra, edificio y dueño de cada casilla del juego."""
    def __init__(s,n):
        z=s.z=zona(n); s.vec=vecinas(n); s.px0,s.py0=int(z.AX[0][1])+1,int(z.AY[0][1])+1; s.px1,s.py1=int(z.AX[-1][1])-1,int(z.AY[-1][1])-1
        s.ox,s.oy,s.ex,s.ey=s.px0-M,s.py0-M,s.px1+M,s.py1+M; s.G=[]; s.B=[]; s.D=[]
        X=[inv(x+.5,z.AX) for x in range(s.ox,s.ex)]; zs=[zona(o) for o in s.vec]; ante=[q for q in zs if q.k<z.k]
        for y in range(s.oy,s.ey):
            v=inv(y+.5,z.AY); g=[]; b=[]; d=[]
            for u in X:
                P=z.a_mundo(u,v); due=None; l='~'; e=-1
                for q in (zs if not z.cabe(u,v) else ante+[z]):
                    a,c=q.de_mundo(*P)
                    if not q.cabe(a,c): continue
                    due=due or q.n; i,j=int(a),int(c)
                    if q.suelo[j][i]=='-': continue
                    l=q.suelo[j][i]; e=q.bid[j][i] if l=='X' else -1; break
                g.append(l); b.append(e); d.append(due)
            s.G.append(g); s.B.append(b); s.D.append(d)
PUBLICO=('school','church','religious','sports_centre','university','public','hospital','civic','college','office','government','kindergarten')
GAMA=dict(ciudad_jardin=['crema','beis','ladrillo','oscuro','crema','albero','blanco'],bloque_norte=['ladrillo','beis','blanco','crema','naranja','ladrillo'],bloque_sur=['ladrillo','naranja','crema','blanco','ladrillo','oscuro','albero'],bloque_reciente=['blanco','reciente','reciente','ladrillo'],bloque_palmeras=['palmera'],centro=['crema','beis','blanco'],republica_argentina=['beis','oscuro'],casco=['cal'],gran_teatro=['crema'],equipamiento=['beis','blanco'],casa_baja=['cal'],nave=['nave'],poniente=['oscuro','ladrillo','ladrillo','albero','beis','crema','naranja'])
def estilos(n,L,antes):
    """Estilo y plantas de cada edificio de la zona. Si uno sigue en una zona anterior, como allí («antes»)."""
    E={L.z.k*10000+e['id']:e for e in L.z.d['edificios']}; celdas={i:[] for i in E}; toca={}
    for y,(f,d) in enumerate(zip(L.B,L.D)):
        for x,i in enumerate(f):
            if i in E and d[x]==n: celdas[i].append((x+L.ox,y+L.oy))
            if i in E and d[x]==n:
                for a,c in((1,0),(-1,0),(0,1),(0,-1),(2,0),(-2,0),(0,2),(0,-2)):
                    if 0<=y+c<len(L.B) and 0<=x+a<len(f) and L.B[y+c][x+a] in antes: toca.setdefault(i,L.B[y+c][x+a])
    padre={i:i for i in E}
    def raiz(i):
        while padre[i]!=i: i=padre[i]
        return i
    for i,c in celdas.items():
        for x,y in c:
            for a,b in((x+1,y),(x,y+1)):
                q=L.B[b-L.oy][a-L.ox] if a<L.ex and b<L.ey else -1
                if q in celdas and q!=i: padre[raiz(q)]=raiz(i)
    r={}; medio=next((i for i,c in celdas.items() if n=='poniente' and (60,-20) in c),None); esquina=next((i for i,c in celdas.items() if n=='poniente' and (60,112) in c),None)
    for i,e in E.items():
        c=celdas[i]; r_=random.Random(raiz(i)*7+3); p=max(1,min(9 if n=='poniente' else 12,e['plantas'])); t=e['estilo']
        if t=='bloque_palmeras' and e['caja'][1]>870: t='bloque_norte'      # al sur de la carretera ya es Parque Azahara
        if t=='zoco': s='zoco'
        elif i==medio: s='mayores'
        elif t=='ladrillo_naranja': s='naranja'
        elif t=='albero': s='albero'
        elif e['uso']=='stadium': s='coso'; p=3
        elif n=='poniente' and c and p<=3 and max(y for _,y in c)<-120 and max(x for x,_ in c)<60: s='cal'; p=min(p,2)
        elif e['uso'] in PUBLICO or t=='equipamiento' or (n=='poniente' and len(c)>4200): s='beis' if n=='poniente' else r_.choice(GAMA['equipamiento']); p=min(p,3)
        elif t=='nave': s='nave'; p=min(p,2)
        elif t=='casa_baja': s='cal' if p<3 else r_.choice(['cal','crema','blanco']); p=min(p,4)
        elif p==1: s='crema'
        else: s=r_.choice(GAMA[t])
        if i==esquina: s='oscuro'
        if i in toca: s=antes[toca[i]][0]; p=p if abs(p-antes[toca[i]][1])>2 else antes[toca[i]][1]
        r[i]=(s,p)
    return r
def tabla():
    """Lo que el juego necesita para pasar de una zona a otra: content/reglas/ciudad.json."""
    return dict(id='ciudad',margen=M,zonas=[dict(zona=n,mapa=MAPA(n) if n in JUGABLES else '',nombre=NOMBRE[n],centro=[zona(n).cx,zona(n).cy],giro=zona(n).d['giro'],ancho=zona(n).w,alto=zona(n).h,ejes=[zona(n).AX,zona(n).AY]) for n in ORDEN])
if __name__=='__main__':
    import time
    for n in ORDEN:
        z=zona(n); p=z.juego_a_mundo(100,50); q=z.mundo_a_juego(*p); assert abs(q[0]-100)+abs(q[1]-50)<1e-6
        print(n,vecinas(n))
    t=time.time(); L=Lamina('sur'); print('lámina',time.time()-t)
