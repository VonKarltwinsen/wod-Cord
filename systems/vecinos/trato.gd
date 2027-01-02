class_name Trato
## Lo que cada persona siente, recuerda, sabe y quiere. Solo datos y sus reglas; quien decide es Convivencia.
## Todo va en listas de números de tamaño fijo: cada persona ocupa siempre lo mismo, pase lo que pase y dure lo que dure la partida.
## Cualquiera contra cualquiera: el jugador es uno más. Por dentro, cada persona es un número (su puesto en `ids`).
## Parentesco y pareja se guardan UNA vez (de ahí salen hijos, hermanos…), así que no pueden contradecirse.
enum {AFECTO, CONFIANZA, TEMOR, DESEO, CELOS, RIVALIDAD}
const CAMPOS := ["afecto", "confianza", "temor", "deseo", "celos", "rivalidad"]
const MINIMO := [-100, -100, 0, 0, 0, 0]
const ENFRIA := [25, 30, 12, 15, 4, 20]          # días sin verse que cuesta perder un punto de cada cosa
enum {CASA = 1, TRABAJO = 2, VECINO = 4, AMIGO = 8, EX = 16}      # de qué se conocen
const C := 6
const LAZOS := 24                                # personas que alguien lleva en la cabeza
const RECUERDOS := 12
const DATOS := 8
const GRAVE := 7                                 # lo grave no se olvida solo
const OLVIDO := 10                               # días por punto de gravedad que dura lo leve
enum {SIN_DECIDIR, OLVIDAR, EVITAR, VENGAR, DENUNCIAR, INFORMAR, ROMPER, PERDONAR, ZANJADO}      # qué decidió hacer con un recuerdo
enum {NADA, VENGARSE, CONQUISTAR, RECONCILIARSE, INTRIGAR}        # objetivo: uno solo a la vez
enum {D_CASA = 1, D_TRABAJO, D_SITIO, D_AMANTE, D_SECRETO}        # clases de dato
const VIO := -2                                  # fuente de un recuerdo: lo vio. Si es uno mismo, le pasó; si es otro, se lo contó

var ids: PackedStringArray
var indice := {}
var lugares: PackedStringArray                   # nombres que usan los datos (D_CASA, D_SITIO…)
var _lugar := {}
var hechos: PackedStringArray
var _hecho := {}
var ef: PackedInt32Array                         # efectos de cada hecho: los seis campos, gravedad y signo
# persona
var vivo: PackedByteArray
var nace: PackedInt32Array                       # día de nacimiento; SIN_EDAD si no se sabe
var prog1: PackedInt32Array
var prog2: PackedInt32Array
var pareja: PackedInt32Array
var jefe: PackedInt32Array
# lazos
var l_quien: PackedInt32Array
var l_dia: PackedInt32Array
var l_tipo: PackedByteArray
var l_v: PackedByteArray                         # cada valor, más 100
# recuerdos: quién le hizo qué a quién
var r_quien: PackedInt32Array
var r_a: PackedInt32Array
var r_min: PackedInt32Array
var r_fuente: PackedInt32Array
var r_hecho: PackedByteArray
var r_grav: PackedByteArray                      # 0: hueco libre
var r_cert: PackedByteArray
var r_veces: PackedByteArray
var r_dec: PackedByteArray
# datos
var d_tipo: PackedByteArray                      # 0: hueco libre
var d_cert: PackedByteArray
var d_sobre: PackedInt32Array
var d_valor: PackedInt32Array
var d_min: PackedInt32Array
var d_fuente: PackedInt32Array
# objetivo
var o_que: PackedByteArray
var o_paso: PackedByteArray
var o_contra: PackedInt32Array
var o_hasta: PackedInt32Array                    # todo objetivo caduca
const SIN_EDAD := 1 << 30
const MAYORIA := 18                              # en el juego no hay nadie más joven: ni se genera, ni se carga, ni nace
const ENTRE_PADRES := 18 * 366                   # días que le saca, como poco, un progenitor a su hijo
const LISTAS := ["vivo", "nace", "prog1", "prog2", "pareja", "jefe", "l_quien", "l_dia", "l_tipo", "l_v", "r_quien", "r_a", "r_min", "r_fuente", "r_hecho", "r_grav", "r_cert", "r_veces", "r_dec", "d_tipo", "d_cert", "d_sobre", "d_valor", "d_min", "d_fuente", "o_que", "o_paso", "o_contra", "o_hasta"]
const ANCHO := [1, 1, 1, 1, 1, 1, LAZOS, LAZOS, LAZOS, LAZOS * C, RECUERDOS, RECUERDOS, RECUERDOS, RECUERDOS, RECUERDOS, RECUERDOS, RECUERDOS, RECUERDOS, RECUERDOS, DATOS, DATOS, DATOS, DATOS, DATOS, DATOS, 1, 1, 1, 1]
const VACIO := {"vivo": 1, "nace": SIN_EDAD, "prog1": -1, "prog2": -1, "pareja": -1, "jefe": -1, "l_quien": -1, "l_v": 100, "r_quien": -1, "r_a": -1, "d_sobre": -1, "o_contra": -1}

func _init(reglas := {}) -> void:
	for h in reglas.get("hechos", {}):
		var q: Dictionary = reglas.hechos[h]; _hecho[h] = hechos.size(); hechos.append(h)
		for k in CAMPOS: ef.append(int(q.get(k, 0)))
		ef.append(int(q.gravedad)); ef.append(int(q.signo))

func n_hecho(h: String) -> int: return _hecho.get(h, -1)
func total() -> int: return ids.size()

func alta(nuevos: Array) -> void:
	## Da de alta de golpe a los que falten.
	var antes := ids.size()
	for id in nuevos: if not indice.has(id): indice[id] = ids.size(); ids.append(id)
	if ids.size() == antes: return
	for k in LISTAS.size():
		var l: Variant = get(LISTAS[k]); var de := antes * int(ANCHO[k]); var a := ids.size() * int(ANCHO[k]); var v: int = VACIO.get(LISTAS[k], 0)
		l.resize(a)
		if v or l is PackedByteArray or l is PackedInt32Array: for i in range(de, a): l[i] = v
		set(LISTAS[k], l)

func lugar(n: String) -> int:
	if not _lugar.has(n): _lugar[n] = lugares.size(); lugares.append(n)
	return _lugar[n]

# --- parentesco ---
func edad(i: int, dia: int) -> int:
	return -1 if nace[i] == SIN_EDAD else int((dia - nace[i]) / 365.2425)

func sin_menores(dia: int) -> int:
	## Quien tuviera menos de 18 (en partidas de antes de la 0.10) pasa a tener entre 18 y 25, con la misma casa y la misma familia: si hace falta,
	## también cumple años quien lo crió. Devuelve cuántos eran.
	var eran := 0; var tocados := {}
	for i in nace.size():
		if nace[i] == SIN_EDAD: continue
		if prog1[i] >= 0 or prog2[i] >= 0: tocados[i] = true
		if edad(i, dia) >= MAYORIA: continue
		eran += 1; var anos := MAYORIA + absi(hash(ids[i])) % 8
		for p: int in [prog1[i], prog2[i]]: if p >= 0 and p < nace.size() and nace[p] != SIN_EDAD: anos = clampi(edad(p, dia) - 19, MAYORIA, anos)
		nace[i] = dia - ceili(anos * 365.2425) - absi(hash(ids[i] + "|cumple")) % 300
	while not tocados.is_empty():
		var i: int = tocados.keys()[0]; tocados.erase(i)
		for p: int in [prog1[i], prog2[i]]: if p >= 0 and p != i and nace[p] != SIN_EDAD and nace[i] - nace[p] < ENTRE_PADRES : nace[p] = nace[i] - ENTRE_PADRES - 1; tocados[p] = true
	return eran

func parientes(i: int, j: int) -> bool:
	## Hasta tíos y abuelos. Los primos no cuentan.
	if i == j: return true
	var a := [i, prog1[i], prog2[i]]; var b := [j, prog1[j], prog2[j]]
	for x in 3:
		if a[x] < 0: continue
		for y in 3:
			if b[y] < 0: continue
			if a[x] == b[y]: return true
			if x == 0 and y > 0 and (prog1[b[y]] == i or prog2[b[y]] == i): return true
			if y == 0 and x > 0 and (prog1[a[x]] == j or prog2[a[x]] == j): return true
			if x == 0 and y > 0 and prog1[i] >= 0 and (prog1[b[y]] in [prog1[i], prog2[i]] or prog2[b[y]] == prog1[i]): return true
			if y == 0 and x > 0 and prog1[j] >= 0 and (prog1[a[x]] in [prog1[j], prog2[j]] or prog2[a[x]] == prog1[j]): return true
	return false

func hijos(i: int) -> Array:
	var r := []
	for l: PackedInt32Array in [prog1, prog2]:
		var k := l.find(i)
		while k >= 0: r.append(k); k = l.find(i, k + 1)
	return r

func poner_progenitor(hijo: int, i: int) -> bool:
	## Dos como mucho, más viejos que el hijo, y nadie es antepasado de sí mismo.
	if hijo == i or prog1[hijo] == i or prog2[hijo] == i or prog2[hijo] >= 0 or pareja[hijo] == i: return false
	if nace[hijo] == SIN_EDAD or nace[i] == SIN_EDAD or nace[hijo] - nace[i] < ENTRE_PADRES: return false      # al exigir más edad, no caben círculos
	if prog1[hijo] < 0: prog1[hijo] = i
	else: prog2[hijo] = i
	return true

func pueden_quererse(i: int, j: int, dia: int) -> bool:
	## Romance: solo entre adultos de edad conocida, vivos y sin parentesco. No hay otra puerta de entrada.
	return i != j and vivo[i] and vivo[j] and edad(i, dia) >= MAYORIA and edad(j, dia) >= MAYORIA and not parientes(i, j)

func emparejar(i: int, j: int, dia: int) -> bool:
	if pareja[i] >= 0 or pareja[j] >= 0 or not pueden_quererse(i, j, dia): return false
	pareja[i] = j; pareja[j] = i
	for s: int in [lazo(i, j, dia), lazo(j, i, dia)]: l_tipo[s] &= ~EX
	return true

func romper(i: int, dia: int) -> void:
	var j := pareja[i]
	if j < 0: return
	pareja[i] = -1; pareja[j] = -1
	for s: int in [lazo(i, j, dia), lazo(j, i, dia)]: l_tipo[s] |= EX

func poner_vivo(i: int, v: bool, dia: int) -> void:
	vivo[i] = 1 if v else 0
	if v: return
	romper(i, dia); soltar(i)
	var k := o_contra.find(i)
	while k >= 0: soltar(k); k = o_contra.find(i, k + 1)

# --- lazos ---
func busca(i: int, j: int) -> int:
	## Hueco donde i guarda lo que siente por j, o -1.
	var k := l_quien.slice(i * LAZOS, i * LAZOS + LAZOS).find(j)
	return -1 if k < 0 else i * LAZOS + k

func valor(i: int, j: int, campo: int, dia: int) -> int:
	var s := busca(i, j)
	return 0 if s < 0 else _frio(l_v[s * C + campo] - 100, campo, dia - l_dia[s])

static func _frio(v: int, campo: int, dias: int) -> int:
	if dias <= 0 or v == 0: return v
	var q := dias / int(ENFRIA[campo])
	return maxi(v - q, 0) if v > 0 else mini(v + q, 0)

func fijo(i: int, s: int) -> bool:
	## De quién no se olvida uno: familia, pareja, con quien vive y a quien tiene entre ceja y ceja.
	var j := l_quien[s]
	return j == pareja[i] or j == prog1[i] or j == prog2[i] or prog1[j] == i or prog2[j] == i or j == o_contra[i] or j == jefe[i]

func peso_lazo(s: int, dia: int) -> int:
	var b := s * C; var p := absi(l_v[b] - 100) + absi(l_v[b + 1] - 100) / 2 - (dia - l_dia[s]) / 5
	for k in range(2, C): p += l_v[b + k] - 100
	return p + (30 if l_tipo[s] & CASA else 0)

func lazo(i: int, j: int, dia: int) -> int:
	## Abre el lazo de i hacia j (si no caben más, se olvida al que menos le importa) y lo pone al día.
	var s := busca(i, j)
	if s < 0:
		s = busca(i, -1)
		if s < 0:
			var peor := 1 << 30
			for k in range(i * LAZOS, i * LAZOS + LAZOS):
				if fijo(i, k): continue
				var p := peso_lazo(k, dia)
				if p < peor: peor = p; s = k
			if s < 0: s = i * LAZOS + LAZOS - 1       # imposible con los topes de familia; antes perder uno que romperse
		l_quien[s] = j; l_tipo[s] = 0; l_dia[s] = dia
		for k in C: l_v[s * C + k] = 100
	elif dia > l_dia[s]:
		# lo que se enfría con el tiempo; el resto de la división se sortea para que verse a diario no lo impida
		var dias := dia - l_dia[s]; l_dia[s] = dia
		for k in C:
			var b := s * C + k; var v := l_v[b] - 100
			if v == 0: continue
			var t: int = ENFRIA[k]; var q := dias / t
			if (i * 31 + j * 17 + dia * 7 + k) % t < dias % t: q += 1
			l_v[b] = 100 + (maxi(v - q, 0) if v > 0 else mini(v + q, 0))
	return s

func suma(s: int, campo: int, n: int) -> void:
	var b := s * C + campo
	l_v[b] = clampi(l_v[b] + n, 100 + int(MINIMO[campo]), 200)
	# nadie es a la vez amigo del alma y enemigo jurado
	if campo == RIVALIDAD or campo == AFECTO:
		if l_v[s * C + RIVALIDAD] >= 150 and l_v[s * C] > 130:
			if campo == RIVALIDAD: l_v[s * C] = 130
			else: l_v[s * C + RIVALIDAD] = 149

func cambiar(i: int, j: int, campo: int, n: int, dia: int) -> void:
	if i == j: return
	if campo == DESEO and n > 0 and not pueden_quererse(i, j, dia): return
	suma(lazo(i, j, dia), campo, n)

func quienes_conocen(j: int) -> PackedInt32Array:
	var r: PackedInt32Array = []; var k := l_quien.find(j)
	while k >= 0: r.append(k / LAZOS); k = l_quien.find(j, k + 1)
	return r

# --- recuerdos ---
func peso(s: int, minuto: int) -> float:
	## Cuánto importa hoy: gravedad por certeza, menos lo que borra el tiempo.
	var g := int(r_grav[s])
	if g == 0: return 0.0
	var v := g * r_cert[s] / 100.0
	return v if g >= GRAVE else v * clampf(1.0 - (minuto - r_min[s]) / float(OLVIDO * 1440 * g), 0.0, 1.0)

func recuerdo(i: int, quien: int, h: int, a: int) -> int:
	for s in range(i * RECUERDOS, i * RECUERDOS + RECUERDOS):
		if r_grav[s] and r_quien[s] == quien and r_hecho[s] == h and r_a[s] == a: return s
	return -1

func recordar(i: int, quien: int, h: int, a: int, fuente: int, cert: int, minuto: int) -> int:
	## Anota algo o refuerza lo que ya recordaba. Devuelve su hueco, o -1 si no le aporta nada nuevo.
	cert = clampi(cert, 1, 100); var g := ef[h * 8 + 6]; var s := recuerdo(i, quien, h, a)
	if s >= 0:
		if fuente == i or fuente == VIO:          # ha vuelto a pasar
			r_veces[s] = mini(r_veces[s] + 1, 99) if peso(s, minuto) > 0.0 else 1      # si ya lo había olvidado, es como la primera vez
			r_grav[s] = mini(g + mini((r_veces[s] - 1) / 2, 3), 10 if g >= GRAVE else GRAVE - 1)      # cien desplantes no hacen una paliza
			r_min[s] = minuto; r_fuente[s] = fuente; r_dec[s] = SIN_DECIDIR
			r_cert[s] = maxi(r_cert[s], cert); return s
		if cert <= r_cert[s]: return -1
		r_cert[s] = cert; return s
	var libre := -1; var menos := 1e9
	for k in range(i * RECUERDOS, i * RECUERDOS + RECUERDOS):
		var p := peso(k, minuto)
		if p < menos: menos = p; libre = k
		if p == 0.0: break
	if menos > g * cert / 100.0: return -1        # lo que ya recuerda pesa más que esto
	s = libre
	r_quien[s] = quien; r_hecho[s] = h; r_a[s] = a; r_fuente[s] = fuente; r_cert[s] = cert; r_min[s] = minuto; r_grav[s] = g; r_veces[s] = 1; r_dec[s] = SIN_DECIDIR
	return s

func peor(i: int, quien: int, minuto: int) -> int:
	## El recuerdo malo que más le pesa de alguien, o -1.
	var r := -1; var m := 0.5
	for s in range(i * RECUERDOS, i * RECUERDOS + RECUERDOS):
		if r_grav[s] and r_quien[s] == quien and ef[r_hecho[s] * 8 + 7] < 0:
			var p := peso(s, minuto)
			if p > m: m = p; r = s
	return r

# --- datos ---
func dato(i: int, tipo: int, sobre: int) -> int:
	for s in range(i * DATOS, i * DATOS + DATOS): if d_tipo[s] == tipo and d_sobre[s] == sobre: return s
	return -1

func saber(i: int, tipo: int, sobre: int, v: int, cert: int, fuente: int, minuto: int) -> bool:
	cert = clampi(cert, 1, 100); var s := dato(i, tipo, sobre)
	if s >= 0 and d_valor[s] != v and d_cert[s] > cert: return false      # no cambia lo que cree más seguro
	if s < 0:
		var menos := 1 << 30
		for k in range(i * DATOS, i * DATOS + DATOS):
			if d_tipo[k] == 0: s = k; break
			var p := d_cert[k] * 30 - (minuto - d_min[k]) / 1440 + (100000 if d_tipo[k] >= D_AMANTE or d_sobre[k] == o_contra[i] else 0)
			if p < menos: menos = p; s = k
	d_tipo[s] = tipo; d_sobre[s] = sobre; d_valor[s] = v; d_cert[s] = cert; d_fuente[s] = fuente; d_min[s] = minuto
	return true

# --- objetivo ---
func proponer(i: int, que: int, contra: int, hasta: int) -> bool:
	if i == contra or not vivo[i] or not vivo[contra]: return false
	o_que[i] = que; o_contra[i] = contra; o_hasta[i] = hasta; o_paso[i] = 0
	return true

func soltar(i: int) -> void:
	o_que[i] = NADA; o_contra[i] = -1; o_hasta[i] = 0; o_paso[i] = 0

# --- guardar y cargar ---
func copia() -> Dictionary:
	## Foto instantánea: las listas se comparten hasta que alguien las cambie, así que sacarla no cuesta casi nada.
	var d := {"v": 1, "topes": [LAZOS, RECUERDOS, DATOS], "campos": CAMPOS.duplicate(), "ids": ids.duplicate(), "lugares": lugares.duplicate(), "hechos": hechos.duplicate()}
	for k in LISTAS: d[k] = get(k).duplicate()
	return d

static func empaquetar(d: Dictionary) -> String:
	var b := var_to_bytes(d)
	return "%d:%s" % [b.size(), Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_ZSTD))]

static func desempaquetar(t: String) -> Dictionary:
	var c := t.find(":"); var n := t.left(c).to_int()
	if c < 1 or n <= 0 or n > 1 << 30: return {}
	var b := Marshalls.base64_to_raw(t.substr(c + 1)).decompress(n, FileAccess.COMPRESSION_ZSTD)
	if b.size() != n: return {}
	var d: Variant = bytes_to_var(b)
	return d if d is Dictionary else {}

var faltan: PackedStringArray = []      # lo que no traía la última copia que se abrió
func poner(d: Dictionary) -> bool:
	## Lista a lista: la que falta o no se entiende se queda vacía, y la que tenía otro tamaño por persona se adapta. Así, ampliar lo que alguien
	## puede recordar no borra lo que ya recordaba. Devuelve false, sin tocar nada, si no se sabe ni de quién habla. Lo que falte se anota en `faltan`.
	if int(d.get("v", 0)) != 1 or not d.get("ids") is PackedStringArray or not d.get("lugares") is PackedStringArray or not d.get("hechos") is PackedStringArray: return false
	faltan.clear(); var n: int = d.ids.size(); var campos: Array = d.campos if d.get("campos") is Array and not d.campos.is_empty() else CAMPOS
	for k in LISTAS.size():
		var q: String = LISTAS[k]; var l: Variant = d.get(q); var bien: bool = typeof(l) == typeof(get(q))
		if bien and l.size() == n * int(ANCHO[k]) and (q != "l_v" or campos == CAMPOS): set(q, l.duplicate()); continue
		var nueva: Variant = get(q).duplicate(); nueva.resize(n * int(ANCHO[k])); nueva.fill(int(VACIO.get(q, 0)))
		var de := campos.size() if q == "l_v" else 1; var a := C if q == "l_v" else 1
		if bien and n and l.size() and l.size() % (n * de) == 0:
			var habia: int = l.size() / n / de; var caben := int(ANCHO[k]) / a
			for u in a:
				var x := campos.find(CAMPOS[u]) if q == "l_v" else 0
				if x >= 0: for i in n: for h in mini(habia, caben): nueva[(i * caben + h) * a + u] = l[(i * habia + h) * de + x]
		else: faltan.append(q)
		set(q, nueva)
	ids = d.ids.duplicate(); lugares = d.lugares.duplicate(); indice.clear(); _lugar.clear()
	for i in ids.size(): indice[ids[i]] = i
	for i in lugares.size(): _lugar[lugares[i]] = i
	if d.hechos != hechos:                         # la lista de hechos ha cambiado entre versiones
		var nuevo := []
		for h in d.hechos: nuevo.append(n_hecho(h))
		for s in r_hecho.size():
			if r_grav[s] == 0: continue
			var h: int = nuevo[r_hecho[s]] if r_hecho[s] < nuevo.size() else -1
			if h < 0: r_grav[s] = 0
			else: r_hecho[s] = h
	return true

func huella() -> int:
	## Dos mundos con la misma huella son iguales.
	var h := hash(ids)
	for k in LISTAS: h = hash([h, get(k)])
	return h

func revisar(minuto: int, arreglar := false, existe := Callable()) -> PackedStringArray:
	## Busca contradicciones. Con `arreglar`, además las quita. `existe`: ids que siguen en el juego.
	if not arreglar:                               # se arregla una copia: así lo roto de una persona no estorba al mirar a la siguiente
		var otro := Trato.new(); otro.hechos = hechos.duplicate(); otro.ef = ef.duplicate(); otro.poner(copia()); return otro.revisar(minuto, true, existe)
	var r: PackedStringArray = []; var n := ids.size(); var dia := minuto / 1440; var fuera := {}
	if existe.is_valid():
		for i in n: if not existe.call(ids[i]): fuera[i] = true; if vivo[i]: r.append("«%s» ya no existe" % ids[i]); if arreglar: poner_vivo(i, false, dia)
	for i in n:
		for l: PackedInt32Array in [prog1, prog2, pareja, jefe, o_contra]:
			if l[i] >= n or l[i] < -1 or l[i] == i: r.append("%s: apunta a una persona imposible" % ids[i]); l[i] = -1
	var crios := sin_menores(dia); if crios: r.append("%d personas tenían menos de 18 años" % crios)
	for i in n:
		var q := ids[i]
		var p := pareja[i]
		if p >= 0 and (pareja[p] != i or not pueden_quererse(i, p, dia)):
			r.append("%s: pareja imposible" % q)
			pareja[i] = -1; if pareja[p] == i: pareja[p] = -1
		for l: PackedInt32Array in [prog1, prog2]:
			if l[i] >= 0 and nace[i] - nace[l[i]] < ENTRE_PADRES:
				r.append("%s: progenitor más joven que su hijo" % q)
				l[i] = -1
		if prog1[i] >= 0 and prog1[i] == prog2[i]: r.append("%s: el mismo progenitor dos veces" % q); prog2[i] = -1
		if (o_que[i] == NADA) != (o_contra[i] < 0) or o_que[i] > INTRIGAR or (o_contra[i] >= 0 and (not vivo[i] or not vivo[o_contra[i]])) or (o_que[i] == CONQUISTAR and not pueden_quererse(i, o_contra[i], dia)):
			r.append("%s: objetivo imposible" % q)
			soltar(i)
		var vistos := {}
		for s in range(i * LAZOS, i * LAZOS + LAZOS):
			var j := l_quien[s]
			if j == -1: continue
			var mal := ""
			if j < 0 or j >= n or j == i: mal = "lazo con una persona imposible"
			elif fuera.has(j): mal = "lazo con alguien que ya no existe"
			elif vistos.has(j): mal = "dos lazos con la misma persona"
			elif l_dia[s] > dia: mal = "lazo del futuro"
			if mal != "":
				r.append("%s: %s" % [q, mal])
				l_quien[s] = -1
				continue
			vistos[j] = true
			for k in C:
				if l_v[s * C + k] < 100 + int(MINIMO[k]) or l_v[s * C + k] > 200:
					r.append("%s: %s fuera de tope" % [q, CAMPOS[k]])
					l_v[s * C + k] = 100
			if l_v[s * C + DESEO] > 100 and (edad(i, dia) < MAYORIA or edad(j, dia) < MAYORIA or parientes(i, j)):
				r.append("%s: deseo imposible" % q)
				l_v[s * C + DESEO] = 100
			if l_v[s * C + RIVALIDAD] >= 150 and l_v[s * C] > 130:
				r.append("%s: amigo y enemigo a la vez" % q)
				l_v[s * C] = 130
		if p >= 0 and vivo[i] and not vistos.has(p): r.append("%s: no conoce a su pareja" % q); lazo(i, p, dia)
		vistos.clear()
		for s in range(i * RECUERDOS, i * RECUERDOS + RECUERDOS):
			if r_grav[s] == 0: continue
			var clave := Vector3i(r_quien[s], r_hecho[s], r_a[s])
			if r_quien[s] < 0 or r_quien[s] >= n or r_a[s] < 0 or r_a[s] >= n or r_hecho[s] >= hechos.size() or r_grav[s] > 10 or r_cert[s] < 1 or r_cert[s] > 100 or r_min[s] > minuto or vistos.has(clave) or fuera.has(r_quien[s]) or fuera.has(r_a[s]):
				r.append("%s: recuerdo imposible" % q)
				r_grav[s] = 0
			vistos[clave] = true
		for s in range(i * DATOS, i * DATOS + DATOS):
			if d_tipo[s] == 0: continue
			if d_sobre[s] < 0 or d_sobre[s] >= n or d_cert[s] < 1 or d_cert[s] > 100 or d_min[s] > minuto or d_valor[s] < 0 or d_valor[s] >= (n if d_tipo[s] == D_AMANTE else lugares.size()) or fuera.has(d_sobre[s]):
				r.append("%s: dato imposible" % q)
				d_tipo[s] = 0
	return r
