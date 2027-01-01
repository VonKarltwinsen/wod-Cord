"""Casillas de 16x16: suelos, paredes y remates de muro."""
import random,json
from PIL import Image
from lienzo import *
T={}
def suelo_parquet(v):
    l=L(16,16,'m2'); R=random.Random(10+v)
    for f in range(4):
        y=f*4; off=[0,8,4,12][f]
        c=R.choice(['m2','m2','m3']); l.r(0,y,16,4,c)
        if R.random()<.5: l.r(off if off<12 else 0,y,8,4,'m3' if c=='m2' else 'm2')
        l.hl(0,y+3,16,'m1'); l.vl(off,y,4,'m1')
        if c=='m3' and R.random()<.6: l.hl((off+2)%12,y,4,'m4')
        l.veta(0,y+1,16,2,'m2',v*7+f,dens=.10)
    if v==3: l.ln(3,9,8,11,'m0'); l.p(9,11,'m0')
    return l
def suelo_hidraulico(v):
    l=L(16,16,'v3')          # baldosa hidráulica andaluza de 16
    for x in range(16):
        for y in range(16):
            a=abs(x-7.5); b=abs(y-7.5); d=a+b
            c='v3'
            if d<3.2: c='r2'
            elif d<5: c='v4'
            elif abs(a-b)<1.1 and d<12: c='p0'
            elif d>12.5: c='n3'
            elif d>11: c='v1'
            elif (x+y)%2==0 and 7<d<9: c='v2'
            l.p(x,y,c)
    l.hl(0,15,16,'v0'); l.vl(15,0,16,'v0')
    if v==1: l.ruido(0,0,16,16,'v1',.05,4)
    if v==2: l.ln(2,3,7,9,'n3'); l.ln(7,9,6,14,'n3')
    return l
def suelo_bano(v):
    l=L(16,16)
    for x in range(16):
        for y in range(16): l.p(x,y,'k3' if (x//8+y//8)%2 else 'k1')
    for k in(0,8):
        for z in(0,8):
            l.hl(k,z,8,'k4' if (k//8+z//8)%2 else 'k2'); l.hl(k,z+7,8,'k0'); l.vl(k+7,z,8,'k0')
    if v==1: l.ruido(0,0,16,16,'g1',.05,9)
    if v==2: l.r(8,0,7,7,'k2'); l.ln(9,1,14,5,'k0')
    return l
def suelo_terrazo(v,base='v2',osc='v1',cla='v4'):
    l=L(16,16,base); l.ruido(0,0,16,16,osc,.10,20+v); l.ruido(0,0,16,16,cla,.04,40+v); l.ruido(0,0,16,16,'m3',.03,60+v)
    l.hl(0,15,16,osc); l.vl(15,0,16,osc)
    return l
def suelo_marmol(v):
    l=L(16,16,'k4'); l.ruido(0,0,16,16,'h1',.10,30+v); R=random.Random(50+v)
    for _ in range(2): x,y=R.randrange(16),R.randrange(16); [l.p((x+k+R.randint(0,1))%15,(y+k//2)%15,'k3') for k in range(9)]
    l.hl(0,0,15,'k5'); l.ln(3,11,6,8,'k5'); l.hl(0,15,16,'k2'); l.vl(15,0,16,'k2'); return l
def suelo_balcon(v):
    l=L(16,16,'m3')
    for f in(0,8):
        for k in(0,8):
            l.r(k,f,8,8,random.Random(f+k*3+v).choice(['m3','m3','m4'])); l.hl(k,f,8,'m4'); l.hl(k,f+7,8,'m1'); l.vl(k+7,f,8,'m1')
    l.ruido(0,0,16,16,'m2',.1,v)
    return l
# --- paredes: 32 px de alto (2 casillas), de 16 de ancho, con variantes ---
def sombra_techo(l):
    l.trama(0,0,l.w,1,'n1',1); l.trama(0,1,l.w,2,'n1',2); l.trama(0,3,l.w,1,'n1',4)
def zocalo(l,c,c2): 
    l.r(0,27,l.w,5,c); l.hl(0,27,l.w,c2); l.hl(0,31,l.w,'n0'); l.hl(0,30,l.w,'n1')
def pared_damasco(v):        # dormitorio: papel pintado ojival
    l=L(16,32,'r1')
    dib=['.......##.......','......#..#......','.....#.##.#.....','....#.####.#....','...#..####..#...','..#..#.##.#..#..','..#.#..##..#.#..','...#...##...#...',
         '....#..##..#....','.....#.##.#.....','......####......','.....#.##.#.....','....#..##..#....','.......##.......','................','#......##......#']
    for y in range(32):
        for x in range(16):
            if dib[y%16][x]=='#': l.p(x,y,'r2')
    if v==1: l.poli([(3,5),(9,4),(10,11),(6,14),(4,12)],'v1'); l.ln(3,5,4,12,'h0'); l.ln(4,12,6,14,'h1'); l.ruido(4,5,5,7,'v2',.2,3)   # papel arrancado
    if v==2: l.ln(11,4,13,12,'r0'); l.ln(13,12,12,20,'r0')
    sombra_techo(l); zocalo(l,'m1','m3'); return l
def pared_yeso(v):           # salón: gotelé ahumado con desconchones
    l=L(16,32,'v1'); l.ruido(0,0,16,32,'v2',.10,70+v); l.ruido(0,0,16,32,'v0',.10,80+v)
    for y in range(18,27): l.ruido(0,y,16,1,'v0',(y-17)*.035,y+v)
    if v==1: l.ln(4,4,7,10,'n3'); l.ln(7,10,5,16,'n3'); l.ln(7,10,11,13,'n3')
    if v==2: l.ln(12,3,10,9,'n3'); l.ln(10,9,13,15,'n3'); l.ln(13,15,11,22,'v0'); l.ruido(7,12,8,12,'v0',.22,5)
    sombra_techo(l); zocalo(l,'n3','v1'); return l
def pared_azulejo(v,a='h1',b='h0',cen='g2',alto=9):   # cocina y baño: azulejo hasta media pared
    l=L(16,32,'v1'); l.ruido(0,0,16,alto,'v2',.1,90+v); l.ruido(0,0,16,alto,'v0',.08,91+v)
    l.r(0,alto,16,2,cen); l.trama(0,alto,16,2,'n2',4); 
    for f in range(alto+2,31,5):
        for k in range(0,16,8):
            l.r(k,f,8,5,a); l.hl(k,f+4,8,b); l.vl(k+7,f,5,b); l.p(k+1,f+1,'h3' if a=='h1' else 'a4')
    if v==1: l.r(8,alto+7,7,4,b); l.ln(9,alto+7,13,alto+10,'n3')
    if v==2: l.r(0,alto+2,7,4,cen); l.p(3,alto+3,a); l.p(2,alto+4,a); l.p(4,alto+4,a); l.p(3,alto+5,a)
    l.hl(0,30,16,b); l.hl(0,31,16,'n0'); sombra_techo(l); return l
def franja(l,y,h): l.r(0,y,16,h,'#8b9097'); l.ruido(0,y,16,h,'#787d84',.25,y); l.ruido(0,y,16,h,'#adb1b6',.2,y+1)
def pared_portal(v):         # el portal: piedra crema, más dorada abajo, entre franjas de granito
    l=L(16,32,'#dfdcd2'); l.r(0,5,16,11,'#e9d3b2'); l.r(0,16,16,11,'#dab17c')
    for y in range(5,27): l.ruido(0,y,16,1,'#f0dfc2' if y<16 else '#e6c592',.3,y+v); l.ruido(0,y,16,1,'#d8bd95' if y<16 else '#c99e66',.18,y+v+40)
    if v==1: l.vl(15,6,9,'#cdb188'); l.vl(15,18,9,'#b98d58')
    franja(l,4,2); franja(l,16,2); franja(l,27,5); l.hl(0,31,16,'n2'); l.hl(0,27,16,'#adb1b6'); l.trama(0,0,16,2,'n1',2); return l
def pared_rellano(v):        # las plantas: pintura blanca y rodapié de granito
    l=L(16,32,'#dcd8cc'); l.ruido(0,0,16,27,'#e6e3d9',.15,v+5); l.ruido(0,0,16,27,'#cfcabd',.10,v+6)
    if v==2: l.ln(10,3,12,11,'#b9b3a6')
    franja(l,27,5); l.hl(0,31,16,'n2'); l.hl(0,27,16,'#adb1b6'); sombra_techo(l); return l
def remate(mask):            # cara superior del muro; mask: lados con hueco N=1 E=2 S=4 O=8
    l=L(16,16,'n1'); l.ruido(0,0,16,16,'n2',.05,mask)
    if mask&1: l.hl(0,0,16,'v1'); l.hl(0,1,16,'n2')
    if mask&4: l.hl(0,15,16,'v2'); l.hl(0,14,16,'n3')
    if mask&2: l.vl(15,0,16,'v1'); l.vl(14,0,16,'n2')
    if mask&8: l.vl(0,0,16,'v1'); l.vl(1,0,16,'n2')
    return l
def genera(d):
    import arte_calle
    it=arte_calle.casillas()          # primero: las animadas necesitan ir seguidas en la misma fila
    for n,f,k in[('parquet',suelo_parquet,4),('hidraulico',suelo_hidraulico,3),('bano',suelo_bano,3),('terrazo',suelo_terrazo,3),('balcon',suelo_balcon,2),
                 ('marmol',suelo_marmol,3)]:
        for v in range(k): it.append((f'suelo/{n}/{v}',f(v)))
    for n,f in[('damasco',pared_damasco),('yeso',pared_yeso),('cocina',pared_azulejo),('bano',lambda v:pared_azulejo(v,'a3','a2','r2',5)),('portal',pared_portal),('rellano',pared_rellano),('hormigon',arte_calle.pared_hormigon),('cal',arte_calle.pared_cal)]:
        for v in range(3):
            l=f(v)
            for i,p in enumerate(('alta','baja')):
                t=L(16,16); t.pega(l.im.crop((0,i*16,16,i*16+16)),0,0); it.append((f'pared/{n}/{p}/{v}',t))
    for m in range(16): it.append((f'remate/{m}',remate(m)))
    W=128; A=Image.new('RGBA',(W*16,(len(it)//W+1)*16),(0,0,0,0)); idx={}; ya={}; i=0      # lo repetido se comparte y lo vacío no se guarda
    for n,t in it:
        if n.startswith(('bajo/','fachada/')):       # una fachada no puede tener agujeros: se vería a través
            p=t.im.load()
            for y in range(16):
                for x in range(16):
                    if p[x,y][3]<255: q=next(p[x,v] for v in (*range(y+1,16),*range(y-1,-1,-1)) if p[x,v][3]==255); p[x,y]=tuple(int(c*.72) for c in q[:3])+(255,)
        b=t.im.tobytes(); agua=n.startswith('suelo/agua')
        if not t.im.getbbox(): continue
        if b in ya and not agua: idx[n]=ya[b]; continue
        A.paste(t.im,(i%W*16,i//W*16)); idx[n]=ya[b]=[i%W,i//W]; i+=1
    assert all(A.crop((x*16,y*16,x*16+16,y*16+16)).getbbox() for x,y in ya.values()),'hay casillas que han quedado fuera de la hoja'
    A=A.crop((0,0,W*16,-(-i//W)*16)); print(len(it),'casillas,',i,'distintas')
    A.save(f'{d}/casillas.png'); json.dump(idx,open(f'{d}/casillas.json','w'),indent=0); return A
if __name__=='__main__':
    import os; d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art'); A=genera(d)
    W=L(20*16,11*16,'n0')
    for s,(n,p,x0) in enumerate([(suelo_parquet,pared_damasco,0),(suelo_parquet,pared_yeso,5),(suelo_hidraulico,pared_azulejo,10),(suelo_bano,lambda v:pared_azulejo(v,'a3','a2','r2',5),15)]):
        for i in range(5):
            W.pega(p([0,1,0,2,0][i]),(x0+i)*16,0)
            for j in range(3): W.pega(n((i*7+j*3)%3),(x0+i)*16,32+j*16)
    for s,(n,p,x0) in enumerate([(suelo_terrazo,pared_yeso,0),(lambda v:suelo_terrazo(v,'k3','k2','h1'),pared_portal,5),(suelo_balcon,pared_portal,10)]):
        for i in range(5):
            W.pega(p([0,1,0,2,0][i]),(x0+i)*16,88)
            for j in range(3): W.pega(n((i*7+j*3)%2),(x0+i)*16,120+j*16)
    W.im.resize((1280,704),0).save('/tmp/c.png')
