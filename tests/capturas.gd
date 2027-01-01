extends Node
## Capturas de control: godot --path . res://tests/capturas.tscn -- destino [nombres...]
## Juega con pulsaciones reales y guarda imágenes.
var j: Juego
var destino := "/tmp/cap"

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false      # solo se dibuja al fotografiar; exige --fixed-fps 60
	if a.size() > 0: destino = a[0]
	DirAccess.make_dir_recursive_absolute(destino)
	Ajustes.valores.vista = 0; Guardado.carpeta = "user://partidas_prueba"
	for f in DirAccess.get_files_at(Guardado.carpeta) if DirAccess.dir_exists_absolute(Guardado.carpeta) else []: DirAccess.remove_absolute(Guardado.carpeta + "/" + f)
	j = load("res://systems/juego.tscn").instantiate(); add_child(j)
	await _guion(a.slice(1))
	get_tree().quit()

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
		var faltan := j.ojos._sitios.any(func(t: Dictionary) -> bool: return t.barrio != null and (t.barrio._nodos_lejos.size() < Barrio3D._plan.size() or Barrio3D._tareas.size() > 0))
		if not faltan: return
		OS.delay_msec(10); await get_tree().process_frame

func lee() -> void:
	while j.dialogo.abierto and j.dialogo._esperando: await pulsa("actuar")

func pon(x: int, y: int, mira: String) -> void:
	j.jugador.actor.colocar(Vector2i(x, y), mira); await espera(0.25)

func hora(f: String, h: String) -> void:
	Partida.mundo.agenda.clear(); Partida.mundo.minuto = Tiempo.de_fecha(f, h); Avisos.minuto_cambiado.emit(0, Tiempo.minuto); await espera(0.1)

func _guion(que: PackedStringArray) -> void:
	await espera(1.4)
	if que.is_empty() or "portada" in que: await foto("portada")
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
		if q.begins_with("3d:"):
			var z := q.split(":"); Ajustes.valores.vista = 1; await hora(z[5], z[6].replace(".", ":")); Partida.personaje.casilla = [int(z[2]), int(z[3])]; var t := Time.get_ticks_msec(); j.ir_a(z[1], "")
			print("%s en 3D se monta en %d ms" % [z[1], Time.get_ticks_msec() - t]); j.ojos.giro = deg_to_rad(float(z[4])); await espera(1.5); await _ciudad(); j.hud._t_sala = 0; j.hud._t_nota = 0; j.ojos.giro = deg_to_rad(float(z[4])); await foto("3d_%s_%s_%s_%s_%s" % [z[1], z[2], z[3], z[4], z[6]], 3); Ajustes.valores.vista = 0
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
	if "movil" in que:                                 # el plano a tres aumentos, la lista de sitios y el móvil pequeño en la mano
		await hora("2027-01-08", "18:20"); j.ir_a("manzana", "portal"); await espera(0.6); await pulsa("movil"); await espera(0.3); await foto("movil_2"); await pulsa("acercar"); await foto("movil_3"); await pulsa("alejar"); await pulsa("alejar")
		await pulsa("correr"); await espera(0.2); await foto("movil_clases"); await pulsa("abajo"); await pulsa("abajo"); await pulsa("actuar"); await espera(0.2); await foto("movil_lista"); await pulsa("abajo"); await pulsa("abajo"); await pulsa("abajo"); await pulsa("actuar"); await espera(0.3); await foto("movil_ruta")
		await pulsa("alejar"); await foto("movil_todo"); await pulsa("atras"); await espera(0.5); await foto("movil_mano"); await pulsa("vista"); await espera(1.0); await foto("movil_mano_3d"); await pulsa("vista")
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
