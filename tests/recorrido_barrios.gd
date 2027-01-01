extends "res://tests/recorrido.gd"
## De un barrio a otro, con pulsaciones de verdad y en las dos vistas: se cruza la raya sin saltos, se vuelve, el móvil guía y se guarda allí.
func _sitio() -> Vector2: return Ciudad.de_mapa(j.vista.datos.id).a_mundo(j.jugador.actor.pies() / 16.0)

func _salidas(de: String, a: String) -> Array: return Ciudad.de_mapa(de).salidas.filter(func(s: Array) -> bool: return s[0] == a)

func cruza(de: String, a: String, n: int, otra := 0) -> void:
	## Se pone un poco antes de la raya y anda hacia ella hasta cambiar de mapa.
	var s: Array = _salidas(de, a)[n]; var m := MapaDatos.de(de); var fin := Vector2i(int(s[1]), int(s[2])); var z := Ciudad.de_mapa(de)
	var ini := Vector2i(99999, 0)
	for r in range(7, 16):
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var c := fin + d * r; var recto := range(r + 1).all(func(k: int) -> bool: return m.pisable(fin + d * k))
			if ini.x == 99999 and recto and Ciudad.dueno(z.a_mundo(Vector2(c) + Vector2(0.5, 0.5))) == z: ini = c
	if ini.x == 99999:                                       # por esta no se llega en línea recta: la siguiente
		if otra < 40: await cruza(de, a, (n + 1) % _salidas(de, a).size(), otra + 1)
		else:                                                  # una esquina, con rodeos: basta con que haya camino
			var e: Array = m.ficha.entradas.inicio; ok(a != de and not m.camino(Vector2i(int(e[0]), int(e[1])), fin, true).is_empty(), "%s: se llega dando un rodeo hasta %s" % [de, a])
		return
	j.ir_a(de, "inicio"); Partida.personaje.casilla = [ini.x, ini.y]; j.ir_a(de, ""); j.vista.vecinos.clear(); await espera(0.3); var v := Vector2(fin - ini); var dir := ("derecha" if v.x > 0 else "izquierda") if absf(v.x) > absf(v.y) else ("abajo" if v.y > 0 else "arriba")
	j.jugador.actor.mirar(dir); if j.ojos.activa: j.ojos.giro = {"arriba": 0.0, "izquierda": PI / 2, "abajo": PI, "derecha": -PI / 2}[dir]
	for _k in 6000:
		if MapaDatos.listo(a) and not j.paso._leyendo.has(a): break
		OS.delay_msec(5); await get_tree().process_frame
	if OS.get_cmdline_user_args().has("fotos"): await _ciudad(); RenderingServer.render_loop_enabled = true; await foto("%s_%d_%d_antes" % [de, n, int(j.ojos.activa)])
	var tecla := "arriba" if j.ojos.activa else dir; var antes := _sitio(); var mundo := j.ojos.giro + z.giro; Input.action_press(tecla); var salto := 0.0
	for _k in 60 * 8:
		await get_tree().process_frame; var q := _sitio(); salto = maxf(salto, q.distance_to(antes)); antes = q
		if j.vista.datos.id == a and not j.ocupado: break
	Input.action_release(tecla); var b := j.vista.datos.id; var esquina: bool = b != de and b != a and Ciudad.dueno(_sitio()) == Ciudad.de_mapa(b)      # donde se juntan tres barrios se puede acabar en el tercero
	ok(b == a or esquina, "%s, salida %d: se pasa a %s andando (de %s hacia %s, acaba en %s de %s)" % [de, n, a, ini, fin, j.jugador.actor.casilla, j.vista.datos.id]); ok(salto < 2.4, "sin dar un salto al cruzar: %.2f m" % salto)
	if j.ojos.activa: ok(absf(angle_difference(mundo, j.ojos.giro + Ciudad.de_mapa(j.vista.datos.id).giro)) < 0.02, "se sigue mirando al mismo sitio")
	if OS.get_cmdline_user_args().has("fotos"): await _ciudad(); await foto("%s_%d_%d_despues" % [de, n, int(j.ojos.activa)])
	await espera(1.0); ok(j.vista.datos.id == b, "y no rebota"); ok(j.vista.datos.pisable(j.jugador.actor.casilla), "con los pies en el suelo")

func _guion(_q: PackedStringArray) -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre(); await hora("2027-01-08", "12:10")
	var zs := Ciudad.zonas().filter(func(z: Ciudad.Zona) -> bool: return z.mapa != "")
	var pide := Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return Ciudad.de_mapa(x) != null)      # solo los que salen de esos barrios
	for v in 2:
		Ajustes.valores.vista = v; Ajustes.poner("vista", v)
		for z: Ciudad.Zona in zs:
			if not pide.is_empty() and not z.mapa in pide: continue
			var a := {}
			for s in z.salidas: a[s[0]] = true
			for o: String in a: var l := _salidas(z.mapa, o).size(); for n in ([0, l / 2] if v == 0 else [l / 3]): await cruza(z.mapa, o, n); MapaDatos.soltar(["manzana", j.vista.datos.id])
	print("RECORRIDO DE BARRIOS: %d fallos" % mal); get_tree().quit(1 if mal else 0)
