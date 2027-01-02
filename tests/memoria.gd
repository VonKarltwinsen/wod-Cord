extends "res://tests/capturas.gd"
## ¿Se queda memoria por el camino? Repite muchas veces todo lo que crea y destruye cosas y mira si la cuenta deja de subir.
## Se pasa en el juego exportado de verdad: tests/memoria.sh [vueltas]
const INTERIORES := [["piso", "inicio"], ["rellano", "puerta"], ["portal", "ascensor"], ["bajada", "inicio"], ["cocheras", "ascensor"], ["azotea", "ascensor"]]
var notas: Array[Dictionary] = []
var mal := 0

func cuadros(n: int) -> void: for _i in n: await get_tree().process_frame

func dibuja(n := 2) -> void:
	RenderingServer.render_loop_enabled = true; await cuadros(n); RenderingServer.render_loop_enabled = false

func cierra() -> void:
	for _n in 80:
		if not j.ocupado: return
		if _n % 4 == 3 and j.dialogo.abierto: await pulsa("arriba")      # la última respuesta es la de despedirse: con la primera se puede preguntar lo mismo sin fin
		await pulsa("actuar" if j.dialogo.abierto else "atras")      # a veces, a su hora, salta un mensaje o una escena
	mal += 1; print("  FALLO: se queda un menú abierto: %s, diálogo %s %s, lid %s, %s, %s" % [j.capa_ui.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.visible), j.dialogo.abierto, j.dialogo._lin, j.lid, j.vista.datos.id if j.vista else "", Tiempo.hora_texto()])

func cruza() -> void:
	## Un paseo rápido que rodea el barrio entero: carga y suelta trozos sin parar.
	var r := j.vista.datos.region.grow(-40); var e := [r.position, Vector2i(r.end.x, r.position.y), r.end, Vector2i(r.position.x, r.end.y), r.position]
	for k in 4:
		for n in 16:
			var c := Vector2i(Vector2(e[k]).lerp(Vector2(e[k + 1]), n / 16.0))
			j.jugador.actor.colocar(c, "abajo"); await cuadros(10)
			if n == 0: await _ciudad()
			if n % 8 == 0: await dibuja()

func _elige(i: int) -> void:
	## Espera a que haya un menú abierto y elige esa opción.
	for _n in 200:
		for c in j.capa_ui.get_children(): if c is Menu and c.activo: c.i = i; await pulsa("actuar"); await cuadros(3); return
		await cuadros(2)
	mal += 1; print("  FALLO: no sale el menú")

func _un_duelo(n: int) -> void:
	await _elige(3); await cuadros(20)
	for c in j.capa_ui.get_children(): if c is Duelos: c.i = [n % 6, 0, (n + 1) % 6, 0, n % 5, n % 3]
	await pulsa("actuar"); await cuadros(70)
	for k in 12: await pulsa("pegar"); await cuadros(8); await dibuja()
	if j.lid and j.lid.yo and j.lid.yo.en_pie(): j.lid.idea("rinde")
	await cuadros(130); await _elige(2); await cuadros(60)

func _barrios(n: int) -> void:
	## Un barrio por vuelta, pasando andando al de al lado: se leen, se construyen, se llenan de gente y se sueltan.
	var zs := Ciudad.zonas().filter(func(z: Ciudad.Zona) -> bool: return z.mapa != "")
	for k in 1:
		var z: Ciudad.Zona = zs[(n * 3 + k) % zs.size()]; var s: Array = z.salidas[(n * 7) % z.salidas.size()]; var o := Ciudad.de_mapa(s[0]); var p := Vector2(s[1] + 0.5, s[2] + 0.5)
		j.ir_a(z.mapa, "inicio"); Partida.personaje.casilla = [int(s[1]), int(s[2])]; j.ir_a(z.mapa, ""); await cuadros(40); await dibuja()
		if j.vista.datos.id != z.mapa: continue                # ya ha cruzado él solo
		for _n in 900:
			if MapaDatos.listo(o.mapa) and not j.paso._leyendo.has(o.mapa): break
			OS.delay_msec(3); await cuadros(1)
		var q := o.de_mundo(z.a_mundo(p)); var c := Paso.suelo(MapaDatos.de(o.mapa), Vector2i(q.floor()))
		if c.x != 99999 and not j.ocupado: await j._otro_barrio([o.mapa, c, Ciudad.gira(z, o), q]); await cuadros(20); await dibuja()

func _telefono() -> void:
	## Sacar y guardar el móvil con cada aplicación abierta: unas veces desde dentro, otras de golpe, y una charla a medias.
	for k in Movil.APPS.size() + 1:
		j.sacar_movil(Movil.APPS[k][0] if k < Movil.APPS.size() else ""); await cuadros(3)
		if j.movil == null: await cuadros(3)
		for ac in ["abajo", "actuar", "abajo", "actuar"] if k % 2 == 0 else ["actuar", "correr", "atras"]: if j.movil: await pulsa(ac); await cuadros(2)
		await dibuja(); if j.movil: await pulsa("movil")
		await cuadros(30); await cierra()
	if j.movil != null or j.apunta or Tiempo.a_ritmo_real: mal += 1; print("  FALLO: el móvil se queda a medias")

func _peleas(n: int) -> void:
	## Una detrás de otra con quien pase: unas se acaban solas, otras se cortan al irse del sitio.
	var hechas := 0; var p := Partida.personaje
	var m := Tiempo.minuto % 1440; if m < 600 or m > 1200: Tiempo.avanzar(posmod(660 - m, 1440)); await cuadros(3)      # de madrugada no hay con quién
	for k in 5:
		p.erase("salud"); p.vivo = true; Partida.en_juego = true; Partida.mundo.erase("patrulla"); p.casilla = [[104, 31], [60, 31], [44, 82], [100, 34]][(n + k) % 4]; j.ir_a("manzana", ""); await cuadros(40); await cierra()
		var a: Actor = null; var l := 1e9
		for v: Actor in j.vista.vecinos.values(): var r := v.pies().distance_to(j.jugador.actor.pies()); if r < l and v.caido == "" and not v.mandado and j.pendencia.se_puede(v.ficha_id): a = v; l = r
		if a == null: continue
		var q := a.casilla + Vector2i(-1, 0); if not j.vista.datos.pisable(q): q = a.casilla + Vector2i(1, 0)
		j.jugador.actor.colocar(q if j.vista.datos.pisable(q) else a.casilla); await pulsa("cubrirse"); if j.lid == null: mal += 1; print("  FALLO: no se sube la guardia"); continue
		if is_instance_valid(a): j.pendencia.mete(a)            # puede haber doblado la esquina mientras subías la guardia
		hechas += 1
		for _k in 8: if j.lid: await pulsa("pegar"); await cuadros(14); await dibuja(1)
		if k % 2 and j.lid: j.ir_a("piso", "inicio"); await cuadros(6)
		for _k in 90: if j.lid: if j.lid.yo.en_pie(): j.lid.idea("rinde"); await cuadros(10)
		if j.lid: j.pendencia.corta()
		await cuadros(20); await cierra()
		if j.lid != null or Tiempo.a_ritmo_real or not j.pendencia._papel.is_empty() and j.vista.datos.id == "piso": mal += 1; print("  FALLO: una pelea se queda a medias")
	p.erase("salud"); p.vivo = true; Partida.en_juego = true; Partida.mundo.erase("patrulla"); if hechas < 3: mal += 1; print("  FALLO: solo %d peleas" % hechas)

func vuelta(n: int) -> void:
	j.ir_a("manzana", "portal"); await cuadros(3)
	if Ajustes.valores.vista == 0: await pulsa("vista")
	var t := Time.get_ticks_msec(); await cruza(); var a := Time.get_ticks_msec(); await pulsa("vista"); await cuadros(5); await cruza(); var b := Time.get_ticks_msec(); await _barrios(n); print("  cruza %d ms, desde arriba %d, barrios %d" % [a - t, b - a, Time.get_ticks_msec() - b])
	print("    barrios hechos: %s" % [Barrio3D._obras.keys().map(func(k: String) -> String: var o: Barrio3D.Obra = Barrio3D._obras[k]; return "%s %d cerca, %d lejos, %d sin subir" % [k, o.hechos.size(), o.lejanos.size(), o.listos.size()])])
	j.ir_a("manzana", "portal")
	for _k in 6: await pulsa("vista"); await cuadros(4); await dibuja()
	for v in 2:
		for i in INTERIORES: j.ir_a(i[0], i[1]); await cuadros(6); await dibuja()
		await pulsa("vista")
	for _k in 3: j.ir_a("manzana", "portal"); j.gps.poner(Vector2i(-100, 60), "lejos"); await pulsa("movil"); await dibuja(); await cierra(); j.gps.quitar(); await pulsa("menu"); await dibuja(); await cierra(); await pulsa("inventario"); await dibuja(); await cierra()
	j.ir_a("manzana", "portal"); await cuadros(3); var d := Time.get_ticks_msec(); await _telefono(); var f := Time.get_ticks_msec(); await _peleas(n); print("  móvil %d ms, peleas %d" % [f - d, Time.get_ticks_msec() - f]); j.ir_a("piso", "inicio")
	j.conversar("escena/despertar"); await cuadros(20)
	while j.dialogo.abierto: await pulsa("actuar")
	for k in 4: Tiempo.avanzar(95); await cuadros(3)      # cambia la gente, la luz y las tiendas
	Partida.personaje.vivo = true; Partida.en_juego = true
	j.guardar("1"); for _k in 4: await j.cargar("1")
	j.portada(); await cuadros(30); await dibuja(); await _un_duelo(n); await pulsa("actuar")      # de vuelta a la portada y «Continuar»
	for _n in 300:
		if j.vista != null and not j.ocupado: break
		await cuadros(1)
	if j.vista == null or j.ocupado: mal += 1; print("  FALLO: no vuelve de la portada en la vuelta %d" % n)
	j._pendiente = ""; DirAccess.remove_absolute(Informe.guardar(Image.create(4, 4, false, Image.FORMAT_RGB8)))
	j.ir_a("piso", "inicio"); if Ajustes.valores.vista == 1: await pulsa("vista")
	await cuadros(20); await dibuja(4); Informe._huellas.clear()

func _suelo(l: Array, k: String) -> float:
	## Lo mínimo de tres vueltas: cuánta gente hay en la calle cambia de una a otra; lo que se escapa sube siempre.
	return l.map(func(q: Dictionary) -> float: return q[k]).min()

func _guion(a: PackedStringArray) -> void:
	get_window().size = Vector2i(640, 360); var total := int(a[0]) if a.size() else 14
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6)
	while j.dialogo.abierto: await pulsa("actuar")
	await espera(0.6); await _ciudad()
	for z: Ciudad.Zona in Ciudad.zonas(): if z.mapa: Poblacion.del_barrio(z.mapa)      # la gente de cada barrio, una vez leída, se queda: que no parezca una fuga
	for n in total:
		await vuelta(n); notas.append(Informe.memoria()); print("vuelta %2d, %3d s: %s" % [n + 1, Time.get_ticks_msec() / 1000, JSON.stringify(notas[-1])])
	# la primera mitad llena lo que se guarda a propósito; en la segunda no puede subir nada
	var m := notas.size() / 2
	var topes := {"objetos": 0.01, "recursos": 0.01, "nodos": 0.01, "imagenes_mb": 0.02, "mallas_mb": 0.03, "juego_mb": 0.03}
	for k in topes:
		var tope: float = topes[k]
		if not notas[m].has(k): continue
		var v0 := _suelo(notas.slice(m - 1, m + 2), k); var v1 := _suelo(notas.slice(-3), k); var bien := v1 <= v0 * (1 + tope) + 2
		print("  %s %s: %s → %s" % ["bien:" if bien else "FALLO: sube", k, v0, v1]); if not bien: mal += 1
	if notas[-1].sueltos > notas[m].sueltos: mal += 1; print("  FALLO: nodos sueltos %d → %d" % [notas[m].sueltos, notas[-1].sueltos]); 
	print("MEMORIA: %d fallos en %d vueltas" % [mal, total]); get_tree().quit(1 if mal else 0)
