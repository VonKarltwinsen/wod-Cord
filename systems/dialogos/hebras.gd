class_name Hebras
## Pequeñas historias de barrio (content/hebras). Cada una es de UNA persona de la ciudad y de nadie más. Al empezar la partida
## se reparten entre la gente que encaja, prefiriendo a los de tu manzana. Siguen su curso aunque no hagas nada.
##   hebra: {id, nombre, sexo, tipo: [..], conducta, oficio: {p: [preguntas], t: [respuestas]}, barrio?: [zonas], pasos: {estado: {dialogo?, op? | aborda?, dias?, si?, caduca: [días, estado]}}}
## mundo.hebras[id] = {p: persona, e: estado, m: minuto en que entró en él}

static func _todas() -> Dictionary:
	var m: Dictionary = Partida.mundo.get_or_add("hebras", {})
	if not m.has(_primera()): _repartir(m)
	return m

static func _primera() -> String:
	for id in Catalogo.todas("hebra"): if not Catalogo.ficha("hebra", id).has("barrio"): return id
	return ""

static func _nota(id: String, p: String) -> int: return absi(hash([Partida.mundo.get("semilla", 0), id, p])) % 1000

static func _repartir(m: Dictionary) -> void:
	## Las del barrio de casa, al empezar. Las de otros barrios, cuando te acercas a ellos (`llega`).
	var cogidas := {}
	for h in m.values(): cogidas[h.p] = true
	for id in Catalogo.todas("hebra"):
		var h: Dictionary = Catalogo.ficha("hebra", id)
		if m.has(id) or h.has("barrio"): continue
		var mejor := ""; var nota := -1
		for p in Catalogo.todas("persona"):
			if cogidas.has(p) or not Poblacion.cambio(p, "vivo", true) or not (Voces.tipo(p) in h.tipo) or Voces.sexo(p) != h.sexo: continue
			var n := _nota(id, p) + (1000 if Poblacion.ficha(p).has("puerta") else 0)
			if n > nota: nota = n; mejor = p
		if mejor == "": push_error("Nadie encaja en la hebra «%s»" % id)
		else: cogidas[mejor] = true
		m[id] = {"p": mejor, "e": "0", "m": Tiempo.minuto}

static func barrio(id: String) -> String:
	## En qué barrio pasa en esta partida: uno de los que dice su ficha, siempre el mismo para la misma semilla.
	var l: Array = Catalogo.ficha("hebra", id).get("barrio", ["poniente"]); return l[_nota(id, "barrio") % l.size()]

static func llega(mapa: String) -> void:
	## Su gente ya está leída: las historias de ese barrio encuentran a su persona. Se empieza a mirar por un sitio cualquiera y vale la primera que encaje.
	if mapa == "manzana" or not Catalogo.gente_de.has(mapa): return
	var l := Catalogo.gente(mapa); var m := _todas()
	for id in Catalogo.todas("hebra"):
		if not Catalogo.ficha("hebra", id).has("barrio") or barrio(id) != mapa or m.has(id) and Catalogo.hay("persona", m[id].p): continue
		var h: Dictionary = Catalogo.ficha("hebra", id); m.erase(id)
		for k in l.size():
			var p := l[(_nota(id, mapa) + k) % l.size()]
			if Voces.tipo(p) in h.tipo and Voces.sexo(p) == h.sexo and de(p).is_empty() and Poblacion.cambio(p, "vivo", true): m[id] = {"p": p, "e": "0", "m": Tiempo.minuto}; break
		if not m.has(id): push_error("Nadie encaja en la hebra «%s» en %s" % [id, mapa])

static func persona(id: String) -> String: return _todas().get(id, {}).get("p", "")

static func revisar() -> void:
	## Al cargar: fuera las que ya no existen; las de alguien que ya no está se reparten de nuevo. La gente de otros barrios se mira al llegar allí.
	var m: Dictionary = Partida.mundo.get("hebras", {})
	for id in m.keys():
		if not Catalogo.hay("hebra", id): m.erase(id); continue
		var p := str(m[id].get("p", "")); var suyo: bool = Catalogo.ficha("hebra", id).has("barrio")
		if (Voces.barrio(p) != barrio(id)) if suyo else not Catalogo.todas("persona").has(p): m.erase(id)
	if not m.is_empty(): _repartir(m)                        # y las escritas después de empezar esta partida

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
