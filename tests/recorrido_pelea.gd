extends "res://tests/recorrido.gd"
## Peleas en la calle con pulsaciones de verdad: se sube la guardia delante de quien pase, se pega hasta que no quede nadie y se mira cómo queda todo.
## tests/recorrido_pelea.tscn -- [cuántas]
var cuenta := {}

func suma(k: String) -> void: cuenta[k] = cuenta.get(k, 0) + 1

func foto(n: String, k := 4) -> void: if DisplayServer.get_name() != "headless": await super(n, k)

func _cerca() -> Actor:
	var mejor: Actor = null; var l := 1e9
	for v: Actor in j.vista.vecinos.values():
		var r := v.pies().distance_to(j.jugador.actor.pies()); if r < l and v.caido == "" and not v.mandado: mejor = v; l = r
	return mejor

func _sano() -> void:
	## Nada a medias: ni gente repetida, ni nadie que crea que sigue peleando, ni el reloj a otro paso.
	var v := j.vista; ok(j.lid == null and j.hud.lid == null and not Tiempo.a_ritmo_real, "se ha acabado para todos"); ok(v.rivales.is_empty(), "sin rivales olvidados")
	var ya := {}
	for a in v.orden.get_children():
		if not a is Actor or a.is_queued_for_deletion() or a == j.jugador.actor: continue
		if ya.has(a.ficha_id): ok(false, "%s está dos veces" % a.ficha_id)
		ya[a.ficha_id] = true; if a.lucha != null: ok(false, "%s sigue en guardia" % a.ficha_id)
		if not (v.vecinos.has(a.ficha_id) or v.tendidos.has(a.ficha_id)): ok(false, "%s no es de nadie" % a.ficha_id)
	ok(Salud.problemas(Partida.personaje).is_empty(), "heridas posibles")

func _una(n: int) -> void:
	var p := Partida.personaje; p.erase("salud"); p.vivo = true; p.casilla = [[104, 31], [60, 31], [44, 82], [100, 34]][n % 4]; Partida.mundo.erase("patrulla")
	p.cosas.manos = [Equipo.nuevo("navaja")] if n % 3 == 2 else []; await hora("2027-01-%02d" % (8 + n % 5), ["18:10", "12:30", "20:40", "23:50", "10:15"][n % 5]); j.ir_a("manzana", ""); await espera(0.5)
	var a := _cerca(); if a == null: suma("nadie"); return
	var id := a.ficha_id; var q := a.casilla + Vector2i(-1, 0); if not j.vista.datos.pisable(q): q = a.casilla + Vector2i(1, 0)
	a.quieto = true; j.jugador.actor.colocar(q if j.vista.datos.pisable(q) else a.casilla + Vector2i(0, 1)); await espera(0.1)
	var r := a.pies() - j.jugador.actor.pies(); j.jugador.actor.mirar(("derecha" if r.x > 0 else "izquierda") if absf(r.x) > absf(r.y) else ("abajo" if r.y > 0 else "arriba")); a.quieto = false
	var hubo := Tiempo.minuto; await pulsa("cubrirse"); ok(j.lid != null, "se sube la guardia"); if j.lid == null: return
	var yo := j.lid.yo; var dados := {}      # a quien de verdad se le ha dado, que es quien tiene que acordarse
	j.lid.reglas.suceso.connect(func(que: String, q: Dictionary) -> void:
		suma("· " + que); if que == "golpe" and q.get("de") == yo: dados[q.a.id] = true)
	var t := 0.0; var papeles := {}; var primero := ""
	while j.lid and t < 120.0:      # contra tres a la vez, cansados, puede pasar del minuto
		if j.lid.rival() and j.lid.rival().pos.distance_to(j.lid.yo.pos) > 1.3:
			var h: Vector2 = j.lid.rival().pos - j.lid.yo.pos; var d := ("derecha" if h.x > 0 else "izquierda") if absf(h.x) > absf(h.y) else ("abajo" if h.y > 0 else "arriba")
			Input.action_press(d); await espera(0.2); Input.action_release(d); t += 0.2
		if j.lid and (t < 1.0 or j.lid.rival()): await pulsa("pegar", 0.05 if randf() < 0.6 else 0.3); t += 0.3
		await espera(0.25); t += 0.25
		for x: String in j.pendencia._papel: if not papeles.has(x): papeles[x] = j.pendencia._papel[x].que
		if j.lid and primero == "" and j.lid.cerebros: primero = j.lid.cerebros[0].yo.estado
		if n == 0 and absf(t - 3.0) < 0.3: await foto("calle_pelea")
	if j.lid: print("  así estaba: ", Salud.nivel(p), " ", j.lid.yo.estado, " ", j.lid.yo.pos, " parada ", j.lid.parada, " ocupado ", j.ocupado, " ", j.lid.cerebros.map(func(c: Cerebro) -> Array: return [c.yo.id, c.yo.estado, c.yo.pos, c.yo.ve if "ve" in c.yo else ""]))
	ok(t < 120.0, "la pelea %d se acaba sola" % n); ok(Tiempo.minuto - hubo <= 2, "en una pelea el reloj va a ritmo real: %d min" % (Tiempo.minuto - hubo))
	for x in papeles: suma("testigo " + papeles[x])
	await espera(0.1)
	if Partida.en_juego and Partida.personaje.vivo and Salud.nivel(p) < 7:
		_sano(); if not j.pendencia.se_puede(id): suma("menor"); ok(Cuerpos.estado(id) == "bien" and not j.vista.tendidos.has(id), id + " no es mayor de edad y sale herido")
		else:
			for x: String in dados: ok(not Vida.recuerda(x, p.id).is_empty() or Cuerpos.estado(x) == "muerto", "%s se acuerda: %s" % [x, Vida.recuerda(x, p.id)])
			suma("víctima " + Cuerpos.estado(id))
		await espera(16.0); await libre(); ok(j.pendencia._papel.is_empty(), "a los dieciséis segundos cada uno sigue a lo suyo: %s" % [j.pendencia._papel]); ok(not j.vista.vecinos.values().any(func(v: Actor) -> bool: return v.mandado), "y nadie se queda plantado")
		if j.lid == null and not j.ocupado:
			var lejos := 0.0; var de := j.jugador.actor.pies()
			for d in ["izquierda", "derecha", "arriba", "abajo"]: Input.action_press(d); await espera(0.3); Input.action_release(d); lejos = maxf(lejos, j.jugador.actor.pies().distance_to(de))
			ok(lejos > 6.0 or Salud.nivel(p) >= 6, "y se puede andar: %.0f" % lejos)
	else:
		suma("tú caes"); await espera(5.0)
		if not Partida.en_juego: suma("tú mueres"); await espera(2.5); await pulsa("abajo"); await pulsa("actuar"); await espera(2.0); await _empezar()
		else: await libre(); ok(Salud.nivel(Partida.personaje) < 7 and not j.ocupado, "se vuelve en sí: %s" % [Partida.personaje.get("salud")])

func _seto() -> void:
	## Con un seto entre los dos, quien quiere pegarte da la vuelta; no se queda empujando contra él.
	for k in 3:
		j.ir_a("manzana", "portal"); await espera(0.4); var v := j.vista; var c: Vector2i = [Vector2i(76, 64), Vector2i(77, 68), Vector2i(57, 65)][k]; var otro: Vector2i = [Vector2i(77, 67), Vector2i(76, 64), Vector2i(59, 60)][k]
		c = _libre(c); otro = _libre(otro); j.jugador.actor.colocar(c); var g := Duelos.ficha("boxeadora", "rival"); var a := Actor.new(v, g.aspecto); a.ficha_id = "rival"; v.orden.add_child(a); a.colocar(otro)
		var l := Lid.new(v); j.add_child(l); j.lid = l; l.entra(j.jugador.actor, Partida.personaje, "punos", "yo", true); l.entra(a, g, "punos", "rival"); var t := 0.0
		while t < 12.0 and a.pies().distance_to(j.jugador.actor.pies()) > 32.0: await espera(0.1); t += 0.1
		ok(t < 12.0, "rodea lo que hay en medio y llega, %s desde %s: %.1f s" % [c, otro, t]); l.suelta(); l.queue_free(); j.lid = null; a.queue_free(); _sano(); await espera(0.1)

func _libre(c: Vector2i) -> Vector2i:
	for r in 6: for y in range(-r, r + 1): for x in range(-r, r + 1): if j.vista.datos.pisable(c + Vector2i(x, y)): return c + Vector2i(x, y)
	return c

func _empezar() -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre()

func _guion(q: PackedStringArray) -> void:
	seed(7); await _empezar(); Ajustes.valores.vista = 0; var n := int(q[0]) if q.size() else 10
	await _seto()
	for k in n: await _una(k)
	print("  ", cuenta); print("RECORRIDO: %d fallos" % mal)
