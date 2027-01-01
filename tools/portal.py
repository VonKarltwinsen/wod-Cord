"""Escribe los mapas interiores del portal 3: plantas, portal, cocheras y azotea. python3 tools/portal.py"""
import json,os,random
from ciudad import cuerpo
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','maps','poniente')
def graba(m):
    with open(f"{D}/{m['id']}.json",'w') as f:
        f.write('{'); pr=True
        for k,v in m.items():
            f.write(('' if pr else ',\n')+json.dumps(k)+': '); pr=False
            if isinstance(v,list) and v and not isinstance(v[0],(int,str)) or k=='celdas': f.write('[\n'+',\n'.join(json.dumps(i,ensure_ascii=False) for i in v)+']')
            else: f.write(json.dumps(v,ensure_ascii=False))
        f.write('}\n')
def o(t,x,y,**k): s=cuerpo(t,k.pop('solido',None)); return dict(t=t,x=x,y=y,**k,**({'solido':s} if s else {}))
def inter(x,y,c,dx=5,dy=-14,**k): return [o('interruptor',x,y,dx=dx,dy=dy,capa='pared',luz=c,toca=k.get('toca',[x,y,1,1])),o('piloto',x,y,dx=dx,dy=dy,capa='pared',brilla=True,si=[{"sin_luz":c}])]
def plafon(x,y,c): return [o('plafon',x,y,si=[{"sin_luz":c}]),o('plafon',x,y,brilla=True,si=[{"luz":c}])]
def luz(x,y,c,t='luz_grande',e=1.0,**k): return dict(t=t,x=x,y=y,color=c,energia=e,**k)
NAV=[{"epoca":"navidad"}]
# --- plantas: todas iguales de obra, cada una con sus trastos ---
NOM=['','Primera planta','Segunda planta','Tercera planta','Cuarta planta','Quinta planta']
IDS=['portal','planta1','rellano','planta3','planta4','planta5','azotea']
TRASTOS={
 1:([o('bici',1,6,dx=-2,solido=[2,1],nombre='Bicicleta',habla='plantas/bici'),o('carrito',13,6,dx=-2,solido=[1,1],nombre='Carro de la compra',habla='plantas/carro'),o('aspidistra',14,6,dx=-2,solido=[1,1])],('puerta_0','puerta_2'),'#dfe2c0',1.1,'fija'),
 2:([o('belen',12,6,dx=-6,solido=[2,1],nombre='Belén',habla='rellano/belen',si=NAV),o('aspidistra',14,6,dx=-2,solido=[1,1],nombre='Aspidistra',habla='rellano/aspidistra'),o('cajas',1,6,solido=[2,1],nombre='Cajas del 3.º 2',habla='rellano/cajas')],('puerta_piso','puerta_vecina'),'#d8e2c0',1.1,'neon'),
 3:([o('cartas_suelo',9,3,dy=2,capa='suelo'),o('cajas',13,6,dx=-4,solido=[2,1])],('puerta_1','puerta_sellada'),'#c0cfe0',.75,'neon'),
 4:([o('paraguero',6,6,dx=0,solido=[1,1]),o('aspidistra',1,6,solido=[1,1]),o('aspidistra',3,6,solido=[1,1])],('puerta_2','puerta_3'),'#ffd9a0',1.1,'fija'),
 5:([o('carrito',1,6,solido=[1,1]),o('bolsas',13,6,dx=-2,solido=[1,1])],('puerta_3','puerta_0'),'#dfe2c0',1.0,'neon')}
for n in range(1,6):
    tr,(pa,pb),c,e,an=TRASTOS[n]
    ob=[o('escalera_sube',1,2,capa='pared',nombre='Subir a la azotea' if n==5 else 'Subir',pasa=[IDS[n+1],'baja'],sonido='escalera',toca=[1,2,3,1]),
        o(pa,4,2,dx=4,capa='pared',nombre=f'{n}.º 1'+(', tu casa' if n==2 else ''),habla='rellano/puerta_a' if n==2 else 'plantas/puerta',toca=[4,2,2,1]),
        o('felpudo',4,3,dx=8,dy=-4,capa='suelo'),
        o('ascensor_limpio',6,2,dx=4,capa='pared',mira='sur',largo=2,nombre='Ascensor',habla='ascensor',toca=[6,2,2,1]),
        o(pb,8,2,dx=14,capa='pared',nombre=f'{n}.º 2',habla={2:'rellano/puerta_b',3:'plantas/vacio'}.get(n,'plantas/puerta'),toca=[8,2,3,1]),
        o('escalera_baja',11,2,dx=6,capa='pared',nombre='Bajar',pasa=[IDS[n-1],'sube'],sonido='escalera',toca=[11,2,3,1]),
        o('extintor',14,2,dx=5,dy=-4,capa='pared')]+inter(14,2,'bloque:escalera',dx=0,dy=-18)+plafon(7,4,'bloque:escalera')+plafon(12,4,'bloque:escalera')+tr
    if n==2: ob.insert(2,o('marca_puerta',4,2,dx=11,dy=-12,capa='pared',si=[{"hecho":"golpes_vividos"}]))
    if n!=3: ob.append(o('felpudo',9,3,dx=2,dy=-4,capa='suelo'))
    lu=[luz(7.3,2.2,c,e=e*1.25,radio=7.0,anim=an,si=[{"luz":"bloque:escalera"}]),luz(12.8,2.0,'#ffb45e','luz_media',.8 if n!=3 else .3,si=[{"luz":"bloque:escalera"}]),luz(2.2,1.5,'#8a90b8','luz_media',.45)]
    if n==2: lu.append(luz(12.7,6.0,'#ffc463','luz_media',.9,anim='vela',si=NAV))
    graba(dict(id=IDS[n],nombre=NOM[n]+', portal 3',planos=['fisico'],barreras=dict(espiritus=7,muertos=4 if n==3 else 6),noche='#1d1f30',dia='#3c3e4c',al_pasar='bloque:escalera',
      celdas=['#'*16]+['#sss#######bbb##']*2+['#'+'r'*14+'#']*4+['#'*16],obra='escalera',techo=3.1,leyenda=dict(r=dict(suelo='marmol',pared='rellano',sala=NOM[n]),s=dict(suelo='marmol',pared='rellano',sala=NOM[n],hueco=True,solido=True,sin_techo=True,sube=1.6),b=dict(suelo='marmol',pared='rellano',sala=NOM[n],hueco=True,solido=True,hondo=1.9)),
      entradas=dict(inicio=[5,3,'abajo'],puerta=[5,3,'abajo'],puerta_b=[9,3,'abajo'],sube=[2,3,'abajo'],baja=[12,3,'abajo'],ascensor=[7,3,'abajo']),entrada_vecinos=[9,3],objetos=ob,luces=lu))
# --- portal: un paso alargado de la calle (norte) al patio (sur), como en los vídeos de carlos. «mira» y «largo», ver systems/vista3d/obra_portal.gd ---
def pared(t,x,y,mira,largo=1,**k):
    """Algo pegado a una pared; x, y: su primera casilla de pared. En las laterales, desde arriba solo asoma el canto."""
    d=dict(t=t,x=x,y=y,capa='pared',mira=mira,**({'largo':largo} if largo>1 else {}))
    if mira=='este': d['dx']=12
    if mira=='oeste': d['dx']=-1
    if mira=='norte': d['dy']=-5
    d.update(k); return d
def focos(ps,c): return [o('foco',x,y,capa='techo',si=[{"sin_luz":c}]) for x,y in ps]+[o('foco',x,y,capa='techo',brilla=True,si=[{"luz":c}]) for x,y in ps]
ESC='bloque:escalera'
cel=['########']*3+['####rrr#']*3+['###rrrr#']+['#rrrrrr#']*3+['####rrr#']*2+['#rrrrrr#']+['#eeeerr#']*2+['########']*2
MARMOL=dict(suelo='marmol',pared='portal'); BLANCO=dict(suelo='marmol',pared='rellano')
graba(dict(id='portal',nombre='Portal 3',planos=['fisico'],barreras=dict(espiritus=7,muertos=6),obra='portal',techo=3.45,reflejos=[dict(t='suelo',r=[1,3,6,12]),dict(t='oeste',x=7,y=9,largo=3,alto=[1.2,2.37],borde=.1)],noche='#22253a',dia='#a5a19a',al_pasar=ESC,celdas=cel,
 leyenda=dict(r=dict(**MARMOL,sala='Portal 3'),e=dict(**MARMOL,sala='Portal 3',sin_techo=True,sube=2.0)),
 entradas=dict(inicio=[5,12,'arriba'],patio=[5,14,'arriba'],calle=[5,3,'abajo'],sube=[4,12,'derecha'],ascensor=[2,9,'arriba'],baja=[1,7,'derecha']),entrada_vecinos=[5,11],
 objetos=[pared('puerta_calle',4,2,'sur',3,dx=2,nombre='Salir a la calle',pasa=['manzana','portal'],toca=[4,2,3,1]),
  pared('armario_lado',3,3,'este',2,dx=11,dy=16,nombre='Armarios de la comunidad',habla='portal/armarios',toca=[3,3,1,2]),
  pared('tablon_laton',1,6,'sur',2,dx=1,dy=-9,nombre='Tablón de avisos',habla='portal/tablon',toca=[1,6,2,1]),
  o('papelera_negra',2,7,dx=3,dy=-9,solido=[1,1],mira='sur',pega=True),
  pared('miel_lado',0,7,'este',nombre='Bajar a las cocheras',pasa=['bajada','portal'],toca=[0,7,1,1]),
  pared('buzones_lado',0,8,'este',2,dy=16,nombre='Buzones',habla='portal/buzones',toca=[0,8,1,2]),
  pared('concha_lado',0,8,'este',2,dy=8),pared('concha_lado',7,7,'oeste'),pared('concha_lado',7,12,'oeste'),
  pared('espejo_lado',7,9,'oeste',3,dy=32,nombre='Espejo',habla='portal/espejo',toca=[7,9,1,3]),
  o('jardinera_arena',6,9,dx=3,dy=0,solido=[1,1],mira='oeste',pega=True),
  pared('ascensor_norte',1,10,'norte',2,nombre='Ascensor',habla='ascensor',toca=[1,10,2,1]),
  pared('miel_lado',0,12,'este',nombre='Cuarto de la limpieza',habla='portal/cuarto',toca=[0,12,1,1]),
  o('escalera_portal',1,14,capa='suelo',solido=[3,2],nombre='Subir',pasa=['planta1','baja'],sonido='escalera',toca=[1,13,3,2]),
  o('planta_alta',4,14,dx=-2,dy=-2,solido=[1,1],pega=True),pared('extintor_norte',4,15,'norte',dx=4),
  pared('puerta_norte',5,15,'norte',2,nombre='Salir al patio',pasa=['manzana','patio'],toca=[5,15,2,1]),
  o('marco_granito',1,9,capa='suelo',largo=6,fondo=3),*inter(1,6,ESC,dx=-7,dy=-10,toca=[1,6,1,1])[:0],
  o('interruptor',3,5,capa='pared',dx=5,dy=-14,luz=ESC,toca=[3,5,1,1]),o('piloto',3,5,capa='pared',dx=5,dy=-14,brilla=True,si=[{"sin_luz":ESC}]),
  *focos([(5,4),(3,8),(5,8),(5,10),(5,12),(5,14)],ESC),
  o('luz_suelo',4,4,dx=0,dy=6,capa='suelo',si=[{"noche":False}]),
  o('arbol',6,6,dx=-3,solido=[1,1],nombre='Árbol de Navidad',habla='portal/arbol',si=NAV),o('luces_arbol',6,6,dx=-3,capa='encima',fotos=2,ritmo=1.5,brilla=True,si=NAV)],
 luces=[luz(5.5,3.6,'#dfe9ff',e=.75,radio=5.0,anim='sol'),luz(6,14.4,'#ffe7b0',e=.8,radio=6.5,anim='sol'),
  luz(3.5,8.4,'#f4ecd2',e=.95,radio=6.0,si=[{"luz":ESC}]),luz(5.5,4.5,'#f4ecd2','luz_media',.7,si=[{"luz":ESC}]),luz(5.5,11,'#f4ecd2',e=.85,si=[{"luz":ESC}]),luz(3,13,'#eef2e6','luz_media',.8,si=[{"luz":ESC}]),
  luz(5.5,13.8,'#ffc98a','luz_media',.45,si=[{"noche":True}]),luz(6.4,6,'#ffb0a0','luz_media',.5,si=NAV)]))
# --- la escalera que baja del portal a las cocheras: cuadrada, alrededor de un hueco, a oscuras hasta que le das al interruptor ---
BAJ='bloque:bajada'
graba(dict(id='bajada',nombre='Escalera de las cocheras',planos=['fisico'],barreras=dict(espiritus=7,muertos=5),obra='escalera',techo=3.45,noche='#14151f',dia='#2c2e38',celdas=['######']*3+['#rrrr#']*2+['#hhhh#']*4+['######']*2,
 leyenda=dict(r=dict(**BLANCO,sala='Escalera de las cocheras'),h=dict(**BLANCO,sala='Escalera de las cocheras',hueco=True,solido=True,hondo=3.7)),
 entradas=dict(inicio=[4,3,'izquierda'],portal=[4,3,'izquierda'],sube=[3,4,'arriba']),entrada_vecinos=[4,3],
 objetos=[pared('miel_lado',5,3,'oeste',nombre='Volver al portal',pasa=['portal','baja'],toca=[5,3,1,1]),pared('ojo_buey',2,2,'sur',dx=-2,dy=-12),
  o('interruptor',4,2,dx=5,dy=-14,capa='pared',luz=BAJ,toca=[4,2,1,1]),o('piloto',4,2,dx=5,dy=-14,capa='pared',brilla=True,si=[{"sin_luz":BAJ}]),
  o('hueco_escalera',1,8,capa='suelo',largo=4,fondo=4,nombre='Bajar a las cocheras',pasa=['cocheras','sube'],sonido='escalera',toca=[1,5,4,1]),*focos([(3,3)],BAJ)],
 luces=[luz(3,4,'#e6f2e4',e=1.2,radio=6.0,si=[{"luz":BAJ}]),luz(3,7,'#ffb877','luz_media',.7,si=[{"luz":BAJ}]),luz(2.5,3.4,'#b9c6e0','luz_media',.35,anim='sol'),luz(4.6,3.6,'#ffe0a8','luz_chica',.35)]))
# --- cocheras ---
W,H=46,26; G=[['#']*W for _ in range(H)]
for y in range(3,H-1):
    for x in range(1,W-1): G[y][x]='h'
for y in range(0,9):
    for x in list(range(16,19))+list(range(30,33)): G[y][x]='#'
ob=[o('ascensor_limpio',6,2,dx=4,capa='pared',nombre='Ascensor del portal 3',habla='ascensor',toca=[6,2,2,1]),o('numero_3',6,1,dx=42,dy=6,capa='pared',brilla=True),
 o('puerta_metal',2,2,dx=2,capa='pared',nombre='Escalera del portal 3',pasa=['bajada','sube'],sonido='escalera',toca=[2,2,2,1]),
 o('puerta_rampa',36,2,capa='pared',dx=0,nombre='Rampa de salida a la calle',pasa=['manzana','rampa'],toca=[36,2,5,1]),
 o('ascensor_limpio',23,2,dx=4,capa='pared',nombre='Ascensor del portal 7',habla='cocheras/otro',toca=[23,2,2,1]),o('numero_7',23,1,dx=42,dy=6,capa='pared'),
 o('trastero',10,2,capa='pared',nombre='Trasteros',habla='cocheras/trastero',toca=[10,2,2,1]),o('trastero',12,2,capa='pared'),o('trastero',14,2,dx=-4,capa='pared'),
 o('pozo',2,24,solido=[3,2],nombre='Pozo tapiado',habla='cocheras/pozo'),o('bici',26,3,solido=[2,1]),o('carrito',34,3,solido=[1,1]),o('cajas',41,24,solido=[2,1]),o('bombona',44,24,dx=-4,solido=[1,1])]
R=random.Random(5); UT=['coche_util_blanco','coche_util_gris','coche_util_rojo','coche_util_azul','coche_berlina_negro','coche_berlina_gris','coche_berlina_verde','coche_mini_azul']
for x0,ys in((2,(9,12,15,18)),(13,(12,15,18,21)),(19,(12,15,18,21)),(30,(12,15,18,21)),(36,(12,15,18,21))):
    for y in ys:
        for k in range(4): ob.append(o('paso_rodada',x0+k,y,dx=0,dy=3,capa='suelo'))
        if R.random()<.62: t=R.choice(UT); ob.append(o(t,x0,y-1,solido=[3 if 'mini' in t else 4,1],**({'espejo':True} if x0 in(19,36) else {})))
        elif R.random()<.5: ob.append(o('mancha',x0+1,y-1,capa='suelo'))
for x in(11,25,42):
    for y in(11,17,23): ob.append(o('pilar',x,y,dx=-2,solido=[1,1]))
lu=[]; 
for i,(x,y) in enumerate(((7,4),(24,5),(38,5),(9,13),(23,13),(34,13),(9,21),(24,21),(38,20))):
    if (x,y)==(9,21): continue
    lu.append(luz(x+1,y,'#d5ecd0','luz_grande',1.25,radio=8.0,anim='neon' if i%3==1 else 'fija',sombra=False,**({} if (x,y)==(24,13) else dict(si=[{"luz":'bloque:cocheras'}]))))      # una se queda siempre encendida
    ob+=plafon(x,y,'bloque:cocheras') if (x,y)!=(24,13) else [o('plafon',x,y,brilla=True)]
ob+=inter(4,2,'bloque:cocheras')+inter(35,2,'bloque:cocheras')
graba(dict(id='cocheras',nombre='Cocheras',planos=['fisico'],barreras=dict(espiritus=6,muertos=4),noche='#171a20',dia='#1b1f26',al_pasar='bloque:cocheras',celdas=[''.join(f) for f in G],leyenda=dict(h=dict(suelo='hormigon',pared='hormigon',sala='Cocheras')),
 entradas=dict(inicio=[7,3,'abajo'],ascensor=[7,3,'abajo'],sube=[3,3,'abajo'],rampa=[38,3,'abajo']),entrada_vecinos=[24,3],objetos=ob,luces=lu))
# --- azotea ---
W=34; cel=[' '*W]*8+['z'*W]*1+['z'*12+'#'*9+'z'*13]*3+['z'*W]*7+['t'*W]*3
ob=[]
for x in range(W): ob.append(o('pretil',x,8,dy=-12,capa='suelo')); ob.append(o('pretil',x,18,dy=6))
ob[0].update(nombre='Asomarse',habla='azotea/vista',toca=[0,7,W,1])
for x in range(W): pass
ob+=[o('puerta_metal',13,11,dx=2,capa='pared',nombre='Escalera',pasa=['planta5','sube'],sonido='escalera',toca=[13,11,2,1]),o('ascensor_limpio',16,11,dx=6,capa='pared',nombre='Ascensor',habla='ascensor',toca=[16,11,3,1]),
 o('ropa_tendida',3,14,solido=[5,1]),o('ropa_tendida',24,11,solido=[5,1],nombre='Ropa tendida',habla='azotea/ropa'),o('ropa_tendida',24,15,solido=[5,1]),
 o('deposito',9,10,dx=-2,solido=[2,1]),o('deposito',5,10,solido=[2,1],nombre='Depósito',habla='azotea/deposito'),o('antena_tele',20,8,solido=[1,1],dx=-6) ,o('antena_tele',2,9,dx=-6,solido=[1,1]),o('antena_tele',31,10,dx=-6,solido=[1,1]),
 o('parabolica',22,9,solido=[1,1]),o('parabolica',32,13,dx=-2,solido=[1,1]),o('claraboya',13,16,solido=[2,1]),o('chimenea',20,16,solido=[1,1]),o('chimenea',1,17,solido=[1,1]),o('extractor',10,17,solido=[1,1]),o('extractor',30,17,solido=[1,1]),
 o('silla',17,16,solido=[1,1],nombre='Silla',habla='azotea/silla'),o('botellas',18,16,capa='suelo')]
ob+=[o('charco',x,y,capa='suelo',si=[{"llueve":True}]) for x,y in((7,16),(22,13),(27,17))]
graba(dict(id='azotea',nombre='Azotea',planos=['fisico'],barreras=dict(espiritus=5,muertos=6),mirador=dict(mapa='manzana',x=94,y=27,altura=13,borde=8,hueco=[-0.2,-0.5,7.8,34.2,60,24]),noche='#5c617a',dia='#ecebe6',alba='#8d7f88',celdas=cel,
 leyenda=dict(z=dict(suelo='rasilla',pared='cal',sala='Azotea',aire=True),t=dict(suelo='teja',pared='cal',orla='alero',solido=True,aire=True)),
 entradas=dict(inicio=[14,12,'abajo'],baja=[14,12,'abajo'],ascensor=[17,12,'abajo']),entrada_vecinos=[14,12],objetos=ob,luces=[luz(15.5,11.5,'#ffc98a',e=1.0,si=[{"noche":True}]),luz(26,6.5,'#ff4f58',e=.7,anim='neon',sombra=False,si=[{"noche":True}])]))
