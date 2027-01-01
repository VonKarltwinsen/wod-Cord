class_name Trasiego
extends RefCounted
## Mover cosas entre lo que llevas encima y lo que tienes a mano: el suelo, un mueble abierto o alguien que no puede impedírtelo.
## Cada orden deja todo en su sitio o no hace nada, y devuelve una frase para quien juega. La pantalla (ui/inventario.gd) solo pinta.
var yo: Dictionary               # lo que llevas: {"puesto", "manos"}
var mapa: String
var casilla: Vector2i
var mueble: Equipo.Sitio
var otro: Dictionary             # lo que lleva la otra persona
var otro_id := ""
var abiertas: Array = []         # carteras y bolsas sin colgar cuyo contenido se está mirando

func _init(cosas: Dictionary, m: String, c: Vector2i) -> void: yo = cosas; mapa = m; casilla = c

func con_mueble(o: Dictionary) -> Trasiego: mueble = Objetos.abre(mapa, o); return self
func con_persona(id: String) -> Trasiego: otro_id = id; otro = Objetos.de(id); return self

# --- qué se ve ---
func mias() -> Array: return _de_alguien(yo, "yo")

func suyas() -> Array:
	var r := []
	if otro_id: r.append({"t": Hebras.nombre(otro_id), "vacio": false}); r.append_array(_de_alguien(otro, "otro"))
	if mueble:
		r.append({"t": mueble.nombre, "vacio": mueble.lista.is_empty()})
		for c in mueble.lista: _fila(r, {"c": c, "s": mueble, "de": "mueble", "sangra": 0})
	var hay := false; var i := r.size()
	for q in alcance():
		if not Objetos.hay(mapa, q): continue
		var s := Objetos.suelo(mapa, q); for c in s.lista: hay = true; _fila(r, {"c": c, "s": s, "de": "suelo", "sangra": 0, "casilla": q})
	r.insert(i, {"t": "Suelo", "vacio": not hay}); return r

func alcance() -> Array:
	var r := [casilla]
	for y in [-1, 0, 1]: for x in [-1, 0, 1]: if x or y: r.append(casilla + Vector2i(x, y))
	return r

func _de_alguien(cosas: Dictionary, de: String) -> Array:
	var r := [{"t": "Manos", "vacio": cosas.manos.is_empty()}]; var m := Equipo.manos(cosas)
	for c in cosas.manos: _fila(r, {"c": c, "s": m, "de": de, "sangra": 0, "mano": true})
	r.append({"t": "Puesto", "vacio": cosas.puesto.is_empty()})
	for p in ["fuera", "encima", "debajo", "piernas", "espalda", "hombro", "cabeza", "cara", "cuello", "muneca", "pies"]:
		if cosas.puesto.has(p): _fila(r, {"c": cosas.puesto[p], "p": p, "de": de, "sangra": 0})
	return r

func _fila(r: Array, f: Dictionary) -> void:
	## Las cosas iguales de un mismo sitio van en una fila: «Yogur (3)». Cada orden mueve una.
	for x in r: if x.has("s") and f.has("s") and is_same(x.s.lista, f.s.lista) and Equipo.igual(x.c, f.c): x.veces = int(x.get("veces", 1)) + 1; return
	r.append(f)
	if not f.has("p") and not abiertas.any(func(x: Dictionary) -> bool: return is_same(x, f.c)): return
	var directos := Equipo.bolsillos(f.c).filter(func(s: Equipo.Sitio) -> bool: return is_same(s.de, f.c))
	for s: Equipo.Sitio in directos: for c in s.lista:
		var g := {"c": c, "s": s, "de": f.de, "sangra": int(f.sangra) + 1}
		for k in ["casilla"]: if f.has(k): g[k] = f[k]
		_fila(r, g)

# --- qué se puede hacer con cada fila ---
func ordenes(f: Dictionary) -> Dictionary:
	## actuar, correr y movil son los tres botones. Cada orden: [texto, función].
	if not f.has("c"): return {}
	var mio: bool = f.de == "yo"; var c: Dictionary = f.c; var k := Equipo.clase(c); var r := {}
	r.actuar = ["Dejar", deja.bind(f)] if mio else ["Coger", coge.bind(f)]
	if f.has("p") and mio: r.correr = ["Quitar", quita.bind(f)]
	elif k.has("donde") and not f.has("p"): r.correr = ["Ponerte", pone.bind(f)]
	elif k.has("uso"): r.correr = [k.uso.verbo, usa.bind(f)]
	elif k.has("guarda") and not f.has("p"): r.correr = ["Cerrar" if abiertas.any(func(x: Dictionary) -> bool: return is_same(x, c)) else "Abrir", abre.bind(f)]
	elif f.get("mano", false): r.correr = ["Guardar", guarda.bind(f)]
	elif not (mio and f.get("mano", false)): r.correr = ["A la mano", a_mano.bind(f)]
	if mio and (mueble or otro_id): r.movil = ["Al suelo", suelta.bind(f)]
	elif mio and k.has("donde") and k.has("uso") and not f.has("p"): r.movil = [k.uso.verbo, usa.bind(f)]      # romper una camiseta para vendarse
	elif mio and k.has("uso") and not f.get("mano", false): r.movil = ["A la mano", a_mano.bind(f)]
	return r

func explica(f: Dictionary) -> String: return Equipo.clase(f.c).get("texto", "") if f.has("c") else ""

func estado(f: Dictionary) -> String:
	## Lo llena que va una cosa con bolsillos, o dónde la llevas.
	if not f.has("c"): return ""
	var k := Equipo.clase(f.c); var g: Array = f.c.get("g", []); var l := []
	for i in g.size(): l.append("%s %d%%" % [str(k.guarda[i].nombre).to_lower(), roundi(100.0 * Equipo.ocupado(g[i]) / float(k.guarda[i].cabe))])
	if l: return "Lleno: " + ", ".join(l)
	return "Está en: " + str(f.s.nombre).to_lower() if f.has("s") and f.s.nombre and f.de == "yo" and not f.s.manos else ""

static func kilos(n: float) -> String: return ("%.1f kg" % n).replace(".", ",") if n >= 1.0 else "%d g" % roundi(n * 1000.0)

# --- órdenes ---
func _cosas(f: Dictionary) -> Dictionary: return yo if f.de == "yo" else otro

func _arranca(f: Dictionary, n := 0) -> Dictionary:
	var r: Dictionary
	if f.has("p"): r = Equipo.quita(_cosas(f), f.p) if is_same(_cosas(f).puesto.get(f.p), f.c) else {}
	elif f.de == "suelo" and is_same(f.s.lista, Objetos.suelo(mapa, f.casilla).lista): r = Objetos.coge(mapa, f.casilla, f.c, n)
	else: r = Equipo.saca(f.s, f.c, n)
	if r: _toca(f)
	return r

func _toca(f: Dictionary) -> void:
	if f.de == "mueble": Objetos.tocado(mueble)
	elif f.de == "otro": Objetos.lleva(otro_id, otro)

func _vuelve(f: Dictionary, c: Dictionary) -> void:
	## Lo que no ha cabido vuelve exactamente a donde estaba.
	if f.has("p"): _cosas(f).puesto[f.p] = c
	elif f.de == "suelo" and not f.s.de:
		if not Objetos.deja(mapa, f.casilla, c): Objetos.repon(mapa, f.casilla, c)
	else: f.s.lista.append(c)
	_toca(f)

func _guarda_o_suelta(c: Dictionary) -> String:
	## Vacío si no hay sitio ni en los bolsillos, ni en las manos, ni en el suelo: entonces la cosa sigue siendo de quien llama.
	var n := Equipo.nombre(c); var s := Equipo.mejor_sitio(yo, c)
	if s: Equipo.mete(s, c); return "%s: a la mano." % n if s.manos else "%s: %s." % [n, s.nombre.to_lower()]
	return "%s: al suelo, no te cabe." % n if Objetos.deja(mapa, casilla, c) else ""

func coge(f: Dictionary) -> String:
	var s := Equipo.mejor_sitio(yo, f.c)
	if s == null: return "Hacen falta las dos manos libres." if Equipo.de_dos_manos(f.c) else "No te cabe, y tienes las manos ocupadas."
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	s = Equipo.mejor_sitio(yo, c); if s == null: _vuelve(f, c); return "No te cabe."
	var n := Equipo.nombre(c); Equipo.mete(s, c); return "%s: a la mano." % n if s.manos else "%s: %s." % [n, s.nombre.to_lower()]

func deja(f: Dictionary) -> String:
	if mueble == null and otro_id == "": return suelta(f)
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	var s := mueble if mueble else Equipo.mejor_sitio(otro, c); var n := Equipo.nombre(c)
	if s == null or Equipo.caben(s, c) < Equipo.cuantas(c): _vuelve(f, c); return "No cabe ahí." if mueble else "No le cabe en ningún sitio."
	Equipo.mete(s, c)
	if mueble: Objetos.tocado(mueble)
	else: Objetos.lleva(otro_id, otro)
	return "%s: %s." % [n, s.nombre.to_lower()]

func suelta(f: Dictionary) -> String:
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	var n := Equipo.nombre(c)
	if Objetos.deja(mapa, casilla, c): return "%s: al suelo." % n
	_vuelve(f, c); return "Aquí no cabe nada más."

func pone(f: Dictionary) -> String:
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	var antes := Equipo.pon(yo, c); var n := Equipo.nombre(c)
	if antes.is_empty(): return "Te pones: %s." % n.to_lower()
	var donde := _guarda_o_suelta(antes)
	if donde == "": Equipo.pon(yo, antes); _vuelve(f, c); return "No tienes dónde dejar lo que llevas puesto."
	return "Te pones: %s. %s" % [n.to_lower(), donde]

func quita(f: Dictionary) -> String:
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	var donde := _guarda_o_suelta(c)
	if donde == "": _vuelve(f, c); return "No tienes dónde dejarlo."
	return donde

func guarda(f: Dictionary) -> String:
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	var s := Equipo.mejor_sitio(yo, c); var n := Equipo.nombre(c)
	if s == null or s.manos: _vuelve(f, c); return "No te cabe en ningún bolsillo."
	Equipo.mete(s, c); return "%s: %s." % [n, s.nombre.to_lower()]

func a_mano(f: Dictionary) -> String:
	var m := Equipo.manos(yo)
	if Equipo.caben(m, f.c) < Equipo.cuantas(f.c): return "Hacen falta las dos manos libres." if Equipo.de_dos_manos(f.c) else "Tienes las manos ocupadas."
	var c := _arranca(f); if c.is_empty(): return "Ya no está."
	var n := Equipo.nombre(c); Equipo.mete(m, c); return "%s: a la mano." % n

func abre(f: Dictionary) -> String:
	for i in abiertas.size(): if is_same(abiertas[i], f.c): abiertas.remove_at(i); return ""
	abiertas.append(f.c); return "" if Equipo.dentro(f.c) else "Está vacío."

func usa(f: Dictionary) -> String:
	var u: Dictionary = Equipo.clase(f.c).uso; var p := Partida.personaje
	if f.c.get("g", []).any(func(x: Array) -> bool: return x.size() > 0): return "Antes, vacía los bolsillos."
	if u.has("venda"):
		if not Salud.de(p).sangra: return "No sangras. Mejor guardarlo."
		Salud.venda(p, float(u.venda))
	var c := _arranca(f, 1); if c.is_empty(): return "Ya no está."
	Narrativa.aplicar(u.get("efectos", []))
	if u.has("deja"):                                    # la lata, la botella: no desaparecen
		var q := Equipo.nuevo(u.deja); if u.has("deja_n"): q.n = int(u.deja_n)
		var s := Equipo.mejor_sitio(yo, q)
		if s: Equipo.mete(s, q)
		elif not Objetos.deja(mapa, casilla, q) and f.has("s"): f.s.lista.append(q); _toca(f)      # se queda donde estaba llena
	return u.dice
