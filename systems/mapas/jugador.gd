class_name Jugador
extends Node
## Convierte teclado o mando en movimiento libre de un Actor: ocho direcciones, con arranque y frenada suaves.
var actor: Actor
var activo := true
var objetivo := {}               # lo que tengo delante
var esfuerzo: Esfuerzo
var corriendo := false
var _empuja := 0.0               # segundos empujando algo
var _ritmo := Actor.VEL_ANDAR    # a lo que va: de andar a correr se pasa en medio segundo, no de golpe

func _init(a: Actor) -> void:
	actor = a; actor.name = "Jugador"; esfuerzo = Esfuerzo.new(Partida.personaje); actor.esfuerzo = esfuerzo

func salta() -> void: if activo: esfuerzo.salta()

func _process(d: float) -> void:
	if actor.lucha: objetivo = {}; corriendo = false; esfuerzo.aliento = minf(actor.lucha.aliento, esfuerzo.tope()); return      # lo lleva la pelea
	_mirar_delante()
	if not activo: corriendo = false; _ritmo = Actor.VEL_ANDAR; _cuerpo(d); actor.andar(Vector2.ZERO, 0, d); return
	var ojos := Juego.i.ojos
	var v := ojos.empuje() if ojos.activa else Input.get_vector("izquierda", "derecha", "arriba", "abajo", 0.25)
	var f := Partida.personaje
	var la := Equipo.lastre(f); esfuerzo.lastre = la
	corriendo = Input.is_action_pressed("correr") and la < 0.8 and v.length() > 0.5 and esfuerzo.puede_correr() and Ficha.modulo(f).puede_correr(f, Tiempo.minuto) and Salud.CORRE[Salud.nivel(f)] > 0.0
	_ritmo = move_toward(_ritmo, Actor.VEL_CORRER * esfuerzo.rapidez() if corriendo else Actor.VEL_ANDAR, d * (115.0 if corriendo else 240.0)) if v else Actor.VEL_ANDAR
	_cuerpo(d)
	var choca := actor.andar(v, _ritmo * (Salud.CORRE if corriendo else Salud.PASO)[Salud.nivel(f)] * (0.82 if ojos.activa else 1.0) * (1.0 - 0.45 * la), d)      # a pie de calle se va más despacio: marea menos
	if ojos.activa: actor.mira = ojos.cardinal()      # se anda hacia un lado y se mira a otro
	# andar contra una puerta o unas escaleras es usarlas
	_empuja = _empuja + d if choca and v.length() > 0.5 and (not ojos.activa or v.dot(ojos.rumbo()) > 0.3) else 0.0
	if _empuja > 0.1 and objetivo.get("pasa", []): _empuja = 0.0; Juego.i.pasar(objetivo.objeto)

func _cuerpo(d: float) -> void:
	var volaba := esfuerzo.en_aire; esfuerzo.avanza(d, corriendo and actor.moviendo)
	if esfuerzo.en_aire and not volaba: Sonido.suena("paso", -17, 1.25)
	elif volaba and not esfuerzo.en_aire: Sonido.suena("paso", -10, 0.72)

func _mirar_delante() -> void:
	## Primero las personas cercanas hacia las que miro; si no hay, el objeto que tengo delante.
	objetivo = {}
	var pies := actor.pies(); var dir := Juego.i.ojos.rumbo() if Juego.i.ojos.activa else Vector2(Actor.DIR[actor.mira]); var lado := Vector2(-dir.y, dir.x)
	var mejor := 30.0
	for v: Actor in actor.mapa.vecinos.values():
		var r := v.pies() - pies
		if v.habla != "" and r.length() < mejor and r.normalized().dot(dir) > 0.55:
			mejor = r.length(); objetivo = {"nombre": v.nombre, "habla": v.habla, "actor": v, "pasa": [], "pos": v.position + Vector2(8, -38)}
	if objetivo: return
	for v: Actor in actor.mapa.tendidos.values():          # quien está en el suelo
		var r := v.pies() - pies
		if r.length() < mejor and (r.length() < 10.0 or r.normalized().dot(dir) > 0.3): mejor = r.length(); objetivo = {"nombre": "%s, %s" % [v.nombre, "sin sentido" if v.caido == "inconsciente" else "no respira"], "habla": "", "registra": v.ficha_id, "pasa": [], "pos": v.position + Vector2(8, -12)}
	if objetivo: return
	for k in [0, -6, 6]:
		var c := Vector2i(((pies + dir * 15 + lado * k) / 16.0).floor())
		var o := actor.mapa.datos.objeto_en(c)
		if o.is_empty() or (o.has("si") and not Narrativa.cumple(o.si)): continue
		var mue := Objetos.mueble(o)
		objetivo = {"nombre": Luces.rotulo(o.luz) if o.has("luz") else o.get("nombre", Catalogo.ficha("mueble", mue).nombre if mue else ""), "abre": mue != "", "habla": o.get("habla", ""), "pasa": o.get("pasa", [true] if o.get("cruza", false) else []), "objeto": o, "pos": Vector2(c * 16) + Vector2(8, -6)}
		return
	for k in [15, 4, 24]:                                  # por último, lo que haya por el suelo
		var c := Vector2i(((pies + dir * k) / 16.0).floor())
		if not Objetos.hay(actor.mapa.datos.id, c): continue
		var l: Array = Objetos.suelo(actor.mapa.datos.id, c).lista; if l.is_empty(): continue
		objetivo = {"nombre": Equipo.nombre(l[-1]) + (" y %d más" % (l.size() - 1) if l.size() > 1 else ""), "habla": "", "pasa": [], "suelo": c, "abre": l.size() > 1, "pos": Vector2(c * 16) + Vector2(8, 2)}
		return
