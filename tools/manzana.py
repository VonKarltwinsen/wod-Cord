"""Escribe maps/poniente/manzana.json: la mancomunidad y las calles que la rodean, con el NORTE ARRIBA y el este a la derecha.
Medidas de datos-cordoba/entorno-bloque.json a unos 0,8 metros por casilla; aspecto, de las fotos de carlos. Lo usa tools/barrio.py: no se ejecuta solo.

  Las fachadas que miran al sur se ven desde arriba; las demás solo en primera persona, pero se declaran igual («cara»).
  Columnas: v ventana, b balcón marrón, z balcón azul, c ciega, k balcón corrido; en «primera», el punto repite la columna."""
import json,os,random
from ciudad import cuerpo
W,H=184,119
BX,BY=39,35                                     # esquina noroeste de la mancomunidad (102 x 60 casillas)
G=[['a']*W for _ in range(H)]
def r(x,y,w,h,c):
    for j in range(y,y+h):
        for i in range(x,x+w):
            if 0<=i<W and 0<=j<H: G[j][i]=c
ob=[]; lu=[]; ed=[]; R=random.Random(1927)
def o(t,x,y,**k):
    d=dict(t=t,x=x,y=y); d.update(k); s=cuerpo(t,k.get('solido'))
    if s: d['solido']=s
    ob.append(d); return d
def luz(x,y,c='#ffb765',t='luz_grande',e=1.0,**k): lu.append(dict(t=t,x=round(x,2),y=round(y,2),color=c,energia=e,sombra=False,**k))
NOCHE=[{"noche":True}]
# --- calzadas y aceras ---
r(27,0,5,H,'q'); r(24,0,3,H,'p'); r(32,0,3,H,'p')                        # Bocanegra, sentido único
r(148,0,8,H,'q'); r(145,0,3,H,'p'); r(156,0,6,H,'p'); r(162,0,6,H,'i')   # Lagartijo: en línea al oeste, en batería al este
r(32,20,116,8,'q'); r(39,17,102,3,'p'); r(39,28,102,3,'p')               # Rafael Pérez de Guzmán
for x in(32,145):                                                        # esquinas con la acera ensanchada
    for y in(17,28): r(x,y-3 if y==17 else y,3,6,'a')
r(35,17,4,3,'a'); r(35,28,4,3,'a'); r(141,17,4,3,'a'); r(141,28,4,3,'a')
for x in(24,32,145): r(x,98,3,6,'a')
r(24,13,3,6,'a'); r(24,30,3,6,'a'); r(156,98,6,6,'a'); r(156,11,6,5,'a'); r(145,10,3,4,'a')
r(36,20,3,8,'z'); r(141,20,3,8,'z'); r(27,31,5,3,'y'); r(27,99,5,4,'y'); r(148,11,8,3,'y'); r(148,99,8,4,'y')
# --- centro de mayores, al otro lado de tu calle ---
r(BX,0,100,14,'m')                              # de oeste a este: ventanas estrechas, entrada, portones de lamas, la reja del cartel y el muro liso con su franja
ed.append(dict(x=BX,y=13,modulos=33,plantas=0,estilo='albero',semilla=1,bajos=[[f"mayores{3 if k<16 else 2 if k==16 else 4 if k<21 else 5 if k==21 else 1 if k==28 else 0}",0] for k in range(33)]))
r(BX+99,0,1,14,'a')
# --- la mancomunidad ---
r(BX,BY,102,60,'t'); r(BX,BY+1,102,1,'u'); r(BX,BY+45,102,1,'u'); r(BX+5,BY+2,1,43,'v'); r(BX+96,BY+2,1,43,'v')
r(BX+12,39,78,13,'X'); r(BX,82,102,13,'X'); r(BX+12,52,78,26,'b')
VX,VW=BX+24,9                                   # los dos pasos con verja, uno frente a otro, bajo el edificio
r(VX,BY,VW,17,'P'); r(VX,78,VW,17,'P')
def L(n,k,h=None): return [[n,i]+([h] if h else []) for i in range(k)]
P=[['portal0',0]]; OJ=[['ojo',0]]; RE=[['rejilla',0]]; PI=[['piedra',0]]
def C(v): return [[f'cerrado{v}',0]]
def E(v,h): return [['escaparate',v,h]]
def casa(x,y,cara,est,sem,bajos,col,pri='',plantas=5):
    d=dict(x=x,y=y,modulos=len(bajos),plantas=plantas,estilo=est,semilla=sem,bajos=bajos,columnas=col)
    if cara!='sur': d['cara']=cara
    if pri: d['primera']=pri
    ed.append(d)
T=[17.3,21.5]
norte=L('cafe',3,[7,21.5])+[['portal1',0]]+L('agencia',6,[8.5,19.5])+[['portal3',0]]+OJ+C(2)+E(4,T)+L('rejas',2,[18,24])+[['portal5',0]]+OJ+L('clinica',2,[9,20])+[['portal7',0]]+L('fisio',2,[9,21])
casa(BX+101,BY,'norte','albero',2,norte,'bvvvbvbvbbvvvbvvvbvbvbv','kv.vkkkkkkv..v..v.kk...')
casa(BX+23,BY,'norte','albero',5,L('tinta',2,[17,23])+[['portal9',0],['garaje',0]]+L('zapatos',4,T),'vzvvzbvz','.v....kk')
casa(BX+101,94,'este','albero',3,L('zapateria',4,T)+[['garaje',0]]+PI+RE+P+PI+OJ+C(2)+[['mural',0]]+PI+P+L('bar',3,[7,.5])+L('cafe',3,[7,21.5]),'vbvzvbvvzvbvvbvzbvbv','..k..............kkk')
casa(BX,BY,'oeste','albero',4,[['zapatos',2,T],['zapatos',3,T]]+C(2)+OJ+P+L('toldoverde',2,T)+RE+E(4,T)+P+OJ+C(0)+E(0,T)+RE+P+OJ+C(2)+L('ropa',3,T),'bvvzvbvbvzvvbvzvbvvb','kk...............kkk')
casa(BX,94,'sur','albero',6,L('ropa',3,T)+PI+L('farmacia',2,[9,22])+P+RE,'bvzvbvvb','kk......')
casa(VX+VW,94,'sur','albero',7,E(0,T)+P+OJ+C(0)+L('granate',2,[7,23])+P+RE+OJ+C(2)+E(4,T)+P+C(0)+OJ+RE+L('arcos',2,T)+[['cierre',0],['cierre',1]]+P+PI+L('ovalos',2,T),'bvzvbvvbvzvbvvbvzvbvvbv','.k....kk...........kk..')
pat=lambda n,pt:[[f'patio_p{pt[i]}',0] if i in pt else [['patio_l0','patio_v0','patio_l1','patio_v1'][(i*3+n)%4],0] for i in range(n)]
casa(BX+12,51,'sur','albero',8,pat(4,{1:9}),'zvbv'); casa(VX+VW,51,'sur','albero',9,pat(19,{2:7,6:5,12:3,18:1}),'bvvzvbvvvbvzvvvbvvv')
casa(BX+89,78,'norte','albero',10,pat(19,{4:0,12:0}),'bvvbvzvb'); casa(VX-1,78,'norte','albero',11,pat(4,{2:0}),'vbvv')
# --- bloque del otro lado del callejón ---
r(BX,107,102,12,'o'); r(BX,108,102,1,'O')
casa(BX+101,107,'norte','oscuro',5,C(2)+L('toldoverde',2,T)+P+E(0,T)+C(0)+L('magenta',2,T)+L('luminosa',2,T)+P+C(1)+[['rejabaja1',0]]+P+E(1,T)+[['rejabaja1',0]]+C(0)+P+E(4,T)+[['rejabaja1',0]]+C(2)+E(0,T)+P+[['rejabaja1',0]]*2+C(0)+E(2,T)+P+C(1)+[['rejabaja1',0]]+RE+P+E(3,[8,24])+E(3,[8,24]),'bvbvvbvc')
casa(BX+101,118,'este','oscuro',6,L('muevete',2,[9,21])+L('toldoverde',2,T),'bvbv','kkkk')
# --- acera este de Lagartijo: ladrillo naranja en entrantes y salientes ---
r(168,24,16,H-24,'n'); r(169,26,15,1,'N'); r(162,22,22,2,'i')
RJ=[['rejabaja0',0]]
for k,(y,b,c) in enumerate(((24,L('turquesa',4,T),'cbvb'),(42,L('oficina',3,[9,19])+P,'bvbc'),(60,L('granate',2,[7,23.5])+P+RJ,'bvcb'),(78,RJ+C(1)+P+RJ,'vbcb'),(96,C(1)+E(4,T)+P+RJ,'bvcb'))):
    casa(168,y,'oeste','naranja',20+k,b,c,plantas=6)
    r(168,y+12,3,6,'i'); casa(171,y+12,'oeste','naranja',30+k,RJ+(P if k%2 else RJ),'cb',plantas=6)
casa(183,24,'norte','naranja',41,RJ*2+P+RJ+[['turquesa',0,T]],'vbvbc',plantas=6)
# --- jardín de la esquina noreste ---
r(164,0,20,22,'g'); r(168,8,16,3,'j'); r(174,0,3,22,'j'); r(162,0,2,22,'i')
# --- centro comercial y plaza ---
r(0,0,21,94,'c'); r(2,4,17,80,'e')
for y in range(9,84,6): r(2,y,17,1,'c')
r(10,4,2,80,'c')
for k in range(5): r(0,89+k,21,1,'56789'[k])
r(0,94,21,25,'l'); r(3,99,15,14,'j')
# --- callejón y patio ---
r(BX,95,102,12,'l'); r(BX,99,102,4,'j'); r(35,95,4,12,'l'); r(141,95,4,12,'l')
# patio, del vídeo y de la foto aérea: a la entrada, la fuente y la pérgola; dos rectángulos de juegos entre jardineras; la plaza; y las piscinas tras su murete
r(BX+12,55,78,1,'B'); r(91,56,1,20,'B')
for y in(57,67): r(74,y,9,8,'s')
r(74,56,9,1,'J'); r(74,65,9,2,'J'); r(74,75,9,1,'J'); r(83,58,1,6,'J'); r(83,68,1,6,'J'); r(54,57,3,2,'J'); r(54,71,3,3,'J'); r(53,64,2,2,'J'); r(61,73,3,2,'J')
r(95,56,28,20,'M'); r(96,57,26,18,'g'); r(95,64,1,3,'l'); r(96,64,3,3,'l'); r(98,59,22,14,'l'); r(100,60,18,6,'w'); r(106,66,12,6,'w'); r(99,68,5,4,'w')
ley={
 'a':dict(suelo='acera',orla='bordillo'),'i':dict(suelo='rosa',orla='bordillo'),'l':dict(suelo='losa',orla='bordillo'),'j':dict(suelo='rojizo',orla='bordillo'),'b':dict(suelo='patio'),
 'q':dict(suelo='asfalto',calzada=True),'p':dict(suelo='adoquin',calzada=True),'z':dict(suelo='cebra',calzada=True),'y':dict(suelo='cebra_v',calzada=True),
 'g':dict(suelo='cesped',orla='bordillo'),'s':dict(suelo='pista'),'P':dict(suelo='porche',cubierto=13),'B':dict(suelo='franja'),'M':dict(suelo='murete',solido=True,alto=1.1),'J':dict(suelo='jardin',orla='poyete',solido=True,alto=.95,seto=.45),'d':dict(suelo='albero'),'w':dict(suelo='agua',orla='orilla',solido=True),'V':dict(suelo='patio',solido=True),
 'h':dict(suelo='hierba'),'f':dict(suelo='balasto',solido=True),'~':dict(suelo='hierba',solido=True)}
ALB=dict(estilo='albero',plantas=5,bajos=['patio_l0','patio_v0','patio_l0']); OSC=dict(estilo='oscuro',plantas=5,bajos=['rejabaja1','cerrado0','rejabaja1']); NAR=dict(estilo='naranja',plantas=6,bajos=['rejabaja0','rejabaja0','cerrado1'])
for l,s,a,b in(('t','teja','alero',ALB),('u','caballete','alero',ALB),('v','caballete_v','alero',ALB),('X','negro',None,ALB),('o','teja','alero',OSC),('O','caballete','alero',OSC),('n','teja','alero',NAR),('N','caballete','alero',NAR),
               ('m','cubierta',None,dict(estilo='albero',plantas=0,bajos=['mayores0'])),('c','cubierta',None,dict(muro='centro')),('e','placas',None,dict(muro='centro'))):
    ley[l]=dict(suelo=s,solido=True,bloque=b); ley[l].update(dict(orla=a) if a else {})
for k in range(5): ley['56789'[k]]=dict(suelo=f'centro{k}',solido=True,bloque=dict(muro='centro'))
# --- entradas y puertas ---
px=lambda k: BX+99-3*k                          # casilla más al oeste del módulo k de tu calle
PX={1:px(3),3:px(10),5:px(16),7:px(20),9:BX+15}
ent=dict(inicio=[PX[3]+1,34,'arriba'],portal=[PX[3]+1,34,'arriba'],patio=[PX[3]+1,52,'abajo'],rampa=[BX+13,34,'arriba'])
pas={f'p{n}':[PX[n]+1,34] for n in(1,5,7,9)}; pas.update({f'patio_{n}':[PX[n]+1,52] for n in(5,7,9)})
pas.update(bar=[141,45],lagartijo=[142,116],lagartijo_n=[142,2],bocanegra=[37,116],bocanegra_n=[36,2],zoco=[1,104],callejon_a=[BX+102-3*4+1,106],callejon_b=[BX+102-3*18+1,106],callejon_c=[BX+102-3*28+1,106],patio_s=[90,77],lagartijo_e=[165,116])
for k,v in pas.items(): ent[k]=v+['abajo']
def puerta(n,**k): o('porche',PX[n],35,capa='suelo'); o(f'numero_{n}',PX[n],35,dx=32,dy=-4,capa='suelo',toca=[PX[n],35,3,1],**k)
puerta(3,pasa=['portal','calle'],nombre='Portal 3, tu casa')
for n in(1,5,7,9): puerta(n,nombre=f'Portal {n}',habla='calle/otro_portal')
for n in(1,3,5,7,9): o('aplique',PX[n]+1,51,dx=900,capa='techo',toca=[PX[n],51,3,1],**(dict(pasa=['portal','patio'],nombre='Entrar al portal 3') if n==3 else dict(nombre=f'Portal {n}',habla='calle/otro_portal')))
o('rampa',BX+12,35,capa='suelo',pasa=['cocheras','rampa'],nombre='Rampa de las cocheras',toca=[BX+12,35,3,1])
# locales de tu calle: desde arriba solo asoman las marquesinas
def local(t,k,n,nombre,habla='calle/cerrado',c=None,base=None):
    x=(base if base is not None else px(k+n-1)); o('marq_'+t,x,35,dy=-9,capa='suelo',nombre=nombre,habla=habla,toca=[x,35,3*n,1])
    if c: luz(x+1.5*n,33.9,c,'luz_grande' if n>2 else 'luz_media',.75,si=NOCHE)
local('cafe',0,3,'Pastelería Rochel','calle/cafe','#ffc07a'); local('agencia',4,6,'Carsify y Win Innovación','calle/agencia','#a8dce4'); local('clinica',18,2,'Consulta maxilofacial','calle/dentista'); local('fisio',22,2,'Areté Fisioterapia','calle/fisio','#9fe0d4')
local('tinta',0,2,'Mesana, psicología','calle/tinta','#b070e0',VX-6); local('zapatos',0,4,'Kiddoz, calzado infantil','calle/zapatos','#ffe0a0',BX)
def toca(x,y,w,h,nombre,habla): o('aplique',x,y,dx=900,capa='techo',si=[{"noche":True},{"noche":False}],nombre=nombre,habla=habla,toca=[x,y,w,h])
SUR=[(BX,3,'Clan Lui Outlet','calle/cerrado'),(BX+12,2,'Farmacia','calle/farmacia'),(VX+VW+12,2,'Bar','calle/anden')]
for x,n,a,b in SUR: o('aplique',x+1,94,dx=8,dy=-34,capa='pared',nombre=a,habla=b,toca=[x,94,3*n,1])
o('aplique',140,45,capa='techo',dx=6,nombre='Bar El Cortijo',habla='calle/bar',toca=[140,44,1,9]); luz(142,47.5,'#ff9a5e','luz_grande',.95,si=NOCHE); luz(142,39,'#ffc07a','luz_grande',.8,si=NOCHE); luz(142,89,'#f2f4ff','luz_grande',1.5,si=NOCHE); luz(142,84,'#f2f4ff','luz_grande',1.3,si=NOCHE); luz(138,96.5,'#f2f4ff','luz_grande',1.2,si=NOCHE); luz(127,96.5,'#8fa8ff','luz_media',.7,si=NOCHE); luz(128,105.5,'#ff7ac0','luz_grande',.8,si=NOCHE); luz(122,105.5,'#f6f2e6','luz_grande',1.1,si=NOCHE)
o('aplique',140,94,capa='techo',dx=900,si=[{"noche":True},{"noche":False}],nombre='Zapatería',habla='calle/zapatos',toca=[140,83,1,12])
luz(BX+4.5,96,'#ffe2b0','luz_grande',.7,si=NOCHE); o('cruz_farmacia',BX+12,94,dx=40,dy=-36,capa='pared',fotos=3,ritmo=2,brilla=True); luz(BX+15,96,'#5fe08a','luz_grande',.85,si=NOCHE); luz(VX+VW+15,96,'#ff9a7a','luz_media',.8,si=NOCHE)
o('aplique',168,30,capa='techo',dx=-4,nombre='Cerca de ti',habla='calle/merceria',toca=[168,24,1,12]); luz(166.5,30,'#bff0e8','luz_grande',.6,si=NOCHE); luz(166.5,47,'#a8c4ff','luz_media',.5,si=NOCHE); luz(166.5,63,'#ffb0a0','luz_media',.7,si=NOCHE)
o('rotulo_centro',6,92,dy=-40,capa='pared',brilla=True,si=NOCHE); o('rotulo_centro',6,92,dy=-40,capa='pared',nombre='Centro comercial',habla='calle/centro',toca=[4,93,12,1]); luz(10.5,95,'#ffe0a0','luz_grande',.8,si=NOCHE)
# --- verjas y pasos ---
for y in(35,94):
    o('verja',VX,y,solido=[VW,1],nombre='Abrir la verja con tu llave',cruza=True)
for y in(37,41,46,51,78,83,88,92):
    o('pergola',VX,y,capa='techo',**(dict(extremo=True) if y in(37,51,78,92) else {}))
    for x in(VX,VX+4,VX+8): o('pilar',x,y,dx=1,solido=[1,1])
for y in(44,86): luz(VX+4.5,y,'#ffc98a','luz_media',.6,si=NOCHE)
# --- farolas ---
def farola(x,y,espejo=False):
    o('farola',x,y,dx=0 if not espejo else -14,solido=[1,1],**({'espejo':True} if espejo else {}))
    o('farola_luz',x,y,dx=19 if not espejo else -12,dy=-87,capa='encima',brilla=True,si=NOCHE); luz(x+(1.5 if not espejo else -.3),y-.4,t='luz_farola',e=1.35,si=NOCHE,alto=5.42)
for x in(47,62,72,86,101,115,133): farola(x,31)
for x in(50,68,92,106,126): farola(x,16)
for x in(46,60,76,92,108,124,137): farola(x,97)
for y in(6,38,52,66,80,92,110): farola(144,y)
for y in(20,34,50,66,82,106): farola(163,y,True)
for y in(8,40,54,68,82,94,112): farola(35,y,True)
for y in(18,46,62,78): farola(22,y)
# --- coches aparcados ---
UT=['coche_util_blanco','coche_util_gris','coche_util_rojo','coche_util_azul','coche_berlina_negro','coche_berlina_gris','coche_berlina_verde','coche_mini_blanco','coche_mini_azul']
LARGO=dict(mini=3,util=4,berlina=5,furgon=5,camper=6,picasso=4)
def coche(t,x,y,esp=False): n=LARGO[t.split('_')[1]]; o(t,x,y,solido=[n,1],**({'espejo':True} if esp else {})); return n
def a_lo_largo(t,x,y,norte): n=LARGO[t.split('_')[1]]; o(t+('_n' if norte else '_s'),x,y,dx=9 if 'camper' not in t else 6,solido=[3,n if n<5 else n-1]); return n
def fila(y,x,hasta,esp,hueco,evita=(),fijos=()):
    fijos=dict(fijos)
    while x<hasta-4:
        q=next((b for a,b in evita if a<=x+4 and x<=b),None)
        if x in fijos: x+=coche(fijos.pop(x),x,y,esp)+1; continue
        if fijos and x+5>min(fijos): x=min(fijos); continue
        if q is not None: x=q+1; continue
        if R.random()<hueco: x+=4; continue
        x+=coche(R.choice(UT),x,y,esp if R.random()<.8 else not esp)+1
pic=PX[5]-1                                      # el coche del protagonista, junto al portal 5, como en la foto
fila(29,40,141,True,.14,[(VX-1,VX+VW),(BX+11,BX+15),(pic,pic+4)],{PX[7]-4:'coche_camper_blanco',PX[1]-1:'coche_mini_blanco',PX[7]+5:'coche_furgon_blanco',PX[1]-7:'coche_util_azul',PX[3]-1:'coche_berlina_gris'})
o('coche_picasso_celeste',pic,29,solido=[4,1],espejo=True,nombre='Tu coche',habla='calle/coche')
o('cubeta',VX+VW+1,29,solido=[4,1],nombre='Cubeta de obra',habla='calle/cubeta')
fila(18,40,140,False,.2,(),{44:'coche_furgon_blanco'})
def columna(x,y,hasta,norte,hueco,evita=()):
    y+=4
    while y<hasta:
        if any(a<=y and y-5<=b for a,b in evita) or R.random()<hueco: y+=1 if any(a<=y and y-5<=b for a,b in evita) else 4; continue
        y+=a_lo_largo(R.choice(UT),x,y,norte)+1
columna(145,1,116,False,.12,[(8,14),(13,34),(97,104)]); columna(24,1,116,False,.2,[(12,20),(29,36),(97,104)]); columna(32,1,116,False,.14,[(13,34),(97,104)])
for y in range(4,116,3):
    if 9<=y<=16 or 97<=y<=104 or R.random()<.16: continue
    coche(R.choice([t for t in UT]),156 if R.random()<.5 else 157,y,R.random()<.25)
o('moto',143,30,solido=[2,1]); o('moto',36,97,solido=[2,1])
# --- árboles: naranjos en todas partes ---
def naranjo(x,y): o('naranjo',x,y,dx=-11,solido=[1,1])
for x in range(44,141,8):
    if not VX-2<x<VX+VW+1: naranjo(x,98); naranjo(x+4,104)
for y in range(3,116,7):
    if not(12<y<33 or 95<y<106): naranjo(143,y); naranjo(34,y)
    if not(9<y<24 or 96<y<105): naranjo(163,y+2)
    if not(9<y<20 or 28<y<37 or 92<y<105): naranjo(23,y+3)
for x,y in((167,4),(171,6),(179,3),(182,7),(168,14),(172,18),(179,13),(182,18),(4,97),(16,97),(4,115),(16,115)): naranjo(x,y)
for x in list(range(166,173,2))+list(range(178,183,2)):
    for y in(12,21): o('seto',x,y,solido=[2,1])
for x,y in((141,33),(163,50),(163,72),(142,68),(37,58),(60,101),(112,104),(166,10),(34,85),(164,88)): o('naranjas',x,y,capa='suelo')
# --- detalles de calle ---
o('papelera',PX[3]-3,31,solido=[1,1],nombre='Papelera',habla='calle/papelera'); o('papelera',70,97,solido=[1,1]); o('papelera',141,31,solido=[1,1]); o('papelera',163,38,solido=[1,1])
for i,x in enumerate((164,167,170)): o('contenedor_gris',x,23,dx=-4,solido=[2,1],nombre='Contenedores',habla='calle/contenedor')
for i,c in enumerate(('verde','azul','amarillo')): o('contenedor_'+c,39+i*3,31,dx=-4,solido=[2,1],nombre='Contenedores',habla='calle/contenedor')
o('bolsas',172,23,dx=4,solido=[1,1])
for x,y in((147,29),(147,31),(147,17),(147,15),(33,31),(33,29)): o('bolardo_gris',x,y,dx=5,dy=-4,solido=[1,1])
for y in(97,100,103): o('bolardo',39,y,dx=4,dy=-4,solido=[1,1]); o('bolardo',140,y,dx=4,dy=-4,solido=[1,1])
o('senal_peatones',145,31,solido=[1,1]); o('senal_ceda',147,27,dx=0,solido=[1,1]) if G[27][147]!='q' else None; o('senal_peatones',35,30,solido=[1,1]); o('senal_prohibido',140,106,solido=[1,1]); o('senal_parking',59,31,solido=[1,1])
for x,y in((70,24),(112,21),(133,25),(29,50),(152,60),(152,88),(58,101)): o('alcantarilla',x,y,capa='suelo')
for x in range(41,140,4): o('paso_rodada',x,23,dy=1,capa='suelo')
for y in range(0,118,3):
    if not(8<y<30 or 97<y<104): o('raya_v',151,y,dx=14,capa='suelo')
for x,y in((PX[5]+5,33),(51,33),(72,15),(57,97),(103,106),(132,97),(142,60),(36,70),(165,40),(88,74),(60,70),(118,77),(8,104)): o('hojas',x,y,capa='suelo')
for x,y in((56,25),(83,21),(104,26),(128,22),(70,103),(118,100),(152,40),(29,66),(90,75),(PX[3]+4,33),(11,110),(165,66),(58,55)): o('charco',x,y,capa='suelo',si=[{"llueve":True}])
# terrazas
for y in(37,42,48): o('mesa_bar',142,y,dx=-2,solido=[2,1],nombre='Terraza',habla='calle/terraza')
o('mesa_bar',138,32,dx=0,solido=[2,1],nombre='Terraza',habla='calle/terraza'); o('pizarra',141,46,dx=-1,dy=2,solido=[1,1],nombre='Pizarra',habla='calle/pizarra')
for x in(76,80,84): o('mesa_bar',x,96,solido=[2,1]); 
for x in(48,52): o('mesa_bar',x,105,solido=[2,1]); o('sombrilla',x+2,105,dx=2,solido=[1,1])
# --- patio ---
o('fuente_patio',65,67,solido=[4,2],nombre='Fuente',habla='patio/fuente'); o('chorro',65,67,dx=15,dy=-11,capa='encima',fotos=2,ritmo=5)
o('pergola_curva',56,63,cierra=[[0,-1],[0,0],[1,-2],[2,-3],[2,-2],[3,-3],[3,-2],[4,-2],[5,-1],[5,0]],nombre='Banco de la pérgola',habla='patio/banco')      # en arco: casillas sueltas, respecto a la suya
o('torre_juegos',76,60,solido=[4,2],nombre='Juegos',habla='patio/columpio'); o('balancin',80,63,solido=[2,1]); o('tobogan',76,71,solido=[3,1]); o('caballito',81,70,solido=[1,1]); o('columpio',76,74,solido=[4,1],nombre='Columpios',habla='patio/columpio')
o('puerta_piscina',95,66,solido=[1,3],nombre='Puerta de la piscina, cerrada',habla='patio/piscina')
def asiento(x,y,mira,**k): o({'sur':'banco_hierro','norte':'banco_hierro_norte'}.get(mira,'banco_hierro_lado'),x,y,mira=mira,solido=[1,2] if mira in('este','oeste') else [2,1],nombre='Banco',habla='patio/banco',**k)
for y in(60,63,70,74): asiento(94,y,'oeste')
for x in(99,106,113,119): asiento(x,55,'norte')
for y in(61,72): asiento(84,y,'este')
asiento(60,76,'norte')
for x,y in((94,57),(104,55),(84,65),(59,76)): o('papelera_poste',x,y,solido=[1,1],nombre='Papelera',habla='calle/papelera')
for x,y in((92,62),(92,71),(85,57),(85,75),(73,62),(73,71),(60,59),(58,69),(97,55),(117,55)): o('farola_antigua',x,y,solido=[1,1]); o('farol_luz',x,y,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y-.6,'#ffdca0','luz_farola',.9,si=NOCHE,alto=3.4)
for x,y in((97,59),(97,62),(97,70),(97,73),(121,61)): o('podado',x,y,dx=-12,solido=[1,1])
for x,y in((119,58),(121,73),(64,56)): o('arbol_oscuro',x,y,dx=-18,solido=[1,1])
for x,y in((109,58),(111,58)): o('cipres',x,y,solido=[1,1])
o('palmera',119,71,dx=-20,solido=[1,1]); o('arbusto_bola',58,58,dx=-6,solido=[1,1])
o('ducha',104,66,solido=[1,1]); o('hamaca',108,74,solido=[2,1]); o('hamaca',112,74,solido=[2,1])
luz(109,63,'#49c7c0','luz_farola',.95,si=NOCHE); luz(112,69,'#49c7c0','luz_media',.9,si=NOCHE); luz(101.5,70,'#4f8fe0','luz_media',.9,si=NOCHE)
def globo(x,y,mira): o('globo_pared',x,y,dx=3,mira=mira,capa='techo' if mira!='sur' else 'normal',dy=-30 if mira=='sur' else 0); o('globo_luz',x,y,dx=3,dy=-30 if mira=='sur' else 0,mira=mira,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y+.6,'#ffe2a6','luz_media',.8,si=NOCHE)
for n in(1,3,5,7,9): globo(PX[n]-1,52,'sur')
for x in(85,115): globo(x,52,'sur')
for x in(58,88,112): globo(x,77,'norte')
for y in(58,72): globo(128,y,'oeste'); globo(51,y,'este')
o('gato',86,76,solido=[1,1],fotos=2,ritmo=1,nombre='Gato',habla='patio/gato')
for n in PX: luz(PX[n]+1.5,34.2,'#ffe2a6','luz_media',.75,si=NOCHE); luz(PX[n]+1.5,52.3,'#ffe2a6','luz_media',.75,si=NOCHE)
# --- plaza ---
o('abeto',9,107,dx=-10,solido=[3,2],si=[{"epoca":"navidad"}],nombre='Árbol de la plaza',habla='calle/abeto'); o('abeto_luces',9,107,dx=-10,capa='encima',fotos=2,ritmo=1.2,brilla=True,si=[{"epoca":"navidad"}]); luz(10.5,104,'#ffcf8a','luz_grande',1.1,si=[{"epoca":"navidad"}]); luz(10.5,107,'#ff9a7a','luz_media',.7,si=[{"epoca":"navidad"}])
o('kiosco',17,112,solido=[3,2],nombre='Quiosco',habla='calle/quiosco')
for x,y in((5,100),(13,100),(5,113),(12,113)): o('banco',x,y,solido=[2,1],nombre='Banco',habla='patio/banco')
for x,y in((170,10),(178,10),(178,20)): o('banco',x,y,solido=[2,1],nombre='Banco',habla='patio/banco')
for x,y in((2,106),(19,101),(10,116),(173,12),(177,2)): o('farola_globos',x,y,dx=-5,solido=[1,1]); o('globos_luz',x,y,dx=-5,dy=-44,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y-.8,'#ffdca0','luz_farola',.95,si=NOCHE)
o('antena_torre',13,20,capa='techo'); o('baliza',14,14,dx=7,dy=-5,capa='techo',brilla=True,si=NOCHE); luz(14.6,14,'#ff4a3a','luz_media',.8,si=NOCHE,anim='vela')
# --- cubiertas ---
for x,y in((42,44),(47,70),(132,48),(137,66),(70,37),(98,37),(120,81),(56,80),(90,81),(172,40),(178,62),(174,86),(60,112),(96,114),(126,111)): o('chimenea',x,y,capa='pared')
for x,y in((44,57),(134,74),(84,38),(122,37),(74,80),(106,81),(178,34),(173,70),(80,113),(112,112)): o('antena_tele',x,y,capa='pared')
for x,y in((49,50),(130,58),(110,37),(46,82),(176,52),(70,114)): o('parabolica',x,y,capa='pared')
for x in(46,58,70,86,98,114,128): o('claraboya',x,5,capa='pared')
# --- cierres del mapa ---
def cierra(x0,x1,y):
    x=x0
    while x<=x1: o('valla',x,y,solido=[3,1],nombre='Vallas',habla='calle/valla'); x+=3
cierra(21,36,0); cierra(21,36,118); cierra(139,181,0); cierra(141,165,118); cierra(0,20,118)
for y in range(0,24,3): o('valla_lado',183,y+2,solido=[1,3],nombre='Vallas',habla='calle/valla')
for y in range(94,118,3): o('valla_lado',0,y+2,solido=[1,3],nombre='Vallas',habla='calle/valla')
zon=[dict(r=[VX,78,VW,17],nombre='Verja del callejón'),dict(r=[VX,35,VW,17],nombre='Verja de la calle'),dict(r=[BX+12,52,78,26],nombre='Patio de la comunidad'),dict(r=[BX,95,102,12],nombre='El callejón'),
 dict(r=[0,94,21,25],nombre='Plaza del Zoco'),dict(r=[164,0,20,22],nombre='Jardín de la esquina'),dict(r=[141,0,43,H],nombre='Avenida Lagartijo'),dict(r=[21,0,18,H],nombre='Calle Bocanegra'),dict(r=[BX,14,102,21],nombre='Rafael Pérez de Guzmán')]
RUTAS=[[[150,-5],[150,124]],[[154,124],[154,-5]],[[29.5,-5],[29.5,124]],[[29.5,-5],[29.5,25.8],[150,25.8],[150,124]],[[154,124],[154,21.8],[29.5,21.8],[29.5,124]]]
m=dict(id='manzana',vecindario=['a','q','t','n','o','t','n'],nombre='Tu manzana',planos=['fisico'],barreras=dict(espiritus=7,muertos=7),exterior=True,noche='#3f4462',dia='#f2f0ea',alba='#8d7f88',
 celdas=[''.join(f) for f in G],leyenda=ley,zonas=zon,entradas=ent,entrada_vecinos=[PX[3]+1,34],edificios=ed,
 trafico=dict(rutas=RUTAS,cada=6,coches=['coche_util_gris','coche_util_rojo','coche_berlina_negro','coche_util_azul','coche_furgon_blanco','coche_berlina_verde','coche_mini_blanco']),objetos=ob,luces=lu)
if __name__=='__main__':
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','maps','poniente','manzana.json')
    with open(p,'w') as f:
        f.write('{'); pr=True
        for k,v in m.items():
            f.write('' if pr else ',\n'); pr=False; f.write(json.dumps(k)+': ')
            if isinstance(v,list) and v and k!='entrada_vecinos': f.write('[\n'+',\n'.join(json.dumps(i,ensure_ascii=False) for i in v)+']')
            else: f.write(json.dumps(v,ensure_ascii=False))
        f.write('}\n')
    print('manzana',W,'x',H,len(ob),'objetos',len(lu),'luces'); print('portales',PX,'verja',VX,'coche',pic); print([(e['x'],e['y'],e.get('cara','sur'),e['modulos']) for e in ed])
