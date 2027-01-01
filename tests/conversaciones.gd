extends "res://tests/pruebas.gd"
## Pruebas de las conversaciones: piezas de calle, historias de barrio y mensajes. Solo esto: godot --headless --path . res://tests/conversaciones.tscn

func _ready() -> void:
	Guardado.carpeta = "user://pruebas_charla"
	for p in ["charlas", "rumores", "hebras", "mensajes"]:
		var t := Time.get_ticks_msec(); var antes := fallos
		call("_" + p); print("%-11s %s  (%d ms)" % [p, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	_limpia(); print("%d comprobaciones, %d fallos" % [hechas, fallos]); get_tree().quit(1 if fallos else 0)

# --- conversaciones
const OCULTO := ["vampir", "ghoul", "colmillo", "ghul", "hombre lobo", "licántrop", "mascarada", "elíseo", "cainita", "espectro", "fantasma", "demonio", "brujería"]
func _frases(d: Dictionary) -> Array:
	var r := []
	for n in d.nodos.values():
		r.append_array(n.get("t", []))
		for o in n.get("op", []): r.append(o.t)
	return r

func _charlas() -> void:
	## Cada pieza está bien escrita, encaja con alguien y no nombra lo que el personaje no sabe.
	_nueva(); var C := Narrativa.CONDICIONES; var total := 0; var haces := {}; var vistos := {}
	for p in Catalogo.todas("persona").values(): for b in p.rutina: haces[b.hace] = true
	for id in Catalogo.todas("charla"):
		var p: Dictionary = Catalogo.ficha("charla", id); _verbos(p.get("si", []), C, id)
		ok(p.clase in Charla.CLASES, id + ": clase desconocida"); ok(p.t.size() > 0, id + ": vacía")
		for c in p.get("si", []):
			if c.has("conducta"): for x in c.conducta: ok(x in Voces.CONDUCTAS, id + ": conducta " + x)
			if c.has("humor"): for x in c.humor: ok(x in Voces.HUMORES, id + ": humor " + x)
			if c.has("le_pasa"): for x in c.le_pasa: ok(x in Voces.PASA, id + ": le_pasa " + x)
			if c.has("haciendo"): for x in c.haciendo: ok(haces.has(x), id + ": nadie hace «%s»" % x)
			if c.has("barrio"): for x in c.barrio: ok(Ciudad.zonas().any(func(z: Ciudad.Zona) -> bool: return z.id == x), id + ": no existe el barrio " + x)
			if c.has("cerca"): ok(Catalogo.hay("hebra", c.cerca), id + ": no existe la historia " + c.cerca)
			if c.has("hebra"): for x in c.hebra.slice(1): ok(_estados(c.hebra[0]).has(x), id + ": punto «%s»" % x)
		for v in p.t:
			total += 1; ok(not vistos.has(str(v)), id + ": frase repetida " + str(v)); vistos[str(v)] = true
			var l: Array = v if v is Array else (v.t if v is Dictionary else [v])
			if v is Dictionary:
				ok(v.op.size() in [1, 2, 3], id + ": de una a tres réplicas")
				for r in v.op:
					l = l + r.r + [r.t]; ok(r.keys().all(func(k: String) -> bool: return k in ["t", "r", "trato", "rasgo"]) and r.r is Array and r.r.size() > 0, id + ": réplica mal hecha"); ok(Tema.ancho(Dialogo.titulo(r)) < 280, id + ": réplica larga " + r.t)
			for f: String in l:
				var con := str(p.get("si", []))      # un nombre solo se usa si la pieza exige que exista
				if "{quien}" in f or "{a}" in f: ok('"rumor"' in con, id + ": nombra a alguien sin rumor")
				if "{pareja}" in f: ok('"pareja": true' in con, id + ": nombra a la pareja sin tenerla")
				_texto(f.replace("{quien}", "").replace("{a}", "").replace("{pareja}", ""), id); _callado(f, id)
	for c in ["p_que_tal", "p_barrio", "p_calar", "p_adios", "corta"]: ok(Charla.piezas(c).any(func(p: Dictionary) -> bool: return p.get("si", []).is_empty()), c + ": falta una que valga para cualquiera")
	for id in Catalogo.todas("dialogo"): for f in _frases(Catalogo.ficha("dialogo", id)): _callado(f, id)
	print("   %d frases sueltas de calle" % total)
	# la charla montada con cada persona de la ciudad, a horas y en épocas distintas, es siempre una ficha correcta
	var ids: Array = Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return str(Poblacion.ficha(x).dialogo).begins_with("vecino/") and x != "nadie")
	var tipos := {"propio": ["insulto", "golpe", "paliza"], "vio": ["golpe", "paliza"], "oyo": ["golpe", "paliza"]}
	for z in Catalogo.gente_de:                            # y unos cuantos de cada barrio
		var l := Catalogo.gente(z); Hebras.llega(z)
		ok(Catalogo.ficha("charla", "barrio/en_" + ("poniente" if z == "manzana" else z)).t.size() >= 2, z + ": sin nada propio que contar")
		if z != "manzana": for k in 60: ids.append(l[k * 7919 % l.size()])
	for n in ids.size():
		Partida.mundo.minuto = Tiempo.de_fecha("2027-01-01") + n * 517 % (365 * 1440); var id: String = ids[n]
		if n % 7 == 0: var f: String = tipos.keys()[n % 3]; var h: String = tipos[f][n % tipos[f].size()]; Charla.memoria = func(_x: String) -> Dictionary: return {"h": h, "f": f}
		else: Charla.memoria = Callable()
		Poblacion.cambiar_relacion(id, "jugador", "confianza", n * 37 % 160 - 70)
		_ficha_montada(Charla.montar(id), id)
	Charla.memoria = Callable()
	# lo ocurrido manda sobre lo demás
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-12", "11:00"); Charla.memoria = func(_x: String) -> Dictionary: return {"h": "paliza", "f": "propio"}
	for _k in 12:                                          # ni la primera vez ni cuando ya lo ha dicho todo
		var l := Charla.elegir("saludo", ids[0])
		ok(Catalogo.ficha("charla", "saludo/paliza_propia").t.any(func(v: Variant) -> bool: return str(v if v is Array else [v]) == str(l)), "quien recibió una paliza te saluda como si nada: %s" % [l])
	Charla.memoria = Callable()
	# hablar todos los días con la misma persona: no se repite el saludo en mucho tiempo, su oficio no cambia y nada crece sin fin
	_nueva(77); var quien: String = ids[40]; var ultimo := {}; var seguidas := 0; var oficios := {}
	for d in 30:
		Partida.mundo.minuto += 1440; var f := Charla.montar(quien); var s := str(f.nodos.hola.t) if f.nodos.has("hola") else ""
		if ultimo.has(s) and d - ultimo[s] < 6: seguidas += 1
		ultimo[s] = d; Charla.anotar(quien)
		if f.nodos.has("oficio"): for v in Catalogo.ficha("charla", "oficio/" + Voces.tipo(quien)).t: if str(v.t if v is Dictionary else [v]) == str(f.nodos.oficio.t): oficios[str(v)] = true
	ok(seguidas == 0, "%s repite saludo en menos de seis días (%d veces)" % [quien, seguidas]); ok(oficios.size() <= 1, quien + " cambia de oficio: " + str(oficios.keys()))
	for id in ids: Charla.anotar(id); Charla.elegir("oida", id); Charla.elegir("saludo", id)
	var l: Dictionary = Partida.mundo.charla
	ok(l.gente.size() <= Charla.GENTE and l.dicho.size() <= Charla.RECIENTE, "la memoria de las charlas crece sin límite")
	var antes := JSON.stringify(l); var copia: Dictionary = JSON.parse_string(JSON.stringify(Partida.exportar())); Partida.importar(copia); ok(JSON.stringify(Partida.mundo.charla) == antes, "las charlas no sobreviven al guardado")

var _sire := RegEx.create_from_string("\\bsires?\\b")        # palabra entera: «sirena» sí se puede decir
func _callado(f: String, id: String) -> void:
	if _sire.search(f.to_lower()): ok(false, "%s: nombra lo que nadie sabe («sire»): %s" % [id, f])
	for x in OCULTO: if x in f.to_lower(): ok(false, "%s: nombra lo que nadie sabe («%s»): %s" % [id, x, f])

func _ficha_montada(f: Dictionary, id: String) -> void:
	ok(not f.is_empty(), id + ": no dice nada"); if f.is_empty(): return
	for n in f.nodos:
		var q: Dictionary = f.nodos[n]; ok(q.get("t", []).size() > 0 or q.has("segun") or q.has("prueba") or q.has("op"), "%s: «%s» se queda en blanco a las %s" % [id, n, Tiempo.hora_texto()])
		if f.has("paciencia"): ok(q.get("op", []).size() <= Charla.CABEN and (q.get("op", []).is_empty() or q.op[-1].ir == "adios"), id + ": opciones que no caben, o sin forma de irse")
		for o in q.get("op", []):
			ok(o.has("va") or not o.has("ir") or f.nodos.has(o.ir), id + ": opción sin destino " + o.t); ok(Tema.ancho(Dialogo.titulo(o)) < 280, id + ": opción larga " + o.t)
		if q.has("ir"): ok(f.nodos.has(q.ir), id + ": camino roto")

func _hebras() -> void:
	## Cada historia es de una sola persona, se puede recorrer entera y también acaba sola si no haces nada.
	for semilla in [1, 2, 3, 4]:
		_nueva(semilla); Hebras.estado("lazaro"); var de := {}; var peor := 0
		ok(Hebras.estado("crisanto") == "", "una historia de otro barrio empieza antes de que llegues")
		for z in Catalogo.gente_de: Catalogo.gente(z); var t := Time.get_ticks_usec(); Hebras.llega(z); peor = maxi(peor, Time.get_ticks_usec() - t)
		var antes := str(Partida.mundo.hebras); for z in Catalogo.gente_de: Hebras.llega(z)
		ok(str(Partida.mundo.hebras) == antes, "al volver a un barrio se reparten otra vez las historias"); ok(Partida.mundo.hebras.size() == Catalogo.todas("hebra").size(), "historias sin repartir")
		ok(peor < 60000, "repartir las historias de un barrio tarda %d µs" % peor)
		for h in Partida.mundo.hebras:
			var p: String = Partida.mundo.hebras[h].p; ok(p != "" and not de.has(p), "historia %s: persona repetida o vacía" % h); de[p] = h
			ok(Voces.barrio(p) in Catalogo.ficha("hebra", h).get("barrio", ["poniente"]), h + ": fuera de su barrio")
			ok(Hebras.nombre(p) == Catalogo.ficha("hebra", h).nombre and Voces.conducta(p) == Catalogo.ficha("hebra", h).conducta, h + ": nombre o conducta")
	for h in Catalogo.todas("hebra"):
		var f: Dictionary = Catalogo.ficha("hebra", h)
		for p in Catalogo.todas("persona").values(): ok(str(p.nombre) != f.nombre or str(p.get("dialogo", "")).begins_with("personas/") == false and Partida.mundo.hebras[h].p == p.id or p.nombre != f.nombre, "%s: ya hay alguien que se llama %s" % [h, f.nombre])
		for z in f.get("barrio", []): ok(Catalogo.gente_de.has(z) and not '"nombre":"%s"' % f.nombre in FileAccess.get_file_as_string("res://content/personas/zonas/%s.json" % z), "%s: en %s ya hay alguien que se llama %s" % [h, z, f.nombre])
		ok(f.has("oficio") and f.oficio.p.size() > 0 and f.oficio.t.size() > 0, h + ": sin oficio")
		for x in f.get("oficio", {"p": [], "t": []}).p + f.oficio.t: _texto(x, h); _callado(x, h)
		for e in f.pasos:
			var q: Dictionary = f.pasos[e]; _verbos(q.get("si", []), Narrativa.CONDICIONES, h)
			ok(not q.has("dialogo") or (Catalogo.hay("dialogo", q.dialogo) and (q.has("op") != q.has("aborda"))), "%s/%s: paso mal hecho" % [h, e])
			if q.has("op"): ok(Tema.ancho(q.op) < 280, h + ": opción larga")
		var sale := {"0": true}; var cola := ["0"]                       # todo punto se alcanza desde el principio
		while cola:
			var e: String = cola.pop_back(); var q: Dictionary = f.pasos.get(e, {}); var va := [q.caduca[1]] if q.has("caduca") else []
			if q.has("dialogo"):
				for n in Catalogo.ficha("dialogo", q.dialogo).nodos.values(): for x in n.get("antes", []) + n.get("hacer", []): if x.has("hebra"): va.append(x.hebra[1])
			for x in va: if not sale.has(x): sale[x] = true; cola.append(x)
		for e in _estados(h): ok(sale.has(e), "%s: nunca se llega a «%s»" % [h, e])
	_nueva(5); Hebras.poner("lazaro", "negado"); Partida.mundo.minuto += 11 * 1440; ok(Hebras.estado("lazaro") == "negado", "Lázaro aguanta once días")
	Partida.mundo.minuto += 400 * 1440; ok(Hebras.estado("lazaro") == "perdido", "y al año ya se ha perdido: " + Hebras.estado("lazaro"))
	var laz: String = Partida.mundo.hebras.lazaro.p; Partida.mundo.hebras.lazaro = {"p": "no_existe", "e": "raro", "m": 0}; Partida.mundo.hebras["fantasía"] = {"p": "x", "e": "0", "m": 0}; Hebras.revisar()
	ok(not Partida.mundo.hebras.has("fantasía") and Hebras.estado("lazaro") == "0" and Partida.mundo.hebras.lazaro.p != "", "una historia rota se repara al cargar")
	# otros barrios: una partida de antes de escribirse, una rota, y lo que se comenta, solo entre vecinos
	_nueva(6); Hebras.estado("lazaro"); Partida.mundo.hebras.erase("fina"); Hebras.revisar(); ok(Hebras.persona("fina") != "", "una historia nueva no entra en una partida ya empezada")
	var z := Hebras.barrio("crisanto"); Hebras.llega(z); var cri := Hebras.persona("crisanto"); ok(Voces.barrio(cri) == z, "Crisanto vive en su barrio"); Hebras.poner("crisanto", "libre"); Hebras.revisar(); ok(Hebras.estado("crisanto") == "libre", "al cargar se olvida por dónde iba la historia de otro barrio")
	var de_alli: String = Catalogo.gente(z)[5]; Narrativa.otro = de_alli; ok(Narrativa.cumple([{"cerca": "crisanto"}, {"barrio": [z]}, {"forastero": true}]) and not Narrativa.cumple([{"cerca": "fina"}]), "de quién habla la gente de " + z)
	Narrativa.otro = laz; ok(Narrativa.cumple([{"cerca": "fina"}, {"barrio": ["poniente"]}, {"forastero": false}]) and not Narrativa.cumple([{"cerca": "crisanto"}]), "de quién habla la gente de casa"); Narrativa.otro = ""
	Partida.mundo.hebras.crisanto.p = z + "_9999"; Hebras.revisar(); Hebras.llega(z); ok(Catalogo.hay("persona", Hebras.persona("crisanto")), "quien ya no existe se cambia por otro al llegar")
	Partida.mundo.hebras.crisanto.p = laz; Hebras.revisar(); ok(not Partida.mundo.hebras.has("crisanto"), "una historia en el barrio que no es se retira"); Hebras.llega("no_existe"); Hebras.llega("manzana")
	_nueva(5); Hebras.estado("lazaro"); laz = Partida.mundo.hebras.lazaro.p; ok(Charla.montar(laz).id == "hebra/lazaro/veinte", "Lázaro te aborda"); Hebras.poner("lazaro", "acompanado"); ok(Charla.montar(laz).id.begins_with("charla/"), "y luego te deja en paz unos días")

func _mensajes() -> void:
	for id in Catalogo.todas("mensaje"):
		var m: Dictionary = Catalogo.ficha("mensaje", id); _verbos(m.si, Narrativa.CONDICIONES, id); ok(Catalogo.hay("dialogo", m.dialogo), id + ": diálogo"); ok(Tema.ancho("Mensaje de " + m.de) < 300, id + ": remitente largo")
	_nueva(9); var n := 0
	for h in 24 * 60: Partida.mundo.minuto += 60; if Mensajes.mirar(): n += 1
	ok(n >= 3, "en dos meses llegan mensajes sueltos (%d)" % n); var leidos := 0
	while Mensajes.siguiente(): leidos += 1
	ok(leidos == n, "se leen todos y una sola vez (%d de %d)" % [leidos, n]); ok(Partida.mundo.mensajes.ya.size() <= Catalogo.todas("mensaje").size(), "los mensajes no crecen sin fin")

func _rumores() -> void:
	## Lo que se cuenta ha pasado de verdad: cada cotilleo sale de un recuerdo de quien lo cuenta.
	_nueva(3); var ids: Array = Catalogo.todas("persona").keys(); var h: Dictionary = Vida.c.t._hecho
	for x in ["insulto", "empujon", "golpe", "paliza"]: ok(h.has(x), "ya no existe el hecho " + x)
	Vida.sucede("jugador", "golpe", ids[10], [ids[11]])
	ok(Charla.recuerdo(ids[10]) == {"h": "golpe", "f": "propio"}, "a quien pegas lo sabe: %s" % Charla.recuerdo(ids[10])); ok(Charla.recuerdo(ids[11]) == {"h": "golpe", "f": "vio"}, "quien lo vio, también: %s" % Charla.recuerdo(ids[11])); ok(Charla.recuerdo(ids[12]).is_empty(), "y quien no estaba, no")
	ok(str(Charla.elegir("saludo", ids[10])) in str(Catalogo.ficha("charla", "saludo/golpe_propio").t), "te lo echa en cara")
	Vida.sucede(ids[20], "paliza", ids[21], [ids[22]]); var r := Charla.rumor(ids[22]); ok(r.get("h", "") == "paliza" and r.quien == ids[20] and r.a == ids[21], "el testigo lo cuenta: %s" % r)
	var hay := 0; var n := 0; var ejemplos := []
	for d in 10: Partida.mundo.minuto += 1440; Vida.ponerse_al_dia()
	Partida.mundo.minuto = Partida.mundo.minuto / 1440 * 1440 + 720
	for id in ids:
		if not str(Poblacion.ficha(id).dialogo).begins_with("vecino/") or id == "nadie": continue
		n += 1; var c := Charla.rumor(id)
		if c: hay += 1
		var s := " ".join(Charla.elegir("barrio", id)); ok(not ("{" in s), id + ": hueco sin rellenar: " + s)
		if c and c.f == "propio": ok(s.find("a " + Hebras.nombre(id) + " ") < 0, id + " habla de sí en tercera persona: " + s)
		if c and ejemplos.size() < 6 and (Hebras.nombre(c.a) in s or Hebras.nombre(c.quien) in s): ejemplos.append("      %s (%s): %s" % [Hebras.nombre(id), Voces.conducta(id), s])
	print("   a los diez días, %d de %d tienen algo que contar de otro. Por ejemplo:\n%s" % [hay, n, "\n".join(ejemplos)]); ok(ejemplos.size() > 3, "los cotilleos de verdad no salen")
