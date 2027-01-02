"""Gente PROVISIONAL del barrio, con nombres inventados y rutina propia: content/personas/manzana.json y barrio.json.
Se sustituirá por el reparto definitivo de carlos. Los caminos largos se calculan aquí y van en la ficha («via»): así el juego
sabe dónde está cada cual a cualquier hora sin buscar camino. Pasar después de tools/barrio.py.
python3 tools/paseantes.py: todos los barrios que se pisan. python3 tools/paseantes.py sur: solo ese, en content/personas/zonas/sur.json."""
import ctypes,json,os,random,heapq,sys,zlib,subprocess
from multiprocessing import Pool
R=random.Random(1957)
NOM=dict(f='Carmela Rafi Inma Pilar Lola Encarni Noelia Mati Concha Araceli Fuensanta Yoli Salud Nerea Amparo Chari Merche Tamara Virtudes Casilda Fátima Brígida Olvido Nati Sole Paqui Zaida Gema Rocío Blanca Manuela Angustias Jimena Begoña Lorena Marisol Candela Elvira Trini Dolores Aurora Macarena'.split(),m='Curro Manolo Andrés Pepe Joaquín Nano Rafa Anselmo Ismael Dani Paquito Germán Lucas Fede Tobías Abel Quique Ginés Blas Severo Yeray Fermín Hilario Saúl Tino Eloy Gaspar Nico Ramiro Emilio Bartolo Óscar Julián Felipe Simón Aitor Cosme Marcial Rubén Salva Leandro Benito'.split())
PELO=dict(f=['largo','mono','media','corto'],m=['corto','corto','rapado','cresta'])
def viste(p,s,viejo):
    """Cuerpo, cara y ropa de invierno de cada cual (piezas de tools/gente3d.py). Con su propia suerte: cambiar esto no cambia la vida de nadie."""
    r=random.Random('ropa '+p['id']); d=p['dialogo'].split('/')[-1]; a=p['aspecto']; joven=d=='joven'; f=s=='f'; u=lambda **k: r.choices(list(k),list(k.values()))[0]
    a['pelo']=(u(corto=35,rizado=30,mono=20,media=15) if viejo else u(largo=29,media=22,coleta=20,mono=12,rizado=11,corto=8,rapado=1)) if f else (u(corto=45,calvo=38,rizado=10,rapado=7) if viejo else u(corto=42,rapado=20,rizado=15,calvo=6,largo=5,media=5,coleta=3,cresta=6 if joven else 0))
    cara=r.choice([2,3,3] if viejo else [1,1,4] if joven else [0,0,1,2,4]) if f else r.choice([3,3,3,4] if viejo else [1,1,0] if joven else [0,0,1,2,2,4])
    torso=dict(mayor=dict(abrigo=40,jersey=12,cazadora=14,plumas=34),joven=dict(sudadera=44,plumas=26,cazadora=20,abrigo=10),noche=dict(sudadera=35,cazadora=35,plumas=20,abrigo=10),camarero=dict(camisa=1)).get(d,dict(abrigo=29,plumas=27,cazadora=23,sudadera=12,jersey=9))
    pier=u(falda=45 if viejo else 12,pantalon=35,vaquero=10 if viejo else 45,chandal=3) if f else u(pantalon=70 if viejo else 35,vaquero=25 if viejo else 48,chandal=22 if joven else 5)
    ex=[x for x,k in(('gafas',.5 if viejo else .17),('gorro',.14),('bufanda',.20)) if r.random()<k]+([u(mochila=45 if joven else 9,bolso=(38 if f else 3) if not joven else 8,nada=50)] if d!='camarero' else []); g=lambda m,d,a,b: round(min(b,max(a,r.gauss(m,d))),3)
    a.update(cuerpo=s,cara=cara,torso=u(**torso),piernas=pier,pies='zapatillas' if joven or pier=='chandal' else u(zapatos=45,zapatillas=38,botas=17),extras=[x for x in ex if x!='nada'],talla=g((.975 if f else 1.015)-(.02 if viejo else .01 if joven else 0),.032,.90,1.09),grosor=g(.004+(.012 if viejo else -.008 if joven else 0),.015,-.02,.05),
      zapatos=r.choice(['#221f28','#2f2622','#4a3526','#3a3f4a'] if not joven else ['#d8d4cc','#2a2c38','#7a3036','#3a5470']),otro=r.choice(['#7a2a34','#2f6a6a','#8a7a3a','#3a3f5a','#5a4636','#6a6a70','#96563a','#4a5a3a'])); p['sexo']=s
HAY=['corto','largo','cresta','mono']             # solo para no cambiarle la suerte a nadie: el peinado lo decide viste()
PIEL=['#e2b08f','#d3a58c','#c08a68','#9a6748','#edc3a6']; ROPA=['#5b5068','#3f5d4a','#33506f','#7a3a3a','#8a7a52','#2f3138','#6d5a6f','#4a5f6a','#94513a','#a39a88']
CASAS=['p1','p5','p7','p9','callejon_a','callejon_b','callejon_c']; FUERA=['lagartijo','lagartijo_n','bocanegra','bocanegra_n','zoco']
AT='fuerza destreza resistencia carisma manipulacion apariencia percepcion inteligencia astucia'.split()
P=[]
def compuesto(s):
    while True:
        n=R.choice(['Ana','Rosa','Eva','Luz','Mari'] if s=='f' else ['Juan','José','Luis','Miguel','Pedro'])+' '+R.choice(['Belén','Isabel','Carmen','Ángeles','Luisa','Mar','Pura'] if s=='f' else ['Antonio','Ramón','Carlos','Ángel','Jesús','Tomás','Alberto'])
        if all(p['nombre']!=n for p in P): return n
def persona(tipo,rutina,puerta,viejo=False,**k):
    s=R.choice('fm') if 'sexo' not in k else k['sexo']; n=NOM[s].pop(R.randrange(len(NOM[s]))) if NOM[s] else compuesto(s); pelos=[p for p in PELO[s] if p in HAY] or HAY
    P.append(dict(id='paseante_%02d'%(len(P)+1),nombre=n,provisional=True,criatura='humano',dialogo='vecino/'+tipo,voluntad=R.randint(3,6),puerta=puerta,atributos={a:R.randint(1,3) for a in AT},
      aspecto=dict(pelo=R.choice(pelos),color_pelo=R.choice(['#9a9488','#c9c4b8','#7d756c'] if viejo else ['#2b1a1e','#4a3026','#6b4a30','#8f6a3c','#1d1a22','#6a2430']),piel=R.choice(PIEL),abrigo=R.choice(ROPA),camisa=R.choice(['#d9c9c0','#8a1c2a','#c6ae87','#5b86a8','#3a3344']),pantalon=R.choice(['#2c3040','#3f3a36','#4a4f5e','#5a4a3c'])),rutina=rutina)); viste(P[-1],s,viejo)
r24=lambda x:round(x%24,2)%24
h=r24
def esta(a,b,x,y,ronda,hace): return dict(desde=h(a),hasta=h(b),lugar='manzana',casilla=[x,y],ronda=ronda,hace=hace)
T=1.1                                           # horas que se reservan para cruzar el barrio andando
def paso(a,de,hacia,hace): return dict(desde=h(a),hasta=h(a+T),lugar='manzana',casilla=[0,0],entra=de,sale=hacia,de_paso=True,hace=hace)
def casa(a,b): return dict(desde=h(a),hasta=h(b),lugar='~casa',casilla=[0,0],hace='en casa')
def fuera(a,b,q='fuera'): return dict(desde=h(a),hasta=h(b),lugar='~'+q,casilla=[0,0],hace=q)
# jubilados: banco, plaza, terraza
# en el patio solo están los vecinos: entran y salen por la puerta de atrás de su portal
PATIO=['patio_5','patio_7','patio_9']
def en(b,x,y): return dict(b,entra=PUERTA,sale=PUERTA) if 52<=y<78 and 51<=x<129 else b
for (x,y,r),(x2,y2,r2) in (((70,76,2),(6,102,2)),((84,56,1),(144,50,1)),((76,76,1),(14,102,2)),((171,11,2),(84,76,1)),((57,76,1),(176,12,2)),((6,112,2),(70,56,2)),((70,56,2),(172,11,2)),((92,33,2),(61,101,2)),((6,101,2),(110,97,2))):
    PUERTA=R.choice(PATIO); c=PUERTA.replace('patio_','p')
    a=9+R.random()*2; persona('mayor',[en(esta(a,13.3,x,y,r,'tomar el sol'),x,y),casa(13.3,17),en(esta(17,19+R.random(),x2,y2,r2,'echar la tarde'),x2,y2),casa(20,a)],c,True)
# quien trabaja fuera: sale por la mañana y vuelve por la tarde
for i in range(26):
    a=6.5+R.random()*2.9; b=14.2+R.random()*6; c=R.choice(CASAS); f=R.choice(FUERA)
    persona('trabajo',[casa(b+T,a),paso(a,c,f,'ir al trabajo'),fuera(a+T,b,'trabajo'),paso(b,f,c,'volver a casa')],c)
# recados y paseos a media mañana y por la tarde
for i in range(17):
    a=9.3+R.random()*3.4; b=16.8+R.random()*4; c=R.choice(CASAS); f,g=R.sample(FUERA,2)
    persona('recados',[casa(b+1.4+T,a),paso(a,c,f,'hacer los mandados'),fuera(a+T,a+1.8,'compras'),paso(a+1.8,f,c,'volver con las bolsas'),casa(a+1.8+T,b),paso(b,c,g,'dar una vuelta'),fuera(b+T,b+1.4,'paseo'),paso(b+1.4,g,c,'volver')],c)
# estudiantes, todos mayores de edad: plaza, pista del patio y noche
for x,y in((80,62),(77,68),(8,106),(10,104),(80,68)):
    PUERTA=R.choice(PATIO); a=16.5+R.random(); c=PUERTA.replace('patio_','p'); persona('joven',[casa(1.4,a),en(esta(a,20.5,x,y,4,'estar con los colegas'),x,y),casa(20.5,22),esta(22,.6,9,109,3,'hacer botellón'),paso(.6,'zoco',c,'volver a casa')],c)
# gente de otras calles que atraviesa el barrio tres veces al día
for i in range(36):
    a=6.8+R.random()*3; b=12+R.random()*3.5; c=17+R.random()*5; f,g=R.sample(FUERA,2)
    persona(R.choice(['trabajo','recados','recados']),[fuera(c+T,a),paso(a,f,g,'cruzar el barrio'),fuera(a+T,b),paso(b,g,f,'cruzar el barrio'),fuera(b+T,c),paso(c,f,R.choice([x for x in FUERA if x!=f]),'cruzar el barrio')],f)
# la terraza del bar y el camarero
persona('camarero',[casa(.3,8.5),esta(8.5,16,143,44,2,'atender la terraza'),casa(16,19.5),esta(19.5,.3,143,44,2,'atender la terraza')],'bar',sexo='m')
# madrugada
persona('noche',[casa(6.6,2.4),paso(2.4,'callejon_b','bocanegra_n','entrar de turno'),fuera(3.2,5.8,'trabajo'),paso(5.8,'bocanegra_n','callejon_b','volver de turno')],'callejon_b')
persona('nadie',[fuera(4.1,3.3,'quién sabe'),dict(desde=3.3,hasta=4.1,lugar='manzana',casilla=[0,0],entra='callejon_b',sale='lagartijo_n',de_paso=True,hace='cruzar el callejón sin prisa')],'callejon_b',sexo='m'); P[-1].update(nombre='Alguien'); P[-1]['aspecto'].update(abrigo='#1a1822',camisa='#14121a',pantalon='#14121a',piel='#c9bdb8')
for p in P:                                     # el día completo, sin huecos ni solapes
    r=sorted(p['rutina'],key=lambda b:b['desde'])
    for i,b in enumerate(r): b['hasta']=r[(i+1)%len(r)]['desde']
    p['rutina']=r
VIEJOS=P; P=[]
# ------------------------------------------------ el barrio: por dónde se anda y adónde se va
AQ=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,AQ); import ciudad
Z=sys.argv[1] if len(sys.argv)>1 else ''
if not Z:
    for z in ciudad.JUGABLES: subprocess.run([sys.executable,__file__,z],check=True)
    sys.exit()
MAPA=ciudad.MAPA(Z); CASERO=Z=='poniente'         # en el de casa viven, además, los de siempre
RUTA=AQ+('/../maps/poniente/manzana.json' if CASERO else '/../maps/zonas/%s.json'%MAPA); M=json.load(open(RUTA)); S=json.load(open(AQ+'/datos/sitios_%s.json'%Z))
if not CASERO: VIEJOS=[]
OX,OY=M['origen']; CE=M['celdas']; W,H=len(CE[0]),len(CE); LEY=M['leyenda']
PESO=dict(q=5,p=4,g=2.5,w=0); coste=[[0 if l=='#' or LEY.get(l,{}).get('solido') else PESO.get(l,1) for l in f] for f in CE]
for q in M['objetos']:
    w,h=q.get('solido',(0,0))
    for a in range(w):
        for c in range(h):                      # igual que MapaDatos: el objeto crece hacia arriba desde su casilla
            y,x=q['y']-c-OY,q['x']+a-OX
            if 0<=y<H and 0<=x<W: coste[y][x]=0
for q in M['objetos']:
    for a,c in q.get('cierra',[]): coste[q['y']+c-OY][q['x']+a-OX]=0
pisa=lambda x,y: 0<=x-OX<W and 0<=y-OY<H and coste[y-OY][x-OX]>0
LIB_='/tmp/barrio/camino.so'; os.makedirs('/tmp/barrio',exist_ok=True)
if not os.path.exists(LIB_) or os.path.getmtime(LIB_)<os.path.getmtime(AQ+'/camino.c'): subprocess.run(['cc','-O2','-shared','-fPIC','-o',LIB_,AQ+'/camino.c'],check=True)
CC=ctypes.CDLL(LIB_); CCO=(ctypes.c_float*(W*H))(*[v for f in coste for v in f]); CSA=(ctypes.c_int*(W*H))()
def camino(ab):
    """A* con aceras baratas y calzada cara. Devuelve [largo en casillas, [puntos de paso]]."""
    a,b=ab
    if a==b: return [0,[*a,*a]]
    n=CC.camino(CCO,W,H,(a[1]-OY)*W+a[0]-OX,(b[1]-OY)*W+b[0]-OX,CSA)
    if not n: return None
    l=[(c%W+OX,c//W+OY) for c in CSA[:n]]
    l.reverse(); largo=sum(1.42 if p[0]!=r[0] and p[1]!=r[1] else 1 for p,r in zip(l,l[1:]))
    def dp(i,j):
        (x,y),(u,v)=l[i],l[j]; L=max(1e-6,((u-x)**2+(v-y)**2)**.5); d,k=max(((abs((p[0]-x)*(v-y)-(p[1]-y)*(u-x))/L,i+1+n) for n,p in enumerate(l[i+1:j])),default=(0,0))
        if d>2: return dp(i,k)[:-1]+dp(k,j)
        return [i,(i+j)//2,j] if j-i>34 and j-i<=68 else ([i]+list(range(i+30,j-8,30))+[j] if j-i>68 else [i,j])
    return [round(largo),[c for k in dp(0,len(l)-1) for c in l[k]]]
def cerca(x,y):
    for d in range(6):
        for a in range(-d,d+1):
            for c in range(-d,d+1):
                if max(abs(a),abs(c))==d and pisa(x+a,y+c): return x+a,y+c
# de dónde a dónde: se piden todos los caminos, se calculan de una vez y luego se escriben las fichas
dist=lambda a,b: max(abs(a[0]-b[0]),abs(a[1]-b[1]))+.42*min(abs(a[0]-b[0]),abs(a[1]-b[1]))
def alcanzable():
    q=[tuple(M['entradas']['portal'][:2])]; v=set(q)
    while q:
        a,c=q.pop()
        for d in((a+1,c),(a-1,c),(a,c+1),(a,c-1)):
            if d not in v and pisa(*d): v.add(d); q.append(d)
    return v
if __name__=='__main__':
    VA=alcanzable(); ok=lambda c: c and c in VA
    CASAS=[c for c in(cerca(*p) for p in S['portales']) if ok(c)]; TIENDAS=[(n[0],cerca(*n[1:])) for n in S['negocios']]; TIENDAS=[t for t in TIENDAS if ok(t[1])]
    DE=ciudad.Zona(Z)
    def suyo(x,y):
        return ciudad.dueno(*DE.juego_a_mundo(x+.5,y+.5))[0]==Z
    # quien se va del barrio anda hasta un portal o una parada de los de al lado: así nadie desaparece en mitad de la calle, se mire desde donde se mire
    fin=[(q['x'],q['y']+1) for q in M['objetos'] if q['t'] in('aplique','parada_bus')]
    for o in ciudad.JUGABLES:
        v=AQ+'/datos/sitios_%s.json'%o
        if o!=Z and os.path.exists(v): O=ciudad.Zona(o); fin+=[tuple(map(int,DE.mundo_a_juego(*O.juego_a_mundo(x+.5,y+.5)))) for x,y in json.load(open(v))['portales']]
    BORDE=sorted({c for c in (cerca(x,y) for x,y in fin if min(x-OX,y-OY,OX+W-x,OY+H-y)>12 and not suyo(x,y)) if ok(c)})
    junto=lambda t: [c for c in(cerca(q['x'],q['y']+1) for q in M['objetos'] if q['t']==t and not(CASERO and -10<q['x']<180 and 0<q['y']<120) and suyo(q['x'],q['y'])) if ok(c)]
    BANCOS,MESAS,PARADAS,FUENTES=junto('banco'),junto('mesa_bar'),junto('parada_bus'),junto('fuente_patio')
    acera=[c for c in sorted(VA) if CE[c[1]-OY][c[0]-OX] in 'aijlb' and suyo(*c)][::977] or CASAS
    BANCOS=BANCOS if len(BANCOS)>5 else BANCOS+acera[:40]; MESAS=MESAS or BANCOS; PARADAS=PARADAS or BORDE[::9]; FUENTES=FUENTES or BANCOS[:5]; ABIERTOS=len(TIENDAS); TIENDAS=TIENDAS or [('tienda',c) for c in BORDE]      # donde no hay de algo, se va al barrio de al lado o se está en la calle
    print('casas',len(CASAS),'negocios',len(TIENDAS),'bordes',len(BORDE),'bancos',len(BANCOS),'mesas',len(MESAS),'paradas',len(PARADAS),'fuentes',len(FUENTES))
    print(Z,end=' ')
    R=random.Random(2027 if CASERO else zlib.crc32(Z.encode())); pedidos={}
    memo={}
    def cerca_de(a,l,lo=18,hi=130):
        # los vecinos de un mismo portal comparten tiendas, bancos y paradas: hasta tres de cada clase
        v=memo.setdefault((a,len(l),str(l[:2]),int(hi/40)),[])
        if len(v)<3: v.append(_cerca_de(a,l,lo,hi)); return v[-1]
        return R.choice(v)
    def _cerca_de(a,l,lo,hi):
        en=lambda x: x if isinstance(x[0],int) else x[1]
        c=[x for x in l if lo<=dist(a,en(x))<=hi] or sorted(l,key=lambda x:dist(a,en(x)))[:4]; mejor=None
        for _ in range(5):                          # al otro lado de una vía de tren, lo de enfrente queda lejísimos: se busca otra cosa
            x=R.choice(c); k=camino((a,en(x))); k=k[0] if k else 9e9
            if not mejor or k<mejor[0]: mejor=(k,x)
            if k<1.7*dist(a,en(x))+50: break
        return mejor[1]
    N=lambda n: n if CASERO else round(n*min(1,max(.15,len(CASAS)/150)))      # los barrios pequeños, con menos gente
    def pide(a,b): pedidos.setdefault((a,b),None); return (a,b)
    # los de siempre: sus «fuera» pasan a ser sitios de verdad del barrio
    TODOS=[t[1] for t in TIENDAS]+CASAS+BORDE
    for p in VIEJOS:
        mapa={}
        for b in p['rutina']:
            if not b.get('de_paso'): continue
            for k in('entra','sale'):
                n=b[k]
                if n not in mapa: e=tuple(M['entradas'][p['puerta'] if n in FUERA else n][:2]); mapa[n]=cerca_de(e,TODOS,25,70) if n in FUERA else e
            b['via']=pide(mapa[b.pop('entra')],mapa[b.pop('sale')])
    # y los nuevos: cada uno con su casa, su trabajo o sus costumbres
    NA=dict(f='Adela Alba Aurora Ángela Antonia Beatriz Candela Carlota Catalina Celia Clara Cristina Dolores Elena Elvira Emilia Esperanza Estrella Eugenia Gloria Inés Irene Jimena Josefa Julia Laura Leonor Lidia Lourdes Lucía Macarena Magdalena Marina Marta Mercedes Miriam Mónica Noa Nuria Paloma Patricia Raquel Remedios Rosario Sara Silvia Sofía Soledad Sonia Teresa Triana Trinidad Valle Verónica Victoria'.split(),
            m='Abel Adrián Agustín Alberto Alejandro Alfonso Álvaro Andrés Ángel Antonio Arturo Benito Bruno César Cristóbal Damián Daniel David Diego Domingo Eduardo Emilio Enrique Esteban Eugenio Felipe Félix Fernando Gabriel Gonzalo Guillermo Gustavo Héctor Hugo Ignacio Isidro Iván Jacinto Jaime Javier Jesús Joaquín Jorge Julián Julio Lorenzo Lucas Manuel Marcos Mario Martín Matías Mauricio Nicolás Óscar Pablo Ramón Raúl Ricardo Roberto Rodrigo Rubén Salvador Samuel Santiago Sebastián Sergio Simón Tomás Valentín Vicente Víctor'.split())
    usados={p['nombre'] for p in VIEJOS}
    def nombre(s):
        while True:
            n=R.choice(NA[s]); n=n if R.random()<.35 else n+' '+R.choice(['Mari','del Mar','Isabel','Belén','Luisa','del Carmen','Pura','Rocío','Eva','Ángeles','Paz','Nieves','Reyes','Inés','Asunción','Pilar','Lola'] if s=='f' else ['Antonio','José','Luis','Miguel','Jesús','Javier','Manuel','Ángel','Carlos','Andrés','David','Pablo','Rafael','Alberto','Jorge'])
            if n not in usados and len(set(n.split()))==len(n.split()): usados.add(n); return n
    LAB=[1,2,3,4,5]; FIN=[0,6]
    def nuevo(tipo,casa,planes,viejo=False):
        """planes: [(días, [(hora, destino, qué hace al ir, qué hace allí, minutos o None, ronda o None si es puertas adentro)])]. El último viaje del día es a casa."""
        s=R.choice('fm'); pelos=[p for p in PELO[s] if p in HAY] or HAY; joven=tipo=='joven'
        P.append(dict(id=(('barrio' if CASERO else Z)+'_%04d')%(len(P)+1),nombre=nombre(s),provisional=True,criatura='humano',dialogo='vecino/'+tipo,voluntad=R.randint(3,6),atributos={a:R.randint(1,3) for a in AT},
          aspecto=dict(pelo=R.choice(pelos),color_pelo=R.choice(['#9a9488','#c9c4b8','#7d756c'] if viejo else ['#2b1a1e','#4a3026','#6b4a30','#8f6a3c','#1d1a22']+(['#6a2430','#3a5f8a'] if joven else [])),piel=R.choice(PIEL),abrigo=R.choice(ROPA+(['#2f6a6a','#7a4a8a','#c2452d'] if joven else [])),camisa=R.choice(['#d8d2c4','#3a3344','#7d8f9a','#a34a3a','#4f6a4a','#c9a25a']),pantalon=R.choice(['#2b2d3a','#3a4258','#5a4a3c','#26242c','#6a6a72'])),casa=casa,planes=planes)); viste(P[-1],s,viejo)
        d=casa
        for _,l in planes:
            d=casa
            for e in l: pide(d,e[1]); d=e[1]
            if d!=casa: pide(d,casa)
    def dentro(t): return ({'comida':'en el bar','salud':'en la consulta','banco':'haciendo papeleo','belleza':'en la peluquería','deporte':'en el gimnasio'}.get(t,'comprando'))
    VECINAS=sorted(CASAS,key=lambda c:dist(c,(109,34) if CASERO else (OX+W//2,OY+H//2)))[:34]; casa=lambda: R.choice(VECINAS if R.random()<.45 else CASAS)      # más gente donde más se anda
    for i in range(min(N(230),ABIERTOS*3)):                            # comercios de verdad, dependientes inventados: turno partido
        t,c=TIENDAS[i%len(TIENDAS)]; h=cerca_de(c,CASAS,15,150); a=(8.2 if t in('comida','super') else 9)+R.random()*.9
        nuevo('trabajo',h,[(LAB+[6],[(a,c,'abrir el negocio','en su trabajo',13.6+R.random()*.6,None),(-1,h,'ir a comer a casa','en casa',16.4+R.random()*.5,None),(-1,c,'volver al trabajo','en su trabajo',20.2+R.random()*.8,None)]),([0],[(11+R.random()*2,cerca_de(h,BANCOS,10,110),'dar un paseo','tomar el sol',13.6+R.random(),2)])])
    for i in range(N(210)):                             # trabajan fuera del barrio
        h=casa(); b=cerca_de(h,BORDE+PARADAS,20,190); m=cerca_de(h,MESAS or BANCOS,10,120); t,c=cerca_de(h,TIENDAS,12,90)
        nuevo('trabajo',h,[(LAB,[(6.4+R.random()*2.6,b,'ir al trabajo','trabajando',15+R.random()*4,None)]+([(-1,c,'comprar antes de subir',dentro(t),.4,None)] if R.random()<.5 else [])),(FIN,[(12+R.random()*1.5,m,'ir a tomar algo','tomar el aperitivo',14.3+R.random(),1)])])
    for i in range(N(240)):                             # mandados por la mañana, paseo o café por la tarde
        h=casa(); t,c=cerca_de(h,TIENDAS,10,110); t2,c2=cerca_de(h,TIENDAS,10,130); z=cerca_de(h,BANCOS+MESAS,10,110)
        nuevo('recados',h,[(LAB+[6],[(8.8+R.random()*3.4,c,'hacer los mandados',dentro(t),.5,None),(-1,h,'volver con las bolsas','en casa',16.8+R.random()*2,None),(-1,c2,'salir a dar una vuelta',dentro(t2),.7,None)]),([0],[(11.5+R.random()*2,z,'dar un paseo','echar el rato',14+R.random()*.6,2)])])
    for i in range(N(150)):                             # jubilados: el pan, el banco y la tarde
        h=casa(); z=cerca_de(h,BANCOS,8,90); z2=cerca_de(h,BANCOS+MESAS,8,90); t,c=cerca_de(h,[x for x in TIENDAS if x[0] in('super','comida','tienda')],10,100)
        nuevo('mayor',h,[(LAB+FIN,[(8.3+R.random()*1.4,c,'ir a por el pan',dentro(t),.3,None),(-1,z,'buscar el sol','tomar el sol',13+R.random()*.5,2),(-1,h,'volver a comer','en casa',16.6+R.random(),None),(-1,z2,'salir un rato','echar la tarde',19+R.random(),2)])],True)
    for i in range(N(190)):                             # estudiantes, todos mayores de edad: clase, plaza y, el fin de semana, la noche
        h=casa(); b=cerca_de(h,BORDE,30,230); z=cerca_de(h,FUENTES*3+BANCOS,10,140); n=cerca_de(h,MESAS+FUENTES,15,170)
        nuevo('joven',h,[([1,2,3,4],[(7.5+R.random()*.6,b,'ir a clase','en clase',14.4+R.random()*.5,None),(-1,h,'volver de clase','en casa',17.2+R.random(),None),(-1,z,'bajar a la plaza','estar con los colegas',20.3+R.random()*1.2,3)]),
          ([5,6],[(12+R.random()*2,z,'bajar a la plaza','estar con los colegas',14.5,3),(-1,h,'subir a comer','en casa',19+R.random()*1.5,None),(-1,n,'salir de noche','salir de noche',22+R.random()*.6,3)]),([0],[(17+R.random(),z,'bajar a la plaza','estar con los colegas',20.6+R.random(),3)])])
    for i in range(N(150)):                             # cenas y copas
        h=casa(); m=cerca_de(h,MESAS,10,150)
        nuevo('recados',h,[(R.choice([[3,4,5],[4,5,6],[5,6],[2,5,6]]),[(19.2+R.random()*1.2,m,'ir de tapas','tapear',22.2+R.random()*.5,1)])])
    for i in range(N(230)):                             # gente de otros barrios que cruza este
        a=R.choice(BORDE); b=cerca_de(a,BORDE,120,420); t,c=cerca_de(a,TIENDAS,30,200)
        nuevo(R.choice(['trabajo','recados']),a,[(LAB+[6],[(6.8+R.random()*4,b,'cruzar el barrio','fuera',14+R.random()*3,None),(-1,c,'hacer una compra',dentro(t),.4,None)]),([0],[(11+R.random()*3,c,'cruzar el barrio',dentro(t),1,None)])])
    for i in range(N(30)):                             # de madrugada
        h=casa(); b=cerca_de(h,BORDE,20,200); nuevo('noche',h,[(LAB+FIN,[(.8+R.random()*3,b,'entrar de turno','trabajando',8.5+R.random()*1.5,None)])])
    k=list(pedidos)
    CA='/tmp/barrio/caminos_%s.json'%Z; hechos={}               # los ya calculados sobre este mismo plano se aprovechan
    if os.path.exists(CA) and os.path.getmtime(CA)>os.path.getmtime(RUTA): hechos={tuple(map(tuple,a)):v for a,v in json.load(open(CA)) if v}
    f=[q for q in k if q not in hechos]
    with Pool(4) as po: hechos.update(zip(f,po.map(camino,f,chunksize=8)))
    json.dump(list(hechos.items()),open(CA,'w')); pedidos={q:hechos[q] for q in k}
    assert all(pedidos.values()),[q for q in k if not pedidos[q]][:5]
    dur=lambda v: pedidos[v][0]*.27/60+.06
    def via(b):
        v=b['via']; b['via']=pedidos[v][1]; return dur(v)
    LIB='~casa'
    for p in VIEJOS:
        for i,b in enumerate(p['rutina']):
            if 'via' not in b: continue
            t=via(b); n=p['rutina'][(i+1)%len(p['rutina'])]
            if t>(b['hasta']-b['desde'])%24:        # el camino es más largo de lo previsto: llega más tarde
                assert n['lugar'][0]=='~' and (n['hasta']-b['desde'])%24>t+.1,(p['id'],t,b,n); b['hasta']=n['desde']=r24(b['desde']+t)
    for p in P:
        h=p.pop('casa'); rut=[]; p.update({} if CASERO else {'_c':h})
        for dias,l in p.pop('planes'):
            bl=[]; d=h; t=None
            for n,(a,c,va,hace,hasta,ronda) in enumerate(l):
                a=t if a<0 else a; lle=a+dur((d,c)); bl.append(dict(desde=a,lugar=MAPA,casilla=list(c),de_paso=True,queda=ronda is not None,hace=va,via=pedidos[(d,c)][1]))
                t=lle+hasta if hasta<3 else max(hasta,lle+.3); d=c
                bl.append(dict(desde=lle,lugar=MAPA,casilla=list(c),ronda=ronda,entra='aqui',hace=hace) if ronda is not None else dict(desde=lle,lugar=LIB if c==h else '~fuera',casilla=[0,0],hace=hace))
            if d!=h: bl.append(dict(desde=t,lugar=MAPA,casilla=list(h),de_paso=True,hace='volver a casa',via=pedidos[(d,h)][1])); t+=dur((d,h)); bl.append(dict(desde=t,lugar=LIB,casilla=[0,0],hace='en casa'))
            if t-l[0][0]>=23.5 or any(len(b.get('via',[]))>2 and sum(max(abs(u[0]-v[0]),abs(u[1]-v[1])) for u,v in zip(zip(b['via'][::2],b['via'][1::2]),zip(b['via'][2::2],b['via'][3::2])))>750 for b in bl): p['lejos']=True; break      # no le da el día para andar tanto: se queda sin mudarse aquí
            for i,b in enumerate(bl): b['hasta']=r24(bl[(i+1)%len(bl)]['desde'])
            for b in bl: b['desde']=r24(b['desde']); b.update({} if len(dias)==7 else {'dias':sorted(dias)})
            rut+=[b for b in bl if b['desde']!=b['hasta']]
        if p.get('lejos'): continue
        falta=sorted(set(range(7))-{d for b in rut for d in b.get('dias',range(7))})
        if falta: rut.append(dict(desde=0,hasta=24,lugar=LIB,casilla=[0,0],hace='en casa',dias=falta))
        p['rutina']=rut
    n_=len(P); P=[p for p in P if 'lejos' not in p]; print('sobran',n_-len(P))
    if not CASERO: P.sort(key=lambda p:p.pop('_c'))      # juntos los de cada portal: el juego los va dando de alta portal a portal
    fila=lambda p: json.dumps(p,ensure_ascii=False,separators=(',',':'))
    os.makedirs(AQ+'/../content/personas/zonas',exist_ok=True)
    for f,l in (('manzana',VIEJOS),('barrio',P)) if CASERO else (('zonas/'+MAPA,P),):      # una ficha por línea: el juego las guarda así y las lee al mirarlas
        with open(AQ+'/../content/personas/%s.json'%f,'w') as a: a.write('[\n'+',\n'.join(map(fila,l))+'\n]\n')
    print(len(VIEJOS),'+',len(P),'personas,',len(k),'caminos, el más largo de',max(v[0] for v in pedidos.values()),'casillas')
