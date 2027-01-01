extends Node
## Revisión a fondo: cada parte demuestra un fallo que hubo y vigila que no vuelva. Uso: tests/revision.tscn -- [partes…]   Sin partes, todas.
const PARTES := ["cabecera", "muertos", "paseos", "releida", "sin_sitio", "bolsas", "juntar", "barrendero", "caducado", "hilos", "ajustes", "vuelta", "rara", "navidad"]
var fallos := 0
var hechas := 0

func ok(c: bool, que: String) -> void:
	hechas += 1
	if not c: fallos += 1; printerr("  FALLO: ", que)

func _ready() -> void:
	var pide := OS.get_cmdline_user_args(); Guardado.carpeta = "user://revision_" + ("_".join(pide) if pide else "todo")
	for p: String in PARTES:
		if pide and not p in pide: continue
		var t := Time.get_ticks_msec(); var antes := fallos; _nueva(); await call("_" + p); print("%-11s %s  (%d ms)" % [p, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	_limpia(); print("REVISIÓN: %d comprobaciones, %d fallos" % [hechas, fallos]); get_tree().quit(1 if fallos else 0)

func _limpia() -> void:
	if DirAccess.dir_exists_absolute(Guardado.carpeta):
		for f in DirAccess.get_files_at(Guardado.carpeta): DirAccess.remove_absolute(Guardado.carpeta + "/" + f)

func _nueva(semilla := 1234) -> void:
	Partida.nueva(Ficha.crear("jugador", "Prueba", "cero", {"pelo": "corto"}, Tiempo.de_fecha("2027-01-01", "07:10")), semilla)

func _escribe(r: String, t: String) -> void: var f := FileAccess.open(r, FileAccess.WRITE); f.store_string(t); f.close()

func _vista(mapa: String, donde: Vector2i) -> MapaVista:
	var v := MapaVista.new(MapaDatos.de(mapa), donde); add_child(v); return v

func _quita(v: MapaVista) -> void: remove_child(v); v.free()

func _cabecera() -> void:
	## La cabecera no va en la firma: si se estropea una letra, hay que pasar a la copia, no romperse ni «convertir» la partida.
	Partida.personaje.nombre = "Buena"; Guardado.guardar("1"); Partida.personaje.nombre = "Última"; Partida.personaje.cosas.manos = [Equipo.nuevo("bajo")]; Guardado.guardar("1")
	var r := Guardado.ruta("1"); var t := FileAccess.get_file_as_string(r); var corte := t.find("\n"); var mal := 0
	for c: Array in [["\"version\"", "\"versiom\""], ["\"version\":%d" % Guardado.VERSION, "\"version\":2"], ["\"version\":%d" % Guardado.VERSION, "\"version\":-4"], ["\"version\":%d" % Guardado.VERSION, "\"version\":null"], ["\"escrito\"", "\"escrita\""], ["\"nombre\"", "\"nonbre\""], ["\"fecha\"", "\"fexha\""], ["\"jugado\"", "\"jugada\""]]:
		ok(c[0] in t.left(corte), "la prueba no encuentra %s en la cabecera" % c[0]); _escribe(r, t.left(corte).replace(c[0], c[1]) + t.substr(corte))
		var q: Variant = Guardado.cargar("1"); ok(q is Dictionary and q.get("ok", false) and q.get("copia", 0) == 1 and Partida.personaje.nombre == "Buena", "con %s en la cabecera no recupera la copia" % c[1])
		ok(Guardado.cabecera("1").get("nombre", "") == "Buena", "y en la lista de partidas, con %s, no sale la copia" % c[1]); ok(Guardado.ultima() == "1", "la portada no la encuentra con %s" % c[1])
	var az := RandomNumberGenerator.new(); az.seed = 4
	for _k in 60:                                          # una letra cualquiera
		var b := t.left(corte).to_utf8_buffer(); b[az.randi() % b.size()] = 33 + az.randi() % 90; var x := b.get_string_from_utf8()
		_escribe(r, x + t.substr(corte)); var q: Variant = Guardado.cargar("1"); var c := Guardado.cabecera("1"); if not (q is Dictionary and q.get("ok", false) and c.has_all(["nombre", "fecha", "escrito", "jugado"]) and Partida.personaje.cosas.manos.size() == (1 if q.copia == 0 else 0)): mal += 1
	ok(mal == 0, "%d de 60 cabeceras con una letra cambiada rompen la carga" % mal)
	_escribe(r, t); ok(Guardado.cargar("1").copia == 0 and Partida.personaje.cosas.manos.size() == 1, "la buena sigue abriéndose")

func _muertos() -> void:
	## Quien ha muerto lo está para todos los sistemas, también si su barrio se conoce después o si la partida es de antes de las relaciones.
	Cuerpos.mata("toni", "portal", Vector2i(5, 5)); ok(not Vida.c.t.vivo[Vida.n("toni")], "morir no llega a las relaciones")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Partida.exportar())); d.mundo.vida = ""; Partida.importar(d); ok(Cuerpos.estado("toni") == "muerto" and not Vida.c.t.vivo[Vida.n("toni")], "al abrir una partida vieja, un muerto sigue queriendo y odiando")
	_nueva(); var id: String = Catalogo.gente("norte")[3]; ok(Vida.n(id) < 0, "la prueba necesita a alguien sin conocer"); Cuerpos.mata(id, "norte", Vector2i(50, 50)); Vida.llega("norte")
	ok(not Vida.c.t.vivo[Vida.n(id)] and Cuerpos.estado(id) == "muerto", "quien murió antes de conocerse su barrio vive para las relaciones"); ok(Vida.c.t.revisar(Tiempo.minuto).is_empty(), "y queda algo imposible")
	# y ninguna historia de barrio se le encarga a un muerto
	var hebra := ""; var zona := ""
	for h: String in Catalogo.todas("hebra"): if Catalogo.ficha("hebra", h).has("barrio"): hebra = h; zona = Hebras.barrio(h); break
	Hebras.llega(zona); var suya := Hebras.persona(hebra); _nueva(); Cuerpos.mata(suya, zona, Vector2i(50, 50)); Hebras.llega(zona); ok(suya != "" and Hebras.persona(hebra) not in ["", suya], "la historia «%s» se le encarga a un muerto" % hebra)

func _paseos() -> void:
	## Quien cruza la calle una vez al día vuelve a cruzarla al día siguiente, aunque no te hayas movido de ella.
	Partida.mundo.agenda.clear(); var b := {}; var id := "paseante_53"
	for x: Dictionary in Poblacion.ficha(id).rutina: if x.get("de_paso", false): b = x
	var mitad := (float(b.desde) + fposmod(float(b.hasta) - float(b.desde), 24.0) * 0.1); var l := MapaVista.puntos(b); var c := l[0] if l else Vector2i(int(b.casilla[0]), int(b.casilla[1])); var v := _vista("manzana", c); var visto := []
	for dia in 4:
		Partida.mundo.minuto = Tiempo.de_fecha("2027-01-11", "00:00") + dia * 1440 + int(mitad * 60.0) + 1; v._poner_vecinos(true); visto.append(v.vecinos.has(id))
		if v.vecinos.has(id): v.quitar(v.vecinos[id])
		Partida.mundo.minuto += 300; v._poner_vecinos(true)
	ok(visto == [true, true, true, true], "en cuatro días seguidos en la misma calle se le ve cruzar: %s" % [visto]); _quita(v)

func _releida() -> void:
	## Acercarse a otro barrio lee a miles de personas y se olvidan fichas ya leídas: quien va andando no debe dar media vuelta.
	Partida.mundo.agenda.clear(); Partida.mundo.minuto = Tiempo.de_fecha("2027-01-11", "09:20"); var gente := Catalogo.gente("norte"); var id := ""; var b := {}
	for x in gente:
		var q := Poblacion.donde(x, Tiempo.minuto); if q.get("de_paso", false) and q.get("via", []).size() >= 10 and q.lugar == "norte" and fposmod(Tiempo.hora() - float(q.desde), 24.0) > 0.25 and fposmod(float(q.hasta) - Tiempo.hora(), 24.0) > 0.2: id = x; b = q; break
	ok(id != "", "la prueba no encuentra a nadie de paso"); if id == "": return
	var va: Array = MapaVista.new(MapaDatos.de("norte"))._a_medio_camino(MapaVista.puntos(b), b); var v := _vista("norte", va[0]); ok(v.vecinos.has(id), "no está donde le toca"); if not v.vecinos.has(id): _quita(v); return
	var a: Actor = v.vecinos[id]; var antes := a.via.duplicate(); for m in ["sur", "palmeras", "ciudad_jardin_sur"]: for x in Catalogo.gente(m): Poblacion.ficha(x)
	Partida.mundo.minuto += 1; v._poner_vecinos(false); ok(a.via.size() <= antes.size(), "%s iba por el punto %d de %d y vuelve a empezar su camino" % [id, MapaVista.puntos(b).size() - antes.size(), MapaVista.puntos(b).size()]); _quita(v)

func _llena(c: Vector2i) -> void:
	for y in range(-1, 2): for x in range(-1, 2):
		var l := []
		for _k in 15: l.append(Equipo.nuevo("manta"))
		var s := Equipo.Sitio.new("Suelo", [], Objetos.SUELO, 9); for q in l: if Equipo.caben(s, q): Equipo.mete(s, q)
		while Equipo.caben(s, Equipo.nuevo("lata_vacia")): Equipo.mete(s, Equipo.nuevo("lata_vacia"))
		Partida.mundo.cosas["piso:%d:%d" % [c.x + x, c.y + y]] = {"l": s.lista, "m": Tiempo.minuto}

func _cuantas() -> int:
	## Todas las cosas que hay: encima, por el suelo y dentro de otras.
	var r := Equipo.cuenta(Partida.personaje.cosas); for k in Partida.mundo.cosas: for x in Partida.mundo.cosas[k].l: Equipo._suma(r, x)
	var n := 0; for o in r: n += r[o]
	return n

func _sin_sitio() -> void:
	## Sin un hueco en los bolsillos, las manos ni el suelo, quitarse o cambiarse de ropa no puede hacerla desaparecer.
	var p := Partida.personaje; var c := Vector2i(13, 16); _llena(c); p.cosas.manos = [Equipo.nuevo("bajo")]; var t := Trasiego.new(p.cosas, "piso", c)
	var antes: int = _cuantas(); var dicho := []
	for parte: String in p.cosas.puesto.keys():
		var f: Array = t.mias().filter(func(x: Dictionary) -> bool: return x.get("p", "") == parte); dicho.append(t.quita(f[0])); ok(_cuantas() == antes, "al quitarse lo de «%s» se pierde: «%s»" % [parte, dicho[-1]]); antes = _cuantas()
	# y ponerse algo del suelo cuando lo que llevabas no cabe en ninguna parte
	_nueva(); p = Partida.personaje; p.cosas.manos = [Equipo.nuevo("bajo")]; _llena(c); var suya: String = p.cosas.puesto.keys().filter(func(k: String) -> bool: return k in ["fuera", "encima"])[0]; var otra := Equipo.nuevo(p.cosas.puesto[suya].o, 1, "#123456"); otra.erase("g"); otra.g = Equipo.nuevo(otra.o).get("g", [])
	Partida.mundo.cosas["piso:13:16"].l.append(otra); t = Trasiego.new(p.cosas, "piso", c); antes = _cuantas(); var g: Array = t.suyas().filter(func(x: Dictionary) -> bool: return x.has("c") and is_same(x.c, otra)); t.pone(g[0]); ok(_cuantas() == antes, "al cambiarse de prenda se pierde la que llevabas")

func _bolsas() -> void:
	## Bolsas dentro de bolsas: lo que el juego deja guardar tiene que seguir ahí después de cargar.
	var az := RandomNumberGenerator.new(); az.seed = 9; var con := Catalogo.todas("objeto").keys().filter(func(o: String) -> bool: return Catalogo.ficha("objeto", o).has("guarda")); var todo := Catalogo.todas("objeto").keys()
	for v in 40:
		_nueva(500 + v); var p := Partida.personaje; var c := Vector2i(13, 16); var t := Trasiego.new(p.cosas, "piso", c); var mal := ""
		for _k in 8: Objetos.deja("piso", c, Equipo.nuevo(con[az.randi() % con.size()]))
		for _k in 8: Objetos.deja("piso", c, Equipo.nuevo(todo[az.randi() % todo.size()]))
		for k in 200:
			var fs: Array = (t.mias() if az.randf() < 0.4 else t.suyas()).filter(func(q: Dictionary) -> bool: return q.has("c")); if fs.is_empty(): continue
			var f: Dictionary = fs[az.randi() % fs.size()]; var o := t.ordenes(f); var b: Array = o[o.keys()[az.randi() % o.size()]]; if b[0] in ["Comer", "Beber", "Tomar", "Vendarte", "Fumar"]: continue
			b[1].call()
			if k % 10 == 0 or k > 190:
				var yo := Equipo.cuenta(p.cosas); var r := Equipo.repasa(p.cosas.duplicate(true)); var s: PackedStringArray = []
				for q in Partida.mundo.cosas: Equipo.repasa_lista(Equipo.Sitio.new(q, Partida.mundo.cosas[q].l.duplicate(true), Objetos.SUELO, 9), s)
				if r.size() or s.size(): mal = "orden %d («%s» de %s): al cargar se perdería: %s %s" % [k, b[0], f.c.o, r, s]; break
				if yo.is_empty(): pass
		ok(mal == "", "bolsas %d: %s" % [v, mal]); if mal: break

func _juntar() -> void:
	## Al cruzar de barrio, lo tirado a los dos lados puede caer en la misma casilla: no se pierde nada al cargar.
	var z := Ciudad.de_mapa("manzana"); var o := Ciudad.de_mapa("norte"); var s: Array = z.salidas.filter(func(x: Array) -> bool: return x[0] == "norte")[0]; var w := z.a_mundo(Vector2(s[1] + 0.5, s[2] - 6.5)); var alli := Paso.suelo(MapaDatos.de("norte"), Vector2i(o.de_mundo(w).floor()))
	var aqui := Paso.suelo(MapaDatos.de("manzana"), Vector2i(z.de_mundo(o.a_mundo(Vector2(alli) + Vector2(0.5, 0.5))).floor())); var n := 0
	for sitio: Array in [["manzana", aqui], ["norte", alli]]:
		var l := Equipo.Sitio.new("Suelo", [], Objetos.SUELO, 9); while Equipo.caben(l, Equipo.nuevo("manta")): Equipo.mete(l, Equipo.nuevo("manta")); n += 1
		Partida.mundo.cosas["%s:%d:%d" % [sitio[0], sitio[1].x, sitio[1].y]] = {"l": l.lista, "m": Tiempo.minuto}
	Paso.arrastra("norte"); var hay := 0; for k in Partida.mundo.cosas: hay += Partida.mundo.cosas[k].l.size()
	ok(hay == n, "al cruzar hay %d mantas de %d" % [hay, n]); var r := Objetos.revisar(); hay = 0; for k in Partida.mundo.cosas: hay += Partida.mundo.cosas[k].l.size()
	ok(hay == n and r.is_empty(), "al cargar quedan %d mantas de %d: %s" % [hay, n, r])

func _barrendero() -> void:
	## Cuando la calle se llena, lo más viejo desaparece también de la vista; y un cajón vaciado no se vuelve a llenar por ello.
	var v := _vista("manzana", Vector2i(70, 33)); var visto := []; var cambio := func(m: String, c: Vector2i) -> void: if m == "manzana" and not Objetos.hay(m, c): visto.append(c)
	var cajas := MapaDatos.de("rellano").ficha.objetos.filter(func(o: Dictionary) -> bool: return o.get("t", "") == "cajas")[0] as Dictionary; var s := Objetos.abre("rellano", cajas); s.lista.clear(); Objetos.tocado(s); var llave: String = s.get_meta("llave")
	Objetos.cambia.connect(cambio); var n := 0
	for y in range(-20, 30): for x in range(20, 120): if n < Objetos.TOPE + 20 and v.datos.pisable(Vector2i(x, y)): Partida.mundo.minuto += 0 if n else 1; Objetos.deja("manzana", Vector2i(x, y), Equipo.nuevo("lata_vacia")); n += 1
	var fantasmas := v._tirados.keys().filter(func(c: Vector2i) -> bool: return not Objetos.hay("manzana", c)); ok(fantasmas.is_empty(), "se siguen viendo %d cosas que ya no están" % fantasmas.size()); ok(visto.size() == 21, "avisa de lo que recoge: %d" % visto.size())
	ok(Partida.mundo.cosas.has(llave), "unas cajas vaciadas se vuelven a llenar solas"); Objetos.cambia.disconnect(cambio); _quita(v)

func _caducado() -> void:
	## Lo que ya no importa de la gente no se queda en la partida para siempre.
	Partida.mundo.agenda.clear(); var ids := Array(Catalogo.gente("norte")).slice(0, 200)
	for id: String in ids: var f := Cuerpos.ficha(id); Salud.recibir(f, "contundente", 12, Tiempo.minuto); Cuerpos.apunta(f, "norte", Vector2i(50, 50)); Poblacion.desviar(id, {"lugar": "casa", "hace": "reponerse", "casilla": [0, 0]}, Tiempo.minuto + 600)
	ok(Partida.mundo.personas.size() == 200, "la prueba no apunta a nadie"); for _k in 24 * 40: Tiempo.avanzar(60)
	ok(Partida.mundo.personas.is_empty(), "cuarenta días después quedan %d personas apuntadas: %s" % [Partida.mundo.personas.size(), str(Partida.mundo.personas.values().slice(0, 1))])

func _hilos() -> void:
	## Mientras otro hilo lee un barrio, el juego sigue preguntando por gente y por mapas: nada se rompe ni sale distinto.
	var zonas := Catalogo.gente_de.keys(); var mal := [0]
	for vuelta in 3:
		Catalogo.recargar(); Poblacion.indexar(Catalogo.todas("persona")); var tareas := []
		for m: String in zonas: tareas.append(WorkerThreadPool.add_task(func() -> void: Poblacion.adelantar(m)))
		while tareas.any(func(x: int) -> bool: return not WorkerThreadPool.is_task_completed(x)):
			for m: String in zonas: if not Catalogo.hay("persona", m + "_nadie") and Catalogo.hay("persona", "no_existe"): mal[0] += 1
		for x in tareas: WorkerThreadPool.wait_for_task_completion(x)
		for m: String in zonas: ok(Poblacion.a_punto(m), m + " no queda listo"); Poblacion.del_barrio(m)
		ok(Poblacion._listos.is_empty(), "queda gente leída que ya nadie recogerá: %d barrios" % Poblacion._listos.size())
	ok(mal[0] == 0, "respuestas distintas: %d" % mal[0])

func _ajustes() -> void:
	## Un archivo de opciones estropeado no puede romper el juego: cada opción vuelve a un valor posible.
	var antes := Ajustes.valores.duplicate(); var hay := FileAccess.file_exists(Ajustes.RUTA); var copia := FileAccess.get_file_as_string(Ajustes.RUTA) if hay else ""; var c := ConfigFile.new()
	for k in Ajustes.valores: c.set_value("juego", k, {"reloj": 9, "texto": -3, "color": "rojo", "vista": null, "volumen": 400, "zoom": 1.0e9, "campo": 0, "pixelado": 7}.get(k, [1]))
	c.save(Ajustes.RUTA); Ajustes.call("_ready"); var v := Ajustes.valores; var mal := []
	for k in v: if typeof(v[k]) != typeof(antes[k]): mal.append(k)
	ok(mal.is_empty(), "opciones de otra clase: %s" % [mal]); ok(mal.is_empty() and v.reloj in [0, 1, 2] and v.texto in [0, 1, 2] and v.color in [0, 1, 2] and v.vista in [0, 1] and v.volumen <= 10 and v.pixelado in [0, 1, 2] and v.campo >= 60, "opciones imposibles: %s" % v)
	if hay: _escribe(Ajustes.RUTA, copia)
	else: DirAccess.remove_absolute(Ajustes.RUTA)
	Ajustes.valores.merge(antes, true)

static func _plano(v: Variant) -> String: return JSON.stringify(Partida._enteros(v))

func _vuelta() -> void:
	## Guardar, cargar y volver a guardar da exactamente lo mismo, también con medio barrio por conocer, heridos, cosas tiradas y charlas.
	Vida.llega("norte"); Vida.llega("sur", 1); Vida.llega("sur", 1); Hebras.llega("norte"); var ids := Catalogo.gente("norte")
	for k in 30: Vida.sucede("jugador", "golpe", ids[k * 7], [ids[k * 7 + 1]]); Charla.anotar(ids[k]); Objetos.deja("norte", Vector2i(60 + k, 60), Equipo.nuevo("lata_vacia")); var f := Cuerpos.ficha(ids[k * 3]); Salud.recibir(f, "letal", 10 + k * 3, Tiempo.minuto); Cuerpos.apunta(f, "norte", Vector2i(40 + k, 50))
	Luces.pulsa("piso:salon"); Luces.pulsa("portal:escalera"); Tiempo.avanzar(700); while not Vida.ponerse_al_dia(): pass
	var a := Partida.exportar(); ok(Guardado.guardar("v"), "no guarda"); var h := Vida.c.t.huella(); _nueva(5); var r := Guardado.cargar("v"); ok(r.ok and r.arreglos.is_empty(), "al cargar hay que arreglar: %s" % [r.get("arreglos")]); var b := Partida.exportar()
	ok(Vida.c.t.huella() == h, "las relaciones cambian al cargar")
	for k in a.mundo: if k != "vida": ok(_plano(a.mundo[k]) == _plano(b.mundo.get(k)), "«%s» cambia al guardar y cargar:\n%s\n%s" % [k, JSON.stringify(a.mundo[k]).left(300), JSON.stringify(b.mundo.get(k)).left(300)])
	ok(_plano(a.personaje) == _plano(b.personaje), "el personaje cambia al guardar y cargar"); var t := Time.get_ticks_msec(); ok(Guardado.guardar("1"), "no guarda"); t = Time.get_ticks_msec(); Guardado.ultima(); print("    portada: %d ms en mirar las partidas; archivo de %.1f MB" % [Time.get_ticks_msec() - t, FileAccess.get_file_as_bytes(Guardado.ruta("v")).size() / 1e6])

func _rara() -> void:
	## Partidas con trozos imposibles: se arreglan al cargar y el juego sigue.
	var casos := {"casilla": func() -> void: Partida.personaje.casilla = [3], "casilla2": func() -> void: Partida.personaje.casilla = ["a", null], "mira": func() -> void: Partida.personaje.mira = "norte", "cosas": func() -> void: Partida.personaje.cosas = [], "cosas2": func() -> void: Partida.mundo.personas = {"toni": {"cosas": 7}}, "necesidades": func() -> void: Partida.personaje.erase("necesidades"), "diario": func() -> void: Partida.personaje.diario = null,
		"destino": func() -> void: Partida.personaje.destino = [1], "futuro": func() -> void: Partida.personaje.necesidades.comer = Tiempo.minuto + 99999, "agenda": func() -> void: Partida.mundo.agenda = [[5], 3, ["x", "tres_golpes"]], "desorden": func() -> void: Partida.mundo.agenda = [[Tiempo.minuto + 900, "tres_golpes"], [Tiempo.minuto + 50, "tres_golpes"]], "excepcion": func() -> void: Partida.mundo.personas = {"toni": {"excepcion": 4}}, "persona": func() -> void: Partida.mundo.personas = {"toni": 5},
		"charla": func() -> void: Partida.mundo.charla = 3, "mensajes": func() -> void: Partida.mundo.mensajes = {"ya": 1}, "hebras": func() -> void: Partida.mundo.hebras = {"virtudes": 4}, "anclas": func() -> void: Partida.mundo.anclas = [], "contador": func() -> void: Partida.mundo.contador = {"kwh": "x"}, "sin_mundo": func() -> void: for k in ["hechos", "agenda", "personas", "cosas", "jugado"]: Partida.mundo.erase(k)}
	for k: String in casos:
		_nueva(); casos[k].call(); var d: Dictionary = JSON.parse_string(JSON.stringify(Partida.exportar())); _nueva(2); var r: Variant = Partida.importar(d); ok(r is PackedStringArray, k + ": la carga se rompe"); if not r is PackedStringArray: continue
		var p := Partida.personaje; ok(p.cosas is Dictionary and (p.casilla == null or p.casilla is Array and p.casilla.size() == 2 and p.casilla[0] is int and p.casilla[1] is int) and Actor.DIR.has(p.get("mira")) and p.get("necesidades") is Dictionary and p.get("diario") is Array and (not p.has("destino") or p.destino.size() >= 3), k + ": el personaje sigue roto")
		ok(Partida.revisar().is_empty(), k + ": sigue roto tras arreglarlo: %s" % [Partida.revisar()]); var m := Tiempo.minuto; Tiempo.avanzar(1500); ok(Tiempo.minuto > m, k + ": el reloj no anda"); ok(range(1, Partida.mundo.agenda.size()).all(func(i: int) -> bool: return Partida.mundo.agenda[i - 1][0] <= Partida.mundo.agenda[i][0]), k + ": la agenda va desordenada")
		Ficha.modulo(p).estados(p, Tiempo.minuto); Charla.veces("toni"); Mensajes.mirar(); Hebras.toca("toni"); Poblacion.donde("toni", Tiempo.minuto); Objetos.de("toni"); Luces.kwh(); Paso.arrastra("manzana"); ok(Guardado.guardar("r") and Guardado.cargar("r").get("ok", false), k + ": no se puede volver a guardar")

func _navidad() -> void:
	## El árbol que quitan después de Reyes deja pasar, y el que ponen en diciembre se rodea, aunque el mapa esté leído desde antes.
	for caso: Array in [["portal", "2027-01-02", "2027-06-10"], ["portal", "2027-06-10", "2027-12-24"], ["manzana", "2027-01-02", "2027-06-10"], ["manzana", "2027-06-10", "2027-12-24"]]:
		Partida.mundo.minuto = Tiempo.de_fecha(caso[1], "12:00"); var m := MapaDatos.new(); m.leer(Catalogo.ficha("mapa", caso[0])); Partida.mundo.minuto = Tiempo.de_fecha(caso[2], "12:00"); var mal := 0; var n := 0
		for o: Dictionary in m.ficha.objetos: if o.has("si") and o.has("solido"): for c: Vector2i in m._solido: if is_same(m._solido[c], o):
			for a: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: if m.pisable(c + a): n += 1; var r := m.camino(c + a, c); mal += int((c in r) != m.pisable(c)); break
		ok(n > 0 and mal == 0, "%s leído el %s, el %s: %d de %d casillas mal" % [caso[0], caso[1], caso[2], mal, n])
