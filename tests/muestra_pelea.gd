extends "res://tests/capturas.gd"
## Vídeo corto de las animaciones de pelea: dos peleas vistas de lado y una en primera persona. Necesita pantalla:
## xvfb-run … godot --write-movie pelea.avi --fixed-fps 30 … res://tests/muestra_pelea.tscn   Escribe en qué segundo empieza y acaba cada trozo.
func _marca(n: String) -> void: print("TROZO %s %.2f" % [n, Engine.get_process_frames() / 30.0])

func _pon(id: String, arma: String, c: Vector2i, mira: String, l: Lid, bando: String) -> Actor:
	var f := Duelos.ficha(id, id); var a := Actor.new(j.vista, Duelos.vestido(f, arma)); a.ficha_id = id; j.vista.orden.add_child(a); a.colocar(c, mira)
	var k := l.entra(a, f, arma, bando); k.rumbo = Vector2(Actor.DIR[mira]); return a

var _mira := []                  # los dos a los que sigue la cámara
func _encuadra() -> void:
	## Justo antes de dibujar, la cámara deja tus ojos y se pone de lado, a la altura del pecho.
	if _mira.size() < 2: return
	var m: Vector2 = (_mira[0].pies() + _mira[1].pies()) / 32.0; var c := j.ojos.camara; var l: float = (_mira[0].pies() - _mira[1].pies()).length() / 16.0
	var v: Vector2 = (_mira[1].pies() - _mira[0].pies()).normalized(); var de_lado := atan2(-v.y, v.x); if absf(angle_difference(_giro, de_lado)) > PI / 2: de_lado += PI
	_centro = m if _centro == Vector2.ZERO else _centro.lerp(m, 0.12); _giro = lerp_angle(_giro, clampf(wrapf(de_lado, -PI, PI), -1.1, 1.1), 0.05); var q := Vector2(sin(_giro), cos(_giro)) * clampf(l + 2.4, 3.6, 5.0)
	RenderingServer.camera_set_transform(c.get_camera_rid(), Transform3D(Basis(), Vector3(_centro.x + q.x, 1.75, _centro.y + q.y)).looking_at(Vector3(_centro.x, 1.15, _centro.y))); if j.ojos._mio: j.ojos._mio.visible = false
var _centro := Vector2.ZERO
var _giro := -0.25

func _lado(n: String, uno: Array, otro: Array, s: float) -> void:
	j.jugador.actor.colocar(C + Vector2i(-4, -3), "derecha"); var l := Lid.new(j.vista); l.parada = true; j.add_child(l); var a := _pon(uno[0], uno[1], C, "derecha", l, "a"); var b := _pon(otro[0], otro[1], C + Vector2i(3, 0), "izquierda", l, "b")
	_mira = [a, b]; _centro = Vector2.ZERO; _giro = -0.25; j.hud.visible = false; await espera(0.6); RenderingServer.render_loop_enabled = true; await espera(0.3); _marca(n); l.parada = false; var t := 0.0; var fin := 0.0
	while t < s and fin < 2.2:
		await get_tree().process_frame; var d := 1.0 / 30.0; t += d; if l.reglas.acabada: fin += d
		if prueba and int(t * 30) % 45 == 0: await foto("%s_%02d" % [n, int(t * 10)])
	_marca("fin"); RenderingServer.render_loop_enabled = false; _mira = []; l.suelta(); l.queue_free(); a.queue_free(); b.queue_free(); await espera(0.2); if j.ojos._mio: j.ojos._mio.visible = true
var prueba := false

const C := Vector2i(60, 67)
func _guion(a: PackedStringArray) -> void:
	prueba = a.size() > 0; RenderingServer.frame_pre_draw.connect(_encuadra)
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6)
	while j.dialogo.abierto: await pulsa("actuar")
	Ajustes.poner("vista", 1); await hora("2027-01-08", "18:12"); j.ir_a("manzana", "portal"); await espera(1.0); if not j.ojos.activa: j.ojos.poner(true)
	while j.ojos.falta() > 0: await espera(0.2)
	await _lado("lado1", ["portero", "punos"], ["boxeadora", "punos"], 16.0)
	await _lado("lado2", ["navajero", "navaja"], ["corriente", "punos"], 12.0)
	j.jugador.actor.colocar(C, "derecha"); j.ojos.giro = -PI / 2; j.ojos.alza = -0.06; var l := Lid.new(j.vista); l.parada = true; j.add_child(l); j.lid = l; j.hud.lid = l; j.hud.visible = true
	l.entra(j.jugador.actor, Partida.personaje, "punos", "yo", true); var b := _pon("vigilante", "punos", C + Vector2i(3, 0), "izquierda", l, "b"); await espera(0.6)
	RenderingServer.render_loop_enabled = true; await espera(0.3); _marca("ojos"); l.parada = false; var t := 0.0; var k := 0
	while t < 16.0 and not l.reglas.acabada:
		var lejos := b.pies().distance_to(j.jugador.actor.pies()) / 16.0; if lejos > 1.1: Input.action_press("arriba")
		else: Input.action_release("arriba")
		if lejos < 1.35: k += 1; await pulsa("cubrirse" if k % 5 == 3 else "pegar", 0.5 if k % 5 == 3 else 0.35 if k % 4 == 0 else 0.05); t += 0.3
		await espera(0.3); t += 0.35
	await espera(1.5); _marca("fin")
