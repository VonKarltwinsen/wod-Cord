class_name Actor
extends Node2D
## Cuerpo en el mapa de cualquier persona, jugador incluido. El jugador se mueve libre, al píxel; los vecinos siguen
## un camino por casillas (también en diagonal), que cuesta mucho menos y permite llenar la calle.
const DIR := {"abajo": Vector2i.DOWN, "arriba": Vector2i.UP, "izquierda": Vector2i.LEFT, "derecha": Vector2i.RIGHT}
const ANDAR := 0.5               # segundos por casilla de un vecino, si no se sabe quién es: metro y medio por segundo
const VEL_ANDAR := 72.0          # píxeles por segundo del jugador
const VEL_CORRER := 128.0
const PIE := Vector2(5, 3)       # media huella: lo que choca con las cosas
var mapa: MapaVista
var aspecto: Dictionary
var casilla := Vector2i.ZERO
var destino := Vector2i.ZERO
var mira := "abajo"
var moviendo := false
var ficha_id := ""
var andares := ""                 # su manera de andar: vacía, la corriente
var senyales := []                 # golpes y sangre que se le ven (Salud.aspecto)
var nombre := ""
var habla := ""
var puesto := Vector2i(-1, -1)   # adónde quiere ir un vecino
var ronda := 0                   # casillas que pasea alrededor de su puesto
var se_va := false
var bloque := {}                 # tramo de rutina que está cumpliendo
var salida := Vector2i(-1, -1)
var lucha: Combatiente             # mientras pelea, lo mueve systems/combate/lid.gd
var caido := ""                   # «inconsciente» o «muerto»: tendido en el suelo
var t_caida := 99.0              # segundos desde que cayó
var quieto := false              # conversando
var esfuerzo: Esfuerzo           # solo quien puede correr y saltar a su antojo: de momento, el jugador
var mandado := false             # lo mueve otro sistema (quien huye de una pelea, quien se para a mirar)
var _encaja := false             # le han devuelto el mando: antes de seguir, se centra en su casilla
var accion: Gestos.Accion        # el gesto que está haciendo ahora mismo
var andar_en := ANDAR             # lo que tarda él en concreto
var que := {}                    # lo que hace con lo que tiene alrededor: lo lleva Quehacer
var vueltas := 0
var holgura := 0.0               # segundos que lleva ganados a su rutina: lo que puede pararse por el camino
var parada := 0.0
var visto := Vector2i(99999, 0)
var saluda := ""
var frente := Vector2.ZERO        # hacia dónde mira exactamente cuando está de charla
var _cruza := false
var _dur := ANDAR
var _pos := Vector2.ZERO         # posición exacta, con decimales
var _vel := Vector2.ZERO
var _trecho := 0.0               # píxeles andados: marca el paso de la animación
var _t := 0.0
var _espera := 0.0
var via: Array[Vector2i] = []    # puntos por los que pasa antes de llegar: los trayectos largos se andan a tramos cortos
var _ruta: Array[Vector2i] = []  # camino ya calculado: solo se rehace si cambia el destino o algo estorba
var _s := Sprite2D.new()
const BORDE := preload("res://systems/mapas/contorno.gdshader")

func _init(m: MapaVista, a: Dictionary) -> void:
	mapa = m; aspecto = a

func _ready() -> void:
	var som := Sprite2D.new(); som.texture = MapaVista.pieza("sombra"); som.position = Vector2(8, -2); add_child(som)
	if Retratista.i:
		_s.texture = Retratista.i.get_texture(); _s.region_enabled = true; _s.region_filter_clip_enabled = true; _s.centered = false; _s.offset = Vector2(-8, -46)
		var m := ShaderMaterial.new(); m.shader = BORDE; _s.material = m; add_child(_s)
	_foto()

func colocar(c: Vector2i, hacia := "") -> void:
	casilla = c; destino = c; moviendo = false
	if hacia != "": mira = hacia
	position = Vector2(c * MapaDatos.C) + Vector2(0, MapaDatos.C); _pos = position; _vel = Vector2.ZERO
	_foto()

func hace(id: String, o := {}, altura := -1.0) -> Gestos.Accion:
	## Empieza un gesto. Devuelve la acción para saber cuándo llega la mano, o null si ahora no puede.
	if lucha or caido or (esfuerzo and esfuerzo.en_aire): return null
	accion = Gestos.accion(id, o, altura)
	if accion and accion.punto.x < 1e6:
		var r := accion.punto - _pos - Vector2(8, -5)
		if accion.f.has("ojos"): accion.desvio = r + Vector2(0, 2)
		elif not moviendo: mira = ("derecha" if r.x > 0 else "izquierda") if absf(r.x) > absf(r.y) else ("abajo" if r.y > 0 else "arriba")
	return accion

func _gesticula(d: float) -> void:
	if accion == null: return
	if lucha or caido: accion = null; return
	if moviendo and esfuerzo and not accion.f.get("andando", false): accion.suelta()      # si echas a andar, lo dejas
	accion.avanza(d)
	if accion.acaba: accion = null

func sitio() -> Vector2:
	## Dónde se ve el cuerpo: donde está o, si se sienta, en el asiento.
	return _pos + accion.desvio * accion.k() if accion else _pos

func mirar(d: String) -> void:
	mira = d; _foto()

func ajusta(p: Vector2) -> void:
	## Coloca los pies en un punto exacto, en casillas, si se cabe.
	var q := p * 16.0 - Vector2(8, -5)
	if cabe(q): _pos = q; position = _pos.round(); casilla = Vector2i((pies() / 16.0).floor()); destino = casilla; _foto()

func pies() -> Vector2:
	return position + Vector2(8, -5)

func cabe(p: Vector2) -> bool:
	## ¿Puedo poner los pies aquí? Mira las cuatro esquinas de la huella y a la gente cercana.
	var q := p + Vector2(8, -5)
	for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := Vector2i(((q + PIE * e) / 16.0).floor())
		if not mapa.datos.pisable(c): return false
	if mapa.trafico and mapa.trafico.corta(q, _pos + Vector2(8, -5)): return false
	for v: Actor in mapa.vecinos.values() + mapa.rivales.values():
		if v == self or v.caido or (v.lucha and not v.lucha.en_pie()): continue
		var r := (v.pies() - q).abs()
		if r.x < 10 and r.y < 7 and (v.pies() - q).length() < (v.pies() - _pos - Vector2(8, -5)).length(): return false
	return true

func andar(dir: Vector2, rapidez: float, d: float) -> bool:
	## Movimiento libre del jugador. Devuelve true si algo le corta el paso.
	## Se arranca al momento; de una carrera se frena en unos pasos, y en el aire apenas se corrige.
	var al_aire := esfuerzo != null and esfuerzo.en_aire
	if al_aire: _vel = _vel.move_toward(dir * maxf(rapidez, _vel.length()), d * 150.0) if dir else _vel
	else: _vel = _vel.move_toward(dir * rapidez, d * (900.0 if dir else 1100.0 if _vel.length() < 85.0 else 480.0))
	if dir:
		var eje := "derecha" if dir.x > 0 else "izquierda"; var otro := "abajo" if dir.y > 0 else "arriba"
		if absf(dir.x) > absf(dir.y) * 1.3: mira = eje
		elif absf(dir.y) > absf(dir.x) * 1.3: mira = otro
		elif mira != eje and mira != otro: mira = eje      # en diagonal se conserva hacia dónde ya mirabas
	var choca := false; var antes := _pos
	var paso := _vel * d; var trozos := maxi(1, ceili(maxf(absf(paso.x), absf(paso.y)) / 3.0))
	for _i in trozos:
		for eje in [Vector2(paso.x, 0), Vector2(0, paso.y)]:
			var s: Vector2 = eje / trozos
			if s == Vector2.ZERO: continue
			if cabe(_pos + s): _pos += s; continue
			choca = true
			# en una esquina o una puerta estrecha, resbala hacia el hueco en vez de pararse en seco
			var lado := Vector2(s.y, s.x).normalized().abs()
			if (dir.x == 0.0) != (dir.y == 0.0):
				for k in [3, 6, 9]:
					var libra := false
					for g in [1, -1]:
						if cabe(_pos + s + lado * k * g) and cabe(_pos + lado * g): _pos += lado * g * minf(1.0, s.length()); libra = true; choca = false; break
					if libra: break
	if choca and _pos.is_equal_approx(antes): _vel = Vector2.ZERO
	var hecho := _pos.distance_to(antes)
	moviendo = hecho > 0.05
	if moviendo:
		var t := int(_trecho / 15.0); _trecho += hecho
		if int(_trecho / 15.0) != t and not al_aire: Sonido.suena("paso", -20, randf_range(0.9, 1.1))
	else: _trecho = 0.0
	position = _pos.round()
	casilla = Vector2i((pies() / 16.0).floor()); destino = casilla
	_foto()
	return choca

func aparta(v: Vector2) -> bool:
	## Algo lo echa a un lado. Falso si no hay sitio.
	if not cabe(_pos + v): return false
	_pos += v; position = _pos.round(); casilla = Vector2i((pies() / 16.0).floor()); destino = casilla; return true

func desliza(v: Vector2, d: float) -> bool:
	## Movimiento mandado de fuera (una pelea): va justo a esa velocidad y devuelve true si da contra algo.
	_vel = v; var antes := _pos; var choca := false; var paso := v * d; var n := maxi(1, ceili(maxf(absf(paso.x), absf(paso.y)) / 3.0))
	for _i in n: for s: Vector2 in [Vector2(paso.x / n, 0), Vector2(0, paso.y / n)]:
		if s == Vector2.ZERO: continue
		if cabe(_pos + s): _pos += s
		else: choca = true
	_vel = (_pos - antes) / maxf(d, 0.0001); moviendo = _vel.length() > 3.0; var t := int(_trecho / 15.0); _trecho += _pos.distance_to(antes)
	if int(_trecho / 15.0) != t: Sonido.suena("paso", -22, randf_range(0.9, 1.1))
	position = _pos.round(); casilla = Vector2i((pies() / 16.0).floor()); destino = casilla; _foto(); return choca

func libre(c: Vector2i) -> bool:
	if mapa.jugador and mapa.jugador != self and (mapa.jugador.pies() - Vector2(c * 16) - Vector2(8, 11)).length() < 13: return false
	return mapa.datos.pisable(c) and mapa.actor_en(c) == null and not (mapa.trafico and mapa.trafico.ocupa(c))

func mover(d: Vector2i) -> bool:
	if moviendo: return false
	if d.x == 0 or d.y == 0: mira = DIR.find_key(d)
	elif mira in ["arriba", "abajo"]: mira = "abajo" if d.y > 0 else "arriba"
	else: mira = "derecha" if d.x > 0 else "izquierda"
	var c: Vector2i = casilla + d
	if not libre(c): _foto(); return false
	destino = c; moviendo = true; _t = maxf(_t - _dur, 0.0); _dur = andar_en * Vector2(d).length()
	return true

func _process(d: float) -> void:
	if self == mapa.jugador: _gesticula(d); return      # lo mueve Jugador
	if lucha: return
	if mandado:
		if not Tiempo.corre: return
		_gesticula(d)
		if _encaja:
			var q := Vector2(casilla * 16) + Vector2(0, 16); moviendo = false; _vel = Vector2.ZERO; _pos = _pos.move_toward(q, d * 60.0); position = _pos.round()
			if _pos == q: mandado = false; _encaja = false; destino = casilla; _ruta.clear(); _t = 0.0; _espera = 0.3
		_foto(); return
	if caido: t_caida += d; _foto(); return
	if Tiempo.corre: _gesticula(d)
	if not Tiempo.corre: return                        # conversaciones, menús y móvil: el mundo se para del todo
	if moviendo:
		_t += d
		var k := minf(_t / _dur, 1.0)
		_trecho += d / andar_en * 16.0
		_pos = Vector2(casilla).lerp(Vector2(destino), k) * MapaDatos.C + Vector2(0, MapaDatos.C); position = _pos.round()
		if k >= 1.0:
			casilla = destino; moviendo = false; holgura = clampf(holgura + _dur * (MapaVista.PASO * Tiempo.SEGUNDOS_POR_MINUTO[Ajustes.valores.reloj] / andar_en - 1.0), -20.0, 12.0)
			if puesto.x >= 0 and not quieto and _ruta.size() > 1: _rutina(0.0)      # enlaza con el paso siguiente sin pararse
			if moviendo: _pos = Vector2(casilla).lerp(Vector2(destino), minf(_t / _dur, 1.0)) * MapaDatos.C + Vector2(0, MapaDatos.C); position = _pos.round()
	elif puesto.x >= 0 and not quieto: _t = 0.0; _dur = 0.0; _rutina(d)
	_foto()

func _rutina(d: float) -> void:
	_espera -= d
	if mapa.fuera and (que or (accion and accion.id != "abrir")) and Quehacer.sigue(self, d): return
	if _espera > 0: return
	while via and casilla.distance_squared_to(via[0]) <= (4 if via.size() > 1 else 0): via.pop_front()
	var meta: Vector2i = via[0] if via else puesto
	if casilla != puesto and (via or se_va or ronda == 0 or casilla.distance_squared_to(puesto) > ronda * ronda):
		if _ruta.size() < 2 or _ruta[0] != casilla or _ruta[-1] != meta: _ruta = mapa.datos.camino(casilla, meta)
		if _ruta.size() < 2:
			_espera = 2.0
			if se_va: mapa.quitar(self)
		elif mapa.fuera and Quehacer.de_camino(self, d): pass
		elif mover(_ruta[1] - casilla): _ruta.pop_front()
		else: _espera = 0.5; _ruta.clear(); _rodear()
	elif se_va:
		if accion == null and not _cruza:                # abre la puerta y pasa
			_cruza = true
			if hace("abrir") == null: mapa.quitar(self)
		elif accion == null or accion.llega: mapa.quitar(self)
	elif mapa.fuera:
		if accion == null and not mapa.trafico_encima(self): Quehacer.parado(self)
	elif ronda > 0:
		_espera = randf_range(1.5, 6.0)
		mover(DIR.values().pick_random())

func ir_hacia(c: Vector2i) -> bool:
	## Un paso hacia allí. Falso si no hay camino.
	if _espera > 0.0 or moviendo: return true
	if _ruta.size() < 2 or _ruta[0] != casilla or _ruta[-1] != c: _ruta = mapa.datos.camino(casilla, c)
	if _ruta.size() < 2: return false
	if mover(_ruta[1] - casilla): _ruta.pop_front()
	else: _espera = 0.5; _ruta.clear(); _rodear()
	return true

func encara(v: Actor) -> void:
	## Se vuelve hacia esa persona.
	var r := v.pies() - pies(); mira = ("derecha" if r.x > 0 else "izquierda") if absf(r.x) > absf(r.y) else ("abajo" if r.y > 0 else "arriba"); frente = r

func suelta_mando() -> void: if mandado: _encaja = true

func _rodear() -> void:
	## Alguien corta el paso: un paso al lado para que dos personas no se queden atascadas.
	if randf() < 0.5: mover(DIR.values().pick_random())

func _foto() -> void:
	if esfuerzo: _s.position = Vector2(0, -roundf(esfuerzo.alto * 16.0))
	if accion and accion.desvio: _s.position = ((accion.desvio + Vector2(0, 11 if accion.f.pose == "tumbado" else 0)) * accion.k()).round()
	if _s.texture and is_inside_tree() and not Retratista.i.duerme:
		var r := Retratista.i.retrata(self, get_process_delta_time())
		if accion and accion.f.pose == "sentado" and accion.hacia == "arriba": r.size.y -= roundf(19.0 * smoothstep(0.5, 1.0, accion.k()))      # de espaldas, el respaldo tapa de los hombros para abajo
		_s.region_rect = r
