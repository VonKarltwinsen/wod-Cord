extends Node
## Capturas de control: godot --path . res://tests/capturas.tscn -- destino [nombres...]
## Juega con pulsaciones reales y guarda imágenes.
var _con_luz := []               # «luz:circuito» entre lo pedido: se enciende antes de cada foto
var j: Juego
var destino := "/tmp/cap"

func _callar() -> void:
	for _k in 80:
		if not j.ocupado: return
		await pulsa("arriba"); await pulsa("actuar"); await espera(0.1)

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false      # solo se dibuja al fotografiar; exige --fixed-fps 60
	if a.size() > 0: destino = a[0]
	DirAccess.make_dir_recursive_absolute(destino)
	Ajustes.valores.vista = 0; Ajustes.valores.noche = 1; Guardado.carpeta = "user://partidas_" + get_script().resource_path.get_file().get_basename()
	for f in DirAccess.get_files_at(Guardado.carpeta) if DirAccess.dir_exists_absolute(Guardado.carpeta) else []: DirAccess.remove_absolute(Guardado.carpeta + "/" + f)
	j = load("res://systems/juego.tscn").instantiate(); add_child(j)
	await _guion(a.slice(1))
	get_tree().quit(_salida())

func _salida() -> int: return 0      # los recorridos, 1 si algo ha fallado

func espera(s: float) -> void: await get_tree().create_timer(s).timeout

func pulsa(ac: String, s := 0.05) -> void:
	for p in [true, false]:
		var e := InputEventAction.new(); e.action = ac; e.pressed = p; Input.parse_input_event(e)
		await espera(s if p else 0.05)

func foto(n: String, _k := 4) -> void:
	RenderingServer.render_loop_enabled = true
	for _i in 3: await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/%s.png" % [destino, n])
	RenderingServer.render_loop_enabled = false      # exige --fixed-fps 60; quitar si algún día hay partículas de GPU

func _ciudad() -> void:
	## Espera a que los otros hilos acaben el barrio: a cámara rápida no les da tiempo.
	for _n in 1500:
		var faltan := j.ojos._sitios.any(func(t: Dictionary) -> bool: return t.barrio != null and (t.barrio._nodos_lejos.size() < t.barrio.t.pedidos.size() or not t.barrio.t.tareas.is_empty()))
		if not faltan: return
		OS.delay_msec(10); await get_tree().process_frame

func lee() -> void:
	while j.dialogo.abierto and j.dialogo._esperando: await pulsa("actuar")

func pon(x: int, y: int, mira: String) -> void:
	j.jugador.actor.colocar(Vector2i(x, y), mira); await espera(0.25)

func pulsa_letra(c: String) -> void:
	for p in [true, false]: var e := InputEventKey.new(); e.pressed = p; e.unicode = c.unicode_at(0) if c != "\n" else 0; e.keycode = KEY_ENTER if c == "\n" else KEY_NONE; Input.parse_input_event(e); await espera(0.05)

func hora(f: String, h: String) -> void:
	Partida.mundo.agenda.clear(); Partida.mundo.minuto = Tiempo.de_fecha(f, h); Avisos.minuto_cambiado.emit(0, Tiempo.minuto); await espera(0.1)

func _duelo() -> void:
	## Un duelo entero con pulsaciones de verdad: pantalla de elegir, pelea en las dos vistas, menú rápido y final.
	await pulsa("abajo"); await pulsa("actuar"); await espera(1.0); await foto("duelo_elegir"); var d: Duelos = j.capa_ui.get_children().filter(func(n: Node) -> bool: return n is Duelos)[0]
	d.i = [3, 0, 2, 0, 1, 0] if "cocheras" in OS.get_cmdline_user_args() else [1, 0, 3, 0, 0, 0]; await pulsa("actuar"); await espera(1.6); await foto("duelo_ya")
	if "manos" in OS.get_cmdline_user_args():
		await pulsa("vista"); j.lid.cerebros.clear(); await espera(1.0); await foto("manos_guardia"); Input.action_press("cubrirse"); await espera(0.4); await foto("manos_cubre"); Input.action_release("cubrirse"); await espera(0.5)
		for g in ["rapido", "fuerte"]:
			j.lid.yo.pide(g)
			for n in 5: await espera(0.09 if g == "rapido" else 0.16); await foto("manos_%s_%d" % [g, n])
			await espera(1.5)
		return
	for k in 2:
		if k == 1: await pulsa("vista"); await espera(0.3)
		for n in 5:
			if j.lid == null or j.lid.yo == null or not j.lid.yo.en_pie() or j.ocupado: break
			await pulsa("pegar", 0.05 if n % 2 else 0.3); await espera(0.18 if n % 2 else 0.45); await foto("duelo_%d_%d" % [k, n]); await espera(0.3)
		if k == 0: Input.action_press("cubrirse"); await espera(0.3); await foto("duelo_cubre"); Input.action_release("cubrirse"); await pulsa("pensar"); await espera(0.2); await foto("duelo_pensar"); await pulsa("atras"); await espera(0.3)
	for _n in 400:
		if j.ocupado: break
		await pulsa("pegar"); await espera(0.3)
	await espera(0.5); await foto("duelo_fin")

func _guion(que: PackedStringArray) -> void:
	await espera(1.4)
	if que.is_empty() or "portada" in que: await foto("portada")
	if "duelo" in que: await _duelo(); return
	await pulsa("actuar"); await espera(0.4)       # nueva partida
	if que.is_empty() or "creacion" in que: await foto("creacion")
	await pulsa("arriba"); await pulsa("actuar"); await espera(1.0)
	if que.is_empty() or "intro" in que: await foto("intro")
	while j.dialogo.abierto: await pulsa("actuar")
	await espera(0.6)
	var sitios := {"dormitorio": [25, 16, "abajo"], "salon": [13, 16, "izquierda"], "cocina": [4, 15, "arriba"], "recibidor": [9, 23, "arriba"], "bano": [20, 23, "arriba"], "balcon": [15, 8, "arriba"]}
	for s in sitios:
		if que.is_empty() or s in que: await pon(sitios[s][0], sitios[s][1], sitios[s][2]); await foto(s)
	if que.is_empty() or "dia" in que:
		await hora("2027-01-01", "12:30")
		await pon(13, 16, "abajo"); await foto("dia_salon"); await pon(25, 16, "abajo"); await foto("dia_dormitorio"); await pon(15, 8, "arriba"); await foto("dia_balcon")
	if "color" in que:
		await hora("2027-01-01", "07:10")
		for n in 3: Ajustes.valores.color = n; Ajustes.aplicar(); await pon(13, 16, "abajo"); await foto("color_%d" % n)
		Ajustes.valores.color = 1; Ajustes.aplicar()
	# primera persona: 3d:mapa:x:y:grados:fecha:hora   (0 mira al norte del mapa; 90, a la izquierda)
	for q in que:
		if q.begins_with("luz:"): Partida.poner_hecho(q, Tiempo.minuto + 24 if Catalogo.ficha("circuito", q.substr(4)).has("dura") else true); _con_luz.append(q.substr(4))
		if q.begins_with("3d:"):
			var z := q.split(":"); Ajustes.valores.vista = 1; await hora(z[5], z[6].replace(".", ":")); Partida.personaje.casilla = [int(z[2]), int(z[3])]; var t := Time.get_ticks_msec(); j.ir_a(z[1], "")
			print("%s en 3D se monta en %d ms" % [z[1], Time.get_ticks_msec() - t]); j.ojos.giro = deg_to_rad(float(z[4])); await espera(1.5); await _ciudad(); for id in _con_luz: Luces.prende(id)
			await espera(0.2); j.hud._t_sala = 0; j.hud._t_nota = 0; j.ojos.giro = deg_to_rad(float(z[4])); j.ojos.alza = deg_to_rad(float(OS.get_environment("ALZA"))); await foto("3d_%s_%s_%s_%s_%s" % [z[1], z[2], z[3], z[4], z[6]], 3); Ajustes.valores.vista = 0
		if q.begins_with("gente:"):                       # gente:mapa:x:y:fecha:hora: a los que hay por allí, uno de cada cosa que hacen, visto de cerca
			var z := q.split(":"); Ajustes.valores.vista = 1; await hora(z[4], z[5].replace(".", ":")); Partida.personaje.casilla = [int(z[2]), int(z[3])]; j.ir_a(z[1], ""); await espera(8.0); await _ciudad(); var ya := {}
			for a in j.vista.vecinos.values():                 # mientras se fotografía, alguno se va
				if not is_instance_valid(a): continue
				var k: String = a.que.get("que", "anda" if a.moviendo else "-") + ("_" + a.accion.id if a.accion else "") + ("_" + a.accion.encima.id if a.accion and a.accion.encima else "")
				if ya.has(k) or ya.size() > 11: continue
				for v: Vector2i in [Vector2i(2, 3), Vector2i(-2, 3), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(2, -3)]:
					var c: Vector2i = a.casilla + v
					if not j.vista.datos.pisable(c) or not j.vista.datos.pisable(a.casilla + v / 2): continue
					j.jugador.actor.colocar(c, "abajo"); j.ojos.giro = atan2(v.x, v.y); await espera(0.3); j.ojos.giro = atan2(c.x - a._pos.x / 16.0, c.y + 1 - a._pos.y / 16.0); await foto("gente_%s_%s" % [z[1], k]); ya[k] = true; break
			print("vistos: ", ya.keys()); Ajustes.valores.vista = 0
	for q in que:                                          # charla3d:mapa: hablar en primera persona con alguien de ese barrio
		if not q.begins_with("charla3d:"): continue
		Ajustes.valores.texto = 2; Ajustes.valores.vista = 1; await hora("2027-01-04", "12:10"); Partida.personaje.casilla = null; j.ir_a(q.get_slice(":", 1), "portal"); await espera(1.5)
		if j.vista.vecinos.is_empty(): print("No hay nadie en ", q); continue
		var id: String = j.vista.vecinos.keys()[0]; var v: Actor = j.vista.vecinos[id]; await pon(v.casilla.x + 1, v.casilla.y, "izquierda"); j.conversar(v.habla, id); await espera(0.6)
		while j.dialogo.abierto and j.dialogo._esperando: await pulsa("actuar"); await espera(0.2)
		await foto("charla3d_" + id); await pulsa("actuar"); await espera(0.6); await foto("charla3d_%s_b" % id); await _callar()
	if "tele" in que:                                      # lo que echan, tras algo que has hecho tú, y de madrugada
		Ajustes.valores.texto = 2; j.ir_a("piso", "inicio"); await hora("2027-02-10", "15:00"); var g := Catalogo.todas("persona").keys().filter(Webs._publico); Vida.sucede("jugador", "paliza", g[30], [g[31]])
		for n in 2:
			if n: await hora("2027-02-11", "03:10")
			await pon(10, 14, "arriba"); j.conversar("piso/tele"); await espera(0.6); var k := 0
			while j.dialogo.abierto and j.dialogo._esperando: await foto("tele_%d_%d" % [n, k]); k += 1; await pulsa("actuar"); await espera(0.5)
			await foto("tele_%d_menu" % n); await _callar()
	if "charla" in que:                                    # hablar con quien haya en la calle, lo que se oye al pasar y un mensaje
		Ajustes.valores.texto = 2; await hora("2027-01-04", "12:10"); j.ir_a("manzana", "portal"); await espera(1.0); var ya := 0
		for id in j.vista.vecinos.keys():
			if ya == 3 or not is_instance_valid(j.vista.vecinos.get(id)): continue
			var v: Actor = j.vista.vecinos[id]; await pon(v.casilla.x + 1, v.casilla.y, "izquierda"); j.conversar(v.habla, id); await espera(0.6)
			while j.dialogo.abierto and j.dialogo._esperando: await pulsa("actuar"); await espera(0.2)
			await foto("charla_%d" % ya); await pulsa("actuar"); await espera(0.6); await foto("charla_%d_b" % ya); ya += 1
			for _k in 60:
				if not j.ocupado: break
				await pulsa("arriba"); await pulsa("actuar"); await espera(0.1)
		j.ocupado = false; var o: Oidas = j.hud.get_parent().get_children().filter(func(q: Node) -> bool: return q is Oidas)[0]; o._falta = 0.0; await espera(0.3)
		if o._cola.is_empty() and j.vista.vecinos: o._empieza(j.vista.vecinos.values()[0], Charla.elegir("al_pasar", j.vista.vecinos.keys()[0]))
		await espera(0.1); await foto("oida")
		Partida.mundo.mensajes = {"ya": ["comunidad_1"], "sin": ["comunidad_1"]}      # un mensaje del móvil
		j.sacar_movil(); await espera(1.5); await foto("mensaje"); await _callar()
		j.conversar("hebra/lazaro/veinte", Partida.mundo.hebras.lazaro.p if Hebras._todas().has("lazaro") else ""); await espera(1.5); await foto("historia"); await _callar()
		var una := ""; var f := {}; var tema := ""            # contestar a algo que te cuentan
		for id in Catalogo.todas("persona"):
			if tema != "" or not str(Poblacion.ficha(id).dialogo).begins_with("vecino/"): continue
			una = id; f = Charla.montar(id)
			for c in Charla.TEMAS: if f.nodos.has(c + "_0"): tema = c
		f["inicio"] = [{"ir": tema}]; f["id"] = "charla/muestra"; Catalogo.fichas.dialogo["charla/muestra"] = f; j.conversar("charla/muestra", una); await espera(0.6)
		while j.dialogo.abierto and j.dialogo._esperando: await pulsa("actuar"); await espera(0.2)
		await foto("replica"); await _callar(); Catalogo.fichas.dialogo.erase("charla/muestra")
	if "gestos" in que:                                    # cada gesto con su objeto, en las dos vistas
		var giros := {"arriba": 0.0, "derecha": -PI / 2, "abajo": PI, "izquierda": PI / 2}
		for q in [["interruptor", 18, 13, "arriba", "pulsar"], ["nevera", 1, 14, "arriba", "nevera"], ["cocina_gas", 5, 14, "arriba", "cocinar"], ["sofa", 10, 18, "arriba", "sentar"], ["cama", 27, 16, "derecha", "tumbar"], ["estufa", 13, 18, "arriba", "girar"], ["", 15, 15, "abajo", "coger"], ["", 15, 15, "abajo", "comer"], ["", 15, 15, "abajo", "movil"], ["", 15, 15, "abajo", "linterna"]]:
			var o: Dictionary = {"x": 15, "y": 16} if q[4] == "coger" else {}
			for z: Dictionary in j.vista.datos.ficha.objetos: if z.t == q[0]: o = z if o.is_empty() or Vector2(z.x - q[1], z.y - q[2]).length() < Vector2(o.x - q[1], o.y - q[2]).length() else o
			for vi in 2:
				Ajustes.valores.vista = vi; j.ojos.poner(vi == 1); await pon(q[1], q[2], q[3]); j.ojos.giro = giros[q[3]]; j.ojos.alza = -0.9 if q[4] == "coger" else -0.25; await espera(0.3)
				var ac: Gestos.Accion = j.jugador.actor.hace(q[4], o, 0.08 if q[4] == "coger" else -1.0); if ac == null: print("no puede: ", q); continue
				j.linterna = q[4] == "linterna"; while not ac.llega: await get_tree().process_frame
				if ac.f.has("ojos"): await espera(0.3)
				ac.f = ac.f.merged({"para": 60.0}, true); await foto("gesto_%s_%d" % [q[4], vi]); ac.suelta(); j.linterna = false; await espera(1.0)
		Ajustes.valores.vista = 0; j.ojos.poner(false)
	if "luces" in que:                                     # a oscuras, con el interruptor dado y con la linterna, en las dos vistas
		await hora("2027-01-08", "23:30")
		for h in ["apagada_tele", "apagada_estufa", "apagadas_velas", "apagada_lampara"]: Partida.poner_hecho(h)
		for v in 2:
			Ajustes.valores.vista = v
			for z in [["piso", 15, 17, "izquierda", "piso:salon", 75.0], ["piso", 20, 24, "arriba", "piso:bano", 0.0], ["rellano", 7, 5, "abajo", "bloque:escalera", 20.0], ["cocheras", 14, 10, "abajo", "bloque:cocheras", 200.0]]:
				Partida.personaje.casilla = [z[1], z[2]]; j.ir_a(z[0], ""); await espera(0.3); await pon(z[1], z[2], z[3]); j.ojos.giro = deg_to_rad(z[5]); Luces.ojos = 1.0; j.linterna = false
				if Catalogo.ficha("circuito", z[4]).has("dura"): Partida.poner_hecho("luz:" + z[4], null)
				elif Luces.encendida(z[4]): Luces.pulsa(z[4])
				await espera(0.3); await foto("luces_%d_%s_0" % [v, z[0] + z[4].get_slice(":", 1)]); j.linterna = true; await espera(0.4); await foto("luces_%d_%s_1" % [v, z[0] + z[4].get_slice(":", 1)]); j.linterna = false; Luces.pulsa(z[4]); await espera(0.3); await foto("luces_%d_%s_2" % [v, z[0] + z[4].get_slice(":", 1)])
	if "espera" in que: var e := Espera.pon(j.capa_ui, "Portero de discoteca contra navajero", "Azotea. De noche"); e.hecho = 0.6; await espera(0.9); await foto("espera"); e.queue_free(); await espera(0.1)
	if "manos" in que:                                     # cómo suben el reloj y el móvil en primera persona, con varias mangas
		Ajustes.valores.vista = 1; var p := Partida.personaje; await hora("2027-01-08", "12:30"); p.casilla = [104, 31]; j.ir_a("manzana", ""); await espera(0.6); await _ciudad()
		j.mirar_hora(); for k in 4: await espera([0.08, 0.06, 0.08, 0.5][k]); await foto("reloj_%d" % k)
		j.ojos.alza = -0.9; await espera(0.3); await foto("reloj_abajo"); j.ojos.alza = 0.0; j.mirar_hora(); await espera(0.6)
		j.sacar_movil(); for k in 4: await espera([0.06, 0.05, 0.06, 0.6][k]); await foto("movil_%d" % k)
		await pulsa("movil"); await foto("movil_baja"); await espera(0.6); await foto("movil_fuera"); j.gps.poner(Vector2i(60, 30), "x"); await espera(0.8); await foto("movil_guia"); await hora("2027-01-08", "23:30"); await espera(0.5); await foto("movil_guia_noche"); j.mirar_hora(); await espera(0.8); await foto("reloj_noche")
	if "reloj" in que:                                     # la hora en la muñeca: de día en la calle y a oscuras en casa, en las dos vistas
		for v in 2:
			Ajustes.valores.vista = v
			for z in [["manzana", 108, 31, "2027-01-08", "17:42", 1.0], ["piso", 15, 17, "2027-01-08", "23:30", 0.0]]:
				await hora(z[3], z[4]); Partida.personaje.casilla = [z[1], z[2]]; j.ir_a(z[0], ""); await espera(0.4); if z[5] == 0.0: Luces.pulsa("piso:salon"); await espera(2.0)
				j.mirar_hora(); await espera(0.8); await foto("reloj_%d_%s" % [v, z[0]]); j.mirar_hora(); await espera(0.5)
	if "bronca" in que:                                    # una pelea con quien pasa por la calle, en las dos vistas
		for v in 2:
			Ajustes.valores.vista = v; var p := Partida.personaje; p.erase("salud"); await hora("2027-01-08", "18:05"); p.casilla = [104, 31]; j.ir_a("manzana", ""); await espera(0.6); await _ciudad()
			var a: Actor = null
			for x: Actor in j.vista.vecinos.values(): if a == null or x.pies().distance_to(j.jugador.actor.pies()) < a.pies().distance_to(j.jugador.actor.pies()): a = x
			j.jugador.actor.colocar(a.casilla + Vector2i(-1, 0), "derecha"); a.quieto = true; j.ojos.giro = -PI / 2; await espera(0.1); await pulsa("cubrirse"); await espera(0.2); await foto("bronca_%d_0" % v)
			for n in 11:
				if n < 8 and j.lid: await pulsa("pegar", 0.05 if n % 3 else 0.3)
				await espera(0.55); await foto("bronca_%d_%d" % [v, n + 1])
	if "sangre" in que:                                    # lo que se nota al sangrar, de menos a más, y el desmayo
		await hora("2027-01-08", "17:42")
		for v in 2:
			Ajustes.valores.vista = v
			for z in [[0.03, 1.0, 20], [0.12, 2.6, 34], [0.25, 4.6, 40]]:
				var p := Partida.personaje; p.erase("salud"); Partida.personaje.casilla = [108, 31]; j.ir_a("manzana", ""); await espera(0.4)
				p.salud = Salud.SANO.duplicate(); p.salud.merge({"sangra": z[0], "falta": z[1], "letal": z[2], "fecha": Tiempo.minuto, "pulso": Tiempo.minuto}, true); j.cuerpo.mira(); await espera(3.2); await foto("sangre_%d_%d" % [v, z[2]])
			if v == 0: await pulsa("menu"); await espera(0.4); await foto("sangre_pausa"); await pulsa("atras"); await espera(0.3)
		Ajustes.valores.vista = 1; Partida.personaje.salud.falta = 5.4; await espera(1.1); await foto("sangre_cae"); await espera(3.5); await foto("sangre_vuelve")
		while j.dialogo.abierto: await pulsa("actuar")
		await espera(1.0); await foto("sangre_despues"); print("después: ", Partida.personaje.get("salud"), " ", Partida.personaje.lugar, " ", Tiempo.hora_texto())
	# lugares sueltos: mapa:x:y:fecha:hora   p. ej. manzana:44:82:2027-01-03:22.30
	for q in que:
		if q.begins_with("plano:"):                       # plano:mapa:x:y:ancho:alto:fecha:hora   un trozo grande del mapa en una imagen, en casillas
			var z := q.split(":"); await hora(z[6], z[7].replace(".", ":")); j.ir_a(z[1], "inicio"); await espera(1.0)
			j.set_process(false); var v := j.pantalla.mundo; v.size = Vector2i(int(z[4]), int(z[5])) * 16; j.camara.position = Vector2(int(z[2]), int(z[3])) * 16; j.vista.cerca(j.camara.position, true)
			if j.vista.lluvia: j.vista.lluvia.visible = false
			RenderingServer.render_loop_enabled = true
			for _i in 5: await RenderingServer.frame_post_draw
			v.get_texture().get_image().save_png("%s/plano_%s_%s_%s.png" % [destino, z[2], z[3], z[7]]); RenderingServer.render_loop_enabled = false; j.set_process(true); j.pantalla.ajustar(); continue
		if q.count(":") < 4: continue
		if q.begins_with("3d:"): continue
		var p := q.split(":"); await hora(p[3], p[4].replace(".", ":")); var t := Time.get_ticks_msec(); j.ir_a(p[0], "inicio"); print(p[0], " se monta en ", Time.get_ticks_msec() - t, " ms")
		await pon(int(p[1]), int(p[2]), "abajo"); await espera(5.0); print("   cada fotograma cuesta %.2f ms de cálculo, con %d personas" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, j.vista.vecinos.size()]); await foto("%s_%s_%s_%s" % [p[0], p[1], p[2], p[4]])
	if "movil" in que or "movil3d" in que:              # el móvil en la mano, app por app: desde arriba o en primera persona
		Ajustes.valores.vista = int("movil3d" in que); Ajustes.valores.texto = 2; await hora("2027-01-08", "18:20"); j.ir_a("manzana", "portal"); await espera(0.6); Partida.personaje.diario = ["Toñi barre el rellano a las nueve. Siempre.", "Alguien ha llamado tres veces a la puerta y no había nadie."]
		var g := Catalogo.todas("persona").keys().filter(func(x: String) -> bool: return Webs._publico(x) and Chats.letra(x) == "normal"); for id in g.slice(0, 4): Chats.apuntar(id)
		Partida.mundo.mensajes = {"ya": Catalogo.todas("mensaje").keys(), "sin": ["comunidad_1", "chat/" + g[1]]}
		for id in Movil.APPS.map(func(x: Array) -> String: return x[0]):
			if id == "linterna": continue
			j.sacar_movil("" if id == "guasa" else id); await espera(0.5)
			if id == "guasa": await foto("movil_0_inicio"); await pulsa("actuar"); await espera(3.0); await foto("movil_1_mensaje"); await pulsa("atras"); await espera(0.2); await foto("movil_2_lista"); await pulsa("correr"); await foto("movil_3_agenda"); await pulsa("actuar"); await espera(3.0); await foto("movil_4_chat"); await pulsa("actuar"); await espera(2.0); await foto("movil_5_chat")
			elif id == "navega": await foto("movil_6_navega"); await pulsa("correr"); await espera(0.1); for t in "piso": await pulsa_letra(t)
			if id == "navega": await foto("movil_7_teclado"); await pulsa_letra("\n"); await foto("movil_8_busca")
			elif id == "mapas": await foto("movil_9_mapa"); await pulsa("correr"); await espera(0.2); await foto("movil_9_sitios"); await pulsa("abajo"); await pulsa("abajo"); await pulsa("actuar"); await espera(0.2); await foto("movil_9_sitios_b"); await pulsa("actuar"); await espera(0.3); await foto("movil_9_ruta")
			elif id == "camara": await pulsa("actuar"); await espera(0.5); await foto("movil_camara")
			elif id != "guasa": await foto("movil_" + id.replace("w:", "web_"))
			await pulsa("movil"); await espera(0.5)
		await foto("movil_z_fuera"); Ajustes.valores.vista = 0
	if "charla3d" in que:                                # hablar con alguien de la calle en primera persona
		await hora("2027-01-08", "18:20"); j.ir_a("manzana", "portal"); await espera(0.6)
		if not j.ojos.activa: await pulsa("vista")
		await _ciudad(); Tiempo.set_process(false); var ids: Array = Catalogo.todas("persona").keys(); await pon(106, 33, "derecha"); j.ojos.giro = deg_to_rad(-90)
		for n in 3:
			var id: String = ids[(n * 311 + 40) % ids.size()]; for k in j.vista.vecinos.keys(): j.vista.quitar(j.vista.vecinos[k])
			var v := Actor.new(j.vista, Poblacion.ficha(id).aspecto); j.vista.orden.add_child(v); v.ficha_id = id; v.nombre = Hebras.nombre(id); v.habla = Poblacion.ficha(id).dialogo; j.vista.vecinos[id] = v; v.colocar(Vector2i(107, 33), "izquierda")
			await espera(0.3); await pulsa("actuar"); await espera(2.2); await foto("charla3d_%d" % n)
			for _k in 40:
				if not j.dialogo.abierto and not j.ocupado: break
				await pulsa("atras"); await pulsa("actuar"); await espera(0.1)
		Tiempo.set_process(true)
	if "cosas" in que:                                   # lo que llevas, la nevera, el suelo en las dos vistas
		await pon(1, 14, "arriba"); await foto("cosas_aviso"); await pulsa("inventario"); await espera(0.3); await foto("cosas_nevera"); await pulsa("actuar"); await espera(0.1); await pulsa("izquierda"); await espera(0.1); await foto("cosas_mias"); await pulsa("atras"); await espera(0.3)
		var t := Trasiego.new(Partida.personaje.cosas, "piso", Vector2i(13, 16)); t.quita({"p": "debajo", "c": Partida.personaje.cosas.puesto.debajo, "de": "yo"})
		for o in ["navaja", "bocadillo", "botella_vacia", "bajo", "mochila", "ladrillo", "billetes", "manta"]: Objetos.deja("piso", Vector2i(13 + ["navaja", "bocadillo", "botella_vacia", "bajo", "mochila", "ladrillo", "billetes", "manta"].find(o) / 3, 15), Equipo.nuevo(o))
		j.vestir(); await pon(13, 16, "arriba"); await foto("cosas_suelo"); await pulsa("inventario"); await espera(0.3); await foto("cosas_suelo_lista"); await pulsa("atras"); await espera(0.3)
		if not j.ojos.activa: await pulsa("vista")
		j.ojos.giro = 0.0; j.ojos.alza = -0.75; await espera(0.6); await foto("cosas_suelo_3d"); await pulsa("vista"); await espera(0.3)
	if "cuerpos" in que:                                 # alguien en el suelo, en las dos vistas, y lo que lleva
		for k in [["toni", Vector2i(13, 15), "derecha"], ["paseante_01", Vector2i(18, 17), "abajo"], ["barrio_0001", Vector2i(16, 15), "izquierda"]]: Cuerpos.tumba(k[0], "piso", k[1], k[2], 300)
		await pon(14, 16, "arriba"); await espera(2.5); await foto("cuerpos_arriba"); await pulsa("vista"); j.ojos.giro = 0.6; j.ojos.alza = -0.6; await espera(0.6); await foto("cuerpos_3d"); await pulsa("inventario"); await espera(0.3); await foto("cuerpos_lista"); await pulsa("atras"); await espera(0.3); await pulsa("vista")
	if "pausa" in que:
		await pulsa("menu"); await espera(0.3); await foto("pausa"); await pulsa("abajo"); await pulsa("abajo"); await pulsa("actuar"); await espera(0.2); await foto("diario"); await pulsa("actuar"); await espera(0.2)
		for _k in 5: await pulsa("abajo")
		await pulsa("actuar"); await espera(0.3); await foto("opciones"); await pulsa("atras"); await espera(0.2); await pulsa("atras"); await espera(0.3)
	if "golpes" in que:
		await hora("2027-01-02", "03:33"); await pon(9, 23, "izquierda"); j.ocupado = true; j.dialogo.hablar("escena/golpes")
		for _k in 6: await espera(0.5); await pulsa("actuar"); await pulsa("actuar")
		await espera(1.5); await foto("golpes"); await pulsa("abajo"); await pulsa("abajo"); await pulsa("actuar")
		while j.dialogo.abierto: await pulsa("actuar")
		await espera(3.5); await foto("final"); return
	if que.is_empty() or "rellano" in que:
		await hora("2027-01-01", "09:20"); j.ir_a("rellano", "puerta"); await espera(1.5); await foto("rellano")
		for id in j.vista.vecinos:
			var v: Actor = j.vista.vecinos[id]; v.puesto = Vector2i(-1, -1); await espera(0.4); j.jugador.actor.colocar(v.casilla + Vector2i.DOWN, "arriba"); v.mirar("abajo")
		await espera(0.3); await pulsa("actuar"); await espera(1.5); await foto("toni"); await pulsa("actuar"); await pulsa("actuar"); await pulsa("actuar"); await espera(1.2); await foto("toni_opciones")
