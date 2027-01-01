"""El esqueleto de las personas: medidas de cada cuerpo y postura de partida. Lo usa gente3d.py."""
import math
import numpy as np
ANIM=dict(quieto=6)
V=lambda *a: np.array(a,np.float32)
def rot(v,ang):                                  # giro en torno a la vertical: positivo, hacia la izquierda de la persona
    c,s=math.cos(ang),math.sin(ang); return V(v[0]*c+v[2]*s,v[1],-v[0]*s+v[2]*c)
# ---------------------------------------------------------------- esqueleto
class Cuerpo:
    def __init__(s,tipo):
        s.tipo=tipo; f=tipo=='f'; g=tipo=='g'
        s.hombro=3.55 if f else (4.5 if g else 4.35); s.cadera=1.75; s.alto=-.9 if f else 0
        s.torso=(2.1,1.72) if f else ((3.0,3.3) if g else (2.62,2.08)); s.brazo=.88 if f else (1.3 if g else 1.12); s.muslo=1.62 if f else (1.95 if g else 1.68); s.cab=3.75; s.ec=.60 if f else .635
def rodilla(h,a,l1,l2,adel):
    d=a-h; L=min(float(np.linalg.norm(d)),l1+l2-.05); u=d/max(float(np.linalg.norm(d)),1e-6); x=(l1*l1-l2*l2+L*L)/(2*L); y=math.sqrt(max(0,l1*l1-x*x))
    n=adel-u*float(np.dot(adel,u)); n/=max(float(np.linalg.norm(n)),1e-6); return h+u*x+n*y,h+u*L
def pose(c,anim,i):
    n=ANIM[anim]; t=i/n; T=2*math.pi; J={}
    baja=0; inclina=0; gc=gh=0; cab=V(0,0,0); gira=0
    pies=[V(s*1.6,0,0) for s in(-1,1)]; punta=[0,0]; br=[]
    if anim in('quieto','hablar','movil'):
        resp=.5-.5*math.cos(T*t); br=[(.05,.14+.03*resp,.26,-.05)]*2                     # (adelante, abierto, codo, gira)
        baja=.18*resp; cab=V(0,0,0); pies=[V(-1.65,0,.4),V(1.75,0,-.6)]
        if anim=='hablar':
            a=math.sin(T*t); b=math.sin(T*t*2+.6); br=[(.10,.06,.2,0),(.20+.14*a,.20+.08*b,1.75+.35*b,.15)]; gira=.10*math.sin(T*t); cab=V(0,.15*b,.2)
        if anim=='movil': br=[(.12,.05,.2,0),(.72,.02,1.75+.04*math.sin(T*t),-.55)]; cab=V(0,-.35,1.0)
    elif anim=='andar' or anim=='correr':
        corre=anim=='correr'; D,apoyo,sube=(50,.34,4.0) if corre else (22.5,.56,1.7); A=D*apoyo/2
        for s in(0,1):
            p=(t+.5*s)%1
            if p<apoyo: q=p/apoyo; z=A-2*A*q; y=max(0,(q-.72)/.28)**2*1.5; punta[s]=-.35*max(0,1-q*4)+.95*max(0,(q-.7)/.3)
            else: q=(p-apoyo)/(1-apoyo); e=q*q*(3-2*q); z=-A+2*A*e; y=sube*math.sin(math.pi*min(1,q*1.06))**1.2+1.5*max(0,1-q*3)**2; punta[s]=.95*max(0,1-q*2.2)-.35*max(0,(q-.6)/.4)
            pies[s]=V((-1,1)[s]*(1.0 if corre else 1.15),max(0,y),z+(1.2 if corre else .3))
        f=math.cos(T*t); baja=(.95 if corre else .55)+(.95 if corre else .42)*math.cos(2*T*t+(2.4 if corre else 0)); inclina=.24 if corre else .05
        gc=-.16*f; gh=.20*f; k=(.80,1.5) if corre else (.40,.28)
        br=[(-k[0]*f*(1 if s==0 else -1)+(.1 if corre else .06),.10 if corre else .07,k[1]+(.25*max(0,-f*(1 if s==0 else -1))),.1 if corre else 0) for s in(0,1)]
        cab=V(0,0,.5 if corre else .2)
    elif anim=='sentado':
        resp=.5-.5*math.cos(T*t); baja=8.2-.1*resp; pies=[V(-1.9,0,6.4),V(2.0,0,6.0)]; br=[(.62,.10,.55,-.15),(.58,.10,.6,-.15)]; inclina=.02
    al=c.alto; zc=-1.2 if anim=='sentado' else 0
    cad=V(0,16.6+al-baja,zc); J['cad']=cad; J['gc']=gc; J['gh']=gh
    arr=V(0,math.cos(inclina),math.sin(inclina)); J['cin']=cad+arr*2.6; J['pecho']=cad+arr*(7.5+al*.3); J['cuello']=cad+arr*(10.4+al*.3); J['arr']=arr
    J['cab']=J['cuello']+arr*3.0+cab*.7; J['gcab']=gira
    J['hom']=[]; J['codo']=[]; J['mano']=[]; J['ing']=[]; J['rod']=[]; J['tob']=[]; J['pun']=[]
    for s,sg in((0,-1),(1,1)):
        h=J['pecho']+arr*.75+rot(V(sg*(c.hombro-c.brazo*.55),0,0),gh); a,ab,co,gi=br[s]
        d1=V(sg*math.sin(ab),-math.cos(ab)*math.cos(a),math.sin(a)*math.cos(ab)); d1=rot(d1,gh*.6); e=h+d1*(5.6+al*.4)
        a2=a+co; d2=V(sg*(math.sin(ab*.5)+gi),-math.cos(a2),math.sin(a2)); d2/=np.linalg.norm(d2); d2=rot(d2,gh*.6); m=e+d2*(5.0+al*.4)
        J['hom'].append(h); J['codo'].append(e); J['mano'].append(m)
        ing=cad+rot(V(sg*c.cadera,-.3,0),gc); tob=pies[s]+V(0,1.55,0)+rot(V(0,0,0),gc); pt=punta[s]
        if pt>0: tob=tob+V(0,pt*1.2,0)
        r,tb=rodilla(ing,tob,7.55+al*.5,7.55+al*.5,V(sg*.08,0,1)); J['ing'].append(ing); J['rod'].append(r); J['tob'].append(tb); J['pun'].append(tb+V(sg*.4,-.7-2.1*math.sin(pt),.3+2.2*math.cos(pt)))
    return J
# ---------------------------------------------------------------- volúmenes: cada uno es (material, función de distancia)
