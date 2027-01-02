class_name Convivencia
## La vida de la gente entre sí: se encuentran donde de verdad coinciden, hablan, discuten, se enamoran, cuentan cosas y deciden.
## Nadie gasta máquina de continuo: a cada persona le toca un momento cada TURNO minutos, repartidos para que no piensen todos a la vez.
## El azar de cada momento sale de la semilla, la persona y el minuto: da igual en cuántos trozos se calcule o si se guarda en medio.
const TURNO := 240
const SALTO := 97                                # para que a cada uno no le toque siempre a la misma hora
const GRUPO := 10                                # con cuántos se trata uno en el trabajo o en clase
const ENTEROS := 1200000                         # turnos que se calculan uno a uno por largo que sea el salto: diez días con todos los barrios, meses con uno
const LEJANOS := 300000                          # al saltar años, lo más antiguo se calcula a zancadas: cada vez más largas cuanto más atrás
const RASGOS := ["lengua", "rencor", "orgullo", "valor", "civismo", "fidelidad"]
enum {LENGUA, RENCOR, ORGULLO, VALOR, CIVISMO, FIDELIDAD}
const R := 6
const CAMINO := -1
const DIA0 := 20819                              # 1-1-2027: los pisos se reparten por la edad de ese día, para que no cambien al cargar
var t: Trato
var semilla := 0
var minuto := 0                                  # hasta dónde está calculado
var sigue := 0                                   # a quién le toca dentro de ese minuto
var asuntos := []                                # lo que alguien quiere hacer y necesita al juego: [minuto, qué, quién, contra, hecho]
var cuenta := {}                                 # sucesos desde que se abrió el juego, para las pruebas y el informe
var az := RandomNumberGenerator.new()
var tipo_lugar: PackedByteArray                  # de cada círculo: de qué se conoce su gente (Trato.CASA, TRABAJO…)
var miembros: Array[PackedInt32Array] = []       # círculo -> quién va
var puerta: PackedInt32Array                     # edificio donde vive cada uno (lugar)
var rasgo: PackedByteArray
var activo: PackedByteArray                      # 1: tiene rutina
var _circ := {}
var H_FAVOR: int; var H_DESPLANTE: int; var H_INSULTO: int; var H_EMPUJON: int; var H_GOLPE: int; var H_INFIEL: int; var H_RUPTURA: int

func _init(reglas: Dictionary, la_semilla: int) -> void:
	t = Trato.new(reglas); semilla = la_semilla
	H_FAVOR = t.n_hecho("favor"); H_DESPLANTE = t.n_hecho("desplante"); H_INSULTO = t.n_hecho("insulto"); H_EMPUJON = t.n_hecho("empujon")
	H_GOLPE = t.n_hecho("golpe"); H_INFIEL = t.n_hecho("infidelidad"); H_RUPTURA = t.n_hecho("ruptura")

func _h(i: int, k: int) -> int: return absi(hash(Vector3i(i, k, semilla & 0x7fffffff)))

# --- preparar: de las fichas salen los círculos (casa, trabajo, plaza). No se guarda: se vuelve a calcular igual ---
func alta(ids: Array) -> void:
	## Les hace sitio en todas las listas. Hasta que se les prepara, no hacen nada.
	t.alta(ids); var de := puerta.size(); var n := t.total(); puerta.resize(n); rasgo.resize(n * R); activo.resize(n); circ.resize(n)
	for i in range(de, n): puerta[i] = -1; activo[i] = 0; for k in R: rasgo[i * R + k] = 3

func preparar(personas: Array, edades: Dictionary, m: int, todo := true) -> void:
	## Da de alta a quien falte. A los nuevos les inventa edad, familia y conocidos; a los demás no les toca nada.
	## Con «todo» se empieza de cero; sin él, se suman unos cuantos más: han de venir juntos todos los de un mismo portal.
	## Cada ficha se lee una sola vez: son muchas y no se tienen todas a mano.
	var dia := m / 1440
	if todo: puerta.clear(); rasgo.clear(); activo.clear(); miembros.clear(); tipo_lugar.clear(); _circ.clear(); circ.clear()
	alta(personas); var n := t.total()
	var por_puerta := {}; var claves := {}; var a_mano := {}; var nuevos := {}
	for id: String in personas:
		var f := Poblacion.ficha(id); var i: int = t.indice[id]; activo[i] = 1; claves[i] = _claves(f, i)
		if f.has("familia") or f.has("responde_a") or f.has("relaciones"): a_mano[i] = f
		for k in R: rasgo[i * R + k] = clampi(int(f.get("caracter", {}).get(RASGOS[k], absi(hash(id + RASGOS[k])) % 5 + 1)), 1, 5)
		puerta[i] = t.lugar(_su_puerta(f)); por_puerta.get_or_add(puerta[i], []).append(i)
		if t.nace[i] != Trato.SIN_EDAD: continue
		nuevos[i] = true
		var e: Array = edades.get(f.get("dialogo", ""), edades.get("*", [26, 62])); var anos := int(f.get("edad", int(e[0]) + _h(i, 1) % (int(e[1]) - int(e[0]) + 1)))
		t.nace[i] = dia - ceili(maxi(anos, Trato.MAYORIA) * 365.2425) - _h(i, 2) % 365
	var casa: PackedInt32Array; casa.resize(n); casa.fill(-1)
	for p in por_puerta: _hogares(por_puerta[p], casa, dia, nuevos)
	for id: String in personas:
		var i: int = t.indice[id]; var l: PackedInt32Array = []
		for c: String in claves[i]: l.append(CAMINO if c == "" else _circulo("h%d" % casa[i], Trato.CASA, i) if c == "h" else _circulo(c.substr(1), c.unicode_at(0) - 48, i))
		circ[i] = l
	for i: int in nuevos: _conocidos(i, por_puerta[puerta[i]], a_mano.get(i, {}), dia)
	for i: int in nuevos: if a_mano.has(i): _escritas(i, a_mano[i], dia)

var circ: Array[PackedInt32Array] = []          # de cada uno, el círculo de cada bloque de su rutina
func _claves(f: Dictionary, i: int) -> PackedStringArray:
	## Con quién coincide en cada bloque de su rutina: «h», los de su casa; vacío, nadie; si no, la clase de sitio (una cifra) y cuál es.
	var r: PackedStringArray = []; var previo := ""
	for b: Dictionary in f.rutina:
		var l: String = b.lugar; var clave := ""
		if l.begins_with("~casa") or l.begins_with("~%s" % f.get("casa", "·")): clave = "h"
		elif b.get("de_paso", false): previo = str(b.get("sale", b.casilla)) + ("" if l == "manzana" else l)
		elif l.begins_with("~"):
			clave = l + previo + str(b.hace)
			if b.hace in ["trabajando", "trabajo", "en clase", "en su trabajo"]: clave += str(_h(hash(previo), i % 7) % 5)      # en el mismo sitio, cada cual con los suyos
			clave = char(48 + Trato.TRABAJO) + clave
		else: clave = char(48 + Trato.AMIGO) + "%s:%d:%d" % [l, int(b.casilla[0]) / 12, int(b.casilla[1]) / 12]
		r.append(clave)
	return r

static func _su_puerta(f: Dictionary) -> String:
	if f.has("puerta"): return str(f.puerta)
	for b in f.rutina: if b.get("hace", "") in ["volver a casa", "volver a comer", "subir a comer", "ir a comer a casa", "volver con las bolsas"]: return str(b.casilla) + ("" if b.lugar == "manzana" else str(b.lugar))
	return str(f.get("casa", f.id))

func _circulo(clave: String, tipo: int, i: int) -> int:
	if not _circ.has(clave): _circ[clave] = miembros.size(); miembros.append(PackedInt32Array()); tipo_lugar.append(tipo)
	var c: int = _circ[clave]; var l := miembros[c]
	if l.is_empty() or l[-1] != i: l.append(i); miembros[c] = l
	return c

func _hogares(gente: Array, casa: PackedInt32Array, dia: int, nuevos: Dictionary) -> void:
	## Reparte a los de un portal en pisos. Siempre sale lo mismo para la misma gente. Solo crea familia entre los nuevos.
	var adultos := []; var chicos := []
	for i in gente: (chicos if t.edad(i, DIA0) < 25 and t.nace[i] != Trato.SIN_EDAD else adultos).append(i)
	adultos.sort_custom(func(a: int, b: int) -> bool: return t.nace[a] < t.nace[b] if t.nace[a] != t.nace[b] else a < b)
	var k := 0; var pisos := []
	while k < adultos.size():
		var a: int = adultos[k]; k += 1; casa[a] = a; var piso := [a]
		if k < adultos.size() and _h(a, 3) % 100 < 62 and absi(t.nace[a] - t.nace[adultos[k]]) < 12 * 365:
			var b: int = adultos[k]; k += 1; casa[b] = a; piso.append(b)
			if nuevos.has(a) and nuevos.has(b): t.emparejar(a, b, dia)
		pisos.append(piso)
	for c in chicos:
		casa[c] = c
		if pisos.is_empty(): pisos.append([c]); continue
		var p: Array = pisos[_h(c, 4) % pisos.size()]; casa[c] = casa[p[0]]
		if nuevos.has(c): for a in p.slice(0, 2): if nuevos.has(a): t.poner_progenitor(c, a)

func _conocidos(i: int, portal: Array, f: Dictionary, dia: int) -> void:
	for id in f.get("familia", {}).get("progenitores", []): if t.indice.has(id): t.poner_progenitor(i, t.indice[id])
	var suya: String = f.get("familia", {}).get("pareja", "")
	if t.indice.has(suya): t.emparejar(i, t.indice[suya], dia)
	if t.indice.has(f.get("responde_a", "")): t.jefe[i] = t.indice[f.responde_a]
	var vistos := {}
	for c in circ[i]:
		if c < 0 or vistos.has(c): continue
		vistos[c] = true; var l := miembros[c]; var tope: int = {Trato.CASA: 6, Trato.TRABAJO: 5}.get(int(tipo_lugar[c]), 4)
		for k in mini(tope, l.size()): _se_conocen(i, l[(_h(i, 10 + c) + k) % l.size()], tipo_lugar[c], dia)
	for k in mini(4, portal.size()): _se_conocen(i, portal[(_h(i, 5) + k) % portal.size()], Trato.VECINO, dia)

func _se_conocen(i: int, j: int, de_que: int, dia: int) -> void:
	if i == j: return
	for p: Array in [[i, j], [j, i]]:
		if t.busca(p[0], p[1]) >= 0: t.l_tipo[t.busca(p[0], p[1])] |= de_que; continue
		if de_que != Trato.CASA and t.busca(p[0], -1) < 0: continue
		var s := t.lazo(p[0], p[1], dia); var q := quimica(p[0], p[1]); t.l_tipo[s] |= de_que
		t.suma(s, Trato.AFECTO, q / 2); t.suma(s, Trato.CONFIANZA, q / 3 + (25 if de_que == Trato.CASA else 0))
		if t.pareja[i] == j: t.suma(s, Trato.DESEO, 40 + _h(i, j) % 40)

func _escritas(i: int, f: Dictionary, dia: int) -> void:
	## Relaciones puestas a mano en la ficha.
	for id in f.get("relaciones", {}):
		if not t.indice.has(id): alta([id])
		for k in f.relaciones[id]: if k in Trato.CAMPOS: t.cambiar(i, t.indice[id], Trato.CAMPOS.find(k), int(f.relaciones[id][k]), dia)

func quimica(i: int, j: int) -> int:
	## Cómo encajan dos personas, de -40 a 80: el trato diario los lleva hacia ahí y los sucesos los apartan.
	var v := _h(mini(i, j), 1000 + maxi(i, j)) % 91 - 30
	if t.pareja[i] == j: v = maxi(v, 15) + 30
	elif t.parientes(i, j): v += 25
	return clampi(v, -40, 80)

func atraccion(i: int, j: int) -> int:
	## Cuánto le atrae j a i, de 0 a 100. No siempre es mutuo.
	return _h(i, 200000 + j) % 101

# --- el paso del tiempo ---
func _primero(m: int) -> int: return posmod(m % TURNO - (m / TURNO) * SALTO, TURNO)

func empezar(m: int) -> void: minuto = m; sigue = _primero(m)

static func _zancada(turnos: int) -> int:
	## De cada cuántas vueltas se vive una. Ningún día se da por pasado sin más, y saltar un siglo cuesta poco más que saltar un mes.
	return 1 + maxi(turnos - ENTEROS, 0) / LEJANOS

func avanza(meta: int, limite_us := 0) -> bool:
	## Calcula hasta el minuto `meta`. Con límite, para al agotarlo y sigue la próxima vez. Devuelve si ha llegado.
	var n := t.total(); var fin := Time.get_ticks_usec() + limite_us
	if n == 0: empezar(meta); return true
	while minuto < meta:
		if (minuto / TURNO) % _zancada((meta - minuto) / TURNO * n) != 0: empezar(mini((minuto / TURNO + 1) * TURNO, meta)); continue
		while sigue < n:
			var i := sigue; sigue += TURNO
			if activo[i] and t.vivo[i]:
				_turno(i, minuto)
				if limite_us and Time.get_ticks_usec() >= fin: return false
		minuto += 1; sigue = _primero(minuto)
	return true

func _sortea(i: int, m: int, k := 0) -> void: az.seed = hash(Vector4i(i, m, semilla & 0x7fffffff, k))
func _apunta(k: String) -> void: cuenta[k] = int(cuenta.get(k, 0)) + 1

func circulo(i: int, m: int) -> int:
	if not activo[i] or not t.vivo[i]: return CAMINO
	var k := Poblacion.cual(t.ids[i], m); return circ[i][k] if k >= 0 and k < circ[i].size() else CAMINO

func _turno(i: int, m: int) -> void:
	_sortea(i, m)
	_decide(i, m)
	if t.o_que[i]: _objetivo(i, m)
	var c := circulo(i, m)
	if c < 0 or (tipo_lugar[c] == Trato.CASA and m % 1440 < 420): return       # en camino o durmiendo
	var g := miembros[c]; var n := g.size()
	if n < 2: return
	for _k in 3:
		var j := g[az.randi() % n]
		if n > 6 and az.randf() < 0.65: j = t.l_quien[i * Trato.LAZOS + az.randi() % Trato.LAZOS]      # mejor con quien ya conoce
		if j < 0 or j == i or not t.vivo[j] or circulo(j, m) != c: continue
		_encuentro(i, j, m, c); return

func _encuentro(i: int, j: int, m: int, c: int) -> void:
	_apunta("encuentro")
	var dia := m / 1440; var a := t.lazo(i, j, dia); var b := t.lazo(j, i, dia); var V := t.l_v; var de := tipo_lugar[c]
	t.l_tipo[a] |= de; t.l_tipo[b] |= de
	var af := V[a * 6] - 100; var malo := 3 + maxi(-af, 0) / 4 + (V[a * 6 + Trato.RIVALIDAD] - 100) / 4 + (V[a * 6 + Trato.CELOS] - 100) / 8 + rasgo[i * R + ORGULLO] * 2
	if V[a * 6 + Trato.TEMOR] > 130: malo /= 3
	if t.o_que[i] == Trato.RECONCILIARSE and t.o_contra[i] == j:
		t.soltar(i)
		if az.randi() % 100 < 50 + V[b * 6] - 100: sucede(j, H_FAVOR, i, [], m, c); _perdona(j, i); _perdona(i, j); _apunta("reconciliacion")
		return
	if az.randi() % 1000 < malo:
		_bronca(i, j, m, c, af); return
	# trato normal: poco a poco, cada uno hacia lo que da de sí la pareja que hacen
	var q := quimica(i, j)
	for s: int in [a, b]:
		var x := t.l_v[s * 6] - 100
		if az.randi() % 100 < absi(q - x): t.suma(s, Trato.AFECTO, signi(q - x))
		var w := (x * 4) / 5 - (t.l_v[s * 6 + Trato.CONFIANZA] - 100)
		if az.randi() % 160 < absi(w): t.suma(s, Trato.CONFIANZA, signi(w))
	if af > 20 and az.randi() % 1000 < 12: sucede(i, H_FAVOR, j, [], m, c)
	_coqueteo(i, j, a, b, m, c)
	_hablan(i, j, m); _hablan(j, i, m)

func _bronca(i: int, j: int, m: int, c: int, af: int) -> void:
	var x := az.randi() % 100 + maxi(-af, 0) / 5 + (rasgo[i * R + VALOR] - 3) * 3
	sucede(i, H_DESPLANTE if x < 65 else (H_INSULTO if x < 104 else (H_EMPUJON if x < 116 else H_GOLPE)), j, [], m, c)
	if af > 25 and t.o_que[i] == Trato.NADA and rasgo[i * R + ORGULLO] < 5: t.proponer(i, Trato.RECONCILIARSE, j, m + 20 * 1440)

func _coqueteo(i: int, j: int, a: int, b: int, m: int, c: int) -> void:
	var dia := m / 1440
	if t.pareja[i] == j:
		for s: int in [a, b]: if t.l_v[s * 6 + Trato.DESEO] < 160 and az.randi() % 5 == 0: t.suma(s, Trato.DESEO, 1)
		if t.l_v[a * 6] < 75 and az.randi() % 100 < 4: _deja(i, m, c)
		return
	if atraccion(i, j) < 65 or t.l_v[a * 6] < 110 or not t.pueden_quererse(i, j, dia) or absi(t.nace[i] - t.nace[j]) > 14 * 365: return
	if t.pareja[i] >= 0:                        # con pareja, solo si la cosa va mal o no es de fiar
		var p := t.busca(i, t.pareja[i])
		if rasgo[i * R + FIDELIDAD] > 2 and (p < 0 or t.l_v[p * 6] > 90): return
	t.suma(a, Trato.DESEO, 2)
	if atraccion(j, i) > 60: t.suma(b, Trato.DESEO, 2)
	if t.pareja[i] < 0 and t.o_que[i] == Trato.NADA and t.l_v[a * 6 + Trato.DESEO] > 120: t.proponer(i, Trato.CONQUISTAR, j, m + 60 * 1440)
	if t.l_v[a * 6 + Trato.DESEO] < 125 or t.l_v[b * 6 + Trato.DESEO] < 125: return
	if t.emparejar(i, j, dia): _apunta("pareja nueva"); if t.o_que[i] == Trato.CONQUISTAR: t.soltar(i); return
	if az.randi() % 100 < 4:
		for x: Array in [[i, j], [j, i]]:
			var p := t.pareja[x[0]]
			if p >= 0 and p != x[1]: _engana(x[0], x[1], p, m, c)

func _engana(i: int, con: int, p: int, m: int, c: int) -> void:
	## La pareja no se entera por arte de magia: alguien tiene que haberlo visto y contárselo.
	_apunta("infidelidad")
	var l := miembros[c]; var v := l[az.randi() % l.size()]
	if v == i or v == con or not t.vivo[v] or az.randi() % 100 > 35: return
	if v != p and circulo(v, m) != c: return
	t.saber(v, Trato.D_AMANTE, i, con, 90, Trato.VIO, m); entera(v, i, H_INFIEL, p, v if v == p else Trato.VIO, 90, m)

func _deja(i: int, m: int, c: int) -> void:
	var p := t.pareja[i]
	if p < 0: return
	t.romper(i, m / 1440); sucede(i, H_RUPTURA, p, [], m, c)

# --- algo ha pasado (lo usan igual los vecinos entre sí y el jugador) ---
func sucede(quien: int, h: int, a: int, testigos: Array, m: int, c := CAMINO) -> void:
	_apunta(t.hechos[h])
	entera(a, quien, h, a, a, 100, m)
	if c >= 0 and t.ef[h * 8 + 6] >= 2:           # entre vecinos: uno o dos de los que estaban delante
		var l := miembros[c]
		for _k in 2:
			var v := l[az.randi() % l.size()]
			if v != quien and v != a and t.vivo[v] and circulo(v, m) == c and not (v in testigos): testigos.append(v)
	for v in testigos: if v != quien and v != a: entera(v, quien, h, a, Trato.VIO, 95, m)

func entera(i: int, quien: int, h: int, a: int, fuente: int, cert: int, m: int) -> bool:
	## i se entera de algo: lo recuerda y cambia lo que siente. Devuelve si le ha aportado algo.
	if i == quien or quien == a or not t.vivo[i]: return false
	if t.recordar(i, quien, h, a, fuente, cert, m) < 0: return false
	var dia := m / 1440; var e := h * 8; var suyo := i == a; var k := cert
	if not suyo:
		var s := t.busca(i, a); var x := t.l_v[s * 6] - 100 if s >= 0 else 0
		k = k * clampi(12 + x, 0, 70) / 100     # duele según lo que le importe la víctima
		if k == 0 or (t.busca(i, quien) < 0 and t.ef[e + 6] * k < 100): return true      # por un cuento de desconocidos no se coge manía a nadie
	elif h == H_INFIEL and t.pareja[a] != quien: return true      # ya no están juntos: a estas alturas, da igual
	var l := t.lazo(i, quien, dia)
	for q in 6:
		var n := t.ef[e + q] * k / 100
		if n and not (q == Trato.DESEO and n > 0) and (suyo or q != Trato.CELOS): t.suma(l, q, n)
	return true

func _hablan(i: int, j: int, m: int) -> void:
	## i le cuenta algo a j. Cada vez que algo pasa de boca en boca se cree un poco menos.
	var len := rasgo[i * R + LENGUA]
	if az.randi() % 100 >= len * 9: return
	var mejor := -1; var p := 1.0; var rival := t.o_contra[i] if t.o_que[i] == Trato.INTRIGAR else -1
	for s in range(i * Trato.RECUERDOS, i * Trato.RECUERDOS + Trato.RECUERDOS):
		if t.r_grav[s] == 0 or t.r_quien[s] == j or t.r_fuente[s] == j or t.r_cert[s] < 43: continue
		var x := t.peso(s, m)
		if x > 0.0 and t.r_quien[s] == rival: x += 20.0
		x *= 0.5 + az.randf()
		if x > p: p = x; mejor = s
	if mejor >= 0:
		var q := t.r_quien[mejor]; var h := t.r_hecho[mejor]; var a := t.r_a[mejor]
		if (h != H_INFIEL or a != j or len >= 3) and entera(j, q, h, a, i, t.r_cert[mejor] * 7 / 10, m):
			_apunta("rumor")
			if h == H_INFIEL: var d := t.dato(i, Trato.D_AMANTE, q); if d >= 0 and t.d_valor[d] != j: t.saber(j, Trato.D_AMANTE, q, t.d_valor[d], t.d_cert[d] * 8 / 10, i, m)
	# datos: primero lo que al otro le interesa; si no, algo de uno mismo
	var o := t.o_contra[j]
	if t.o_que[j] == Trato.VENGARSE and o != i:
		var v := sabe_casa(i, o)
		if v >= 0 and t.valor(i, o, Trato.AFECTO, m / 1440) < 30: t.saber(j, Trato.D_CASA, o, v, 80, i, m); _apunta("chivan una casa")
	elif puerta[i] >= 0 and puerta[i] != puerta[j] and az.randi() % 100 < 20: t.saber(j, Trato.D_CASA, i, puerta[i], 95, i, m)

func sabe_casa(i: int, de: int) -> int:
	## Lugar donde i cree que vive alguien, o -1. Los del mismo portal se conocen.
	if puerta[i] >= 0 and puerta[i] == puerta[de]: return puerta[i]
	var d := t.dato(i, Trato.D_CASA, de)
	return t.d_valor[d] if d >= 0 and t.d_cert[d] >= 60 else -1

# --- decidir ---
func _decide(i: int, m: int) -> void:
	## Mira el recuerdo sin resolver que más le pesa y escoge entre lo que tiene sentido para esa persona.
	var s := -1; var p := 0.0
	for k in range(i * Trato.RECUERDOS, i * Trato.RECUERDOS + Trato.RECUERDOS):
		if t.r_grav[k] and t.r_dec[k] == Trato.SIN_DECIDIR:
			var x := t.peso(k, m)
			if x <= 0.5 or t.ef[t.r_hecho[k] * 8 + 7] > 0: t.r_dec[k] = Trato.OLVIDAR
			elif x > p: p = x; s = k
	if s < 0: return
	var op := opciones(i, s, p, m); var total := 0.0
	for k in op: total += maxf(op[k], 0.0)
	var n := az.randf() * total; var que := Trato.OLVIDAR
	for k in op:
		n -= maxf(op[k], 0.0)
		if n < 0.0: que = k; break
	t.r_dec[s] = que; var q := t.r_quien[s]
	match que:
		Trato.VENGAR:
			if t.proponer(i, Trato.VENGARSE, q, m + 30 * 1440): _apunta("quiere vengarse")
		Trato.PERDONAR: _perdona(i, q)
		Trato.ROMPER: _deja(i, m, CAMINO)
		Trato.DENUNCIAR: pide("denuncia", i, q, t.r_hecho[s], m)
		Trato.INFORMAR: if t.jefe[i] >= 0: _informa(i, s, m)
	if que != Trato.VENGAR and t.o_que[i] == Trato.NADA and t.valor(i, q, Trato.RIVALIDAD, m / 1440) >= 55: t.proponer(i, Trato.INTRIGAR, q, m + 90 * 1440)

func opciones(i: int, s: int, g: float, m: int) -> Dictionary:
	## Peso de cada salida según el carácter. Lo que no tiene sentido para esa persona pesa 0.
	var q := t.r_quien[s]; var b := i * R; var af := t.valor(i, q, Trato.AFECTO, m / 1440); var temor := t.valor(i, q, Trato.TEMOR, m / 1440) / 15.0; var o := {}
	if t.r_a[s] == i:
		o = {Trato.OLVIDAR: 9 - g - rasgo[b + RENCOR], Trato.EVITAR: g + temor - 2.5 * rasgo[b + VALOR], Trato.PERDONAR: af / 8.0 + 3 - rasgo[b + RENCOR],
			Trato.VENGAR: (g + rasgo[b + RENCOR] + rasgo[b + ORGULLO] + rasgo[b + VALOR] - 10 - temor) if t.o_que[i] == Trato.NADA and t.vivo[q] and g >= 1.5 else 0.0,
			Trato.DENUNCIAR: rasgo[b + CIVISMO] + g - 6 if g >= 4.5 and t.ef[t.r_hecho[s] * 8 + 6] >= 3 and t.r_hecho[s] not in [H_INFIEL, H_RUPTURA] else 0.0}
		if t.r_hecho[s] == H_INFIEL and t.pareja[i] == q: o[Trato.VENGAR] = 0.0; o[Trato.ROMPER] = 6.0 + rasgo[b + ORGULLO]
	else: o = {Trato.OLVIDAR: 8.0, Trato.DENUNCIAR: rasgo[b + CIVISMO] + g - 8 if g >= 4.5 and t.ef[t.r_hecho[s] * 8 + 6] >= 3 and t.r_fuente[s] == Trato.VIO and t.r_hecho[s] not in [H_INFIEL, H_RUPTURA] else 0.0}
	if t.jefe[i] >= 0 and g >= 1.5: o[Trato.INFORMAR] = 8.0
	var f := Poblacion.ficha(t.ids[i]) if activo[i] else {}
	return Ficha.modulo(f).sopesar(f, t.hechos[t.r_hecho[s]], o) if f.has("criatura") else o

func _perdona(i: int, j: int) -> void:
	for s in range(i * Trato.RECUERDOS, i * Trato.RECUERDOS + Trato.RECUERDOS):
		if t.r_grav[s] and t.r_quien[s] == j and t.ef[t.r_hecho[s] * 8 + 7] < 0: t.r_dec[s] = Trato.PERDONAR; t.r_grav[s] = maxi(t.r_grav[s] - 2, 1)
	var l := t.busca(i, j)
	if l >= 0: t.suma(l, Trato.RIVALIDAD, -15); t.suma(l, Trato.AFECTO, 6)
	if t.o_contra[i] == j and t.o_que[i] in [Trato.VENGARSE, Trato.INTRIGAR]: t.soltar(i)

func _informa(i: int, s: int, m: int) -> void:
	## Quien responde ante alguien le cuenta lo que sabe, con sus datos. Lo que haga con ello es cosa suya.
	var q := t.r_quien[s]; var j := t.jefe[i]
	if not entera(j, q, t.r_hecho[s], t.r_a[s], i, t.r_cert[s] * 9 / 10, m): return
	_apunta("informe"); var v := sabe_casa(i, q)
	if v >= 0: t.saber(j, Trato.D_CASA, q, v, 85, i, m)

func _objetivo(i: int, m: int) -> void:
	## Un paso hacia lo que quiere. Todo caduca: nadie se queda enganchado para siempre.
	var o := t.o_contra[i]; var que := int(t.o_que[i])
	if m >= t.o_hasta[i] or not t.vivo[o]: t.soltar(i); return
	if que != Trato.VENGARSE or m % 1440 < 480: return
	if not activo[o]:                             # el jugador, o alguien sin rutina: lo resuelve el juego
		if sabe_casa(i, o) >= 0 and t.o_paso[i] < 3: t.o_paso[i] += 1; pide("visita" if t.o_paso[i] > 1 else "ronda", i, o, -1, m)
		elif t.o_paso[i] == 0: t.o_paso[i] = 1; pide("busca", i, o, -1, m)
		return
	var c := circulo(i, m); var juntos := c >= 0 and circulo(o, m) == c
	if not juntos and (sabe_casa(i, o) < 0 or circulo(o, m) < 0 or tipo_lugar[circulo(o, m)] != Trato.CASA or az.randi() % 3): return      # tiene que dar con él, o saber dónde vive y pillarlo allí
	var s := t.peor(i, o, m); var g := t.ef[t.r_hecho[s] * 8 + 6] if s >= 0 else 1
	var fuerza := g + rasgo[i * R + VALOR] - 4 + az.randi() % 3; t.soltar(i); _apunta("venganza")
	sucede(i, H_DESPLANTE if fuerza <= 1 else (H_INSULTO if fuerza <= 4 else (H_EMPUJON if fuerza <= 6 else H_GOLPE)), o, [], m, c if juntos else CAMINO)
	for k in range(i * Trato.RECUERDOS, i * Trato.RECUERDOS + Trato.RECUERDOS): if t.r_grav[k] and t.r_quien[k] == o: t.r_dec[k] = Trato.ZANJADO

func pide(que: String, i: int, contra: int, h: int, m: int) -> void:
	## Cosas que necesitan al juego (llamar a tu puerta, ir a la policía). Esperan a que alguien las atienda. Lo mismo, de la misma persona contra
	## la misma, es un solo asunto con la fecha de la última vez; así no crece sin límite y no se pierde ninguno.
	_apunta(que); var a := [m, que, t.ids[i], t.ids[contra], "" if h < 0 else t.hechos[h]]
	for k in asuntos.size(): if asuntos[k].slice(1) == a.slice(1): asuntos.remove_at(k); break
	if asuntos.size() >= TOPE_ASUNTOS:           # cientos de pendientes a la vez: se deja ir el más viejo de los que menos importan
		var menos := 0
		for k in asuntos.size(): if PESO_ASUNTO.find(asuntos[k][1]) < PESO_ASUNTO.find(asuntos[menos][1]): menos = k
		asuntos.remove_at(menos)
	asuntos.append(a)
const TOPE_ASUNTOS := 512
const PESO_ASUNTO := ["busca", "ronda", "visita", "denuncia"]      # de menos a más
