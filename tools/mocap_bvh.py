#!/usr/bin/env python3
"""Lee capturas de movimiento BVH (esqueleto de CMU) y las pasa a los 15 huesos de gente3d.py.
Los BVH no van en el repositorio (son cientos de MB): los trozos elegidos quedan ya convertidos en tools/mocap/*.npz. Ver tools/mocap/LICENCIA.md."""
import numpy as np, re, sys
V=lambda *a: np.array(a,np.float64)
def _rot(eje,g):
    c,s=np.cos(g),np.sin(g); o=np.zeros_like(c); u=np.ones_like(c)
    f={'X':[u,o,o,o,c,-s,o,s,c],'Y':[c,o,s,o,u,o,-s,o,c],'Z':[c,-s,o,s,c,o,o,o,u]}[eje]; return np.stack(f,-1).reshape(g.shape+(3,3))
def minima(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c+1e-9)
def lee(ruta,cada=4):
    """Giro global de cada articulación y sitio de todas, a 30 por segundo."""
    L=open(ruta,encoding='latin1').read().split('MOTION'); nom=[];pad=[];off=[];can=[];pila=[];k=0;fin=False
    for l in L[0].splitlines():
        p=l.split()
        if not p: continue
        if p[0] in('ROOT','JOINT'): nom.append(re.sub(r'\W','_',p[1])); pad.append(pila[-1] if pila else -1); pila.append(len(nom)-1); off.append(None); can.append([])
        elif p[0]=='End': pila.append(-2)
        elif p[0]=='}': pila.pop()
        elif p[0]=='OFFSET' and pila[-1]>=0: off[pila[-1]]=V(*map(float,p[1:4]))
        elif p[0]=='CHANNELS': can[pila[-1]]=p[2:]
    filas=L[1].strip().splitlines()[2:][::cada]; D=np.array([np.fromstring(f,sep=' ') for f in filas]); G={};P={};c=0
    for i,n in enumerate(nom):
        R=np.broadcast_to(np.eye(3),(len(D),3,3)); T=np.broadcast_to(off[i],(len(D),3)).copy(); t=np.zeros((len(D),3))
        for q in can[i]:
            x=D[:,c]; c+=1
            if q[1:]=='position': t[:,'XYZ'.index(q[0])]=x
            else: R=R@_rot(q[0],np.radians(x))
        if pad[i]<0: G[n]=R; P[n]=t
        else: q=nom[pad[i]]; G[n]=G[q]@R; P[n]=P[q]+np.einsum('fij,j->fi',G[q],T[0])
    O=dict(zip(nom,off)); return G,P,O
def huesos(ruta,cada=4):
    """{hueso: giros (fotogramas,3,3)}, recorrido de la cadera en largos de pierna, y sitios para mirar."""
    G,P,O=lee(ruta,cada); H={'cad':G['Hips'],'pecho':G['Spine1'],'cab':G['Head']}; B=V(0,-1,0)
    for s,l in((0,'Right'),(1,'Left')):
        for h,j,hijo in(('brazo','Arm','ForeArm'),('ante','ForeArm','Hand'),('mano','Hand','HandIndex1'),('muslo','UpLeg','Leg'),('pierna','Leg','Foot')): H['%s%d'%(h,s)]=G[l+j]@minima(B,O[l+hijo])
        H['pie%d'%s]=G[l+'Foot']
    pierna=np.linalg.norm(O['LeftLeg'])+np.linalg.norm(O['LeftFoot']); return H,P['Hips']/pierna,P
def figura(P,f):
    C=[('Hips','Spine1'),('Spine1','Head')]
    for l in('Left','Right'): C+=[('Spine1',l+'Arm'),(l+'Arm',l+'ForeArm'),(l+'ForeArm',l+'Hand'),('Hips',l+'UpLeg'),(l+'UpLeg',l+'Leg'),(l+'Leg',l+'Foot'),(l+'Foot',l+'ToeBase')]
    return [(a,P[a][f],P[b][f]) for a,b in C]
def hoja(ruta,marcas,salida,ancho=150,frente=None):
    """Monigotes de control: una casilla por fotograma, de perfil respecto a hacia dónde mira."""
    from PIL import Image,ImageDraw
    G,P,O=lee(ruta); col=min(13,len(marcas)); I=Image.new('RGB',(col*ancho,((len(marcas)-1)//col+1)*ancho),'#222'); d=ImageDraw.Draw(I)
    z=G['Hips'][marcas[0]]@V(0,0,1); z[1]=0; z/=np.linalg.norm(z); x=np.cross(V(0,1,0),z); eje=z*.85+x*.5; E=ancho/40; su=min(P[q][marcas].reshape(-1,3)[:,1].min() for q in('LeftToeBase','RightToeBase'))
    for k,f in enumerate(marcas):
        cx,cy=k%col*ancho+ancho/2,(k//col+1)*ancho-8; h=P['Hips'][f]*V(1,0,1)
        for a,p,q in figura(P,f): d.line([(cx+(p-h)@eje*E,cy-(p[1]-su)*E),(cx+(q-h)@eje*E,cy-(q[1]-su)*E)],fill={'L':'#f84','R':'#4cf'}.get(a[0],'#eee'),width=3)
        d.text((k%col*ancho+4,k//col*ancho+2),str(f),fill='#aaa')
    I.save(salida)
