"""Sintetiza todos los sonidos (originales, sin muestras ajenas): python3 tools/sonidos.py"""
import numpy as np,wave,os
S=22050; R=np.random.default_rng(7); D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio')
t=lambda s:np.arange(int(S*s))/S
def graba(n,x,pico=.8):
    x=np.asarray(x,float); x=x/max(1e-9,np.abs(x).max())*pico
    with wave.open(f'{D}/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(S); w.writeframes((x*32767).astype('<i2').tobytes())
def banda(x,a,b):
    f=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/S); m=1/(1+(a/np.maximum(q,1))**4)/(1+(q/b)**4); return np.fft.irfft(f*m,len(x))
dec=lambda s,k:np.exp(-t(s)*k)
def ruido(s): return R.standard_normal(int(S*s))
def bucle_lluvia():
    n=S*10; x=banda(R.standard_normal(n),500,5200)*.5+banda(R.standard_normal(n),80,350)*.6     # el filtrado circular hace que el bucle no chasquee
    for _ in range(420):
        i=R.integers(n); l=int(S*.012); g=np.sin(2*np.pi*R.uniform(1400,3800)*np.arange(l)/S)*np.exp(-np.arange(l)/(S*.0025))*R.uniform(.5,2.5); x[(i+np.arange(l))%n]+=g
    return x
def bucle_tono(fs,s,mod):
    x=0
    for f,a in fs: f=round(f*s)/s; x=x+a*np.sin(2*np.pi*f*t(s)+R.uniform(0,6))*(1+.5*np.sin(2*np.pi*round(mod*s)/s*t(s)*R.integers(1,3)))
    return x+banda(ruido(s),60,240)*.25
def nudillo(): return banda(ruido(.16),120,900)*dec(.16,45)+np.sin(2*np.pi*150*t(.16))*dec(.16,38)*.9
def golpes():
    x=np.zeros(int(S*2.4))
    for k,v in((.05,1),(.75,.95),(1.45,1.1)): g=nudillo()*v; i=int(S*k); x[i:i+len(g)]+=g
    e=np.zeros(len(x)+S//2); e[:len(x)]+=x
    for d,a in((.07,.3),(.13,.18),(.21,.1)): j=int(S*d); e[j:j+len(x)]+=x*a
    return e
if __name__=='__main__':
    os.makedirs(D,exist_ok=True)
    graba('lluvia',bucle_lluvia(),.7); graba('zumbido',bucle_tono([(55,1),(55.5,.8),(82.4,.5),(110,.25),(164.8,.12)],12,.125),.7); graba('casa',bucle_tono([(100,.5),(200,.3),(300,.1)],8,.25),.5)
    graba('paso',banda(ruido(.09),90,700)*dec(.09,60),.7); graba('voz',np.sign(np.sin(2*np.pi*210*t(.035)))*dec(.035,70),.5)
    graba('mover',np.sin(2*np.pi*520*t(.04))*dec(.04,90)); graba('aceptar',np.sin(2*np.pi*(330+900*t(.12))*t(.12))*dec(.12,28)); graba('atras',np.sin(2*np.pi*(360-900*t(.1))*t(.1))*dec(.1,30))
    graba('clic',banda(ruido(.05),900,4500)*dec(.05,140)); graba('golpes',golpes(),.95); graba('golpe',banda(ruido(.5),40,500)*dec(.5,12)+np.sin(2*np.pi*70*t(.5))*dec(.5,11),.95)
    graba('puerta',np.concatenate([banda(ruido(.05),700,4000)*dec(.05,90)*.5,np.zeros(S//12),banda(ruido(.35),50,600)*dec(.35,16)]),.8)
    c=np.zeros(int(S*.5)); 
    for k in range(9): g=banda(ruido(.05),2200,6500)*dec(.05,110); i=int(S*(.01+k*.045)); c[i:i+len(g)]+=g*R.uniform(.4,1)
    graba('cadena',c,.6); graba('telefono',banda(ruido(1.2),300,2600)*(.4+.6*np.abs(np.sin(2*np.pi*1.3*t(1.2))))*np.minimum(1,(1.2-t(1.2))*4),.5)
    graba('motor',banda(ruido(2.6),40,420)*np.sin(np.pi*t(2.6)/2.6)**2,.7); graba('claxon',(np.sign(np.sin(2*np.pi*392*t(.35)))+np.sign(np.sin(2*np.pi*494*t(.35))))*np.minimum(1,(.35-t(.35))*12),.4)
    graba('ascensor',(banda(ruido(1.1),50,300)*.6+np.sin(2*np.pi*92*t(1.1))*.5)*np.minimum(1,np.minimum(t(1.1)*8,(1.1-t(1.1))*6)),.6); graba('timbre',(np.sin(2*np.pi*880*t(.7))+.4*np.sin(2*np.pi*1760*t(.7)))*dec(.7,7),.5)
    g=np.zeros(int(S*.7)); 
    for k in range(4): q=banda(ruido(.09),90,700)*dec(.09,60); i=int(S*(.02+k*.16)); g[i:i+len(q)]+=q*(1-.15*k)
    graba('escalera',g,.7)
    s=3.2; x=np.sin(2*np.pi*(110*np.exp(-t(s)*.5))*t(s))*dec(s,1.1)+banda(ruido(s),40,300)*dec(s,1.6)*.8
    for k in(0,.9,2.0): g=np.sin(2*np.pi*48*t(.3))*dec(.3,14); i=int(S*k); x[i:i+len(g)]+=g*1.6
    graba('muerte',x,.9); print('Sonidos generados')
    graba('aire',banda(ruido(.22),500,2600)*np.sin(np.pi*t(.22)/.22)**3,.6); graba('bloqueo',banda(ruido(.18),120,1400)*dec(.18,30)+np.sin(2*np.pi*190*t(.18))*dec(.18,34)*.6,.85); graba('corte',banda(ruido(.26),1400,6500)*dec(.26,26)*.8+banda(ruido(.26),60,420)*dec(.26,20),.85)
    q=banda(ruido(.42),180,1500)*np.sin(np.pi*t(.42)/.42)**.7*.5; g=banda(ruido(.09),70,800)*dec(.09,50); q[-len(g):]+=g*1.3; graba('cajon',q,.6); graba('tela',banda(ruido(.34),700,4200)*np.sin(np.pi*t(.34)/.34)**2,.4)
    graba('soplo',banda(ruido(.5),350,2400)*np.sin(np.pi*t(.5)/.5)**2,.45); x=np.zeros(int(S*.9))
    for k in range(3): g=banda(ruido(.13),160,900)*np.sin(np.pi*t(.13)/.13)*(1+.6*np.sin(2*np.pi*34*t(.13))); i=int(S*(.04+k*.28)); x[i:i+len(g)]+=g
    graba('trago',x,.45); x=np.zeros(int(S*.9))
    for k in range(4): g=banda(ruido(.08),900,4800)*dec(.08,40); i=int(S*(.03+k*.21)); x[i:i+len(g)]+=g*R.uniform(.6,1)
    graba('mordisco',x,.4); graba('muelle',banda(ruido(.5),60,500)*dec(.5,9)+np.sin(2*np.pi*(150+40*np.sin(2*np.pi*7*t(.5)))*t(.5))*dec(.5,9)*.2,.6)
    # golpes de una pelea: chasquido de la piel, el bulto del cuerpo y algo de ropa. Siempre al final: así los de arriba salen iguales
    graba('golpe_seco',banda(ruido(.22),900,5200)*dec(.22,75)*.55+banda(ruido(.22),90,620)*dec(.22,30)+np.sin(2*np.pi*(95+70*dec(.22,40))*t(.22))*dec(.22,26)*.8,.95)
    x=banda(ruido(.5),700,4200)*dec(.5,60)*.5+banda(ruido(.5),50,480)*dec(.5,15)+np.sin(2*np.pi*(48+80*dec(.5,26))*t(.5))*dec(.5,10)*1.4; graba('golpe_gordo',np.tanh(x/np.abs(x).max()*2.2),.98)
    x=banda(ruido(.4),1800,7500)*np.minimum(1,t(.4)*60)*dec(.4,38)*.7+banda(ruido(.4),110,700)*dec(.4,22)*.9; i=int(S*.05); g=banda(ruido(.3),250,1500)*dec(.3,18)*(1+.7*np.sin(2*np.pi*46*t(.3)))*.5; x[i:i+len(g)]+=g; graba('punyalada',x,.92)
    x=np.zeros(int(S*.9))
    for k,v in((0,1),(.11,.7),(.19,.45)): g=(banda(ruido(.4),40,380)*dec(.4,13)+np.sin(2*np.pi*52*t(.4))*dec(.4,12))*v; i=int(S*k); x[i:i+len(g)]+=g
    graba('cae_cuerpo',x+banda(ruido(.9),500,2600)*dec(.9,9)*.12,.95)
    x=np.zeros(int(S*.42))      # un latido, oído por dentro
    for k,v in((0,1),(.17,.62)): g=np.sin(2*np.pi*(44+26*dec(.24,30))*t(.24))*dec(.24,17)*v*np.minimum(1,t(.24)*90); i=int(S*k); x[i:i+len(g)]+=g
    graba('latido',x,.9)
    s=2.6; f=np.where(t(s)%1.3<.65,435,580); ph=2*np.pi*np.cumsum(f)/S; graba('sirena',banda(np.sign(np.sin(ph))*.5+np.sin(ph),200,1500)*np.minimum(1,np.minimum(t(s)*3,(s-t(s))*3)),.6)
