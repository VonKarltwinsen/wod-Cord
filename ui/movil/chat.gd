class_name ChatMovil
extends Dialogo
## Una conversación de Guasa. Lo que pasa lo decide Dialogo; aquí solo cambia cómo se ve: globos, «escribiendo…» y respuestas para elegir.
const CABE := 118                # ancho del texto de un globo
var clave := ""
var nombre := ""
var cortado := false
var _globos := []                # [{de: "Tú"|""|"otro", l: renglones, h}]
var _ops := []
var _recien := 0.0              # segundos que hace que no había nada que elegir
var _i := 0
var _espera := -1.0              # segundos que le quedan escribiendo
var _acabado := false
var _sube := 0.0                 # cuánto se ha subido para releer
signal _elegido(i: int)

func _ready() -> void:
	visible = true; for x: Array in Chats.hablado(clave).get("l", []): _globo(str(x[0]), str(x[1]))
	if _globos: _globo("", "Hoy" if int(Chats.hablado(clave).m) / 1440 == Tiempo.minuto / 1440 else GuasaMovil._hace(int(Chats.hablado(clave).m)))

func ayudas() -> Array: return [["actuar", "Enviar"]] if _ops else ([["actuar", "Seguir"]] if not _acabado else [])
func acaba() -> void: _acabado = true; _ops = []
func corta() -> void: cortado = true; _espera = 0.0; _elegido.emit(-1)

func _globo(de: String, t: String) -> void:
	var l := Tema.lineas(t, CABE if de else 140); _globos.append({"de": de, "l": l, "h": l.size() * 13 + (9.0 if de else 7.0)}); _sube = 0.0
	if _globos.size() > 60: _globos.pop_front()

func decir(t: String, quien := "", _esperar := true) -> void:
	if cortado: return
	var de := "" if quien == "" else ("Tú" if quien == "Tú" else "otro")
	_espera = (0.25 if de == "Tú" else 0.5 if de == "" else clampf(0.5 + t.length() * 0.022, 0.6, 2.2)) * [1.4, 1.0, 0.4][Ajustes.valores.texto]; _quien = de
	while _espera > 0.0 and not cortado: await get_tree().process_frame
	if cortado: return
	_globo(de, t); if de != "": Chats.anota(clave, nombre, de, t)
	Sonido.suena("voz" if de else "mover", -20, 1.5 if de == "Tú" else 1.1)

func elige(lista: Array, de: Array) -> int:
	if cortado: return -1
	_ops = lista.map(func(o: Dictionary) -> PackedStringArray: return Tema.lineas(str(o.t), 144)); _i = 0; _recien = 0.25; var k: int = await _elegido; _ops = []
	if k < 0 or cortado: return -1
	var t: String = Narrativa.texto(de[k].t)                # entre comillas, o en un chat de la agenda, es lo que escribes; lo demás, lo que haces
	if t.begins_with("«") or not clave.begins_with("m:"): t = t.trim_prefix("«").trim_suffix("»"); _globo("Tú", t); Chats.anota(clave, nombre, "Tú", t); Sonido.suena("voz", -20, 1.5)
	return k

func sigue() -> void:
	if _ops and _recien > 0.0: return                      # quien mete prisa al otro no elige sin querer la primera respuesta
	if _ops: Sonido.suena("aceptar", -18); _elegido.emit(_i)
	elif _espera > 0.0: _espera = minf(_espera, 0.02)
func mueve(v: int) -> void:
	if v == 0: return
	if _ops and not (v < 0 and _i == 0): _i = clampi(_i + v, 0, _ops.size() - 1); Sonido.suena("mover", -20)
	else: arrastra(-v * 26.0)
func arrastra(y: float) -> void:
	var n := 0.0
	for g in _globos: n += g.h
	_sube = clampf(_sube + y, 0.0, maxf(0.0, n - (size.y - 40.0 - _alto_ops())))

func _alto_ops() -> float:
	var n := 6.0 if _ops else 0.0
	for l: PackedStringArray in _ops: n += l.size() * 13 + 6
	return n
func _op_en(p: Vector2) -> int:
	var y := size.y - AppMovil.PIE - _alto_ops() + 3.0
	for k in _ops.size():
		var h: float = _ops[k].size() * 13 + 6
		if p.y >= y and p.y < y + h: return k
		y += h
	return -1
func apunta(p: Vector2) -> void: var k := _op_en(p); if k >= 0: _i = k
func toca(p: Vector2) -> void:
	var k := _op_en(p); if k >= 0: _i = k
	if k >= 0 or _ops.is_empty(): sigue()

func _process(d: float) -> void: _espera -= d; _recien -= d; queue_redraw()
func _unhandled_input(_e: InputEvent) -> void: pass

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101a1a")); for k in 40: draw_rect(Rect2(k * 47 % 168, k * 71 % 300, 3, 1), Color(1, 1, 1, 0.035))
	var abajo := size.y - AppMovil.PIE - _alto_ops() - 4.0; var escribe: bool = _espera > 0.0 and _quien == "otro"; var y := abajo + _sube - (17.0 if escribe else 0.0)
	if escribe: Movil._redondo(self, Rect2(6, y + 2, 30, 13), 5.0, Color("#26303a")); for k in 3: draw_circle(Vector2(14 + k * 7, y + 8.5 - maxf(0.0, sin(Time.get_ticks_msec() / 120.0 - k)) * 2.0), 1.6, Tema.HUESO)
	for n in range(_globos.size() - 1, -1, -1):
		var g: Dictionary = _globos[n]; y -= g.h; if y > abajo: continue
		if y + g.h < 0.0: break
		if g.de == "": for k in g.l.size(): Tema.escribe(self, g.l[k], Vector2(AppMovil.ANCHO / 2 - Tema.ancho(g.l[k]) / 2.0, y + 1 + k * 13), Tema.GRIS, null, 13, false)
		else:
			var w := 0; for s: String in g.l: w = maxi(w, Tema.ancho(s))
			var tu: bool = g.de == "Tú"; var x := AppMovil.ANCHO - w - 20.0 if tu else 6.0; Movil._redondo(self, Rect2(x, y, w + 14, g.h - 4), 5.0, Color("#1f6b4d") if tu else Color("#26303a"))
			for k in g.l.size(): Tema.escribe(self, g.l[k], Vector2(x + 7, y + k * 13 + 1), Tema.CLARO, null, 13, false)
	if _ops:
		y = size.y - AppMovil.PIE - _alto_ops(); draw_rect(Rect2(0, y, size.x, size.y - y), Color("#161a26")); draw_rect(Rect2(0, y, size.x, 1), Color("#2f6b54")); y += 3
		for k in _ops.size():
			var h: float = _ops[k].size() * 13 + 6; if k == _i: Movil._redondo(self, Rect2(4, y, size.x - 8, h - 1), 4.0, Color("#2a5646"))
			for j in _ops[k].size(): Tema.escribe(self, _ops[k][j], Vector2(12, y + 2 + j * 13), Tema.CLARO if k == _i else Tema.HUESO, null, 13, false)
			y += h
