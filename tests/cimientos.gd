extends Node
## Los cimientos de la simulación: el tiempo que pasa de golpe, la agenda, lo que la gente pide al juego y el formato de las partidas.
## Van en tests/probar.sh: godot --headless --path . res://tests/cimientos.tscn [parte…]
const DIA := 1440
var fallos := 0
var hechas := 0
var ini := 0

func ok(c: bool, que: String) -> void:
	hechas += 1
	if not c: fallos += 1; if fallos < 40: printerr("  FALLO: ", que)

func _ready() -> void:
	Guardado.carpeta = "user://pruebas_cimientos%d" % OS.get_process_id(); DirAccess.make_dir_recursive_absolute(Guardado.carpeta)
	for p in ["agenda", "saltos", "corte", "fechas", "asuntos", "bloques", "ampliar", "partidas", "cinco_dias"]:
		if OS.get_cmdline_user_args() and not p in OS.get_cmdline_user_args(): continue
		var t := Time.get_ticks_msec(); var antes := fallos
		await call("_" + p); print("%-13s %s  (%d ms)" % [p, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	Partida.en_juego = false; Guardado.esperar()
	for c in ["/antiguas", ""]: if DirAccess.dir_exists_absolute(Guardado.carpeta + c): for f in DirAccess.get_files_at(Guardado.carpeta + c): DirAccess.remove_absolute(Guardado.carpeta + c + "/" + f)
	print("CIMIENTOS: %d comprobaciones, %d fallos" % [hechas, fallos])
	get_tree().quit(1 if fallos else 0)

func _nueva(semilla := 1234, todos := false) -> void:
	Partida.nueva(Ficha.crear("jugador", "Prueba", "cero", {"pelo": "corto"}, Tiempo.de_fecha("2027-01-01", "07:10")), semilla); ini = Tiempo.minuto
	Partida.mundo.agenda.clear()
	if todos: for z: Ciudad.Zona in Ciudad.zonas(): if z.mapa: Vida.llega(z.mapa)

func _mundo_en(casos: Dictionary) -> String:
	## Todo lo que se guardaría, en texto: dos mundos iguales dan el mismo.
	while not Vida.ponerse_al_dia(): pass
	var d := Partida.exportar(); d.mundo.erase("jugado"); var v: Dictionary = d.mundo.vida; d.mundo.erase("vida"); casos.huella = Vida.c.t.huella()
	return JSON.stringify(Partida._enteros(d), "", true, true) + str([v.reloj, v.asuntos, casos.huella])

func _agenda() -> void:
	## Lo mismo apuntado varias veces, con datos y a la misma hora, se guarda y se carga igual y en el mismo orden.
	_nueva(); var m := Tiempo.minuto; Catalogo.fichas.suceso["_prueba"] = {"id": "_prueba", "hacer": [{"hecho": "pasa"}]}; Catalogo.fichas.suceso["_cada"] = {"id": "_cada", "repetir_min": 30, "siempre": true}
	for k in 40: Tiempo.apuntar(m + 100 + (k % 4) * 10, "_prueba", {"n": k, "quien": "toni", "lista": [1, [2, "ñ"]]} if k % 3 else {})
	Tiempo.apuntar(m + 100, "_cada", {"plan": 7}); Tiempo.apuntar(m + 100, "_cada", {"plan": 7}); var antes: Array = Partida.mundo.agenda.duplicate(true)
	ok(antes.size() == 42, "se pierden sucesos al apuntarlos: %d" % antes.size()); Guardado.guardar("1"); _nueva(5); var r := Guardado.cargar("1"); var falta: Array = Partida.mundo.agenda.filter(func(a: Array) -> bool: return a[1].begins_with("_"))
	ok(r.ok and falta == antes, "la agenda cambia al guardar: %s" % [falta.slice(0, 3)]); Partida.mundo.agenda = antes.duplicate(true)
	var orden := []; var oye := func(id: String) -> void: if id == "_prueba": orden.append(Tiempo.datos.get("n", -1))
	Avisos.suceso.connect(oye); Tiempo.avanzar(200); Avisos.suceso.disconnect(oye); ok(orden.size() == 40 and Partida.hecho("pasa", false), "no ocurren todos: %d" % orden.size())
	ok(orden.filter(func(n: int) -> bool: return n >= 0) == range(40).filter(func(k: int) -> bool: return k % 3 != 0).map(func(k: int) -> Array: return [k % 4, k]).filter(func(_x: Array) -> bool: return true).reduce(func(a: Array, x: Array) -> Array: a[x[0]].append(x[1]); return a, [[], [], [], []]).reduce(func(a: Array, x: Array) -> Array: return a + x, []), "no van en orden: %s" % [orden])
	ok(Partida.mundo.agenda.size() == 2 and Partida.mundo.agenda.all(func(a: Array) -> bool: return a[2] == {"plan": 7} and a[0] > Tiempo.minuto), "lo que se repite pierde sus datos: %s" % [Partida.mundo.agenda])
	ok(Tiempo.olvidar("_cada", {"plan": 8}) == 0 and Tiempo.olvidar("_cada", {"plan": 7}) == 2 and Partida.mundo.agenda.is_empty(), "olvidar quita lo que no es"); Tiempo.apuntar(m + 999, "_cada"); ok(Tiempo.olvidar("_cada", {"plan": 7}) == 0 and Tiempo.olvidar("_cada") == 1, "olvidar sin datos")
	# imposibles
	Partida.mundo.agenda = [[m + 1, "_prueba", 7], [m + 2, "_prueba", {}], ["x", "_prueba"], [m + 3, "no_existe", {"a": 1}], [m + 4], 9, [m + 5, "_prueba", {"a": 1}, 2]]; Repaso.mundo(Partida.mundo); var q: Array = Partida.mundo.agenda.filter(func(a: Array) -> bool: return a[1] == "_prueba")
	ok(q == [[m + 2, "_prueba"]], "agenda imposible que se queda: %s" % [q]); Catalogo.fichas.suceso.erase("_prueba"); Catalogo.fichas.suceso.erase("_cada")

func _siembra() -> void:
	## Una ciudad con de todo a medias: dos tendidos, uno que sangra, uno enfadado con quien juega y alguien fuera de su rutina.
	_nueva(77); var ids: Array = Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return Vida.edad(x) >= 18)
	Vida.sucede("jugador", "golpe", ids[3], [ids[4], ids[5]]); Partida.personaje.lugar = "piso"
	for k in 3: var f := Cuerpos.ficha(ids[10 + k]); Salud.recibir(f, ["contundente", "letal", "letal"][k], [60, 34, 24][k], Tiempo.minuto); Cuerpos.apunta(f, "norte", Vector2i(50 + k, 50))
	Cuerpos.mata(ids[20], "norte", Vector2i(70, 50)); Poblacion.desviar(ids[30], {"lugar": "casa", "hace": "reponerse", "casilla": [0, 0]}, Tiempo.minuto + 300, Tiempo.minuto + 100)

func _saltos() -> void:
	## Un día y medio: de una vez, a trozos desiguales, guardando en medio, y minuto a minuto como jugando. Tiene que salir el mismo mundo.
	var dura := 2160; var sale := {}
	_siembra(); await Tiempo.saltar(dura); sale["de una vez"] = _mundo_en({})
	_siembra(); var meta := Tiempo.minuto + dura; var az := RandomNumberGenerator.new(); az.seed = 3
	while Tiempo.minuto < meta: await Tiempo.saltar(mini(1 + az.randi() % 400, meta - Tiempo.minuto))
	sale["a trozos"] = _mundo_en({})
	_siembra(); meta = Tiempo.minuto + dura
	while Tiempo.minuto < meta: await Tiempo.saltar(mini(777, meta - Tiempo.minuto)); Guardado.guardar("1"); ok(Guardado.cargar("1").arreglos.is_empty(), "al guardar en medio hay que arreglar cosas"); Partida.mundo.agenda.clear()
	sale["guardando en medio"] = _mundo_en({})
	_siembra(); for k in dura: Tiempo.avanzar(1); if k % 7 == 0: Vida.ponerse_al_dia(200)
	sale["minuto a minuto"] = _mundo_en({})
	for k: String in sale: ok(sale[k] == sale["de una vez"], "«%s» no da lo mismo que de una vez: %s" % [k, _distinto(sale[k], sale["de una vez"])])

func _distinto(a: String, b: String) -> String:
	for i in mini(a.length(), b.length()): if a[i] != b[i]: return "…%s… / …%s…" % [a.substr(maxi(0, i - 80), 140), b.substr(maxi(0, i - 80), 140)]
	return "uno es más largo"

func _corte() -> void:
	## Algo despierta a quien duerme en su minuto exacto, y cortar a mitad deja el mismo mundo que haber ido por pasos.
	_nueva(); Partida.personaje.lugar = "piso"; await Tiempo.saltar(930); ok(Tiempo.hora_texto() == "22:40", "la hora de acostarse: " + Tiempo.hora_texto())
	Tiempo.apuntar(Tiempo.de_fecha("2027-01-02", "03:33"), "tres_golpes"); var oidos := []; var oye := func(id: String) -> void: oidos.append(id)
	Avisos.suceso.connect(oye)
	var entero := await Tiempo.saltar(480); ok(not entero and Tiempo.hora_texto() == "03:33" and Tiempo.corte == "suceso" and oidos == ["tres_golpes"], "no despierta a su hora: %s %s" % [Tiempo.hora_texto(), oidos]); var a := _mundo_en({}); Avisos.suceso.disconnect(oye)
	_nueva(); Partida.personaje.lugar = "piso"; await Tiempo.saltar(930); await Tiempo.saltar(200); await Tiempo.saltar(93); ok(_mundo_en({}) == a, "cortar a mitad no es lo mismo que ir por pasos: %s" % _distinto(a, _mundo_en({})))
	# cuando lo pide otro sistema: se para en ese tramo, ni antes ni después
	_nueva(); var m := Tiempo.minuto; var pide := func(ahora: int) -> void: if ahora >= m + 125: Tiempo.cortar("llaman")
	Tiempo.tramo.connect(pide); entero = await Tiempo.saltar(600); ok(not entero and Tiempo.corte == "llaman" and Tiempo.minuto - m >= 125 and Tiempo.minuto - m < 125 + Tiempo.TRAMO, "no se corta a tiempo: %d" % (Tiempo.minuto - m)); ok(Vida.atraso() == 0, "al despertar, la ciudad va por detrás")
	ok(await Tiempo.saltar(60, true) and Tiempo.corte == "llaman", "en el hospital no te despierta nadie"); Tiempo.tramo.disconnect(pide); Tiempo.cortar("tarde"); ok(await Tiempo.saltar(30) and Tiempo.corte == "", "un corte fuera de tiempo estropea el siguiente salto")
	ok(await Tiempo.saltar(0) and Tiempo.minuto - m > 0, "saltar cero minutos")

func _fechas() -> void:
	## 28 días con la ciudad calculándose por detrás del reloj y quien juega liándola: ningún recuerdo, rumor ni dato es anterior a lo que cuenta.
	_nueva(31); var ids: Array = Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return Vida.edad(x) >= 18); var az := RandomNumberGenerator.new(); az.seed = 8; var cuando := {}; var t := Vida.c.t; var yo := Vida.n("jugador", true); var vistos := 0
	for d in 28:
		for k in 4:
			Partida.mundo.minuto += 200 + az.randi() % 300; var h: String = ["golpe", "insulto", "favor", "empujon", "navajazo"][az.randi() % 5]; if t.n_hecho(h) < 0: h = "golpe"
			var a: String = ids[az.randi() % ids.size()]; var clave := [t.n_hecho(h), Vida.n(a)]; if not cuando.has(clave): cuando[clave] = Tiempo.minuto
			Vida.sucede("jugador", h, a, [ids[az.randi() % ids.size()], ids[az.randi() % ids.size()]]); ok(Vida.c.minuto == Tiempo.minuto, "algo pasa antes de que la ciudad llegue a esa hora")
		for s in t.r_grav.size():
			if t.r_grav[s] == 0: continue
			if t.r_min[s] > Tiempo.minuto: ok(false, "recuerdo del futuro")
			if t.r_quien[s] != yo: continue
			vistos += 1; if t.r_min[s] < int(cuando.get([t.r_hecho[s], t.r_a[s]], 1 << 40)): ok(false, "%s recuerda un %s antes de que pase" % [t.ids[s / Trato.RECUERDOS], t.hechos[t.r_hecho[s]]])
	ok(vistos > 500 and int(Vida.c.cuenta.get("rumor", 0)) > 50, "la prueba no ha mirado bastante: %d recuerdos, %s rumores" % [vistos, Vida.c.cuenta.get("rumor", 0)])

func _asuntos() -> void:
	## Lo que alguien quiere hacer contigo espera a que se le atienda: no se pierde por ser muchos ni por guardar, y no crece sin límite.
	_nueva(); var c := Vida.c; var ids: Array = Array(c.t.ids); var g := c.t.n_hecho("golpe"); var yo := Vida.n("jugador", true)
	for k in 40: c.pide("denuncia", k, yo, g, Tiempo.minuto)
	for k in 2000: c.pide(["busca", "ronda", "visita"][k % 3], k % ids.size(), (k * 7 + 1) % ids.size(), -1, Tiempo.minuto + k)
	ok(c.asuntos.size() == Convivencia.TOPE_ASUNTOS and c.asuntos.filter(func(a: Array) -> bool: return a[1] == "denuncia").size() == 40, "lo serio se pierde entre lo leve"); c.asuntos.clear()
	for k in 5: c.pide("visita", 3, yo, -1, Tiempo.minuto + k)
	ok(c.asuntos.size() == 1 and c.asuntos[0][0] == Tiempo.minuto + 4, "lo mismo cinco veces es un solo asunto"); c.pide("denuncia", 4, yo, g, Tiempo.minuto); var antes := c.asuntos.duplicate(true)
	Vida._process(0.0); ok(c.asuntos == antes, "sin nadie que atienda, se tira"); Guardado.guardar("1"); _nueva(9); Guardado.cargar("1"); ok(Vida.c.asuntos == antes, "los asuntos no sobreviven a guardar: %s" % [Vida.c.asuntos])
	var llega := []; var oye := func(q: String, quien: String, contra: String, h: String) -> void: llega.append([q, quien, contra, h])
	Vida.asunto.connect(oye); Vida._process(0.0); Vida.asunto.disconnect(oye); ok(llega.size() == 2 and llega[1] == ["denuncia", ids[4], "jugador", "golpe"] and Vida.c.asuntos.is_empty(), "no llegan en orden: %s" % [llega])
	var d := Partida.exportar(); d.mundo.vida.asuntos = [[1, "visita", "toni", "jugador", ""], [1, "volar", "a", "b", ""], 4, ["x", "visita", "a", "b", ""]]; d.mundo.vida = Trato.empaquetar(d.mundo.vida); Partida.importar(d); ok(Vida.c.asuntos.size() == 1, "asuntos imposibles que se quedan: %s" % [Vida.c.asuntos])

func _escribe(r: String, t: String) -> void: var f := FileAccess.open(r, FileAccess.WRITE); f.store_string(t); f.close()

func _bloques() -> void:
	## Si se daña una parte que no es fundamental, solo se pierde esa; si es el mundo o el personaje, se abre la copia.
	_nueva(); Partida.mundo.historia = {"marca": 1}; Partida.mundo.viviendas = {"v": {"x": 2}}; Vida.cambiar_relacion("toni", "jugador", "confianza", 33); Guardado.guardar("1"); Partida.mundo.minuto += 50; Partida.personaje.nombre = "Segunda"; Partida.mundo.historia.marca = 2; Guardado.guardar("1")
	var r := Guardado.ruta("1"); var l := FileAccess.get_file_as_string(r).split("\n"); ok(l.size() == 1 + Guardado.BLOQUES.size(), "un bloque por línea: %d" % l.size())
	for k in Guardado.BLOQUES.size():
		var q := l.duplicate(); q[k + 1] = q[k + 1].left(q[k + 1].length() / 2) + "¡" + q[k + 1].substr(q[k + 1].length() / 2 + 1); _escribe(r, "\n".join(q)); var b: String = Guardado.BLOQUES[k]; var s := Guardado.cargar("1")
		if b in Guardado.FUNDAMENTALES: ok(s.ok and s.copia == 1 and Partida.personaje.nombre != "Segunda", b + ": dañado y no abre la copia"); ok(Guardado.cabecera("1").nombre != "Segunda", b + ": la lista enseña la dañada"); continue
		ok(s.ok and s.copia == 0 and Partida.personaje.nombre == "Segunda" and s.arreglos.size() == 1, "%s: dañado arrastra al resto: %s" % [b, s]); ok(Vida.relacion("toni", "jugador", "confianza") == 33 and Partida.mundo.viviendas == {"v": {"x": 2}}, b + ": no se recupera de la copia")
		ok(Partida.mundo.historia.marca == (1 if b == "historia" else 2), b + ": historia equivocada"); ok(Guardado.cabecera("1").nombre == "Segunda", b + ": no sale en la lista")
	_escribe(r, "\n".join(l.slice(0, 3))); var s2 := Guardado.cargar("1"); ok(s2.ok and s2.copia == 0 and Vida.relacion("toni", "jugador", "confianza") == 33, "archivo cortado tras lo fundamental: %s" % [s2])
	for f in ["1", "2", "3"]: if FileAccess.file_exists(r + "." + f): DirAccess.remove_absolute(r + "." + f)
	s2 = Guardado.cargar("1"); ok(s2.ok and s2.arreglos.size() == 3 and Vida.c.t.revisar(Tiempo.minuto).is_empty() and Partida.mundo.historia == {}, "sin copia empieza de cero, y sin romperse: %s" % [s2]); Guardado.guardar("1"); ok(Guardado.cargar("1").arreglos.is_empty(), "y lo que se guarda después ya está sano")

func _ampliar() -> void:
	## Cambiar cuánto cabe en la cabeza de la gente no borra lo que había.
	_nueva(); Vida.sucede("jugador", "golpe", "toni", []); Vida.cambiar_relacion("toni", "jugador", "confianza", 21); while not Vida.c.avanza(Tiempo.minuto + 5 * DIA): pass
	Partida.mundo.minuto = Vida.c.minuto; var c := Vida.relacion("toni", "jugador", "confianza"); var t := Vida.c.t; var d := t.copia(); var n := t.total()
	var otra := func(cambia: Callable) -> Trato: var e: Dictionary = d.duplicate(true); cambia.call(e); var x := Trato.new(Catalogo.ficha("reglas", "trato")); ok(x.poner(e), "no abre la copia"); x.revisar(Tiempo.minuto, true); return x
	var igual: Trato = otra.call(func(_e: Dictionary) -> void: pass); ok(igual.huella() == t.huella() and igual.faltan.is_empty(), "abrir lo mismo cambia algo")
	# antes cabían menos lazos (16) y menos recuerdos (8), y no existía la rivalidad
	var de_antes: Trato = otra.call(func(e: Dictionary) -> void:
		for q: Array in [["l_quien", 24, 16], ["l_dia", 24, 16], ["l_tipo", 24, 16], ["r_quien", 12, 8], ["r_a", 12, 8], ["r_min", 12, 8], ["r_fuente", 12, 8], ["r_hecho", 12, 8], ["r_grav", 12, 8], ["r_cert", 12, 8], ["r_veces", 12, 8], ["r_dec", 12, 8]]:
			var l: Variant = e[q[0]].duplicate(); l.clear(); for i in n: l.append_array(e[q[0]].slice(i * q[1], i * q[1] + q[2]))
			e[q[0]] = l
		var v: PackedByteArray = []; for i in n: for h in 16: for k in 5: v.append(e.l_v[(i * 24 + h) * 6 + k])
		e.l_v = v; e.campos = ["afecto", "confianza", "temor", "deseo", "celos"]; e.topes = [16, 8, 8])
	var i := t.indice["toni"] as int; var j := t.indice["jugador"] as int; ok(de_antes.faltan.is_empty() and de_antes.valor(i, j, Trato.CONFIANZA, Tiempo.minuto / DIA) == c and de_antes.recuerdo(i, j, t.n_hecho("golpe"), i) >= 0, "al ampliar se pierde lo que había"); ok(de_antes.revisar(Tiempo.minuto).is_empty(), "y queda algo imposible")
	var sin: Trato = otra.call(func(e: Dictionary) -> void: e.erase("o_que"); e.d_tipo = "x"; e.pareja = PackedInt32Array([1, 2])); ok(Array(sin.faltan) == ["pareja", "d_tipo", "o_que"] and sin.valor(i, j, Trato.CONFIANZA, Tiempo.minuto / DIA) == c, "falta una lista y se pierde el resto: %s" % [sin.faltan])
	for mala: Dictionary in [{}, {"v": 1}, {"v": 1, "ids": 3}, {"v": 2, "ids": PackedStringArray(["a"])}]: ok(not Trato.new().poner(mala), "acepta una copia sin pies ni cabeza")

func _partidas() -> void:
	## Las partidas de versiones publicadas se abren con lo que tenían: cosas, heridas, gente tendida, relaciones y recuerdos. Y la original se aparta intacta.
	for f in DirAccess.get_files_at("res://tests/partidas"):
		if not f.ends_with(".wod"): continue
		var t := FileAccess.get_file_as_string("res://tests/partidas/" + f); _escribe(Guardado.ruta("vieja"), t); var cruda: Dictionary = {}; var j := JSON.new(); var cab: Dictionary = JSON.parse_string(t.get_slice("\n", 0))
		if int(cab.version) < 5: j.parse(t.get_slice("\n", 1)); cruda = j.data
		var s := Guardado.cargar("vieja"); ok(s.ok, f + ": no se abre"); if not s.ok or cruda.is_empty(): continue
		var n := 0; if DirAccess.dir_exists_absolute(Guardado.carpeta + "/antiguas"): for a in DirAccess.get_files_at(Guardado.carpeta + "/antiguas"): if FileAccess.get_file_as_string(Guardado.carpeta + "/antiguas/" + a) == t: n += 1
		ok(n == 1, f + ": no se guarda la original intacta"); ok(Partida.personaje.nombre == cruda.personaje.nombre and Tiempo.minuto == int(cruda.mundo.minuto), f + ": cambia quién eres o qué hora es")
		var mia: Variant = cruda.personaje.get("salud"); ok(not mia is Dictionary or (Partida.personaje.has("salud") and Partida.personaje.salud.letal == int(mia.letal)), f + ": se pierden tus heridas")
		if cruda.personaje.get("cosas") is Dictionary: var va := Equipo.cuenta(cruda.personaje.cosas); var hay := Equipo.cuenta(Partida.personaje.cosas); ok(va.keys().all(func(o: String) -> bool: return hay.get(o, 0) >= va[o]), f + ": se pierden cosas: %s / %s" % [va, hay])
		for id: String in cruda.mundo.get("personas", {}): if Catalogo.hay("persona", id) and cruda.mundo.personas[id] is Dictionary: for k: String in cruda.mundo.personas[id]: ok(Partida.mundo.personas.get(id, {}).has(k), "%s: %s pierde «%s»" % [f, id, k])
		var v := Trato.desempaquetar(str(cruda.mundo.get("vida", ""))); var lazos := 0; var mal := 0
		if not v.is_empty():
			var de_antes := Trato.new(Catalogo.ficha("reglas", "trato")); de_antes.poner(v); var hoy := Vida.c.t; var dia := Tiempo.minuto / DIA
			for i in de_antes.total():
				var q: String = de_antes.ids[i]; if not hoy.indice.has(q) or not hoy.vivo[hoy.indice[q]]: continue
				for h in range(i * Trato.LAZOS, (i + 1) * Trato.LAZOS):
					if de_antes.l_quien[h] < 0 or not hoy.indice.has(de_antes.ids[de_antes.l_quien[h]]): continue
					lazos += 1; if de_antes.valor(i, de_antes.l_quien[h], 0, dia) != hoy.valor(hoy.indice[q], hoy.indice[de_antes.ids[de_antes.l_quien[h]]], 0, dia): mal += 1
			ok(lazos > 100 and mal == 0, "%s: %d de %d relaciones cambian" % [f, mal, lazos])
		print("    %s: formato %d, %d relaciones, %d personas con algo, arreglos %s" % [f, int(cab.version), lazos, Partida.mundo.personas.size(), s.arreglos])
		Guardado.guardar("vieja"); var x := _mundo_en({}); ok(Guardado.cargar("vieja").ok and _mundo_en({}) == x, f + ": al volver a guardarla cambia")

func _cinco_dias() -> void:
	## Cinco días de un salto con los veinte barrios: lo grave que había sigue ahí y no se deja un solo día sin vivir.
	_nueva(1234, true); var c := Vida.c; var n := c.t.total(); var graves := []
	for k in 40: var a: String = c.t.ids[k * 401 % n]; if a != "jugador": Vida.sucede("jugador", "golpe", a, [c.t.ids[(k * 401 + 1) % n]]); graves.append(a)
	var antes := c.cuenta.duplicate(); var m := Tiempo.minuto; var t := Time.get_ticks_msec(); await Tiempo.saltar(5 * DIA); t = Time.get_ticks_msec() - t; print("    %d personas, cinco días: %d ms" % [n, t])
	ok(n > 19000 and c.minuto == m + 5 * DIA and c._zancada(5 * 6 * n) == 1, "se saltan turnos"); ok(int(c.cuenta.encuentro) - int(antes.get("encuentro", 0)) > 150000, "poca vida para cinco días: %s" % c.cuenta)
	var olvida := graves.filter(func(a: String) -> bool: return Vida.recuerda(a, "jugador").is_empty() and not c.t.r_dec.slice(Vida.n(a) * Trato.RECUERDOS, Vida.n(a) * Trato.RECUERDOS + Trato.RECUERDOS).has(Trato.PERDONAR)); ok(olvida.is_empty(), "olvidan una paliza en cinco días: %s" % [olvida])
	ok(c.t.revisar(c.minuto).is_empty(), "quedan imposibles"); var h := c.t.huella()
	# y a trozos, lo mismo
	_nueva(1234, true); for k in 40: var a: String = Vida.c.t.ids[k * 401 % n]; if a != "jugador": Vida.sucede("jugador", "golpe", a, [Vida.c.t.ids[(k * 401 + 1) % n]])
	for k in 5: await Tiempo.saltar(DIA)
	ok(Vida.c.t.huella() == h, "de día en día no sale lo mismo")
	# saltar años también se vive, a zancadas, y no cuesta mucho más
	_nueva(); t = Time.get_ticks_msec(); Partida.mundo.minuto += 10 * 365 * DIA; while not Vida.ponerse_al_dia(): pass
	t = Time.get_ticks_msec() - t; print("    diez años: %d ms" % t); ok(Vida.c.t.revisar(Vida.c.minuto).is_empty(), "tras diez años quedan imposibles")
