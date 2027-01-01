class_name Trafico
extends Node
## Coches que pasan. Solo existen mientras miras la calle; frenan si hay alguien delante.
## Ficha: {"carriles": [{"y": fila, "de": x, "a": x}], "coches": [...], "cada": segundos de media en hora punta}
var mapa: MapaVista
var _coches: Array = []          # {n, x, carril, v, largo}
var _falta := 2.0
var _az := RandomNumberGenerator.new()

func _init(m: MapaVista) -> void:
	mapa = m

static func movimiento(h: float) -> float:
	## Cuánto tráfico hay a cada hora (1 = hora punta)
	return 0.08 if h < 6 else (1.0 if h < 10 else (0.6 if h < 17 else (0.9 if h < 21 else 0.3)))

func ocupa(c: Vector2i) -> bool:
	for k in _coches:
		if c.y == k.fila and c.x * 16 + 15 > k.x and c.x * 16 < k.x + k.largo: return true
	return false

func _process(d: float) -> void:
	if not Tiempo.corre: return
	var f: Dictionary = mapa.datos.ficha.trafico
	_falta -= d
	if _falta <= 0:
		_falta = f.cada * _az.randf_range(0.5, 1.6) / movimiento(Tiempo.hora())
		_entra(f.carriles[_az.randi() % f.carriles.size()], f.coches[_az.randi() % f.coches.size()])
	for k in _coches.duplicate():
		var s: float = signf(k.hasta - k.x)
		var morro: float = k.x + k.largo if s > 0 else k.x
		var v := 74.0
		for otro in _coches:                                     # distancia con el de delante
			if otro != k and otro.fila == k.fila and (otro.x - k.x) * s > 0 and absf(otro.x - k.x) - k.largo < 26: v = 0
		for a in [mapa.jugador] + mapa.vecinos.values():
			if a and absi(a.destino.y - k.fila) <= 1:
				var dist: float = (a.position.x + 8 - morro) * s
				if dist > -4 and dist < 44: v = 0
		if v == 0 and k.v > 20 and not k.pito: k.pito = true; Sonido.suena("claxon", -16, _az.randf_range(0.9, 1.1))
		k.v = move_toward(k.v, v, d * (220 if v == 0 else 60)); k.x += s * k.v * d
		k.n.position.x = roundf(k.x)
		k.faro.visible = Tiempo.es_de_noche() or Tiempo.llueve()
		if (k.hasta - k.x) * s < 2: k.n.queue_free(); _coches.erase(k)

func _entra(c: Dictionary, t: String) -> void:
	for k in _coches:
		if k.fila == int(c.y) and absf(k.x - c.de * 16) < 110: return
	var s := Sprite2D.new(); s.centered = false; s.texture = MapaVista.pieza(t); s.offset.y = -s.texture.get_height()
	var dcha: bool = c.a > c.de
	s.flip_h = not dcha
	s.position = Vector2(c.de * 16, (int(c.y) + 1) * 16)
	var w := s.texture.get_width()
	var h := Sprite2D.new(); h.centered = false; h.texture = MapaVista.pieza("faros"); h.flip_h = not dcha; h.position = Vector2(w - 2 if dcha else -38, -22)
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; h.material = m; s.add_child(h)
	mapa.orden.add_child(s)
	_coches.append({"n": s, "t": t, "x": float(c.de * 16), "hasta": float(c.a * 16), "fila": int(c.y), "v": 74.0, "largo": w, "faro": h, "pito": false})
	Sonido.suena("motor", -26 - minf(absf(mapa.jugador.position.x - s.position.x) / 60.0, 20) if mapa.jugador else -40.0, _az.randf_range(0.85, 1.1))
