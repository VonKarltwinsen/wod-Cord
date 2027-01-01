class_name Equipo
## Lo que una persona lleva encima: ropa por partes del cuerpo, las manos y lo que guarda en bolsillos y bolsos. Las mismas reglas para todos.
## Una cosa es {"o": clase} y, si hace falta: "n" cuántas (las que se amontonan), "col" su color, "g" lo que tiene dentro, una lista por
## compartimento. Las fichas de cada clase están en content/objetos. Aquí solo hay cuentas: nada de dibujo ni de mapas.
const PARTES := ["cabeza", "cara", "cuello", "hombro", "espalda", "fuera", "encima", "debajo", "piernas", "pies", "muneca"]
const MUDAS := ["piernas", "debajo"]           # lo que, si falta, deja ver la ropa interior
const HONDO := 4                               # bolsas dentro de bolsas: más allá no se mira
const CAPAS := 10                              # ni se meten unas en otras más veces que estas: un archivo no admite cualquier profundidad

class Sitio extends RefCounted:
	## Un hueco donde caben cosas: un bolsillo, las manos, un cajón, el suelo.
	var nombre: String
	var lista: Array
	var cabe: float
	var tam: int
	var de: Dictionary                         # la cosa de la que es compartimento; vacío, si no es de ninguna
	var manos := false
	var capa := 0                              # cuántas bolsas tiene alrededor; 0, el suelo, un mueble o las manos
	func _init(n: String, l: Array, c: float, t: int, d := {}, m := false) -> void: nombre = n; lista = l; cabe = c; tam = t; de = d; manos = m

static func clase(c: Dictionary) -> Dictionary: return Catalogo.ficha("objeto", str(c.o))
static func cuantas(c: Dictionary) -> int: return int(c.get("n", 1))
static func nombre(c: Dictionary) -> String: return str(clase(c).nombre) + (" (%d)" % cuantas(c) if cuantas(c) > 1 else "")
static func color(c: Dictionary) -> String: return str(c.get("col", clase(c).col))

static func nuevo(o: String, n := 1, col := "") -> Dictionary:
	var r := {"o": o}; var f := Catalogo.ficha("objeto", o)
	if n > 1: r.n = mini(n, int(f.get("junta", 1)))
	if col != "": r.col = col
	if f.has("guarda"): r.g = f.guarda.map(func(_x: Dictionary) -> Array: return [])
	return r

static func dentro(c: Dictionary) -> Array:
	var r := []
	for l in c.get("g", []): r.append_array(l)
	return r

static func peso(c: Dictionary) -> float:
	var r := float(clase(c).peso) * cuantas(c)
	for x in dentro(c): r += peso(x)
	return r

static func bulto(c: Dictionary) -> float:
	var r := float(clase(c).bulto) * cuantas(c)
	for x in dentro(c): r += bulto(x)
	return r

static func ocupado(l: Array) -> float:
	var r := 0.0
	for x in l: r += bulto(x)
	return r

static func capas(c: Dictionary) -> int:
	## Cuántas bolsas, unas dentro de otras, hay en ella: 0 si no lleva nada dentro.
	var r := 0
	for x in dentro(c): r = maxi(r, 1 + capas(x))
	return r

static func de_dos_manos(c: Dictionary) -> bool: return int(clase(c).get("manos", 1)) == 2
static func contiene(c: Dictionary, lista: Array) -> bool:
	## ¿Esa lista es de la propia cosa o de algo que lleva dentro?
	for l in c.get("g", []):
		if is_same(l, lista): return true
		for x in l: if contiene(x, lista): return true
	return false

# --- huecos ---
static func vacio() -> Dictionary: return {"puesto": {}, "manos": []}

static func manos(cosas: Dictionary) -> Sitio: return Sitio.new("Manos", cosas.manos, 0.0, 9, {}, true)

static func bolsillos(c: Dictionary, n := 0) -> Array[Sitio]:
	## Los huecos de una cosa. Valen hasta el siguiente cambio: después, se piden otra vez.
	var r: Array[Sitio] = []; var g: Array = clase(c).get("guarda", [])
	if n >= HONDO: return r
	for i in mini(g.size(), c.get("g", []).size()):
		r.append(Sitio.new(g[i].nombre, c.g[i], float(g[i].cabe), int(g[i].tam), c)); r[-1].capa = n + 1
	for s: Sitio in r.duplicate():
		for x in s.lista:
			for t in bolsillos(x, n + 1): t.cabe = minf(t.cabe, ocupado(t.lista) + maxf(0.0, s.cabe - ocupado(s.lista))); r.append(t)      # una bolsa no crece más que el sitio en el que va
	return r

static func sitios(cosas: Dictionary) -> Array[Sitio]:
	## Todos los huecos que lleva encima, de los más a mano a los más hondos.
	var r: Array[Sitio] = []
	for p in ["piernas", "fuera", "encima", "debajo", "hombro", "espalda", "cuello", "cabeza", "cara", "pies"]: if cosas.puesto.has(p): r.append_array(bolsillos(cosas.puesto[p]))
	for x in cosas.manos: r.append_array(bolsillos(x))
	return r

static func caben(s: Sitio, c: Dictionary) -> int:
	## Cuántas unidades de esa cosa entran ahí.
	var f := clase(c)
	if s.manos:
		var libres := 2
		for x in s.lista: libres -= 2 if de_dos_manos(x) else 1
		return cuantas(c) if libres >= (2 if de_dos_manos(c) else 1) else 0
	if int(f.tam) > s.tam or contiene(c, s.lista) or (s.capa > 0 and c.has("g") and s.capa + capas(c) > CAPAS): return 0
	if c.has("g"): return 1 if ocupado(s.lista) + bulto(c) <= s.cabe + 0.0001 else 0
	var b := float(f.bulto)
	return cuantas(c) if b <= 0.0 else clampi(floori((s.cabe - ocupado(s.lista) + 0.0001) / b), 0, cuantas(c))

static func igual(a: Dictionary, b: Dictionary) -> bool:
	return a.o == b.o and not a.has("g") and not b.has("g") and a.get("col", "") == b.get("col", "")

static func mete(s: Sitio, c: Dictionary) -> int:
	## Guarda lo que quepa y devuelve cuántas unidades no han entrado. Lo que sobra se queda en «c», que sigue siendo de quien llama.
	var n := caben(s, c); var total := cuantas(c)
	if n <= 0: return total
	var tope := int(clase(c).get("junta", 1)); var queda := n
	if tope > 1:
		for x in s.lista:
			if queda <= 0: break
			if igual(x, c): var k := mini(queda, tope - cuantas(x)); if k > 0: x.n = cuantas(x) + k; queda -= k
	while queda > 0:
		if n == total and queda == total: s.lista.append(c); return 0          # entera y tal cual
		var t: Dictionary = c.duplicate(true); var k := mini(queda, tope); t.erase("n")
		if k > 1: t.n = k
		s.lista.append(t); queda -= k
	if total - n > 1: c.n = total - n
	else: c.erase("n")
	return total - n

static func mejor_sitio(cosas: Dictionary, c: Dictionary) -> Sitio:
	## Donde la guardaría cualquiera: el hueco más justo en el que entre entera; si no hay ninguno, la mano.
	var mejor: Sitio = null; var nota := INF; var n := cuantas(c)
	for s in sitios(cosas):
		if caben(s, c) < n: continue
		var q := s.cabe + (0.5 if s.de.o in ["bolsa", "caja_carton"] else 0.0) + (-5.0 if int(clase(c).get("tam", 1)) == 0 and s.tam == 0 else 0.0) - (0.3 if int(clase(c).get("junta", 1)) > 1 and s.lista.any(func(x: Dictionary) -> bool: return igual(x, c)) else 0.0)
		if q < nota: nota = q; mejor = s
	if mejor == null and caben(manos(cosas), c) >= n: mejor = manos(cosas)
	return mejor

static func saca(s: Sitio, c: Dictionary, n := 0) -> Dictionary:
	## La quita de ahí (entera o n unidades) y la devuelve; vacío, si no estaba.
	for i in s.lista.size():
		if not is_same(s.lista[i], c): continue
		if n <= 0 or n >= cuantas(c): s.lista.remove_at(i); return c
		var t: Dictionary = c.duplicate(true); t.erase("n")
		if n > 1: t.n = n
		if cuantas(c) - n > 1: c.n = cuantas(c) - n
		else: c.erase("n")
		return t
	return {}

# --- ropa ---
static func parte(c: Dictionary) -> String: return str(clase(c).get("donde", ""))

static func pon(cosas: Dictionary, c: Dictionary) -> Dictionary:
	## Se la pone y devuelve lo que llevaba en ese sitio (vacío, si nada). La cosa ya tiene que estar fuera de cualquier lista.
	var p := parte(c); var antes: Dictionary = cosas.puesto.get(p, {}); cosas.puesto[p] = c; return antes

static func quita(cosas: Dictionary, p: String) -> Dictionary:
	var c: Dictionary = cosas.puesto.get(p, {}); cosas.puesto.erase(p); return c

static func vestir(a: Dictionary) -> Dictionary:
	## La ropa que corresponde a un aspecto dibujado, hecha prendas de verdad.
	var r := vacio(); var t := str(a.get("torso", "abrigo")); var pone := func(o: String, k: String, d: String) -> void: if Catalogo.hay("objeto", o): pon(r, nuevo(o, 1, str(a.get(k, d))))
	if Catalogo.ficha("objeto", t).get("donde", "") == "debajo": pone.call(t, "camisa", "#8a1c2a")
	else: pone.call(t, "abrigo", "#3a3444"); pone.call("camiseta" if t != "jersey" else "camisa", "camisa", "#8a1c2a")
	pone.call("falda" if str(a.get("piernas", "")) == "medias" else str(a.get("piernas", "pantalon")), "pantalon", "#33384c"); pone.call(str(a.get("pies", "zapatos")), "zapatos", "#221f28")
	for x in a.get("extras", []): pone.call(str(x), "otro" if x != "gafas" else "-", "#6a3a3a" if x != "gafas" else "#1a1a20")
	return r

static func aspecto(cuerpo: Dictionary, cosas: Dictionary) -> Dictionary:
	## Cómo se le ve: el cuerpo de su ficha con la ropa que lleva puesta de verdad.
	var r := cuerpo.duplicate(); var p: Dictionary = cosas.puesto; var x := []
	for k in ["fuera", "encima", "debajo"]: if p.has(k): r.torso = clase(p[k]).pieza; r.abrigo = color(p[k]); break
	if p.has("debajo"): r.camisa = color(p.debajo)
	else: r.camisa = "#cfcac0"                      # camiseta interior
	if not (p.has("fuera") or p.has("encima") or p.has("debajo")): r.torso = "camiseta"
	elif r.torso in ["camisa", "camiseta"]: r.camisa = r.abrigo
	r.piernas = clase(p.piernas).pieza if p.has("piernas") else "calzon"; r.pantalon = color(p.piernas) if p.has("piernas") else "#3a3f4c"
	r.pies = clase(p.pies).pieza if p.has("pies") else "calcetines"; r.zapatos = color(p.pies) if p.has("pies") else "#b8b4ac"
	for k in [["cara", ""], ["cabeza", "gorro"], ["cuello", "bufanda"], ["espalda", "mochila"], ["hombro", "bolso"], ["muneca", ""]]:
		if not p.has(k[0]): continue
		x.append(clase(p[k[0]]).pieza)
		if k[1]: r["col_" + k[1]] = color(p[k[0]])
	if cosas.manos.size(): r.en_mano = cosas.manos[0].o
	r.extras = x; return r

static func abrigo(cosas: Dictionary) -> int:
	var r := 0
	for k in cosas.puesto: r += int(clase(cosas.puesto[k]).get("abriga", 0))
	return r

# --- peso ---
static func carga(cosas: Dictionary) -> float:
	## Kilos que se notan: la ropa puesta pesa menos y lo que va a la espalda, también.
	var r := 0.0
	for k in cosas.puesto:
		var c: Dictionary = cosas.puesto[k]; r += float(clase(c).peso) * 0.3
		for x in dentro(c): r += peso(x) * (0.75 if k == "espalda" else 1.0)
	for c in cosas.manos: r += peso(c)
	return r

static func comodo(f: Dictionary) -> float: return 5.0 + 3.0 * float(f.get("atributos", {}).get("fuerza", 2))

static func lastre(f: Dictionary) -> float:
	## De 0 (ni lo notas) a 1 (apenas puedes con ello).
	var k := comodo(f); return clampf((carga(f.get("cosas", vacio())) - k) / k, 0.0, 1.0)

# --- revisión ---
static func repasa(cosas: Variant) -> PackedStringArray:
	## Deja en orden lo que venga de un archivo: tira lo que no existe y saca de un sitio lo que allí no puede estar. Devuelve lo que ha arreglado.
	var r: PackedStringArray = []
	if not cosas is Dictionary: return PackedStringArray(["no hay cosas"])
	if not cosas.get("puesto") is Dictionary: cosas.puesto = {}; r.append("ropa ilegible")
	if not cosas.get("manos") is Array: cosas.manos = []; r.append("manos ilegibles")
	for p in cosas.puesto.keys():
		var c: Variant = cosas.puesto[p]
		if not _vale(c, r) or parte(c) != p: cosas.puesto.erase(p); r.append("prenda que no va en «%s»" % p)
	repasa_lista(manos(cosas), r)
	return r

static func repasa_lista(s: Sitio, r: PackedStringArray, n := 0) -> void:
	var l := s.lista.duplicate(); s.lista.clear()
	for c in l:
		if not _vale(c, r, n + 1): r.append("cosa desconocida en «%s»" % s.nombre)
		elif mete(s, c) > 0: r.append("no cabía en «%s»: %s" % [s.nombre, c.o])

static func _vale(c: Variant, r: PackedStringArray, n := 0) -> bool:
	if not c is Dictionary or not c.get("o") is String or not Catalogo.hay("objeto", c.o) or n > CAPAS * 3: return false
	var f := clase(c)
	if c.has("n"):
		var k := clampi(int(c.n), 1, int(f.get("junta", 1)))
		if k != int(c.n): r.append("montón imposible: %s" % c.o)
		if k > 1: c.n = k
		else: c.erase("n")
	if f.has("guarda"):
		var g: Variant = c.get("g"); if not g is Array: g = []
		var h := []
		for i in f.guarda.size():
			var l: Array = g[i] if i < g.size() and g[i] is Array else []; h.append(l)
		c.g = h
		for i in h.size(): repasa_lista(Sitio.new(f.guarda[i].nombre, h[i], float(f.guarda[i].cabe), int(f.guarda[i].tam), c), r, n)
	elif c.has("g"): c.erase("g"); r.append("no tiene bolsillos: %s" % c.o)
	return true

static func cuenta(cosas: Dictionary) -> Dictionary:
	## Cuántas hay de cada clase, dentro de lo que sea: sirve para comprobar que nada se pierde ni se duplica.
	var r := {}
	for k in cosas.puesto: _suma(r, cosas.puesto[k])
	for c in cosas.manos: _suma(r, c)
	return r

static func _suma(r: Dictionary, c: Dictionary) -> void:
	r[c.o] = int(r.get(c.o, 0)) + cuantas(c)
	for x in dentro(c): _suma(r, x)

static func busca(cosas: Dictionary, o: String) -> bool: return cuenta(cosas).has(o)
