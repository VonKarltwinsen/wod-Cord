"""Trampa de GDScript: un «if» entero en la misma línea que otro se queda con el «else» de la línea siguiente. Devuelve error si hay alguno."""
import glob,re,sys
mal=0
for f in glob.glob('**/*.gd',recursive=True):
    l=open(f,encoding='utf8').read().split('\n')
    for i in range(1,len(l)):
        m=re.match(r'(\t*)(else|elif)\b',l[i])
        if not m: continue
        j=i-1
        while j>=0 and (not l[j].strip() or l[j].strip().startswith('#')): j-=1
        t=re.sub(r'"(\\.|[^"\\])*"','""',l[j]).split('#')[0]                 # sin textos ni comentarios
        t=re.sub(r'\b(func)\b.*?->\s*\w+:.*','',t) if 'func(' in t or 'func (' in t else t
        if re.match(m[1]+r'(if|elif|for|while)\b',t) and re.search(r':\s*(.*;\s*)?if\b[^:]*:',t): mal+=1; print('  FALLO: %s:%d: el «%s» es del «if» de dentro'%(f,i+1,m[2]))
sys.exit(1 if mal else 0)
