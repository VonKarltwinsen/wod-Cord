"""Escribe el mapa de cada zona de la calle ENTERO, según los datos reales de tools/datos/zonas/ (calles, edificios y negocios; ver
datos-cordoba/mapas/LEEME.md y tools/ciudad.py). En Poniente va además la mancomunidad hecha a mano (tools/manzana.py).
  python3 tools/barrio.py            todas las zonas que ya se pueden pisar (ciudad.JUGABLES)
  python3 tools/barrio.py sur        solo esa (y lo que necesite de sus vecinas)

  Cada mapa trae alrededor un margen con lo que de verdad hay en las zonas vecinas: se ve, pero al pisarlo se pasa a su mapa. Por eso se hace
  en dos vueltas: en la primera («A») cada zona coloca lo suyo; en la segunda («B») se añaden al margen los objetos de las vecinas.
  En Poniente la casilla 0,0 sigue siendo la esquina de la manzana de siempre. «origen» es la esquina del mapa.
  También deja tools/datos/negocios.json, con los rótulos que dibuja arte_fachadas.py: si cambia, hay que pasar tools/arte.py."""
import re,json,os,sys,random,collections,pickle,types
import ciudad as CI
from ciudad import tr,inv
AQ=os.path.dirname(os.path.abspath(__file__)); TMP='/tmp/barrio'; os.makedirs(TMP,exist_ok=True)
Z,FASE=(sys.argv[1:]+['',''])[:2]
if FASE not in('A','B'):                                                    # director: reparte el trabajo entre los procesadores
    from concurrent.futures import ThreadPoolExecutor
    import subprocess
    quiero=[Z] if Z else CI.JUGABLES; hacen=sorted({o for z in quiero for o in CI.vecinas(z)},key=CI.ORDEN.index); es={}; pk=TMP+'/estilos.pkl'
    if not os.path.exists(pk) or os.path.getmtime(pk)<os.path.getmtime(CI.__file__):
        for z in CI.ORDEN: es.update(CI.estilos(z,CI.Lamina(z),es))
        pickle.dump(es,open(pk,'wb'))
    def paso(a):
        r=subprocess.run([sys.executable,os.path.abspath(__file__),*a],capture_output=True,text=True); print(r.stdout,end=''); assert r.returncode==0,r.stderr[-3000:]
    with ThreadPoolExecutor(4) as po: list(po.map(paso,[(z,'A') for z in hacen])); list(po.map(paso,[(z,'B') for z in quiero]))
    neg={}
    for z in CI.JUGABLES: neg.update(json.load(open(f'{TMP}/neg_{z}.json')))
    json.dump(neg,open(AQ+'/datos/negocios.json','w'),ensure_ascii=False,indent=0); t=CI.tabla()
    for f in t['zonas']:
        if f['mapa']: f.update(json.load(open(f"{TMP}/ext_{f['zona']}.json")))
    hay={(f['mapa'],q[0]) for f in t['zonas'] for q in f.get('salidas',[])}
    for f in t['zonas']:
        if f['mapa']: f['salidas']=[q for q in f['salidas'] if (q[0],f['mapa']) in hay]      # las que no tienen vuelta (una esquina) no se ofrecen
    json.dump(t,open(AQ+'/../content/reglas/ciudad.json','w'),ensure_ascii=False,separators=(',',':')); print(len(neg),'rótulos'); sys.exit()
PON=Z=='poniente'
import manzana as MZ
if not PON: MZ=types.SimpleNamespace(W=0,H=0,G=[],ed=[],ob=[],lu=[],ent={},zon=[],ley=dict(MZ.ley),m=dict(MZ.m),NOCHE=MZ.NOCHE,UT=MZ.UT,LARGO=MZ.LARGO)
LA=CI.Lamina(Z); ZO=LA.z; D=ZO.d; AX,AY=ZO.AX,ZO.AY; R=random.Random(1984+ZO.k); MW,MH=MZ.W,MZ.H
OX,OY,EX,EY=LA.ox,LA.oy,LA.ex,LA.ey; W,H=EX-OX,EY-OY; G=LA.G; B=LA.B
def dentro(x,y): return 0<=x<MW and 0<=y<MH                                 # en la manzana hecha a mano, en coordenadas del juego
def g(x,y): return G[y-OY][x-OX] if OX<=x<EX and OY<=y<EY else '#'
def pon(x,y,c):
    if OX<=x<EX and OY<=y<EY: G[y-OY][x-OX]=c
def b(x,y): return B[y-OY][x-OX] if OX<=x<EX and OY<=y<EY else -1
def de(x,y): return LA.D[y-OY][x-OX] if OX<=x<EX and OY<=y<EY else None      # de qué zona es
def propio(x,y): return de(x,y)==Z
def traer(z2,x,y):
    """De las casillas de datos de otra zona a las del juego de esta."""
    return (tr(x,AX),tr(y,AY)) if z2==Z else ZO.mundo_a_juego(*CI.zona(z2).a_mundo(x,y))
def manchas(l):
    """Grupos de casillas seguidas de la misma letra."""
    visto=set()
    for y in range(OY,EY):
        for x in range(OX,EX):
            if g(x,y)!=l or (x,y) in visto: continue
            q=[(x,y)]; visto.add((x,y)); m=[]
            while q:
                a=q.pop(); m.append(a)
                for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                    c=(a[0]+dx,a[1]+dy)
                    if c not in visto and g(*c)==l: visto.add(c); q.append(c)
            yield m
for y in range(OY,EY):                                                      # casilla de edificio sin dueño: acera
    for x in range(OX,EX):
        if g(x,y)=='X' and b(x,y)<0: pon(x,y,'a')
        elif g(x,y)=='v': pon(x,y,'l')
for m in list(manchas('z')):                                                # cada paso de cebra, con las rayas en su sentido
    w=max(x for x,_ in m)-min(x for x,_ in m); h=max(y for _,y in m)-min(y for _,y in m)
    for x,y in m: pon(x,y,'z' if h>w else 'y')
for m in list(manchas('o')):                                                # sin dato: patio si es chico, tierra o zona común si es grande
    l='b' if len(m)<2600 else 'd'
    if len(m)<4: l='a'
    for x,y in m: pon(x,y,l)
for m in list(manchas('l')):                                                # plazas: retícula de losas de dos colores
    if len(m)<500: continue
    s=set(m)
    for x,y in m:
        if all((x+a,y+c) in s for a,c in((3,0),(-3,0),(0,3),(0,-3))) and (x%12<9 and y%12<9) : pon(x,y,'j')
# --- edificios: estilo de cada uno
E={CI.zona(z).k*10000+e['id']:dict(e) for z in LA.vec for e in CI.zona(z).d['edificios']}; celdas=collections.defaultdict(list)
for y in range(OY,EY):
    for x in range(OX,EX):
        if b(x,y)>=0: celdas[b(x,y)].append((x,y))
TORO=next((i for i,e in E.items() if e['uso']=='stadium' and i in celdas),None)
BAJOS=dict(albero=['ojo','rejilla','piedra','rejas'],naranja=['rejabaja0','rejabaja0','cerrado1'],oscuro=['rejabaja1','rejabaja1','cerrado0'],ladrillo=['rejabaja1','rejilla','rejabaja1'],beis=['rejas','rejilla','ojo'],crema=['rejas','ojo','rejas'],cal=['casa0','casa1','casa2'],coso=['coso0','coso0','coso1'],blanco=['rejas','rejilla','garaje'],reciente=['rejas','cerrado2','rejilla'],nave=['nave0','nave1','nave0'],palmera=['rejas','rejabaja0','rejas'])
TECHOS=dict(albero='teja',naranja='teja',oscuro='teja',ladrillo='rasilla',beis='rasilla',crema='rasilla',cal='teja',coso='rasilla',blanco='rasilla',reciente='rasilla',nave='cubierta',palmera='rasilla')
estilo={i:v for i,v in pickle.load(open(TMP+'/estilos.pkl','rb')).items() if i in celdas}
ley=dict(MZ.ley); letra={}; sig=[0x100]
def letra_de(s,p,t):
    """Una letra por cada combinación de estilo, plantas y cubierta."""
    if (s,p,t) not in letra:
        l=letra[(s,p,t)]=chr(sig[0]); sig[0]+=1
        ley[l]=dict(suelo=t,solido=True,bloque=dict(estilo=s,plantas=p-1,bajos=BAJOS[s],liso=True))
        if t in('teja',): ley[l]['orla']='alero'
    return letra[(s,p,t)]
TX,TY,TR=0,0,0
if TORO is not None:
    TX,TY=[(min(q[k] for q in celdas[TORO])+max(q[k] for q in celdas[TORO]))/2 for k in(0,1)]; TR=max(((x-TX)**2+(y-TY)**2)**.5 for x,y in celdas[TORO])
arena=lambda x,y: ((x-TX)**2+(y-TY)**2)**.5<TR*.62
for i,c in celdas.items():
    s,p=estilo[i]
    for x,y in c:
        if s=='zoco': l='e' if y%6 and x%9 not in(0,1) and all(b(x+a,y+d)==i for a,d in((4,0),(-4,0),(0,4),(0,-9))) else 'c'
        elif s=='mayores': l='m'
        elif s=='coso':                                                     # la grada baja hacia el ruedo
            q=min(.999,max(0,(((x-TX)**2+(y-TY)**2)**.5/TR-.5)/.5)); l=letra_de(s,1+min(p,int(q*(p+.6))),('hormigon','rasilla')[int(q*14)%2])
        else: l=letra_de(s,p,TECHOS[s])
        pon(x,y,l)
for y in range(MH):                                                        # la manzana de siempre, encima
    for x in range(MW): pon(x,y,MZ.G[y][x])
bloque=lambda x,y: 'bloque' in ley.get(g(x,y),{})
calzada=lambda x,y: g(x,y) in 'qpzy'
# --- fachadas: tramos rectos de cada edificio, con sus portales y negocios
LADO={'sur':((0,1),(1,0)),'norte':((0,-1),(-1,0)),'este':((1,0),(0,-1)),'oeste':((-1,0),(0,1))}        # hacia dónde mira y hacia dónde crece «modulos»
tramos=[]
def mismo(x,y,i): return not dentro(x,y) and b(x,y)==i
for cara,((fx,fy),(px,py)) in LADO.items():
    hecho=set()
    for y in range(OY,EY):
        for x in range(OX,EX):
            i=b(x,y)
            if i<0 or dentro(x,y) or (x,y) in hecho or bloque(x+fx,y+fy) or g(x+fx,y+fy)=='#' or estilo[i][0] in('zoco','mayores'): continue
            a,c=x,y; libre=lambda u,v: mismo(u,v,i) and not bloque(u+fx,v+fy) and g(u+fx,v+fy)!='#'
            while libre(a-px,c-py): a-=px; c-=py
            x0,y0=a,c; n=0
            while libre(a,c): hecho.add((a,c)); n+=1; a+=px; c+=py
            if n>=3:
                q=(n%3)//2; fx0,fy0=x0+px*q,y0+py*q; fo=sum(1 for k in range(0,n,2) for d in(3,7,11) if calzada(x0+px*k+fx*d,y0+py*k+fy*d))
                tramos.append(dict(i=i,cara=cara,x=fx0,y=fy0,n=n//3,px=px,py=py,calle=fo>n*.35 or any(g(x0+fx*3+px*k,y0+fy*3+py*k) in 'lj' for k in range(0,n,3)),bajos=[None]*(n//3)))
NEG={}; puestos=[]; sin=[]; PERSONAS=('Carmen García','Natalia Castell')          # nombres que parecen de un particular: fuera
def clase(t):
    t=(t or '').lower()
    for k,v in (('farmacia','salud'),('restaurante','comida'),('bar','comida'),('cafeter','comida'),('pastel','comida'),('alimentaci','super'),('ropa','moda'),('zapat','moda'),('calzado','moda'),('tejido','moda'),('peluquer','belleza'),('est\u00e9tica','belleza'),('bienestar','belleza'),
        ('dental','salud'),('fisio','salud'),('cl\u00ednica','salud'),('salud','salud'),('\u00f3ptica','salud'),('veterin','salud'),('psicolog','salud'),('banco','banco'),('seguro','banco'),('inmobil','banco'),('agencia','banco'),('oficina','banco'),('taller','taller'),('gasolin','taller'),('bici','taller'),('gimnasio','deporte'),('deporte','deporte')):
        if k in t: return v
    return 'tienda'
VALE=set(' !"#%&\'()*+,-./0123456789:;<=>?ABCDEFGHIJKLMNOPQRSTUVWXYZÁÉÍÑÓÚÜª«º»')
def rotulo(n):
    n=''.join(c for c in n.upper().replace('À','A').replace('È','E').replace('Ç','C').replace('’',"'") if c in VALE).strip()
    for corte in(' - ',' | ',' CÓRDOBA',' CORDOBA',', '): n=n.split(corte)[0] if len(n.split(corte)[0])>3 else n
    while len(n)>24: n=n.rsplit(' ',1)[0] if ' ' in n else n[:24]
    n=n.strip(' -,&')
    for q in(' DEL',' DE',' Y'): n=n[:-len(q)] if n.endswith(q) else n
    return n
for z2,e,nn,n in [(z,e,nn,n) for z in LA.vec for e in CI.zona(z).d['edificios'] for nn,n in enumerate(e.get('negocios') or [])]:
    for _ in (0,):
        x,y=traer(z2,n['x']+.5,n['y']+.5); ide=CI.zona(z2).k*10000+e['id']
        if not(OX<=x<EX and OY<=y<EY) or de(int(x//1),int(y//1)) not in(z2,Z): continue
        if dentro(x,y) or not n['nombre'] or not rotulo(n['nombre']) or any(q in n['nombre'] for q in PERSONAS): sin.append(n['nombre']); continue
        mejor=None; t=rotulo(n['nombre']); k=3 if len(t)>15 else 2
        for T in tramos:
            if T['i']!=ide or (T['cara']!=n.get('lado',T['cara']) and abs(CI.zona(z2).d['giro']-D['giro'])<40) or T['n']<k: continue
            for m in range(T['n']-k+1):
                if any(T['bajos'][m+j] for j in range(k)): continue
                d=abs(T['x']+T['px']*(3*m+1.5*k)-x)+abs(T['y']+T['py']*(3*m+1.5*k)-y)
                if d<26 and (mejor is None or d<mejor[0]): mejor=(d,T,m)
        if not mejor: sin.append(n['nombre']); continue
        _,T,m=mejor; c='neg%d_%d'%(ide,nn); NEG[c]=dict(t=t,c='salud' if any(q in t for q in('GAFAS','OPTIC','ÓPTIC')) else clase(n['tipo']),n=k)
        h={'comida':[9,24],'deporte':[7,22.5],'banco':[9,18]}.get(NEG[c]['c'],[9.5,21])
        for j in range(k): T['bajos'][m+j]=[c,j,h]
        puestos.append((n,T,m,k,c))
ed=list(MZ.ed); portales=[]
COL=dict(albero=['bvvbvzvb','vbvvcvbv','vbbvvbbv'],coso=['v'],cal=['vcv','vvc','cv'])
for T in tramos:
    s,p=estilo[T['i']]; r_=random.Random(T['i']*977+T['n']*31+ord(T['cara'][0])); q=T['bajos']; casa_=s=='cal'
    if T['calle'] and not casa_ and s!='coso':
        for m in range(3+r_.randrange(3),T['n'],8+r_.randrange(3)):
            if q[m] is None: q[m]=[{'ladrillo':'portal','oscuro':'portal'}.get(s,'portal0'),0]; portales.append((T,m))
        if T['n']<8 and T['n']>2 and not any(a and a[0].startswith('portal') for a in q):
            m=next((m for m in range(T['n']) if q[m] is None),None)
            if m is not None: q[m]=['portal0',0]; portales.append((T,m))
    for m in range(T['n']):
        if q[m] is None:
            z=BAJOS[s]; q[m]=[r_.choice(['cerrado0','cerrado2','garaje']) if T['calle'] and s not in('cal','coso') and r_.random()<.12 else r_.choice(z),0]
            if casa_ and q[m][0]=='casa0': portales.append((T,m))
    d=dict(x=T['x'],y=T['y'],modulos=T['n'],plantas=p-1,estilo=s,semilla=r_.randrange(60),bajos=q,columnas=r_.choice(COL.get(s,['vbvbvc','bvcvbv','vvbvbb','bvvb','vbcb'])))
    if T['cara']!='sur': d['cara']=T['cara']
    ed.append(d)
# --- objetos
ob=[o for o in MZ.ob if o['t'] not in('valla','valla_lado')]; lu=list(MZ.lu); NOCHE=MZ.NOCHE; ocupa=set()
for o in MZ.ob:
    s=o.get('solido')
    if s and o['t'] not in('valla','valla_lado'): ocupa|={(o['x']+i,o['y']-j) for i in range(s[0]) for j in range(s[1])}
    ocupa|={(o['x']+i,o['y']+j) for i,j in o.get('cierra',[])}
def o(t,x,y,**k):
    s=CI.cuerpo(t,k.get('solido')); q=dict(t=t,x=x,y=y); q.update(k); ob.append(q)
    if s: q['solido']=s; ocupa.update((x+i,y-j) for i in range(s[0]) for j in range(s[1]))
def luz(x,y,c='#ffb765',t='luz_grande',e=1.0,**k): lu.append(dict(t=t,x=round(x,2),y=round(y,2),color=c,energia=e,sombra=False,**k))
reserva=set()                                                              # delante de portales, negocios y pasos no se pone nada
for T,m in portales: reserva|={(T['x']+T['px']*(3*m+a)+LADO[T['cara']][0][0]*d,T['y']+T['py']*(3*m+a)+LADO[T['cara']][0][1]*d) for a in range(3) for d in range(1,4)}
for y in range(OY,EY):
    for x in range(OX,EX):
        if g(x,y) in 'zy': reserva|={(x+a,y+c) for a in(-2,-1,0,1,2) for c in(-2,-1,0,1,2)}
def libre(x,y,w=1,h=1,sobre='aijldbgq'):
    return propio(x,y) and not arena(x,y) and all(not dentro(x+i,y-j) and g(x+i,y-j) in sobre and (x+i,y-j) not in ocupa and (x+i,y-j) not in reserva for i in range(w) for j in range(h))
def alrededor(x,y,c,n): return any(g(x+a,y+d) in c for a in range(-n,n+1) for d in range(-n,n+1))
for n,T,m,k,c in puestos:                                                  # el nombre de cada negocio, al acercarse
    (fx,fy),_=LADO[T['cara']]; xs=[T['x']+T['px']*(3*m+a) for a in range(3*k)]; ys=[T['y']+T['py']*(3*m+a) for a in range(3*k)]; x,y=min(xs),min(ys)
    o('aplique',x,y,capa='techo',si=[{"noche":True},{"noche":False}],dx=900,nombre=n['nombre'],habla='calle/'+{'comida':'bar_ajeno','salud':'consulta','banco':'oficina_ajena'}.get(NEG[c]['c'],'tienda_ajena'),toca=[x,y,max(xs)-x+1,max(ys)-y+1])
    luz(x+(max(xs)-x)/2+.5+fx*1.5,y+(max(ys)-y)/2+.5+fy*1.5,{'comida':'#ffc07a','salud':'#bff0e8','banco':'#c8dcff','belleza':'#f0b8d8','deporte':'#b8f0b0'}.get(NEG[c]['c'],'#ffe2b0'),'luz_grande' if k>2 else 'luz_media',.7,si=NOCHE)
for T,m in portales:
    (fx,fy),_=LADO[T['cara']]; x=T['x']+T['px']*(3*m+1); y=T['y']+T['py']*(3*m+1)
    if (T['i']*7+m*3+T['n'])%2: luz(x+.5+fx*1.3,y+.5+fy*1.3,'#ffe2a6','luz_media',.7,si=NOCHE)
OB0,LU0=len(ob),len(lu)                                                     # desde aquí, lo que la zona coloca y las vecinas copian en su margen
parasol_alto=lambda r: {3:4,4:5,5:5,6:6,7:6}[r]
SUELTO=dict([('semáforo',('semaforo',0)),('contenedor de reciclaje',('contenedor_verde',-4)),('contenedor',('contenedor_gris',-4))])
def busca(x,y,w=1,h=1,sobre='aijl',lejos=4):
    for d in range(lejos+1):
        for a in range(-d,d+1):
            for c in range(-d,d+1):
                if max(abs(a),abs(c))==d and libre(x+a,y+c,w,h,sobre): return x+a,y+c
for q in D['objetos']:
    x,y=int(tr(q['x']+.5,AX)),int(tr(q['y']+.5,AY)); t=q['t']
    if dentro(x,y): continue
    if t=='fuente':
        c=busca(x,y,4,2,'ljabdgi',7)
        if c: o('fuente_patio',*c,solido=[4,2],nombre='Fuente',habla='patio/fuente'); o('chorro',*c,dx=15,dy=-11,capa='encima',fotos=2,ritmo=5)
    elif t=='cubierta redonda':                                            # las sombrillas gigantes de la plaza: se pasa por debajo, solo estorba el poste
        c=busca(x,y,1,1,'lijagdb',2); r_=min(7,max(3,round(q['radio']*.8)))
        if c:
            co=(x*5+y*3)%3; al=parasol_alto(r_); o(f'parasol{r_}_{co}',*c,dx=4,solido=[1,1]); o(f'toldo{r_}_{co}',*c,dx=8-r_*16,dy=(r_-al)*16,capa='encima')
            if (x+y)%2: luz(c[0]+.5,c[1]+.5,'#fff0d8','luz_grande',.9,si=NOCHE,alto=al-.4)
    elif t=='parada de autobús':
        c=busca(x,y,3,1,'ai',5)
        if c: o('parada_bus',*c,solido=[3,1],nombre='Parada de autobús',habla='calle/parada'); luz(c[0]+1.5,c[1]-.5,'#cfe4ff','luz_media',.9,si=NOCHE)
    elif t in SUELTO:
        c=busca(x,y,1 if t=='semáforo' else 2)
        if c: o(SUELTO[t][0],*c,dx=SUELTO[t][1],solido=[1 if t=='semáforo' else 2,1])
# farolas: en la acera, pegadas a la calzada y separadas
lamp=[(q['x'],q['y']) for q in MZ.ob if q['t'].startswith('farola')]; rej=collections.defaultdict(list)
def lejos_de(x,y,d):
    return all((x-a)**2+(y-c)**2>=d*d for i in range(-1,2) for j in range(-1,2) for a,c in rej[(x//16+i,y//16+j)])
for a,c in lamp: rej[(a//16,c//16)].append((a,c))
for y in range(OY+1,EY-1):
    for x in range(OX+1,EX-1):
        if g(x,y) in 'ai' and not dentro(x,y) and (g(x+1,y) in 'qp' or g(x-1,y) in 'qp' or g(x,y+1) in 'qp' or g(x,y-1) in 'qp') and libre(x,y) and lejos_de(x,y,13.5):
            rej[(x//16,y//16)].append((x,y)); esp=g(x-1,y) in 'qp'
            o('farola',x,y,dx=-14 if esp else 0,solido=[1,1],**({'espejo':True} if esp else {})); mal=(x*31+y*17)%53      # alguna está fundida y alguna parpadea
            if mal!=7: o('farola_luz',x,y,dx=-12 if esp else 19,dy=-87,capa='encima',brilla=True,si=NOCHE); luz(x+(-.3 if esp else 1.5),y-.4,t='luz_farola',e=1.35,si=NOCHE,alto=5.42,**({'anim':'neon'} if mal==11 else {}))
for y in range(OY+1,EY-1):                                                 # de globos en plazas, patios y jardines
    for x in range(OX+1,EX-1):
        if g(x,y) in 'ljbdg' and libre(x,y) and lejos_de(x,y,17) and not alrededor(x,y,'qp',2) and (x*7+y*13)%5==0:
            rej[(x//16,y//16)].append((x,y)); o('farola_globos',x,y,dx=-5,solido=[1,1]); o('globos_luz',x,y,dx=-5,dy=-44,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y-.8,'#ffdca0','luz_farola',1.1,si=NOCHE,alto=3.25)
def arbol(t,x,y): o(t,x,y,dx={'naranjo':-11,'platano':-19,'palmera':-20,'cipres':-1}[t],solido=[1,1])
ARB=[]
def hay_arbol(x,y,d): return any(abs(a-x)<d and abs(c-y)<d for a,c in rejA[(x//8,y//8)]+[q for i in(-1,0,1) for j in(-1,0,1) if i or j for q in rejA[(x//8+i,y//8+j)]])
rejA=collections.defaultdict(list)
def planta(t,x,y,d=3):
    if libre(x,y) and not hay_arbol(x,y,d): arbol(t,x,y); rejA[(x//8,y//8)].append((x,y)); return True
ancha=lambda x,y: sum(1 for a in range(-9,10) if calzada(x+a,y))>13 or sum(1 for a in range(-9,10) if calzada(x,y+a))>13
for q in D['objetos']:
    if q['t']!='árbol': continue
    c=busca(int(tr(q['x']+.5,AX)),int(tr(q['y']+.5,AY)),1,1,'aigdljb',1)
    if c: planta('platano' if ancha(*c) and R.random()<.6 else 'naranjo',*c,d=4)
for y in range(OY+2,EY-2):                                                 # jardines y patios
    for x in range(OX+2,EX-2):
        if dentro(x,y) or not propio(x,y): continue
        l=g(x,y); a=R.random()
        if l=='g' and a<.02: planta(R.choice(['platano','platano','cipres','palmera','naranjo','naranjo']),x,y,5)
        elif l=='g' and a<.045 and libre(x,y,2,1,'g'): o('seto',x,y,solido=[2,1])
        elif l=='b' and a<.006: planta(R.choice(['naranjo','naranjo','cipres','palmera']),x,y,6)
        elif l=='b' and a<.011 and libre(x,y,2,1,'b'): o('jardinera',x,y,dx=-4,solido=[2,1])
        elif l=='d' and a<.003: planta('platano',x,y,8)
        elif l in 'lj' and a<.0045 and libre(x,y,2,1,'lj') : o('banco',x,y,solido=[2,1],nombre='Banco',habla='patio/banco')
        elif l in 'lj' and a<.0065: planta('naranjo',x,y,5)
        elif l=='a' and a<.0022 and alrededor(x,y,'qp',1) and libre(x,y): o('papelera',x,y,solido=[1,1])
        elif l=='a' and a<.0034 and alrededor(x,y,'qp',1) and libre(x,y,2,1): o(R.choice(['contenedor_gris','contenedor_gris','contenedor_verde','contenedor_azul','contenedor_amarillo']),x,y,dx=-4,solido=[2,1],nombre='Contenedores',habla='calle/contenedor')
        elif l=='a' and a<.0042: o('hojas',x,y,capa='suelo')
        elif l=='q' and a<.0012: o('alcantarilla',x,y,capa='suelo')
        elif l in 'qa' and a>.9985: o('charco',x,y,capa='suelo',si=[{"llueve":True}])
for n,T,m,k,c in puestos:                                                  # terrazas de los bares
    if NEG[c]['c']!='comida' or T['cara']=='norte': continue
    (fx,fy),_=LADO[T['cara']]
    for a in range(1,3*k,4):
        x=T['x']+T['px']*(3*m+a)+fx*(3 if fx>=0 else 4); y=T['y']+T['py']*(3*m+a)+fy*3
        if libre(x,y,2,1,'alij'): o('mesa_bar',x,y,dx=-2,solido=[2,1],nombre='Terraza',habla='calle/terraza')
# coches aparcados: en línea o en batería, según lo ancha que sea la franja
usado=set(); nc=0
def franja(x,y,dx,dy):
    n=1
    for s in(1,-1):
        k=1
        while g(x+dx*k*s,y+dy*k*s)=='p' and k<14: k+=1; n+=1
    return n
def sitio_coche(x,y,w,h): return all(propio(x+i,y+j) and g(x+i,y+j)=='p' and (x+i,y+j) not in usado and not dentro(x+i,y+j) and (x+i,y+j) not in ocupa for i in range(w) for j in range(h))
for y in range(OY+1,EY-6):
    for x in range(OX+1,EX-6):
        if g(x,y)!='p' or (x,y) in usado or dentro(x,y): continue
        fh,fv=franja(x,y,1,0),franja(x,y,0,1); t=R.choice(MZ.UT); n=MZ.LARGO[t.split('_')[1]]
        if fh>=fv or (fh>=5 and fv>fh):                                     # a lo ancho: en línea en las calles horizontales, en batería en las verticales
            if sitio_coche(x,y,5,3):
                usado.update((x+i,y+j) for i in range(-1 if fh>=fv else 0,6) for j in range(3))
                if R.random()<.8: o(t,x+(R.random()<.5 and n<5),y+1,solido=[n,1],**({'espejo':True} if R.random()<.5 else {})); nc+=1
        elif sitio_coche(x,y,3,6):
            usado.update((x+i,y+j) for i in range(3) for j in range(6))
            if R.random()<.8: o(t+R.choice(['_n','_s']),x,y+5,dx=9,solido=[3,min(n,4)]); nc+=1
# cubiertas
for i,c in celdas.items():
    c=[q for q in c if propio(*q)]
    if estilo[i][0] in('zoco','coso','mayores') or not c: continue
    for x,y in random.Random(i).sample(c,len(c)//170):
        if not dentro(x,y) and all(b(x+a,y+d)==i for a,d in((2,0),(-2,0),(0,3),(0,-3))): o(R.choice(['chimenea','antena_tele','parabolica','claraboya','antena_tele']),x,y,capa='pared')
if FASE=='A':
    pickle.dump(dict(ob=ob[OB0:],lu=lu[LU0:]),open(f'{TMP}/{Z}.pkl','wb')); print(Z,W,'x',H,'vuelta A:',len(ob)-OB0,'objetos'); sys.exit()
# lo de las vecinas, en el margen
for z2 in LA.vec:
    if z2==Z: continue
    q2=CI.zona(z2); P=pickle.load(open(f'{TMP}/{z2}.pkl','rb')); pasa=lambda x,y: ZO.mundo_a_juego(*q2.juego_a_mundo(x,y))
    for q in P['ob']:
        x,y=pasa(q['x']+.5,q['y']+.5); x,y=int(x//1),int(y//1); s=q.get('solido',[1,1])
        if de(x,y)!=z2 or (q.get('capa')!='encima' and any(bloque(x+i,y-j) or (x+i,y-j) in ocupa for i in range(s[0]) for j in range(s[1])) and q.get('capa')!='pared'): continue
        k={a:v for a,v in q.items() if a not in('t','x','y')}; o(q['t'],x,y,**k)
    for q in P['lu']:
        x,y=pasa(q['x'],q['y'])
        if de(int(x//1),int(y//1))==z2: lu.append(dict(q,x=round(x,2),y=round(y,2)))
# vallas: donde la zona de al lado todavía no se puede pisar
def cierra_paso(x,y): return propio(x,y) and not bloque(x,y) and any(not propio(x+a,y+c) and de(x+a,y+c) not in CI.JUGABLES and not bloque(x+a,y+c) for a,c in((1,0),(-1,0),(0,1),(0,-1)))
pegadas=set()
for y in range(OY,EY):
    for x in range(OX,EX):
        if (x,y) in pegadas or not cierra_paso(x,y): continue
        n=next((n for n in(3,2,1) if all(cierra_paso(x+a,y) for a in range(n)))); v=next((v for v in(3,2,1) if all(cierra_paso(x,y+a) for a in range(v))))
        if n>=v: pegadas|={(x+a,y) for a in range(n)}; o('valla',x,y,solido=[n,1],nombre='Vallas',habla='calle/valla')
        else: pegadas|={(x,y+a) for a in range(v)}; o('valla_lado',x,y+v-1,solido=[1,v],nombre='Vallas',habla='calle/valla')
# --- nombres de las calles, en una rejilla gruesa
LG=6; nom=['']; gr=[]
CAL=[]                                                                      # las calles de todas las zonas que asoman, cada una hasta donde manda su zona
for z2 in LA.vec:
    for c in CI.zona(z2).d['calles']:
        pp=[traer(z2,*p) for p in c['linea']]; l=[]
        suyo=lambda p: de(int(p[0]//1),int(p[1]//1)) in(z2,None)
        for a,q in zip(pp,pp[1:]):
            n=max(1,int(max(abs(a[0]-q[0]),abs(a[1]-q[1]))//3)); t=[(a[0]+(q[0]-a[0])*k/n,a[1]+(q[1]-a[1])*k/n) for k in range(n+1)]; si=[suyo(p) for p in t]
            if all(si): l=(l or [a])+[q]; continue
            for p,v in zip(t,si):                                            # cruza la frontera: se corta ahí
                if v: l.append(p)
                elif len(l)>1: CAL.append((dict(c,linea=l),z2)); l=[]
                else: l=[]
        if len(l)>1: CAL.append((dict(c,linea=l),z2))
seg=[(a,q,c['nombre']) for c,z2 in CAL for a,q in zip(c['linea'],c['linea'][1:]) if c['nombre'] and not c['nombre'].lower().startswith('carril')]
def dist(p,a,q):
    vx,vy=q[0]-a[0],q[1]-a[1]; t=max(0,min(1,((p[0]-a[0])*vx+(p[1]-a[1])*vy)/max(vx*vx+vy*vy,1e-6))); return ((a[0]+vx*t-p[0])**2+(a[1]+vy*t-p[1])**2)**.5
cub=collections.defaultdict(set)
for a,q,n in seg:
    for k in range(21):
        x,y=a[0]+(q[0]-a[0])*k/20,a[1]+(q[1]-a[1])*k/20
        for i in(-1,0,1):
            for j in(-1,0,1): cub[(int(x//30)+i,int(y//30)+j)].add((a,q,n))
for y in range(OY,EY,LG):
    f=[]

    for x in range(OX,EX,LG):
        c=(x+LG/2,y+LG/2); d,n=min(((dist(c,a,q),n) for a,q,n in cub.get((int(x//30),int(y//30)),())),default=(99,''))
        if d>26: n=''
        n=n.replace('"','').replace('Calle ','',1) if n else ''
        if n not in nom: nom.append(n)
        f.append(nom.index(n))
    gr.append(f)
# --- tráfico: recorridos de punta a punta siguiendo las calles de verdad
nodos=collections.defaultdict(list)
cabos=[]
for c,z2 in CAL:
    if c['peatonal'] or c['ancho']<3.9 or c['tipo'] in('footway','cycleway','service','pedestrian','living_street','path','steps'): continue
    pp=[(round(p[0],1),round(p[1],1)) for p in c['linea']]; un=c['sentido']=='único'
    for a,q in zip(pp,pp[1:]):
        nodos[a].append((q,c['ancho'],un))
        if not un: nodos[q].append((a,c['ancho'],un))
    for p in(pp[0],pp[-1]):                                                  # al otro lado de la frontera sigue la misma calle
        m=next((r for r,z3,w in cabos if z3!=z2 and abs(r[0]-p[0])<7 and abs(r[1]-p[1])<7),None)
        if m and m!=p: nodos[p].append((m,c['ancho'],False)); nodos[m].append((p,c['ancho'],False))
        cabos.append((p,z2,c['ancho']))
fuera=lambda p: p[0]<OX+4 or p[1]<OY+4 or p[0]>EX-4 or p[1]>EY-4
rutas=[]
for ini in [p for p in nodos if fuera(p)]:
    for it in range(3):
        p=ini; ant=None; ruta=[(p,8,True)]; visto={p}
        while len(ruta)<120:
            op=[q for q in nodos.get(p,[]) if q[0] not in visto]
            if not op: break
            def giro(q):
                if not ant: return 0
                u=(p[0]-ant[0],p[1]-ant[1]); v=(q[0][0]-p[0],q[0][1]-p[1]); return 1-(u[0]*v[0]+u[1]*v[1])/max(1e-6,(u[0]**2+u[1]**2)**.5*(v[0]**2+v[1]**2)**.5)
            op.sort(key=giro); q=op[0] if R.random()<.75 or len(op)==1 else op[1]
            if giro(q)>1.6: break
            ant=p; p=q[0]; visto.add(p); ruta.append(q)
            if fuera(p): break
        if fuera(p) and len(ruta)>2: rutas.append(ruta)
def carril(ruta):
    """De la línea del callejero al centro del carril dibujado."""
    pts=[]
    for (a,_,_),(q,an,un) in zip(ruta,ruta[1:]):
        L=((q[0]-a[0])**2+(q[1]-a[1])**2)**.5
        if L<.5: continue
        ux,uy=(q[0]-a[0])/L,(q[1]-a[1])/L; nx,ny=-uy,ux                     # n: a la derecha de la marcha
        for k in range(int(L//3)+1):
            x,y=a[0]+ux*k*3,a[1]+uy*k*3
            if fuera((x,y)) and not OX<x<EX and not OY<y<EY: continue
            ok=lambda s: g(int(x+nx*s//1) if 0 else int((x+nx*s)//1),int((y+ny*s)//1)) in 'qzy'
            s0=next((s for s in(0,1,-1,2,-2,3,-3,4,-4,5,-5) if ok(s)),None)
            if s0 is None: continue
            i=j=s0
            while ok(i-.5) and i>s0-14: i-=.5
            while ok(j+.5) and j<s0+14: j+=.5
            an_=j-i
            if an_>13: continue                                             # un cruce: se pasa recto
            s=(i+j)/2 if an_<6 or un and an_<6 else i+an_*(.74 if not un else R.choice([.27,.73]) if k==0 and not pts else (pts[-1][2] if pts and pts[-1][2] in(.27,.73) else .73))
            pts.append((x+nx*s,y+ny*s,(s-i)/an_ if an_ else .5))
    return [(p[0],p[1]) for p in pts]
def simple(l,t):
    if len(l)<3: return l
    a,q=l[0],l[-1]; L=max(1e-6,((q[0]-a[0])**2+(q[1]-a[1])**2)**.5); d,k=max((abs((p[0]-a[0])*(q[1]-a[1])-(p[1]-a[1])*(q[0]-a[0]))/L,i) for i,p in enumerate(l[1:-1],1))
    return [a,q] if d<t else simple(l[:k+1],t)[:-1]+simple(l[k:],t)
RUT=[]; firmas=set()
for r_ in rutas:
    l=simple(carril(r_),1.7)
    if len(l)<2: continue
    q=[[round(a,1),round(c,1)] for a,c in l]; f=str(q[::3])
    if f not in firmas: firmas.add(f); RUT.append(q)
m=dict(MZ.m); m.update(origen=[OX,OY],celdas=[''.join(f) for f in G],leyenda=ley,edificios=ed,objetos=ob,luces=lu,rotulos=dict(lado=LG,nombres=nom,filas=gr),trafico=dict(m['trafico'],rutas=RUT,cada=3))
if not PON: m.update(id=CI.MAPA(Z),nombre=CI.NOMBRE[Z],zonas=[],entradas={}); m.pop('entrada_vecinos')
else: m['zonas']=[z for z in m['zonas'] if z['nombre'] in('Verja del callejón','Verja de la calle','Patio de la comunidad','El callejón','Jardín de la esquina')]+[dict(r=[0,94,21,25],nombre='Plaza del Zoco')]
m.pop('vecindario',None); m.update(fronteras=True,zona=Z)
for l,q in ley.items():
    if l in 'qpg': q['peso']=dict(q=5,p=4,g=2.5)[l]                         # lo que «cuesta» pisarlo al buscar camino
# --- para el móvil: nombres de calle repartidos por el plano y sitios a los que ir
largo=collections.Counter(); et=[]
corto=lambda n: re.sub(r'^Avenida ','Av. ',re.sub(r'^(Calle|Plaza|Pasaje)( de la | de los | del | de | )',lambda q:{'Calle':'','Plaza':'Pl. ','Pasaje':'Pje. '}[q[1]],n)).replace('"','')
tramos=collections.defaultdict(list)
for a,q,n in seg: tramos[n].append((a,q)); largo[n]+=((q[0]-a[0])**2+(q[1]-a[1])**2)**.5
for n,l in tramos.items():
    ya=[]
    for a,q in sorted(l,key=lambda t:-((t[1][0]-t[0][0])**2+(t[1][1]-t[0][1])**2)):
        for k in(.5,.2,.8):
            x,y=a[0]+(q[0]-a[0])*k,a[1]+(q[1]-a[1])*k
            if propio(int(x//1),int(y//1)) and all((x-u)**2+(y-v)**2>130**2 for u,v in ya): ya.append((x,y)); et.append([round(x),round(y),corto(n),round(largo[n])])
et.sort(key=lambda q:-q[3])
def delante(r):
    c=[(x,y) for x in range(r[0]-1,r[0]+r[2]+1) for y in range(r[1]-1,r[1]+r[3]+1) if not bloque(x,y) and (x,y) not in ocupa]
    return min(c,key=lambda p:(p[0]-r[0]-r[2]/2)**2+(p[1]-r[1]-r[3]/2)**2) if c else None
CL={'Pastelería Rochel':'comida','Carsify y Win Innovación':'taller','Consulta maxilofacial':'salud','Areté Fisioterapia':'salud','Mesana, psicología':'salud','Kiddoz, calzado infantil':'moda','Clan Lui Outlet':'moda','Farmacia':'salud','Bar':'comida','Bar El Cortijo':'comida','Mercería':'moda','Centro comercial':'super','Quiosco':'tienda'}
lug=[['Tu casa','casa',*MZ.ent['portal'][:2]],['Plaza de toros','sitio',0,0],['Plaza del Zoco','sitio',10,103]] if PON else []
for q in ob if PON else []:
    if q.get('nombre') in CL and 'habla' in q and not any(l[0]==q['nombre'] for l in lug):
        p=delante(q.get('toca') or [q['x'],q['y'],*q.get('solido',[1,1])]); lug.append([q['nombre'],CL[q['nombre']],*p])
for q in ob:
    if q['t']=='parada_bus' and propio(q['x'],q['y']): lug.append(['Parada de autobús','bus',q['x']+1,q['y']+1])
def puerta(T,m,a): (fx,fy),_=LADO[T['cara']]; return [T['x']+T['px']*(3*m+a)+fx,T['y']+T['py']*(3*m+a)+fy]
lug+=[[n['nombre'],NEG[c]['c'],*puerta(T,m,(3*k)//2)] for n,T,m,k,c in puestos if propio(*puerta(T,m,(3*k)//2))]
if PON: lug[1][2:]=min(([q['x']+a,q['y']+d] for q in ed if q['estilo']=='coso' for a,d in((1,1),(1,-1),(-1,0),(1,0)) if not bloque(q['x']+a,q['y']+d)),key=lambda p:(p[0]-65)**2+(p[1]-50)**2)
for l in lug: l[1]={'taller':'tienda','deporte':'belleza'}.get(l[1],l[1])
m.update(etiquetas=et,lugares=lug)
# --- lo que se ve a lo lejos, más allá del margen: la ciudad de verdad, a grandes rasgos. Suelo o estilo de cada cuadro, y sus plantas
HL=5; HM=300; hx0,hy0=(OX-HM)//HL*HL,(OY-HM)//HL*HL; hf=[]; ha=[]; hes=[]; TODO=pickle.load(open(TMP+'/estilos.pkl','rb')); cerca_=[z for z in CI.ORDEN if (CI.zona(z).cx-ZO.cx)**2+(CI.zona(z).cy-ZO.cy)**2<2600**2]
for y in range(hy0,EY+HM,HL):
    f='';h_=''
    for x in range(hx0,EX+HM,HL):
        c,p=' ','0'
        if not(OX<=x and x+HL<=EX and OY<=y and y+HL<=EY):
            P=ZO.juego_a_mundo(x+HL/2,y+HL/2)
            for z in cerca_:
                q=CI.zona(z); u,v=q.de_mundo(*P)
                if not q.cabe(u,v) or q.suelo[int(v)][int(u)]=='-': continue
                c=q.suelo[int(v)][int(u)]; i=q.bid[int(v)][int(u)]
                if c=='X' and i>=0:
                    s,n=TODO[i]
                    if s not in hes: hes.append(s)
                    c=chr(0x100+hes.index(s)); p=chr(48+n)
                elif c not in ley: c='a'
                break
        f+=c; h_+=p
    hf.append(f); ha.append(h_)
m['horizonte']=dict(lado=HL,origen=[hx0,hy0],filas=hf,altos=ha,estilos=hes)
# --- por dónde se anda: lo que queda aislado (patios cerrados, medianas) no cuenta
anda=lambda x,y: g(x,y)!='#' and not ley.get(g(x,y),{}).get('solido') and (x,y) not in ocupa
def mancha(c):
    q=[c]; v={c}
    while q:
        a,c=q.pop()
        for d in((a+1,c),(a-1,c),(a,c+1),(a,c-1)):
            if d not in v and propio(*d) and anda(*d): v.add(d); q.append(d)
    return v
if PON: VA=mancha(tuple(MZ.ent['portal'][:2]))
else:
    VA=set(); cx,cy=(LA.px0+LA.px1)//2,(LA.py0+LA.py1)//2
    for x,y in sorted(((x,y) for y in range(LA.py0,LA.py1,23) for x in range(LA.px0,LA.px1,23) if propio(x,y) and anda(x,y) and g(x,y) in 'ail'),key=lambda p:(p[0]-cx)**2+(p[1]-cy)**2):
        if (x,y) not in VA:
            v=mancha((x,y))
            if len(v)>len(VA): VA=v; m['entradas']=dict(inicio=[x,y,'abajo'],portal=[x,y,'abajo'])
SAL=[]                                                                      # por dónde se sale andando a cada zona vecina: [mapa, x, y], ya al otro lado
q=list(VA); v2=set(VA)
while q:
    a,c=q.pop()
    for d in((a+1,c),(a-1,c),(a,c+1),(a,c-1)):
        if d in v2 or not anda(*d) or de(*d)==Z or de(*d) not in CI.JUGABLES or not any(propio(d[0]+i,d[1]+j) for i in(-7,0,7) for j in(-7,0,7)): continue
        v2.add(d); q.append(d)
for x,y in sorted(v2-VA,key=lambda p:(g(*p) not in 'ail',p)):
    o_=de(x,y)
    if all(de(x+a,y+c)==o_ for a,c in((3,0),(-3,0),(0,3),(0,-3))) and all(abs(x-a)+abs(y-c)>=12 for _,a,c in SAL): SAL.append([CI.MAPA(o_),x,y])
q=list(VA); v3=set(VA)                                                       # a un negocio al que no se llega (un patio cerrado, una parcela con valla) no se le puede hablar
while q:
    a,c=q.pop()
    for d in((a+1,c),(a-1,c),(a,c+1),(a,c-1)):
        if d not in v3 and OX<=d[0]<EX and OY<=d[1]<EY and anda(*d): v3.add(d); q.append(d)
for q in ob:
    if 'habla' in q and not 'pasa' in q and not 'cruza' in q and (q['t']=='aplique' or not -10<q['x']<180 or not 0<q['y']<125 or not PON):
        w,h=q.get('solido',(1,1)); a,c,w,h=q.get('toca',[q['x'],q['y']-h+1,w,h])
        if not any((a+i+u,c+j+v) in v3 for i in range(w) for j in range(h) for u,v in((1,0),(-1,0),(0,1),(0,-1))): q.pop('toca',0); del q['habla']
tot=sum(propio(x,y) and anda(x,y) for y in range(OY,EY) for x in range(OX,EX))
m['lugares']=lug=[l for l in lug if any((l[2]+a,l[3]+c) in VA for a in range(-4,5) for c in range(-4,5))]
if not PON: lug.append([CI.NOMBRE[Z],'sitio',*m['entradas']['inicio'][:2]])      # el barrio mismo, para poder ir a él
json.dump(NEG,open(f'{TMP}/neg_{Z}.json','w'),ensure_ascii=False); json.dump(dict(salidas=SAL,lugares=[l for l in lug if l[1]!='bus']),open(f'{TMP}/ext_{Z}.json','w'),ensure_ascii=False)
json.dump(dict(portales=[puerta(T,m,1) for T,m in portales if propio(*puerta(T,m,1))],negocios=[l[1:] for l in lug if l[1] in('comida','salud','moda','super','tienda') and l[0] in CL]*2+[[NEG[c]['c']]+puerta(T,m,1) for n,T,m,k,c in puestos if propio(*puerta(T,m,1))]),open(AQ+f'/datos/sitios_{Z}.json','w'))   # para tools/paseantes.py
p=AQ+('/../maps/poniente/manzana.json' if PON else f'/../maps/zonas/{Z}.json'); os.makedirs(os.path.dirname(p),exist_ok=True)
with open(p,'w') as f:
    f.write('{'); pr=True
    for k,v in m.items():
        f.write('' if pr else ',\n'); pr=False; f.write(json.dumps(k)+': ')
        if isinstance(v,list) and v and k not in('entrada_vecinos','origen'): f.write('[\n'+',\n'.join(json.dumps(i,ensure_ascii=False,separators=(',',':')) for i in v)+']')
        else: f.write(json.dumps(v,ensure_ascii=False))
    f.write('}\n')
print(Z,W,'x',H,'origen',OX,OY,'|',len(ob),'objetos',len(lu),'luces',len(ed),'fachadas',len(letra),'letras',len(NEG),'negocios',len(sin),'sin sitio',nc,'coches',len(RUT),'rutas',len(portales),'portales',os.path.getsize(p)//1024,'KB; a pie se llega al %.1f %%'%(100*len(VA)/tot))
from PIL import Image,ImageDraw
cor={'a':'#9a948c','i':'#b59a90','l':'#cdbba8','j':'#b98a70','b':'#a89078','q':'#3a3d46','p':'#6b5350','z':'#eee','y':'#eee','g':'#4f7d46','s':'#3f8a6a','d':'#b99a60','w':'#3f8fb5'}; im=Image.new('RGB',(W,H))
for y in range(H):
    for x in range(W):
        l=G[y][x]; bl=ley.get(l,{}).get('bloque'); im.putpixel((x,y),tuple(int(cor.get(l,'#c08a60').ljust(7,'0')[1+2*i:3+2*i],16) if len(cor.get(l,'#c08a60'))==7 else 238 for i in range(3)) if not bl else tuple(int({'cal':'#efe9dc','oscuro':'#7c4636','ladrillo':'#9a5a44','albero':'#c4aa83','beis':'#b8a890','crema':'#d8ccb0','naranja':'#c67b50','coso':'#e0c890'}.get(bl.get('estilo'),'#aaaaaa')[1+2*i:3+2*i],16) for i in range(3)))
# el plano del móvil, a un píxel por casilla
PL=dict(a='#3a4058',i='#3a4058',l='#454a63',j='#454a63',b='#343a4d',q='#7b86a8',p='#626b8a',z='#98a2c0',y='#98a2c0',g='#2f5a4a',s='#2b6a72',d='#6a5a44',w='#2f78a8'); c3=lambda h:tuple(int(h[1+2*i:3+2*i],16) for i in range(3)); pl=Image.new('RGB',(W,H))
for y in range(H):
    for x in range(W):
        l=G[y][x]; X,Y=x+OX,y+OY
        if ley.get(l,{}).get('bloque'):
            v=c3('#20243a') if ley[l]['bloque'].get('estilo')!='zoco' else c3('#4a2f52')
            if not bloque(X,Y+1): v=c3('#12141f')
            elif not bloque(X,Y-1) or not bloque(X-1,Y) or not bloque(X+1,Y) or b(X+1,Y)!=b(X,Y): v=tuple(q+22 for q in v)
        else: v=c3(PL.get(l,'#20243a'))
        pl.putpixel((x,y),v)
for q in ob:
    if q['t'] in('naranjo','platano','palmera','cipres') and G[q['y']-OY][q['x']-OX] in 'gbdlj': pl.putpixel((q['x']-OX,q['y']-OY),c3('#46805c'))
pl.quantize(32,dither=0).save(AQ+f'/../art/mapas/{CI.MAPA(Z)}.png')
dr=ImageDraw.Draw(im)
for q in ob:
    if q['t'] in('naranjo','platano','palmera','cipres'): im.putpixel((q['x']-OX,q['y']-OY),(20,90,30))
    elif q['t'].startswith('coche'): dr.rectangle([q['x']-OX,q['y']-OY-1,q['x']-OX+2,q['y']-OY],fill=(200,60,60))
    elif q['t'].startswith('farola'): im.putpixel((q['x']-OX,q['y']-OY),(255,240,90))
for l in RUT: dr.line([(a-OX,c-OY) for a,c in l],fill=(90,200,255))
im.resize((W*2,H*2),0).save(f'/tmp/barrio_{Z}.png')
