class_name Charla
## Monta la charla del día a día con piezas escritas a mano (content/charlas). Nunca se rellenan huecos en una frase: se
## elige la pieza que mejor encaja con quién habla, cómo está, la hora, vuestro trato y lo que ha pasado, y que no se haya
## oído hace poco. El resultado es una ficha de diálogo normal, así que la caja de texto no sabe que no está escrita de antes.
##   pieza: {id, clase, si: [condiciones], t: [variantes], peso?, fijo?}    variante: una frase o una lista de frases seguidas
const CLASES := ["saludo", "otra_vez", "que_tal", "barrio", "oficio", "calar", "corta", "despedida", "oida", "al_pasar"]
const PREGUNTAS := ["que_tal", "barrio", "oficio"]
const RECIENTE := 160            # piezas que se recuerdan para no repetirlas
const GENTE := 300               # personas con las que se recuerda haber hablado; se olvida la más antigua
static var _por_clase := {}
static var memoria := Callable() # la pone el sistema de recuerdos: func(id) -> {h: qué hiciste, f: "propio"|"vio"|"oyo"}

static func piezas(clase: String) -> Array:
	if _por_clase.is_empty():
		for p in Catalogo.todas("charla").values(): _por_clase.get_or_add(p.clase, []).append(p)
	return _por_clase.get(clase, [])

static func recuerdo(id: String) -> Dictionary:
	return memoria.call(id) if memoria.is_valid() else {}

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

static func elegir(clase: String, id: String) -> Array:
	## La mejor pieza de una clase para esta persona y este momento, como lista de frases. Vacía si no hay ninguna.
	var antes := Narrativa.otro; Narrativa.otro = id
	var dicho: Array = _libro().dicho; var nuevas := []; var viejas := []; var tope := 0
	for p in piezas(clase):
		if not Narrativa.cumple(p.get("si", [])): continue
		var peso: int = p.get("si", []).size() * 2 + int(p.get("peso", 0))
		for k in ([absi(hash([p.id, id])) % p.t.size()] if p.get("fijo", false) else range(p.t.size())):      # «fijo»: dato de su vida, siempre el mismo
			var c := hash([p.id, k]); var sitio := dicho.rfind(c)
			if sitio < 0: nuevas.append([peso, c, p.t[k]]); tope = maxi(tope, peso)
			else: viejas.append([sitio, c, p.t[k]])
	Narrativa.otro = antes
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
	return e[2] if e[2] is Array else [e[2]]

static func montar(id: String) -> Dictionary:
	var h := Hebras.toca(id)
	if h and h.paso.get("aborda", false): return Catalogo.ficha("dialogo", h.paso.dialogo)      # tiene algo que decirte y viene a decírtelo
	var per: int = Poblacion.relacion(id, Partida.personaje.id, "confianza")
	var hace := Tiempo.minuto - ultima(id)
	var nodos := {"hola": {"antes": [{"charlado": id}], "t": elegir("otra_vez" if hace < 90 else "saludo", id)},
		"corta": {"t": elegir("corta", id)}, "adios": {"t": elegir("despedida", id)}}
	var ops := []
	if h: ops.append({"t": h.paso.op, "va": h.paso.dialogo, "clave": "hebra"})
	for c in PREGUNTAS:
		var l := elegir(c, id)
		if l.is_empty(): continue
		nodos[c] = {"t": l}; ops.append({"t": _pregunta(c, id, per), "ir": c, "clave": c})
	var ve := elegir("calar", id) if int(Partida.personaje.atributos.percepcion) >= 3 else []
	if ve: nodos.calar = {"quien": "", "t": ve}; ops.append({"t": "Fijarte bien en su cara" if per < 10 else "Fijarte en cómo está", "rasgo": ["percepcion", 3], "ir": "calar", "clave": "calar"})
	ops.append({"t": "Dejarlo ahí" if per < 10 else "Hasta luego", "ir": "adios"})
	for n in ["hola", "calar"] + PREGUNTAS:
		if nodos.has(n): nodos[n].op = ops; nodos[n].ir = "corta"
	return {"id": "charla/" + id, "quien": Hebras.nombre(id), "inicio": [{"ir": "hola"}], "nodos": nodos, "paciencia": Voces.paciencia(id)}

static func _pregunta(clase: String, id: String, per: int) -> String:
	## Lo que dices tú también cambia con la confianza. A los mayores, de usted.
	var usted := Voces.tipo(id) == "mayor"
	match clase:
		"que_tal": return ("¿Cómo está usted?" if usted else "¿Qué tal?") if per < 10 else ("¿Cómo va eso, de verdad?" if not usted else "¿Cómo anda usted, de verdad?")
		"barrio": return "¿Se cuenta algo por el barrio?" if per < 10 else "Venga, ¿de qué se habla por ahí?"
	return "¿Viene mucho por aquí?" if usted else ("¿Vienes de trabajar?" if Voces.tipo(id) in ["trabajo", "noche", "camarero"] else "¿Y tú a qué te dedicas?")
