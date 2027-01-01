"""Gente PROVISIONAL de la manzana, con nombres inventados y rutina propia: content/personas/manzana.json.
Se sustituirá por el reparto definitivo de carlos. python3 tools/paseantes.py"""
import json,os,random
R=random.Random(1957)
NOM=dict(f='Carmela Rafi Inma Pilar Lola Encarni Noelia Mati Concha Araceli Fuensanta Yoli Salud Nerea Amparo Chari Merche Tamara Virtudes Casilda Fátima Brígida Olvido Nati Sole Paqui Zaida Gema Rocío Blanca Manuela Angustias Jimena Begoña Lorena Marisol Candela Elvira Trini Dolores Aurora Macarena'.split(),m='Curro Manolo Andrés Pepe Joaquín Nano Rafa Anselmo Ismael Dani Paquito Germán Lucas Fede Tobías Abel Quique Ginés Blas Severo Yeray Fermín Hilario Saúl Tino Eloy Gaspar Nico Ramiro Emilio Bartolo Óscar Julián Felipe Simón Aitor Cosme Marcial Rubén Salva Leandro Benito'.split())
PELO=dict(f=['largo','mono','media','corto'],m=['corto','corto','rapado','cresta'])
HAY=[f[5:-4] for f in os.listdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art','personajes')) if f.startswith('pelo_')]
PIEL=['#e2b08f','#d3a58c','#c08a68','#9a6748','#edc3a6']; ROPA=['#5b5068','#3f5d4a','#33506f','#7a3a3a','#8a7a52','#2f3138','#6d5a6f','#4a5f6a','#94513a','#a39a88']
CASAS=['p1','p5','p7','p11','callejon_a','callejon_b','callejon_c']; FUERA=['lagartijo','lagartijo_n','bocanegra','bocanegra_n','zoco']
AT='fuerza destreza resistencia carisma manipulacion apariencia percepcion inteligencia astucia'.split()
P=[]
def compuesto(s):
    while True:
        n=R.choice(['Ana','Rosa','Eva','Luz','Mari'] if s=='f' else ['Juan','José','Luis','Miguel','Pedro'])+' '+R.choice(['Belén','Isabel','Carmen','Ángeles','Luisa','Mar','Pura'] if s=='f' else ['Antonio','Ramón','Carlos','Ángel','Jesús','Tomás','Alberto'])
        if all(p['nombre']!=n for p in P): return n
def persona(tipo,rutina,puerta,viejo=False,**k):
    s=R.choice('fm') if 'sexo' not in k else k['sexo']; n=NOM[s].pop(R.randrange(len(NOM[s]))) if NOM[s] else compuesto(s); pelos=[p for p in PELO[s] if p in HAY] or HAY
    P.append(dict(id='paseante_%02d'%(len(P)+1),nombre=n,_s=s,provisional=True,criatura='humano',dialogo='vecino/'+tipo,voluntad=R.randint(3,6),puerta=puerta,atributos={a:R.randint(1,3) for a in AT},
      aspecto=dict(pelo=R.choice(pelos),color_pelo=R.choice(['#9a9488','#c9c4b8','#7d756c'] if viejo else ['#2b1a1e','#4a3026','#6b4a30','#8f6a3c','#1d1a22','#6a2430']),piel=R.choice(PIEL),abrigo=R.choice(ROPA),camisa=R.choice(['#d9c9c0','#8a1c2a','#c6ae87','#5b86a8','#3a3344']),pantalon=R.choice(['#2c3040','#3f3a36','#4a4f5e','#5a4a3c'])),rutina=rutina))
h=lambda x:round(x%24,2)
def esta(a,b,x,y,ronda,hace): return dict(desde=h(a),hasta=h(b),lugar='manzana',casilla=[x,y],ronda=ronda,hace=hace)
def paso(a,de,hacia,hace): return dict(desde=h(a),hasta=h(a+.8),lugar='manzana',casilla=[0,0],entra=de,sale=hacia,de_paso=True,hace=hace)
def casa(a,b): return dict(desde=h(a),hasta=h(b),lugar='~casa',casilla=[0,0],hace='en casa')
def fuera(a,b,q='fuera'): return dict(desde=h(a),hasta=h(b),lugar='~'+q,casilla=[0,0],hace=q)
# jubilados: banco, plaza, terraza
for (x,y,r),(x2,y2,r2) in (((84,60,2),(129,22,2)),((89,60,1),(52,82,1)),((52,81,1),(69,60,2)),((136,22,2),(96,17,1)),((129,8,3),(84,60,2)),((70,60,2),(136,8,2)),((60,17,2),(40,17,2)),((92,82,2),(48,61,2))):
    a=9+R.random()*2; c=R.choice(CASAS); persona('mayor',[esta(a,13.3,x,y,r,'tomar el sol'),casa(13.3,17),esta(17,19+R.random(),x2,y2,r2,'echar la tarde'),casa(20,a)],c,True)
# quien trabaja fuera: sale por la mañana y vuelve por la tarde
for i in range(26):
    a=6.5+R.random()*2.9; b=14.2+R.random()*6; c=R.choice(CASAS); f=R.choice(FUERA)
    persona('trabajo',[casa(b+.8,a),paso(a,c,f,'ir al trabajo'),fuera(a+.8,b,'trabajo'),paso(b,f,c,'volver a casa')],c)
# recados y paseos a media mañana y por la tarde
for i in range(17):
    a=9.3+R.random()*3.4; b=16.8+R.random()*4; c=R.choice(CASAS); f,g=R.sample(FUERA,2)
    persona('recados',[casa(b+2,a),paso(a,c,f,'hacer los mandados'),fuera(a+.8,a+1.5,'compras'),paso(a+1.5,f,c,'volver con las bolsas'),casa(a+2.3,b),paso(b,c,g,'dar una vuelta'),fuera(b+.8,b+1.2,'paseo'),paso(b+1.2,g,c,'volver')],c)
# chavales: plaza, pista del patio y noche
for x,y in((70,50),(71,53),(131,20),(134,20),(70,47)):
    a=16.5+R.random(); c=R.choice(CASAS); persona('joven',[casa(1.4,a),esta(a,20.5,x,y,4,'estar con los colegas'),casa(20.5,22),esta(22,.6,133,22,3,'hacer botellón'),paso(.6,'zoco',c,'volver a casa')],c)
# gente de otras calles que atraviesa el barrio tres veces al día
for i in range(36):
    a=6.8+R.random()*3; b=12+R.random()*3.5; c=17+R.random()*5; f,g=R.sample(FUERA,2)
    persona(R.choice(['trabajo','recados','recados']),[fuera(c+.8,a),paso(a,f,g,'cruzar el barrio'),fuera(a+.8,b),paso(b,g,f,'cruzar el barrio'),fuera(b+.8,c),paso(c,f,R.choice([x for x in FUERA if x!=f]),'cruzar el barrio')],f)
# la terraza del bar y el camarero
persona('camarero',[casa(.3,8.5),esta(8.5,16,49,82,2,'atender la terraza'),casa(16,19.5),esta(19.5,.3,49,82,2,'atender la terraza')],'bar',sexo='m')
# madrugada
persona('noche',[casa(6.6,2.4),paso(2.4,'callejon_b','bocanegra_n','entrar de turno'),fuera(3.2,5.8,'trabajo'),paso(5.8,'bocanegra_n','callejon_b','volver de turno')],'callejon_b')
persona('nadie',[fuera(4.1,3.3,'quién sabe'),dict(desde=3.3,hasta=4.1,lugar='manzana',casilla=[0,0],entra='callejon_b',sale='lagartijo_n',de_paso=True,hace='cruzar el patio sin prisa')],'callejon_b',sexo='m'); P[-1].update(nombre='Alguien'); P[-1]['aspecto'].update(abrigo='#1a1822',camisa='#14121a',pantalon='#14121a',piel='#c9bdb8')
C=random.Random(2027); COLOR={'#5b5068':'morado','#3f5d4a':'verde','#33506f':'azul','#7a3a3a':'granate','#8a7a52':'pardo','#2f3138':'negro','#6d5a6f':'lila','#4a5f6a':'gris','#94513a':'teja','#a39a88':'claro','#1a1822':'negro'}
for p in P:
    s=p.pop('_s'); t=p['dialogo'].split('/')[1]; quien={'mayor':('señor','señora'),'joven':('chaval','chavala'),'camarero':('camarero','camarera')}.get(t,('hombre','mujer'))[s=='f']
    p.update(sexo=s,senas=quien+(' de abrigo ' if t!='joven' else ' de sudadera ')+COLOR[p['aspecto']['abrigo']],caracter={k:C.choice([1,2,2,3,3,3,4,4,5]) for k in('orgullo','valor','rencor','civismo','lengua')})
P[-1]['senas']='hombre de negro'; P[-1]['caracter']=dict(orgullo=5,valor=5,rencor=5,civismo=1,lengua=1)
P[-2]['responde_a']=P[-1]['id']                 # quien entra de turno de noche le cuenta cosas a alguien
for p in P:                                     # el día completo, sin huecos ni solapes
    r=sorted(p['rutina'],key=lambda b:b['desde'])
    for i,b in enumerate(r): b['hasta']=r[(i+1)%len(r)]['desde']
    p['rutina']=r
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','content','personas','manzana.json'),'w') as f: f.write('[\n'+',\n'.join(json.dumps(p,ensure_ascii=False) for p in P)+'\n]\n')
print(len(P),'personas')
