"""Gente PROVISIONAL de la manzana, con nombres inventados y rutina propia: content/personas/manzana.json.
Se sustituirá por el reparto definitivo de carlos. python3 tools/paseantes.py"""
import json,os,random
R=random.Random(1957)
NOM=dict(f='Carmela Rafi Inma Pilar Lola Encarni Noelia Mati Concha Araceli Fuensanta Yoli Salud Nerea Amparo Chari Merche Tamara Virtudes Casilda Fátima Brígida Olvido Nati Sole Paqui Zaida Gema Rocío Blanca Manuela Angustias Jimena Begoña Lorena Marisol Candela Elvira Trini Dolores Aurora Macarena'.split(),m='Curro Manolo Andrés Pepe Joaquín Nano Rafa Anselmo Ismael Dani Paquito Germán Lucas Fede Tobías Abel Quique Ginés Blas Severo Yeray Fermín Hilario Saúl Tino Eloy Gaspar Nico Ramiro Emilio Bartolo Óscar Julián Felipe Simón Aitor Cosme Marcial Rubén Salva Leandro Benito'.split())
PELO=dict(f=['largo','mono','media','corto'],m=['corto','corto','rapado','cresta'])
HAY=[f[5:-4] for f in os.listdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art','personajes')) if f.startswith('pelo_')]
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
      aspecto=dict(pelo=R.choice(pelos),color_pelo=R.choice(['#9a9488','#c9c4b8','#7d756c'] if viejo else ['#2b1a1e','#4a3026','#6b4a30','#8f6a3c','#1d1a22','#6a2430']),piel=R.choice(PIEL),abrigo=R.choice(ROPA),camisa=R.choice(['#d9c9c0','#8a1c2a','#c6ae87','#5b86a8','#3a3344']),pantalon=R.choice(['#2c3040','#3f3a36','#4a4f5e','#5a4a3c'])),rutina=rutina))
h=lambda x:round(x%24,2)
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
# chavales: plaza, pista del patio y noche
for x,y in((80,62),(82,65),(8,106),(10,104),(80,68)):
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
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','content','personas','manzana.json'),'w') as f: f.write('[\n'+',\n'.join(json.dumps(p,ensure_ascii=False) for p in P)+'\n]\n')
print(len(P),'personas')
