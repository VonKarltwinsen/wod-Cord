class_name Charla
## Monta la charla del día a día con piezas escritas a mano (content/charlas). Nunca se rellenan huecos en una frase: se
## elige la pieza que mejor encaja con quién habla, cómo está, la hora, vuestro trato y lo que ha pasado, y que no se haya
## oído hace poco. El resultado es una ficha de diálogo normal, así que la caja de texto no sabe que no está escrita de antes.
##   pieza: {id, clase, si: [condiciones], t: [variantes], peso?, fijo?}    variante: una frase, una lista de frases seguidas o {t: [frases], op: [{t, r: [respuesta], trato?, rasgo?, hace?, op?}]},
##   donde op es lo que puedes contestarle tú a eso (y dentro de cada réplica, otra vez op: el tira y afloja sigue); «hace» es lo que le has hecho con esa frase (HACE), y se recuerda y se cuenta; con «de_noche», otra variante: de noche, la misma persona cuenta lo que de día se calla
const CLASES := ["saludo", "otra_vez", "que_tal", "barrio", "oficio", "pulso", "calar", "corta", "despedida", "oida", "al_pasar", "grito_pelea", "grito_huye", "grito_suplica", "grito_testigo", "grito_defiende", "grito_amigo", "grito_llama", "grito_cae", "grito_socorro", "grito_sangra", "grito_no_habla", "grito_acorralado", "grito_suelo", "grito_ve_sangre", "grito_oye", "p_que_tal", "p_barrio", "p_calar", "p_adios", "muerte_golpes", "muerte_navaja", "muerte_sangre", "muerte_hambre", "muerte_sueno", "muerte_caida", "muerte_otra"] + Chats.CLASES
const MUERTES := ["golpes", "navaja", "sangre", "hambre", "sueno", "caida", "otra"]      # clases «muerte_…»: lo último que se lee
const HACE := ["insulto", "amenaza"]      # lo que se le puede hacer a alguien de palabra; los nombres, de content/reglas/trato.json
const TEMAS := ["que_tal", "barrio", "oficio", "pulso", "calar"]      # «pulso»: buscarle las cosquillas. Cada uno, con su pregunta: la de la pieza (`p`) o una de la clase «p_…»
const RECIENTE := 260            # piezas que se recuerdan para no repetirlas
const CABEN := 7                 # opciones que caben en pantalla
const GENTE := 300               # personas con las que se recuerda haber hablado; se olvida la más antigua
static var _por_clase := {}
static var _pieza := {}          # la última elegida
static var _replicas := []        # y las réplicas de su variante
static var _repetida := false      # y si ya se había oído
static var memoria := Callable() # solo para las pruebas: sustituye a lo que recuerda Vida

static func piezas(clase: String) -> Array:
	if _por_clase.is_empty():
		for p in Catalogo.todas("charla").values(): _por_clase.get_or_add(p.clase, []).append(p)
	return _por_clase.get(clase, [])

static func recuerdo(id: String) -> Dictionary:
	## Lo peor que recuerda de ti: {h: qué hiciste, f: "propio" (se lo hiciste), "vio" u "oyo"}, o vacío.
	return memoria.call(id) if memoria.is_valid() else Vida.de_que_hablar(id)

static func _fuente(t: Trato, i: int, s: int) -> String:
	return "propio" if t.r_a[s] == i else ("vio" if t.r_fuente[s] == Trato.VIO or t.r_fuente[s] == i else "oyo")

static func rumor(id: String) -> Dictionary:
	## Lo que más le da que hablar de otros vecinos, y que ha pasado de verdad: {h, quien, a, f}, o vacío. Lo que hizo él mismo se lo calla.
	var t := Vida.c.t; var i := Vida.n(id); var j := Vida.n(Partida.personaje.id); var mejor := -1; var m := 0.4
	if i < 0: return {}
	for s in range(i * Trato.RECUERDOS, i * Trato.RECUERDOS + Trato.RECUERDOS):
		if t.r_grav[s] == 0 or t.r_quien[s] in [i, j, -1] or t.r_a[s] in [j, -1]: continue
		var p := t.peso(s, Tiempo.minuto)
		if p > m: m = p; mejor = s
	return {} if mejor < 0 else {"h": t.hechos[t.r_hecho[mejor]], "quien": t.ids[t.r_quien[mejor]], "a": t.ids[t.r_a[mejor]], "f": _fuente(t, i, mejor)}

static func pareja(id: String) -> String:
	var i := Vida.n(id); var p := Vida.c.t.pareja[i] if i >= 0 else -1
	return Vida.c.t.ids[p] if p >= 0 else ""

static func _nombres(l: Array, id: String) -> Array:
	## Los únicos huecos de una pieza son nombres de gente de verdad: {quien} se lo hizo a {a}; {pareja}, la suya.
	if not l.any(func(x: String) -> bool: return "{" in x): return l
	var r := rumor(id); var p := pareja(id)
	return l.map(func(x: String) -> String: return x.replace("{quien}", Hebras.nombre(r.quien) if r else "").replace("{a}", Hebras.nombre(r.a) if r else "").replace("{pareja}", Hebras.nombre(p) if p else ""))

static func _libro() -> Dictionary:
	return Partida.mundo.get_or_add("charla", {"gente": {}, "dicho": []})

static func veces(id: String) -> int: return int(_libro().gente.get(id, [0, 0])[0])
static func ultima(id: String) -> int: return int(_libro().gente.get(id, [0, -99999999])[1])

static func anotar(id: String) -> void:
	## Habéis hablado. El trato mejora una vez al día, y no con quien tiene algo contra ti.
	var g: Dictionary = _libro().gente
	if ultima(id) / 1440 != Tiempo.minuto / 1440 and recuerdo(id).is_empty(): Poblacion.cambiar_relacion(id, Partida.personaje.id, "confianza", 1 if Voces.conducta(id) in ["hosco", "solitario"] else 2)
	var n := mini(veces(id) + 1, 999); g.erase(id); g[id] = [n, Tiempo.minuto]
	while g.size() > GENTE:
		var vieja := ""
		for k in g: if vieja == "" or int(g[k][1]) < int(g[vieja][1]): vieja = k
		g.erase(vieja)

static func muerte(causa := "otra") -> String:
	## Texto para `Juego.morir`, según de qué, la hora y el tiempo que hace.
	return " ".join(elegir("muerte_" + (causa if causa in MUERTES else "otra"), Partida.personaje.id))

static func _ahora(v: Variant) -> Variant: return v.de_noche if v is Dictionary and v.has("de_noche") and Tiempo.es_de_noche() else v

static func _peso(p: Dictionary) -> int: return p.get("si", []).size() * 2 + int(p.get("peso", 0))

static func elegir(clase: String, id: String) -> Array:
	## La mejor pieza de una clase para esta persona y este momento, como lista de frases. Vacía si no hay ninguna.
	var antes := Narrativa.otro; Narrativa.otro = id
	var dicho: Array = _libro().dicho; var nuevas := []; var viejas := []; var tope := 0; var grave := 0
	for p in piezas(clase):
		if not Narrativa.cumple(p.get("si", [])): continue
		var peso := _peso(p)
		for k in ([absi(hash([p.id, id])) % p.t.size()] if p.get("fijo", false) else range(p.t.size())):      # «fijo»: dato de su vida, siempre el mismo
			var v: Variant = _ahora(p.t[k]); var c := hash([p.id, k] if is_same(v, p.t[k]) else [p.id, k, "noche"]); var sitio := dicho.rfind(c)
			if sitio < 0: nuevas.append([peso, c, v, p]); tope = maxi(tope, peso)
			else: viejas.append([sitio, c, v, p]); grave = maxi(grave, peso)
	Narrativa.otro = antes
	if clase == "saludo" and grave >= tope + 6:            # a quien le hiciste algo serio no se le pasa por haberlo dicho ya
		nuevas = []; viejas = viejas.filter(func(x: Array) -> bool: return _peso(x[3]) >= grave - 2)
	_pieza = {}; _replicas = []; _repetida = nuevas.is_empty()
	if nuevas.is_empty() and viejas.is_empty(): return []
	var e: Array
	if nuevas:
		nuevas = nuevas.filter(func(x: Array) -> bool: return x[0] >= tope - 2)      # lo concreto gana a lo general
		var suma := 0
		for x in nuevas: suma += x[0] + 1
		var r := Partida.azar.randi_range(1, suma)
		for x in nuevas:
			r -= x[0] + 1; e = x
			if r <= 0: break
	else:
		viejas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); e = viejas[0]      # todo dicho: lo que hace más que no se oye
	dicho.erase(e[1]); dicho.append(e[1])
	if dicho.size() > RECIENTE: dicho.pop_front()
	_pieza = e[3]; var dice: Variant = e[2]
	if dice is Dictionary: _replicas = dice.get("op", []); dice = dice.t
	return _nombres(dice if dice is Array else [dice], id)

static func dicho(t: String, id: String) -> String:
	## Lo que dices tú: a la gente mayor, de usted (content/reglas/usted.json).
	return Catalogo.ficha("reglas", "usted").frases.get(t, t) if Voces.tipo(id) == "mayor" else t

static func _contesta(nodos: Dictionary, suyas: Dictionary, c: String, replicas: Array, id: String, como := Callable()) -> void:
	## Cuelga del nodo `c` lo que puedes contestarle, lo que te dice a eso y lo que venga detrás. `como`: cómo lo escribe, en el móvil.
	for r: Dictionary in replicas:
		var n := "%s_%d" % [c, suyas[c].size()]; var q := {"t": dicho(r.t, id), "ir": n, "replica": true, "clave": "r_" + c}; var antes := []
		if r.has("rasgo"): q["rasgo"] = r.rasgo
		nodos[n] = {"t": _nombres(r.r, id)}
		if como.is_valid(): nodos[n].t = nodos[n].t.map(como)
		if r.has("hace"): antes.append({"hace": r.hace})
		if r.has("trato"): antes.append({"trato": r.trato})
		if antes: nodos[n]["antes"] = antes
		suyas[c].append(q); suyas[n] = []; _contesta(nodos, suyas, n, r.get("op", []), id, como)

static func montar(id: String) -> Dictionary:
	var h := Hebras.toca(id)
	if h and h.paso.get("aborda", false): return Catalogo.ficha("dialogo", h.paso.dialogo)      # tiene algo que decirte y viene a decírtelo
	var nodos := {"hola": {"antes": [{"charlado": id}], "t": elegir("otra_vez" if Tiempo.minuto - ultima(id) < 90 else "saludo", id)}}; var suyas := {"hola": []}
	_contesta(nodos, suyas, "hola", _replicas, id)
	nodos.merge({"corta": {"t": elegir("corta", id)}, "adios": {"t": elegir("despedida", id)}})
	var ops := []
	if h: ops.append({"t": h.paso.op, "va": h.paso.dialogo, "clave": "hebra"})
	for c in TEMAS:
		if c == "calar" and int(Partida.personaje.atributos.percepcion) < 3: continue
		var l := elegir(c, id)
		if c == "oficio" and Hebras.de(id).has("oficio"):      # quien tiene una historia tiene su propio oficio
			_pieza = Hebras.de(id).oficio; _replicas = []; l = [_pieza.t[veces(id) % _pieza.t.size()]]
		if l.is_empty() or (c == "pulso" and _repetida): continue      # las cosquillas, una vez: a la segunda no pican
		var p: Array = _pieza.get("p", []); suyas[c] = []
		nodos[c] = {"t": l}; var o := {"t": p[absi(hash([id, Tiempo.minuto])) % p.size()] if p else "", "ir": c, "clave": c}
		_contesta(nodos, suyas, c, _replicas, id)
		if p.is_empty(): o.t = elegir("p_" + c, id)[0]
		if c == "calar": nodos.calar["quien"] = ""; o["rasgo"] = ["percepcion", 3]
		ops.append(o)
	if veces(id) >= 2 and not Chats.tiene(id):              # ya os conocéis: se le puede pedir el teléfono
		var q := Chats.pide(id); var lleno: bool = Partida.mundo.get("telefonos", {}).size() >= Chats.TOPE
		nodos["tel"] = {"t": ["*Abres la agenda. Sesenta nombres. No cabe nadie más si no sale alguien."]} if lleno else {"t": elegir("tel_" + q, id)}
		if q == "si" and not lleno: nodos.tel["antes"] = [{"telefono": true}]
		suyas["tel"] = []; ops.append({"t": elegir("p_tel", id)[0], "ir": "tel", "clave": "tel"})
	ops.append({"t": elegir("p_adios", id)[0], "ir": "adios"})
	for o: Dictionary in ops: o.t = dicho(o.t, id)
	for n in suyas:
		var resto := ops.filter(func(o: Dictionary) -> bool: return o.get("clave", "") != n)
		if suyas[n].any(func(o: Dictionary) -> bool: return not o.has("rasgo")): resto = [ops[-1]]      # te ha dicho algo a la cara: o contestas o te vas
		while suyas[n].size() + resto.size() > CABEN: resto.remove_at(resto.size() - 2)      # lo que no cabe vuelve en cuanto contestas
		if nodos[n].get("antes", []).any(func(e: Dictionary) -> bool: return e.get("hace", "") == "amenaza"): continue      # después de una amenaza no se charla
		nodos[n].op = suyas[n] + resto; nodos[n].ir = "corta"
	return {"id": "charla/" + id, "quien": Hebras.nombre(id), "inicio": [{"ir": "hola"}], "nodos": nodos, "paciencia": Voces.paciencia(id)}
