extends "res://tests/recorrido.gd"
## Con pulsaciones: duelos de principio a fin y sin tocar lo guardado; y abrir, coger, soltar y vestirse en la partida.

func _hay() -> Dictionary:
	## Cuántas cosas de cada clase hay entre lo que llevas y el suelo de casa.
	var r := Equipo.cuenta(Partida.personaje.cosas)
	for l: String in Partida.mundo.cosas: if l.begins_with("piso:"): for c: Dictionary in Partida.mundo.cosas[l].l: Equipo._suma(r, c)
	return r

func duelo(donde: int, yo := 1, rival := 2, mi_arma := 0, su_arma := 0) -> void:
	var d: Duelos = null
	for _n in 60:
		for c in j.capa_ui.get_children(): if c is Duelos and not c.is_queued_for_deletion(): d = c
		if d: break
		await espera(0.1)
	ok(d != null, "sale la pantalla de duelos")
	if d == null: return
	d.i = [yo, mi_arma, rival, su_arma, donde, donde % 3]; await espera(0.2); await pulsa("actuar"); await espera(2.0)
	ok(j.lid != null and not j.ocupado and Partida.suelta and j.lid.yo.en_pie(), "empieza el duelo en %s" % j.vista.datos.id)

func menu() -> Menu:
	for c in j.capa_ui.get_children(): if c is Menu and c.activo: return c
	return null

func hasta_el_final(s := 120.0) -> bool:
	for _n in int(s / 0.3):
		var m := menu()
		if m and m.ops[0].t == "Otra vez": return true
		await pulsa("pegar"); await espera(0.2)
	return false

func _duelos() -> void:
	await espera(1.4); var antes := DirAccess.get_files_at(Guardado.carpeta) if DirAccess.dir_exists_absolute(Guardado.carpeta) else PackedStringArray()
	for c in j.capa_ui.get_children(): if c is Menu and c.activo: c.i = 3
	await pulsa("actuar")
	# 1: azotea, a puñetazos hasta que acabe; menú rápido, pausa y las dos vistas por el camino
	await duelo(0); var m0 := Tiempo.minuto; var x0 := j.jugador.actor.position.x; await anda("izquierda", 0.3); ok(j.jugador.actor.position.x < x0 - 4, "te mueves mientras peleas: %.0f" % (j.jugador.actor.position.x - x0))
	for v in 2:
		var tira := [false, false]; var ver := func(que: String, q: Dictionary) -> void: if que == "prepara" and j.lid.yo in [q.get("a"), q.get("de")]: tira[0] = true
		j.lid.reglas.suceso.connect(ver); await espera(1.0); await raton(MOUSE_BUTTON_LEFT, 0.06); await espera(0.1); var mira := func() -> void: if j.lid and (j.lid.yo.estado == "bloquea" or not j.lid.yo.en_pie()): tira[1] = true
		get_tree().process_frame.connect(mira); for _k in 3: if not tira[1]: await raton(MOUSE_BUTTON_RIGHT, 1.2)
		get_tree().process_frame.disconnect(mira)      # apretado un rato: si te aturden justo entonces, cubre al recuperarte
		ok(tira[0], "el clic izquierdo pega, vista %d" % v); ok(tira[1], "y el derecho cubre (%s)" % j.lid.yo.estado); j.lid.reglas.suceso.disconnect(ver); await pulsa("vista"); await espera(0.3)
	await pulsa("pensar"); await espera(0.2); ok(menu() != null and j.lid.lento, "el menú rápido frena el tiempo"); await pulsa("atras"); await espera(0.2); ok(j.lid == null or not j.lid.lento, "y lo suelta al cerrarlo")
	await pulsa("menu"); await espera(0.2); var t0 := j.lid.yo.aliento; var p0: Vector2 = j.vista.rivales.values()[0].position if j.vista.rivales.size() else Vector2.ZERO; await espera(1.0); ok(menu() != null and j.lid.yo.aliento == t0 and (j.vista.rivales.is_empty() or j.vista.rivales.values()[0].position == p0), "la pausa lo para todo"); await pulsa("actuar"); await espera(0.3)
	await pulsa("vista"); await espera(0.3); ok(j.ojos.activa, "cambia de vista en plena pelea")
	ok(await hasta_el_final(), "el duelo termina"); ok(Tiempo.minuto == m0, "sin que corra el reloj del juego")
	await elige("Otra vez"); await espera(2.5); ok(j.lid != null and j.lid.yo.en_pie() and not j.ocupado, "otra vez, desde cero")
	# 2: rendirse desde la pausa; cambiar de sitio y pelear en todos
	await pulsa("menu"); await elige("Abandonar"); await espera(3.0); ok(menu() != null and menu().ops[0].t == "Otra vez", "abandonar acaba el duelo")
	for k in range(1, 5):
		await elige("Cambiar"); await espera(1.5); await duelo(k, k, (k + 2) % 6, k, 5 - k); ok(j.jugador.actor.cabe(j.jugador.actor._pos) and j.vista.rivales.size() == 1 and j.vista.rivales.values()[0].cabe(j.vista.rivales.values()[0]._pos), "los dos caben donde se ponen")
		await pulsa("pegar"); await espera(0.5); await pulsa("pensar"); await elige("Rendirte"); await espera(3.0); ok(menu() != null and menu().ops[0].t == "Otra vez", "rendirse acaba el duelo")
	await elige("Volver"); await espera(1.5); ok(menu() != null and menu().ops[1].t == "Nueva partida" and j.lid == null and not Partida.suelta and not j.hud.visible, "vuelve a la portada")
	ok((DirAccess.get_files_at(Guardado.carpeta) if DirAccess.dir_exists_absolute(Guardado.carpeta) else PackedStringArray()) == antes, "y no ha guardado nada")

func raton(b: int, s: float, antes_de_soltar := Callable()) -> void:
	## Un clic de verdad, por el mismo camino que el del jugador: si algo de la pantalla se lo queda, se nota.
	for p in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = p; e.position = Vector2(640, 360); e.global_position = e.position; e.button_mask = (1 << (b - 1)) if p else 0; Input.parse_input_event(e)
		await espera(s if p else 0.05)
		if p and antes_de_soltar.is_valid(): antes_de_soltar.call()

func inv() -> Inventario:
	for c in j.capa_ui.get_children(): if c is Inventario and not c.is_queued_for_deletion(): return c
	return null

func _cosas() -> void:
	for c in j.capa_ui.get_children(): if c is Menu and c.activo: c.i = 1
	await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre(); ok(j.vista.datos.id == "piso" and j.lid == null and not Partida.suelta, "después se empieza una partida normal")
	var mias := Equipo.cuenta(Partida.personaje.cosas); ok(mias.size() > 5, "empiezas con tus cosas: %d" % mias.size()); var todo := _hay(); var m0 := Tiempo.minuto
	await pulsa("inventario"); await espera(0.3); ok(inv() != null and j.ocupado, "se abre lo que llevas")
	if inv() == null: return
	inv().lado = 0; await pulsa("abajo"); await pulsa("arriba"); await pulsa("actuar"); await pulsa("actuar"); await espera(0.1); var lleva := Equipo.cuenta(Partida.personaje.cosas)
	ok(lleva != mias and _hay() == todo, "suelta dos cosas al suelo y siguen existiendo"); inv().lado = 1; await pulsa("abajo"); await pulsa("arriba"); await pulsa("actuar"); await espera(0.1); ok(Equipo.cuenta(Partida.personaje.cosas) != lleva and _hay() == todo, "y coge una")
	ok(Tiempo.minuto == m0, "con el tiempo parado"); await pulsa("atras"); await espera(0.3); ok(inv() == null and not j.ocupado, "se cierra")
	for _n in 90: await pulsa(["inventario", "actuar", "abajo", "derecha", "movil", "izquierda", "saltar", "atras", "arriba", "correr"][randi() % 10])
	for _n in 20:
		if inv(): await pulsa("atras"); await espera(0.1)
		elif menu(): await pulsa("atras"); await espera(0.1)
		elif j.ocupado: await espera(0.5); await pulsa("actuar" if j.dialogo._esperando else "atras")
	ok(not j.ocupado and inv() == null, "aporreando botones no se queda nada a medias"); ok(Guardado.guardar("2") and Guardado.cargar("2"), "y se guarda y se carga")

func _a_mano() -> void:
	## Cada acción con su gesto, con teclas de verdad y en las dos vistas.
	j.ir_a("piso", "inicio"); await espera(0.5); await libre()
	for vi in 2:
		Ajustes.valores.vista = vi; j.ojos.poner(vi == 1); var giro := func(g: float) -> void: j.ojos.giro = g
		await pon(18, 13, "arriba"); giro.call(0.0); await espera(0.2); var era := Luces.encendida("piso:salon"); await pulsa("actuar"); ok(j.jugador.actor.accion != null and Luces.encendida("piso:salon") == era, "la mano va hacia el interruptor, vista %d" % vi)
		await pulsa("actuar"); await espera(0.5); ok(Luces.encendida("piso:salon") != era and j.jugador.actor.accion == null, "llega, da la luz una sola vez y vuelve"); era = Luces.encendida("piso:salon")
		await pulsa("actuar", 0.02); Input.action_press("abajo"); await espera(0.5); Input.action_release("abajo"); await espera(0.2); ok(Luces.encendida("piso:salon") == era and j.jugador.actor.accion == null, "si te vas antes de llegar, no la das")
		await pon(10, 18, "arriba"); giro.call(0.0); await espera(0.2); var m0 := Tiempo.minuto; await pulsa("actuar"); await elige("Sentarte"); await espera(0.9); ok(j.jugador.actor.accion != null and j.jugador.actor.accion.id == "sentar", "se sienta en el sofá"); await libre(); await espera(1.2)
		ok(Tiempo.minuto >= m0 + 60 and j.jugador.actor.accion == null and j.jugador.actor.cabe(j.jugador.actor._pos), "pasa la hora y se levanta donde estaba")
		await pon(10, 14, "arriba"); giro.call(0.0); await espera(0.2); var tv: bool = Partida.hecho("apagada_tele", false); await pulsa("actuar"); await elige("Encenderla" if tv else "Apagarla"); ok(bool(Partida.hecho("apagada_tele", false)) == tv, "la tele no cambia hasta que llega la mano")
		if tv: await elige("Cambiar de canal"); await elige("Dejarla de fondo")
		await libre(); await espera(0.6); ok(bool(Partida.hecho("apagada_tele", false)) != tv, "y cambia al llegar")
		await pulsa("linterna"); await espera(0.5); ok(j.linterna and j.jugador.actor.accion != null and j.jugador.actor.accion.id == "linterna", "la linterna se lleva en la mano"); await anda("abajo", 0.5); ok(j.jugador.actor.accion != null, "también andando")
		await pulsa("inventario"); await espera(0.4); ok(inv() != null, "con la linterna en la mano se abre lo demás"); await pulsa("atras"); await espera(0.8); ok(j.jugador.actor.accion != null and j.jugador.actor.accion.id == "linterna", "y luego la vuelve a coger"); await pulsa("linterna"); await espera(0.6); ok(not j.linterna and j.jugador.actor.accion == null, "y la guarda")
		await pon(1, 14, "arriba"); giro.call(0.0); await espera(0.2); await pulsa("inventario"); await espera(0.6); ok(inv() != null and j.jugador.actor.accion != null and j.jugador.actor.accion.id == "registrar", "las manos, en la nevera mientras miras dentro"); await pulsa("atras"); await espera(0.6); ok(j.jugador.actor.accion == null and not j.ocupado, "y la cierra")
	Ajustes.valores.vista = 0; j.ojos.poner(false)

func _guion(_q: PackedStringArray) -> void:
	seed(4); await espera(1.4)
	if not "cosas" in _q: await _duelos()
	await _cosas(); await _a_mano()
	print("RECORRIDO DE COSAS: %d fallos" % mal)
