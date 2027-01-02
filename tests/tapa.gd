extends "res://tests/capturas.gd"
## ¿Cuánto te tapa tu propio cuerpo en primera persona? Con todos los duelistas, y con los cuerpos y ropas más aparatosos de una partida normal,
## en guardia, cubierto y en cada momento de cada golpe. Hace falta dibujar: xvfb-run … res://tests/tapa.tscn -- [carpeta para fotos]
const TODO := 0.30               # de la pantalla entera
const MEDIO := 0.22              # de la ventana de en medio, donde está el rival; en el instante del golpe, el doble
var mal := 0
var fotos := false
var peor := {}
const ARMADO := 0.34             # con algo en la mano, la mano y el arma se ven más
const TRAS_EL_ARMA := 0.50       # cubrirse con una porra es ponérsela delante
const CAPA := 1 << 15

func _salida() -> int: return 1 if mal else 0

func _mide() -> Array:
	## Solo tu cuerpo, sobre un fondo que no se parece a nada: se cuentan los puntos que no son fondo.
	var o := j.ojos; var c := o.camara; var antes := c.cull_mask; var e: Environment = o._entorno.environment; o._capa(o._mio, CAPA); c.cull_mask = CAPA
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 1, 0); RenderingServer.render_loop_enabled = true
	for _i in 2: await RenderingServer.frame_post_draw
	var im := j.pantalla.ojos.get_texture().get_image(); RenderingServer.render_loop_enabled = false; c.cull_mask = antes; o._capa(o._mio, 1); e.background_mode = Environment.BG_SKY
	var n := 0; var m := 0; var t := 0; var w := im.get_width(); var h := im.get_height(); var z := Rect2(w * 0.35, h * 0.28, w * 0.30, h * 0.44)
	for y in range(0, h, 2): for x in range(0, w, 2):
		var q := im.get_pixel(x, y); var es := not (q.g > 0.9 and q.r < 0.1 and q.b < 0.1); n += int(es)
		if z.has_point(Vector2(x, y)): t += 1; m += int(es)
	return [n / float((w / 2) * (h / 2)), m / float(t)]

func _mira(quien: String, que: String, medio: float, todo := TODO, algo := 0.0) -> void:
	j.ojos._d = 1.0; j.ojos._process(0.0001); var r: Array = await _mide(); if todo == TODO: peor[quien] = [maxf(peor.get(quien, [0, 0])[0], r[0]), maxf(peor.get(quien, [0, 0])[1], r[1])]
	var vale: bool = r[0] >= algo and r[0] <= todo and r[1] <= medio; if not vale: mal += 1
	if fotos or not vale: print("  %s %-13s %-22s pantalla %2d %%, en medio %2d %%" % ["bien: " if vale else "FALLO:", quien, que, r[0] * 100, r[1] * 100])
	if fotos: await foto(("%s_%s" % [quien, que.replace(" ", "_")]).replace("/", "-"))

func _posturas(quien: String) -> void:
	## El combate, congelado en cada postura.
	var c := j.lid.yo; j.lid.parada = true; var p := func(e: String, g: String, serie: int, k: float) -> void:
		c.estado = e; c.golpe = g; c.serie = serie; c.dura = 1.0; c.t_estado = k; c.t_dolor = 9.0; c.aliento = c.aliento_max(); j.ojos.alza = -0.06; j.ojos._punyos = 1.0
		for _n in 12: j.ojos._d = 0.2; j.ojos._cuerpo(j.jugador.actor, (j.jugador.actor.sitio() + Vector2(8, -5)) / 16.0)
	p.call("libre", "", 0, 0.0); await _mira(quien, "guardia", MEDIO if c.arma == "punos" else ARMADO)
	p.call("bloquea", "", 0, 0.0); await _mira(quien, "cubierto", MEDIO if c.arma == "punos" else TRAS_EL_ARMA)
	for g: String in ["rapido", "fuerte"]: for s in (3 if g == "rapido" else 2):
		for k: Array in [["prepara", 0.5], ["prepara", 0.85], ["pega", 0.5], ["recupera", 0.3], ["recupera", 0.7]]: p.call(k[0], g, s, k[1]); await _mira(quien, "%s %d %s %.1f" % [g, s, k[0], k[1]], MEDIO * 2.0 if k[0] != "recupera" else MEDIO * 1.6 if c.arma == "punos" else 0.40)

func _tranquilo(quien: String) -> void:
	## Una partida normal: parado y andando, mirando al frente no se ve nada tuyo en medio; mirando al suelo te ves, pero ves también el suelo.
	for q: Array in [["al frente", -0.06, 0.12, 0.02], ["algo abajo", -0.5, 0.35, 0.10], ["a los pies", -1.42, 0.60, 0.80]]:
		for anda: bool in [false, true]:
			if anda: Input.action_press("arriba"); await espera(0.35)
			j.ojos.alza = q[1]; j.ojos._d = 0.1; await _mira(quien, "%s%s" % [q[0], " andando" if anda else ""], q[3], q[2], 0.02 if q[1] < -1.0 else 0.0); Input.action_release("arriba"); await espera(0.15)

func _guion(a: PackedStringArray) -> void:
	fotos = a.size() > 0; get_window().size = Vector2i(640, 400) if fotos else Vector2i(320, 200); Ajustes.valores.pixelado = 0
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6)
	while j.dialogo.abierto: await pulsa("actuar")
	Ajustes.poner("vista", 1); j.ir_a("azotea", "ascensor"); await espera(0.5); if not j.ojos.activa: j.ojos.poner(true)
	var ropa := {}; for id: String in Catalogo.todas("duelista"): var su: String = Catalogo.ficha("duelista", id).arma; ropa[id] = [Catalogo.ficha("duelista", id).aspecto, ["punos"] if su == "punos" else ["punos", su]]
	var base: Dictionary = Partida.personaje.aspecto
	for q in [["abrigo_gordo", {"torso": "abrigo", "talla": 1.1, "grosor": 0.05, "extras": ["mochila", "bufanda"]}], ["bajita", {"cuerpo": "f", "torso": "abrigo", "talla": 0.9, "grosor": 0.05, "extras": ["bolso"]}], ["flaco", {"torso": "camiseta", "talla": 1.0, "grosor": -0.02}]]:
		var x := base.duplicate(true); x.merge(q[1], true); ropa[q[0]] = [x, ["punos"]]
	for id: String in ropa:
		if fotos and not id in a: continue
		j.jugador.actor.aspecto = ropa[id][0].duplicate(); j.jugador.actor.colocar(Vector2i(18, 13), "derecha"); j.ojos.giro = -PI / 2; await espera(0.1); await _tranquilo(id)
		for arma: String in Array(ropa[id][1]):
			j.jugador.actor.colocar(Vector2i(18, 13), "derecha"); j.ojos.giro = -PI / 2; j.lid = Lid.new(j.vista); j.add_child(j.lid); j.hud.lid = j.lid
			j.lid.entra(j.jugador.actor, Partida.personaje, arma, "yo", true); j.jugador.actor.aspecto = Duelos.vestido({"aspecto": ropa[id][0]}, arma); await espera(0.1)
			await _posturas("%s/%s" % [id, arma]); j.lid.suelta(); j.lid.queue_free(); j.lid = null; j.hud.lid = null; await espera(0.05)
	for k in peor: print("  %-20s lo más que tapa: pantalla %2d %%, en medio %2d %%" % [k, peor[k][0] * 100, peor[k][1] * 100])
	print("TAPA: %d fallos" % mal)
