extends Node
## Relaciones, recuerdos y objetivos.
## Pruebas (van en tests/probar.sh): godot --headless --path . res://tests/gente.tscn
## Medidas: ... res://tests/gente.tscn -- medir <personas> <días> [semilla]
var fallos := 0
var hechas := 0
const DIA := 1440

func ok(c: bool, que: String) -> void:
	hechas += 1
	if not c: fallos += 1; printerr("  FALLO: ", que)

func _ready() -> void:
	Guardado.carpeta = "user://pruebas_gente%d" % OS.get_process_id()
	var a := OS.get_cmdline_user_args()
	if a.size() >= 3 and a[0] == "medir": await _medir(int(a[1]), int(a[2]), int(a[3]) if a.size() > 3 else 7)
	else:
		var partes := [["lazos", "parejas", "recuerdos", "familia", "vida", "igual"], ["consecuencias", "rumor", "imposibles", "fondo", "viejas"]]      # dos mitades, para pasarlas a la vez
		for p in partes[int(a[0]) - 1] if a.size() == 1 else partes[0] + partes[1]:
			var t := Time.get_ticks_msec(); var antes := fallos
			call("_" + p); print("%-13s %s  (%d ms)" % [p, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	Partida.en_juego = false; Guardado.esperar()
	for f in DirAccess.get_files_at(Guardado.carpeta): DirAccess.remove_absolute(Guardado.carpeta + "/" + f)
	print("GENTE: %d comprobaciones, %d fallos" % [hechas, fallos])
	get_tree().quit(1 if fallos else 0)

func _nueva(semilla := 1234) -> void:
	Partida.nueva(Ficha.crear("jugador", "Prueba", "cero", {"pelo": "corto"}, Tiempo.de_fecha("2027-01-01", "07:10")), semilla)

func _mini(n := 6, edad := 30) -> Trato:
	var t := Trato.new(Catalogo.ficha("reglas", "trato")); t.alta(range(n).map(func(i: int) -> String: return "p%d" % i))
	for i in n: t.nace[i] = HOY - edad * 366
	return t
const HOY := 20819

func _lazos() -> void:
	var t := _mini(60)
	t.cambiar(0, 1, Trato.TEMOR, 250, HOY); ok(t.valor(0, 1, Trato.TEMOR, HOY) == 100 and t.valor(1, 0, Trato.TEMOR, HOY) == 0, "con tope y con sentido")
	t.cambiar(0, 1, Trato.TEMOR, -500, HOY); ok(t.valor(0, 1, Trato.TEMOR, HOY) == 0, "el temor no baja de cero")
	t.cambiar(0, 1, Trato.AFECTO, 50, HOY); ok(t.valor(0, 1, Trato.AFECTO, HOY + 250) == 40 and t.valor(0, 1, Trato.AFECTO, HOY + 99999) == 0, "se enfría con la distancia")
	t.cambiar(0, 0, Trato.AFECTO, 9, HOY); ok(t.busca(0, 0) < 0, "nadie tiene lazo consigo mismo")
	t.emparejar(0, 59, HOY)
	for j in range(1, 59): t.cambiar(0, j, Trato.AFECTO, 1 + j % 5, HOY + j)
	ok(t.busca(0, 59) >= 0, "a la pareja no se la olvida por conocer gente"); ok(t.l_quien.slice(0, Trato.LAZOS).find(-1) < 0 and t.valor(0, 58, Trato.AFECTO, HOY + 58) > 0, "caben los justos y el nuevo entra")
	t.cambiar(2, 3, Trato.AFECTO, 90, HOY); t.cambiar(2, 3, Trato.RIVALIDAD, 80, HOY); ok(t.valor(2, 3, Trato.AFECTO, HOY) <= 30, "nadie es amigo del alma y enemigo jurado")
	t.cambiar(2, 3, Trato.AFECTO, 90, HOY); ok(t.valor(2, 3, Trato.RIVALIDAD, HOY) < 50, "si de verdad se reconcilian, deja de ser enemigo")
	ok(t.revisar(HOY * DIA + 90 * DIA).is_empty(), "sin contradicciones: %s" % t.revisar(HOY * DIA + 90 * DIA))

func _parejas() -> void:
	var t := _mini(8); t.nace[3] = HOY - 15 * 365; t.nace[4] = Trato.SIN_EDAD; t.nace[5] = HOY - 60 * 366
	ok(t.emparejar(0, 1, HOY) and t.pareja[1] == 0, "la pareja es de los dos"); ok(not t.emparejar(0, 2, HOY), "de una en una")
	ok(not t.emparejar(2, 3, HOY) and not t.emparejar(2, 4, HOY) and not t.emparejar(2, 2, HOY), "solo adultos de edad conocida, y no consigo mismo")
	t.cambiar(2, 3, Trato.DESEO, 50, HOY); t.cambiar(3, 2, Trato.DESEO, 50, HOY); ok(t.valor(2, 3, Trato.DESEO, HOY) == 0 and t.valor(3, 2, Trato.DESEO, HOY) == 0, "con menores no hay deseo, ni lo pida el guion")
	t.poner_progenitor(2, 5); ok(not t.emparejar(2, 5, HOY), "ni entre familia"); t.poner_progenitor(6, 5); ok(t.parientes(2, 6) and not t.emparejar(2, 6, HOY), "ni entre hermanos")
	t.romper(0, HOY); ok(t.pareja[0] == -1 and t.pareja[1] == -1 and t.l_tipo[t.busca(1, 0)] & Trato.EX, "se rompe por los dos lados")
	t.emparejar(0, 1, HOY); t.proponer(7, Trato.VENGARSE, 1, HOY * DIA + 999); t.poner_vivo(1, false, HOY)
	ok(t.pareja[0] == -1 and t.o_que[7] == Trato.NADA, "al morir alguien, nadie queda emparejado con él ni persiguiéndolo"); ok(not t.emparejar(0, 1, HOY) and not t.proponer(0, Trato.VENGARSE, 1, 9), "y ya no se puede")
	t.nace[3] = HOY - 30 * 366; ok(t.revisar(HOY * DIA).is_empty(), "sin contradicciones")

func _familia() -> void:
	var t := _mini(8); for i in 8: t.nace[i] = HOY - (80 - i * 20 if i < 4 else 30) * 366
	ok(t.poner_progenitor(1, 0) and t.poner_progenitor(2, 1) and t.parientes(0, 2), "abuelos"); ok(not t.poner_progenitor(0, 2) and not t.poner_progenitor(0, 1), "nadie es su propio abuelo")
	ok(t.poner_progenitor(4, 1) and t.parientes(2, 4), "hermanos"); t.nace[5] = t.nace[2] + 20 * 366; t.poner_progenitor(5, 2); ok(t.parientes(4, 5) and t.parientes(5, 4), "tíos"); ok(t.hijos(1) == [2, 4], "los hijos salen solos")

func _recuerdos() -> void:
	var t := _mini(40); var h := t.n_hecho("insulto"); var g := t.n_hecho("paliza"); var m := HOY * DIA
	var s := t.recordar(0, 1, h, 0, 0, 100, m); ok(t.peso(s, m) == 2.0 and t.peso(s, m + 10 * DIA) == 1.0 and t.peso(s, m + 20 * DIA) == 0.0, "lo leve se va borrando")
	t.recordar(0, 1, h, 0, 0, 100, m + DIA); ok(t.r_veces[s] == 2, "repetir cuenta"); ok(t.recordar(0, 1, h, 0, 5, 60, m) == -1, "que te cuenten lo que ya sabes no aporta")
	for k in 200: t.recordar(0, 39, h, 0, 0, 100, m)
	ok(t.r_grav[t.recuerdo(0, 39, h, 0)] < Trato.GRAVE and t.peso(t.recuerdo(0, 39, h, 0), m + 60 * DIA) == 0.0, "doscientos insultos pesan más que uno, pero no son una paliza ni duran siempre")
	t.recordar(0, 39, h, 0, 0, 100, m + 90 * DIA); ok(t.r_veces[t.recuerdo(0, 39, h, 0)] == 1, "y olvidados, se empieza de nuevo"); t.r_grav[t.recuerdo(0, 39, h, 0)] = 0
	t.recordar(0, 2, g, 0, 0, 100, m)
	for j in range(3, 39): t.recordar(0, j, h, 0, 0, 100, m + j)
	ok(t.recuerdo(0, 2, g, 0) >= 0 and t.peso(t.recuerdo(0, 2, g, 0), m + 3650 * DIA) == 8.0, "una paliza no se olvida por muchos insultos ni muchos años que pasen")
	ok(t.saber(0, Trato.D_CASA, 1, 0, 90, 2, m) and not t.saber(0, Trato.D_CASA, 1, 3, 50, 2, m), "no cambia lo que cree más seguro")
	for j in range(2, 39): t.saber(0, Trato.D_CASA, j, 0, 80, 2, m + j)
	t.lugar("x"); ok(t.revisar(m + 2 * DIA).is_empty(), "sin contradicciones: %s" % t.revisar(m + 2 * DIA))

func _consecuencias() -> void:
	## Lo que pidió carlos: molestas a alguien, averigua dónde vives y va.
	_nueva(); Vida.c.avanza(Tiempo.minuto + 60); var c := Vida.c; var t := c.t; var j := Vida.n("jugador", true); var fue := 0; var visto := {}
	var l := range(20).map(func(k: int) -> String: return t.ids[k * 50 + 3])
	for id: String in l: Vida.sucede("jugador", "paliza", id); ok(Vida.relacion(id, "jugador", "confianza") < 0 and not Vida.recuerda(id, "jugador").is_empty(), id + " no lo olvida")
	for id: String in l.slice(0, 10): Vida.sabe(id, Trato.D_CASA, "jugador", "piso", 90, id)
	for d in 31:
		c.avanza(c.minuto + DIA)
		while not c.asuntos.is_empty(): var a: Array = c.asuntos.pop_front(); visto[a[1]] = int(visto.get(a[1], 0)) + (1 if a[3] == "jugador" else 0); if a[1] == "visita" and a[2] in l.slice(10): fue += 1
	ok(visto.get("visita", 0) > 0 and visto.get("denuncia", 0) > 0, "unos se presentan en tu puerta y otros van a la policía: %s" % visto)
	ok(t.o_contra.find(j) < 0, "y nadie se queda enganchado para siempre")
	ok(Vida.conocidos("jugador").size() >= 20, "la voz corre: te conocen %d" % Vida.conocidos("jugador").size())
	print("    veinte palizas: %s; te conocen %d personas" % [visto, Vida.conocidos("jugador").size()])

func _rumor() -> void:
	_nueva(); var c := Vida.c; var t := c.t; Vida.sucede("jugador", "golpe", t.ids[10], [t.ids[11], t.ids[12]]); ok(Vida.recuerda(t.ids[10], "jugador").fuente == "propio" and Vida.recuerda(t.ids[11], "jugador").fuente == "vio", "cada uno sabe cómo lo sabe"); ok(Vida.de_que_hablar(t.ids[11]) == {"h": "golpe", "f": "vio"} and Vida.de_que_hablar("nadie").is_empty(), "y de qué hablar"); var j := Vida.n("jugador"); var dias := []
	for d in 15: c.avanza(c.minuto + DIA); if d in [0, 6, 14]: dias.append(t.r_quien.count(j))
	ok(dias[0] >= 3 and dias[2] >= dias[0] and dias[2] < t.total() / 2, "el rumor crece pero no llega a todo el mundo: %s" % [dias]); print("    un puñetazo con dos testigos: lo saben %s personas al día, a la semana y a las dos semanas" % [dias])
	var mal := 0
	for i in t.total(): for s in range(i * Trato.RECUERDOS, (i + 1) * Trato.RECUERDOS): if t.r_grav[s] and t.r_quien[s] == j and t.r_fuente[s] >= 0 and t.r_fuente[s] != i and t.r_cert[s] > 70: mal += 1
	ok(mal == 0, "lo que te cuentan se cree menos que lo que ves")

func _imposibles() -> void:
	## Se estropea todo a propósito: la revisión tiene que encontrarlo y dejarlo sano.
	_nueva(); var t := Vida.c.t; var m := Tiempo.minuto; ok(t.revisar(m).is_empty(), "el mundo nace sin contradicciones: %s" % t.revisar(m).slice(0, 5))
	var n := t.total(); t.pareja[5] = 9; t.pareja[7] = 7; t.prog1[8] = n + 50; t.prog1[20] = 21; t.nace[21] = t.nace[20] + 9; t.o_que[30] = 200; t.o_contra[31] = 4; t.l_quien[40 * Trato.LAZOS] = n + 7
	t.l_quien[41 * Trato.LAZOS + 1] = t.l_quien[41 * Trato.LAZOS]; t.l_v[42 * Trato.LAZOS * Trato.C + 1] = 255; t.l_dia[43 * Trato.LAZOS] = 1 << 29; t.r_grav[50 * Trato.RECUERDOS] = 99; t.r_hecho[50 * Trato.RECUERDOS] = 250; t.d_tipo[60 * Trato.DATOS] = 1; t.d_sobre[60 * Trato.DATOS] = -5
	t.nace[70] = HOY - 10 * 365; t.l_v[70 * Trato.LAZOS * Trato.C + Trato.DESEO] = 190
	ok(t.revisar(m).size() >= 12, "encuentra los destrozos: %d" % t.revisar(m).size()); t.revisar(m, true); ok(t.revisar(m).is_empty(), "y los arregla todos: %s" % t.revisar(m).slice(0, 5))
	Vida.c.avanza(m + 5 * DIA); ok(t.revisar(Vida.c.minuto).is_empty(), "y el mundo sigue")
	# lo que se guarda roto no rompe la carga
	for x: String in ["", "basura", "99:AAAA", "-1:", "500000:%s" % Marshalls.raw_to_base64("hola".to_utf8_buffer())]: Vida.cargar(x, 5, m, {}); ok(Vida.c.t.total() >= 1500, "con datos ilegibles se empieza de nuevo")
	var d := Vida.foto(); d.l_v.resize(10); var rota := Trato.new(Catalogo.ficha("reglas", "trato")); ok(rota.poner(d) and Array(rota.faltan) == ["l_v"] and rota.l_quien == Vida.c.t.l_quien, "de una copia incompleta se salva lo que está bien")
	# un vecino que desaparece del juego en una versión nueva
	_nueva(); var fuera: String = Vida.c.t.ids[100]; var real: Dictionary = Catalogo.fichas.persona; Vida.c.avanza(m + DIA); var foto := Trato.empaquetar(Vida.foto()); var menos := real.duplicate(); menos.erase(fuera); menos["nuevo"] = real[Vida.c.t.ids[101]].duplicate(true); menos.nuevo.id = "nuevo"
	Catalogo.fichas.persona = menos; Vida.cargar(foto, Partida.mundo.semilla, m, {}); ok(Vida.conocidos(fuera).is_empty() and Vida.n("nuevo") > 0 and not Vida.conocidos("nuevo").is_empty(), "los vecinos pueden entrar y salir del juego entre versiones")
	Vida.c.avanza(m + 9 * DIA); ok(Vida.c.t.revisar(Vida.c.minuto).is_empty(), "sin contradicciones"); Catalogo.fichas.persona = real

func _vida() -> void:
	## Un mes de barrio: pasa de todo, en cantidades creíbles, y nadie ocupa más que al principio.
	_nueva(99); var c := Vida.c; var t := c.t; var tam := t.l_v.size() + t.r_min.size() + t.d_min.size() + t.total(); var pan := t.ids[200]; Poblacion.cambiar(pan, "vivo", false); var foto := t.l_v.slice(200 * Trato.LAZOS * Trato.C, 201 * Trato.LAZOS * Trato.C)
	for d in 30: c.avanza(c.minuto + DIA)
	var q := c.cuenta; print("    30 días, %d personas: %s" % [t.total(), q])
	ok(t.revisar(c.minuto).is_empty(), "sin contradicciones: %s" % t.revisar(c.minuto).slice(0, 5)); ok(tam == t.l_v.size() + t.r_min.size() + t.d_min.size() + t.total(), "nada crece")
	ok(t.l_v.slice(200 * Trato.LAZOS * Trato.C, 201 * Trato.LAZOS * Trato.C) == foto, "los muertos no hacen amigos"); ok(c.asuntos.size() <= 16, "la cola de asuntos tiene tope")
	for k in ["desplante", "insulto", "favor", "rumor"]: ok(q.get(k, 0) > 0, "no ha habido ni un " + k)
	ok(q.get("golpe", 0) < 60, "demasiadas peleas para un barrio tranquilo: %d" % q.get("golpe", 0)); ok(q.get("ruptura", 0) < 40, "demasiadas rupturas")

func _igual() -> void:
	## Mismo resultado guardando y cargando en medio, y calculándolo en trozos de cualquier tamaño.
	_nueva(4321); var m := Vida.c.minuto; Vida.sucede("jugador", "golpe", Vida.c.t.ids[10]); var ini := Trato.empaquetar(Vida.foto()); Partida.mundo.minuto = m + 6 * DIA
	Vida.ponerse_al_dia(); var h := Vida.c.t.huella()
	Vida.cargar(ini, 4321, m, {}); var v := 0
	while not Vida.ponerse_al_dia(8000):
		v += 1
		if v % 12 == 0: Guardado.guardar("1"); ok(Guardado.cargar("1").arreglos.is_empty(), "carga limpia")
	ok(v > 24, "se ha troceado de verdad"); ok(Vida.c.t.huella() == h, "guardar, cargar y trocear no cambia nada")
	_nueva(4322); Partida.mundo.minuto = m + 6 * DIA; Vida.ponerse_al_dia(); ok(Vida.c.t.huella() != h, "otra semilla, otra historia")

func _fondo() -> void:
	_nueva(); ok(Guardado.guardar("2", true), "guarda de fondo"); var h := Vida.c.t.huella(); Vida.c.avanza(Vida.c.minuto + DIA); ok(Vida.c.t.huella() != h, "el mundo sigue mientras se escribe")
	ok(Guardado.cargar("2").ok and Vida.c.t.huella() == h, "lo guardado es la foto del momento, no lo que pasó después")

func _viejas() -> void:
	_nueva(); Vida.cargar("", 7, Tiempo.minuto, {"toni>jugador": {"confianza": 14}}); ok(Vida.relacion("toni", "jugador", "confianza") == 14, "las relaciones de las partidas antiguas se conservan")

# --- medidas ---
func _gente(n: int) -> void:
	## Copias del barrio de verdad, cada una en su sitio, hasta llegar a n.
	var real: Array = Catalogo.fichas.persona.values(); var r := {}
	for k in n:
		var f: Dictionary = real[k % real.size()].duplicate(true); var z := k / real.size()
		if z:
			f.id += "_%d" % z; if f.has("puerta"): f.puerta += "_%d" % z
			for b in f.rutina: b.casilla = [int(b.casilla[0]) + z * 2400, int(b.casilla[1])]; if b.has("sale"): b.sale = str(b.sale) + "_%d" % z
		r[f.id] = f
	Catalogo.fichas.persona = r; Poblacion.indexar(r)

func _ms(t: int) -> float: return (Time.get_ticks_usec() - t) / 1000.0

func _medir(n: int, dias: int, semilla: int) -> void:
	var m0 := OS.get_static_memory_usage(); _gente(n); print("FICHAS  %d personas: %.0f MB" % [n, (OS.get_static_memory_usage() - m0) / 1e6])
	m0 = OS.get_static_memory_usage(); var t := Time.get_ticks_usec(); _nueva(semilla); print("CREAR   %.0f ms, %.1f MB" % [_ms(t), (OS.get_static_memory_usage() - m0) / 1e6]); print("PAREJAS %d" % ((Vida.c.t.total() - Vida.c.t.pareja.count(-1)) / 2))
	var c := Vida.c; var foto := []
	for k in 5:
		t = Time.get_ticks_usec()
		for d in dias / 5: c.avanza(c.minuto + DIA)
		var s := _ms(t); Partida.mundo.minuto = c.minuto
		t = Time.get_ticks_usec(); Guardado.guardar("m"); var g := _ms(t); var tam := FileAccess.get_file_as_bytes(Guardado.ruta("m")).size() / 1e6
		var llenos := 0; for x in c.t.r_grav: if x: llenos += 1
		var mal := c.t.revisar(c.minuto); ok(mal.is_empty(), "contradicciones: %s" % [mal.slice(0, 5)])
		print("DÍA %5d  %.1f ms por hora de juego, %.1f MB, guardar %.0f ms, archivo %.2f MB, lazos %.1f y recuerdos %.1f por persona, %d parejas" % [(k + 1) * dias / 5, s / (dias / 5.0) / 24.0, (OS.get_static_memory_usage() - m0) / 1e6, g, tam, 24.0 - c.t.l_quien.count(-1) / float(n), llenos / float(n), (n - c.t.pareja.count(-1)) / 2])
	print("SUCESOS %s" % c.cuenta)
	var h := c.t.huella(); t = Time.get_ticks_usec(); Guardado.cargar("m"); print("CARGAR  %.0f ms; igual: %s" % [_ms(t), Vida.c.t.huella() == h]); ok(Vida.c.t.huella() == h, "cargado igual")
	# fotogramas: un rato de juego normal con un autoguardado en medio
	OS.low_processor_usage_mode = false; Engine.max_fps = 0; Tiempo.corre = false; var total := 0; var peor := 0; var q: Array[int] = []; var g_us := 0
	for f in 3000:
		if f % 112 == 0: Partida.mundo.minuto += 1
		t = Time.get_ticks_usec(); Vida._process(0.02); var a := Time.get_ticks_usec() - t
		if f == 1000: t = Time.get_ticks_usec(); Guardado.guardar("m", true); g_us = Time.get_ticks_usec() - t
		total += a; peor = maxi(peor, a); q.append(a)
		if f % 40 == 0 or (f > 1000 and f < 1100): await get_tree().process_frame
	q.sort(); print("FOTOGRAMA  media %.3f ms, 99%% %.3f ms, peor %.2f ms; lanzar el autoguardado %.2f ms; atraso %d min" % [total / 3000000.0, q[2970] / 1000.0, peor / 1000.0, g_us / 1000.0, Vida.atraso()])
	t = Time.get_ticks_usec(); Partida.mundo.minuto += 480; Vida.ponerse_al_dia(); print("DORMIR 8 h  %.0f ms de una vez" % _ms(t))
