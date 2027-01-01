extends "res://tests/capturas.gd"
## Juega de verdad, con pulsaciones, los caminos principales: cadena y sobrevivir, morir y cargar, pausa y guardado.
var mal := 0
func ok(c: bool, q: String) -> void:
	print(("  bien: " if c else "  FALLO: ") + q)
	if not c: mal += 1

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	super()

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

func _guion(_q: PackedStringArray) -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre()
	ok(j.vista.datos.id == "piso" and Partida.personaje.nombre == "Alex", "empieza la partida en el piso")
	var c0 := j.jugador.actor.casilla
	await anda("abajo", 1.0); ok(j.jugador.actor.casilla.y > c0.y and j.vista.datos.pisable(j.jugador.actor.casilla), "anda con pulsaciones")
	await anda("abajo", 2.0); ok(j.jugador.actor.casilla.y == 18, "se detiene en la pared")
	# leer el mensaje del móvil
	await pon(27, 14, "arriba"); ok(j.jugador.objetivo.get("nombre", "") == "Móvil", "ve el móvil"); await pulsa("actuar"); await elige("Escucharlo"); await libre(); ok(Partida.hecho("llamada_oida", false), "escucha el mensaje")
	# hablar con Toñi
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-01", "09:00"); await pon(5, 22, "arriba"); await pulsa("actuar"); await elige("Salir"); await libre(); await espera(0.8)
	ok(j.vista.datos.id == "rellano" and j.vista.vecinos.has("toni"), "sale al rellano y Toñi está")
	var v: Actor = j.vista.vecinos.toni; v.puesto = Vector2i(-1, -1); await espera(0.5)
	j.jugador.actor.colocar(v.casilla + Vector2i.DOWN, "arriba"); await espera(0.2); await pulsa("actuar"); await elige("¿Sabe algo"); await elige("Me ha llamado"); await elige("¿Oyó algo"); await elige("Nada"); await libre()
	ok(Partida.hecho("toni_sabe", false) and Poblacion.relacion("toni", "jugador", "confianza") == 14, "Toñi cuenta lo que oyó y te coge aprecio")
	# se va sola a su hora
	v.puesto = v.casilla; Partida.mundo.minuto = Tiempo.de_fecha("2027-01-01", "10:29"); Tiempo.avanzar(1); await espera(6.0); ok(not j.vista.vecinos.has("toni"), "Toñi se marcha andando a su hora")
	# pausa completa
	await pulsa("menu"); await elige("Diario"); await espera(0.2); await pulsa("actuar"); await espera(0.2); await elige("Conocidos"); await espera(0.2); await pulsa("atras"); await espera(0.2)
	await elige("Guardar"); await elige("Partida 1"); await espera(0.2); await elige("Seguir"); await espera(0.2); ok(not j.ocupado and not Guardado.cabecera("1").is_empty(), "pausa, diario, conocidos y guardar")
	# a casa, echar la cadena y dormir hasta los golpes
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
	get_tree().quit(1 if mal else 0)
