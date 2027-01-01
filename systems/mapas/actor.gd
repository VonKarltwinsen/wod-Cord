class_name Actor
extends Node2D
## Cuerpo en el mapa de cualquier persona, jugador incluido. El jugador se mueve libre, al píxel; los vecinos siguen
## un camino por casillas (también en diagonal), que cuesta mucho menos y permite llenar la calle.
const DIR := {"abajo": Vector2i.DOWN, "arriba": Vector2i.UP, "izquierda": Vector2i.LEFT, "derecha": Vector2i.RIGHT}
const ANDAR := 0.23              # segundos por casilla de un vecino
const VEL_ANDAR := 72.0          # píxeles por segundo del jugador
const VEL_CORRER := 128.0
const PIE := Vector2(5, 3)       # media huella: lo que choca con las cosas
static var _ropero := {}         # aspecto -> textura ya teñida (se comparte entre personas iguales)
const ROPERO := 120              # se guardan las últimas; quien esté en pantalla conserva la suya
var mapa: MapaVista
var aspecto: Dictionary
var casilla := Vector2i.ZERO
var destino := Vector2i.ZERO
var mira := "abajo"
var moviendo := false
var ficha_id := ""
var nombre := ""
var habla := ""
var puesto := Vector2i(-1, -1)   # adónde quiere ir un vecino
var ronda := 0                   # casillas que pasea alrededor de su puesto
var se_va := false
var bloque := {}                 # tramo de rutina que está cumpliendo
var salida := Vector2i(-1, -1)
var quieto := false              # conversando
var _dur := ANDAR
var _pos := Vector2.ZERO         # posición exacta, con decimales
var _vel := Vector2.ZERO
var _trecho := 0.0               # píxeles andados: marca el paso de la animación
var _t := 0.0
var _espera := 0.0
var via: Array[Vector2i] = []    # puntos por los que pasa antes de llegar: los trayectos largos se andan a tramos cortos
var _ruta: Array[Vector2i] = []  # camino ya calculado: solo se rehace si cambia el destino o algo estorba
var _s := Sprite2D.new()

func _init(m: MapaVista, a: Dictionary) -> void:
	mapa = m; aspecto = a

func _ready() -> void:
	var som := Sprite2D.new(); som.texture = MapaVista.pieza("sombra"); som.position = Vector2(8, -2); add_child(som)
	if Ajustes.valores.cuerpos and Retratista.i: _s.texture = Retratista.i.get_texture(); _s.region_enabled = true; _s.region_filter_clip_enabled = true; _s.centered = false; _s.offset = Vector2(-8, -46); var m := ShaderMaterial.new(); m.shader = preload("res://systems/mapas/contorno.gdshader"); _s.material = m; add_child(_s); _foto(); return
	_s.texture = vestir(aspecto); _s.region_enabled = true; _s.centered = false; _s.offset = Vector2(0, -33); add_child(_s)
	_foto()

static func vestir(a: Dictionary) -> ImageTexture:
	var k := JSON.stringify(a)
	if _ropero.has(k): var ya: ImageTexture = _ropero[k]; _ropero.erase(k); _ropero[k] = ya; return ya      # la última usada, al final
	var im: Image = load("res://art/personajes/cuerpo.png").get_image().duplicate()
	var pelo: Image = load("res://art/personajes/pelo_%s.png" % a.pelo).get_image()
	im.convert(Image.FORMAT_RGBA8); pelo = pelo.duplicate(); pelo.convert(Image.FORMAT_RGBA8)
	im.blend_rect(pelo, Rect2i(0, 0, 64, 96), Vector2i.ZERO)
	var claves: Dictionary = Catalogo.leer_json("res://art/personajes/claves.json")
	var cambio := {}
	# cada prenda es una rampa: [claves, color base]
	for par in [["sS", "piel", [1.0, 0.74]], ["CcD", "abrigo", [1.0, 1.5, 0.6]], ["tT", "camisa", [1.0, 0.64]], ["Hh", "color_pelo", [1.0, 1.7]], ["pP", "pantalon", [1.0, 0.66]]]:
		if not a.has(par[1]): continue
		for i in par[0].length():
			var b := Color(a[par[1]]); var f: float = par[2][i]
			cambio[Color(claves[par[0][i]]).to_rgba32()] = Color(minf(b.r * f, 1), minf(b.g * f, 1), minf(b.b * f, 1))
	for y in 96: for x in 64:
		var c := im.get_pixel(x, y)
		if c.a > 0 and cambio.has(c.to_rgba32()): im.set_pixel(x, y, cambio[c.to_rgba32()])
	_ropero[k] = ImageTexture.create_from_image(im)
	if _ropero.size() > ROPERO: _ropero.erase(_ropero.keys()[0])
	return _ropero[k]

func colocar(c: Vector2i, hacia := "") -> void:
	casilla = c; destino = c; moviendo = false
	if hacia != "": mira = hacia
	position = Vector2(c * MapaDatos.C) + Vector2(0, MapaDatos.C); _pos = position; _vel = Vector2.ZERO
	_foto()

func mirar(d: String) -> void:
	mira = d; _foto()

func pies() -> Vector2:
	return position + Vector2(8, -5)

func cabe(p: Vector2) -> bool:
	## ¿Puedo poner los pies aquí? Mira las cuatro esquinas de la huella y a la gente cercana.
	var q := p + Vector2(8, -5)
	for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := Vector2i(((q + PIE * e) / 16.0).floor())
		if not mapa.datos.pisable(c) or (mapa.trafico and mapa.trafico.ocupa(c)): return false
	for v: Actor in mapa.vecinos.values():
		var r := (v.pies() - q).abs()
		if r.x < 10 and r.y < 7 and (v.pies() - q).length() < (v.pies() - _pos - Vector2(8, -5)).length(): return false
	return true

func andar(dir: Vector2, rapidez: float, d: float) -> bool:
	## Movimiento libre del jugador. Devuelve true si algo le corta el paso.
	_vel = _vel.move_toward(dir * rapidez, d * (900.0 if dir else 1100.0))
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
		if int(_trecho / 15.0) != t: Sonido.suena("paso", -20, randf_range(0.9, 1.1))
	else: _trecho = 0.0
	position = _pos.round()
	casilla = Vector2i((pies() / 16.0).floor()); destino = casilla
	_foto()
	return choca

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
	destino = c; moviendo = true; _t = maxf(_t - _dur, 0.0); _dur = ANDAR * Vector2(d).length()
	return true

func _process(d: float) -> void:
	if self == mapa.jugador: return                    # lo mueve Jugador
	if not Tiempo.corre: return                        # conversaciones, menús y móvil: el mundo se para del todo
	if moviendo:
		_t += d
		var k := minf(_t / _dur, 1.0)
		_trecho += d / ANDAR * 16.0
		_pos = Vector2(casilla).lerp(Vector2(destino), k) * MapaDatos.C + Vector2(0, MapaDatos.C); position = _pos.round()
		if k >= 1.0:
			casilla = destino; moviendo = false
			if puesto.x >= 0 and not quieto and _ruta.size() > 1: _rutina(0.0)      # enlaza con el paso siguiente sin pararse
	elif puesto.x >= 0 and not quieto: _t = 0.0; _dur = 0.0; _rutina(d)
	_foto()

func _rutina(d: float) -> void:
	_espera -= d
	if _espera > 0: return
	while via and casilla.distance_squared_to(via[0]) <= (4 if via.size() > 1 else 0): via.pop_front()
	var meta: Vector2i = via[0] if via else puesto
	if casilla != puesto and (via or se_va or ronda == 0 or casilla.distance_squared_to(puesto) > ronda * ronda):
		if _ruta.size() < 2 or _ruta[0] != casilla or _ruta[-1] != meta: _ruta = mapa.datos.camino(casilla, meta)
		if _ruta.size() < 2:
			_espera = 2.0
			if se_va: mapa.quitar(self)
		elif mover(_ruta[1] - casilla): _ruta.pop_front()
		else: _espera = 0.5; _ruta.clear(); _rodear()
	elif se_va: mapa.quitar(self)
	elif ronda > 0:
		_espera = randf_range(0.5, 2.2)
		mover(DIR.values().pick_random())

func _rodear() -> void:
	## Alguien corta el paso: un paso al lado para que dos personas no se queden atascadas.
	if randf() < 0.5: mover(DIR.values().pick_random())

func _foto() -> void:
	if _s.material:
		if is_inside_tree(): _s.region_rect = Retratista.i.retrata(self, get_process_delta_time())
		return
	var fila: int = {"abajo": 0, "arriba": 1, "izquierda": 2, "derecha": 2}[mira]
	var col := 0
	if moviendo and Tiempo.corre: col = [1, 0, 3, 0][int(_trecho / 7.5) % 4]
	_s.position.y = -1 if moviendo and col == 0 else 0           # leve vaivén al andar
	_s.region_rect = Rect2(col * 16, fila * 32, 16, 32)
	_s.flip_h = mira == "derecha"
