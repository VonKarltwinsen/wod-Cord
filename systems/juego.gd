class_name Juego
extends Node
## Director: portada, creación de personaje, exploración, pausa y final de partida.
const MUSICA_PORTADA := "humano_noche"
static var i: Juego
var pantalla := Pantalla.new()
var mundo := Node2D.new()
var mirador: MapaVista               # el barrio visto al fondo desde un balcón o la azotea
var camara_mirador := Camera2D.new()
var capa_ui := CanvasLayer.new()
var filtro := ColorRect.new()
var negro := ColorRect.new()
var hud := Hud.new()
var dialogo := Dialogo.new()
var vista: MapaVista
var jugador: Jugador
var camara := Camera2D.new()
var ojos: PrimeraPersona            # la vista en primera persona
var gps := Gps.new()                # el plano del móvil y el camino marcado
var paso := Paso.new()                # de un barrio a otro
var ocupado := false              # hay un menú, diálogo o fundido en marcha
var _pendiente := ""              # suceso que espera a que acabe lo actual
var _portada: Portada
var _hueco := 0.0

func _ready() -> void:
	i = self; process_priority = 10      # después de mover a la gente: si no, la cámara va un paso por detrás y la imagen tiembla
	add_child(Retratista.new()); add_child(pantalla); pantalla.mundo.add_child(mundo); pantalla.mundo.add_child(camara); pantalla.abajo.add_child(camara_mirador); ojos = PrimeraPersona.new(self); pantalla.ojos.add_child(ojos)
	var cf := CanvasLayer.new(); cf.layer = 5; add_child(cf)
	filtro.set_anchors_preset(Control.PRESET_FULL_RECT); filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://ui/filtro.gdshader"); filtro.material = m; cf.add_child(filtro)
	capa_ui.layer = 10; add_child(capa_ui)
	var ch := CanvasLayer.new(); ch.layer = 6; add_child(ch)
	hud.visible = false; hud.camara = camara; ch.add_child(hud); ch.add_child(Oidas.new()); capa_ui.add_child(dialogo)
	for c in [capa_ui, ch]: pantalla.interfaz(c)
	pantalla.ajustar()
	var cn := CanvasLayer.new(); cn.layer = 8; add_child(cn)      # el negro tapa el mundo, no los diálogos
	negro.color = Color("#08050e"); negro.set_anchors_preset(Control.PRESET_FULL_RECT); negro.mouse_filter = Control.MOUSE_FILTER_IGNORE; cn.add_child(negro)
	Avisos.estilo_cambiado.connect(_estilo); _estilo()
	Avisos.suceso.connect(func(id: String) -> void:
		var d: String = Catalogo.ficha("suceso", id).get("dialogo", "")
		if d != "": _pendiente = d)
	cuerpo = MiCuerpo.new(self); add_child(cuerpo); pendencia = Pendencia.new(self); add_child(pendencia)
	Avisos.minuto_cambiado.connect(func(antes: int, ahora: int) -> void:      # autoguardado cada hora de juego
		cuerpo.minuto(ahora); if not Partida.en_juego or not Partida.personaje.get("vivo", true): return
		var llegan := pendencia.patrulla(ahora); if llegan: _pendiente = llegan
		if ahora / 60 != antes / 60 and Partida.en_juego:
			var de := Mensajes.mirar()
			if de: Avisos.nota.emit("Mensaje de " + de); Sonido.suena("telefono", -20)
		if ahora / 60 != antes / 60 and not ocupado and lid == null and _pendiente == "" and vista: autoguardar())
	var tm := Timer.new(); tm.wait_time = 300; tm.autostart = true; tm.ignore_time_scale = true; tm.timeout.connect(Informe.anotar); add_child(tm); Informe.anotar()
	portada()

func _estilo() -> void:
	## La mirada depende de lo que seas: la ficha de cada criatura dice con qué color ve el mundo.
	var f: Dictionary = Catalogo.ficha("criatura", Partida.personaje.criatura).get("mirada", Ajustes.MIRADA) if Partida.personaje.has("criatura") else Ajustes.MIRADA
	filtro.material.set_shader_parameter("estilo", int(f.estilo)); filtro.material.set_shader_parameter("fuerza", clampf(f.fuerza * Ajustes.valores.color, 0, 1))
	pantalla.ajustar(); ojos.opciones()
	_trama()

func _trama() -> void:
	# el tramado va al tamaño del píxel del mundo; en primera persona a toda resolución cansaría la vista
	filtro.material.set_shader_parameter("tramado", Ajustes.valores.tramado and (not ojos.activa or Ajustes.valores.pixelado == 2))
	filtro.material.set_shader_parameter("grano", float(pantalla.normal() if ojos.activa else pantalla._meta)); filtro.material.set_shader_parameter("origen", pantalla._ver.mundo.position)

func fundido(a: float, dur := 0.4) -> void:
	var t := create_tween(); t.tween_property(negro, "color:a", a, dur); await t.finished

# --- portada y creación ---
func portada() -> void:
	ocupado = true; Partida.en_juego = false; Tiempo.corre = false; hud.visible = false
	_limpiar(); camara.position = Vector2(160, 90); camara.make_current(); pantalla.lugar("dentro", true)
	filtro.material.set_shader_parameter("golpe", 0.0)
	Sonido.musica(MUSICA_PORTADA); ojos.poner(false); _portada = Portada.new(); mundo.add_child(_portada)
	Sonido.ambiente("lluvia", -60); Sonido.ambiente("zumbido", -16); Sonido.ambiente("casa", -60)
	fundido(0.0, 1.2)
	var k := 0
	while true:
		var u := Guardado.ultima()
		if k == 0 and u == "": k = 1
		var ops := [{"t": "Continuar", "apagada": u == ""}, {"t": "Nueva partida"}, {"t": "Cargar partida", "apagada": u == ""}, {"t": "Duelos"}, {"t": "Opciones"}, {"t": "Salir"}]
		var me := Menu.abrir(capa_ui, ops, Vector2(18, 78), {"con_marco": false, "cancelable": false, "ancho_fijo": 110, "i": k})
		k = await me.esperar()
		match k:
			0: await cargar(u); return
			1:
				if not Guardado.cabecera("auto").is_empty():
					var c := Menu.abrir(capa_ui, [{"t": "Volver"}, {"t": "Empezar (se pierde el autoguardado)"}], Vector2(96, 120), {"ancho_fijo": 216})
					if await c.esperar() != 1: continue
				if await _crear(): return
			2:
				var s := await ranuras(false)
				if s != "": await cargar(s); return
			3: if await duelos(): return
			4: await opciones()
			5: get_tree().quit(); return

# --- duelos: fuera de la partida, con las mismas reglas ---
var lid: Lid
func duelos() -> bool:
	var q := {}
	while true:
		var s := Duelos.new(); s.puesto = q; capa_ui.add_child(s); _portada.texto = false; q = await s.terminado; s.queue_free(); _portada.texto = true
		if q.is_empty(): return false
		var k := 0
		while k == 0: k = await _duelo(q)
		await fundido(1.0); _quita_lid(); Partida.suelta = false
		if k == 2: portada(); return true
		_limpiar(); Partida.en_juego = false; hud.visible = false; camara.position = Vector2(160, 90); pantalla.lugar("dentro", true); ojos.poner(false); _portada = Portada.new(); mundo.add_child(_portada); await fundido(0.0)
	return false

func _quita_lid() -> void:
	if lid: lid.suelta(); lid.queue_free(); lid = null
	hud.lid = null

func _duelo(q: Dictionary) -> int:
	ocupado = true; await fundido(1.0, 0.25); _quita_lid()
	var f := Duelos.ficha(q.yo, "jugador"); var g := Duelos.ficha(q.rival, "rival"); Partida.nueva(f, 7); Partida.suelta = true; Partida.mundo.agenda = []; Partida.mundo.minuto = Tiempo.de_fecha("2027-01-08", q.hora)
	var s := Duelos.sitio(q.lugar); f.lugar = q.lugar; f.casilla = [s.x, s.y]; f.mira = "derecha"; await _monta(Duelos.SITIOS.filter(func(x: Array) -> bool: return x[1] == q.lugar)[0][0], "%s contra %s" % [Catalogo.ficha("duelista", q.yo).nombre, str(Catalogo.ficha("duelista", q.rival).nombre).to_lower()]); hud.primera = ojos.activa
	var a := Actor.new(vista, Duelos.vestido(g, q.su_arma)); a.ficha_id = "rival"; a.nombre = g.nombre; vista.orden.add_child(a); a.colocar(s + Vector2i(4, 0), "izquierda"); jugador.actor.aspecto = Duelos.vestido(f, q.arma)
	lid = Lid.new(vista); add_child(lid); lid.entra(jugador.actor, f, q.arma, "jugador", true); lid.entra(a, g, q.su_arma, "rival"); lid.parada = true; hud.lid = lid; ojos.giro = -PI / 2; ojos.alza = -0.06; Sonido.musica("")
	await fundido(0.0, 0.5); ocupado = false; lid.parada = false; lid.di("¡Ya!")
	var gana: String = await lid.acaba; ocupado = true
	var t := "Has ganado" if gana == "jugador" else "Has perdido"
	var m := Menu.abrir(capa_ui, [{"t": "Otra vez"}, {"t": "Cambiar"}, {"t": "Volver a la portada"}], Vector2(92, 96), {"titulo": t, "cancelable": false, "centrado": true, "ancho_fijo": 136})
	return await m.esperar()

func pensar() -> void:
	## En mitad de la pelea: el tiempo casi se para y se elige con calma.
	lid.lento = true; ocupado = true; var ops := lid.ideas(); var m := Menu.abrir(capa_ui, ops, Vector2(6, 70), {"ancho_fijo": 128}); var k := await m.esperar(); await get_tree().process_frame
	if lid: lid.lento = false; ocupado = false; if k >= 0: lid.idea(ops[k].id)

func _pausa_duelo() -> void:
	ocupado = true; lid.parada = true
	while true:
		var m := Menu.abrir(capa_ui, [{"t": "Seguir"}, {"t": "Controles"}, {"t": "Opciones"}, {"t": "Abandonar el duelo"}].slice(0, 3 if lid.en_la_calle else 4), Vector2(92, 56), {"titulo": "Pausa", "ancho_fijo": 136}); var k := await m.esperar()
		if k == 1: var c := Duelos.Controles.new(); capa_ui.add_child(c); await c.cerrado; c.queue_free()
		elif k == 2: await opciones()
		else:
			if k == 3: lid.parada = false; lid.yo.deja("rendido")
			break
	await get_tree().process_frame; lid.parada = false; ocupado = false

func _crear() -> bool:
	var c := Creacion.new(); capa_ui.add_child(c)
	_portada.texto = false
	var f: Dictionary = await c.terminado
	c.queue_free(); _portada.texto = true
	if f.is_empty(): return false
	await fundido(1.0)
	Partida.nueva(f)
	gps.ruta.clear(); _entrar(false)
	Partida.personaje.casilla = null
	dialogo.hablar("escena/despertar")
	await _terminar_dialogo()
	autoguardar(); Avisos.nota.emit("%s: %s" % [Ajustes.tecla("vista"), "ver desde arriba" if Ajustes.valores.vista == 1 else "ver en primera persona"])
	return true

func cargar(ranura: String) -> void:
	ocupado = true
	await fundido(1.0)
	var r := Guardado.cargar(ranura)
	if not r.ok:
		Avisos.nota.emit("No se ha podido cargar"); portada(); return
	gps.ruta.clear(); await _monta(str(Catalogo.ficha("mapa", Partida.personaje.lugar).get("nombre", "Córdoba")), "%s, %s" % [Tiempo.fecha_corta(), Tiempo.hora_texto()])
	if r.copia > 0: Avisos.nota.emit("Archivo dañado: recuperada la copia n.º %d" % r.copia)
	await fundido(0.0); ocupado = false

func _limpiar() -> void:
	pendencia.corta()
	for n in mundo.get_children(): mundo.remove_child(n); n.queue_free()
	if mirador: pantalla.abajo.remove_child(mirador); mirador.queue_free(); mirador = null
	if jugador: jugador.queue_free(); jugador = null
	vista = null; hud.objetivo = {}

func _monta(titulo: String, renglon: String) -> void:
	## Con todo en negro: pone la pantalla de espera, monta el sitio y aguarda a que lo de alrededor esté hecho, pero nunca más de unos segundos.
	var e := Espera.pon(capa_ui, titulo, renglon); for _i in 3: await get_tree().process_frame
	e.hecho = 0.15; _entrar(false); hud.visible = false; var desde := Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - desde < 4000 and (n < 3 or ojos.falta() > 0): n += 1; e.hecho = maxf(e.hecho, 1.0 - 0.1 * ojos.falta()); await get_tree().process_frame
	e.queue_free(); hud.visible = true

func _entrar(_cargada: bool) -> void:
	Tiempo.corre = true
	ir_a(Partida.personaje.lugar, "")

func ir_a(mapa: String, entrada: String) -> void:
	_limpiar(); if not Partida.suelta: Paso.arrastra(mapa); Vida.llega(mapa); Hebras.llega(mapa)
	var d := MapaDatos.de(mapa)
	var p := Partida.personaje
	var c: Vector2i
	if entrada == "" and p.casilla is Array: c = Vector2i(int(p.casilla[0]), int(p.casilla[1]))
	else:
		var e: Array = d.ficha.entradas[entrada if entrada else "inicio"]
		c = Vector2i(int(e[0]), int(e[1])); p.mira = e[2]
	if not d.pisable(c): c = Paso.suelo(d, c)
	if c.x == 99999: c = Vector2i(int(d.ficha.entradas.inicio[0]), int(d.ficha.entradas.inicio[1]))
	vista = MapaVista.new(d, c); vista.desierta = Partida.suelta; mundo.add_child(vista)
	var a := Actor.new(vista, Equipo.aspecto(p.aspecto, p.cosas)); vista.orden.add_child(a); vista.jugador = a; a.colocar(c, p.mira); vista.alumbrar()
	jugador = Jugador.new(a); add_child(jugador); cuerpo.mira()
	p.lugar = mapa; _anotar_sitio(); _estilo()
	if d.ficha.has("mirador"): mirador = MapaVista.new(MapaDatos.de(d.ficha.mirador.mapa), Vector2i(int(d.ficha.mirador.x), int(d.ficha.mirador.y)) + c); pantalla.abajo.add_child(mirador); camara_mirador.make_current()
	pantalla.hondo = 0.5 if d.ficha.get("mirador", {}).get("altura", 0) > 8 else 0.75
	pantalla.lugar(_altura(), true)
	_camara(); hud.visible = true; hud._sala = ""
	ojos.poner(Ajustes.valores.vista == 1)
	Avisos.mapa_cambiado.emit(mapa)

func _anotar_sitio() -> void:
	var a := jugador.actor
	Partida.personaje.casilla = [a.casilla.x, a.casilla.y]; Partida.personaje.mira = a.mira

func _camara() -> void:
	var w := vista.datos.ancho * 16; var h := vista.datos.alto * 16
	var p := jugador.actor.position + Vector2(8, -20 if vista.fuera else -14)
	var m := pantalla.vista() / 2
	if mirador == null or pantalla.sitio != "alto":      # con el barrio debajo no hay borde que tapar
		var o := Vector2(vista.datos.origen * 16)
		p.x = o.x + w / 2.0 if w < m.x * 2 else clampf(p.x, o.x + m.x, o.x + w - m.x)
		p.y = o.y + h / 2.0 if h < m.y * 2 else clampf(p.y, o.y + m.y, o.y + h - m.y)
	# si el diálogo taparía al personaje, la cámara baja un poco
	var tapa := dialogo.visible and jugador.actor.position.y - p.y > 8
	_hueco = move_toward(_hueco, minf(jugador.actor.position.y - p.y + 4, 62) if tapa else 0.0, get_process_delta_time() * 220)
	camara.position = (p + Vector2(0, _hueco)).round()
	if mirador:                                          # el borde del edificio casa arriba y abajo; lo demás se mueve más despacio, como lo lejano
		var f: Dictionary = vista.datos.ficha.mirador; var q := Vector2(w / 2.0, float(f.borde) * 16); var k := pantalla.escala / pantalla.escala_abajo()
		camara_mirador.position = (q + Vector2(f.x, f.y) * 16 + (camara.position - q) * k).round(); mirador.cerca(camara_mirador.position)

func _altura() -> String:
	if vista.datos.ficha.has("mirador") and vista.datos.al_aire(jugador.actor.casilla): return "alto"
	return "calle" if vista.fuera else "dentro"

func _process(_d: float) -> void:
	Informe.cuadro(_d)
	if vista == null: return
	pantalla.lugar(_altura()); _trama(); _camara(); vista.cerca(camara.position)
	jugador.activo = not ocupado; Tiempo.corre = (not ocupado or movil != null) and (lid == null or lid.en_la_calle)
	hud.objetivo = {} if ocupado else jugador.objetivo
	hud.sala(vista.datos.sala(jugador.actor.casilla))
	if not ocupado and gps.atender(_d): Avisos.nota.emit("Has llegado"); Sonido.suena("timbre", -18)
	_ver_en_lo_oscuro(_d); _sonar()
	if movil and movil.activo and (lid or cuerpo.mal() or _pendiente != ""): movil.guardar()      # algo no puede esperar
	if not ocupado and lid == null: var q := paso.atender(_d); if q: await _otro_barrio(q); return
	if not ocupado and lid == null and cuerpo.mal(): await cuerpo.cae(); return
	if not ocupado and lid == null and _pendiente != "":
		var d := _pendiente; _pendiente = ""
		await conversar(d)

var cuerpo: MiCuerpo
var pendencia: Pendencia
var linterna := false            # la luz del móvil
var movil: Movil                 # mientras lo miras
var apunta := false              # con la cámara: se puede mirar alrededor sin soltarlo
var _cada := 0.0
var _hay_luz := 1.0
var _pulsado := -1.0             # cuánto lleva apretado el botón del móvil: corto, el móvil; largo, la linterna
func _ver_en_lo_oscuro(d: float) -> void:
	## Los ojos tardan en hacerse a la oscuridad y se deslumbran enseguida. La linterna no deja que se acostumbren.
	_cada -= d
	if _cada <= 0.0: _cada = 0.5; _hay_luz = Luces.claridad(vista.datos, jugador.actor.casilla)
	if linterna and not Equipo.busca(Partida.personaje.cosas, "movil") and lid == null: linterna = false
	var meta := 1.0 - smoothstep(0.10, 0.32, _hay_luz + (0.15 if linterna else 0.0)); Luces.ojos = move_toward(Luces.ojos, meta, d * (0.10 if meta > Luces.ojos else 0.9)); vista.alumbra(linterna); var ya := jugador.actor.accion
	if linterna and lid == null and ya == null: jugador.actor.hace("linterna")
	elif not linterna and ya and ya.id == "linterna": ya.suelta()
	RenderingServer.global_shader_parameter_set("ojos", Luces.ojos); RenderingServer.global_shader_parameter_set("linterna", 1.0 if linterna else 0.0)
	_lleva_hora(d)
	if _pulsado >= 0.0:
		_pulsado += d
		if _pulsado > 0.35: _pulsado = -1.0; encender_linterna()

var _hora := 0.0                 # segundos que le quedan al brazo en alto
func mirar_hora() -> void:
	## Levanta la muñeca. Pulsando otra vez, la baja.
	if not Partida.personaje.cosas.puesto.has("muneca"): Avisos.nota.emit("No llevas reloj. Queda el móvil" if Equipo.busca(Partida.personaje.cosas, "movil") else "No llevas reloj"); return
	if _hora > 0.0: _hora = 0.0; return
	_hora = 3.5; if jugador.actor.accion == null: jugador.actor.hace("hora")

func _lleva_hora(d: float) -> void:
	_hora = maxf(0.0, _hora - d) if not ocupado and lid == null else 0.0; hud.muneca = move_toward(hud.muneca, 1.0 if _hora > 0.0 else 0.0, d * (3.0 if ojos.activa else 5.0))
	var ya := jugador.actor.accion if jugador else null; if ya and ya.id == "hora" and _hora <= 0.0: ya.suelta()

func gesto(id: String, o := {}, altura := -1.0) -> Gestos.Accion:
	## Hace el gesto y espera a que la mano llegue. Si te pones a andar o te caes antes, se queda sin hacer: devuelve null.
	if id == "" or jugador == null: return null
	var a := jugador.actor; var ac := a.hace(id, o, altura); if ac == null: return null
	while is_instance_valid(a) and a.accion == ac and not ac.llega and not ac.volviendo(): await get_tree().process_frame
	return ac if ac.llega else null

func deja_gesto(ac: Gestos.Accion) -> void: if ac: ac.suelta()

func encender_linterna() -> void:
	if not Equipo.busca(Partida.personaje.cosas, "movil"): Avisos.nota.emit("No llevas el móvil"); return
	linterna = not linterna; Sonido.suena("clic", -16)

func _sonar() -> void:
	var fuera := vista.datos.al_aire(jugador.actor.casilla)
	Sonido.ambiente("lluvia", (-9.0 if fuera else -24.0) if Tiempo.llueve() else -60.0)
	Sonido.ambiente("zumbido", -24.0 if Tiempo.es_de_noche() else -40.0)
	Sonido.ambiente("casa", -26.0)
	var m: Dictionary = Catalogo.ficha("criatura", Partida.personaje.criatura).get("musica", {})      # cada criatura, la suya
	Sonido.musica(m.get("noche" if Tiempo.es_de_noche() else "calle", "") if vista.fuera else m.get("dentro", ""))

func _unhandled_input(e: InputEvent) -> void:
	ojos.raton(e)
	if e.is_action_pressed("informe") and not e.is_echo():
		get_viewport().set_input_as_handled()
		if Partida.en_juego and vista and not ocupado and lid == null: autoguardar()
		await RenderingServer.frame_post_draw
		var r := Informe.guardar(get_viewport().get_texture().get_image())
		Avisos.nota.emit("Informe guardado" if r else "No se ha podido guardar el informe")
		if r and not Ajustes.valores.pantalla_completa: OS.shell_show_in_file_manager(ProjectSettings.globalize_path(r))
		return
	if lid and not ocupado:
		if e.is_action_pressed("actuar") and pendencia.activa() and lid.rival() == null and not e.is_echo() and not e.is_action("saltar"): get_viewport().set_input_as_handled(); pendencia.acaba(); return
		if lid.atiende(e): get_viewport().set_input_as_handled(); return
		if e.is_echo() or not lid.yo: return
		if e.is_action_pressed("pensar") and lid.yo.en_pie(): get_viewport().set_input_as_handled(); await pensar()
		elif e.is_action_pressed("menu"): get_viewport().set_input_as_handled(); await _pausa_duelo()
		elif e.is_action_pressed("vista"): get_viewport().set_input_as_handled(); cambiar_vista()
		return
	if ocupado or vista == null or e.is_echo(): return
	if e.is_action_pressed("cubrirse"): get_viewport().set_input_as_handled(); pendencia.empieza()      # las manos en guardia: a partir de ahí, pegar es pegar
	elif e.is_action_pressed("saltar"): get_viewport().set_input_as_handled(); jugador.salta()      # el espacio pasa los diálogos, pero en la calle salta
	elif e.is_action_pressed("actuar") and jugador.objetivo:
		get_viewport().set_input_as_handled()
		var o := jugador.objetivo
		if o.has("actor"):
			var v: Actor = o.actor
			v.quieto = true; var r := jugador.actor.pies() - v.pies()
			v.mirar(("derecha" if r.x > 0 else "izquierda") if absf(r.x) > absf(r.y) else ("abajo" if r.y > 0 else "arriba"))
			ojos.con = v; await conversar(o.habla, v.ficha_id); ojos.con = null
			if is_instance_valid(v): v.quieto = false
		elif jugador.actor.accion and jugador.actor.accion.id != "linterna" and not jugador.actor.accion.llega and not jugador.actor.accion.volviendo(): pass      # ya está con la mano en camino
		elif o.get("objeto", {}).has("luz"):
			if await gesto("pulsar", o.objeto): Luces.pulsa(o.objeto.luz); Sonido.suena("clic", -10)
		elif o.pasa: await pasar(o.objeto)
		elif o.has("suelo"): await recoger(o.suelo)
		elif o.habla: await conversar(o.habla, "", o.get("objeto", {}))
		else: await inventario()
	elif (e.is_action_pressed("acercar") or e.is_action_pressed("alejar")) and not ojos.activa:
		get_viewport().set_input_as_handled()
		if not pantalla.acercar(1 if e.is_action_pressed("acercar") else -1): Sonido.suena("atras", -24)
	elif e.is_action_pressed("vista"):
		get_viewport().set_input_as_handled(); cambiar_vista()
	elif e.is_action_pressed("movil"):
		get_viewport().set_input_as_handled(); _pulsado = 0.0
	elif e.is_action_released("movil") and _pulsado >= 0.0:
		get_viewport().set_input_as_handled(); _pulsado = -1.0; await sacar_movil()
	elif e.is_action_pressed("reloj"): get_viewport().set_input_as_handled(); mirar_hora()
	elif e.is_action_pressed("linterna"): get_viewport().set_input_as_handled(); encender_linterna()
	elif e.is_action_pressed("inventario"):
		get_viewport().set_input_as_handled(); await inventario()
	elif e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled(); await pausa()

func _trasiego() -> Trasiego:
	return Trasiego.new(Partida.personaje.cosas, vista.datos.id, jugador.actor.casilla)

func inventario() -> void:
	## Lo que llevas, junto a lo que tienes delante: un mueble que se abre, o solo el suelo.
	ocupado = true; var t := _trasiego(); var o: Dictionary = jugador.objetivo.get("objeto", {})
	if jugador.objetivo.has("registra"): t.con_persona(jugador.objetivo.registra)
	elif o and Objetos.mueble(o): t.con_mueble(o)
	var ac := await gesto("registrar", o, float(Gestos.uso(o).get("registra", 0.9)) if o else 0.15) if jugador.objetivo.has("registra") or t.mueble else null
	if t.mueble: Sonido.suena("cajon", -14)
	var v := Inventario.new(t); capa_ui.add_child(v); await v.cerrado
	v.queue_free(); vestir(); deja_gesto(ac)
	if t.otro_id and vista.tendidos.has(t.otro_id): var a := Objetos.aspecto(t.otro_id); if str(a) != str(vista.tendidos[t.otro_id].aspecto): vista.tendidos[t.otro_id].aspecto = a
	await get_tree().process_frame; ocupado = false

func vestir() -> void:
	## La ropa puesta se ve en el cuerpo, desde arriba y desde dentro.
	if jugador: var a := Equipo.aspecto(Partida.personaje.aspecto, Partida.personaje.cosas); if str(a) != str(jugador.actor.aspecto): jugador.actor.aspecto = a

func recoger(c: Vector2i) -> void:
	## Coger del suelo, sin abrir nada, lo último que cayó ahí.
	var s := Objetos.suelo(vista.datos.id, c); if s.lista.is_empty(): return
	if await gesto("coger", {"x": c.x, "y": c.y}, 0.08) == null or vista == null or Objetos.suelo(vista.datos.id, c).lista.is_empty(): return
	Avisos.nota.emit(_trasiego().coge({"c": s.lista[-1], "s": s, "de": "suelo", "casilla": c})); Sonido.suena("aceptar", -18)

func sacar_movil(abre := "") -> void:
	## Con el móvil en la mano el mundo sigue, y un minuto es un minuto.
	if not Equipo.busca(Partida.personaje.cosas, "movil"): Avisos.nota.emit("No llevas el móvil"); ocupado = false; return
	ocupado = true; Sonido.suena("aceptar", -18); Tiempo.a_ritmo_real = true; var a := jugador.actor
	var ac := a.hace("movil"); movil = Movil.new(gps, abre); capa_ui.add_child(movil); await movil.cerrado
	var m := movil; movil = null; apunta = false; if lid == null: Tiempo.a_ritmo_real = false
	if is_instance_valid(a): deja_gesto(ac)
	get_tree().create_timer(0.35).timeout.connect(m.queue_free); await get_tree().process_frame; ocupado = false

func cambiar_vista() -> void:
	Ajustes.poner("vista", 1 - int(Ajustes.valores.vista)); ojos.poner(Ajustes.valores.vista == 1); _trama()

func pasar(o: Dictionary) -> void:
	## Puertas y escaleras: se usan andando contra ellas o con «actuar».
	if ocupado: return
	ocupado = true
	if Gestos.uso(o).get("gesto", ""): await gesto(Gestos.uso(o).gesto, o)
	if o.get("cruza", false): await _cruzar(o); ocupado = false; return
	await efecto({"viaja": o.pasa, "sonido": o.get("sonido", "puerta")})
	ocupado = false

func _otro_barrio(q: Array) -> void:
	## La calle sigue igual al otro lado: solo cambia el mapa. Se conserva el paso, el aliento y hacia dónde se mira.
	ocupado = true; var antes := vista.datos.id; var giro := ojos.giro; var alza := ojos.alza; var es := jugador.esfuerzo; var ritmo := jugador._ritmo; var mira := jugador.actor.mira
	await fundido(1.0, 0.12); var gente := vista.foto_gente(); var coches := vista.trafico.foto() if vista.trafico else []
	Partida.personaje.casilla = [q[1].x, q[1].y]; ir_a(q[0], ""); var a := jugador.actor; a.mirar(mira); a.ajusta(q[3]); vista.seguir_gente(gente, q[2])
	if coches and vista.trafico: vista.trafico.seguir(coches, q[2])
	jugador.esfuerzo = es; a.esfuerzo = es; jugador._ritmo = ritmo; ojos.giro = giro + q[2]; ojos.alza = alza; paso.hecho(antes, q[0]); gps.calcular()
	for _k in 2: await get_tree().process_frame
	fundido(0.0, 0.18); ocupado = false

func _exit_tree() -> void: paso.acabar()

func _cruzar(o: Dictionary) -> void:
	## Una puerta dentro del mismo mapa: se abre con llave, se pasa y queda cerrada detrás.
	var a := jugador.actor; var paso := 1 if a.casilla.y < int(o.y) else -1; var c := Vector2i(a.casilla.x, int(o.y) + paso)
	if not vista.datos.pisable(c): c.x = int(o.x) + int(o.solido[0]) / 2
	Sonido.suena("puerta", -12); await fundido(1.0, 0.18); a.colocar(c, "abajo" if paso > 0 else "arriba")
	for i in 3:                                          # la cámara llega con el personaje, sin barrido
		await get_tree().process_frame
	await fundido(0.0, 0.18)

func conversar(id: String, con := "", o := {}) -> void:
	## o: el objeto del que se trata, para que las manos vayan a él.
	ocupado = true; var abre: Gestos.Accion = null
	if o and Gestos.uso(o).get("mira", false): abre = await gesto(str(Gestos.uso(o).gesto), o); Sonido.suena("cajon", -16)      # hay que abrirlo para ver lo que tiene
	dialogo.objeto = o; dialogo.hablar(id, con)
	await _terminar_dialogo(); dialogo.objeto = {}; deja_gesto(abre)

func _terminar_dialogo() -> void:
	while dialogo.abierto: await get_tree().process_frame
	if negro.color.a > 0.01 and vista: await fundido(0.0)
	if vista and Partida.en_juego: ocupado = false      # si ha muerto hablando, manda la pantalla de la muerte

func efecto(e: Dictionary) -> bool:
	## Efectos que necesitan pantalla. Devuelve false si cortan la conversación.
	match e.keys()[0]:
		"dormir", "pasar":
			await fundido(1.0, 0.6)
			if e.has("dormir"): autoguardar()
			var seguido: bool = await Tiempo.saltar(int(float(e.values()[0]) * 60) if e.has("dormir") else int(e.pasar))
			if e.has("dormir"):
				var p := Partida.personaje
				Ficha.modulo(p).satisfacer(p, "dormir", Tiempo.minuto)
			if cuerpo.mal(): return false                # no se ha despertado: lo que sigue es cosa de su cuerpo
			await get_tree().create_timer(0.5).timeout
			if seguido or _pendiente == "": await fundido(0.0, 0.8); return true
			return false                         # algo te ha despertado
		"viaja":
			await fundido(1.0, 0.3); Sonido.suena(e.get("sonido", "puerta"), -12)
			ir_a(e.viaja[0], e.viaja[1]); autoguardar(); await fundido(0.0, 0.3)
			return false
		"ascensor":
			var ops := []
			for p in e.ascensor: ops.append({"t": p[0], "apagada": p[1] == Partida.personaje.lugar})
			var m := Menu.abrir(capa_ui, ops, Vector2(104, 14), {"titulo": "Ascensor", "ancho_fijo": 112, "i": maxi(0, ops.find_custom(func(o: Dictionary) -> bool: return o.apagada))})
			var k := await m.esperar()
			if k < 0: return true
			await fundido(1.0, 0.3); Sonido.suena("ascensor", -10); await get_tree().create_timer(0.9).timeout
			ir_a(e.ascensor[k][1], "ascensor"); Sonido.suena("timbre", -14); autoguardar(); await fundido(0.0, 0.3)
			return false
		"guardar":
			var s := await ranuras(true)
			if s != "": Avisos.nota.emit("Partida guardada" if guardar(s) else "ERROR: " + Guardado.ultimo_error)
			return true
		"muere": morir(Partida.personaje.id, e.muere); return false
	return true

func guardar(s: String) -> bool:
	_anotar_sitio(); return Guardado.guardar(s)

func autoguardar() -> void:
	_anotar_sitio()
	if not Guardado.guardar("auto", true): Avisos.nota.emit("ERROR al autoguardar: " + Guardado.ultimo_error)

# --- muerte (por ahora, final de partida) ---
func morir(persona: String, texto: String) -> void:
	Avisos.muerte.emit(persona, texto)
	Partida.personaje.vivo = false; Partida.en_juego = false
	ocupado = true
	hud.visible = false; _pendiente = ""
	Sonido.musica(""); Sonido.suena("muerte", -6); Sonido.ambiente("casa", -60)
	var t := create_tween(); t.tween_method(func(v: float) -> void: filtro.material.set_shader_parameter("golpe", v), 0.0, 1.0, 1.4)
	await t.finished
	var f := Final.new(); f.texto = texto; capa_ui.add_child(f)
	await get_tree().create_timer(1.2).timeout
	var u := Guardado.ultima()
	var m := Menu.abrir(capa_ui, [{"t": "Cargar la última partida", "apagada": u == ""}, {"t": "Volver a la portada"}], Vector2(88, 136), {"cancelable": false, "centrado": true, "ancho_fijo": 144})
	var k := await m.esperar()
	await fundido(1.0); f.queue_free(); filtro.material.set_shader_parameter("golpe", 0.0)
	if k == 0: cargar(u)
	else: portada()

# --- pausa ---
func pausa() -> void:
	ocupado = true
	var est := Estado.new(); capa_ui.add_child(est)
	var k := 0
	while true:
		var m := Menu.abrir(capa_ui, [{"t": "Seguir"}, {"t": "Lo que llevas"}, {"t": "Móvil"}, {"t": "Diario"}, {"t": "Conocidos"}, {"t": "Guardar"}, {"t": "Cargar"}, {"t": "Opciones"}, {"t": "Ir a la portada"}], Vector2(10, 20), {"titulo": "Pausa", "ancho_fijo": 112, "i": k})
		k = await m.esperar()
		match k:
			-1, 0: break
			1: est.queue_free(); await inventario(); return
			2: est.queue_free(); await sacar_movil(); return
			3: est.diario = true; await est.cerrado; est.diario = false
			4: est.conocidos = true; await est.cerrado; est.conocidos = false
			5:
				est.visible = false
				var s := await ranuras(true)
				if s != "": Avisos.nota.emit("Partida guardada" if guardar(s) else "ERROR: " + Guardado.ultimo_error)
				est.visible = true
			6:
				est.visible = false
				var s := await ranuras(false)
				if s != "": est.queue_free(); await cargar(s); return
				est.visible = true
			7: est.visible = false; await opciones(); est.visible = true
			8:
				var c := Menu.abrir(capa_ui, [{"t": "No, seguir jugando"}, {"t": "Sí, salir sin guardar"}], Vector2(130, 118), {})
				if await c.esperar() == 1:
					await fundido(1.0); est.queue_free(); portada(); return
	est.queue_free(); ocupado = false

func ranuras(para_guardar: bool) -> String:
	var ids := ["1", "2", "3"] if para_guardar else ["auto", "1", "2", "3"]
	var ops := []
	for s in ids:
		var c := Guardado.cabecera(s)
		var n: String = "Auto" if s == "auto" else "Partida " + s
		ops.append({"t": n + ":  vacía" if c.is_empty() else "%s:  %s, %s %s" % [n, c.nombre, Tiempo.fecha_corta(int(c.fecha)), Tiempo.hora_texto(int(c.fecha))], "apagada": c.is_empty() and not para_guardar})
	var m := Menu.abrir(capa_ui, ops, Vector2(50, 52), {"titulo": "Guardar" if para_guardar else "Cargar", "ancho_fijo": 220})
	var k := await m.esperar()
	return "" if k < 0 else ids[k]

func opciones() -> void:
	var v := Ajustes.valores
	var rota := func(k: String, n: int, d: int) -> void: Ajustes.poner(k, posmod(v[k] + d, n))
	var ops := [
		{"t": "Vista", "valor": func() -> String: return ["Desde arriba", "Primera persona"][v.vista], "cambia": func(_d: int) -> void:
			if vista: cambiar_vista()
			else: Ajustes.poner("vista", 1 - int(v.vista))},
		{"t": "Primera persona", "valor": func() -> String: return "Ajustar", "abre": _opciones_ojos},
		{"t": "Color", "valor": func() -> String: return Ajustes.COLOR[v.color], "cambia": func(d: int) -> void: rota.call("color", 3, d)},
		{"t": "Tramado retro", "valor": func() -> String: return "Sí" if v.tramado else "No", "cambia": func(_d: int) -> void: Ajustes.poner("tramado", not v.tramado)},
		{"t": "Volumen", "valor": func() -> String: return str(v.volumen), "cambia": func(d: int) -> void: Ajustes.poner("volumen", clampi(v.volumen + d, 0, 10))},
		{"t": "Música", "valor": func() -> String: return str(v.musica) if v.musica else "No", "cambia": func(d: int) -> void: Ajustes.poner("musica", clampi(v.musica + d, 0, 10))},
		{"t": "Texto", "valor": func() -> String: return ["Lento", "Normal", "Al instante"][v.texto], "cambia": func(d: int) -> void: rota.call("texto", 3, d)},
		{"t": "Paso del tiempo", "valor": func() -> String: return ["Lento", "Normal", "Rápido"][v.reloj], "cambia": func(d: int) -> void: rota.call("reloj", 3, d)},
		{"t": "Pantalla completa", "valor": func() -> String: return "Sí" if v.pantalla_completa else "No", "cambia": func(_d: int) -> void: Ajustes.poner("pantalla_completa", not v.pantalla_completa)},
		{"t": "Imágenes por segundo", "valor": func() -> String: return "Ver" if v.fps else "No", "cambia": func(_d: int) -> void: Ajustes.poner("fps", not v.fps)},
		{"t": "Volver"}]
	var m := Menu.abrir(capa_ui, ops, Vector2(78, 2), {"ancho_fijo": 236})
	while true:
		var k: int = await m.elegido
		if k == -1 or k == ops.size() - 1: break
		if ops[k].has("abre"): m.activo = false; m.visible = false; await ops[k].abre.call(); m.visible = true; m.activo = true
		else: ops[k].cambia.call(1)
	m.activo = false; m.queue_free()

func _opciones_ojos() -> void:
	var v := Ajustes.valores; var pon := func(k: String, a: int, b: int, d: int) -> void: Ajustes.poner(k, clampi(v[k] + d, a, b))
	var ops := [
		{"t": "Campo de visión", "valor": func() -> String: return "%d°" % v.campo, "cambia": func(d: int) -> void: pon.call("campo", 60, 105, d * 5)},
		{"t": "Velocidad del ratón", "valor": func() -> String: return str(v.raton), "cambia": func(d: int) -> void: pon.call("raton", 1, 10, d)},
		{"t": "Velocidad del mando", "valor": func() -> String: return str(v.giro), "cambia": func(d: int) -> void: pon.call("giro", 1, 10, d)},
		{"t": "Píxeles", "valor": func() -> String: return ["Finos", "Medios", "Retro"][v.pixelado], "cambia": func(d: int) -> void: Ajustes.poner("pixelado", posmod(v.pixelado + d, 3))},
		{"t": "Luces de la noche", "valor": func() -> String: return "Completas" if v.noche else "Sencillas", "cambia": func(_d: int) -> void: Ajustes.poner("noche", 1 - int(v.noche)); ojos.rehacer_luces()},
		{"t": "Espejos y suelos pulidos", "valor": func() -> String: return "Sí" if v.reflejos else "No", "cambia": func(_d: int) -> void: Ajustes.poner("reflejos", not v.reflejos); ojos.reflejar()},
		{"t": "Sacudida de los golpes", "valor": func() -> String: return "Normal" if v.sacudida else "Suave", "cambia": func(_d: int) -> void: Ajustes.poner("sacudida", not v.sacudida)},
		{"t": "Vibración del mando", "valor": func() -> String: return "Sí" if v.vibra else "No", "cambia": func(_d: int) -> void: Ajustes.poner("vibra", not v.vibra)},
		{"t": "Volver"}]
	var m := Menu.abrir(capa_ui, ops, Vector2(50, 7), {"ancho_fijo": 220, "titulo": "Primera persona"})
	while true:
		var k: int = await m.elegido
		if k == -1 or k == ops.size() - 1: break
		ops[k].cambia.call(1)
	m.activo = false; m.queue_free()
