extends "res://tests/recorrido.gd"
## Con pulsaciones, lo que salió en la revisión a fondo: las pestañas de la pausa con mucha gente conocida, y la pantalla de la muerte.

func estado() -> Estado:
	for c in j.capa_ui.get_children(): if c is Estado: return c
	return null

func foto(n: String, k := 4) -> void: if DisplayServer.get_name() != "headless": await super(n, k)

func _muerte() -> void:
	## Desde que llega hasta que eliges, no se puede hacer nada más.
	await pulsa("menu"); await elige("Guardar"); await elige("Partida 1"); await espera(0.2); await elige("Seguir"); await espera(0.2)
	Partida.mundo.minuto = Tiempo.de_fecha("2027-01-02", "01:00"); await pon(27, 15, "derecha"); await pulsa("actuar"); await elige("Dormir"); await elige("Abrir la puerta"); await espera(0.5)
	while j.dialogo.abierto: await pulsa("actuar")
	await espera(0.8); ok(not Partida.personaje.vivo and j.ocupado, "muerto, no se puede andar ni abrir nada: ocupado %s" % j.ocupado)
	await pulsa("menu"); await espera(0.3); ok(estado() == null, "ni sale el menú de pausa sobre la muerte")

func _guion(q: PackedStringArray) -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre()
	var ids: Array = Catalogo.todas("persona").keys().slice(0, 12); for k in ids.size(): Charla.anotar(ids[k]); Vida.sabe("jugador", 0, ids[k], "", 3, "jugador"); Poblacion.cambiar_relacion(ids[k], "jugador", "confianza", 20); Partida.personaje.diario.append("Nota número %d del diario, larga para que ocupe más de un renglón entero." % k)
	var n := Poblacion.conocidos("jugador").size(); print("  conocidos: %d" % n)
	await pulsa("menu"); await espera(0.2); var caras := func() -> int: return estado().get_children().filter(func(c: Node) -> bool: return c is Retrato and not c.is_queued_for_deletion()).size()
	ok(caras.call() == 1, "en la pausa sale tu retrato"); await foto("pausa")
	await elige("Conocidos"); await espera(0.2); ok(caras.call() == mini(4, n), "en Conocidos, las caras de tus conocidos: %d" % caras.call()); await foto("conocidos")
	for _k in 20: await pulsa("abajo")
	ok(estado()._desde == maxi(0, n - 4), "y se llega hasta el último: %d" % estado()._desde); await foto("conocidos_abajo")
	await pulsa("atras"); await espera(0.2); await elige("Diario"); await espera(0.2); ok(caras.call() == 0, "el diario, sin retratos encima"); await foto("diario")
	for _k in 20: await pulsa("arriba")
	ok(estado()._desde > 0, "y se puede volver a la primera nota"); await foto("diario_arriba")
	await pulsa("atras"); await espera(0.2); ok(caras.call() == 1, "y al volver, otra vez el tuyo"); await elige("Seguir"); await espera(0.3); ok(not j.ocupado, "se cierra la pausa")
	if "muerte" in q: await _muerte()
	print("RECORRIDO: %d fallos" % mal)
