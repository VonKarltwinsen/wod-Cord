#!/usr/bin/env python3
"""Recorta y limpia los movimientos elegidos y los deja en tools/mocap/*.npz. Uso: python3 tools/mocap_trozos.py CARPETA_DATA
Para sumar uno: se mira con mocap_bvh.hoja, se apunta aquí y se añade a ANIM en gente3d.py."""
import sys,os,numpy as np; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import mocap_bvh as B
# nombre: (captura, desde, hasta, clase, fotogramas al salir)     a 30 por segundo; 'bucle' empalma el final con el principio
TROZOS=dict(andar=('35_01',6,40,'bucle',24),trote=('16_35',7,31,'bucle',20),correr=('09_01',4,26,'bucle',20),guardia=('13_17',1051,1082,'bucle',31),
  jab=('14_01',244,256,'golpe',13),cruzado=('14_03',345,368,'golpe',24),gancho=('14_01',402,424,'golpe',23),cuerpo=('14_03',869,880,'golpe',12),
  caida=('90_18',17,70,'suelta',54),levanta=('140_08',20,185,'suelta',83),salto=('16_01',17,58,'salto',42),
  anda_viejo=('91_21',622,684,'bucle',26),anda_triste=('91_14',203,247,'bucle',24),anda_cojo=('91_24',635,703,'bucle',28),anda_rastra=('91_25',669,709,'bucle',26),anda_herido=('91_26',106,147,'bucle',24),anda_bebido=('91_09',210,284,'bucle',34),
  anda_chulo=('91_23',159,201,'bucle',24),anda_fuerte=('17_08',265,316,'bucle',24),anda_vivo=('91_22',176,207,'bucle',24),anda_timido=('91_20',452,496,'bucle',24),anda_coqueto=('91_30',577,630,'bucle',24),
  quieto=('18_08',120,240,'bucle',40),hablar=('18_08',298,408,'bucle',73),discutir=('18_10',34,108,'bucle',49),telefono=('79_36',62,90,'bucle',14),esperar=('137_28',560,668,'bucle',36))
DERECHOS=('quieto','hablar','discutir','telefono','esperar')
ORDEN=['cad','pecho','cab']+[h+str(s) for s in(0,1) for h in('brazo','ante','mano','muslo','pierna','pie')]
def ortogonal(R): U,_,Vt=np.linalg.svd(R); return U@Vt
def recorta(data,nom):
    c,a,b,clase,n=TROZOS[nom]; H,cad,P=B.huesos('%s/%03d/%s.bvh'%(data,int(c[:-3]),c)); R=np.stack([H[h] for h in ORDEN],1); k=8; L=b-a
    z=R[a:b+1,ORDEN.index('cab') if clase in('golpe',) or nom=='guardia' else 0][:,:,2].mean(0)
    if nom in('caida','levanta'): z=R[a if nom=='caida' else b,0][:,2]
    Y=B._rot('Y',np.array([-np.arctan2(z[0],z[2])]))[0]; R=Y@R; cad=cad@Y.T; q=lambda i: R[i].copy(); p=lambda i: cad[i].copy(); S=[q(i) for i in range(a,b+1)]; C=[p(i) for i in range(a,b+1)]; paso=0.
    if clase=='bucle':
        av=C[-1]-C[0]; av[1]=0; paso=float(np.hypot(av[0],av[2])); k=min(k,a)
        for i in range(L+1): C[i]=C[i]-av*i/L
        for j in range(k):                                      # los últimos se van pareciendo a los de antes del principio
            i=L-j; w=.5+.5*np.cos(np.pi*(j/k)); f=a-j; S[i]=ortogonal(S[i]*(1-w)+R[f]*w); g=p(f)-(-av)*0; g=g+av*j/L-np.array([0,0,0]); C[i]=C[i]*(1-w)+g*w
        t=np.arange(n)*L/n
    else:
        if clase!='suelta':
            av=(C[-1]-C[0])*[1,0,1]
            for i in range(L+1): C[i]=C[i]-av*i/L
        t=np.linspace(0,L,n)
    S=np.array(S); C=np.array(C)
    if nom=='hablar':                                                    # manos que acompañan, no que dirigen el tráfico
        for h in('brazo0','brazo1','ante0','ante1'): j=ORDEN.index(h); S[:,j]=ortogonal(S[:,j]*.62+ortogonal(S[:3,j].mean(0))*.38)
    if nom in DERECHOS or nom in('andar','trote','correr') or nom[:5]=='anda_' and nom not in('anda_triste','anda_rastra','anda_herido'):               # la cabeza captada mira al suelo: se levanta lo justo
        j=ORDEN.index('cab'); m=S[:,j,:,2].mean(0); g=np.clip(-np.arcsin(np.clip(m[1],-1,1))-.02,0,.45); S[:,j]=S[:,j]@B._rot('X',np.array([-g]))[0]
    if nom in DERECHOS:                                                  # y el cuerpo, a plomo: se endereza entero menos los pies
        v=(S[:,0,:,1].mean(0)+S[:,ORDEN.index('muslo0'),:,1].mean(0)+S[:,ORDEN.index('muslo1'),:,1].mean(0)+S[:,ORDEN.index('pierna0'),:,1].mean(0)+S[:,ORDEN.index('pierna1'),:,1].mean(0)+2*S[:,1,:,1].mean(0)); v/=np.linalg.norm(v); w=np.cross(v,[0,1,0]); K=np.array([[0,-w[2],w[1]],[w[2],0,-w[0]],[-w[1],w[0],0]]); E=np.eye(3)+K+K@K/(1+v[1])
        for j,h in enumerate(ORDEN):
            if h[:3]!='pie' or h[:6]=='pierna': S[:,j]=E@S[:,j]
    C-=(C.mean(0) if clase=='bucle' else C[0] if nom!='levanta' else C[-1])*[1,0,1]; i=np.minimum(t.astype(int),L-1); f=(t-i)[:,None,None,None]
    return dict(giros=ortogonal(S[i]*(1-f)+S[i+1]*f).astype(np.float32),cadera=(C[i]*(1-f[...,0,0])+C[i+1]*f[...,0,0]).astype(np.float32),paso=np.float32(paso))
if __name__=='__main__':
    d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'mocap')
    for n in TROZOS: q=recorta(sys.argv[1],n); np.savez_compressed('%s/%s.npz'%(d,n),**q); print(n,q['giros'].shape[0],'paso %.2f'%q['paso'])
