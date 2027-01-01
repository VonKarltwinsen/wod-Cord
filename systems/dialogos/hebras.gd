class_name Hebras
## Pequeñas historias de barrio (content/hebras). Cada una es de UNA persona de la ciudad y de nadie más. Al empezar la partida
## se reparten entre la gente que encaja, prefiriendo a los de tu manzana. Siguen su curso aunque no hagas nada.
##   hebra: {id, nombre, sexo, tipo: [..], conducta, oficio: {p: [preguntas], t: [respuestas]}, pasos: {estado: {dialogo?, op? | aborda?, dias?, si?, caduca: [días, estado]}}}
## mundo.hebras[id] = {p: persona, e: estado, m: minuto en que entró en él}

static func _todas() -> Dictionary:
	var m: Dictionary = Partida.mundo.get_or_add("hebras", {})
	if m.size() < Catalogo.todas("hebra").size(): _repartir(m)
	return m

static func _repartir(m: Dictionary) -> void:
	var cogidas := {}
	for h in m.values(): cogidas[h.p] = true
	for id in Catalogo.todas("hebra"):
		if m.has(id): continue
		var h: Dictionary = Catalogo.ficha("hebra", id); var mejor := ""; var nota := -1
		for p in Catalogo.todas("persona"):
			if cogidas.has(p) or not (Voces.tipo(p) in h.tipo) or Voces.sexo(p) != h.sexo: continue
			var n := absi(hash([Partida.mundo.get("semilla", 0), id, p])) % 1000 + (1000 if Poblacion.ficha(p).has("puerta") else 0)
			if n > nota: nota = n; mejor = p
		if mejor == "": push_error("Nadie encaja en la hebra «%s»" % id); m[id] = {"p": "", "e": "0", "m": Tiempo.minuto}; continue
		cogidas[mejor] = true; m[id] = {"p": mejor, "e": "0", "m": Tiempo.minuto}

static func revisar() -> void:
	## Al cargar: fuera las que ya no existen; las de alguien que ya no está se reparten de nuevo.
	var m: Dictionary = Partida.mundo.get("hebras", {})
	for id in m.keys():
		if not Catalogo.hay("hebra", id) or not Catalogo.hay("persona", str(m[id].get("p", ""))): m.erase(id)

static func de(persona: String) -> Dictionary:
	if not Partida.mundo.has("hebras") or persona == "": return {}
	for id in Partida.mundo.hebras: if Partida.mundo.hebras[id].p == persona: return Catalogo.ficha("hebra", id)
	return {}

static func nombre(persona: String) -> String:
	return de(persona).get("nombre", Poblacion.ficha(persona).nombre)

static func estado(id: String) -> String:
	## En qué punto está. Lo que tenía que pasar solo mientras no mirabas, ya ha pasado.
	var h: Dictionary = _todas().get(id, {})
	if h.is_empty(): return ""
	if not Poblacion.cambio(h.p, "vivo", true): return "muerte"                 # se acabó con él
	var pasos: Dictionary = Catalogo.ficha("hebra", id).pasos
	for _n in pasos.size():
		var c: Array = pasos.get(h.e, {}).get("caduca", [])
		if c.is_empty() or Tiempo.minuto - int(h.m) < int(c[0]) * 1440: break
		h.m = int(h.m) + int(c[0]) * 1440; h.e = c[1]
	return h.e

static func poner(id: String, e: String) -> void:
	_todas()[id].e = e; _todas()[id].m = Tiempo.minuto

static func toca(persona: String) -> Dictionary:
	## El paso que esta persona tiene pendiente contigo ahora, o vacío.
	_todas(); var h := de(persona)
	if h.is_empty(): return {}
	var e := estado(h.id); var p: Dictionary = h.pasos.get(e, {})
	if not p.has("dialogo") or Tiempo.minuto - int(Partida.mundo.hebras[h.id].m) < int(p.get("dias", 0)) * 1440: return {}
	var antes := Narrativa.otro; Narrativa.otro = persona; var si := Narrativa.cumple(p.get("si", [])); Narrativa.otro = antes
	return {"hebra": h.id, "paso": p} if si else {}
