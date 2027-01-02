extends "res://tests/pruebas.gd"
## Pruebas de las conversaciones: piezas de calle, historias de barrio y mensajes. Solo esto: godot --headless --path . res://tests/conversaciones.tscn

func _ready() -> void:
	Guardado.carpeta = "user://pruebas_charla"
	for p in ["charlas", "rumores", "hebras", "mensajes", "webs", "tele", "chats", "tono"]:
		if OS.get_cmdline_user_args() and not p in OS.get_cmdline_user_args(): continue      # godot ... conversaciones.tscn -- webs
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
	haces["ingresado"] = true                              # Cuerpos.recogen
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
		var todas: Array = p.t.duplicate()
		for v in p.t: if v is Dictionary and v.has("de_noche"): todas.append(v.de_noche); ok(not p.clase.begins_with("p_") and str(v.t) + str(v.op) != str(v.de_noche.t if v.de_noche is Dictionary else v.de_noche) + str(v.de_noche.get("op", []) if v.de_noche is Dictionary else []), id + ": de noche cuenta lo mismo")
		for v in todas:
			total += 1; ok(not vistos.has(str(v)), id + ": frase repetida " + str(v)); vistos[str(v)] = true
			var l: Array = v if v is Array else (v.t if v is Dictionary else [v])
			if v is Dictionary:
				ok(v.op.size() in [1, 2, 3], id + ": de una a tres réplicas")
				l = l + _replicas(v.op, id, 1)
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
	# a la gente mayor se la trata de usted, y no sobra ninguna frase en la lista
	var tuteo := RegEx.create_from_string("(?<![a-záéíóúñ])(tú|ti|te|contigo|tus?|tuy[oa]s?|has|estás|eres|tienes|(?!triste|chiste)[a-z]+(aste|iste))(?![a-záéíóúñ])"); var usted: Dictionary = Catalogo.ficha("reglas", "usted").frases; var mias := {}
	for p: Dictionary in Catalogo.todas("charla").values():
		var t: Variant = p.get("si", []).filter(func(c: Dictionary) -> bool: return c.has("tipo")).map(func(c: Dictionary) -> Array: return c.tipo); var con_mayor: bool = t.is_empty() or "mayor" in t[0]
		var l: Array = p.get("p", []) + (p.t if p.clase.begins_with("p_") and not p.clase.begins_with("p_g_") else [])
		for v in p.t: for w: Variant in [v, v.get("de_noche") if v is Dictionary else null]: if w is Dictionary: l = l + _mias(w.get("op", []))
		for f: Variant in l: if f is String: mias[f] = true; ok(not con_mayor or usted.has(f) or p.clase.begins_with("g_") or f.begins_with("Hacer como") or f.begins_with("Decirle") or tuteo.search(f.to_lower()) == null, "%s: a la gente mayor se le habla de usted: %s" % [p.id, f])
	for f in usted: ok(mias.has(f), "usted: nadie dice «%s»" % f); ok(Tema.ancho(usted[f]) < 280 and tuteo.search(usted[f].to_lower()) == null, "usted: «%s»" % usted[f])
	# lo que se le dice a la cara: a un tira y afloja se contesta o se deja, y de una amenaza se acuerda
	for p: Dictionary in Charla.piezas("pulso"): ok(p.has("p") and p.t.all(func(v: Variant) -> bool: return v is Dictionary and v.op.size() > 1 and v.op.any(func(r: Dictionary) -> bool: return not r.has("rasgo"))), p.id + ": sin pregunta, o sin nada que contestar")
	for c in Voces.CONDUCTAS: for n in ["pulso/%s", "pulso/%s_noche", "saludo/pique_%s"]: ok(Catalogo.hay("charla", n % c), c + ": le falta " + n % c)
	var picados := 0; var amenazas := 0
	for k in 400:
		if k % 40 == 0: _nueva(500 + k)
		Partida.mundo.minuto = Tiempo.de_fecha("2027-01-10") + k * 397; var id: String = ids[k * 31 % ids.size()]; var f := Charla.montar(id)
		if f.nodos.has("pulso"):
			picados += 1; ok(f.nodos.pulso.op.size() <= 4 and f.nodos.pulso.op[-1].ir == "adios" and f.nodos.pulso.op[0].has("replica"), id + ": te buscan las cosquillas y puedes cambiar de tema")
		for n in f.nodos:
			var q: Dictionary = f.nodos[n]
			if not q.get("antes", []).any(func(e: Dictionary) -> bool: return e.get("hace", "") == "amenaza"): continue
			amenazas += 1; ok(not q.has("op") and not q.has("ir"), id + ": le amenazas y sigue la charla"); Narrativa.otro = id; Narrativa.aplicar(q.antes); ok(Charla.recuerdo(id).get("h", "") == "amenaza", id + ": le amenazas y se le olvida"); break
	Narrativa.otro = ""; ok(picados > 250 and amenazas > 3, "pocas cosquillas (%d) o ninguna amenaza (%d)" % [picados, amenazas]); _nueva()
	for c in ["grito_huye", "grito_socorro", "grito_sangra", "grito_no_habla", "grito_acorralado", "grito_suelo", "grito_ve_sangre", "grito_oye"]:
		for k in 30: var l := Charla.elegir(c, ids[k * 13 % ids.size()]); ok(l.size() == 1 and Tema.ancho(l[0]) < 420, "%s: %s" % [c, l])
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
func _replicas(op: Array, id: String, hondo: int) -> Array:
	## Todo lo que se dice en unas réplicas y en las que cuelgan de ellas. Que siempre se pueda contestar sin tener nada especial en la ficha, y que no se hagan eternas.
	var l := []; ok(hondo <= 3, id + ": una charla demasiado larga"); ok(op.size() in [1, 2, 3], id + ": de una a tres réplicas"); ok(op.map(func(r: Dictionary) -> String: return r.t).all(func(t: String) -> bool: return op.filter(func(r: Dictionary) -> bool: return r.t == t).size() == 1), id + ": dos réplicas iguales")
	for r: Dictionary in op:
		ok(r.keys().all(func(k: String) -> bool: return k in ["t", "r", "trato", "rasgo", "hace", "op"]) and r.r is Array and r.r.size() > 0, id + ": réplica mal hecha"); ok(Tema.ancho(Dialogo.titulo(r)) < 280, id + ": réplica larga " + r.t)
		if r.has("hace"): ok(r.hace in Charla.HACE and Catalogo.ficha("reglas", "trato").hechos.has(r.hace) and int(r.get("trato", 0)) < 0 and not r.has("op"), "%s: «%s» no se le puede hacer a nadie" % [id, r.hace])
		l += r.r + [r.t]
		if r.has("op"): l += _replicas(r.op, id, hondo + 1)
	return l

func _mias(op: Array) -> Array:
	var l := []; for r: Dictionary in op: l.append(r.t); l += _mias(r.get("op", []))
	return l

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

func _bloques(l: Array, de: String, s: String) -> void:
	for b: Dictionary in l:
		var k: Array = b.keys().filter(func(x: String) -> bool: return x in Webs.BLOQUES + Webs.PROPIOS)
		ok(k.size() == 1 and b.keys().all(func(x: String) -> bool: return x in k + ["si", "va", "op", "n", "cada", "salta", "enlace"]), "%s: bloque mal hecho %s" % [de, b])
		_verbos(b.get("si", []), Narrativa.CONDICIONES, de); _verbos(b.get("op", []), ["hecho", "borra", "diario", "nota"], de)
		for c in b.get("si", []): if c.has("hebra"): for x in c.hebra.slice(1): ok(_estados(c.hebra[0]).has(x), de + ": punto «%s»" % x)
		for x in ["t", "p", "a", "foto"]: if b.has(x): _frase_web(b[x], de, {"t": 70, "a": 60}.get(x, 220))
		for x in b.get("lista", []): _frase_web(x, de, 220)
		if b.has("a"):
			var v: String = b.va; ok(Catalogo.hay("web", v.get_slice("/", 0)) and Catalogo.ficha("web", v.get_slice("/", 0)).paginas.has(v.get_slice("/", 1)), "%s: el enlace «%s» no lleva a ninguna parte" % [de, v])
		if b.has("saca"): ok(Webs.piezas(b.saca).filter(func(p: Dictionary) -> bool: return not p.has("suceso") and p.get("si", []).all(func(c: Dictionary) -> bool: return c.has("tipo"))).size() >= int(b.n), "%s: pocas piezas de «%s» para cualquier día" % [de, b.saca])

func _frase_web(f: String, de: String, cabe: int) -> void:
	var x := RegEx.create_from_string("\\{(barrio(:[a-zé]+)?|quien|a|dia|hoy)\\}").sub(f, "", true); _texto(x, de); _callado(f, de); ok(f.length() <= cabe and not "{" in x.replace("{luna}", ""), "%s: no cabe o tiene un hueco raro (%d): %s" % [de, f.length(), f])
	if "{barrio:" in f: ok(Catalogo.hay("hebra", f.get_slice("{barrio:", 1).get_slice("}", 0)), de + ": barrio de nadie: " + f)

func _vista(va: String) -> Dictionary:
	## Lo que recibe el navegador: solo bloques de los cinco, sin huecos ni condiciones.
	var r := Webs.ver(va); ok(r.titulo != "" and r.cuerpo.size() > 0, va + ": página vacía")
	for b: Dictionary in r.cuerpo:
		ok(b.keys().filter(func(x: String) -> bool: return x in Webs.BLOQUES).size() == 1 and not (b.has("si") or b.has("saca")), "%s: bloque sin resolver %s" % [va, b]); ok(not "{" in str(b.get("t", "")) + str(b.get("p", "")) + str(b.get("a", "")) + str(b.get("lista", "")) + str(b.get("foto", "")), "%s: hueco sin rellenar %s" % [va, b])
	return r

func _webs() -> void:
	_nueva(21); var nombres := {}
	for id in Catalogo.todas("web"):
		var w: Dictionary = Catalogo.ficha("web", id); ok(w.paginas.has("inicio") and w.busca.size() > 2 and w.color.is_valid_html_color() and w.direccion.ends_with(".cdb"), id + ": web mal hecha"); ok(not nombres.has(w.direccion), id + ": dirección repetida"); nombres[w.direccion] = true
		for q in w.paginas: _frase_web(w.paginas[q].titulo, id, 60); _verbos(w.paginas[q].get("si", []), Narrativa.CONDICIONES, id); _bloques(w.paginas[q].cuerpo, "%s/%s" % [id, q], id)
		ok(Webs.buscar(w.nombre).any(func(r: Dictionary) -> bool: return r.va.begins_with(id + "/")), id + ": el buscador no la encuentra")
	for id in Catalogo.todas("noticia"):
		var p: Dictionary = Catalogo.ficha("noticia", id); _bloques(p.cuerpo, id, ""); _verbos(p.get("si", []), Narrativa.CONDICIONES, id); if p.has("t"): _frase_web(p.t, id, 75)
		for h in p.get("suceso", []): ok(h in Webs.SALEN and Vida.c.t.n_hecho(h) >= 0, id + ": suceso " + h)
		var d: String = str(p.cuerpo) + str(p.get("t", "")); ok(p.has("suceso") or not ("{quien}" in d or "{a}" in d or "{dia}" in d), id + ": nombra a alguien sin que haya pasado nada"); ok(p.has("suceso") or p.get("firma", false) or not "{barrio}" in d, id + ": barrio de nadie")
		if p.clase == "noticia" and p.get("tuyo", false): ok(not "{quien}" in d, id + ": el periódico no puede saber que fuiste tú")
	# todo el año, a horas distintas: cada página que se puede abrir se abre bien y nada se queda guardado
	var antes := JSON.stringify(Partida.mundo.get("charla", {})); var portadas := {}; var peor := 0
	for f in ["2027-01-01", "2027-01-05", "2027-02-10", "2027-03-28", "2027-05-10", "2027-05-25", "2027-08-02", "2027-11-02", "2027-12-24"]:
		Partida.mundo.minuto = Tiempo.de_fecha(f, "%02d:10" % (f.hash() % 24)); var ya := {}; var cola: Array = Catalogo.todas("web").keys().map(func(x: String) -> String: return x + "/inicio")
		while cola and ya.size() < 260:
			var va: String = cola.pop_back()
			if ya.has(va): continue
			var t := Time.get_ticks_usec(); var r := _vista(va); ya[va] = true; peor = maxi(peor, Time.get_ticks_usec() - t)
			ok(va.begins_with("que/") or r.sitio != "que", "%s: enlace a una página que ya no está (%s)" % [va, f])
			for b in r.cuerpo: if b.has("va"): cola.append(b.va)
		portadas[str(Webs.ver("persiana").cuerpo)] = true; ok(str(Webs.ver("persiana")) == str(Webs.ver("persiana")), "la portada cambia sola"); ok(str(Webs.ver("corrala")) == str(Webs.ver("corrala")), "Corrala cambia sola")
	ok(portadas.size() == 9, "el periódico dice lo mismo todo el año (%d)" % portadas.size()); ok(JSON.stringify(Partida.mundo.get("charla", {})) == antes and not Partida.mundo.has("webs"), "leer webs deja rastro en la partida"); print("    la página más lenta: %.1f ms" % (peor / 1000.0))
	# lo que pasa sale; lo que hiciste tú, sin tu nombre
	_nueva(22); var ids: Array = Catalogo.todas("persona").keys().filter(Webs._publico); Partida.mundo.minuto += 600
	Vida.sucede("jugador", "paliza", ids[30], [ids[31], ids[32]]); var s := Webs.sucesos(); ok(s.any(func(x: Dictionary) -> bool: return x.quien == "jugador" and x.a == ids[30] and x.h == "paliza"), "lo que haces no se sabe")
	var titular: Array = Webs.ver("persiana").cuerpo.filter(func(b: Dictionary) -> bool: return "t_paliza" in b.get("va", "")); ok(titular.size() == 1, "una paliza tuya no sale en el periódico"); if titular: ok(_vista(titular[0].va).sitio == "persiana", "y se puede leer")
	ok("Yo vi" in str(Webs.ver("corrala").cuerpo) or "pega" in str(Webs.ver("corrala").cuerpo), "ni en Corrala")
	Partida.mundo.minuto += 20 * 1440; if titular: ok(Webs.ver(titular[0].va).sitio == "que", "a los veinte días ya no es noticia")
	_nueva(23); Partida.mundo.minuto += 600; for k in 12: Vida.sucede(ids[40 + k], ["golpe", "robo", "insulto"][k % 3], ids[60 + k], [ids[80 + k]])
	var n := 0; for b in _vista("persiana").cuerpo: if ":" in b.get("va", "") and b.va.get_slice_count(":") == 3: n += 1; _vista(b.va)
	ok(n >= 1 and n <= 3, "noticias de sucesos en portada: %d" % n); _vista("corrala"); _vista("corrala/mas")
	Poblacion.cambiar(ids[5], "vivo", false); Poblacion.cambiar(ids[5], "murio", Tiempo.minuto - 1440); ok(Hebras.nombre(ids[5]) in str(Webs.ver("persiana/esquelas").cuerpo), "los muertos tienen esquela"); ok(Webs.ver("corrala/u:" + ids[5]).sitio == "que", "los muertos ya no tienen perfil")
	# estados imposibles
	for va in ["", "/", "nada", "persiana/no", "persiana/n:", "persiana/n:no:1", "persiana/n:s_golpe", "persiana/n:s_golpe:999", "corrala/u:", "corrala/u:nadie", "corrala/u:jugador", "minuto/fin:x"]: ok(Webs.ver(va).sitio == "que", "«%s» no debería existir" % va)
	for q in ["", "  ", "¿?", "aa", "zzzzzz"]: ok(Webs.buscar(q).is_empty(), "buscar «%s»" % q)
	var v := Webs.buscar(Hebras.nombre(ids[9])); ok(v.any(func(x: Dictionary) -> bool: return "corrala/u:" in x.va), "a un vecino se le encuentra por su nombre"); for x in v: if "u:" in x.va: ok(_vista(x.va).sitio == "corrala", "y tiene perfil")
	var b: Dictionary = Webs.ver("loviyo/laberinto").cuerpo.filter(func(x: Dictionary) -> bool: return x.has("op"))[0]; ok(Webs.pulsa(b) == "loviyo/laberinto_si" and Partida.hecho("web_laberinto") and Partida.personaje.diario.any(func(x: String) -> bool: return Webs._zona(Hebras.barrio("silverio")) in x), "apuntar una pista"); ok(not Webs.ver("loviyo/laberinto").cuerpo.any(func(x: Dictionary) -> bool: return x.has("op")), "y no se apunta dos veces")

func _frase_tele(f: String, de: String) -> void:
	var x := RegEx.create_from_string("\\{(barrio(:[a-zé]+)?|quien|a|dia|vecino|Vecino|o|senas|capitulo)\\}").sub(f, "", true); _texto(x, de); _callado(f, de)
	ok(Tema.lineas(f.replace("{senas}", "ni alta ni baja, con una cresta de color castaño").replace("{vecino}", "una vecina").replace("{barrio}", "Ciudad Jardín Norte"), 284).size() <= 4 and not "{" in x.replace("{luna}", ""), "%s: no cabe de una vez o tiene un hueco raro: %s" % [de, f])
	if "{barrio:" in f: ok(Catalogo.hay("hebra", f.get_slice("{barrio:", 1).get_slice("}", 0)), de + ": barrio de nadie: " + f)

func _tele() -> void:
	## Lo que echan: a cualquier hora del año hay algo en todos los canales, sin huecos, y los sucesos salen como en el periódico pero sin tu nombre.
	_nueva(41); var C := Narrativa.CONDICIONES; var ficha: Dictionary = Catalogo.ficha("dialogo", "piso/tele"); var frases := {}; var hay := {}
	for p in Catalogo.todas("tele").values(): hay[p.clase] = true
	for id in Catalogo.todas("tele"):
		var p: Dictionary = Catalogo.ficha("tele", id); _verbos(p.get("si", []), C, id); ok(id.begins_with(p.clase + "/"), id + ": clase")
		for c in p.get("si", []): if c.has("hebra"): for x in c.hebra.slice(1): ok(_estados(c.hebra[0]).has(x), id + ": punto «%s»" % x)
		if p.clase == "canal": continue
		if p.clase == "programa":
			ok(Catalogo.hay("tele", "canal/" + p.canal), id + ": canal que no existe"); _frase_tele(p.n, id)
			for x in p.pasos:
				ok(x.keys().all(func(k: String) -> bool: return k in ["t", "quien", "si", "saca", "n", "orden", "tiempo", "sigue"]) and (x.has("t") or x.has("saca") or x.has("tiempo")), "%s: paso mal hecho %s" % [id, x])
				for f in x.get("t", []): _frase_tele(f, id)
				if x.has("saca") and x.saca != "avance": ok(Tele.piezas(x.saca).filter(func(q: Dictionary) -> bool: return not (q.has("si") or q.has("suceso") or q.has("racha") or q.has("calma"))).size() >= int(x.get("n", 1)), "%s: pocas piezas de «%s» para cualquier día" % [id, x.saca])
			continue
		ok(p.keys().all(func(k: String) -> bool: return k in ["id", "clase", "t", "quien", "si", "peso", "abre", "diario", "racha", "calma", "suceso", "tuyo", "dias", "testigos"]) and p.t.size() in [1, 2, 3], id + ": pieza mal hecha")
		var d := str(p.t); for f: String in p.t: _frase_tele(f, id); ok(not frases.has(f), id + ": frase repetida " + f); frases[f] = true
		for h in p.get("suceso", []): ok(h in Webs.SALEN and Tele.PESA.has(h), id + ": suceso " + h)
		for x in ["{quien}", "{a}", "{dia}", "{barrio}", "{vecino}", "{Vecino}", "{o}"]: ok(p.has("suceso") or not x in d, id + ": habla de alguien sin que haya pasado nada")
		ok(not "{quien}" in d, id + ": la tele no sabe quién fue"); ok(not "{senas}" in d or (p.get("tuyo", false) and p.get("testigos", false)), id + ": te describe sin que nadie te viera")
	# todo el año y a todas horas
	var ids: Array = Catalogo.todas("persona").keys().filter(Webs._publico); var antes := JSON.stringify(Partida.mundo); var vistas := {}; var peor := 0; var base := Tiempo.de_fecha("2027-01-01"); var salen := {}; var suma := 0
	for k in 260:
		Partida.mundo.minuto = base + k * 2039; var t := Time.get_ticks_usec(); var f := Tele.montar(ficha); t = Time.get_ticks_usec() - t; suma += t; peor = maxi(peor, t); _echan(f, Tiempo.fecha_larga() + " " + Tiempo.hora_texto()); vistas[str(f.nodos.alcotan_0)] = true
		if k % 50 == 0: ok(str(f) == str(Tele.montar(ficha)), "la tele cambia sola")
		for c in Tele.canales(): salen[Tele.programa(c.id.get_slice("/", 1)).id] = true
		ok(f.nodos.has("nadie_0") == Tiempo.entre(2, 5), "el canal de más, solo de madrugada")
	for p in Tele.piezas("programa"): ok(salen.has(p.id), p.id + ": no se emite nunca")
	Partida.mundo.minuto = int(JSON.parse_string(antes).minuto); var toca := _cambia(JSON.parse_string(antes), JSON.parse_string(JSON.stringify(Partida.mundo))); ok(toca in ["[]", "[\"hebras\"]"], "ver la tele deja rastro en la partida: " + toca)      # las historias avanzan solas al mirarlas; ok(vistas.size() > 90, "el noticiario abre casi siempre igual: %d" % vistas.size()); print("    montar la tele, lo más lento: %.1f ms; de media, %.1f" % [peor / 1000.0, suma / 260000.0])
	var ayer := {}; var otra := 0
	for d in 40:                                           # a la misma hora, día tras día
		Partida.mundo.minuto = Tiempo.de_fecha("2027-09-10", "14:30") + d * 1440; var hoy := {}; var f := Tele.montar(ficha); for n in 3: for x in f.nodos["alcotan_%d" % n].t.slice(2 if n == 0 else 0): hoy[x] = true
		for x in hoy: otra += int(ayer.has(x))
		ayer = hoy
	ok(otra < 11, "las noticias de hoy son las de ayer (%d veces)" % otra)
	# el apagón de Nochevieja, y apuntarlo
	_nueva(42); var f := Tele.montar(ficha); ok("apagón" in str(f.nodos.alcotan_0.t) and f.nodos.alcotan_0.op.all(func(o: Dictionary) -> bool: return o.hacer.any(func(e: Dictionary) -> bool: return e.has("diario"))), "el apagón se cuenta y se apunta"); Partida.poner_hecho("apagada_tele")
	ok(Narrativa.cumple(f.inicio[0].si) and f.nodos["0"].op[0].t == "Encenderla" and f.nodos["0"].op[0].ir == "alcotan_0", "apagada, se puede encender y se ve lo que echan"); ok(Catalogo.ficha("dialogo", "piso/tele").nodos.size() == 1, "montar la tele estropea su ficha")
	var bar := Tele.montar({"id": "x", "tele": "", "inicio": [], "nodos": {}}); _echan(bar, "la de un bar"); ok(not "Apagarla" in str(bar), "la de un bar no la apagas")
	# lo que pasa sale: el día después, a la semana, y se olvida; lo tuyo, con tus señas solo si alguien te vio
	Partida.mundo.minuto = Tiempo.de_fecha("2027-02-10", "15:00"); var a: String = ids[30]; var z := Webs._zona(Voces.barrio(a)); Vida.sucede("jugador", "muerte", a, [ids[31], ids[32]]); Poblacion.cambiar(a, "vivo", false)
	var s := str(Tele.montar(ficha)); ok("Abrimos en " + z in s and Tele.senas(Partida.personaje.aspecto) in s, "una muerte tuya con testigos abre el noticiario y te describe"); ok("t_muerte" in str(Webs.ver("persiana").cuerpo), "y también está en el periódico"); ok(not Partida.personaje.nombre in s, "la tele dice tu nombre")
	Partida.mundo.minuto += 4 * 1440; s = str(Tele.montar(ficha).nodos); ok("entierro de" in s and Webs._quien(a) in s, "a los cuatro días, el entierro"); Partida.mundo.minuto += 5 * 1440; ok("quitado las flores" in str(Tele.montar(ficha).nodos), "y luego se olvida"); Partida.mundo.minuto += 9 * 1440; s = str(Tele.montar(ficha).nodos); ok(not "Ya casi nadie pregunta" in s and Tele.racha() == 0, "a los dieciocho días no se habla de eso")
	_nueva(43); Partida.mundo.minuto = Tiempo.de_fecha("2027-02-10", "15:00"); Vida.sucede("jugador", "paliza", ids[30], []); s = str(Tele.montar(ficha).nodos); ok(not Tele.senas(Partida.personaje.aspecto) in s, "nadie te vio y te describen")
	# entre vecinos, y en mala racha
	_nueva(44); Partida.mundo.minuto = Tiempo.de_fecha("2027-02-10", "15:00"); for k in 9: Vida.sucede(ids[40 + k], ["paliza", "robo", "muerte"][k % 3], ids[60 + k], [ids[80 + k]] if k % 2 else [])
	f = Tele.montar(ficha); _echan(f, "mala racha"); ok(Tele.racha() == 9 and "mala semana" in str(f.nodos.alcotan_0.t), "se nota la mala racha"); for k in 9: ok(not ("«%s»" % Webs._quien(ids[40 + k])) in str(f), "nombra a quien fue")
	Partida.mundo.minuto += 180; f = Tele.montar(ficha); ok("cortinilla roja" in str(f.nodos), "un avance corta el programa de la tarde")
	Vida.sucede(ids[5], "golpe", "jugador", []); _echan(Tele.montar(ficha), "te pegan a ti")
	# señas raras y estados imposibles
	for x in [{}, {"pelo": "calvo", "color_pelo": "#241a2c"}, {"pelo": "no_existe"}, {"pelo": "largo", "color_pelo": "#123456"}, {"talla": 9}]: var q := Tele.senas(x); ok(q != "" and not q.ends_with(" ") and not q.ends_with(" y") and not "{" in q, "señas: «%s»" % q)
	for k in Creacion.OPC.pelo: ok(Tele.PELO.has(k[1]), "peinado sin describir: " + k[1])
	for k in Creacion.OPC.color_pelo: ok(Tele.COLOR.has(k[1]), "color de pelo sin describir: " + k[0])
	ok(Tele.programa("no_existe").is_empty(), "un canal que no existe no echa nada"); Partida.mundo.minuto = Tiempo.de_fecha("2026-12-31", "23:00"); _echan(Tele.montar(ficha), "antes de empezar"); Partida.mundo.minuto = Tiempo.de_fecha("2041-07-09", "03:00"); _echan(Tele.montar(ficha), "años después")

func _cambia(a: Dictionary, b: Dictionary) -> String: return str((a.keys() + b.keys()).filter(func(k: String) -> bool: return a.get(k) != b.get(k)))
var _menores := RegEx.create_from_string("(?<![a-záéíóúñ])(niñ[oa]s?|niñez|cr[ií][oa]s?|chaval[a-z]*|bebés?|menor(es)? de edad|adolescen[a-z]*|infan(cia|til|tiles|te|tes)|colegi(o|os|al|ales)|institutos?|guarder[ií]as?|escolar(es)?|chiquill[a-z]*|zagal(es|a|as)?|mocos[oa]s?|nen[ea]s?|comuni[oó]n|bautizos?|cumpleaños infantil|chupetes?|biber(ón|ones)|pañal(es)?|juguet[a-z]*|triciclos?|ortodoncia|embarazad[a-z]*|comadrona|de (chic|pequeñ)[oa]|cuando era (chic|pequeñ)[oa]|(tien|teng|tení)[a-z]* (un|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|1?[0-9]) años)(?![a-záéíóúñ])")
func _sin_menores(x: Variant, de: String, n: Array) -> void:
	if x is Dictionary: for k in x: _sin_menores(x[k], de, n)
	elif x is Array: for y in x: _sin_menores(y, de, n)
	elif x is String and " " in x: n[0] += 1; var m := _menores.search(x.to_lower()); ok(m == null, "%s: sale un menor («%s»): %s" % [de, m.get_string() if m else "", x])

func _echan(f: Dictionary, cuando: String) -> void:
	for e in f.inicio: ok(f.nodos.has(e.ir), "tele, %s: no empieza en ninguna parte" % cuando)
	for n in f.nodos:
		var q: Dictionary = f.nodos[n]; ok(q.t.size() > 0 and not "{" in str(q.t).replace("{hora}", ""), "tele, %s, %s: vacía o con huecos: %s" % [cuando, n, q.t]); ok(q.op.size() >= 2, "tele, %s: de «%s» no se sale" % [cuando, n])
		for o in q.op: ok(not o.has("ir") or f.nodos.has(o.ir), "tele, %s: «%s» no lleva a ninguna parte" % [cuando, o.t]); _verbos(o.get("hacer", []), Narrativa.EFECTOS, "piso/tele")

func _chats() -> void:
	## Pedir el teléfono y escribirse: cada cual a su manera, y nadie contesta si no puede.
	_nueva(31); var ids: Array = Catalogo.todas("persona").keys().filter(Webs._publico); var P := Partida.personaje; var dia := Tiempo.de_fecha("2027-01-12", "12:00"); Partida.mundo.minuto = dia; P.casilla = [-999, -999]
	for c in Chats.CLASES: ok(Charla.piezas(c).any(func(p: Dictionary) -> bool: return p.get("si", []).is_empty()), c + ": falta una que valga para cualquiera")
	# pedirlo
	var tel := func(f: Dictionary) -> Array: return f.nodos.hola.op.filter(func(o: Dictionary) -> bool: return o.get("clave", "") == "tel")
	var a: String = ids[3]; ok(tel.call(Charla.montar(a)).is_empty(), "a quien acabas de conocer no se le pide"); Charla.anotar(a); Charla.anotar(a)
	for x in [[-60, "no"], [0, "no"], [90, "si"]]:
		Poblacion.cambiar_relacion(a, P.id, "confianza", x[0] - Poblacion.relacion(a, P.id, "confianza")); ok(Chats.pide(a) == x[1], "con confianza %d: %s" % [x[0], Chats.pide(a)]); var f := Charla.montar(a); _ficha_montada(f, a); ok((f.nodos.tel.get("antes", []) == [{"telefono": true}]) == (x[1] == "si"), "solo te lo da si quiere")
	var visto := {}; for id in ids.slice(0, 300): for v in range(0, 61, 5): Poblacion.cambiar_relacion(id, P.id, "confianza", v - Poblacion.relacion(id, P.id, "confianza")); var q := Chats.pide(id); visto[q] = true; ok(not (visto.get(id, "") == "si" and q != "si"), "más confianza y menos teléfono"); visto[id] = q
	ok(visto.has("largas") and visto.has("si") and visto.has("no"), "hay quien da largas"); _nueva(31); P = Partida.personaje; Partida.mundo.minuto = dia; P.casilla = [-999, -999]
	# la agenda: con tope, y una partida vieja no la trae
	ok(not Partida.mundo.has("telefonos") and Chats.contactos().is_empty() and not Chats.tiene(a), "sin agenda no pasa nada"); Narrativa.otro = a; Narrativa.aplicar([{"telefono": true}]); Narrativa.otro = ""; ok(Chats.tiene(a) and Chats.contactos()[0].nombre == Hebras.nombre(a), "se apunta"); Narrativa.aplicar([{"telefono": true}]); ok(Chats.contactos().size() == 1, "sin nadie delante no se apunta a nadie")
	for id in ids: Chats.apuntar(id)
	ok(Partida.mundo.telefonos.size() == Chats.TOPE and not Chats.apuntar(ids[-1]), "la agenda crece sin límite"); var z: String = ids[-1]; Charla.anotar(z); Charla.anotar(z); Poblacion.cambiar_relacion(z, P.id, "confianza", 90); ok(not Charla.montar(z).nodos.tel.has("antes"), "llena, no cabe otro"); Chats.borrar(a); ok(Chats.apuntar(z), "y borrando a alguien, sí")
	var copia: Dictionary = JSON.parse_string(JSON.stringify(Partida.exportar())); Partida.importar(copia); ok(Chats.tiene(z) and Partida.mundo.telefonos.size() == Chats.TOPE, "la agenda no sobrevive al guardado"); P = Partida.personaje
	Partida.mundo.telefonos["fantasía"] = 3; ok(Chats.revisar().size() == 1 and not Chats.tiene("fantasía"), "un número de nadie se retira"); Partida.mundo.telefonos = [1]; Chats.revisar(); ok(Partida.mundo.telefonos == {}, "una agenda ilegible se vacía")
	# charlas con cualquiera, a cualquier hora
	var letras := {}; var estados := {}
	for n in 400:
		var id: String = ids[n * 37 % ids.size()]; Partida.mundo.telefonos = {id: 0}; Partida.mundo.minuto = Tiempo.de_fecha("2027-01-08") + n * 533; letras[Chats.letra(id)] = true
		var c := Chats.contesta(id, Tiempo.minuto); estados[c.estado] = true; ok(c == Chats.contesta(id, Tiempo.minuto) and (c.cuando < 0 or c.cuando >= Tiempo.minuto) and c.cuando - Tiempo.minuto < 1440, "respuesta a destiempo: %s" % c)
		for te in [false, true]:
			var f := Chats.montar(id, te); ok(f.nodos.hola.t.size() > 0, id + ": chat vacío")
			for x in _frases(f): ok(x != "" and not "{" in x, "%s: %s" % [id, x]); _texto(x, id)
			for k in f.nodos.values(): ok(k.get("op", []).size() <= Charla.CABEN, "no caben las opciones"); for o in k.get("op", []): ok(f.nodos.has(o.ir) and Tema.ancho(Dialogo.titulo(o)) < 280, "opción rota: %s" % o)
	ok(letras.size() == 4 and estados.has("contesta") and estados.has("visto"), "todos escriben igual o contestan siempre: %s %s" % [letras.keys(), estados.keys()])
	ok(Chats.escribe("¿Qué tal? También llueve. Adiós.", "gritos") == "QUE TAL? TAMBIEN LLUEVE. ADIOS" and Chats.escribe("¿Qué tal? También llueve.", "suelto") == "que tal? tb llueve" and Chats.escribe("Hola. Bien.", "puntos") == "Hola… Bien…" and Chats.escribe("*Una foto.", "gritos") == "*Una foto.", "cada uno escribe a su manera")
	# quien no puede, no contesta como si nada
	_nueva(32); P = Partida.personaje; P.casilla = [-999, -999]; Partida.mundo.minuto = dia; for k in 8: Chats.apuntar(ids[k])
	ok(Chats.contesta(ids[20], dia).estado == "nada", "sin su número"); ok(Chats.contesta("no_existe", dia).estado == "nada", "nadie")
	var calla := func(id: String, que: String) -> void:
		var c := Chats.contesta(id, Tiempo.minuto); ok(c.estado == que and (c.cuando == -1 or que == "delante"), "%s: %s" % [que, c]); var f := Chats.montar(id); ok(f.nodos.size() == 1 and not f.nodos.hola.has("op") and not f.nodos.hola.has("antes") and f.nodos.hola.t[1].begins_with("*"), que + ": contesta como si nada: %s" % f.nodos)
	Cuerpos.mata(ids[0], "manzana", Vector2i(50, 30)); calla.call(ids[0], "nada")
	Cuerpos.tumba(ids[1], "manzana", Vector2i(52, 30), "abajo", 600); calla.call(ids[1], "nada")
	Vida.sucede(P.id, "paliza", ids[2], []); calla.call(ids[2], "bloqueo"); ok(Chats.pide(ids[2]) == "no", "y ya no te lo daría")
	for id in ids.slice(3, 8):
		for h in 24:
			Partida.mundo.minuto = dia + h * 60; var b := Poblacion.donde(id, Tiempo.minuto)
			if b.get("lugar", "") != "manzana" or not b.get("casilla") is Array: continue
			P.lugar = "manzana"; P.casilla = [b.casilla[0] + 2, b.casilla[1]]; calla.call(id, "delante"); P.casilla = [-999, -999]; ok(Chats.contesta(id, Tiempo.minuto).estado != "delante", "lejos no está delante"); break
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-13", "04:00"); var viejo: Array = ids.filter(func(x: String) -> bool: return Voces.tipo(x) == "mayor"); Chats.apuntar(viejo[0]); var c := Chats.contesta(viejo[0], Tiempo.minuto); ok(c.estado == "contesta" and Tiempo.hora(c.cuando) >= 7.0 and Tiempo.hora(c.cuando) < 8.0, "a las cuatro duerme: %s" % c)
	# te escriben: no a todas horas, y si mientras tanto se muere, no charla
	_nueva(33); Partida.personaje.casilla = [-999, -999]; Partida.mundo.minuto = dia; for k in 20: Chats.apuntar(ids[k * 3])
	var llegan := 0; var l := Mensajes._libro(); l.ya = Catalogo.todas("mensaje").keys(); var de := ""
	for h in 24 * 30:
		Partida.mundo.minuto += 60; if Mensajes.mirar(): llegan += 1
		if h % 72 == 71: while true: var x := Mensajes.siguiente(); if x == "": break; de = x; ok(Chats.montar(x.substr(5), true).nodos.hola.t.size() > 0, "mensaje vacío")
	var vistos := 0
	for k in 600:      # a quien acaba de escribirte siempre se le puede contestar
		Partida.mundo.minuto += 37; var x: String = Partida.mundo.telefonos.keys()[k % Partida.mundo.telefonos.size()]; var e: String = Chats.contesta(x, Tiempo.minuto).estado
		if e in ["contesta", "visto", "delante"]: vistos += int(e == "visto"); ok(Chats.montar(x, true).nodos.hola.get("op", []).size() > 1, "te escribe y no deja contestar (%s)" % e)
	ok(vistos > 0, "nadie te deja en visto: la prueba no mira nada")
	ok(llegan >= 4 and llegan <= 30, "en un mes te escriben %d veces" % llegan); print("    en un mes, con veinte contactos, te escriben %d veces" % llegan)
	Cuerpos.mata(de.substr(5), "manzana", Vector2i(50, 30)); var m := Chats.montar(de.substr(5), true); ok(m.nodos.size() == 1 and not m.nodos.hola.has("op"), "escribió antes de morir, pero ya no charla"); l.sin = [de, "chat/no_existe"]; Chats.borrar(de.substr(5)); ok(Mensajes.siguiente() == "", "a quien borras no lo lees")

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

func _tono() -> void:
	## Ambiente: de día, normalidad; de noche, otra cosa. Nada sin texto, nada cortado y nada que recuerde que esto es un juego a medias.
	_nueva(5); var M := Narrativa.CONDICIONES
	for id in Catalogo.todas("objeto"):
		var t: String = Catalogo.ficha("objeto", id).get("texto", ""); ok(t != "", id + ": sin texto"); ok(Tema.ancho(t) <= 296, id + ": no cabe en el inventario: " + t); _callado(t, id)
	for id in Catalogo.todas("arquetipo"): ok(Tema.ancho(Catalogo.ficha("arquetipo", id).texto) <= 292, id + ": no cabe en la creación")
	for id in Catalogo.todas("dialogo"):
		for n in Catalogo.ficha("dialogo", id).inicio: _verbos(n.get("si", []), M, id)
		for f in _frases(Catalogo.ficha("dialogo", id)):
			for x in ["próximas versiones", "más adelante", "aún no se puede", "todavía no se puede"]: ok(not x in f.to_lower(), id + ": habla del juego, no del mundo: " + f)
	# en el juego no hay menores, ni de lejos (carlos, 2-1-2027): ni personajes, ni menciones, ni recuerdos de la infancia
	var vistos := [0]
	for tipo in Catalogo.fichas: if not tipo in ["mapa", "persona", "reglas"]: for id in Catalogo.todas(tipo): _sin_menores(Catalogo.ficha(tipo, id), "%s %s" % [tipo, id], vistos)
	ok(vistos[0] > 5000, "se han mirado muy pocos textos: %d" % vistos[0])
	for f in ["Un niño.", "Mi NIÑA tose", "los críos", "tiene doce años", "De pequeño era así", "un chaval"]: ok(_menores.search(f.to_lower()) != null, "no se ve al menor de «%s»" % f)
	for f in ["tiene ochenta y tres años", "me cogió la muñeca", "se lo bebe", "la letra pequeña"]: ok(_menores.search(f.to_lower()) == null, "«%s» no habla de ningún menor" % f)
	for causa in Charla.MUERTES + ["una que no existe"]:
		for h in ["12:00", "02:00"]:
			Partida.mundo.minuto = Tiempo.de_fecha("2027-01-12", h); ok(Charla.muerte(causa) != "", causa + ": muerte sin texto")
	# la misma persona y la misma página, a las doce de la mañana y a la una de la madrugada
	var quien := ""; var distinto := 0
	for id in Catalogo.todas("persona"):
		if not str(Poblacion.ficha(id).dialogo).begins_with("vecino/") or id == "nadie" or Hebras.de(id): continue
		quien = id; var l := []
		for h in ["12:00", "23:00"]: Partida.mundo.minuto = Tiempo.de_fecha("2027-02-10", h); Partida.mundo.erase("charla"); l.append(str(Charla.elegir("oficio", quien)) + str(Charla._replicas))
		if l[0] != l[1]: distinto += 1
	ok(distinto > 10, "casi nadie cuenta otra cosa de noche: %d" % distinto)
	for s in ["banco", "cita", "foro", "persiana", "que", "corrala"]:
		var l := []
		for h in ["12:00", "23:00"]: Partida.mundo.minuto = Tiempo.de_fecha("2027-02-10", h); l.append(str(Webs.ver(s + "/inicio").cuerpo))
		ok(l[0] != l[1], s + ": de noche es igual que de día")
	Partida.mundo.minuto = Tiempo.de_fecha("2027-02-10", "12:00"); ok(not "banco/noche" in str(Webs.ver("banco/inicio")), "la banca nocturna abre de día")
