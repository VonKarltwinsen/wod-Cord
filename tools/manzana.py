"""Escribe maps/poniente/manzana.json: tu calle, el patio, el callejón y las esquinas.
El SUR queda ARRIBA (Lagartijo a la izquierda, el centro comercial a la derecha), para que se vean las fachadas de tu calle.
Medidas reales de datos-cordoba/entorno-bloque.json a unos 0,8 metros por casilla. python3 tools/manzana.py"""
import json,os,random
W,H=144,102
G=[['.']*W for _ in range(H)]
def r(x,y,w,h,c):
    for j in range(y,y+h):
        for i in range(x,x+w):
            if 0<=i<W and 0<=j<H: G[j][i]=c
ob=[]; lu=[]; R=random.Random(1927)
def o(t,x,y,**k):
    d=dict(t=t,x=x,y=y); d.update(k); ob.append(d); return d
def luz(x,y,c='#ffb765',t='luz_grande',e=1.0,**k): lu.append(dict(t=t,x=x,y=y,color=c,energia=e,sombra=False,**k))
NOCHE=[{"noche":True}]
# --- suelos ---
r(0,0,W,H,'a')                                  # acera por defecto
# av. Lagartijo: aceras 6-8 y 22-24, aparcamiento en batería, calzada 13-17
r(0,0,6,H,'t'); r(9,0,4,H,'p'); r(13,0,5,H,'q'); r(18,0,4,H,'p')
# Bocanegra: 105-107 acera, batería 108-111, calzada 112-116, acera 117-119
r(108,0,4,H,'p'); r(112,0,5,H,'q'); r(117,0,3,H,'a')
# calle Rafael Pérez de Guzmán: acera 81-83, línea 84-85, calzada 86-91, línea 92-93, acera 94-95
r(25,84,80,2,'p'); r(18,86,94,6,'q'); r(25,92,80,2,'p'); r(18,84,4,2,'a'); r(18,92,4,2,'a'); r(108,84,4,10,'a'); r(108,86,4,6,'q')
r(25,96,80,1,'T'); r(25,97,80,5,'c')
# callejón 15-24
r(25,0,80,15,'X'); r(25,0,80,2,'t'); r(103,0,2,15,'a'); r(25,15,80,10,'l'); r(25,18,80,4,'j')
# tu manzana: tejados 25-28, fachadas del patio 29-41, patio 42-63, tejados 64-67, fachada de la calle 68-80
r(25,25,80,43,'t'); r(25,26,80,1,'u'); r(25,65,80,1,'u'); r(30,27,1,38,'v'); r(99,27,1,38,'v'); r(37,29,56,13,'X'); r(25,68,80,13,'X')
r(37,42,56,22,'b')
for y0,h in((25,17),(64,17)): r(76,y0,5,h,'b')        # los dos pasos abiertos con su verja
r(39,44,26,14,'g'); r(41,46,14,9,'w'); r(58,47,5,6,'w'); r(40,45,16,11,'l'); r(41,46,14,9,'w'); r(57,46,7,8,'l'); r(58,47,5,6,'w')
r(67,45,8,13,'s'); r(82,44,9,7,'g'); r(83,45,7,5,'d')
# plaza y centro comercial
r(120,0,24,30,'l'); r(123,6,18,18,'j'); r(120,30,24,55,'c'); r(122,33,20,44,'e'); 
for y in range(37,77,6): r(122,y,20,1,'c')
r(131,33,2,44,'c')
for k in range(5): r(120,85+k,24,1,'56789'[k])
r(120,90,24,12,'a')
# pasos de peatones
r(22,86,3,6,'z'); r(105,86,3,6,'z'); r(13,81,5,3,'y'); r(112,81,5,3,'y'); r(112,16,5,4,'y'); r(13,17,5,4,'y'); r(9,81,4,3,'a'); r(18,81,4,3,'a'); r(108,81,4,3,'a'); r(108,16,4,4,'a'); r(9,17,4,4,'a'); r(18,17,4,4,'a')
ley={
 'a':dict(suelo='acera',orla='bordillo'),'l':dict(suelo='losa',orla='bordillo'),'j':dict(suelo='rojizo',orla='bordillo'),'b':dict(suelo='patio'),
 'q':dict(suelo='asfalto',calzada=True),'p':dict(suelo='adoquin',calzada=True),'z':dict(suelo='cebra',calzada=True),'y':dict(suelo='cebra_v',calzada=True),
 'g':dict(suelo='cesped'),'s':dict(suelo='pista'),'d':dict(suelo='albero'),'w':dict(suelo='agua',orla='orilla',solido=True),
 't':dict(suelo='teja',orla='alero',solido=True),'u':dict(suelo='caballete',orla='alero',solido=True),'v':dict(suelo='caballete_v',orla='alero',solido=True),'c':dict(suelo='cubierta',solido=True),'e':dict(suelo='placas',solido=True),
 'X':dict(suelo='negro',solido=True),'T':dict(suelo='tapia0',solido=True)}
for k in range(5): ley['56789'[k]]=dict(suelo=f'centro{k}',solido=True)
# --- fachadas ---
ed=[]
def casa(x,y,n,est,sem,bajos,plantas=5): ed.append(dict(x=x,y=y,modulos=n,plantas=plantas,estilo=est,semilla=sem,bajos=bajos))
P=['piedra',0]; PO=['portal',0]
casa(25,80,17,'beis',2,[['piedra',1],PO,['cierre',0],['escaparate',4,[17.5,22]],['rejilla',0],P,PO,['escaparate',3,[7,24]],['escaparate',3,[7,24]],['piedra',2],PO,['escaparate',0,[17.5,22]],['cierre',1],P,PO,['escaparate',4,[17.5,21]],['cierre',2]])
casa(81,80,8,'beis',4,[['escaparate',1,[17,23]],['escaparate',1,[17,23]],P,PO,['escaparate',2,[9,22]],['escaparate',2,[9,22]],['garaje',0],['piedra',2]])
pat=lambda n,s:[['rejilla',0] if (i+s)%5==2 else (PO if (i+s)%5==4 else ['piedra',0]) for i in range(n)]
casa(37,41,13,'beis',3,pat(13,0)); casa(81,41,4,'beis',1,pat(4,3))
casa(25,14,26,'ladrillo',5,[['escaparate',0,[17.5,22]],['cierre',1],['piedra',0],PO,['cierre',0],['escaparate',4,[17.5,22]],['piedra',2],PO,['cierre',2],['escaparate',2,[17.5,22]],['rejilla',0],PO,['piedra',1],['escaparate',1,[17.5,22]],['cierre',1],PO,['piedra',0],['cierre',0],['escaparate',0,[17.5,20]],PO,['rejilla',0],['cierre',2],PO,['escaparate',3,[8,24]],['escaparate',3,[8,24]],['piedra',0]])
# --- entradas y puertas ---
ent=dict(inicio=[44,82,'abajo'],portal=[44,81,'abajo'],patio=[44,62,'arriba'],rampa=[100,81,'abajo'])
pas=dict(p1=[29,81],p5=[56,81],p7=[68,81],p11=[91,81],bar=[46,81],lagartijo=[23,3],lagartijo_n=[23,98],bocanegra=[106,3],bocanegra_n=[106,98],zoco=[140,20],callejon_a=[35,15],callejon_b=[71,15],callejon_c=[95,15],patio_5=[56,62],patio_7=[67,62],patio_11=[87,62],patio_s=[63,42])
for k,v in pas.items(): ent[k]=v+['abajo']
o('numero_3',43,78,dx=17,dy=-9,capa='pared',pasa=['portal','calle'],nombre='Portal 3, tu casa',toca=[43,80,3,1])
for n,x in((1,29),(5,56),(7,68),(11,91)): o(f'numero_{n}',x-1,78,dx=17,dy=-9,capa='pared',nombre=f'Portal {n}',habla='calle/otro_portal',toca=[x-1,80,3,1])
o('porche',43,64,dy=0,capa='suelo',pasa=['portal','patio'],nombre='Entrar al portal 3',toca=[43,64,3,1])
for x in(55,66,86): o('porche',x,64,capa='suelo')
o('numero_3',44,64,dx=18,dy=-3,capa='suelo')
o('alcantarilla',100,81,dy=-3,capa='suelo',pasa=['cocheras','rampa'],nombre='Rampa de las cocheras',toca=[99,80,3,1])
# rótulos
def rot(n,x,y,dx=0,dy=0,c='#ffffff',neon=True,habla=None,ancho=6,nombre=None):
    d=o('rotulo_'+n,x,y,dx=dx,dy=dy,capa='pared')
    if habla: d.update(habla=habla,nombre=nombre,toca=[x,80 if y>60 else 14,ancho,1])
    if neon: o('rotulo_'+n,x,y,dx=dx,dy=dy,capa='pared',brilla=True,si=NOCHE)
rot('locutorio',31,78,dx=8,dy=-1,habla='calle/cerrado',ancho=5,nombre='Locutorio'); luz(34,81.5,'#7fd6e8','luz_media',.7,si=NOCHE,anim='neon')
o('toldo_bar',46,79,dy=-22,capa='pared'); rot('bar',47,78,dx=4,dy=-19,habla='calle/bar',nombre='Bar Lucero'); luz(49,81.5,'#ff9a5e','luz_grande',.95,si=NOCHE)
rot('imprenta',58,78,dx=8,dy=-1,neon=False,habla='calle/cerrado',nombre='Copistería'); rot('fisio',70,78,dx=8,dy=-1,neon=False,habla='calle/cerrado',nombre='Fisioterapia')
rot('tinta',82,78,dx=-1,dy=-1,habla='calle/tinta',ancho=5,nombre='Tatuajes'); ob[-2]['toca']=[81,80,6,1]; luz(84,81.5,'#b070e0','luz_media',.95,si=NOCHE,anim='neon')
rot('farmacia',94,78,dx=6,dy=-1,habla='calle/farmacia',nombre='Farmacia'); ob[-2]['toca']=[93,80,6,1]; o('cruz_farmacia',99,77,dx=-4,dy=0,capa='pared',fotos=3,ritmo=2,brilla=True); luz(97,80.5,'#5fe08a','luz_media',.85,si=NOCHE)
rot('pelu',26,12,dx=-6,dy=-1,habla='calle/cerrado',ancho=4,nombre='Peluquería'); rot('pan',79,12,dx=3,dy=-1,neon=False,habla='calle/cerrado',ancho=3,nombre='Obrador')
o('toldo_tienda',94,13,dy=-20,capa='pared'); rot('outlet',95,12,dx=12,dy=-19,neon=False,habla='calle/cerrado',nombre='Saldos')
rot('centro',127,88,dy=-26,dx=0); luz(132,91,'#ffe0a0','luz_grande',.8,si=NOCHE)
o('grafiti_a',46,40,dx=0,dy=-8,capa='pared'); 
# --- verjas y pasos ---
for y in(41,80):
    o('verja',76,y,solido=[2,1],nombre='Verja del patio',habla='calle/verja')
for y in(41,80): r(79,y,2,1,'V')
ley['V']=dict(suelo='patio',solido=True)
for y in list(range(27,40,3))+list(range(66,79,3)): o('pergola',76,y,capa='techo')
for y in(30,36,69,75): o('jardinera',76,y,dx=-2,dy=-2,solido=[2,1])
for y in(33,72): luz(78.5,y,'#ffc98a','luz_media',.8,si=NOCHE)
# --- farolas ---
def farola(x,y,espejo=False):
    dx=0 if not espejo else -14
    o('farola',x,y,dx=dx,solido=[1,1] if not espejo else [1,1],**({'espejo':True} if espejo else {}))
    o('farola_luz',x,y,dx=19 if not espejo else -12,dy=-87,capa='encima',brilla=True,si=NOCHE); luz(x+(1.5 if not espejo else -.3),y-.4,t='luz_farola',e=1.15,si=NOCHE)
for x in(34,53,64,88,98): farola(x,83)
for x in(39,56,74,91): farola(x,94)
for x in(30,43,56,69,86,98): farola(x,24)
for y in(12,31,43,55,67,79): farola(24,y)
for y in(8,28,40,52,64,76,96): farola(105,y)
for y in(36,56,74,98): farola(8,y,True)
# --- coches aparcados ---
UT=['coche_util_blanco','coche_util_gris','coche_util_rojo','coche_util_azul','coche_berlina_negro','coche_berlina_gris','coche_berlina_verde','coche_mini_blanco','coche_mini_azul']
def coche(t,x,y,esp=False,dx=0):
    n=3 if 'mini' in t else (5 if 'camper' in t or 'furgon' in t else 4); o(t,x,y,dx=dx,solido=[n,1],**({'espejo':True} if esp else {})); return n
def fila(y,x,hasta,esp,hueco=.18,evita=(),fijos={}):
    while x<hasta-5:
        if any(a<=x+4 and x<=b for a,b in evita): x+=1; continue
        t=fijos.pop(0) if fijos else R.choice(UT); 
        if R.random()<hueco and not fijos: x+=4; continue
        x+=coche(t,x,y,esp)+1
fila(85,26,104,True,.14,[(42,47),(76,80),(99,101)],['coche_mini_blanco','coche_berlina_negro','coche_util_gris'])
fila(93,28,104,False,.16,[],['coche_furgon_blanco','coche_util_rojo','coche_berlina_gris'])
o('coche_camper_blanco',86,85,solido=[5,1]) if not any(q['y']==85 and 80<q['x']<92 and q['t'].startswith('coche') for q in ob) else None
for x0,ys in((9,range(5,80,3)),(18,list(range(26,80,3))+[5,8,11]),(108,list(range(23,79,3))+[5,8,11]),(9,range(87,99,3)),(18,(96,99)),(108,(96,99))):
    for y in ys:
        if 15<=y<=21 or R.random()<.3: continue
        coche(R.choice([t for t in UT if 'berlina' not in t]),x0,y,x0==9 or R.random()<.3)
o('moto',104,23,solido=[2,1]); o('moto',58,83,solido=[2,1])
# --- árboles ---
for x in range(29,104,7):
    if abs(x-78)>3: o('naranjo',x,17,dx=-11,solido=[1,1])
    if abs(x-78)>3: o('naranjo',x+3,22,dx=-11,solido=[1,1])
for y in range(5,98,8):
    if not(14<y<22 or 80<y<93): o('platano',22,y,dx=-19,solido=[1,1]); o('platano',107,y+2,dx=-19,solido=[1,1])
    if not(15<y<22 or 80<y<93): o('platano',118,y+3,dx=-19,solido=[1,1])
for x,y in((126,9),(137,9),(126,21),(137,21)): o('naranjo',x,y,dx=-11,solido=[1,1])
# --- calle: detalles ---
o('papelera',26,82,solido=[1,1],nombre='Papelera',habla='calle/papelera'); o('papelera',74,23,solido=[1,1]); o('papelera',60,82,solido=[1,1])
for i,c in enumerate(('verde','azul','amarillo')): o('contenedor_'+c,64+i*3,94,dx=-4,solido=[2,1],nombre='Contenedores',habla='calle/contenedor')
o('bolsas',73,95,dx=-4,solido=[1,1])
o('senal_prohibido',103,18,dx=1,solido=[1,1]); o('senal_parking',24,84,dx=0,solido=[1,1])
for y in(18,21): o('bolardo',104,y,dx=4,dy=-4,solido=[1,1]); o('bolardo',25,y,dx=4,dy=-4,solido=[1,1])
for x,y in((30,88),(60,90),(95,87),(114,50),(15,40),(50,20)): o('alcantarilla',x,y,capa='suelo')
for x in range(28,104,4): o('paso_rodada',x,88,dy=6,capa='suelo')
for y in range(0,100,4):
    if not(14<y<22 or 78<y<93): o('valla_piscina_v',15,y,dx=6,capa='suelo'); o('valla_piscina_v',114,y,dx=6,capa='suelo')
for x,y in((27,82),(53,83),(70,95),(34,22),(60,17),(88,23),(24,40),(106,66),(118,20),(84,46),(50,58),(70,60)): o('hojas',x,y,capa='suelo')
for x,y in((36,89),(58,87),(80,91),(98,88),(40,20),(84,19),(14,60),(113,34),(66,61),(47,82),(85,83),(130,15)): o('charco',x,y,capa='suelo',si=[{"llueve":True}])
# terrazas
o('mesa_bar',50,82,dx=-4,dy=4,solido=[2,1],nombre='Terraza',habla='calle/terraza')
o('pizarra',48,81,dx=12,dy=2,solido=[1,1],nombre='Pizarra',habla='calle/pizarra')
for x in(91,95,99): o('mesa_bar',x,16,dx=0,solido=[2,1]); 
for x in(94,98): o('sombrilla',x,15,dx=2,solido=[1,1])
# --- patio ---
for x in range(39,65):
    if x not in(63,64): o('valla_piscina',x,43,dy=10,capa='suelo'); 
    o('valla_piscina',x,58,dy=2) if x not in(56,57) else None
o('palmera',56,49,dx=-20,solido=[1,1]); o('palmera',39,56,dx=-20,solido=[1,1]); o('cipres',64,44,solido=[1,1]); o('cipres',39,45,solido=[1,1]); o('cipres',64,57,solido=[1,1])
o('ducha',56,54,solido=[1,1],nombre='Ducha',habla='patio/ducha'); o('hamaca',44,57,solido=[2,1]); o('hamaca',50,57,solido=[2,1],nombre='Piscina',habla='patio/piscina')
luz(48,50,'#49c7c0','luz_grande',1.0,si=NOCHE); luz(60.5,50,'#49c7c0','luz_media',.9,si=NOCHE)
o('columpio',83,46,solido=[4,1],nombre='Columpios',habla='patio/columpio'); o('tobogan',87,49,dx=-4,solido=[3,1]); o('caballito',83,49,solido=[1,1])
o('fuente_patio',84,58,solido=[4,2],nombre='Fuente',habla='patio/fuente'); o('chorro',84,58,dx=15,dy=-11,capa='encima',fotos=2,ritmo=5)
for x,y in((83,61),(88,61),(68,61),(51,61),(68,43)): o('banco',x,y,solido=[2,1],nombre='Banco',habla='patio/banco')
for x,y in((73,44),(82,53),(91,53),(81,62),(74,62)): o('jardinera',x,y,dx=-4,solido=[2,1])
for x,y in((38,60),(91,44),(91,61)): o('naranjo',x,y,dx=-11,solido=[1,1])
for x in(67,69): o('seto',x,59,solido=[2,1])
for x,y in((66,50),(81,57),(48,60),(75,46),(60,61)):
    o('farola_globos',x,y,dx=-5,solido=[1,1]); o('globos_luz',x,y,dx=-5,dy=-44,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y-.8,'#ffdca0','luz_farola',.95,si=NOCHE)
o('gato',72,62,solido=[1,1],fotos=2,ritmo=1,nombre='Gato',habla='patio/gato')
for x in(43,55,66,86): luz(x+1.5,63.6,'#ffe2a6','luz_media',.7,si=NOCHE)
for x in(49,64,88): luz(x+.5 if x!=88 else 85.5,42,'#ffe2a6','luz_media',.7,si=NOCHE)
# --- plaza ---
o('abeto',131,16,dx=-10,solido=[3,2],si=[{"epoca":"navidad"}],nombre='Árbol de la plaza',habla='calle/abeto'); o('abeto_luces',131,16,dx=-10,capa='encima',fotos=2,ritmo=1.2,brilla=True,si=[{"epoca":"navidad"}]); luz(132.5,13,'#ffcf8a','luz_grande',1.1,si=[{"epoca":"navidad"}]); luz(132.5,16,'#ff9a7a','luz_media',.7,si=[{"epoca":"navidad"}])
o('kiosco',123,26,solido=[3,2],nombre='Quiosco',habla='calle/quiosco')
for x,y in((128,23),(135,23),(128,7),(135,7)): o('banco',x,y,solido=[2,1],nombre='Banco',habla='patio/banco')
for x,y in((122,14),(141,14),(132,26)): o('farola_globos',x,y,dx=-5,solido=[1,1]); o('globos_luz',x,y,dx=-5,dy=-44,capa='encima',brilla=True,si=NOCHE); luz(x+.5,y-.8,'#ffdca0','luz_farola',.95,si=NOCHE)
o('antena_torre',124,82,capa='techo'); o('baliza',125,76,dx=7,dy=-5,capa='techo',brilla=True,si=NOCHE); luz(125.6,76,'#ff4a3a','luz_media',.8,si=NOCHE,anim='vela')
# --- cubiertas ---
for x,y in((28,45),(33,60),(96,40),(101,55),(60,27),(40,66),(70,66),(94,27),(2,30),(3,70)): o('chimenea',x,y,capa='pared')
for x,y in((34,38),(96,60),(52,28),(88,67),(48,67),(1,50)): o('antena_tele',x,y,capa='pared')
for x,y in((30,55),(98,34),(66,28),(56,67)): o('parabolica',x,y,capa='pared')
for x in(40,58,80,98): o('claraboya',x,100,capa='pared')
# --- cierres del mapa ---
def cierra(x0,x1,y):
    x=x0
    while x<=x1: o('valla',x,y,solido=[3,1],nombre='Vallas',habla='calle/valla'); x+=3
cierra(6,23,1); cierra(6,23,101); cierra(105,143,1); cierra(105,143,101)
for y in range(1,30,3): o('valla_lado',143,y+2,solido=[1,3],nombre='Vallas',habla='calle/valla')
for y in range(91,101,3): o('valla_lado',143,y+2,solido=[1,3],nombre='Vallas',habla='calle/valla')
zon=[dict(r=[76,25,5,17],nombre='Verja del callejón'),dict(r=[76,64,5,17],nombre='Verja de la calle'),dict(r=[37,42,56,22],nombre='Patio de la comunidad'),dict(r=[25,15,80,10],nombre='El callejón'),
 dict(r=[120,0,24,30],nombre='Plaza del Zoco'),dict(r=[0,0,25,102],nombre='Avenida Lagartijo'),dict(r=[105,0,15,102],nombre='Calle Bocanegra'),dict(r=[120,85,24,17],nombre='Centro comercial'),dict(r=[25,81,80,21],nombre='Rafael Pérez de Guzmán')]
m=dict(id='manzana',nombre='Tu manzana',planos=['fisico'],barreras=dict(espiritus=7,muertos=7),exterior=True,noche='#626782',dia='#f2f0ea',alba='#8d7f88',
 celdas=[''.join(f) for f in G],leyenda=ley,zonas=zon,entradas=ent,entrada_vecinos=[44,81],edificios=ed,
 trafico=dict(carriles=[{"y":91,"de":8,"a":118},{"y":88,"de":118,"a":8}],cada=9,coches=['coche_util_gris','coche_util_rojo','coche_berlina_negro','coche_util_azul','coche_furgon_blanco','coche_berlina_verde','coche_mini_blanco']),objetos=ob,luces=lu)
if __name__=='__main__':
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','maps','poniente','manzana.json')
    with open(p,'w') as f:
        f.write('{'); pr=True
        for k,v in m.items():
            f.write('' if pr else ',\n'); pr=False; f.write(json.dumps(k)+': ')
            if isinstance(v,list) and v and k!='entrada_vecinos': f.write('[\n'+',\n'.join(json.dumps(i,ensure_ascii=False) for i in v)+']')
            else: f.write(json.dumps(v,ensure_ascii=False))
        f.write('}\n')
    print('manzana',len(ob),'objetos',len(lu),'luces')
