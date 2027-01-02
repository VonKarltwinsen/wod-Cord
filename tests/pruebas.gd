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
	for p in ["contenido", "mapas", "ciudad", "calendario", "reglas", "agenda", "guardado", "vecinos", "capas", "larga", "esfuerzo", "cosas", "cuerpos", "sangre", "luces", "trafico", "choques", "quehacer", "gestos", "pelea", "edades", "azulejos", "genios", "obra", "telefono", "soltar"]:
		if OS.get_cmdline_user_args() and not p in OS.get_cmdline_user_args(): continue      # godot ... pruebas.tscn -- cosas
		var t := Time.get_ticks_msec(); var antes := fallos
		if p == "contenido": _nueva()
		call("_" + p)
		print("%-11s %s  (%d ms)" % [p, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	_limpia()
	print("%d comprobaciones, %d fallos" % [hechas, fallos])
	get_tree().quit(1 if fallos else 0)

func _azulejos() -> void:
	## Los suelos se dan de alta al usarse: los mismos siempre, repetidos sin queja, y el agua con sus cuatro fotogramas.
	MapaVista.conjunto(); var s := MapaVista._tiles.get_source(0) as TileSetAtlasSource; var n := 0
	for k: String in MapaVista._idx:
		n += 1; if n % 97 and not k.begins_with("suelo/agua/"): continue
		var a := MapaVista.azulejo(k); ok(a == MapaVista.azulejo(k), k + ": cambia de sitio")
		if k.begins_with("suelo/agua/"): ok(s.get_tile_at_coords(a) != Vector2i(-1, -1), k + ": agua sin azulejo")
		else: ok(s.has_tile(a), k + ": sin azulejo")

func _edades() -> void:
	## No hay menores: ni en la calle ni en las casas de ningún barrio, ni en las familias, ni en los textos. Con quien no se sabe la edad, no se pelea.
	_nueva(); var pe := Pendencia.new(null); var joven := 999; var familias := 0
	for z: Ciudad.Zona in Ciudad.zonas(): if z.mapa: Vida.llega(z.mapa); while not Vida.ponerse_al_dia(): pass
	var t := Vida.c.t; var dia := Tiempo.minuto / 1440; var fichas := {}
	for z: Ciudad.Zona in Ciudad.zonas(): if z.mapa: for id: String in Catalogo.gente(z.mapa): fichas[id] = true
	for id: String in Catalogo.todas("persona"): fichas[id] = true
	for id: String in fichas:
		var e := Vida.edad(id); joven = mini(joven, e); ok(e >= 18 and e < 110 and pe.se_puede(id), "%s tiene %d años" % [id, e]); var i := Vida.n(id)
		for p: int in [t.prog1[i], t.prog2[i]]: if p >= 0: familias += 1; ok(t.edad(p, dia) - e >= 17, "%s tiene un progenitor de %d años" % [id, t.edad(p, dia)])
	print("  %d personas, la más joven de %d años; %d padres y madres" % [fichas.size(), joven, familias]); ok(fichas.size() > 15000 and familias > 300, "la prueba no mira a todo el mundo")
	ok(not pe.se_puede("") and not pe.se_puede("no_existe") and Vida.edad("no_existe") == -1 and Vida.edad("") == -1, "la edad de nadie no se sabe"); pe.free()
	var uno: String = Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return not Poblacion.ficha(x).has("edad"))[0]; t.nace[Vida.n(uno)] = Trato.SIN_EDAD; ok(Vida.edad(uno) == -1, "sin fecha de nacimiento no se inventa ninguna")
	# una partida antigua: pasan a ser mayores sin perder a su familia, y quien los crió sigue sacándoles 18 años
	_nueva(); t = Vida.c.t; var padres := 0; var crios := 0
	for i in t.total():
		if t.prog1[i] < 0 and i % 9: continue
		if t.nace[i] == Trato.SIN_EDAD: continue
		crios += 1; padres += int(t.prog1[i] >= 0) + int(t.prog2[i] >= 0); t.nace[i] = dia - 365 * (3 + i % 15); for p: int in [t.prog1[i], t.prog2[i]]: if p >= 0: t.nace[p] = t.nace[i] - 17 * 365
	var r := t.revisar(Tiempo.minuto, true); var quedan := 0; for i in t.total(): quedan += int(t.prog1[i] >= 0) + int(t.prog2[i] >= 0); if t.nace[i] != Trato.SIN_EDAD: ok(t.edad(i, dia) >= 18, "sigue habiendo un menor")
	ok(crios > 50 and r.size() == 1 and quedan == padres and t.revisar(Tiempo.minuto).is_empty(), "al convertir se rompen familias: %d de %d, %s" % [quedan, padres, r.slice(0, 4)]); _nueva()
	# los textos: ni niños, ni colegios, ni juguetes. Quedan fuera los nombres reales de los comercios
	var mal := RegEx.create_from_string("(?i)\\b(niñ[oa]s?|niñez|infancia|infantil(es)?|chiquill[oa]s?|cr[ií]os?|cole(gio)?s?|institutos?|guarder[ií]as?|adolescentes?|beb[eé]s?|chaval(es|as?)?|nen[ea]s?|menor de edad|muchach[oa]s?|comunión|bautizos?|recreo|embarazad[ao]s?)\\b"); var textos := 0
	for dir in ["charlas", "dialogos", "dialogos/hebras", "hebras", "mensajes", "noticias", "tele", "webs", "objetos", "sucesos", "arquetipos"]:
		for f in DirAccess.get_files_at("res://content/" + dir):
			if not f.ends_with(".json"): continue
			for l in FileAccess.get_file_as_string("res://content/%s/%s" % [dir, f]).split("\n"): textos += 1; var m := mal.search(l); ok(m == null or m.get_string() in ["bebe"], "%s/%s habla de «%s»" % [dir, f, m.get_string() if m else ""])
	ok(textos > 300, "no se leen los textos: %d" % textos)

func _genios() -> void:
	## Cómo se toma cada uno una pelea: siempre algo que el juego sepa hacer, siempre igual para la misma persona, y con sentido.
	_nueva(); var sale := {}; var ve := {}
	for id: String in Catalogo.todas("persona"):
		var f := Cuerpos.ficha(id); var g := Temperamento.de(f, Voces.conducta(id), Voces.tipo(id)); ok(g == Temperamento.de(f, Voces.conducta(id), Voces.tipo(id)) and int(g.temple) in range(1, 6) and int(g.genio) in range(1, 6), id + ": carácter imposible %s" % g)
		f.merge(g, true)
		for k in 4:
			var q := Temperamento.ante(f, k % 2 == 1, k > 1, Voces.tipo(id), k / 3.0); var c := k % 2; ok(q in ["pelea", "huye", "suplica"], id + " no sabe qué hacer: " + q)
			if k < 2: sale[[q, c]] = int(sale.get([q, c], 0)) + 1
			for lazo in ["", "suyo", "tuyo"]: var t := Temperamento.testigo(f, lazo, c == 1, Voces.tipo(id), k / 3.0); ve[t] = true; ok(t in ["para", "defiende", "grita", "llama", "huye", "graba", "mira"], id + " mira y no sabe qué hacer: " + t)
	ok(int(sale.get(["pelea", 0], 0)) > int(sale.get(["pelea", 1], 0)), "con una navaja delante planta cara menos gente: %s" % sale); ok(ve.size() >= 6, "los testigos hacen de todo: %s" % [ve.keys()])
	for mala: Variant in [7, "x", [], {}, {"casilla": [1, 2]}, {"casilla": ["a", 2], "cuando": 5, "lugar": "manzana"}, {"casilla": [1, 2], "cuando": "ya", "lugar": "manzana"}, {"casilla": [1, 2], "cuando": 1e12, "lugar": "manzana"}, {"casilla": [1, 2], "cuando": Tiempo.minuto, "lugar": null}]:
		var m: Dictionary = Partida.mundo.duplicate(true); m.patrulla = mala; ok(not Repaso.mundo(m).is_empty() and not m.has("patrulla"), "patrulla imposible que se queda: %s" % [mala])
	var bien: Dictionary = Partida.mundo.duplicate(true); bien.patrulla = {"cuando": Tiempo.minuto + 9, "lugar": "manzana", "casilla": [100, 34], "grave": false}; Repaso.mundo(bien); ok(bien.has("patrulla"), "la patrulla que viene de camino sigue viniendo al cargar")

func _obra() -> void:
	## Los dibujos finos, su relieve y las obras hechas a mano: que todo lo que se nombra exista y quepa.
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/finas.json")); var im := (load("res://art/finas.png") as Texture2D).get_size(); var casas := {}
	for n: String in f.casillas: var c: Array = f.casillas[n]; ok((c[0] + 1) * 32 <= im.x and (c[1] + 1) * 32 <= im.y, "fina fuera de la hoja: " + n); casas[n.get_slice("/", 0) + "/" + n.get_slice("/", 1)] = true
	for n: String in f.huecos:
		for h: Array in f.huecos[n]: ok(h.size() >= 5 and h[2] > 0 and h[3] > 0 and absf(h[4]) < 1.2, "%s: hueco imposible %s" % [n, h])
	for m: String in Catalogo.todas("mapa"):
		for r: Dictionary in Catalogo.ficha("mapa", m).get("reflejos", []): var rf := Reflejo3D.de(r); ok(rf.tam.x > 0.1 and rf.tam.y > 0.1 and rf.tam.x < 20.0, m + ": espejo imposible"); rf.free()
	var toscas: Dictionary = Catalogo.leer_json("res://art/casillas.json"); var finos := {}
	for e: Dictionary in Catalogo.ficha("mapa", "manzana").edificios:      # los bajos de la calle de casa llevan dibujo fino; los de enfrente, al menos el normal
		for b: Array in e.get("bajos", []):
			if b[0]: finos[str(b[0])] = casas.has("bajo/" + str(b[0])); ok(finos[str(b[0])] or toscas.has("bajo/%s/0/0/0" % b[0]), "bajo sin dibujo: %s" % b[0])
	ok(finos.values().count(true) >= 50, "bajos con dibujo fino: %d" % finos.values().count(true))
	# del portal se sale por sus cuatro puertas, y de la bajada por las dos
	var p := MapaDatos.de("portal"); var s: Array = p.ficha.entradas.inicio; for q: String in p.ficha.entradas: var e: Array = p.ficha.entradas[q]; ok(p.pisable(Vector2i(int(e[0]), int(e[1]))) and (q == "inicio" or not p.camino(Vector2i(int(s[0]), int(s[1])), Vector2i(int(e[0]), int(e[1]))).is_empty() or [e[0], e[1]] == [s[0], s[1]]), "portal: no se llega a " + q)
	ok(p.ficha.objetos.filter(func(o: Dictionary) -> bool: return o.has("pasa")).size() == 4, "al portal le falta una puerta"); ok(Catalogo.ficha("mapa", "bajada").objetos.filter(func(o: Dictionary) -> bool: return o.has("pasa")).size() == 2, "a la bajada le falta una puerta")

func _telefono() -> void:
	## Lo que el móvil guarda en la partida: tiene tope, y si viene roto no rompe nada.
	_nueva(); for a: Array in Movil.APPS: ok(a[0] in Movil.ICONOS or (str(a[0]).begins_with("w:") and Catalogo.hay("web", a[0].substr(2))), "app sin icono: " + a[0]); ok(Tema.ancho(a[1]) <= 56, "no cabe el nombre de " + a[1])
	for n in 40: for k in 20: Chats.anota("m:%d" % n, "Número %d" % n, "Tú" if k % 2 else "otro", "línea %d" % k); Partida.mundo.minuto += 1
	ok(Partida.mundo.guasa.size() == Chats.HILOS and Chats.hablados()[0].k == "m:39" and Chats.hablado("m:39").l.size() == Chats.RENGLONES and Chats.hablado("m:39").l[-1][1] == "línea 19" and Chats.hablado("m:0").is_empty(), "las conversaciones crecen sin fin o se va la que no es")
	var im := Image.create(90, 120, false, Image.FORMAT_RGB8); for k in Fotos.TOPE + 5: Partida.mundo.minuto += 1; Fotos.guarda(im.duplicate())
	ok(Fotos.libro().size() == Fotos.TOPE and Fotos.dibujo(Fotos.libro()[0]) != null and Chats.revisar().is_empty() and Fotos.revisar().is_empty(), "lo bueno se queda como está")
	var copia: Dictionary = JSON.parse_string(JSON.stringify(Partida.exportar())); Partida.importar(copia); ok(Fotos.libro().size() == Fotos.TOPE and Fotos.ultima() != null, "las fotos no vuelven al cargar")
	Partida.mundo.fotos = [3, {"m": 1, "s": "x", "j": "basura"}, {"m": "ayer", "s": "x", "j": "/9j/"}, {"m": 1, "s": "x", "j": "/9j/rota"}]; ok(Fotos.revisar().size() == 3 and Fotos.dibujo(Fotos.libro()[0]) == null, "fotos rotas: %s" % [Fotos.libro()]); Partida.mundo.fotos = {"a": 1}; Fotos.revisar(); ok(Fotos.libro().is_empty() and Fotos.ultima() == null, "fotos ilegibles")
	Partida.mundo.guasa = {"a": 1, "b": {"n": "B", "m": 1, "l": [["Tú"]]}, "c": {"n": "C", "m": 2, "l": [["Tú", "hola"]]}}; Chats.revisar(); ok(Partida.mundo.guasa.keys() == ["c"] and Chats.hablados().size() == 1, "conversaciones rotas: %s" % [Partida.mundo.guasa]); Partida.mundo.guasa = [1]; Chats.revisar(); ok(Chats.hablados().is_empty(), "y del todo ilegibles")
	Partida.mundo.mensajes = {"ya": [], "sin": ["no_existe", "chat/nadie", "comunidad_1"]}; ok(Mensajes.pendientes().size() == 1 and Mensajes.lee("comunidad_1") == "mensaje/comunidad_1" and Mensajes.lee("comunidad_1") == "" and Mensajes.lee("chat/nadie") == "", "mensajes de nadie")
	for v: Vector2 in [Vector2(320, 180), Vector2(640, 360), Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3440, 1440), Vector2(3840, 2160)]: var z := Movil.aumento(v); ok(z >= 1.0 and is_equal_approx(z, roundf(z)) and (v.y < 400 or (Movil.CRISTAL.y + 12) * z <= v.y), "el móvil no cabe en %s" % v)
	var te := TecladoMovil.new(); var az := RandomNumberGenerator.new(); az.seed = 3
	for _n in 3000: te.mueve([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT][az.randi() % 4]); if az.randf() < 0.3: te.pulsa(["actuar", "correr", "vista"][az.randi() % 3])
	ok(te.texto.length() <= TecladoMovil.TOPE, "el teclado se pasa"); _nueva()

func _soltar() -> void:
	## Nada se queda en memoria cuando ya nadie lo usa (la prueba larga, con el juego entero: tests/memoria.sh).
	var w: Array[WeakRef] = []
	for id in ["piso", "manzana"]: var o := Constructor3D.new(MapaDatos.de(id), Rect2i(64, 0, 32, 32) if id == "manzana" else Rect2i()); o.obra_fija(); w.append(weakref(o)); o = null
	for k in w.size(): ok(w[k].get_ref() == null, "el constructor 3D n.º %d no se borra" % k)
	var p := Persona3D.de({"pelo": "largo", "extras": ["gafas"]}); var q := Persona3D.de({"pelo": "largo", "extras": ["gafas"]}); ok(p.mesh == q.mesh and p.material_override == q.material_override, "dos personas iguales no comparten malla")
	var malla: WeakRef = weakref(p.mesh); p.free(); q.free(); ok(malla.get_ref() == null, "la malla de quien ya no está no se borra")
	for n in 700: Persona3D._guarda(Persona3D._mats, "prueba%d" % n, RefCounted.new())
	ok(Persona3D._mats.size() <= 601, "el ropero crece sin límite: %d" % Persona3D._mats.size()); Persona3D._mats.clear()

func _cosas() -> void:
	## Lo que se lleva encima: nada se pierde, nada se duplica, nada cabe donde no cabe, se pulse lo que se pulse.
	var dib: Dictionary = Catalogo.leer_json("res://art/objetos/cosas.json"); var ropa := Catalogo.todas("objeto").keys().filter(func(o: String) -> bool: return Catalogo.ficha("objeto", o).clase == "ropa")
	for id in Catalogo.todas("objeto"):
		var f: Dictionary = Catalogo.ficha("objeto", id); ok(dib.has(id), id + ": sin dibujo (tools/objetos.py)"); ok(float(f.peso) >= 0 and float(f.bulto) >= 0 and int(f.tam) in [0, 1, 2, 3, 4], id + ": medidas imposibles"); _texto(f.nombre + f.get("texto", "") + f.get("uso", {}).get("dice", ""), id)
		if f.has("arma"): ok(Catalogo.hay("arma", f.arma), id + ": arma desconocida")
		if f.has("uso"): _verbos(f.uso.get("efectos", []), Narrativa.EFECTOS, id); ok(not f.uso.has("deja") or Catalogo.hay("objeto", f.uso.deja), id + ": deja algo que no existe")
		if f.clase == "ropa": ok(f.donde in Equipo.PARTES, id + ": no se sabe dónde va")
	for id in Catalogo.todas("mueble"): for h in Catalogo.ficha("mueble", id).hay: ok(Catalogo.hay("objeto", h[0]) and h[1] <= 1.0 and h[2] <= h[3], "mueble %s: %s" % [id, h])
	_nueva(); var p := Partida.personaje; ok(Equipo.repasa(p.cosas.duplicate(true)).is_empty(), "se empieza con cosas donde no caben: %s" % str(Equipo.repasa(p.cosas.duplicate(true)))); ok(p.cosas.manos.is_empty() and Equipo.busca(p.cosas, "llaves") and Equipo.busca(p.cosas, "billetes") and Equipo.busca(p.cosas, "dni"), "no se empieza con lo de todos los días")
	# todos los vecinos llevan ropa de verdad que se ve igual que su dibujo
	var n := 0
	for id in Catalogo.todas("persona"):
		n += 1
		if n % 7: continue
		var c := Objetos.de(id); var e := Persona3D.entero(Poblacion.ficha(id).aspecto); var a := Persona3D.entero(Equipo.aspecto(Poblacion.ficha(id).aspecto, c)); ok(Equipo.repasa(c.duplicate(true)).is_empty() and c.manos.is_empty() and Equipo.busca(c, "billetes"), id + ": lleva cosas donde no caben")
		ok(a.torso == e.torso and a.pies == e.pies and a.extras.size() == e.extras.size() and a.camisa == e.camisa and (a.piernas == e.piernas or e.piernas == "medias") and str(Objetos.de(id)) == str(c), id + ": al vestirlo cambia de aspecto")
	ok(Partida.mundo.personas.is_empty() and Partida.mundo.cosas.is_empty(), "mirar a la gente o los muebles ocupa sitio en la partida")
	# aporreo: órdenes al azar durante mucho rato, con muebles, suelo y otra persona delante
	var az := RandomNumberGenerator.new(); az.seed = 77; var d := MapaDatos.de("piso"); var muebles: Array = d.ficha.objetos.filter(func(o: Dictionary) -> bool: return Objetos.mueble(o) != "")
	ok(muebles.size() >= 10, "pocos muebles que abrir en casa: %d" % muebles.size())
	for v in 24:
		_nueva(1000 + v); p = Partida.personaje; var c := Vector2i(13, 16); var t := Trasiego.new(p.cosas, "piso", c); var id := "toni"
		if v % 3 == 0: t.con_mueble(muebles[v % muebles.size()])
		elif v % 3 == 1: t.con_persona(id)
		if v % 4 == 0: for o in ["mochila", "bajo", "caja_carton", "bolsa", "cerveza", "manta", ropa[v % ropa.size()]]: Objetos.deja("piso", c, Equipo.nuevo(o))
		if v % 5 == 0: p.cosas.puesto.clear()
		var antes := _recuento(t); var come := 0; var mal := ""
		for _k in 150:
			var fs: Array = (t.mias() if az.randf() < 0.5 else t.suyas()).filter(func(q: Dictionary) -> bool: return q.has("c")); if fs.is_empty(): continue
			var f: Dictionary = fs[az.randi() % fs.size()]; var o := t.ordenes(f); var b: String = o.keys()[az.randi() % o.size()]; var deja: int = int(Equipo.clase(f.c).get("uso", {}).has("deja")); var venda: bool = o[b][0] == "Vendarte"
			var gasta: bool = o[b][0] in ["Comer", "Beber", "Tomar"]; t.explica(f); var dijo: String = o[b][1].call(); if gasta: come += 1 - deja
			if o[b][0] == "Hacer tiras" and not dijo.begins_with("Antes"): come -= 3      # de una prenda, cuatro tiras
			var ahora := _recuento(t); var r := Equipo.repasa(p.cosas.duplicate(true)); var so := Equipo.sitios(p.cosas)
			if ahora != antes - come: mal = "tras «%s» de %s había %d cosas y hay %d" % [o[b][0], f.c.o, antes - come, ahora]
			elif r.size(): mal = "tras «%s» de %s: %s" % [o[b][0], f.c.o, r]
			elif so.any(func(s: Equipo.Sitio) -> bool: return Equipo.ocupado(s.lista) > s.cabe + 0.001): mal = "tras «%s» de %s, un bolsillo está a reventar" % [o[b][0], f.c.o]
			if mal: break
		ok(mal == "", "trasiego %d: %s" % [v, mal]); Persona3D.entero(Equipo.aspecto(p.aspecto, p.cosas))
		if v % 8 == 0:                                      # y todo eso sobrevive a guardar y cargar
			var tengo := Equipo.cuenta(p.cosas); var suelo := str(Objetos.del_mapa("piso").size()); ok(Guardado.guardar("cosas"), "no guarda"); var c2 := Guardado.cargar("cosas"); ok(c2.ok and c2.arreglos.is_empty() and Equipo.cuenta(Partida.personaje.cosas) == tengo and str(Objetos.del_mapa("piso").size()) == suelo, "al cargar faltan cosas: %s" % str(c2))
	# fichas rotas a propósito: se arreglan sin romper nada
	for roto in [null, [], {"puesto": [], "manos": 3}, {"puesto": {"pies": {"o": "mochila"}, "x": 4}, "manos": [{"o": "nada"}, {"o": "bajo"}, {"o": "bajo"}, {"o": "cartera", "g": [[{"o": "bajo"}, {"o": "billetes", "n": -5}]]}]}]:
		var q: Variant = roto; ok(Equipo.repasa(q).size() > 0, "no nota unas cosas imposibles"); if q is Dictionary: ok(Equipo.repasa(q).is_empty(), "sigue roto tras arreglarlo")
	# la calle se recoge sola y no crece sin límite; tu casa, no
	_nueva(); for k in 900: Objetos.deja("manzana", Vector2i(60 + k % 60, 30 + k / 60), Equipo.nuevo("lata_vacia"))
	ok(Partida.mundo.cosas.size() <= Objetos.TOPE, "la calle acumula %d sitios" % Partida.mundo.cosas.size()); Objetos.deja("piso", Vector2i(13, 16), Equipo.nuevo("libro")); Partida.mundo.minuto += 3 * 1440; Objetos.limpia(); ok(Objetos.del_mapa("manzana").is_empty() and Objetos.del_mapa("piso").size() == 1, "ni se barre la calle ni se respeta tu casa: %d y %d" % [Objetos.del_mapa("manzana").size(), Objetos.del_mapa("piso").size()])
	ok(Equipo.lastre(Partida.personaje) == 0.0, "la ropa de diario ya pesa demasiado"); Partida.personaje.cosas.manos = [Equipo.nuevo("bajo")]; ok(Equipo.lastre(Partida.personaje) < 0.5, "con el bajo no se puede ni andar"); _nueva()

func _sangre() -> void:
	## Sangrar, notarlo, vendarse, caer y volver en sí. Nada de números para quien juega, y nadie se queda a medias entre vivo y muerto.
	var r := Sintomas.reglas(); for k: String in r.orden: ok(r[k].nombres.size() == 4 and r[k].dice.size() == 4, "síntoma a medias: " + k); for t: String in r[k].nombres + r[k].dice: _texto(t, "síntoma " + k); ok(not t.to_lower().contains("punto"), "un síntoma con números: " + t)
	_nueva(); var p := Partida.personaje; var t0 := Tiempo.minuto; ok(Sintomas.de(p).is_empty(), "se empieza con algo malo")
	# un tajo: se nota la sangre antes que la palidez, y sin tocarlo va a peor
	Salud.recibir(p, "letal", 22.0, t0); var antes := Sintomas.nivel(p, "sangra"); ok(antes >= 1 and Sintomas.nivel(p, "palidez") == 0, "un tajo no se nota como debe: %s" % [Sintomas.de(p)])
	p.salud.sangra = 0.3; Salud.al_dia(p, t0 + 8); ok(Sintomas.nivel(p, "palidez") >= 1, "sangrando mucho no se pone pálido"); var falta: float = p.salud.falta
	for n in [0.3, 0.1, 0.05, 0.01]: p.salud.sangra = n; for s: Array in Sintomas.de(p): ok(Sintomas.nombre(s) != "" and Sintomas.dice(s) != "" and s[1] in [1, 2, 3, 4], "síntoma imposible")
	# vendas: las buenas cortan; un trapo, a medias; sin sangrar no se gastan
	for c: Array in [["vendas", 0.0], ["tiras", 0.35]]:
		p.salud.sangra = 0.2; p.cosas.manos = [Equipo.nuevo(c[0])]; var tr := Trasiego.new(p.cosas, "piso", Vector2i(13, 16)); var fila: Dictionary = tr.mias().filter(func(x: Dictionary) -> bool: return x.has("c") and x.c.o == c[0])[0]
		tr.usa(fila); ok(is_equal_approx(p.salud.sangra, 0.2 * c[1]) and not Equipo.busca(p.cosas, c[0]), "%s: no venda bien (%s)" % [c[0], p.salud.sangra]); ok(is_equal_approx(p.salud.falta, falta), "vendarse no devuelve la sangre")
		p.salud.sangra = 0.0; p.cosas.manos = [Equipo.nuevo(c[0])]; fila = tr.mias().filter(func(x: Dictionary) -> bool: return x.has("c") and x.c.o == c[0])[0]; tr.usa(fila); ok(Equipo.busca(p.cosas, c[0]), "gasta vendas sin sangrar")
	p.cosas.manos = [Equipo.nuevo("camiseta")]; var tt := Trasiego.new(p.cosas, "piso", Vector2i(13, 16)); var fc: Dictionary = tt.mias().filter(func(x: Dictionary) -> bool: return x.has("c") and x.c.o == "camiseta" and not x.has("p"))[0]
	ok(tt.ordenes(fc).get("movil", [""])[0] == "Hacer tiras", "una camiseta no se puede romper: %s" % [tt.ordenes(fc).keys()]); tt.usa(fc); ok(Equipo.cuenta(p.cosas).get("tiras", 0) == 4 and Equipo.repasa(p.cosas.duplicate(true)).is_empty(), "de una camiseta no salen cuatro tiras")
	# caer: se vuelve en sí o se muere, pero siempre se acaba, y en pie
	var vistas := {}; var az := RandomNumberGenerator.new(); az.seed = 9
	_nueva(); p = Partida.personaje
	for v in 240:
		p.erase("salud"); p.vivo = true; p.lugar = ["piso", "manzana", "portal", "cocheras"][v % 4]; t0 = Tiempo.minuto; var k := 0
		while p.vivo and Salud.nivel(p) < 7 and k < 60: k += 1; Salud.recibir(p, ["contundente", "letal"][int(az.randf() < [0.0, 0.3, 1.0][v % 3])], az.randf_range(4, 30), Tiempo.minuto)
		if v % 8 == 4: p.vivo = true; p.salud = Salud.SANO.duplicate(); p.salud.merge({"letal": 22, "falta": 5.0 + az.randf(), "fecha": Tiempo.minuto, "pulso": Tiempo.minuto}, true)      # en casa, de la sangre perdida y nada más
		if not p.vivo: continue
		var e: String = await MiCuerpo.vuelve(); vistas[e if p.vivo else "muere"] = vistas.get(e if p.vivo else "muere", 0) + 1
		ok(not p.vivo or (Salud.nivel(p) < 7 and Catalogo.hay("dialogo", e)), "vuelve en sí sin poder tenerse: %s" % [p.get("salud")]); ok(Tiempo.minuto > t0 and Tiempo.minuto - t0 < 30 * 1440, "pasa un tiempo imposible"); ok(Salud.problemas(p).is_empty(), "queda con heridas imposibles: %s" % [Salud.problemas(p)])
	for e in ["escena/suelo", "escena/suelo_casa", "escena/hospital", "muere"]: ok(vistas.get(e, 0) > 0, "al caer nunca pasa «%s»: %s" % [e, vistas])
	print("            al caer: ", vistas); _nueva()

func _cuerpos() -> void:
	## Heridos, sin sentido y muertos: nadie anda estando muerto, nadie se queda tendido para siempre y nadie revive.
	_nueva(); var ids: Array = Catalogo.todas("persona").keys(); var az := RandomNumberGenerator.new(); az.seed = 5; var mapas := ["manzana", "portal", "piso", "cocheras"]; var muertos := {}
	for v in 400:
		var id: String = ids[az.randi() % ids.size()]; var f := Cuerpos.ficha(id); var antes := Cuerpos.estado(id)
		if f.vivo: Salud.recibir(f, ["contundente", "letal"][az.randi() % 2], az.randf_range(4, 90), Tiempo.minuto); Cuerpos.apunta(f, mapas[az.randi() % 4], Vector2i(az.randi_range(2, 30), az.randi_range(5, 20)))
		if az.randf() < 0.1: Cuerpos.tumba(id, "manzana", Vector2i(20, 20), "abajo", az.randi_range(-5, 400))
		if az.randf() < 0.05: Cuerpos.mata(id, "portal", Vector2i(5, 5))
		if az.randf() < 0.1: Cuerpos.despierta(id)
		if antes == "muerto": ok(Cuerpos.estado(id) == "muerto", id + " ha revivido")
		if v % 4 == 0: var a := Tiempo.minuto; Partida.mundo.minuto += az.randi_range(1, 300); Cuerpos._minuto(a, Tiempo.minuto)
		for x in Partida.mundo.personas: if Cuerpos.estado(x) == "muerto": muertos[x] = true
		for x in muertos: if Cuerpos.estado(x) != "muerto" or not Poblacion.donde(x, Tiempo.minuto).is_empty() or not Poblacion.donde(x, Tiempo.minuto + 900).is_empty(): ok(false, x + ": un muerto con rutina"); muertos.erase(x); break
		ok(Cuerpos.revisar().is_empty(), "estado imposible tras %d golpes" % v)
	ok(muertos.size() > 20, "en 400 palizas casi nadie muere: %d" % muertos.size())
	for _k in 40: var a := Tiempo.minuto; Partida.mundo.minuto += 1440; Cuerpos._minuto(a, Tiempo.minuto)
	for m in mapas: for id in Cuerpos.tendidos(m): ok(m == "piso" and Cuerpos.estado(id) == "muerto", "%s sigue tendido en %s al cabo de un mes" % [id, m])
	var g: int = Partida.mundo.personas.size(); ok(Guardado.guardar("cuerpos"), "no guarda"); var c := Guardado.cargar("cuerpos"); ok(c.ok and c.arreglos.is_empty() and Partida.mundo.personas.size() == g and muertos.keys().all(func(x: String) -> bool: return Cuerpos.estado(x) == "muerto"), "al cargar, alguien ha cambiado: %s" % c)
	_nueva(); Cuerpos.tumba("toni", "portal", Vector2i(5, 5), "abajo", 20); var t := Trasiego.new(Partida.personaje.cosas, "portal", Vector2i(5, 6)).con_persona("toni"); var h := t.suyas().filter(func(q: Dictionary) -> bool: return q.has("c") and q.has("p") and q.c.o == "jersey"); ok(h.size() == 1, "no se ve su jersey")
	if h: t.coge(h[0]); ok(Objetos.aspecto("toni").torso == "camisa" and Equipo.busca(Partida.personaje.cosas, "jersey"), "se le quita el jersey y no se nota")
	_nueva()

func _luces() -> void:
	## Interruptores, temporizadores y claridad: nada se queda encendido para siempre ni crece, y lo que se ve coincide con lo que se cuenta.
	_nueva(); var n0: int = Partida.mundo.hechos.size()
	for id: String in Catalogo.todas("circuito"):
		var f := Catalogo.ficha("circuito", id); ok(not f.has("general") or Catalogo.hay("circuito", str(f.general)), id + ": cuadro general"); ok(f.get("vatios", 0) > 0 and str(f.nombre) != "", id + ": ficha completa")
		var antes := Luces.encendida(id); Luces.pulsa(id)
		if f.has("dura"):
			ok(not antes and Luces.encendida(id), id + ": se enciende"); Partida.mundo.minuto += int(f.dura) - 1; ok(Luces.encendida(id), id + ": aguanta"); Partida.mundo.minuto += 1; ok(not Luces.encendida(id), id + ": y se apaga sola")
			Luces._minuto(0, Tiempo.minuto); ok(Partida.hecho("luz:" + id) == null, id + ": no deja rastro"); Partida.poner_hecho("luz:" + id, 1.0e12); ok(not Luces.encendida(id), id + ": un minuto imposible no la deja encendida"); Partida.poner_hecho("luz:" + id, null)
		else: ok(Luces.encendida(id) != antes, id + ": cambia"); Luces.pulsa(id); ok(Luces.encendida(id) == antes, id + ": y vuelve")
	ok(Partida.mundo.hechos.size() <= n0 + Catalogo.todas("circuito").size(), "los interruptores no llenan la partida")
	if not Luces.encendida("piso:salon"): Luces.pulsa("piso:salon")
	Luces.pulsa("piso:general"); ok(not Luces.encendida("piso:salon") and Luces.dada("piso:salon") and Luces.vatios() == 0.0, "sin corriente no luce nada, aunque esté dado"); Luces.pulsa("piso:general"); ok(Luces.encendida("piso:salon"), "y al darla, vuelve lo que estaba dado")
	var k := Luces.kwh(); Partida.mundo.minuto += 600; var w := Luces.vatios(); ok(absf(Luces.kwh() - k - w / 100.0) < 0.001, "diez horas de %d vatios: %.3f kWh" % [w, Luces.kwh() - k])
	Luces.pulsa("un:disparate"); ok(Luces.encendida("un:disparate"), "un circuito que no existe no apaga nada")
	# en los mapas: todo interruptor manda sobre alguna luz, toda luz tiene interruptor y se llega a él
	for m: String in Catalogo.todas("mapa"):
		var d := MapaDatos.de(m); var tiene := {}; var manda := {}
		for l: Dictionary in d.ficha.get("luces", []): for c: Dictionary in l.get("si", []): if c.has("luz"): tiene[c.luz] = true; ok(Catalogo.hay("circuito", str(c.luz)), m + ": circuito " + str(c.luz))
		for o: Dictionary in d.ficha.objetos:
			if o.has("luz"):
				manda[o.luz] = true; var t: Array = o.toca; var llega := false
				for dx in range(-1, int(t[2]) + 1): for dy in range(-1, int(t[3]) + 1): if (dx in [-1, int(t[2])]) != (dy in [-1, int(t[3])]) and d.pisable(Vector2i(int(t[0]) + dx, int(t[1]) + dy)): llega = true
				ok(llega, "%s: se llega al interruptor de %s" % [m, o.luz]); ok(d.objeto_en(Vector2i(int(t[0]), int(t[1]))).get("luz", "") == o.luz, "%s: y es él quien responde (%s)" % [m, o.luz])
		for c: String in tiene: ok(manda.has(c) or c.ends_with(":general"), "%s: %s tiene interruptor" % [m, c])
	# claridad
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-09", "01:00"); Partida.mundo.agenda.clear(); var p := MapaDatos.de("piso"); var c := Vector2i(21, 24)
	if Luces.encendida("piso:bano"): Luces.pulsa("piso:bano")
	var a := Luces.claridad(p, c); Luces.pulsa("piso:bano"); var b := Luces.claridad(p, c); ok(a < 0.15 and b > 0.5, "el baño, a oscuras %.2f y con luz %.2f" % [a, b])
	var q := MapaDatos.de("manzana"); Partida.mundo.minuto = Tiempo.de_fecha("2027-01-09", "14:00"); var de_dia := Luces.claridad(q, Vector2i(100, 33)); Partida.mundo.minuto = Tiempo.de_fecha("2027-01-09", "01:00"); var de_noche := Luces.claridad(q, Vector2i(100, 33)); ok(de_dia > 0.6 and de_noche < de_dia, "en la calle, de día %.2f y de noche %.2f" % [de_dia, de_noche])
	var t0 := Time.get_ticks_usec(); for i in 200: Luces.claridad(q, Vector2i(60 + i % 50, 33)); ok(Time.get_ticks_usec() - t0 < 200 * 1500, "medir la claridad cuesta %d µs" % ((Time.get_ticks_usec() - t0) / 200))

func _gestos() -> void:
	## Toda acción tiene su gesto: nada cambia en el mundo sin que alguien mueva las manos.
	var poses := {}
	for q in ["el", "ella"]: poses[q] = Catalogo.leer_json("res://art/gente3d/%s.json" % q).anim
	for id: String in Catalogo.todas("gesto"):
		var f := Catalogo.ficha("gesto", id); for q in poses: ok(poses[q].has(f.pose), "%s: la pose %s existe para %s" % [id, f.pose, q])
		ok(f.ida > 0.05 and f.ida <= 1.0 and f.vuelta > 0.05 and f.vuelta <= 1.0 and f.para <= 1.5, id + ": es corto"); ok(not f.has("cosa") or Catalogo.hay("objeto", str(f.cosa)), id + ": lo que lleva en la mano existe")
		var a := Gestos.Accion.new(id); var n := 0; var antes := 0.0
		while not a.acaba and n < 400: a.avanza(1.0 / 60.0); n += 1; ok(a.k() >= 0.0 and a.k() <= 1.0 and absf(a.k() - antes) < 0.2, id + ": sin saltos") if n % 3 == 0 else null; antes = a.k(); if n == 200: a.suelta()
		ok(a.acaba and a.llega, id + ": llega y acaba"); var b := Gestos.Accion.new(id); b.avanza(0.01); b.suelta(); b.suelta(); b.avanza(5.0); ok(b.acaba and not b.llega, id + ": cortado a tiempo, no llega")
	for id: String in Catalogo.todas("uso"): var u := Catalogo.ficha("uso", id); ok(u.get("gesto", "") == "" or Catalogo.hay("gesto", str(u.gesto)), id + ": su gesto existe"); ok(float(u.get("alto", 1.0)) < 2.1 and float(u.get("registra", 1.0)) < 2.1, id + ": al alcance de la mano")
	var vistos := 0
	for m: String in Catalogo.todas("mapa"):
		for o: Dictionary in Catalogo.ficha("mapa", m).get("objetos", []):
			var de := "%s, %s: " % [m, o.t]
			if o.has("luz"): ok(Gestos.para(o, [{"luz": o.luz}]) == "pulsar", de + "se pulsa"); vistos += 1
			if o.has("pasa") or o.has("cruza"): ok(Gestos.uso(o).has("gesto"), de + "se sabe cómo se pasa"); vistos += 1
			if Objetos.mueble(o): ok(Gestos.uso(o).has("registra"), de + "se sabe a qué altura se abre"); vistos += 1
			if not Catalogo.hay("dialogo", str(o.get("habla", "-"))): continue
			for nodo: Dictionary in Catalogo.ficha("dialogo", o.habla).nodos.values():
				for q: Dictionary in nodo.get("op", []) + [{"hacer": nodo.get("hacer", [])}, {"hacer": nodo.get("antes", [])}]:
					var g := Gestos.para(o, q.get("hacer", []), q.get("gesto", "")); vistos += int(g != "")
					if Gestos.fisico(q.get("hacer", [])): ok(g != "" and Catalogo.hay("gesto", g) and Gestos.uso(o).has("gesto"), de + "«%s» tiene gesto" % q.get("t", o.habla))
					elif g: ok(Catalogo.hay("gesto", g), de + "el gesto %s existe" % g)
	ok(vistos > 60, "se han mirado %d acciones" % vistos)
	for id: String in Catalogo.todas("objeto"): var c := Equipo.nuevo(id); ok(Catalogo.hay("gesto", Inventario.gesto(str(Equipo.clase(c).get("uso", {}).get("verbo", "Coger")), c)), id + ": usarlo tiene gesto")
	# un cuerpo de verdad: hace, corta, se sienta, y nada lo deja a medias
	_nueva(); var v := MapaVista.new(MapaDatos.de("piso"), Vector2i(9, 19)); add_child(v); var a := Actor.new(v, Partida.personaje.aspecto); v.orden.add_child(a); v.jugador = a; a.colocar(Vector2i(9, 19)); var p := Persona3D.de(a.aspecto); add_child(p); p.sigue(a, 0.016); var era := p._pose(8).origin
	ok(a.hace("un_disparate") == null and a.accion == null, "un gesto que no existe no hace nada"); ok(a.hace("sentar", {"t": "sofa", "x": 9, "y": 17, "solido": [3, 1]}) != null, "se sienta")
	for _i in 90: a._gesticula(1.0 / 60.0); p.sigue(a, 1.0 / 60.0)
	ok(a.accion != null and a.sitio().distance_to(a._pos) > 8.0, "sigue sentado, en el asiento"); ok(p._pose(0).origin.y < -0.3, "y con la cadera baja"); a.accion.suelta()
	for _i in 90: a._gesticula(1.0 / 60.0); p.sigue(a, 1.0 / 60.0)
	ok(a.accion == null and a.sitio() == a._pos and p._accion == null and p.gesto == "quieto" and p._pose(8).origin.distance_to(era) < 0.1, "se levanta y queda como estaba")
	a.hace("pulsar", {"t": "interruptor", "x": 9, "y": 18}); a.moviendo = true; a.esfuerzo = Esfuerzo.new(Partida.personaje); var ac := a.accion; a._gesticula(0.02); ok(ac.volviendo() and not ac.llega, "si echas a andar, se queda sin pulsar"); a.moviendo = false
	a.hace("coger", {"x": 9, "y": 18}, 0.1); a.caido = "inconsciente"; a._gesticula(0.02); ok(a.accion == null and a.hace("pulsar") == null, "quien está en el suelo no toca nada"); a.caido = ""
	for g: String in Catalogo.todas("gesto"):            # de un gesto a otro, a lo loco
		a.hace(g, {}, randf_range(-3.0, 9.0) if g != "pulsar" else 50.0); for _i in randi_range(1, 30): a._gesticula(0.016); p.sigue(a, 0.016)
		ok(p._pose(8).origin.is_finite() and p._pose(8).origin.length() < 3.0, g + ": la mano sigue en su brazo")
	p.queue_free(); v.queue_free()

func _quehacer() -> void:
	## La gente usa lo que tiene alrededor, a paso de persona, sin quitarse el asiento, sin acabar dentro de una pared y sin llegar tarde.
	var q := Quehacer.reglas(); for t in q.paso: ok(q.paso[t][0] >= 0.38 and q.paso[t][1] < MapaVista.PASO * 2.5, "%s: ni corre ni llega tarde" % t)
	for h: String in q.al_estar: for k: String in q.al_estar[h]: ok(q.dura.has(k), "%s: «%s» se sabe cuánto dura" % [h, k])
	for l in [q.en_la_mesa, q.en_el_banco]: for k in l: for g: String in l[k]: ok(Catalogo.hay("gesto", g), "el gesto %s existe" % g)
	_nueva(); Tiempo.corre = false; var visto := {}; var parados := {}; var andado := [0.0, 0.0]
	for caso in [["manzana", Vector2i(142, 44), "2027-01-09", "13:30"], ["manzana", Vector2i(60, 82), "2027-01-08", "18:00"], ["norte", Vector2i(500, 450), "2027-01-08", "12:00"]]:
		Partida.mundo.minuto = Tiempo.de_fecha(caso[2], caso[3]); var v := MapaVista.new(MapaDatos.de(caso[0]), caso[1]); add_child(v); v.set_process(false); Tiempo.corre = true; var malos := 0; var dobles := 0; var saltos := 0; var quietos := 0; var pegados := 0
		for n in 2400:                                       # cuatro minutos de verdad, a diez imágenes por segundo
			if n % 25 == 24: Partida.mundo.minuto += 1; v._poner_vecinos(false)
			if v.trafico: v.trafico._process(0.1)
			var sentados := {}
			for a: Actor in v.vecinos.values():
				var antes := a._pos; a._process(0.1); var l := a._pos.distance_to(antes); andado[0] += l; andado[1] += 0.1 if a.moviendo else 0.0; if l > 16.0 * 0.1 / 0.38 * 1.5: saltos += 1; if saltos < 4: print("    salto de ", l, " ", a.que.get("que", "-"), " ", a._dur, " ", a.andar_en, " ", a.casilla - a.destino, " ", a._ruta.slice(0, 3), a.casilla)
				malos += int(not v.datos.pisable(a.casilla) and not v.entrada(a.casilla)); visto[a.que.get("que", "-")] = int(visto.get(a.que.get("que", "-"), 0)) + 1
				if a.accion: visto[a.accion.id] = int(visto.get(a.accion.id, 0)) + 1; if a.accion.encima: visto[a.accion.encima.id] = int(visto.get(a.accion.encima.id, 0)) + 1
				if not a.moviendo and not a.accion and a.que.get("que", "") in ["mirar", "movil"]: quietos += 1; pegados += int(v.vecinos.values().any(func(b: Actor) -> bool: return b != a and not b.moviendo and not b.que.has("sentado") and b.que.get("que", "") == "mirar" and b.casilla == a.casilla))
				if a.que.has("sentado"): dobles += int(sentados.has(a.que.asiento)); sentados[a.que.asiento] = a
				if a.parada > 0.0: parados[a.ficha_id] = true
		ok(v.vecinos.size() > 5 and malos == 0, "%s: %d personas, %d veces donde no se puede estar" % [caso[0], v.vecinos.size(), malos]); ok(pegados * 20 <= quietos, "%s: nadie encima de nadie (%d de %d)" % [caso[0], pegados, quietos]); ok(dobles == 0, "nadie se sienta encima de otro"); ok(saltos == 0, "%s: %d saltos" % [caso[0], saltos])
		v.queue_free(); Tiempo.corre = false
	print("    %s; %d se paran por el camino; %.2f m/s" % [visto, parados.size(), andado[0] / 16.0 * 0.8 / maxf(andado[1], 0.1)])
	for k in ["sentarse", "charlar", "movil", "sentar", "trago", "movil_andando"]: ok(visto.has(k), "en la calle se ve a alguien: " + k)
	ok(andado[0] / 16.0 * 0.8 / maxf(andado[1], 0.1) < 2.1, "se anda a paso de persona")
	var seco := [0, 0]; var moja := [0, 0]; var dia := Tiempo.de_fecha("2027-01-09", "13:30")
	for k in 12:
		var m := dia + k * 7 * 1440; var l := seco if not Tiempo.llueve(m) else moja; l[0] += Poblacion.presentes("manzana", m).values().filter(func(b: Dictionary) -> bool: return b.get("hace", "") in q.si_no_llueve).size(); l[1] += 1
	ok(moja[1] == 0 or seco[1] == 0 or float(moja[0]) / moja[1] < 0.4 * seco[0] / seco[1], "con lluvia las terrazas se vacían: %s en seco, %s lloviendo" % [seco, moja])
	# lo que puede salir mal: le cambian el puesto sentado, se va el que escucha, le quitan el banco
	var v := MapaVista.new(MapaDatos.de("manzana"), Vector2i(142, 44)); add_child(v); v.set_process(false); var v_ids := Catalogo.todas("persona").keys().slice(40, 42); for a in v.vecinos.values(): a.queue_free()
	v.vecinos.clear(); Tiempo.corre = true; var l: Array = v_ids; var g: Array[Actor] = []
	for k in 2: var a := Actor.new(v, Poblacion.ficha(l[k]).aspecto); a.ficha_id = l[k]; v.orden.add_child(a); v.vecinos[l[k]] = a; a.colocar(Paso.suelo(v.datos, Vector2i(141, 44 + k * 2))); a.puesto = a.casilla; a.ronda = 2; a.bloque = {"hace": "tapear"}; g.append(a)
	var s := Quehacer._asiento(g[0]); ok(not s.is_empty(), "hay un sitio libre en la terraza"); g[0].que = {"que": "sentarse", "para": g[0].puesto, "queda": 99.0, "cada": 1.0, "extra": ["trago"]}; g[0].que.merge(s); v.asientos[s.asiento] = g[0]
	ok(Quehacer._asiento(g[1]).get("asiento") != s.asiento, "y ese ya no lo coge otro")
	for _n in 200: g[0]._process(0.1)
	ok(g[0].que.has("sentado") and g[0].accion.id == "sentar", "se sienta"); g[0].puesto += Vector2i(0, 3); for _n in 60: g[0]._process(0.1)
	ok(not g[0].que.has("sentado") or g[0].que.para == g[0].puesto, "le toca ir a otro sitio: se levanta"); Quehacer.suelta(g[0]); Quehacer.suelta(g[1]); g[0].accion = null; g[1].accion = null
	for a in g: a.que = {"que": "mirar", "para": a.puesto, "queda": 5.0, "cada": 1.0, "extra": []}; a.moviendo = false
	Quehacer._charla(g[0], g[1], g[0].que); g[0].que.que = "charlar"; g[0].que.queda = 50.0; v.vecinos.erase(l[1]); g[1].queue_free(); for _n in 10: g[0]._process(0.1)
	ok(g[0].que.get("que", "") != "charlar" or g[0].que.queda < 1.0, "si el otro se va, no se queda hablando a solas")
	# un coche en marcha nunca deja a nadie enganchado, toque por donde toque
	var tr := v.trafico; var yo := g[0]; v.vecinos.clear(); v.jugador = yo; var fallos_antes := fallos; var ruta: Array = v.datos.ficha.trafico.rutas[0]
	for caso in 60:
		for k in tr._coches: k.n.queue_free()
		tr._coches.clear(); tr._falta = 1e9; var i := 0; while i < ruta.size() - 2 and Vector2(ruta[i][0], ruta[i][1]).distance_to(Vector2(ruta[i + 1][0], ruta[i + 1][1])) < 24: i += 1
		var a0 := Vector2(ruta[i][0], ruta[i][1]) * 16; var b0 := Vector2(ruta[i + 1][0], ruta[i + 1][1]) * 16; var m := a0.lerp(b0, 0.5); v.foco = Vector2i(m / 16); tr._pon(ruta, i, m, "coche_util_rojo", 74.0); var k: Dictionary = tr._coches[0]
		var donde: Vector2 = m + k.dir * randf_range(-45, 60) + k.dir.orthogonal() * randf_range(-22, 22); yo._pos = donde - Vector2(8, -5); yo.position = yo._pos.round(); v.trafico = null; var vale := yo.cabe(yo._pos); v.trafico = tr
		if not vale: continue                                  # encima de un árbol no se empieza
		for _n in 40: tr._process(1.0 / 60.0)
		var libres := 0; 
		for r: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var ini := yo._pos; for _n in 30: tr._process(1.0 / 60.0); yo.andar(r, 72.0, 1.0 / 60.0)
			libres += int(yo._pos.distance_to(ini) > 8.0)
		ok(libres >= 1, "pegado a un coche, caso %d: se puede salir (%s del coche, mirando a %s; casilla %s, %s)" % [caso, yo.pies() - k.p, k.dir, yo.casilla, v.datos.pisable(yo.casilla)])
	if fallos == fallos_antes: ok(true, "sesenta roces con coches: siempre se sale")
	v.queue_free(); Tiempo.corre = false

func _trafico() -> void:
	## Semáforos: nunca están los dos sentidos en verde, todos llegan a estarlo, y los coches no se quedan parados para siempre.
	_nueva(); var vistos := {}; var paran := 0; var semillas := int(OS.get_environment("SEMILLAS")) if OS.has_environment("SEMILLAS") else 1
	for sitio: Vector2i in [Vector2i(164, 186), Vector2i(36, 180), Vector2i(-60, 192), Vector2i(-40, -140)]: for semilla in semillas:
		var v := MapaVista.new(MapaDatos.de("manzana"), sitio); add_child(v); var t := v.trafico; t._az.seed = 11 + semilla; v.vecinos.clear(); Partida.mundo.minuto = Tiempo.de_fecha("2027-01-08", "08:30"); var quieto := {}; var peor := 0.0; var montados := 0; var aqui := 0; var n := 0; Tiempo.corre = true
		ok(Trafico.semaforos(v.datos).size() > 10, "hay semáforos")
		for i in 3000:
			t._process(0.1); n = maxi(n, t._coches.size()); vistos[[t.color(true), t.color(false)]] = true
			if t.color(true) < 2 and t.color(false) < 2: ok(false, "los dos sentidos pasan a la vez")
			for k in t._coches:
				quieto[k.n] = quieto.get(k.n, 0.0) + 0.1 if k.v < 1.0 else 0.0; peor = maxf(peor, quieto[k.n]); aqui += int(k.espera == 10)
				if i % 20 == 0: for o in t._coches: if o != k and o.p.distance_to(k.p) < 14.0: montados += 1
		print("  %s: %d coches, %d ratos en rojo, %.0f s el más parado, %d encimados" % [sitio, n, aqui, peor, montados]); paran += aqui
		ok(peor < 45.0, "nadie se queda parado más de %.0f s en %s" % [peor, sitio]); ok(montados < 80, "ni uno encima de otro: %d en %s" % [montados, sitio]); Tiempo.corre = false; v.free()
	ok(vistos.size() == 5, "pasa por todas las combinaciones: %s" % [vistos.keys()]); ok(paran > 50, "alguno se para en rojo: %d" % paran)

func _choques() -> void:
	## Andar, correr y saltar a lo loco contra todo, con ordenadores rápidos y a tirones: nunca se acaba dentro de nada y siempre se puede salir.
	_nueva(); var az := RandomNumberGenerator.new(); az.seed = 8; var casos := [["piso", 6], ["rellano", 3], ["portal", 5], ["cocheras", 6], ["azotea", 5]]
	for z: Vector2i in [Vector2i(108, 30), Vector2i(150, 44), Vector2i(72, 68), Vector2i(20, 110), Vector2i(-60, 190)]: casos.append(["manzana", 8, z])
	for caso in casos:
		var d := MapaDatos.de(caso[0]); var r := Rect2i(caso[2] - Vector2i(12, 9), Vector2i(24, 18)) if caso.size() > 2 else d.region; var v := MapaVista.new(d, r.get_center()); add_child(v); v.set_process(false); v.vecinos.clear()
		for _n in caso[1]:
			var c := Vector2i.ZERO; for _k in 200: c = Vector2i(az.randi_range(r.position.x, r.end.x - 1), az.randi_range(r.position.y, r.end.y - 1)); if d.pisable(c): break
			if not d.pisable(c): continue
			var a := Actor.new(v, {}); v.add_child(a); a.colocar(c, "abajo"); a.esfuerzo = Esfuerzo.new({}); var dir := Vector2.RIGHT; var mal := ""
			for k in 420:
				if k % 14 == 0: dir = Vector2.from_angle(az.randf() * TAU) if az.randf() < 0.8 else [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][az.randi() % 4]
				if az.randf() < 0.04: a.esfuerzo.salta()
				var t: float = [1 / 60.0, 1 / 144.0, 0.1][_n % 3]; a.esfuerzo.avanza(t, true); a.andar(dir, 128.0, t)
				if not d.pisable(Vector2i((a.pies() / 16.0).floor())): mal = "se mete dentro de algo en %s" % a.casilla; break
				if k % 60 == 0 and not range(8).any(func(x: int) -> bool: return a.cabe(a._pos + Vector2.from_angle(x * TAU / 8) * 2.0)): mal = "se queda encajado en %s" % a.casilla; break
			ok(mal == "", "%s: %s" % [caso[0], mal]); a.free()
		v.free()
	# una partida guardada donde ahora hay un coche: apareces al lado, no en la otra punta
	var m := MapaDatos.de("manzana"); var h := 0
	for o: Dictionary in m.ficha.objetos: if o.t.begins_with("coche_") and h < 40: h += 1; var s := Paso.suelo(m, Vector2i(int(o.x) + 1, int(o.y) - 1)); ok(s.x != 99999 and m.pisable(s), "junto a %s no hay dónde ponerse" % o.t)

func _pelea() -> void:
	## Cientos de combates entre la máquina y ella misma: todos acaban, ninguno pasa por un estado imposible, y gana más quien debería.
	var ids: Array = Catalogo.todas("duelista").keys(); var gana := {}; var dura := []; var fin := {}; var n := 0; var juega := {}
	for v in (600 if "pelea" in OS.get_cmdline_user_args() else 180):
		var a: String = ids[v % ids.size()]; var b: String = ids[(v / ids.size()) % ids.size()]; var p := Pelea.new(); var ce := []; var mal := ""; var que := {}
		p.suceso.connect(func(q: String, _d: Dictionary) -> void: que[q] = int(que.get(q, 0)) + 1)
		for k in 2: var f := Duelos.ficha(a if k == 0 else b, "ab"[k]); var c := p.entra(Combatiente.new(f, f.arma, "ab"[k])); c.pos = Vector2(k * 4, 0); ce.append(Cerebro.new(c, v * 7 + k))
		var d: float = [1 / 60.0, 1 / 45.0, 1 / 144.0, 0.09][v % 4]; var quien := ""
		while not p.acabada and p.t < 240.0:
			for c in ce: c.piensa(d)
			p.paso(d)
			for c in p.gente:
				c.pos += c.velocidad(3.6) * d
				if absf(c.pos.x) > 6.0 or absf(c.pos.y) > 4.0: c.pos = c.pos.clamp(Vector2(-6, -4), Vector2(6, 4)); if c.empuje.length() > 2.6 and c.en_pie(): p.estampa(c)
				if c.estado == "fuera": c.pos += Vector2(0.1, 0)
			if int(p.t * 30) % 15 == 0: for x in p.problemas(): mal = x
			if mal: break
		for c in p.gente: if c.en_pie(): quien = c.bando
		ok(mal == "", "%s contra %s: %s" % [a, b, mal]); ok(p.acabada, "%s contra %s no acaba nunca" % [a, b]); dura.append(p.t); n += 1
		for q in ["cae", "muere", "huye", "se_rinde"]: if que.has(q): fin[q] = int(fin.get(q, 0)) + 1
		if a != b: for k in 2: var w: String = [a, b][k]; juega[w] = int(juega.get(w, 0)) + 1; if quien == "ab"[k]: gana[w] = int(gana.get(w, 0)) + 1
	dura.sort(); var pc := {}
	for k in ids: pc[k] = roundi(100.0 * gana.get(k, 0) / maxf(1, juega.get(k, 1)))
	ok(dura[n / 2] > 8.0 and dura[n / 2] < 75.0, "la pelea corriente dura %.0f s" % dura[n / 2]); ok(pc.boxeadora > pc.corriente and pc.portero > pc.corriente, "gana quien no debería: %s" % pc)
	print("  duran %.0f / %.0f / %.0f s; ganan %% %s; acaban %s" % [dura[n / 10], dura[n / 2], dura[n * 9 / 10], pc, fin])
	# curas y sangre, con el tiempo
	for v in 200:
		var f := Duelos.ficha(ids[v % ids.size()], "x"); var m := 1000
		for _k in 1 + v % 9: Salud.recibir(f, ["contundente", "letal"][(v + _k) % 2], 3.0 + v % 17, m); m += v * 3
		var antes := Salud.total(f); ok(Salud.problemas(f).is_empty(), "heridas imposibles"); Salud.al_dia(f, m + 400 * 1440); ok(not f.vivo or not f.has("salud") or Salud.total(f) <= antes, "al cabo de un año está peor: %s" % f.get("salud"))

func _recuento(t: Trasiego) -> int:
	var l := [t.yo]; var n := 0
	if t.otro_id: l.append(t.otro)
	for c in l: for k in Equipo.cuenta(c).values(): n += k
	var s := {}
	if t.mueble: for c in t.mueble.lista: Equipo._suma(s, c)
	for k in Objetos.del_mapa(t.mapa).values(): for c in k: Equipo._suma(s, c)
	for k in s.values(): n += k
	return n

func _esfuerzo() -> void:
	## Saltos y carreras con cuerpos de todo tipo, ordenadores a tirones y botones aporreados.
	for fu in range(0, 11, 2): for at in range(0, 6): for d in [1 / 144.0, 1 / 60.0, 1 / 22.0, 0.7]:
		var e := Esfuerzo.new({"atributos": {"fuerza": fu, "resistencia": 1 + at, "destreza": fu}, "habilidades": {"atletismo": at}}); var h := 0.0; var t := 0.0
		e.salta(); e.avanza(d, false); ok(e.en_aire, "no despega al pulsar")
		while e.en_aire and t < 3.0: e.avanza(d, false); h = maxf(h, e.alto); t += minf(d, 0.1)
		ok(not e.en_aire and e.alto == 0.0 and t < 1.0, "no aterriza: %s" % t); ok(d > 0.05 or absf(h - e.altura_de_salto()) < 0.06, "salta %.2f y no %.2f" % [h, e.altura_de_salto()])
	var x := Esfuerzo.new({}); var mas := 0.0; var saltos := 0
	for n in 3000: var va := x.en_aire; x.salta(); x.avanza(1 / 60.0, true); mas = maxf(mas, x.alto); saltos += int(x.en_aire and not va); ok(x.aliento >= 0.0 and x.aliento <= x.tope() and x.alto >= 0.0, "aire o altura imposibles")
	ok(mas < 0.6 and saltos < 40, "aporreando el botón vuela: %.2f, %d saltos" % [mas, saltos]); ok(x.ahogado or x.aliento < 20, "corre y salta sin cansarse")
	x = Esfuerzo.new({"atributos": {"resistencia": 2}}); var corre := 0.0
	while x.puede_correr() and corre < 99: x.avanza(1 / 60.0, true); corre += 1 / 60.0
	ok(corre > 8 and corre < 20, "aguanta corriendo %.1f s" % corre); var para := 0.0
	while not x.puede_correr() and para < 99: x.avanza(1 / 60.0, false); para += 1 / 60.0
	ok(para > 1 and para < 5, "recupera el resuello en %.1f s" % para)

func _limpia() -> void:
	if DirAccess.dir_exists_absolute(Guardado.carpeta):
		for f in DirAccess.get_files_at(Guardado.carpeta): DirAccess.remove_absolute(Guardado.carpeta + "/" + f)

func _nueva(semilla := 1234) -> void:
	Partida.nueva(Ficha.crear("jugador", "Prueba", "cero", {"pelo": "corto"}, Tiempo.de_fecha("2027-01-01", "07:10")), semilla)

func _verbos(l: Array, validos: Array, donde: String) -> void:
	for x in l: ok(x is Dictionary and x.size() == 1 and x.keys()[0] in validos, "%s: verbo desconocido %s" % [donde, x])

func _texto(t: String, donde: String) -> void:
	for c in t.replace("{hora}", "0").replace("{nombre}", "a").replace("{luna}", "a"): ok(c == "\n" or Tema.LETRA.has_char(c.unicode_at(0)), "%s: la fuente no tiene «%s»" % [donde, c])

func _aspectos() -> void:
	## Todo el mundo lleva piezas que existen, y quien trae una ficha de las de antes también sale vestido.
	var hay := {"ella": Persona3D._cuerpo("ella").piezas, "el": Persona3D._cuerpo("el").piezas}; var v := []
	for id in Catalogo.todas("persona"): v.append([id, Catalogo.ficha("persona", id).aspecto])
	for k in Creacion.OPC: for o in Creacion.OPC[k]: v.append(["creación", {k: o[1]}]); v.append(["creación", {k: o[1], "cuerpo": "m"}])
	for p in ["corto", "largo", "cresta", "mono"]: v.append(["partida vieja", {"pelo": p, "piel": "#e0b29c"}])
	for a in v:
		var e := Persona3D.entero(a[1]); var b: Dictionary = hay["ella" if e.cuerpo == "f" else "el"]
		for q in ["cara_%d" % int(e.cara), "pelo_" + e.pelo, "torso_" + e.torso, "piernas_" + e.piernas, "pies_" + e.pies] + e.extras.map(func(x: String) -> String: return "extra_" + x): ok(b.has(q), "%s: no hay pieza %s" % [a[0], q])
		ok(float(e.talla) > 0.85 and float(e.talla) < 1.12 and absf(float(e.grosor)) <= 0.05, "%s: tamaño imposible" % a[0])

func _contenido() -> void:
	_aspectos()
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
	for id in Catalogo.todas("persona"): _una_persona(id)
	for id in Catalogo.todas("suceso"):
		var s: Dictionary = Catalogo.ficha("suceso", id)
		_verbos(s.get("si", []), C, id); ok(Catalogo.hay("dialogo", s.dialogo), id)
	for id in Catalogo.todas("arquetipo"): ok(Tema.ancho(Catalogo.ficha("arquetipo", id).texto) < 290, id + ": texto largo")

func _una_persona(id: String) -> void:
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

func _colgados(m: MapaDatos, id: String) -> void:
	## Lo que va en una pared tiene que caber en ella: si no, en primera persona asoma por la esquina.
	if m.ficha.get("exterior", false): return
	for o in m.ficha.objetos:
		if o.get("capa", "") != "pared" or o.t in ["puerta_balcon", "escalera_sube", "escalera_baja"]: continue      # los tramos de escalera son obra, con sus propias casillas
		if o.get("mira", "sur") != "sur":                      # en las otras tres paredes: detrás, muro; delante, suelo
			var hacia: Vector2i = {"este": Vector2i.RIGHT, "oeste": Vector2i.LEFT, "norte": Vector2i.UP}[o.mira]; var sigue := Vector2i.RIGHT if o.mira == "norte" else Vector2i.DOWN
			for n in int(o.get("largo", 1)): var c := Vector2i(int(o.x), int(o.y)) + sigue * n; ok(not m.es_suelo(c) and m.es_suelo(c + hacia), "%s: %s en %s no está en una pared" % [id, o.t, c])
			continue
		var r: Array = MapaVista._piezas[o.t]; var w: float = r[2] / 16.0 / int(o.get("fotos", 1)); var x0: float = o.x + o.get("dx", 0) / 16.0; var z := int(o.y) + 1
		while z < m.region.end.y and not m.es_suelo(Vector2i(floori(x0 + w / 2), z)): z += 1
		for x in range(floori(x0 + 0.04), ceili(x0 + w - 0.04)): ok(not m.es_suelo(Vector2i(x, z - 1)) and m.es_suelo(Vector2i(x, z)), "%s: %s en %d,%d se sale de su pared" % [id, o.t, o.x, o.y])

func _asomado(m: MapaDatos, id: String) -> void:
	## Lo de dentro y lo de fuera de un mismo edificio, encajados: ni el piso asoma a la calle ni la calle se mete en el piso.
	if not m.ficha.has("mirador"): return
	var f: Dictionary = m.ficha.mirador; var g := MapaDatos.de(f.mapa); var h: Array = f.hueco; var o := Vector2i(int(f.x), int(f.y)); var linea := int(f.borde)
	for y in range(m.region.position.y, m.region.end.y): for x in range(m.region.position.x, m.region.end.x):
		var c := Vector2i(x, y)
		if m.letra(c) == " ": continue
		if m.al_aire(c): ok(x + 0.01 > h[0] and x + 0.99 < h[3] and y + 0.99 > h[2] and y + 0.01 < h[5] + 1, "%s: el barrio atraviesa el suelo en %s" % [id, c])
		if not f.has("dentro") or y < linea: continue
		var q: Array = f.dentro; ok(x + 0.01 > q[0] and x + 0.99 < q[3] and y + 0.01 > q[2] and y + 0.99 < q[5] and q[4] >= Constructor3D.TECHO, "%s: el edificio se mete en el piso en %s" % [id, c])
	if not f.has("dentro"): ok(m.ficha.leyenda.values().all(func(l: Dictionary) -> bool: return l.get("aire", false)), id + ": tiene habitaciones y el mirador no dice cuáles tapa la fachada"); return
	ok(h[5] <= linea + 0.1, id + ": desde el balcón faltaría un trozo de fachada"); ok(m.ficha.leyenda[m.letra(Vector2i(int(h[0]), linea - 1))].has("fachada"), id + ": la pared del balcón no es la del edificio")
	for x in range(m.region.position.x, m.region.end.x):
		if not m.es_suelo(Vector2i(x, linea)) and m.letra(Vector2i(x, linea)) == " ": continue
		var c := o + Vector2i(x, linea); var b := g.bloque(c); ok(not b.is_empty() and g.bloque(c + Vector2i.UP).is_empty(), "%s: no hay fachada delante del piso en x=%d" % [id, x])
		if not b.is_empty(): ok(Constructor3D.altura(b) > Constructor3D.alto(f.altura) + Constructor3D.TECHO, "%s: el piso sobresale del tejado en x=%d" % [id, x])
	for x in [int(h[0]), int(h[3])]: var k: Variant = g.frente(o + Vector2i(x, linea), 0); ok(k == null or k[2] in [0, 2], "%s: el balcón parte una ventana por la mitad en x=%d" % [id, x])

func _mapas() -> void:
	_nueva(); var dibujos: Dictionary = Catalogo.leer_json("res://art/casillas.json")
	for id in Catalogo.todas("mapa"): _un_mapa(id, dibujos)
	var piso := MapaDatos.de("piso")
	ok(not piso.pisable(Vector2i(17, 13)), "el árbol estorba en Navidad")
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-07", "12:00")
	ok(piso.pisable(Vector2i(17, 13)), "el árbol desaparece después de Reyes")

func _un_mapa(id: String, dibujos: Dictionary) -> void:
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
	_fachadas(m, id, dibujos); _colgados(m, id); _asomado(m, id)

func _ciudad() -> void:
	## Cómo encajan los barrios: ir y volver lleva al mismo sitio, de todos se sale y a todos se llega, y nada se pierde en la raya.
	_nueva(); var az := RandomNumberGenerator.new(); az.seed = 8; var zs := Ciudad.zonas().filter(func(z: Ciudad.Zona) -> bool: return z.mapa != "")
	for z: Ciudad.Zona in zs:
		var peor := 0.0; var de := z.de_mundo(z.centro)
		for _i in 300: var q := de + Vector2(az.randf_range(-500, 500), az.randf_range(-500, 500)); peor = maxf(peor, z.de_mundo(z.a_mundo(q)).distance_to(q))
		ok(peor < 0.02, "%s: ir al mundo y volver se va %.3f casillas" % [z.id, peor]); ok(Catalogo.hay("mapa", z.mapa), z.id + ": falta su mapa"); ok(not z.salidas.is_empty() and not z.lugares.is_empty(), z.id + ": sin salidas o sin sitios para el móvil")
		for s in z.salidas:
			var o := Ciudad.de_mapa(s[0]); var w := z.a_mundo(Vector2(s[1] + 0.5, s[2] + 0.5)); ok(o and o != z and Ciudad.dueno(w) == o, "%s: la salida %s no da a donde dice" % [z.id, s])
			ok(o.salidas.any(func(x: Array) -> bool: return x[0] == z.mapa), "de %s se va a %s y no se puede volver" % [z.id, o.id])
		for o: Ciudad.Zona in zs: ok(o == z or Ciudad.paso_a(z.mapa, o.mapa) != "", "no hay camino de %s a %s" % [z.id, o.id])
		for o: Ciudad.Zona in zs:
			if o == z: continue
			var a := Vector2(z.lugares[0][2], z.lugares[0][3]); var b := Vector2(o.lugares[0][2], o.lugares[0][3]); var g := Ciudad.salida_a(z.mapa, a, o.mapa, b); var recto := z.a_mundo(a).distance_to(o.a_mundo(b)) / 0.8
			ok(not g.is_empty() and z.salidas.any(func(x: Array) -> bool: return Vector2i(int(x[1]), int(x[2])) == g[0]) and g[1] + Vector2(g[0]).distance_to(a) * 1.3 > recto * 0.95 and g[1] + Vector2(g[0]).distance_to(a) < recto * 2.6 + 250, "el móvil da un rodeo raro de %s a %s: %s, %d en línea recta" % [z.id, o.id, g, recto])
		ok(Ciudad.cambio(z.mapa, Vector2(z.lugares[0][2], z.lugares[0][3])).is_empty(), z.id + ": en mitad del barrio no se cambia de mapa")
	ok(Ciudad.cambio("piso", Vector2.ZERO).is_empty() and Ciudad.cambio("manzana", Vector2(1e6, 1e6)).is_empty() and Ciudad.cerca("piso", Vector2.ZERO, 40).is_empty(), "dentro de casa o fuera del mundo no hay barrio de al lado")
	# lo tirado y lo tendido junto a la raya se ve desde los dos lados y no se mueve por mucho que se cruce
	var s: Array = Ciudad.de_mapa("manzana").salidas.filter(func(x: Array) -> bool: return x[0] == "sur")[0]; var c := Paso.suelo(MapaDatos.de("manzana"), Vector2i(int(s[1]), int(s[2])))
	var lejos := Vector2i(int(MapaDatos.de("manzana").ficha.entradas.inicio[0]), int(MapaDatos.de("manzana").ficha.entradas.inicio[1]))
	for q in [c, lejos]: ok(Objetos.deja("manzana", q, Equipo.nuevo("movil")), "no se puede soltar")
	var quien: String = Catalogo.todas("persona").keys()[20]; Cuerpos.mata(quien, "manzana", c); var antes: Array = Partida.mundo.cosas.keys(); antes.sort(); var sitios := {}
	for k in 20:
		Paso.arrastra("sur"); ok(Poblacion.cambio(quien, "caido").lugar == "sur" and Objetos.del_mapa("sur").size() == 1 and Objetos.del_mapa("manzana").size() == 1, "al cruzar, lo de la raya pasa al otro plano y lo de lejos no")
		sitios[str(Poblacion.cambio(quien, "caido").casilla)] = true; Paso.arrastra("manzana"); sitios[str(Poblacion.cambio(quien, "caido").casilla)] = true
	var luego: Array = Partida.mundo.cosas.keys(); luego.sort(); ok(antes == luego, "las cosas han cambiado de sitio: %s, %s" % [antes, luego]); ok(sitios.size() == 2, "el cuerpo se ha ido moviendo: %s" % [sitios.keys()]); ok(Partida.mundo.anclas.size() <= 2, "anclas de más")
	Objetos.coge("manzana", c, Objetos.suelo("manzana", c).lista[0]); Paso.arrastra("sur"); ok(Partida.mundo.anclas.is_empty(), "queda el ancla de algo que ya no está")
	# la gente de un barrio se trata desde que se llega a él, y se guarda
	ok(Vida.n("sur_0001") < 0, "a la gente de otro barrio no se la trata antes de ir"); var n := Vida.c.t.total(); var h := Vida.c.t.huella(); Vida.llega("sur"); Vida.llega("sur"); Vida.llega("no_existe")
	ok(Vida.c.t.total() == n + Catalogo.gente("sur").size() and Vida.c.t.huella() != h, "al llegar, se da de alta a todos una vez"); var copia := Trato.empaquetar(Vida.foto()); h = Vida.c.t.huella(); Vida.cargar(copia, 5, Tiempo.minuto, {}); ok(Vida.c.t.huella() == h and Vida._barrios == ["sur"], "y se guarda")
	_nueva(); var vez := 0
	while not "sur" in Vida._barrios and vez < 9999: Vida.llega("sur", 200); vez += 1; if vez == 40: ok(Trato.desempaquetar(Trato.empaquetar(Vida.foto())).barrios.is_empty(), "a medias no cuenta como llegado")
	h = Vida.c.t.huella(); copia = Trato.empaquetar(Vida.foto()); var cir := Vida.c.circ.duplicate(true); var mi := Vida.c.miembros.duplicate(true); Vida.cargar(copia, Partida.mundo.semilla, Tiempo.minuto, {})
	ok(vez > 40 and Vida.c.circ == cir and Vida.c.miembros == mi and Vida.c.t.huella() == h, "dar de alta a un barrio a ratitos y cargar luego la partida da los mismos círculos")
	var l: Array = Catalogo.gente("sur"); ok(is_same(Poblacion.ficha(l[0]), Poblacion.ficha(l[0])), "la misma persona, la misma ficha")
	for k in 3: for id in l: Poblacion.ficha(id)
	ok(Catalogo._leidas.size() <= Catalogo.A_MANO and Catalogo._viejas.size() <= Catalogo.A_MANO, "se guardan más fichas de la cuenta")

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
	# a la versión 4: la sangre en puntos, y el reloj en la muñeca
	var v3 := {"mundo": {"personas": {"toni": {"salud": {"letal": 20, "contundente": 0, "agravado": 0, "fecha": 9, "sangra": true, "medico": false}}, "nadie": 4}}, "personaje": {"salud": {"sangra": false}, "cosas": {"puesto": {}, "manos": []}}}
	v3 = Guardado._a_la_4(v3); ok(v3.mundo.personas.toni.salud.sangra > 0.0 and v3.mundo.personas.toni.salud.falta == 0.0 and v3.personaje.salud.sangra == 0.0 and v3.personaje.cosas.puesto.muneca.o == "reloj", "no convierte bien las heridas o el reloj")
	# y nada se queda dentro de las paredes nuevas: ni cuerpos ni cosas, ni lo que había en un mueble que ya no está
	var mp := MapaDatos.de("portal"); ok(not mp.pisable(Vector2i(1, 4)), "la prueba necesita una pared en 1,4")
	v3.mundo.personas = {"toni": {"caido": {"lugar": "portal", "casilla": [1, 4], "hasta": -1}}, "rara": {"caido": 3}, "otra": {"caido": {"lugar": "borrado", "casilla": [0, 0]}}}
	v3.mundo.cosas = {"portal:1:4": {"l": [{"o": "libro"}], "m": 5}, "portal#mesa:1:4": {"l": [{"o": "llaves"}], "m": 5}, "portal:5:5": {"l": [{"o": "navaja"}], "m": 5}, "raro": 3, "piso:0:0": {"l": [], "m": 1}}
	v3.personaje.lugar = "portal"; v3.personaje.casilla = [1, 4]; v3 = Guardado._a_la_4(v3); var dq: Array = v3.mundo.personas.toni.caido.casilla
	ok(mp.pisable(Vector2i(int(dq[0]), int(dq[1]))) and v3.personaje.casilla == null, "un cuerpo se queda dentro de la pared nueva: %s" % [dq])
	var vistas := 0
	for kk: String in v3.mundo.cosas: if kk.begins_with("portal"): vistas += v3.mundo.cosas[kk].l.size(); var qq := kk.split(":"); ok(not "#" in kk and mp.pisable(Vector2i(int(qq[1]), int(qq[2]))), "cosa en una pared: " + kk)
	ok(vistas == 3 and v3.mundo.cosas.has("portal:5:5") and v3.mundo.cosas.has("piso:0:0"), "se pierden cosas al rehacer el portal: %s" % [v3.mundo.cosas])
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
	var real: Dictionary = Catalogo.fichas.persona; Catalogo.fichas.persona = {"toni": real.toni}      # con el barrio entero tardaría minutos: eso lo prueba tests/gente.gd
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
	Catalogo.fichas.suceso.erase("_diario"); Catalogo.fichas.persona = real

func _estados(h: String) -> Dictionary:
	## Todos los puntos a los que puede llegar una historia: los que tienen paso y los finales que se nombran.
	var r := {}
	for e in Catalogo.ficha("hebra", h).pasos: r[e] = true; for c in [Catalogo.ficha("hebra", h).pasos[e].get("caduca", [])]: if c: r[c[1]] = true
	for e in FINALES.get(h, []): r[e] = true
	return r
const FINALES := {"lazaro": ["sale", "perdido"], "jessi": ["policia", "devuelta", "guardada"], "fulgencio": ["acaba"], "conchi": ["amiga"],
	"obdulia": ["diez", "once", "tejados"], "jairo": ["bailaor", "tirados"], "amador": ["foto", "iguales"], "fina": ["paga", "perdonada", "reza"], "evaristo": ["libre"], "quino": ["entregado", "paseado"],
	"berta": ["blanco", "diez_ya"], "cayetano": ["abuelo", "solo"], "sandra": ["alumna", "callado", "duo_ya"],
	"crisanto": ["libre", "turno"], "petra": ["margaritas", "mira", "museo_ya", "vaso"], "richar": ["arriba", "ascensor", "ascensor_no", "doce", "polea"], "silverio": ["cuadra", "hilo_rojo", "salen", "sillas"], "reposo": ["juntas"], "floren": ["bañista", "estanque", "vendida"], "micaela": ["escrito", "jueves_ya", "leche"], "ulises": ["vecinos"], "eufemia": ["boton", "rotulo"], "lucinda": ["par"]}
