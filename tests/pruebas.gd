extends Node
## Pruebas automáticas: tests/probar.sh
var fallos := 0
var hechas := 0
var _mapas_leidos := {}

func ok(c: bool, que: String) -> void:
	hechas += 1
	if not c: fallos += 1; printerr("  FALLO: ", que)

func _ready() -> void:
	Guardado.carpeta = "user://pruebas_auto"
	for p in ["contenido", "mapas", "calendario", "reglas", "agenda", "guardado", "vecinos", "capas", "larga", "soltar", "charlas", "hebras", "mensajes"]:
		if OS.get_cmdline_user_args() and not (p in OS.get_cmdline_user_args()): continue      # solo unas: … pruebas.tscn -- charlas hebras
		var t := Time.get_ticks_msec(); var antes := fallos
		if p == "contenido": _nueva()
		call("_" + p)
		print("%-11s %s  (%d ms)" % [p, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	_limpia()
	print("%d comprobaciones, %d fallos" % [hechas, fallos])
	get_tree().quit(1 if fallos else 0)

func _soltar() -> void:
	## Nada se queda en memoria cuando ya nadie lo usa (la prueba larga, con el juego entero: tests/memoria.sh).
	var w: Array[WeakRef] = []
	for id in ["piso", "manzana"]: var o := Constructor3D.new(MapaDatos.de(id), Rect2i(64, 0, 32, 32) if id == "manzana" else Rect2i()); o.obra_fija(); w.append(weakref(o)); o = null
	for k in w.size(): ok(w[k].get_ref() == null, "el constructor 3D n.º %d no se borra" % k)
	for n in Actor.ROPERO + 30: Actor.vestir({"pelo": "corto", "camisa": "#%06x" % (n * 999)})
	ok(Actor._ropero.size() <= Actor.ROPERO, "el ropero crece sin límite: %d" % Actor._ropero.size())

func _limpia() -> void:
	if DirAccess.dir_exists_absolute(Guardado.carpeta):
		for f in DirAccess.get_files_at(Guardado.carpeta): DirAccess.remove_absolute(Guardado.carpeta + "/" + f)

func _nueva(semilla := 1234) -> void:
	Partida.nueva(Ficha.crear("jugador", "Prueba", "cero", {"pelo": "corto"}, Tiempo.de_fecha("2027-01-01", "07:10")), semilla)

func _verbos(l: Array, validos: Array, donde: String) -> void:
	for x in l: ok(x is Dictionary and x.size() == 1 and x.keys()[0] in validos, "%s: verbo desconocido %s" % [donde, x])

func _texto(t: String, donde: String) -> void:
	for c in t.replace("{hora}", "0").replace("{nombre}", "a").replace("{luna}", "a"): ok(c == "\n" or Tema.LETRA.has_char(c.unicode_at(0)), "%s: la fuente no tiene «%s»" % [donde, c])

func _contenido() -> void:
	ok(Catalogo.errores.is_empty(), "catálogo: " + ", ".join(Catalogo.errores))
	ok(not Catalogo.registrar("persona", {"id": "toni"}, "prueba") and not Catalogo.registrar("persona", {}, "prueba"), "se rechazan fichas repetidas o sin id")
	Catalogo.errores.clear()
	var C := Narrativa.CONDICIONES; var E := Narrativa.EFECTOS
	for id in Catalogo.todas("dialogo"):
		var d: Dictionary = Catalogo.ficha("dialogo", id)
		ok(d.inicio[-1].get("si", []).is_empty(), id + ": la última entrada debe valer siempre")
		var destinos := []
		for e in d.inicio: _verbos(e.get("si", []), C, id); destinos.append(e.ir)
		for n in d.nodos:
			var q: Dictionary = d.nodos[n]
			_verbos(q.get("antes", []) + q.get("hacer", []), E, id)
			for x in q.get("antes", []) + q.get("hacer", []): _efecto(x, id)
			if q.has("ir"): destinos.append(q.ir)
			for e in q.get("segun", []): destinos.append(e.ir); _verbos(e.get("si", []), C, id)
			if q.has("segun"): ok(not q.segun[-1].has("si"), id + "/" + n + ": falta la salida por defecto")
			if q.has("prueba"): destinos.append_array([q.prueba.si_vence, q.prueba.si_no])
			var libre := false
			for o in q.get("op", []):
				_verbos(o.get("si", []), C, id); _verbos(o.get("hacer", []), E, id); _texto(o.t, id)
				for x in o.get("hacer", []): _efecto(x, id)
				ok(Tema.ancho(o.t) < 280, id + ": opción demasiado larga: " + o.t)
				if not o.has("si") and not o.has("rasgo"): libre = true
				if o.has("rasgo"): ok(o.rasgo[0] in Ficha.ATRIBUTOS, id + ": rasgo desconocido " + str(o.rasgo)); ok(Tema.ancho(Dialogo.titulo(o)) < 280, id + ": opción demasiado larga con su rasgo: " + o.t)
				if o.has("va"): ok(Catalogo.hay("dialogo", o.va), id + ": no existe " + o.va)
				if o.has("ir"): destinos.append(o.ir)
			ok(not q.has("op") or libre, id + "/" + n + ": podría quedarse sin opciones")
			for t in q.get("t", []): _texto(t, id)
		for x in destinos: ok(d.nodos.has(x), "%s: apunta a «%s», que no existe" % [id, x])
		for n in d.nodos: ok(n in destinos, "%s: nodo «%s» inalcanzable" % [id, n])
	for id in Catalogo.todas("persona"):
		var p: Dictionary = Catalogo.ficha("persona", id)
		ok(Ficha.problemas(p).is_empty(), id + ": " + ", ".join(Ficha.problemas(p)))
		ok(Catalogo.hay("dialogo", p.dialogo), id + ": diálogo")
		for dia in 7 if p.rutina.any(func(b: Dictionary) -> bool: return b.has("dias")) else 1:      # en cada momento de la semana, en un sitio y solo en uno
			var mal := ""
			for h in 48:
				var n := 0
				for b in p.rutina: if Tiempo.entre(b.desde, b.hasta, h * 30) or float(b.hasta) == 24.0: n += 1 if not b.has("dias") or float(dia) in b.dias else 0
				if n != 1: mal = "%s: el día %d a las %.1f está en %d sitios" % [id, dia, h / 2.0, n]
			ok(mal == "", mal)
		for b in p.rutina:
			if b.lugar.begins_with("~"): continue
			if not _mapas_leidos.has(b.lugar): _mapas_leidos[b.lugar] = MapaDatos.de(b.lugar)
			var m: MapaDatos = _mapas_leidos[b.lugar]
			if not b.get("de_paso", false): ok(m.pisable(Vector2i(int(b.casilla[0]), int(b.casilla[1]))), "%s: su sitio %s está ocupado" % [id, b.casilla]); continue
			if b.has("via"):
				var l := MapaVista.puntos(b); var mal := ""; var largo := 0.0
				for k in l.size():
					if not m.pisable(l[k]): mal = "%s: pisa en %s" % [id, l[k]]
					if k: largo += maxf(absi(l[k].x - l[k - 1].x), absi(l[k].y - l[k - 1].y)) + 0.42 * minf(absi(l[k].x - l[k - 1].x), absi(l[k].y - l[k - 1].y))
					if k and not _tramos.has([l[k - 1], l[k]]): _tramos[[l[k - 1], l[k]]] = true; if m.camino(l[k - 1], l[k]).is_empty() and l[k] != l[k - 1]: mal = "%s: no pasa de %s a %s" % [id, l[k - 1], l[k]]
				if largo * MapaVista.PASO > fposmod(float(b.hasta) - float(b.desde), 24.0) * 60 + 1: mal = "%s: no llega a tiempo a %s" % [id, b.hace]
				ok(mal == "", mal); continue
			var e: Array = m.ficha.entradas[b.entra]; var s: Array = m.ficha.entradas[b.sale]
			var c := m.camino(Vector2i(int(e[0]), int(e[1])), Vector2i(int(s[0]), int(s[1])))
			ok(c.size() > 1 and c.size() * 0.27 < fposmod(b.hasta - b.desde, 24.0) * 60, "%s: no llega de %s a %s a tiempo (%d pasos)" % [id, b.entra, b.sale, c.size()])
	for id in Catalogo.todas("suceso"):
		var s: Dictionary = Catalogo.ficha("suceso", id)
		_verbos(s.get("si", []), C, id); ok(Catalogo.hay("dialogo", s.dialogo), id)
	for id in Catalogo.todas("arquetipo"): ok(Tema.ancho(Catalogo.ficha("arquetipo", id).texto) < 290, id + ": texto largo")

func _efecto(x: Dictionary, id: String) -> void:
	if x.has("hebra"): ok(Catalogo.hay("hebra", x.hebra[0]) and _estados(x.hebra[0]).has(x.hebra[1]), "%s: la historia %s no tiene el punto «%s»" % [id, x.hebra[0], x.hebra[1]])
	if x.has("sonido"): ok(ResourceLoader.exists("res://audio/%s.wav" % x.sonido), id + ": sonido " + x.sonido)
	if x.has("ascensor"):
		for p in x.ascensor: ok(Catalogo.hay("mapa", p[1]) and Catalogo.ficha("mapa", p[1]).entradas.has("ascensor"), "el ascensor no para en " + p[1])
	if x.has("viaja"): ok(Catalogo.hay("mapa", x.viaja[0]) and Catalogo.ficha("mapa", x.viaja[0]).entradas.has(x.viaja[1]), id + ": viaje")

var _tramos := {}
func _fachadas(m: MapaDatos, id: String, dibujos: Dictionary) -> void:
	## Ninguna pared puede faltar ni tener agujeros: en primera persona se vería el edificio por dentro.
	var usa := {}
	for e in m.ficha.get("edificios", []):
		for b in e.bajos: for c in 3: for h in 3: usa["bajo/%s/%d/%d/%d" % [b[0], int(b[1]), c, h]] = true
		for k in int(e.modulos): for p in int(e.plantas): var q := Edificios.modulo(e, k, p); for c in 3: for h in 2: usa["fachada/%s/%s/%d/%d/%d" % [e.estilo, q[0], q[1], c, h]] = true
		usa["fachada/%s/cornisa" % e.estilo] = true
	for l in m.ficha.leyenda.values():
		if l.has("bloque") and l.bloque.has("bajos"): for b in l.bloque.bajos: for c in 3: for h in 3: usa["bajo/%s/0/%d/%d" % [b, c, h]] = true
	var im: Image = load("res://art/casillas.png").get_image(); if im.is_compressed(): im.decompress()
	for n in usa:
		ok(dibujos.has(n), "%s: falta la pared %s" % [id, n])
		if not dibujos.has(n): continue
		var q: Array = dibujos[n]; var agujeros := 0
		if (int(q[1]) + 1) * 16 > im.get_height(): agujeros = 256
		else: for y in 16: for x in 16: if im.get_pixel(int(q[0]) * 16 + x, int(q[1]) * 16 + y).a < 0.99: agujeros += 1
		ok(agujeros == 0, "%s: la pared %s tiene %d agujeros" % [id, n, agujeros])

func _mapas() -> void:
	_nueva(); var dibujos: Dictionary = Catalogo.leer_json("res://art/casillas.json")
	for id in Catalogo.todas("mapa"):
		var m := MapaDatos.de(id)
		ok(m.ficha.has("planos") and m.ficha.has("barreras"), id + ": faltan planos o barreras")
		var ini := Vector2i(int(m.ficha.entradas.inicio[0]), int(m.ficha.entradas.inicio[1]))
		for e in m.ficha.entradas.values(): ok(m.pisable(Vector2i(int(e[0]), int(e[1]))), id + ": entrada bloqueada")
		var vistas := {ini: true}; var cola := [ini]
		while cola:
			var c: Vector2i = cola.pop_back()
			for d in Actor.DIR.values():
				var q: Vector2i = c + d
				if m.objeto_en(q).get("cruza", false): q += d                # una verja de la que tienes llave
				if m.pisable(q) and not vistas.has(q): vistas[q] = true; cola.append(q)
		for k in m.ficha.entradas: ok(vistas.has(Vector2i(int(m.ficha.entradas[k][0]), int(m.ficha.entradas[k][1]))), "%s: no se llega a la entrada «%s»" % [id, k])
		var alcance := {}                                # lo que se puede tocar desde donde se puede pisar
		for c in vistas:
			for d in Actor.DIR.values(): alcance[m.objeto_en(c + d).get("nombre", "") + "|" + m.objeto_en(c + d).get("habla", "") + str(m.objeto_en(c + d).get("pasa", ""))] = true
		for o in m.ficha.objetos:
			ok(MapaVista.existe_pieza(o.t), id + ": no hay dibujo de " + o.t)
			if o.has("pasa"):
				ok(Catalogo.hay("mapa", o.pasa[0]) and Catalogo.ficha("mapa", o.pasa[0]).entradas.has(o.pasa[1]), "%s: «%s» no lleva a ningún sitio" % [id, o.nombre])
				ok(alcance.has(o.nombre + "|" + o.get("habla", "") + str(o.pasa)), "%s: no se puede llegar a «%s»" % [id, o.nombre])
			if not o.has("habla"): continue
			ok(Catalogo.hay("dialogo", o.habla), id + ": no existe " + o.habla)
			ok(alcance.has(o.get("nombre", "") + "|" + o.habla + str(o.get("pasa", ""))), "%s: no se puede llegar a «%s»" % [id, o.habla])
		for l in m.ficha.leyenda: ok(m.ficha.leyenda[l].has("suelo"), id + ": letra sin suelo " + l)
		for y in range(m.region.position.y, m.region.end.y, 1 if not m.grande else 3): for x in range(m.region.position.x, m.region.end.x):      # en los grandes, una fila de cada tres
			var n := m.casilla(Vector2i(x, y)); if n != "" and not dibujos.has(n): ok(false, id + ": casilla " + n)
		_fachadas(m, id, dibujos)
	var piso := MapaDatos.de("piso")
	ok(not piso.pisable(Vector2i(17, 13)), "el árbol estorba en Navidad")
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-07", "12:00")
	ok(piso.pisable(Vector2i(17, 13)), "el árbol desaparece después de Reyes")

func _calendario() -> void:
	_nueva()
	ok(Tiempo.fecha_larga() == "viernes, 1 de enero de 2027", "el 1 de enero de 2027 es viernes: " + Tiempo.fecha_larga())
	ok(Tiempo.fecha_corta(Tiempo.de_fecha("2028-02-28") + 1440) == "mar 29 feb", "2028 es bisiesto")
	for c in [["2027-01-01", "08:36", "18:14"], ["2027-06-21", "07:01", "21:46"], ["2027-03-28", "08:11", "20:38"], ["2027-10-31", "07:45", "18:25"]]:
		var base := Tiempo.de_fecha(c[0]); var sale := 0; var pone := 0
		for m in range(1, 1440):
			if Tiempo.es_de_noche(base + m - 1) and not Tiempo.es_de_noche(base + m): sale = m
			if not Tiempo.es_de_noche(base + m - 1) and Tiempo.es_de_noche(base + m): pone = m
		ok(absi(sale - (Tiempo.de_fecha(c[0], c[1]) - base)) <= 8, "%s amanece %s, no %s" % [c[0], Tiempo.hora_texto(sale), c[1]])
		ok(absi(pone - (Tiempo.de_fecha(c[0], c[2]) - base)) <= 8, "%s anochece %s, no %s" % [c[0], Tiempo.hora_texto(pone), c[2]])
	ok(absf(Tiempo.luna(Tiempo.de_fecha("2027-01-22", "13:17")) - 0.5) < 0.03, "luna llena el 22 de enero de 2027: %f" % Tiempo.luna(Tiempo.de_fecha("2027-01-22", "13:17")))
	ok(Tiempo.epoca("navidad", Tiempo.de_fecha("2027-12-31")) and Tiempo.epoca("navidad", Tiempo.de_fecha("2028-01-06", "23:59")) and not Tiempo.epoca("navidad", Tiempo.de_fecha("2027-01-07")), "la Navidad cruza el año y se acaba")
	ok(Tiempo.estacion(Tiempo.de_fecha("2027-07-01")) == "verano" and Tiempo.estacion() == "invierno", "estaciones")
	ok(Tiempo.entre(22, 7, Tiempo.de_fecha("2027-01-01", "03:00")) and not Tiempo.entre(22, 7, Tiempo.de_fecha("2027-01-01", "12:00")), "tramos que cruzan la medianoche")

func _reglas() -> void:
	var p: Dictionary = Catalogo.ficha("reglas", "v20")
	ok(Reglas.evaluar([6, 7, 1, 3], 6, p) == {"exitos": 1, "pifia": false}, "los unos restan")
	ok(Reglas.evaluar([1, 2, 3], 6, p) == {"exitos": 0, "pifia": true}, "pifia")
	ok(Reglas.evaluar([6, 1, 1], 6, p) == {"exitos": 0, "pifia": false}, "no es pifia si hubo éxitos")
	var libre := p.duplicate(); libre.unos_restan = false
	ok(Reglas.evaluar([6, 1, 1], 6, libre).exitos == 1, "el perfil cambia el resultado")
	# 1 dado a dificultad 6: 50 %; 2 dados: éxito neto = 0,25 + 2·0,5·0,4 = 0,65
	var az := RandomNumberGenerator.new(); az.seed = 5
	for caso in [[1, 0.5], [2, 0.65]]:
		var n := 0
		for i in 20000: n += 1 if Reglas.tirada(caso[0], 6, "v20", az).exitos > 0 else 0
		ok(absf(n / 20000.0 - caso[1]) < 0.015, "probabilidad con %d dados: %f" % [caso[0], n / 20000.0])
	_nueva(); var f := Partida.personaje; var m := ModuloCriatura.de("humano"); var t := Tiempo.minuto
	ok(m.voluntad(f, t) == 5 and m.nivel(f, "comer", t) == 1, "empiezas con algo de hambre")
	ok(m.voluntad(f, t + 48 * 60) == 3 and not m.puede_correr(f, t + 48 * 60), "sin comer ni dormir aguantas menos")

func _agenda() -> void:
	_nueva(); var fin := Tiempo.de_fecha("2027-01-02", "03:33")
	ok(not Tiempo.avanzar(48 * 60) and Tiempo.minuto == fin, "los golpes interrumpen el descanso: " + Tiempo.hora_texto())
	ok(Partida.mundo.agenda.is_empty(), "el suceso único no se repite")
	_nueva(); Partida.personaje.lugar = "rellano"
	ok(Tiempo.avanzar(24 * 60) and Partida.mundo.agenda[0][0] == fin + 1440, "si no estás en casa, lo intenta la noche siguiente")
	Partida.personaje.lugar = "piso"
	ok(not Tiempo.avanzar(48 * 60) and Tiempo.minuto == fin + 1440, "y ocurre")
	_nueva(); Partida.mundo.agenda.clear()
	for k in [50, 10, 30, 10, 90]: Tiempo.apuntar(k, "x%d" % k)
	ok(Partida.mundo.agenda.map(func(a: Array) -> int: return a[0]) == [10, 10, 30, 50, 90], "la agenda queda ordenada")

func _guardado() -> void:
	_limpia(); _nueva(8765432109876543210); Partida.azar.randi(); Partida.poner_hecho("prueba", true); Partida.personaje.nombre = "Ñoño Ágil"
	Poblacion.cambiar_relacion("toni", "jugador", "confianza", 7)
	var antes := Partida.exportar(); ok(Guardado.guardar("1"), "guarda"); var siguiente := Partida.azar.randi()
	_nueva(1); var r := Guardado.cargar("1")
	ok(r.ok and r.copia == 0 and r.arreglos.is_empty(), "carga limpia")
	ok(JSON.stringify(Partida.exportar()) == JSON.stringify(antes), "lo cargado es idéntico a lo guardado: %s / %s" % [JSON.stringify(Partida.exportar()), JSON.stringify(antes)])
	ok(Partida.azar.randi() == siguiente, "el azar continúa igual")
	# daños
	Partida.personaje.nombre = "Segunda"; Guardado.guardar("1")
	var ruta := Guardado.ruta("1"); var t := FileAccess.get_file_as_string(ruta)
	_escribe(ruta, t.left(t.length() / 2)); r = Guardado.cargar("1")
	ok(r.ok and r.copia == 1 and Partida.personaje.nombre == "Ñoño Ágil", "archivo cortado: se recupera la copia")
	_escribe(ruta, t.replace("Segunda", "Tercera")); ok(Guardado.cargar("1").copia == 1, "archivo alterado: se detecta por la firma")
	DirAccess.remove_absolute(ruta); ok(Guardado.cargar("1").copia == 1, "archivo borrado: se recupera la copia")
	_escribe(ruta + ".1", "basura"); ok(not Guardado.cargar("1").ok, "sin copias válidas, avisa en vez de romperse")
	for i in 7: Guardado.guardar("2")
	ok(Array(DirAccess.get_files_at(Guardado.carpeta)).filter(func(f: String) -> bool: return f.begins_with("2.")).size() == 4, "las copias rotan sin acumularse")
	# versiones
	_escribe(Guardado.ruta("3"), _con_version(Guardado.VERSION + 1)); ok(not Guardado.cargar("3").ok, "no abre partidas de una versión futura")
	_escribe(Guardado.ruta("3"), _con_version(0)); Guardado.conversores[0] = func(d: Dictionary) -> Dictionary: d.personaje.nombre = "Convertida"; return d
	ok(Guardado.cargar("3").ok and Partida.personaje.nombre == "Convertida", "convierte partidas antiguas"); Guardado.conversores.erase(0)
	# revisión al cargar
	Partida.mundo.agenda = [[1.0, "no_existe"]]; Partida.personaje.lugar = "borrado"; Partida.mundo.personas = {"nadie": {}}
	ok(Partida.revisar().size() == 3 and Partida.personaje.lugar == "piso", "repara referencias a contenido que ya no existe")
	# partidas reales de versiones publicadas
	for f in DirAccess.get_files_at("res://tests/partidas"):
		if not f.ends_with(".wod"): continue
		_escribe(Guardado.ruta("vieja"), FileAccess.get_file_as_string("res://tests/partidas/" + f)); ok(Guardado.cargar("vieja").ok, "abre la partida antigua " + f)
		var donde: Variant = Partida.personaje.casilla; ok(donde == null or MapaDatos.de(Partida.personaje.lugar).pisable(Vector2i(int(donde[0]), int(donde[1]))), "y el personaje aparece en un sitio pisable: " + f)

func _con_version(v: int) -> String:
	var d := JSON.stringify(Partida.exportar())
	return JSON.stringify({"version": v, "firma": d.sha256_text(), "escrito": 1}) + "\n" + d

func _escribe(r: String, t: String) -> void:
	var f := FileAccess.open(r, FileAccess.WRITE); f.store_string(t); f.close()

func _vecinos() -> void:
	_nueva(); var d := "2027-01-01"
	ok(Poblacion.donde("toni", Tiempo.de_fecha(d, "09:00")).lugar == "rellano", "Toñi barre a las nueve")
	ok(Poblacion.donde("toni", Tiempo.de_fecha(d, "02:00")).lugar == "~2_2_cama", "y duerme de madrugada")
	for h in 24: ok(not Poblacion.donde("toni", Tiempo.de_fecha(d) + h * 60).is_empty(), "Toñi siempre está en algún sitio")
	Poblacion.desviar("toni", {"lugar": "piso", "casilla": [13, 15]}, Tiempo.de_fecha(d, "10:00"))
	ok(Poblacion.presentes("piso", Tiempo.de_fecha(d, "09:00")).has("toni") and not Poblacion.presentes("rellano", Tiempo.de_fecha(d, "09:00")).has("toni"), "un suceso la saca de su rutina")
	ok(Poblacion.presentes("rellano", Tiempo.de_fecha(d, "10:15")).has("toni"), "y luego vuelve a ella")
	Poblacion.cambiar("toni", "vivo", false); ok(Poblacion.donde("toni", Tiempo.de_fecha(d, "09:00")).is_empty(), "los muertos no barren")
	Poblacion.cambiar_relacion("toni", "otro", "temor", 250); ok(Poblacion.relacion("toni", "otro", "temor") == 100 and Poblacion.relacion("otro", "toni", "temor") == 0, "las relaciones son entre dos cualesquiera, con sentido y con tope")
	# ciudad entera: 20.000 vecinos
	_nueva(); var gente := {}
	for i in 20000:
		gente["v%d" % i] = {"id": "v%d" % i, "rutina": [{"desde": 8, "hasta": 15, "lugar": "trabajo%d" % (i % 900)}, {"desde": 15, "hasta": 22, "lugar": "calle%d" % (i % 400)}, {"desde": 22, "hasta": 8, "lugar": "casa%d" % (i / 3)}]}
	var real: Dictionary = Catalogo.fichas.persona
	Catalogo.fichas.persona = gente; Poblacion.indexar(gente)
	var t := Time.get_ticks_usec(); var n := 0
	for k in 1000: n += Poblacion.presentes("calle%d" % (k % 400), Tiempo.de_fecha(d, "18:00")).size()
	var us := (Time.get_ticks_usec() - t) / 1000.0
	print("    20.000 vecinos: saber quién hay en una calle (%d personas) cuesta %.3f ms" % [n / 1000, us / 1000.0])
	ok(n == 50000 and us < 2000, "consulta de vecinos demasiado lenta: %.0f µs" % us)
	Catalogo.fichas.persona = real; Poblacion.indexar(real)

func _capas() -> void:
	## La base no puede nombrar a ninguna criatura: cada una vive en splats/.
	var re := RegEx.create_from_string("(?i)vampir|garou|hombre lobo|wraith|changeling|\\bmago\\b|demonio|\"humano\"")
	for c in ["res://core", "res://systems", "res://rules", "res://ui"]:
		for f in _gd(c):
			if f.ends_with("ficha.gd"): continue        # la ficha nueva nace humana
			var m := re.search(FileAccess.get_file_as_string(f)); ok(m == null, "%s nombra una criatura: %s" % [f, m.get_string() if m else ""])

func _gd(c: String) -> Array:
	var r := Array(DirAccess.get_files_at(c)).filter(func(f: String) -> bool: return f.ends_with(".gd")).map(func(f: String) -> String: return c + "/" + f)
	for d in DirAccess.get_directories_at(c): r.append_array(_gd(c + "/" + d))
	return r

func _larga() -> void:
	## Cincuenta años de partida, guardando y cargando cada mes.
	_limpia(); _nueva(77); Partida.poner_hecho("golpes_vividos"); Partida.mundo.agenda.clear()
	Catalogo.fichas.suceso["_diario"] = {"id": "_diario", "si": [], "siempre": true, "repetir_min": 1440}
	Tiempo.apuntar(Tiempo.minuto + 60, "_diario"); var mem := OS.get_static_memory_usage(); var tam := 0
	var t0 := Tiempo.minuto
	for mes in 600:
		for dia in 30:
			Tiempo.avanzar(1440); Ficha.modulo(Partida.personaje).satisfacer(Partida.personaje, "dormir", Tiempo.minuto)
			Poblacion.cambiar_relacion("toni", "jugador", "confianza", 1 if dia % 2 else -1)
		if not Guardado.guardar("larga") or not Guardado.cargar("larga").ok: ok(false, "guardado en el mes %d" % mes); break
		if mes == 0: tam = FileAccess.get_file_as_string(Guardado.ruta("larga")).length()
	var fin := FileAccess.get_file_as_string(Guardado.ruta("larga")).length()
	print("    50 años: %s; el guardado pasa de %d a %d bytes; memoria %+.1f MB" % [Tiempo.fecha_larga(), tam, fin, (OS.get_static_memory_usage() - mem) / 1e6])
	ok(Tiempo.minuto == t0 + 600 * 30 * 1440, "no se pierde ni un minuto"); ok(Partida.mundo.agenda.size() == 1, "la agenda no crece"); ok(fin < tam + 100, "el guardado no crece")
	Catalogo.fichas.suceso.erase("_diario")

# --- conversaciones
const OCULTO := ["vampir", "ghoul", "colmillo", "ghul", "hombre lobo", "licántrop", "mascarada", "elíseo", "cainita", "sire", "espectro", "fantasma", "demonio", "brujería"]
func _frases(d: Dictionary) -> Array:
	var r := []
	for n in d.nodos.values():
		r.append_array(n.get("t", []))
		for o in n.get("op", []): r.append(o.t)
	return r

func _estados(h: String) -> Dictionary:
	## Todos los puntos a los que puede llegar una historia: los que tienen paso y los finales que se nombran.
	var r := {}
	for e in Catalogo.ficha("hebra", h).pasos: r[e] = true; for c in [Catalogo.ficha("hebra", h).pasos[e].get("caduca", [])]: if c: r[c[1]] = true
	for e in FINALES.get(h, []): r[e] = true
	return r
const FINALES := {"lazaro": ["sale", "perdido"], "jessi": ["policia", "devuelta", "guardada"], "hilario": ["acaba"], "conchi": ["amiga"]}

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
			if c.has("hebra"): for x in c.hebra.slice(1): ok(_estados(c.hebra[0]).has(x), id + ": punto «%s»" % x)
		for v in p.t:
			total += 1; ok(not vistos.has(str(v)), id + ": frase repetida " + str(v)); vistos[str(v)] = true
			for f in (v if v is Array else [v]): _texto(f, id); _callado(f, id)
	for id in Catalogo.todas("dialogo"): for f in _frases(Catalogo.ficha("dialogo", id)): _callado(f, id)
	print("   %d frases sueltas de calle" % total)
	# la charla montada con cada persona de la ciudad, a horas y en épocas distintas, es siempre una ficha correcta
	var ids: Array = Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return str(Poblacion.ficha(x).dialogo).begins_with("vecino/") and x != "nadie")
	var tipos := {"propio": ["insulto", "golpe", "paliza"], "vio": ["golpe", "paliza"], "oyo": ["golpe", "paliza"]}
	for n in ids.size():
		Partida.mundo.minuto = Tiempo.de_fecha("2027-01-01") + n * 517 % (365 * 1440); var id: String = ids[n]
		if n % 7 == 0: var f: String = tipos.keys()[n % 3]; var h: String = tipos[f][n % tipos[f].size()]; Charla.memoria = func(_x: String) -> Dictionary: return {"h": h, "f": f}
		else: Charla.memoria = Callable()
		Partida.mundo.relaciones[id + ">jugador"] = {"confianza": n * 37 % 160 - 70}
		_ficha_montada(Charla.montar(id), id)
	Charla.memoria = Callable()
	# lo ocurrido manda sobre lo demás
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-12", "11:00"); Charla.memoria = func(_x: String) -> Dictionary: return {"h": "paliza", "f": "propio"}
	ok(str(Charla.elegir("saludo", ids[0])) in str(Catalogo.ficha("charla", "saludo/paliza_propia").t), "quien recibió una paliza no te saluda como si nada"); Charla.memoria = Callable()
	# hablar todos los días con la misma persona: no se repite el saludo en mucho tiempo, su oficio no cambia y nada crece sin fin
	_nueva(77); var quien: String = ids[40]; var ultimo := {}; var seguidas := 0; var oficios := {}
	for d in 30:
		Partida.mundo.minuto += 1440; var f := Charla.montar(quien); var s := str(f.nodos.hola.t) if f.nodos.has("hola") else ""
		if ultimo.has(s) and d - ultimo[s] < 6: seguidas += 1
		ultimo[s] = d; Charla.anotar(quien)
		if f.nodos.has("oficio"): for v in Catalogo.ficha("charla", "oficio/" + Voces.tipo(quien)).t: if str([v]) == str(f.nodos.oficio.t): oficios[v] = true
	ok(seguidas == 0, "%s repite saludo en menos de seis días (%d veces)" % [quien, seguidas]); ok(oficios.size() <= 1, quien + " cambia de oficio: " + str(oficios.keys()))
	for id in ids: Charla.anotar(id); Charla.elegir("oida", id); Charla.elegir("saludo", id)
	var l: Dictionary = Partida.mundo.charla
	ok(l.gente.size() <= Charla.GENTE and l.dicho.size() <= Charla.RECIENTE, "la memoria de las charlas crece sin límite")
	var antes := JSON.stringify(l); var copia: Dictionary = JSON.parse_string(JSON.stringify(Partida.exportar())); Partida.importar(copia); ok(JSON.stringify(Partida.mundo.charla) == antes, "las charlas no sobreviven al guardado")

func _callado(f: String, id: String) -> void:
	for x in OCULTO: if x in f.to_lower(): ok(false, "%s: nombra lo que nadie sabe («%s»): %s" % [id, x, f])

func _ficha_montada(f: Dictionary, id: String) -> void:
	ok(not f.is_empty(), id + ": no dice nada"); if f.is_empty(): return
	for n in f.nodos:
		var q: Dictionary = f.nodos[n]; ok(q.get("t", []).size() > 0 or q.has("segun") or q.has("prueba") or q.has("op"), "%s: «%s» se queda en blanco a las %s" % [id, n, Tiempo.hora_texto()])
		for o in q.get("op", []):
			ok(o.has("va") or not o.has("ir") or f.nodos.has(o.ir), id + ": opción sin destino " + o.t); ok(Tema.ancho(Dialogo.titulo(o)) < 280, id + ": opción larga " + o.t)
		if q.has("ir"): ok(f.nodos.has(q.ir), id + ": camino roto")

func _hebras() -> void:
	## Cada historia es de una sola persona, se puede recorrer entera y también acaba sola si no haces nada.
	for semilla in [1, 2, 3, 4]:
		_nueva(semilla); Hebras.estado("lazaro"); var de := {}
		for h in Partida.mundo.hebras:
			var p: String = Partida.mundo.hebras[h].p; ok(p != "" and not de.has(p), "historia %s: persona repetida o vacía" % h); de[p] = h
			ok(Hebras.nombre(p) == Catalogo.ficha("hebra", h).nombre and Voces.conducta(p) == Catalogo.ficha("hebra", h).conducta, h + ": nombre o conducta")
	for h in Catalogo.todas("hebra"):
		var f: Dictionary = Catalogo.ficha("hebra", h)
		for p in Catalogo.todas("persona").values(): ok(str(p.nombre) != f.nombre or str(p.get("dialogo", "")).begins_with("personas/") == false and Partida.mundo.hebras[h].p == p.id or p.nombre != f.nombre, "%s: ya hay alguien que se llama %s" % [h, f.nombre])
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
	_nueva(5); Hebras.estado("lazaro"); laz = Partida.mundo.hebras.lazaro.p; ok(Charla.montar(laz).id == "hebra/lazaro/veinte", "Lázaro te aborda"); Hebras.poner("lazaro", "acompanado"); ok(Charla.montar(laz).id.begins_with("charla/"), "y luego te deja en paz unos días")

func _mensajes() -> void:
	for id in Catalogo.todas("mensaje"):
		var m: Dictionary = Catalogo.ficha("mensaje", id); _verbos(m.si, Narrativa.CONDICIONES, id); ok(Catalogo.hay("dialogo", m.dialogo), id + ": diálogo"); ok(Tema.ancho("Mensaje de " + m.de) < 300, id + ": remitente largo")
	_nueva(9); var n := 0
	for h in 24 * 60: Partida.mundo.minuto += 60; if Mensajes.mirar(): n += 1
	ok(n >= 3, "en dos meses llegan mensajes sueltos (%d)" % n); var leidos := 0
	while Mensajes.siguiente(): leidos += 1
	ok(leidos == n, "se leen todos y una sola vez (%d de %d)" % [leidos, n]); ok(Partida.mundo.mensajes.ya.size() <= Catalogo.todas("mensaje").size(), "los mensajes no crecen sin fin")
