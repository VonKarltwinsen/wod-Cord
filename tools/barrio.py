"""Escribe maps/poniente/manzana.json ENTERO: la mancomunidad hecha a mano (tools/manzana.py) y, alrededor, el barrio de Poniente
según tools/datos/poniente.json (calles, edificios y negocios reales; ver datos-cordoba/mapas/LEEME.md). python3 tools/barrio.py

  La casilla 0,0 sigue siendo la esquina de la manzana de siempre: lo de alrededor tiene coordenadas negativas o mayores. «origen» es la esquina del mapa.
  También deja tools/datos/negocios.json, con los rótulos que dibuja arte_fachadas.py: si cambia, hay que pasar tools/arte.py."""
import re,json,os,random,bisect,collections
import manzana as MZ
AQ=os.path.dirname(os.path.abspath(__file__)); D=json.load(open(AQ+'/datos/poniente.json')); R=random.Random(1984)
DW,DH=D['ancho'],D['alto']; MW,MH=MZ.W,MZ.H
# --- de los datos (0,8 m por casilla) a las casillas del juego: las calles de la manzana casan con las hechas a mano
AX=[(0,21-319*.8),(319,21),(349,39),(475,141),(497,168),(DW,168+(DW-497)*.8)]; AY=[(0,14-317*.8),(317,14),(336,35),(413,95),(428,107),(DH,107+(DH-428)*.8)]
def tr(v,A):
    k=max(1,min(len(A)-1,bisect.bisect_right([a for a,_ in A],v))); (a,p),(b,q)=A[k-1],A[k]; return p+(v-a)*(q-p)/(b-a)
def inv(v,A): return tr(v,[(q,p) for p,q in A])
OX,OY=int(AX[0][1])+1,int(AY[0][1])+1; EX,EY=int(AX[-1][1])-1,int(AY[-1][1])-1; W,H=EX-OX,EY-OY
SX=[min(DW-1,max(0,int(inv(x+.5,AX)))) for x in range(OX,EX)]; SY=[min(DH-1,max(0,int(inv(y+.5,AY)))) for y in range(OY,EY)]
S=D['suelo']; G=[[S[j][i] for i in SX] for j in SY]                        # letras del suelo
bid=[[-1]*DW for _ in range(DH)]
for e in D['edificios']:
    for k,f in enumerate(e['filas']):
        for x,n in f:
            for i in range(x,x+n): bid[e['caja'][1]+k][i]=e['id']
B=[[bid[j][i] if S[j][i]=='X' else -1 for i in SX] for j in SY]
def dentro(x,y): return 0<=x<MW and 0<=y<MH                                 # en coordenadas del juego
def g(x,y): return G[y-OY][x-OX] if OX<=x<EX and OY<=y<EY else '#'
def pon(x,y,c):
    if OX<=x<EX and OY<=y<EY: G[y-OY][x-OX]=c
def b(x,y): return B[y-OY][x-OX] if OX<=x<EX and OY<=y<EY else -1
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
E={e['id']:dict(e) for e in D['edificios']}; celdas=collections.defaultdict(list)
for y in range(OY,EY):
    for x in range(OX,EX):
        if b(x,y)>=0: celdas[b(x,y)].append((x,y))
padre={i:i for i in E}
def raiz(i):
    while padre[i]!=i: i=padre[i]
    return i
for i,c in celdas.items():
    for x,y in c:
        for q in(b(x+1,y),b(x,y+1)):
            if q>=0 and q!=i: padre[raiz(q)]=raiz(i)
TORO=next(i for i,e in E.items() if e['uso']=='stadium'); PUBLICO=('school','church','religious','sports_centre','university','public','hospital','civic','college','office','government','kindergarten')
MAY=b(60,-20)                                                              # el centro de mayores sigue hacia el norte
BAJOS=dict(albero=['ojo','rejilla','piedra','rejas'],naranja=['rejabaja0','rejabaja0','cerrado1'],oscuro=['rejabaja1','rejabaja1','cerrado0'],ladrillo=['rejabaja1','rejilla','rejabaja1'],beis=['rejas','rejilla','ojo'],crema=['rejas','ojo','rejas'],cal=['casa0','casa1','casa2'],coso=['coso0','coso0','coso1'])
TECHOS=dict(albero='teja',naranja='teja',oscuro='teja',ladrillo='rasilla',beis='rasilla',crema='rasilla',cal='teja',coso='rasilla')
estilo={}
for i,e in E.items():
    if i not in celdas: continue
    xs=[c[0] for c in celdas[i]]; ys=[c[1] for c in celdas[i]]; r_=random.Random(raiz(i)*7+3); p=max(1,min(9,e['plantas']))
    if e['estilo']=='zoco': s='zoco'
    elif i==MAY: s='mayores'
    elif e['estilo']=='ladrillo_naranja': s='naranja'
    elif e['estilo']=='albero': s='albero'
    elif i==TORO: s='coso'; p=3
    elif p<=3 and max(ys)<-120 and max(xs)<60: s='cal'; p=min(p,2)
    elif e['uso'] in PUBLICO or len(celdas[i])>4200: s='beis'; p=min(p,3)
    elif p==1: s='crema'
    else: s=r_.choice(['oscuro','ladrillo','ladrillo','albero','beis','crema','naranja'])
    if b(60,112)==i: s='oscuro'
    estilo[i]=(s,p)
ley=dict(MZ.ley); letra={}; sig=[0x100]
def letra_de(s,p,t):
    """Una letra por cada combinación de estilo, plantas y cubierta."""
    if (s,p,t) not in letra:
        l=letra[(s,p,t)]=chr(sig[0]); sig[0]+=1
        ley[l]=dict(suelo=t,solido=True,bloque=dict(estilo=s,plantas=p-1,bajos=BAJOS[s],liso=True))
        if t in('teja',): ley[l]['orla']='alero'
    return letra[(s,p,t)]
TX,TY=[(min(q[k] for q in celdas[TORO])+max(q[k] for q in celdas[TORO]))/2 for k in(0,1)]; TR=max(((x-TX)**2+(y-TY)**2)**.5 for x,y in celdas[TORO]); arena=lambda x,y: ((x-TX)**2+(y-TY)**2)**.5<TR*.62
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
for e in D['edificios']:
    for n in e.get('negocios') or []:
        x,y=tr(n['x']+.5,AX),tr(n['y']+.5,AY)
        if dentro(x,y) or not n['nombre'] or not rotulo(n['nombre']) or any(q in n['nombre'] for q in PERSONAS): sin.append(n['nombre']); continue
        mejor=None; t=rotulo(n['nombre']); k=3 if len(t)>15 else 2
        for T in tramos:
            if T['i']!=e['id'] or T['cara']!=n.get('lado',T['cara']) or T['n']<k: continue
            for m in range(T['n']-k+1):
                if any(T['bajos'][m+j] for j in range(k)): continue
                d=abs(T['x']+T['px']*(3*m+1.5*k)-x)+abs(T['y']+T['py']*(3*m+1.5*k)-y)
                if d<26 and (mejor is None or d<mejor[0]): mejor=(d,T,m)
        if not mejor: sin.append(n['nombre']); continue
        _,T,m=mejor; c='neg%d'%len(NEG); NEG[c]=dict(t=t,c='salud' if any(q in t for q in('GAFAS','OPTIC','ÓPTIC')) else clase(n['tipo']),n=k)
        h={'comida':[9,24],'deporte':[7,22.5],'banco':[9,18]}.get(NEG[c]['c'],[9.5,21])
        for j in range(k): T['bajos'][m+j]=[c,j,h]
        puestos.append((n,T,m,k,c))
ed=list(MZ.ed); portales=[]
COL=dict(albero=['bvvbvzvb','vbvvcvbv','vbbvvbbv'],coso=['v'],cal=['vcv','vvc','cv'])
for T in tramos:
    s,p=estilo[T['i']]; r_=random.Random(T['i']*977+T['x']*31+T['y']); q=T['bajos']; casa_=s=='cal'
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
def o(t,x,y,**k):
    s=k.get('solido'); q=dict(t=t,x=x,y=y); q.update(k); ob.append(q)
    if s: ocupa.update((x+i,y-j) for i in range(s[0]) for j in range(s[1]))
def luz(x,y,c='#ffb765',t='luz_grande',e=1.0,**k): lu.append(dict(t=t,x=round(x,2),y=round(y,2),color=c,energia=e,sombra=False,**k))
reserva=set()                                                              # delante de portales, negocios y pasos no se pone nada
for T,m in portales: reserva|={(T['x']+T['px']*(3*m+a)+LADO[T['cara']][0][0]*d,T['y']+T['py']*(3*m+a)+LADO[T['cara']][0][1]*d) for a in range(3) for d in range(1,4)}
for y in range(OY,EY):
    for x in range(OX,EX):
        if g(x,y) in 'zy': reserva|={(x+a,y+c) for a in(-2,-1,0,1,2) for c in(-2,-1,0,1,2)}
def libre(x,y,w=1,h=1,sobre='aijldbgq'):
    return not arena(x,y) and all(not dentro(x+i,y-j) and g(x+i,y-j) in sobre and (x+i,y-j) not in ocupa and (x+i,y-j) not in reserva for i in range(w) for j in range(h))
def alrededor(x,y,c,n): return any(g(x+a,y+d) in c for a in range(-n,n+1) for d in range(-n,n+1))
for n,T,m,k,c in puestos:                                                  # el nombre de cada negocio, al acercarse
    (fx,fy),_=LADO[T['cara']]; xs=[T['x']+T['px']*(3*m+a) for a in range(3*k)]; ys=[T['y']+T['py']*(3*m+a) for a in range(3*k)]; x,y=min(xs),min(ys)
    o('aplique',x,y,capa='techo',si=[{"noche":True},{"noche":False}],dx=900,nombre=n['nombre'],habla='calle/'+{'comida':'bar_ajeno','salud':'consulta','banco':'oficina_ajena'}.get(NEG[c]['c'],'tienda_ajena'),toca=[x,y,max(xs)-x+1,max(ys)-y+1])
    luz(x+(max(xs)-x)/2+.5+fx*1.5,y+(max(ys)-y)/2+.5+fy*1.5,{'comida':'#ffc07a','salud':'#bff0e8','banco':'#c8dcff','belleza':'#f0b8d8','deporte':'#b8f0b0'}.get(NEG[c]['c'],'#ffe2b0'),'luz_grande' if k>2 else 'luz_media',.7,si=NOCHE)
for T,m in portales:
    (fx,fy),_=LADO[T['cara']]; x=T['x']+T['px']*(3*m+1); y=T['y']+T['py']*(3*m+1)
    if R.random()<.5: luz(x+.5+fx*1.3,y+.5+fy*1.3,'#ffe2a6','luz_media',.7,si=NOCHE)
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
        if dentro(x,y): continue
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
def sitio_coche(x,y,w,h): return all(g(x+i,y+j)=='p' and (x+i,y+j) not in usado and not dentro(x+i,y+j) and (x+i,y+j) not in ocupa for i in range(w) for j in range(h))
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
    if estilo[i][0] in('zoco','coso','mayores'): continue
    for x,y in random.Random(i).sample(c,len(c)//170):
        if not dentro(x,y) and all(b(x+a,y+d)==i for a,d in((2,0),(-2,0),(0,3),(0,-3))): o(R.choice(['chimenea','antena_tele','parabolica','claraboya','antena_tele']),x,y,capa='pared')
# borde del mapa: vallas donde se podría pasar
for x in range(OX,EX-2,3):
    for y in(OY,EY-1):
        if any(not bloque(x+a,y) for a in range(3)): o('valla',x,y,solido=[3,1],nombre='Vallas',habla='calle/valla')
for y in range(OY+2,EY,3):
    for x in(OX,EX-1):
        if any(not bloque(x,y-a) for a in range(3)): o('valla_lado',x,y,solido=[1,3],nombre='Vallas',habla='calle/valla')
# --- nombres de las calles, en una rejilla gruesa
LG=6; nom=['']; gr=[]
seg=[((tr(a[0],AX),tr(a[1],AY)),(tr(q[0],AX),tr(q[1],AY)),c['nombre']) for c in D['calles'] for a,q in zip(c['linea'],c['linea'][1:]) if c['nombre'] and not c['nombre'].lower().startswith('carril')]
def dist(p,a,q):
    vx,vy=q[0]-a[0],q[1]-a[1]; t=max(0,min(1,((p[0]-a[0])*vx+(p[1]-a[1])*vy)/max(vx*vx+vy*vy,1e-6))); return ((a[0]+vx*t-p[0])**2+(a[1]+vy*t-p[1])**2)**.5
for y in range(OY,EY,LG):
    f=[]
    for x in range(OX,EX,LG):
        c=(x+LG/2,y+LG/2); d,n=min((dist(c,a,q),n) for a,q,n in seg)
        if d>26: n=''
        n=n.replace('"','').replace('Calle ','',1) if n else ''
        if n not in nom: nom.append(n)
        f.append(nom.index(n))
    gr.append(f)
# --- tráfico: recorridos de punta a punta siguiendo las calles de verdad
nodos=collections.defaultdict(list)
for c in D['calles']:
    if c['peatonal'] or c['ancho']<3.9 or c['tipo'] in('footway','cycleway','service','pedestrian','living_street','path','steps'): continue
    pp=[(round(tr(p[0],AX),1),round(tr(p[1],AY),1)) for p in c['linea']]; un=c['sentido']=='único'
    for a,q in zip(pp,pp[1:]):
        nodos[a].append((q,c['ancho'],un))
        if not un: nodos[q].append((a,c['ancho'],un))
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
m=dict(MZ.m); m.update(origen=[OX,OY],celdas=[''.join(f) for f in G],leyenda=ley,edificios=ed,objetos=ob,luces=lu,rotulos=dict(lado=LG,nombres=nom,filas=gr),trafico=dict(m['trafico'],rutas=MZ.RUTAS[:0]+RUT,cada=3))
m['zonas']=[z for z in m['zonas'] if z['nombre'] in('Verja del callejón','Verja de la calle','Patio de la comunidad','El callejón','Jardín de la esquina')]+[dict(r=[0,94,21,25],nombre='Plaza del Zoco')]
m.pop('vecindario',None); m['fronteras']=True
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
            if OX+12<x<EX-12 and OY+8<y<EY-8 and all((x-u)**2+(y-v)**2>130**2 for u,v in ya): ya.append((x,y)); et.append([round(x),round(y),corto(n),round(largo[n])])
et.sort(key=lambda q:-q[3])
def delante(r):
    c=[(x,y) for x in range(r[0]-1,r[0]+r[2]+1) for y in range(r[1]-1,r[1]+r[3]+1) if not bloque(x,y) and (x,y) not in ocupa]
    return min(c,key=lambda p:(p[0]-r[0]-r[2]/2)**2+(p[1]-r[1]-r[3]/2)**2) if c else None
CL={'Pastelería Rochel':'comida','Carsify y Win Innovación':'taller','Consulta maxilofacial':'salud','Areté Fisioterapia':'salud','Mesana, psicología':'salud','Kiddoz, calzado infantil':'moda','Clan Lui Outlet':'moda','Farmacia':'salud','Bar':'comida','Bar El Cortijo':'comida','Mercería':'moda','Centro comercial':'super','Quiosco':'tienda'}
lug=[['Tu casa','casa',*MZ.ent['portal'][:2]],['Plaza de toros','sitio',0,0],['Plaza del Zoco','sitio',10,103]]
for q in ob:
    if q.get('nombre') in CL and 'habla' in q and not any(l[0]==q['nombre'] for l in lug):
        p=delante(q.get('toca') or [q['x'],q['y'],*q.get('solido',[1,1])]); lug.append([q['nombre'],CL[q['nombre']],*p])
for q in ob:
    if q['t']=='parada_bus': lug.append(['Parada de autobús','bus',q['x']+1,q['y']+1])
def puerta(T,m,a): (fx,fy),_=LADO[T['cara']]; return [T['x']+T['px']*(3*m+a)+fx,T['y']+T['py']*(3*m+a)+fy]
lug+=[[n['nombre'],NEG[c]['c'],*puerta(T,m,(3*k)//2)] for n,T,m,k,c in puestos]
lug[1][2:]=min(([q['x']+a,q['y']+d] for q in ed if q['estilo']=='coso' for a,d in((1,1),(1,-1),(-1,0),(1,0)) if not bloque(q['x']+a,q['y']+d)),key=lambda p:(p[0]-65)**2+(p[1]-50)**2)
for l in lug: l[1]={'taller':'tienda','deporte':'belleza'}.get(l[1],l[1])
m.update(etiquetas=et,lugares=lug)
if __name__=='__main__':
    json.dump(NEG,open(AQ+'/datos/negocios.json','w'),ensure_ascii=False,indent=0)
    json.dump(dict(portales=[puerta(T,m,1) for T,m in portales],negocios=[l[1:] for l in lug if l[1] in('comida','salud','moda','super','tienda') and l[0] in CL]*2+[[NEG[c]['c']]+puerta(T,m,1) for n,T,m,k,c in puestos]),open(AQ+'/datos/sitios.json','w'))   # para tools/paseantes.py
    p=AQ+'/../maps/poniente/manzana.json'
    with open(p,'w') as f:
        f.write('{'); pr=True
        for k,v in m.items():
            f.write('' if pr else ',\n'); pr=False; f.write(json.dumps(k)+': ')
            if isinstance(v,list) and v and k not in('entrada_vecinos','origen'): f.write('[\n'+',\n'.join(json.dumps(i,ensure_ascii=False,separators=(',',':')) for i in v)+']')
            else: f.write(json.dumps(v,ensure_ascii=False))
        f.write('}\n')
    print('barrio',W,'x',H,'origen',OX,OY,'|',len(ob),'objetos',len(lu),'luces',len(ed),'fachadas',len(letra),'letras',len(NEG),'negocios',len(sin),'sin sitio',nc,'coches',len(RUT),'rutas',len(portales),'portales',os.path.getsize(p)//1024,'KB')
    # ¿se llega a todas partes desde casa?
    anda=lambda x,y: g(x,y)!='#' and not ley.get(g(x,y),{}).get('solido') and (x,y) not in ocupa
    q=[tuple(MZ.ent['portal'][:2])]; visto=set(q)
    while q:
        a,c=q.pop()
        for d in((a+1,c),(a-1,c),(a,c+1),(a,c-1)):
            if d not in visto and anda(*d): visto.add(d); q.append(d)
    tot=sum(anda(x,y) for y in range(OY,EY) for x in range(OX,EX)); print('a pie se llega al %.1f %%'%(100*len(visto)/tot))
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
    pl.quantize(32,dither=0).save(AQ+'/../art/mapas/manzana.png')
    dr=ImageDraw.Draw(im)
    for q in ob:
        if q['t'] in('naranjo','platano','palmera','cipres'): im.putpixel((q['x']-OX,q['y']-OY),(20,90,30))
        elif q['t'].startswith('coche'): dr.rectangle([q['x']-OX,q['y']-OY-1,q['x']-OX+2,q['y']-OY],fill=(200,60,60))
        elif q['t'].startswith('farola'): im.putpixel((q['x']-OX,q['y']-OY),(255,240,90))
    for l in RUT: dr.line([(a-OX,c-OY) for a,c in l],fill=(90,200,255))
    im.resize((W*2,H*2),0).save('/tmp/barrio.png')
