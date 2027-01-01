extends Node
## Capturas de control: godot --path . res://tests/capturas.tscn -- destino [nombres...]
## Juega con pulsaciones reales y guarda imágenes.
var j: Juego
var destino := "/tmp/cap"

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: destino = a[0]
	DirAccess.make_dir_recursive_absolute(destino)
	Guardado.carpeta = "user://partidas_prueba"
	for f in DirAccess.get_files_at(Guardado.carpeta) if DirAccess.dir_exists_absolute(Guardado.carpeta) else []: DirAccess.remove_absolute(Guardado.carpeta + "/" + f)
	j = load("res://systems/juego.tscn").instantiate(); add_child(j)
	await _guion(a.slice(1))
	get_tree().quit()

func espera(s: float) -> void: await get_tree().create_timer(s).timeout

func pulsa(ac: String, s := 0.05) -> void:
	for p in [true, false]:
		var e := InputEventAction.new(); e.action = ac; e.pressed = p; Input.parse_input_event(e)
		await espera(s if p else 0.05)

func foto(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _i in 5: await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(im.get_width() * 4, im.get_height() * 4, Image.INTERPOLATE_NEAREST); im.save_png("%s/%s.png" % [destino, n])
	RenderingServer.render_loop_enabled = false      # exige --fixed-fps 60; quitar si algún día hay partículas de GPU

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
	if que.is_empty() or "estilos" in que:
		await hora("2027-01-01", "07:10")
		for n in 3: Ajustes.valores.estilo = n; Ajustes.aplicar(); await pon(13, 16, "abajo"); await foto("estilo_%d" % n); await pon(25, 16, "izquierda"); await foto("estilo_%d_b" % n)
		Ajustes.valores.estilo = 0; Ajustes.aplicar()
	if "pausa" in que:
		await pulsa("menu"); await espera(0.3); await foto("pausa"); await pulsa("abajo"); await pulsa("actuar"); await espera(0.2); await foto("diario"); await pulsa("actuar"); await espera(0.2)
		for _k in 4: await pulsa("abajo")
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
