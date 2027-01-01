extends Node
## Una partida muy larga, sin pantalla: alguien que no para quieto durante años. Cada día pasa de barrio, tira y coge cosas, habla, pega, mata,
## enciende luces y guarda. Ni un estado imposible, y la partida deja de crecer. Uso: tests/larga.tscn -- [días] [semilla]
var fallos := 0
func ok(c: bool, que: String) -> void: if not c: fallos += 1; printerr("  FALLO: ", que)

func _tarda(f: Callable) -> int: var t := Time.get_ticks_usec(); f.call(); return (Time.get_ticks_usec() - t) / 1000

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var dias := int(a[0]) if a else 120; var semilla := int(a[1]) if a.size() > 1 else 1; var az := RandomNumberGenerator.new(); az.seed = semilla; Guardado.carpeta = "user://larga_%d" % semilla
	Partida.nueva(Ficha.crear("jugador", "Larga", "cero", {"pelo": "corto"}, Tiempo.de_fecha("2027-01-01", "07:10")), semilla)
	var zonas: Array = Ciudad.zonas().filter(func(z: Ciudad.Zona) -> bool: return z.mapa != "").map(func(z: Ciudad.Zona) -> String: return z.mapa); var clases: Array = Catalogo.todas("objeto").keys(); var p := Partida.personaje; var lento := 0; var notas := []; var cuenta := {}
	for dia in dias:
		var z: String = zonas[dia / 3 % zonas.size()]; Vida.llega(z); Hebras.llega(z); var gente: Array = Catalogo.gente(z) if Catalogo.gente_de.has(z) else Catalogo.todas("persona").keys(); p.lugar = z; var d := MapaDatos.de(z); Paso.arrastra(z)
		for hora in 24:
			var t0 := Time.get_ticks_usec(); Tiempo.avanzar(60); Vida.ponerse_al_dia(); lento = maxi(lento, Time.get_ticks_usec() - t0); var id: String = gente[az.randi() % gente.size()]; var c := Vector2i(az.randi_range(d.region.position.x, d.region.end.x - 1), az.randi_range(d.region.position.y, d.region.end.y - 1)); p.casilla = [c.x, c.y]
			if hora == 12: for s: String in Poblacion.presentes(z, Tiempo.minuto): if Cuerpos.estado(s) != "bien": ok(false, "%s anda por la calle y está %s" % [s, Cuerpos.estado(s)]); break
			match az.randi() % 9:
				0: if d.pisable(c): Objetos.deja(z, c, Equipo.nuevo(clases[az.randi() % clases.size()]))
				1: Charla.montar(id); Charla.anotar(id)
				2: if Cuerpos.estado(id) == "bien": var f := Cuerpos.ficha(id); Salud.recibir(f, ["contundente", "letal"][az.randi() % 2], az.randf_range(1, 12), Tiempo.minuto); Cuerpos.apunta(f, z, c); Vida.sucede("jugador", "golpe", id, [gente[az.randi() % gente.size()]])
				3: if az.randf() < 0.1: Cuerpos.mata(id, z, c)
				4: for e: String in ["piso:salon", "portal:escalera"]: Luces.pulsa(e)
				5: Vida.sabe(id, 0, "jugador", "piso", 3, id)
				6: var tr := Trasiego.new(p.cosas, z, c).con_persona(id); for f: Dictionary in tr.suyas().filter(func(x: Dictionary) -> bool: return x.has("c")).slice(0, 2): tr.coge(f)
				7: var tr := Trasiego.new(p.cosas, z, c); for f: Dictionary in tr.mias().filter(func(x: Dictionary) -> bool: return x.has("c") and not x.has("p")).slice(0, 3): tr.suelta(f)
				8: Mensajes.mirar(); Hebras.toca(id)
		MapaDatos.soltar([z, "manzana"])
		if dia % 10 == 9:
			var h := Vida.c.t.huella(); ok(Guardado.guardar("1"), "día %d: no guarda" % dia); var r := Guardado.cargar("1"); ok(r.ok and r.copia == 0 and r.arreglos.is_empty(), "día %d: al cargar hay que arreglar %s" % [dia, r.get("arreglos")]); ok(h == Vida.c.t.huella(), "día %d: las relaciones cambian al cargar" % dia); p = Partida.personaje
			var mal: Variant = Vida.c.t.revisar(Tiempo.minuto); ok(mal.is_empty(), "día %d: %s" % [dia, mal])
		if dia % maxi(1, dias / 8) == maxi(1, dias / 8) - 1:
			var m := {"dia": dia + 1, "kb": FileAccess.get_file_as_bytes(Guardado.ruta("1")).size() / 1024, "personas": Partida.mundo.personas.size(), "cosas": Partida.mundo.cosas.size(), "hechos": Partida.mundo.hechos.size(), "charla": Partida.mundo.charla.gente.size(), "anclas": Partida.mundo.anclas.size(), "agenda": Partida.mundo.agenda.size(), "conocidos": Poblacion.conocidos("jugador").size(), "mem_mb": OS.get_static_memory_usage() / 1048576, "objetos": Performance.get_monitor(Performance.OBJECT_COUNT), "peor_hora_ms": lento / 1000, "foto_ms": _tarda(Partida.exportar), "portada_ms": _tarda(Guardado.cabecera.bind("1")), "guardar_ms": _tarda(Guardado.guardar.bind("1"))}
			notas.append(m); print("  ", m); lento = 0
	for k: String in Partida.mundo.personas: for q: String in Partida.mundo.personas[k]: cuenta[q] = int(cuenta.get(q, 0)) + 1
	print("  apuntado de la gente: ", cuenta); print("LARGA: %d días, %d fallos" % [dias, fallos])
	for f in DirAccess.get_files_at(Guardado.carpeta): DirAccess.remove_absolute(Guardado.carpeta + "/" + f)
	get_tree().quit(1 if fallos else 0)
