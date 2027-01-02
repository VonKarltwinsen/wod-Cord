extends "res://tests/capturas.gd"
## Juega de verdad, con pulsaciones, los caminos principales: cadena y sobrevivir, morir y cargar, pausa y guardado.
var mal := 0
func ok(c: bool, q: String) -> void:
	print(("  bien: " if c else "  FALLO: ") + q)
	if not c: mal += 1

func _ready() -> void:
	Ajustes.valores.vista = 0; Ajustes.valores.zoom = 0; get_window().size = Vector2i(1280, 720); RenderingServer.render_loop_enabled = false
	super()

func _salida() -> int: return 1 if mal else 0

func elige(t: String) -> void:
	## Avanza el diálogo hasta que salga la opción que empieza por t y la pulsa.
	for _n in 60:
		var m: Menu = null
		for c in j.capa_ui.get_children():
			if c is Menu and c.activo: m = c
		if m:
			for _k in m.ops.size():
				if m.ops[m.i].t.begins_with(t): await pulsa("actuar"); return
				await pulsa("abajo")
			ok(false, "no aparece la opción «%s»" % t); return
		if j.dialogo._esperando: await pulsa("actuar")
		else: await espera(0.1)
	ok(false, "no llega la opción «%s»" % t)

func libre() -> void:
	for _n in 400:
		if not j.ocupado: return
		if j.dialogo._esperando: await pulsa("actuar")
		else: await espera(0.05)
	ok(false, "el juego se queda bloqueado")

func anda(dir: String, s: float) -> void:
	Input.action_press(dir); await espera(s); Input.action_release(dir); await espera(0.3)

func _pasillos() -> void:
	## Movimiento libre: diagonales, resbalar por las esquinas y pasar por puertas de una casilla sin atinar al píxel.
	await pon(13, 15, "abajo"); var a := j.jugador.actor; var p0 := a.position
	Input.action_press("abajo"); Input.action_press("derecha"); await espera(0.35); Input.action_release("abajo"); Input.action_release("derecha"); await espera(0.1)
	var r := a.position - p0; ok(r.x > 8 and r.y > 8 and absf(r.x - r.y) < 3, "anda en diagonal: %s" % r)
	await pon(9, 15, "izquierda"); a._pos.y -= 8
	await anda("izquierda", 1.2); ok(a.casilla.x < 8, "entra en la cocina rozando el marco: %s" % a.casilla)
	p0 = a.position; await espera(0.3); ok(a.position == p0, "se para al soltar")

func _carrera() -> void:
	## Correr y saltar en la calle: se acelera y se frena sin tirones, y saltando contra una pared no se atraviesa nada.
	j.ir_a("manzana", "portal"); await espera(0.5); await pon(90, 31, "derecha"); var a := j.jugador.actor; var v := []
	Input.action_press("derecha"); Input.action_press("correr")
	for _n in 70: await get_tree().process_frame; v.append(a._vel.x)
	await pulsa("saltar"); var alto := 0.0; var x0 := a._pos.x; var cae := -1
	for n in 60:
		await get_tree().process_frame; alto = maxf(alto, a.esfuerzo.alto)
		if cae < 0 and alto > 0 and not a.esfuerzo.en_aire: cae = n
	ok(v[3] > 40 and v[69] > 115 and v[12] < 100, "arranca al momento y coge carrerilla: %d, %d, %d" % [v[3], v[12], v[69]]); ok(range(1, 70).all(func(k: int) -> bool: return v[k] - v[k - 1] < 20), "sin tirones")
	ok(alto > 0.4 and alto < 0.8 and cae > 20 and cae < 45, "salta %.2f casillas y cae en %d fotogramas" % [alto, cae]); ok(a._pos.x - x0 > 90, "el salto conserva la carrera: %d" % (a._pos.x - x0))
	Input.action_release("derecha"); Input.action_release("correr"); var p0 := a._pos.x; await espera(0.6); ok(a._pos.x - p0 > 4 and a._pos.x - p0 < 30 and a._vel == Vector2.ZERO, "frena en unos pasos: %d" % (a._pos.x - p0))
	await pon(104, 33, "abajo"); Input.action_press("abajo")
	for _n in 8: await pulsa("saltar"); await espera(0.15); ok(a.cabe(a._pos), "saltando contra la fachada sigue en un sitio posible: %s" % a.casilla)
	Input.action_release("abajo"); await libre(); await espera(1.0); ok(a.esfuerzo.alto == 0.0 and j.jugador.actor.esfuerzo.aliento > 20, "acaba en el suelo")
	j.ir_a("piso", "inicio"); await espera(0.3)

func _ojos() -> void:
	## Primera persona: cambiar con el botón, girar, andar hacia donde se mira, ir de lado, usar cosas y cruzar puertas.
	await pon(13, 15, "derecha"); await pulsa("vista"); await espera(0.2); var a := j.jugador.actor
	ok(j.ojos.activa and j.pantalla._ver.ojos.visible and j.ojos.camara.current, "se pone en primera persona")
	var p0 := a.position; await anda("arriba", 0.4); ok(a.position.x > p0.x + 10 and absf(a.position.y - p0.y) < 2, "adelante es hacia donde miras: %s" % (a.position - p0))
	p0 = a.position; await anda("lado_der", 0.3); ok(a.position.y > p0.y + 6 and a.mira == "derecha", "paso de lado sin girar: %s" % (a.position - p0))
	var g := j.ojos.giro; await anda("giro_izq", 0.3); ok(j.ojos.giro > g + 0.4, "gira a la izquierda")
	g = j.ojos.giro; var rt := InputEventMouseMotion.new(); rt.relative = Vector2(200, 0); rt.screen_relative = rt.relative; Input.parse_input_event(rt); await espera(0.1); ok(j.ojos.giro < g - 0.2, "el ratón gira la vista")
	await pon(27, 14, "arriba"); j.ojos.giro = 0.0; await espera(0.2); ok(j.jugador.objetivo.get("nombre", "") == "Móvil", "señala lo que tienes delante")
	j.ir_a("rellano", "puerta"); await espera(0.2); await pon(12, 3, "arriba"); j.ojos.giro = 0.0; await anda("arriba", 0.5); await libre(); await espera(0.6)
	ok(j.vista.datos.id == "planta1" and j.ojos.activa, "baja las escaleras en primera persona: " + j.vista.datos.id)
	j.ir_a("manzana", "portal"); await espera(0.5); ok(absf(j.ojos.giro) < 0.01 and j.ojos._sitios[0].barrio._puestos.size() > 3, "sale a la calle mirando al frente")
	await pulsa("vista"); await espera(0.2); ok(not j.ojos.activa and j.pantalla._ver.mundo.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "y vuelve a la vista de siempre")
	j.ir_a("piso", "inicio"); await espera(0.3)

func app(n: String) -> void:
	## Toca una fila de la app abierta que empiece así, andando hasta ella con la cruceta.
	var a := j.movil.app
	for k in 40:
		if a.foco >= 0 and a.foco < a.filas.size() and a.filas[a.foco].get("n", "").begins_with(n): await pulsa("actuar"); await espera(0.1); return
		await pulsa("abajo")
	ok(false, "no se llega a «%s» en %s" % [n, a.titulo])

func _en_la_mano() -> void:
	## En primera persona, el reloj y el móvil son cosas que sube tu propio brazo; desde arriba siguen siendo un dibujo. Nada se queda delante al acabar.
	j.ir_a("manzana", "portal"); await espera(0.5); var era := j.ojos.activa; if not era: j.ojos.poner(true); await espera(0.3)
	var ma := j.pantalla.manos; ok(not ma.hay(), "con las manos bajas no hay nada delante")
	for k in 3:
		await pulsa("reloj"); await espera(0.6); ok(ma.hay() and ma._que == "hora" and j.pantalla._delante.visible and j.ojos._mio.solo == 3, "el reloj sube en la muñeca")
		if k == 1: j.ojos.poner(false); await espera(0.1); ok(not ma.hay() and not j.pantalla._delante.visible, "al cambiar de vista con el brazo arriba, baja el de tres dimensiones"); j.ojos.poner(true)
		if k == 2: await pulsa("movil"); await espera(0.5); ok(ma.hay() and ma._que == "movil", "sacar el móvil mirando la hora"); await pulsa("movil"); await espera(0.2)
		var t := 0.0; while ma.hay() and t < 8.0: await espera(0.1); t += 0.1
		ok(not ma.hay() and not j.pantalla._delante.visible and ma.get_child_count() == 1 and j.ojos._mio.solo == 0, "y al bajarlo no queda nada delante (%.1f s)" % t)
	var puesto: Dictionary = Partida.personaje.cosas.puesto; var suyo: Variant = puesto.get("muneca"); puesto.erase("muneca"); await pulsa("reloj"); await espera(0.4); ok(not ma.hay(), "sin reloj no hay nada que mirar"); puesto.muneca = suyo
	if not era: j.ojos.poner(false)

func _movil() -> void:
	## El móvil entero con pulsaciones: abrir apps, el plano, seguir un camino y llegar, escribir a alguien, buscar en internet, hacer fotos y guardarlo.
	j.ir_a("manzana", "portal"); await espera(0.5); var min0 := Tiempo.minuto; await pulsa("movil"); await espera(0.3); ok(j.movil != null and j.movil.app is InicioMovil and j.ocupado and Tiempo.corre, "el móvil sale por el inicio, y el mundo sigue")
	await pulsa("derecha"); await pulsa("derecha"); await pulsa("actuar"); await espera(0.1); var m := j.movil.app as MapaMovil; ok(m != null and Vector2i(m.centro) == j.jugador.actor.casilla, "el mapa se abre por donde estás")
	var c0 := m.centro; Input.action_press("derecha"); await espera(0.4); Input.action_release("derecha"); ok(m.centro.x > c0.x + 15, "la cruz se mueve por el plano"); await pulsa("vista"); ok(m.centro == c0, "y vuelve a ti")
	await pulsa("correr"); await app("Bares"); await app("Pastelería"); ok(j.gps.destino().size() == 4 and j.gps.metros() > 10 and j.gps.metros() < 60, "marca el camino a la pastelería: %d m" % j.gps.metros())
	await pulsa("movil"); await espera(0.2); ok(not j.ocupado and j.movil == null, "se guarda el móvil"); await anda("derecha", 7.0); ok(j.gps.destino().is_empty(), "el GPS avisa al llegar: %s" % j.jugador.actor.casilla)
	ok(j.gps.poner(Vector2i(-100, 60), "lejos") and j.gps.ruta.size() > 150, "y sabe ir a la otra punta del barrio: %d casillas" % j.gps.ruta.size())
	j.ir_a("manzana", "portal"); await espera(0.3); j.sacar_movil("mapas"); await espera(0.3); await pulsa("correr"); await app("Otros barrios"); await app("Vista Alegre"); await app("Bares"); await pulsa("actuar"); await espera(0.2)
	ok(j.gps.destino().size() == 4 and j.gps.destino()[3] == "sur" and j.gps.ruta.size() > 50 and j.gps._resto > 0, "guía hasta la raya del barrio de al lado: %s" % [j.gps.destino()])
	await pulsa("atras"); await espera(0.1); ok(j.movil and j.movil.app is InicioMovil, "atrás lleva al inicio"); await pulsa("atras"); await espera(0.3); ok(j.movil == null and not j.ocupado, "y otra vez atrás lo guarda")
	ok(Tiempo.minuto - min0 < 12, "mirar el móvil no se come la tarde: %d min" % (Tiempo.minuto - min0))
	j.ir_a("piso", "inicio"); await espera(0.4); ok(j.gps.aqui().distance_to(Vector2i(109, 34)) < 30, "en casa, el móvil te sitúa en tu portal: %s" % j.gps.aqui()); j.gps.quitar()
	# Guasa: contestar un mensaje, y dejar a alguien a medias
	var antes: Array = [Partida.mundo.get("mensajes", {}).duplicate(true), Partida.mundo.minuto, Partida.mundo.agenda.duplicate(true)]; Partida.mundo.agenda.clear(); Partida.mundo.minuto = Tiempo.de_fecha("2027-01-12", "12:10")
	var id: String = Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return Webs._publico(x))[3]; Chats.apuntar(id); Partida.mundo.mensajes = {"ya": Catalogo.todas("mensaje").keys(), "sin": ["comunidad_1", "chat/" + id]}
	j.sacar_movil(); await espera(0.3); await pulsa("actuar"); await espera(0.3); ok(j.movil.app is GuasaMovil and Mensajes.pendientes().size() == 1, "el aviso abre lo que te han escrito"); var g := j.movil.app as GuasaMovil
	for _k in 60:
		if g._chat._ops: break
		await pulsa("actuar"); await espera(0.1)
	await pulsa("actuar"); ok(g._chat._ops.size() > 1, "una pulsación de más no elige por ti"); await espera(0.3)
	ok(g._chat._ops.size() > 1 and Chats.hablado(id).l.size() > 0, "escribe y espera que contestes"); await pulsa("actuar"); await espera(0.1); ok(Chats.hablado(id).l.any(func(x: Array) -> bool: return x[0] == "Tú"), "y contestas")
	await pulsa("movil"); await espera(0.6); ok(j.movil == null and not j.ocupado and Chats.hablados().size() >= 1, "lo guardas a media conversación y no pasa nada")
	j.sacar_movil("guasa"); await espera(0.3); await pulsa("correr"); await espera(0.1); ok(j.movil.app.titulo == "Agenda" and j.movil.app.filas.size() == Chats.contactos().size(), "la agenda"); await pulsa("atras"); await app(Hebras.nombre(id)); await espera(0.2); ok((j.movil.app as GuasaMovil)._donde == "chat", "se retoma lo hablado"); await pulsa("atras"); await pulsa("atras"); await pulsa("atras"); await espera(0.5)
	# internet: seguir un enlace, volver, buscar con el teclado de verdad y con el de la pantalla
	j.sacar_movil("navega"); await espera(0.3); var w := j.movil.app as NavegaMovil; await app("Corrala"); ok(w._pagina.sitio == "corrala", "sigue un enlace: %s" % w._pagina.sitio); await pulsa("atras"); ok(w._pagina.sitio == "que" and w.teclado == null, "y vuelve")
	await pulsa("correr"); for c in "trastero": await pulsa_letra(c)
	ok(w.teclado != null and w.teclado.texto == "trastero", "se teclea sin que las teclas hagan otra cosa: «%s»" % (w.teclado.texto if w.teclado else "")); await pulsa_letra("\n"); ok(w.teclado == null and w.filas.any(func(f: Dictionary) -> bool: return f.get("n", "").begins_with("Trastero")), "y lo encuentra")
	await pulsa("correr"); await pulsa("abajo"); await pulsa("actuar"); ok(w.teclado.texto == "a", "con la cruceta también: «%s»" % w.teclado.texto); await pulsa("atras"); ok(w.teclado == null and j.movil != null, "atrás solo cierra el teclado"); await pulsa("movil"); await espera(0.3)
	# la cámara no deja andar y lo que se guarda es tuyo; aquí no hay pantalla que fotografiar, así que la foto se hace a mano
	j.sacar_movil("camara"); await espera(0.3); ok(j.apunta, "con la cámara se puede mirar"); await pulsa("actuar"); await espera(0.5); var im := Image.create(300, 400, false, Image.FORMAT_RGBA8); im.fill(Color.RED)
	for k in Fotos.TOPE + 3: Fotos.guarda(im.duplicate())
	ok(Fotos.libro().size() == Fotos.TOPE and Fotos.ultima() != null and Fotos.ultima().get_width() == Fotos.TAM.x, "las fotos no crecen sin fin: %d" % Fotos.libro().size()); await pulsa("correr"); await espera(0.1); ok(j.movil.app is FotosMovil and not j.apunta, "de la cámara a las fotos"); await pulsa("correr"); ok(Fotos.libro().size() == Fotos.TOPE - 1, "se borra una"); await pulsa("movil"); await espera(0.3)
	# si pasa algo gordo, se guarda solo; y sin móvil encima no hay móvil
	j.sacar_movil("calendario"); await espera(0.3); j._pendiente = "escena/despertar"; await espera(0.5); ok(j.movil == null, "una llamada a la puerta lo guarda"); await libre()
	var mano: Dictionary = Partida.personaje.cosas.duplicate(true); Partida.personaje.cosas = {"puesto": {}, "manos": []}; await j.sacar_movil(); ok(j.movil == null and not j.ocupado, "sin móvil encima, nada"); Partida.personaje.cosas = mano
	Partida.mundo.mensajes = antes[0]; Partida.mundo.minuto = antes[1]; Partida.mundo.agenda = antes[2]; Partida.mundo.erase("fotos"); ok(not Tiempo.a_ritmo_real and not j.apunta, "el reloj vuelve a su paso")

func _informe() -> void:
	## El archivo que carlos puede mandar cuando vea algo raro.
	var r := Informe.guardar(Image.create(4, 4, false, Image.FORMAT_RGB8)); var z := ZIPReader.new(); ok(z.open(r) == OK, "guarda un informe"); var f := z.get_files()
	ok("informe.txt" in f and "pantalla.png" in f and "auto.wod" in f and z.read_file("informe.txt").get_string_from_utf8().contains("\"objetos\":") and z.read_file("informe.txt").get_string_from_utf8().contains("Sitio: "), "con la pantalla, la partida y dónde estabas: %s" % [f]); z.close(); DirAccess.remove_absolute(r)

func _portal() -> void:
	# escaleras andando contra ellas, portal, calle, patio y vuelta en ascensor
	await pon(12, 3, "arriba"); await anda("arriba", 0.4); await libre(); await espera(0.6); ok(j.vista.datos.id == "planta1", "baja por las escaleras: " + j.vista.datos.id)
	await pon(12, 3, "arriba"); await anda("arriba", 0.4); await libre(); await espera(0.6); ok(j.vista.datos.id == "portal", "llega al portal")
	await pon(5, 5, "arriba"); await anda("arriba", 0.8); await libre(); await espera(0.6); ok(j.vista.datos.id == "manzana" and j.vista.datos.sala(j.jugador.actor.casilla) == "Rafael Pérez de Guzmán", "sale a la calle")
	# la imagen no tiembla: el personaje ocupa siempre el mismo píxel de la pantalla
	await pon(96, 32, "derecha"); Input.action_press("derecha"); Input.action_press("correr"); await espera(0.3); var dif := {}
	for _n in 60: await get_tree().process_frame; dif[(j.jugador.actor.position - j.vista.get_viewport().get_camera_2d().get_screen_center_position()).round()] = true
	Input.action_release("derecha"); Input.action_release("correr"); ok(dif.size() == 1, "la cámara sigue sin temblar: %s" % [dif.keys()])
	# las cancelas están cerradas: se abren con tu llave, y la gente no pasa
	ok(j.vista.datos.camino(Vector2i(65, 33), Vector2i(70, 60)).is_empty(), "nadie cruza el patio desde la calle sin llave")
	await pon(65, 34, "abajo"); await anda("abajo", 0.4); await libre(); await anda("abajo", 5.0); ok(j.vista.datos.sala(j.jugador.actor.casilla) == "Patio de la comunidad", "abre la verja de la calle: %s" % j.jugador.actor.casilla)
	await pon(65, 92, "abajo"); await anda("abajo", 0.6); await libre(); await espera(0.3); ok(j.vista.datos.sala(j.jugador.actor.casilla) == "El callejón", "y la del callejón: %s" % j.jugador.actor.casilla)
	await pon(65, 95, "arriba"); await anda("arriba", 0.4); await libre(); await espera(0.3); ok(j.vista.datos.sala(j.jugador.actor.casilla) == "Verja del callejón", "y vuelve a entrar por ella: %s" % j.jugador.actor.casilla)
	# la gente cruza la calle sin atascarse
	var antes: Array = [Partida.mundo.minuto, Partida.mundo.agenda.duplicate(true)]; Partida.mundo.agenda.clear()
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-08", "07:30"); j.ir_a("manzana", "portal"); await espera(1.0); var n := j.vista.vecinos.size(); var andan := 0
	var sitios := {}
	for id in j.vista.vecinos: sitios[id] = j.vista.vecinos[id].position
	await espera(2.0)
	for id in j.vista.vecinos: if sitios.has(id) and j.vista.vecinos[id].position != sitios[id]: andan += 1
	ok(n > 2 and andan > 1, "hay gente de camino al trabajo: %d, andando %d" % [n, andan])
	Partida.mundo.minuto = antes[0]; Partida.mundo.agenda = antes[1]
	await pon(109, 53, "arriba"); await anda("arriba", 0.6); await libre(); await espera(0.6); ok(j.vista.datos.id == "portal", "entra al portal por el patio")
	# las dos puertas que hay por dentro: la del patio, detrás del ascensor, y la de madera junto a los buzones, que baja a las cocheras andando
	await pon(5, 13, "abajo"); await anda("abajo", 0.6); await libre(); await espera(0.6); ok(j.vista.datos.sala(j.jugador.actor.casilla) == "Patio de la comunidad", "sale al patio por detrás del ascensor: %s" % j.vista.datos.id)
	j.ir_a("portal", "inicio"); await espera(0.3); await pon(1, 8, "arriba"); await anda("arriba", 0.3); await anda("izquierda", 0.6); await libre(); await espera(0.6); ok(j.vista.datos.id == "bajada", "la puerta de madera da a la escalera de las cocheras: " + j.vista.datos.id)
	await pon(2, 4, "abajo"); await anda("abajo", 0.6); await libre(); await espera(0.6); ok(j.vista.datos.id == "cocheras", "y por ella se baja: " + j.vista.datos.id)
	await anda("arriba", 0.1); j.ir_a("bajada", "sube"); await espera(0.3); await pon(3, 3, "derecha"); await anda("derecha", 0.8); await libre(); await espera(0.6); ok(j.vista.datos.id == "portal", "y se vuelve al portal: " + j.vista.datos.id)
	await pon(2, 9, "abajo"); await pulsa("actuar"); await elige("Cocheras"); await espera(2.2); await libre(); ok(j.vista.datos.id == "cocheras", "baja a las cocheras en ascensor")
	await pon(38, 3, "arriba"); await anda("arriba", 0.4); await libre(); await espera(0.6); ok(j.vista.datos.id == "manzana", "sale por la rampa")
	j.ir_a("cocheras", "ascensor"); await espera(0.3); await pon(7, 3, "arriba"); await pulsa("actuar"); await elige("Azotea"); await espera(2.2); await libre(); ok(j.vista.datos.id == "azotea", "sube a la azotea")
	ok(j.mirador != null and j.pantalla.sitio == "alto" and j.mirador.vecinos.size() >= 0, "y desde arriba se ve el barrio"); var z0 := j.pantalla._meta; await pulsa("alejar"); await espera(0.3); ok(j.pantalla._meta < z0, "alejar la vista: %s → %s, ventana %s, ocupado %s" % [z0, j.pantalla._meta, j.pantalla.ventana, j.ocupado]); await pulsa("acercar"); await pulsa("acercar"); await espera(0.3); ok(j.pantalla._meta > z0 - 1, "acercarla"); await pulsa("alejar"); await espera(0.3)
	await pon(17, 12, "arriba"); await pulsa("actuar"); await elige("Segunda"); await espera(2.2); await libre(); ok(j.vista.datos.id == "rellano", "y vuelve a la segunda planta")

func _guion(_q: PackedStringArray) -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre()
	ok(j.vista.datos.id == "piso" and Partida.personaje.nombre == "Alex", "empieza la partida en el piso")
	var c0 := j.jugador.actor.casilla
	await anda("abajo", 1.0); ok(j.jugador.actor.casilla.y > c0.y and j.vista.datos.pisable(j.jugador.actor.casilla), "anda con pulsaciones")
	await anda("abajo", 2.0); ok(j.jugador.actor.casilla.y == 18, "se detiene en la pared")
	await _pasillos(); await _carrera(); 
	await _ojos()
	await _en_la_mano(); await _movil()
	_informe()
	# leer el mensaje del móvil
	await pon(27, 14, "arriba"); ok(j.jugador.objetivo.get("nombre", "") == "Móvil", "ve el móvil"); await pulsa("actuar"); await elige("Escucharlo"); await libre(); ok(Partida.hecho("llamada_oida", false), "escucha el mensaje")
	# hablar con Toñi
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-01", "09:00"); await pon(5, 22, "arriba"); await pulsa("actuar"); await elige("Salir"); await libre(); await espera(0.8)
	ok(j.vista.datos.id == "rellano" and j.vista.vecinos.has("toni"), "sale al rellano y Toñi está")
	var v: Actor = j.vista.vecinos.toni; v.puesto = Vector2i(-1, -1); await espera(0.5)
	j.jugador.actor.colocar(v.casilla + Vector2i.DOWN, "arriba"); await espera(0.2); await pulsa("actuar"); await elige("¿Sabe algo"); await elige("Me ha llamado"); await elige("¿Oyó algo"); await elige("Nada"); await libre()
	ok(Partida.hecho("toni_sabe", false) and Poblacion.relacion("toni", "jugador", "confianza") == 14, "Toñi cuenta lo que oyó y te coge aprecio")
	# mientras se habla o se mira un menú, el mundo está parado del todo
	v.puesto = v.casilla + Vector2i(0, 3); await espera(0.4); await pulsa("menu"); await espera(0.2); var donde := v.position; var hora_antes := Tiempo.minuto; await espera(1.5)
	ok(v.position == donde and Tiempo.minuto == hora_antes, "con un menú abierto no se mueve nadie ni corre el reloj"); await pulsa("atras"); await libre()
	# se va sola a su hora
	v.puesto = v.casilla; Partida.mundo.minuto = Tiempo.de_fecha("2027-01-01", "10:29"); Tiempo.avanzar(1); await espera(6.0); ok(not j.vista.vecinos.has("toni"), "Toñi se marcha andando a su hora")
	# pausa completa
	await pulsa("menu"); await elige("Diario"); await espera(0.2); await pulsa("actuar"); await espera(0.2); await elige("Conocidos"); await espera(0.2); await pulsa("atras"); await espera(0.2)
	await elige("Guardar"); await elige("Partida 1"); await espera(0.2); await elige("Seguir"); await espera(0.2); ok(not j.ocupado and not Guardado.cabecera("1").is_empty(), "pausa, diario, conocidos y guardar")
	# a casa, echar la cadena y dormir hasta los golpes
	await _portal()
	await pon(5, 3, "arriba"); await pulsa("actuar"); await elige("Entrar"); await libre(); ok(j.vista.datos.id == "piso", "vuelve a casa")
	await pon(5, 22, "arriba"); await pulsa("actuar"); await elige("Echar la cadena"); await libre()
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-02", "01:00")
	await pon(27, 15, "derecha"); await pulsa("actuar"); await elige("Dormir"); await elige("Abrir la puerta"); await libre()
	ok(Partida.hecho("golpes_vividos", false) and Tiempo.hora_texto() == "08:38", "con la cadena sobrevive: " + Tiempo.hora_texto())
	await pon(5, 22, "arriba"); await pulsa("actuar"); await elige("Quitar la cadena"); await libre(); await espera(1.0); ok(j.vista.datos.id == "rellano", "sale de nuevo")
	# cargar la partida 1, y esta vez sin cadena: muere
	await pulsa("menu"); await elige("Cargar"); await elige("Partida 1"); await espera(1.0); await libre()
	ok(not Partida.hecho("golpes_vividos", false) and j.vista.datos.id == "rellano", "cargar devuelve el mundo anterior")
	await pon(5, 3, "arriba"); await pulsa("actuar"); await elige("Entrar"); await libre(); Partida.mundo.minuto = Tiempo.de_fecha("2027-01-02", "01:00")
	await pon(27, 15, "derecha"); await pulsa("actuar"); await elige("Dormir"); await elige("Abrir la puerta"); await espera(0.5)
	while j.dialogo.abierto: await pulsa("actuar")
	await espera(3.0); ok(not Partida.personaje.vivo, "sin cadena, muere"); await elige("Cargar la última"); await espera(1.5); await libre()
	ok(Partida.personaje.vivo and Tiempo.hora_texto().begins_with("01:0") and j.vista != null, "tras morir vuelve al último guardado: " + Tiempo.hora_texto())
	print("RECORRIDO: %d fallos" % mal)
