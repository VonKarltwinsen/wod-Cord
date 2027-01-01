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
r(BX,0,100,14,'m')
ed.append(dict(x=BX,y=13,modulos=33,plantas=0,estilo='albero',semilla=1,bajos=[['mayores2' if k in(6,26) else ('mayores1' if k in(13,20) else 'mayores0'),0] for k in range(33)]))
r(BX+99,0,1,14,'a')
# --- la mancomunidad ---
r(BX,BY,102,60,'t'); r(BX,BY+1,102,1,'u'); r(BX,BY+45,102,1,'u'); r(BX+5,BY+2,1,43,'v'); r(BX+96,BY+2,1,43,'v')
r(BX+12,39,78,13,'X'); r(BX,82,102,13,'X'); r(BX+12,52,78,26,'b')
VX=BX+24                                        # los dos pasos con verja, uno frente a otro
r(VX,BY,6,17,'b'); r(VX,78,6,17,'b')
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
norte=L('cafe',3,[7,21.5])+[['portal1',0]]+L('agencia',6,[8.5,19.5])+[['portal3',0]]+OJ+C(2)+E(4,T)+L('rejas',2,[18,24])+[['portal5',0]]+OJ+L('clinica',2,[9,20])+[['portal7',0]]+OJ+L('fisio',2,[9,21])
casa(BX+101,BY,'norte','albero',2,norte,'bvvvbvbvbbvvvbvvvbvbvvbv','kv.vkkkkkkv..v..v.kk.v..')
casa(BX+23,BY,'norte','albero',5,L('tinta',2,[17,23])+[['portal9',0],['garaje',0]]+L('zapatos',4,T),'vzvvzbvz','.v....kk')
casa(BX+101,94,'este','albero',3,OJ+C(2)+P+E(4,T)+RE+[['mural',0]]+C(0)+E(0,T)+P+L('rejas',2,[18,24])+E(2,T)+C(2)+OJ+P+L('bar',3,[7,.5])+L('cafe',2,[7,21.5]),'vbvzvbvvzvbvvbvzbvbv','..k..............kkk')
casa(BX,BY,'oeste','albero',4,[['zapatos',2,T],['zapatos',3,T]]+C(2)+OJ+P+L('toldoverde',2,T)+RE+E(4,T)+P+OJ+C(0)+E(0,T)+RE+P+OJ+C(2)+L('ropa',3,T),'bvvzvbvbvzvvbvzvbvvb','kk...............kkk')
casa(BX,94,'sur','albero',6,L('ropa',3,T)+PI+L('farmacia',2,[9,22])+P+RE,'bvzvbvvb','kk......')
casa(VX+6,94,'sur','albero',7,C(2)+E(0,T)+P+OJ+C(0)+L('granate',2,[7,23])+P+RE+OJ+C(1)[:0]+C(2)+E(4,T)+P+C(0)+OJ+E(2,T)+P+RE+PI+L('toldoverde',2,T)+P+C(2)+OJ,'vbvzvbvvbvzvbvvbvzvbvvbv','..k....kk...........kk..')
pat=lambda n,pt:[[f'portal{pt[i]}',0] if i in pt else (['rejilla',0] if i%4==2 else (['ojo',0] if i%4==0 else ['piedra',0])) for i in range(n)]
casa(BX+12,51,'sur','albero',8,pat(4,{1:9}),'zvbv'); casa(VX+6,51,'sur','albero',9,pat(20,{3:7,7:5,13:3,19:1}),'vbvvzvbvvvbvzvvvbvvv')
casa(BX+89,78,'norte','albero',10,pat(20,{4:0,12:0}),'bvvbvzvb'); casa(VX-1,78,'norte','albero',11,pat(4,{2:0}),'vbvv')
# --- bloque del otro lado del callejón ---
r(BX,107,102,12,'o'); r(BX,108,102,1,'O')
casa(BX+101,107,'norte','oscuro',5,C(2)+L('toldoverde',2,T)+P+E(0,T)+C(0)+[['rejabaja1',0]]+P+C(1)+E(3,[8,24])+E(3,[8,24])+[['rejabaja1',0]]+P+RE+E(1,T)+[['rejabaja1',0]]+C(0)+P+E(4,T)+[['rejabaja1',0]]+C(2)+E(0,T)+P+[['rejabaja1',0]]*2+C(0)+E(2,T)+P+C(1)+[['rejabaja1',0]]+RE+P+E(3,[8,24])+E(3,[8,24]),'bvbvvbvc')
casa(BX+101,118,'este','oscuro',6,L('muevete',2,[9,21])+L('toldoverde',2,T),'bvbv','kkkk')
# --- acera este de Lagartijo: ladrillo naranja en entrantes y salientes ---
r(168,24,16,H-24,'n'); r(169,26,15,1,'N'); r(162,22,22,2,'i')
RJ=[['rejabaja0',0]]
for k,(y,b,c) in enumerate(((24,L('turquesa',4,T),'cbvb'),(42,L('oficina',3,[9,19])+P,'bvbc'),(60,L('granate',2,[7,23.5])+P+RJ,'bvcb'),(78,RJ+C(1)+P+RJ,'vbcb'),(96,C(1)+E(4,T)+P+RJ,'bvcb'))):
    casa(168,y,'oeste','naranja',20+k,b,c,plantas=7)
    r(168,y+12,3,6,'i'); casa(171,y+12,'oeste','naranja',30+k,RJ+(P if k%2 else RJ),'cb',plantas=7)
casa(183,24,'norte','naranja',41,RJ*2+P+RJ+[['turquesa',0,T]],'vbvbc',plantas=7)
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
r(93,55,34,19,'g'); r(103,58,17,12,'l'); r(104,59,15,10,'w'); r(95,59,7,9,'l'); r(96,60,5,7,'w')
r(76,58,13,14,'s'); r(54,60,9,12,'g'); r(55,61,7,8,'d')
ley={
 'a':dict(suelo='acera',orla='bordillo'),'i':dict(suelo='rosa',orla='bordillo'),'l':dict(suelo='losa',orla='bordillo'),'j':dict(suelo='rojizo',orla='bordillo'),'b':dict(suelo='patio'),
 'q':dict(suelo='asfalto',calzada=True),'p':dict(suelo='adoquin',calzada=True),'z':dict(suelo='cebra',calzada=True),'y':dict(suelo='cebra_v',calzada=True),
 'g':dict(suelo='cesped',orla='bordillo'),'s':dict(suelo='pista'),'d':dict(suelo='albero'),'w':dict(suelo='agua',orla='orilla',solido=True),'V':dict(suelo='patio',solido=True),
 'h':dict(suelo='hierba'),'f':dict(suelo='balasto',solido=True),'~':dict(suelo='hierba',solido=True)}
ALB=dict(estilo='albero',plantas=5,bajos=['ojo','rejilla','piedra','ojo','portal0']); OSC=dict(estilo='oscuro',plantas=5,bajos=['rejabaja1','cerrado0','rejabaja1']); NAR=dict(estilo='naranja',plantas=7,bajos=['rejabaja0','rejabaja0','cerrado1'])
for l,s,a,b in(('t','teja','alero',ALB),('u','caballete','alero',ALB),('v','caballete_v','alero',ALB),('X','negro',None,ALB),('o','teja','alero',OSC),('O','caballete','alero',OSC),('n','teja','alero',NAR),('N','caballete','alero',NAR),
               ('m','cubierta',None,dict(estilo='albero',plantas=0,bajos=['mayores0'])),('c','cubierta',None,dict(muro='centro')),('e','placas',None,dict(muro='centro'))):
    ley[l]=dict(suelo=s,solido=True,bloque=b); ley[l].update(dict(orla=a) if a else {})
for k in range(5): ley['56789'[k]]=dict(suelo=f'centro{k}',solido=True,bloque=dict(muro='centro'))
# --- entradas y puertas ---
px=lambda k: BX+99-3*k                          # casilla más al oeste del módulo k de tu calle
PX={1:px(3),3:px(10),5:px(16),7:px(20),9:BX+15}
ent=dict(inicio=[PX[3]+1,34,'arriba'],portal=[PX[3]+1,34,'arriba'],patio=[PX[3]+1,52,'abajo'],rampa=[BX+13,34,'arriba'])
pas={f'p{n}':[PX[n]+1,34] for n in(1,5,7,9)}; pas.update({f'patio_{n}':[PX[n]+1,52] for n in(5,7,9)})
pas.update(bar=[141,45],lagartijo=[142,116],lagartijo_n=[142,2],bocanegra=[37,116],bocanegra_n=[36,2],zoco=[1,104],callejon_a=[BX+102-3*4+1,106],callejon_b=[BX+102-3*18+1,106],callejon_c=[BX+102-3*28+1,106],patio_s=[99,77],lagartijo_e=[165,116])
for k,v in pas.items(): ent[k]=v+['abajo']
def puerta(n,**k): o('porche',PX[n],35,capa='suelo'); o(f'numero_{n}',PX[n],35,dx=32,dy=-4,capa='suelo',toca=[PX[n],35,3,1],**k)
puerta(3,pasa=['portal','calle'],nombre='Portal 3, tu casa')
for n in(1,5,7,9): puerta(n,nombre=f'Portal {n}',habla='calle/otro_portal')
for n in(1,3,5,7,9): o('aplique',PX[n]+1,51,dx=-12,dy=-27,capa='pared',toca=[PX[n],51,3,1],**(dict(pasa=['portal','patio'],nombre='Entrar al portal 3') if n==3 else dict(nombre=f'Portal {n}',habla='calle/otro_portal')))
o('rampa',BX+12,35,capa='suelo',pasa=['cocheras','rampa'],nombre='Rampa de las cocheras',toca=[BX+12,35,3,1])
# locales de tu calle: desde arriba solo asoman las marquesinas
def local(t,k,n,nombre,habla='calle/cerrado',c=None,base=None):
    x=(base if base is not None else px(k+n-1)); o('marq_'+t,x,35,dy=-9,capa='suelo',nombre=nombre,habla=habla,toca=[x,35,3*n,1])
    if c: luz(x+1.5*n,33.9,c,'luz_grande' if n>2 else 'luz_media',.75,si=NOCHE)
local('cafe',0,3,'Pastelería Rochel','calle/cafe','#ffc07a'); local('agencia',4,6,'Carsify y Win Innovación','calle/agencia','#a8dce4'); local('clinica',18,2,'Consulta maxilofacial','calle/dentista'); local('fisio',22,2,'Areté Fisioterapia','calle/fisio','#9fe0d4')
local('tinta',0,2,'Mesana, psicología','calle/tinta','#b070e0',VX-6); local('zapatos',0,4,'Kiddoz, calzado infantil','calle/zapatos','#ffe0a0',BX)
def toca(x,y,w,h,nombre,habla): o('aplique',x,y,dx=900,capa='techo',si=[{"noche":True},{"noche":False}],nombre=nombre,habla=habla,toca=[x,y,w,h])
SUR=[(BX,3,'Clan Lui Outlet','calle/cerrado'),(BX+12,2,'Farmacia','calle/farmacia'),(VX+6+15,2,'Bar','calle/anden')]
for x,n,a,b in SUR: o('aplique',x+1,94,dx=8,dy=-34,capa='pared',nombre=a,habla=b,toca=[x,94,3*n,1])
o('aplique',140,45,capa='techo',dx=6,nombre='Bar El Cortijo',habla='calle/bar',toca=[140,41,1,9]); luz(142,44.5,'#ff9a5e','luz_grande',.95,si=NOCHE); luz(142,38,'#ffc07a','luz_media',.7,si=NOCHE)
luz(BX+4.5,96,'#ffe2b0','luz_grande',.7,si=NOCHE); o('cruz_farmacia',BX+12,94,dx=40,dy=-36,capa='pared',fotos=3,ritmo=2,brilla=True); luz(BX+15,96,'#5fe08a','luz_grande',.85,si=NOCHE); luz(VX+24,96,'#ff9a7a','luz_media',.8,si=NOCHE)
o('aplique',168,30,capa='techo',dx=-4,nombre='Mercería',habla='calle/merceria',toca=[168,24,1,12]); luz(166.5,30,'#bff0e8','luz_grande',.6,si=NOCHE); luz(166.5,47,'#a8c4ff','luz_media',.5,si=NOCHE); luz(166.5,63,'#ffb0a0','luz_media',.7,si=NOCHE)
o('rotulo_centro',6,92,dy=-40,capa='pared',brilla=True,si=NOCHE); o('rotulo_centro',6,92,dy=-40,capa='pared',nombre='Centro comercial',habla='calle/centro',toca=[4,93,12,1]); luz(10.5,95,'#ffe0a0','luz_grande',.8,si=NOCHE)
# --- verjas y pasos ---
for y in(35,94):
    o('verja',VX,y,solido=[6,1],nombre='Abrir la verja con tu llave',cruza=True)
for y in list(range(38,51,3))+list(range(80,93,3)): o('pergola',VX,y,capa='techo')
for y in(41,47,84,90): o('jardinera',VX,y,dx=-2,dy=-2,solido=[2,1])
for y in(43,87): luz(VX+3,y,'#ffc98a','luz_media',.85,si=NOCHE)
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
fila(29,40,141,True,.14,[(VX-1,VX+6),(BX+11,BX+15),(pic,pic+4),(VX+8,VX+13)],{PX[7]-4:'coche_camper_blanco',PX[1]-1:'coche_mini_blanco',PX[7]+5:'coche_furgon_blanco',PX[1]-7:'coche_util_azul',PX[3]-1:'coche_berlina_gris'})
o('coche_picasso_celeste',pic,29,solido=[4,1],espejo=True,nombre='Tu coche',habla='calle/coche')
o('cubeta',VX+8,29,solido=[4,1],nombre='Cubeta de obra',habla='calle/cubeta')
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
    if not VX-2<x<VX+7: naranjo(x,98); naranjo(x+4,104)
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
for x,y in((PX[5]+5,33),(51,33),(72,15),(57,97),(103,106),(132,97),(142,60),(36,70),(165,40),(80,74),(61,73),(118,75),(8,104)): o('hojas',x,y,capa='suelo')
for x,y in((56,25),(83,21),(104,26),(128,22),(70,103),(118,100),(152,40),(29,66),(90,75),(PX[3]+4,33),(11,110),(165,66),(58,55)): o('charco',x,y,capa='suelo',si=[{"llueve":True}])
# terrazas
for y in(37,42,48): o('mesa_bar',142,y,dx=-2,solido=[2,1],nombre='Terraza',habla='calle/terraza')
o('mesa_bar',138,32,dx=0,solido=[2,1],nombre='Terraza',habla='calle/terraza'); o('pizarra',141,46,dx=-1,dy=2,solido=[1,1],nombre='Pizarra',habla='calle/pizarra')
for x in(76,80,84): o('mesa_bar',x,96,solido=[2,1]); 
for x in(48,52): o('mesa_bar',x,105,solido=[2,1]); o('sombrilla',x+2,105,dx=2,solido=[1,1])
# --- patio ---
for x in range(94,126):
    if x not in(101,102,103): o('valla_piscina',x,56,dy=10,capa='suelo')
    if x not in(110,111): o('valla_piscina',x,72,dy=2)
for x,y in((102,61),(127,57),(94,70)): o('palmera',x,y,dx=-20,solido=[1,1])
for x,y in((93,56),(127,64),(127,72),(93,73)): o('cipres',x,y,solido=[1,1])
o('ducha',102,68,solido=[1,1],nombre='Ducha',habla='patio/ducha'); o('hamaca',121,62,solido=[2,1]); o('hamaca',121,66,solido=[2,1],nombre='Piscina',habla='patio/piscina'); o('hamaca',106,71,solido=[2,1])
luz(111.5,64,'#49c7c0','luz_farola',.95,si=NOCHE); luz(98.5,63.5,'#49c7c0','luz_media',.9,si=NOCHE)
o('columpio',55,64,solido=[4,1],nombre='Columpios',habla='patio/columpio'); o('tobogan',59,68,dx=-4,solido=[3,1]); o('caballito',55,67,solido=[1,1])
o('fuente_patio',71,66,solido=[4,2],nombre='Fuente',habla='patio/fuente'); o('chorro',71,66,dx=15,dy=-11,capa='encima',fotos=2,ritmo=5)
for x,y in((70,75),(76,75),(84,75),(56,75),(84,55),(70,55)): o('banco',x,y,solido=[2,1],nombre='Banco',habla='patio/banco')
for x,y in((61,55),(70,60),(90,55),(90,74),(70,71),(53,74)): o('jardinera',x,y,dx=-4,solido=[2,1])
for x,y in((53,57),(74,58),(74,72),(91,66),(91,60),(61,76)): naranjo(x,y)
for x in(78,81,84): o('seto',x,74,solido=[2,1])
for x,y in((68,57),(89,57),(89,73),(69,73),(63,66),(107,75),(120,55)):
    o('farola_globos',x,y,dx=-5,solido=[1,1]); o('globos_luz',x,y,dx=-5,dy=-44,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y-.8,'#ffdca0','luz_farola',.95,si=NOCHE)
o('gato',74,75,solido=[1,1],fotos=2,ritmo=1,nombre='Gato',habla='patio/gato')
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
zon=[dict(r=[VX,78,6,17],nombre='Verja del callejón'),dict(r=[VX,35,6,17],nombre='Verja de la calle'),dict(r=[BX+12,52,78,26],nombre='Patio de la comunidad'),dict(r=[BX,95,102,12],nombre='El callejón'),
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
