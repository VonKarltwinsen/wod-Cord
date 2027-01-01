"""Música provisional y original, con las cuatro voces de una Game Boy (dos pulsos, onda y ruido): python3 tools/musica.py
Cada criatura dice en su ficha qué temas suenan («musica»). Para cambiar un tema, basta con sustituir audio/musica/<nombre>.wav.
Humano: melancolía de barrio, sin llegar a lo oscuro. Lo nocturno e industrial queda para cuando se sea otra cosa."""
import os,wave
import numpy as np
S=22050; D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','musica')
N={n:i for i,n in enumerate('C C# D D# E F F# G G# A A# B'.split())}
def hz(n): return 440*2**((N[n[:-1]]+12*(int(n[-1])+1)-69)/12)
def pulso(f,s,ancho=.25,vib=0.):
    t=np.arange(int(S*s))/S; fase=f*t+vib*np.sin(2*np.pi*5.2*t)*np.clip(t*3-.6,0,1)*f/900
    return np.where(fase%1<ancho,1.,-1.)
def onda(f,s):                                        # triángulo de 32 pasos y 4 bits, como la voz de onda
    t=np.arange(int(S*s))/S; x=np.floor((f*t%1)*32)/32; return np.round((1-4*np.abs(x-.5))*7.5)/7.5
def env(x,caida,ataque=.004,suelta=.03):
    t=np.arange(len(x))/S; e=np.minimum(t/ataque,1)*np.exp(-t*caida)
    e=np.round(e*15)/15                               # 16 volúmenes, sin más
    k=min(int(S*suelta),len(x)); e[-k:]*=np.linspace(1,0,k); return x*e
class Tema:
    def __init__(s,bpm,compases): s.n=60/bpm; s.x=np.zeros(int(S*s.n*4*compases)); s.R=np.random.default_rng(7)
    def pon(s,t,x,v):                                 # lo que se sale por el final vuelve por el principio: bucle sin costura
        i=int(S*s.n*t); j=np.arange(i,i+len(x))%len(s.x); np.add.at(s.x,j,x*v)
    def melodia(s,t0,txt,v=.16,ancho=.25,eco=True,caida=1.3):
        t=t0
        for p in txt.split():
            n,l=p.split(':'); l=float(l)
            if n!='-':
                x=env(pulso(hz(n),l*s.n*.96,ancho,1.),caida); s.pon(t,x,v)
                if eco: s.pon(t+.75,x,v*.3); s.pon(t+1.5,x,v*.12)
            t+=l
    def arpegio(s,t0,notas,pasos,cada=.5,v=.07,ancho=.125):
        for i in range(pasos): s.pon(t0+i*cada,env(pulso(hz(notas[i%len(notas)]),cada*s.n*1.6,ancho),5),v)
    def bajo(s,t0,txt,v=.3):
        t=t0
        for p in txt.split():
            n,l=p.split(':'); l=float(l)
            if n!='-': s.pon(t,env(onda(hz(n),l*s.n*.94),.9),v)
            t+=l
    def golpe(s,t,que,v):
        if que=='b': m=int(S*.14); q=np.arange(m)/S; x=np.sin(2*np.pi*(48*q+22*(1-np.exp(-q*40))/40*6))*np.exp(-q*22)
        else:
            l,c,paso={'c':(.16,24,3),'h':(.04,90,1)}[que]; m=int(S*l); r=s.R.choice([-1.,1.],m//paso+1).repeat(paso)[:m]; x=r*np.exp(-np.arange(m)/S*c)
        s.pon(t,x,v)
    def graba(s,n):
        x=np.convolve(s.x,[.2,.6,.2],'same'); x=x/np.abs(x).max()*.72; os.makedirs(D,exist_ok=True)
        with wave.open(os.path.join(D,n+'.wav'),'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(S); w.writeframes((x*32767).astype('<i2').tobytes())
        print(n,round(len(x)/S,1),'s')
AC=dict(Am=['A3','E4','C5','B4'],Em=['E3','B3','G4','D5'],F=['F3','C4','A4','E5'],C=['C4','G4','E5','D5'],Dm=['D3','A3','F4','C5'],G=['G3','D4','B4','A4'],E=['E3','B3','G#4','D5'],Bb=['A#3','F4','D5','A4'],Gm=['G3','D4','A#4','F4'],A=['A3','E4','G4','C#5'],Bm=['B3','F#4','D5','A4'],D=['D3','A3','F#4','E5'],Fm=['F3','C4','G#4','G4'])
RA=dict(Am='A2',Em='E2',F='F2',C='C3',Dm='D3',G='G2',E='E2',Bb='A#2',Gm='G2',A='A2',Bm='B2',D='D3',Fm='F2')
def casa():                                           # en casa: cajita de música cansada
    t=Tema(74,16); ac='Am Em F C Dm Am F E Am Em F C Dm F E Am'.split()
    for i,a in enumerate(ac): t.arpegio(i*4,AC[a]+AC[a][2:0:-1],8); t.bajo(i*4,f'{RA[a]}:3 {RA[a]}:1',.24)
    t.melodia(4,'-:1 B4:1 G4:.5 A4:.5 B4:1 C5:2.5 B4:.5 A4:1 G4:3 -:1 F4:1.5 A4:.5 D5:1 C5:1 B4:1 C5:.5 A4:2.5 -:1 A4:1 G4:1 F4:1 E4:3 -:1',.13)
    t.melodia(36,'E5:1.5 D5:.5 B4:2 C5:1.5 B4:.5 A4:1 E4:1 G4:3 -:1 F4:1 A4:1 C5:1.5 D5:.5 C5:1 A4:2 F4:1 G#4:1.5 B4:.5 E5:2 A4:4',.13); t.graba('humano_casa')
def calle():                                          # la calle de día: ritmo lento, manos en los bolsillos
    t=Tema(82,16); ac='Dm Bb F C Dm Bb Gm A Dm Bb F C Gm Bb A Dm'.split()
    for i,a in enumerate(ac):
        t.arpegio(i*4,[AC[a][0],AC[a][1],AC[a][2],AC[a][1],AC[a][3],AC[a][1]],8,v=.055); r=RA[a]; t.bajo(i*4,f'{r}:1.5 {r}:.5 -:.5 {r}:.5 {r}:1')
        for b,q,v in((0,'b',.5),(2.5,'b',.4),(1,'c',.11),(3,'c',.13)): t.golpe(i*4+b,q,v)
        for k in range(8): t.golpe(i*4+k*.5+(.08 if k%2 else 0),'h',.035 if k%2 else .05)
    t.melodia(8,'A4:1.5 G4:.5 F4:1 C4:1 E4:3 -:1 F4:1.5 G4:.5 A4:2 A#4:1 A4:1 F4:2 G4:1.5 A4:.5 A#4:1 D5:1 C#5:2 A4:2',.12,.5)
    t.melodia(36,'D5:1.5 C5:.5 A#4:1 A4:1 A4:1 C5:1 F4:2 G4:3 E4:1 D4:1 G4:1 A#4:1.5 A4:.5 D5:2 C5:1 A#4:1 A4:1.5 G4:.5 E4:2 D4:4',.12,.5); t.graba('humano_calle')
def noche():                                          # de noche: casi vacío, con farolas lejos
    t=Tema(62,16); ac='Am F Dm E Am C Fm C Am F Dm E F G Em Am'.split()
    for i,a in enumerate(ac):
        t.bajo(i*4,f'{RA[a]}:4',.26); n=AC[a]
        for k,x in((.5,n[1]),(1.5,n[2]),(2.75,n[3])): t.pon(i*4+k,env(pulso(hz(x),2*t.n,.125),2.2),.07); t.pon(i*4+k+1,env(pulso(hz(x),2*t.n,.125),2.2),.025)
        t.golpe(i*4,'b',.3); t.golpe(i*4+2,'c',.045)
    t.melodia(0,'E5:3 -:1 C5:2 A4:2 F4:3 E4:1 G#4:4 A4:3 B4:1 C5:2 G4:2 G#4:2 C5:2 G4:4',.1,.25,caida=.9)
    t.melodia(36,'A4:2 C5:2 D5:3 C5:1 B4:4 A4:2 C5:1 E5:1 D5:3 B4:1 G4:2 B4:2 A4:4',.1,.25,caida=.9); t.graba('humano_noche')
if __name__=='__main__': casa(); calle(); noche()
