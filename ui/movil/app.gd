class_name AppMovil
extends Control
## Una app del móvil. La mayoría son una lista que se recorre: `filas` = [{h: alto, p: Callable(y, elegida), t?: Callable al tocarla}].
## Quien necesita otra cosa (el mapa, la cámara) pinta y atiende por su cuenta.
const ANCHO := 168.0
const ALTA := 14.0               # barra de estado
const PIE := 11.0                # raya de abajo
const FONDO := Color("#12141d")
const PAPEL := Color("#efe8d8")
const TINTA := Color("#2b2430")
var m: Movil
var titulo := ""
var color := Color("#262b40")    # la cabecera
var fondo := FONDO
var cabeza := 20.0               # alto de la cabecera; 0, sin ella
var filas: Array = []
var foco := -1
var baja := 0.0                  # cuánto se ha bajado por la lista
var teclado: TecladoMovil
var _va := 0.0                   # a dónde va `baja`

func cierra() -> void: pass
func atras() -> bool: return false                       # verdadero si era volver dentro de la app
func ayudas() -> Array: return [["actuar", "Abrir"], ["atras", "Atrás"], ["movil", "Guardar"]]
func libre(_v: Vector2, _d: float) -> bool: return false      # para lo que se mueve sin pasos
func tinta_barra() -> Color: return Tema.CLARO
func fondo_barra() -> Color: return color.darkened(0.25)

func _process(d: float) -> void: baja = lerpf(baja, _va, 1.0 - exp(-d * 18.0)) if absf(baja - _va) > 0.5 else _va; queue_redraw()

# --- lista
func _alto() -> float: return Movil.CRISTAL.y - ALTA - PIE - cabeza - (teclado.alto() if teclado else 0.0)
func _largo() -> float: return _y(filas.size()) + 2.0
func _y(i: int) -> float:
	var n := 2.0
	for k in i: n += filas[k].h
	return n
func _tope() -> float: return maxf(0.0, _largo() - _alto())

func pon(l: Array, guarda := false) -> void:
	## Cambia la lista. Con «guarda», sigue por donde iba.
	filas = l; var f := foco
	if not guarda: _va = 0.0; baja = 0.0
	foco = -1
	for k in filas.size(): if filas[k].has("t") and (foco < 0 or (guarda and k <= f)): foco = k
	if foco >= 0 and not guarda and _y(foco) + filas[foco].h > _alto(): foco = -1      # si lo primero que se toca queda lejos, antes se lee
	_va = clampf(_va, 0.0, _tope())

func mueve(v: Vector2i) -> void:
	if teclado: teclado.mueve(v); return
	if v.y == 0: return
	var k := foco + v.y if foco >= 0 else (0 if v.y > 0 else filas.size() - 1); var H := _alto()
	if foco < 0:                                          # sin nada elegido: lo primero que se vea
		for i in range(k, filas.size() if v.y > 0 else -1, v.y): if filas[i].has("t") and _y(i) >= _va - 1.0 and _y(i) + filas[i].h <= _va + H + 1.0: _elige(i); return
	else:
		while k >= 0 and k < filas.size() and not filas[k].has("t"): k += v.y
		if k >= 0 and k < filas.size():
			if (_y(k) + filas[k].h - _va - H if v.y > 0 else _va - _y(k)) < 42.0: _elige(k); return      # está a la vista, o casi
	var antes := _va; _va = clampf(_va + v.y * 42.0, 0.0, _tope())
	if _va != antes:
		if foco >= 0 and (_y(foco) + filas[foco].h < _va or _y(foco) > _va + H): foco = -1
		Sonido.suena("mover", -24)

func _elige(k: int) -> void:
	if k != foco: Sonido.suena("mover", -20)
	foco = k; _va = clampf(_va, _y(k) + filas[k].h + 6.0 - _alto(), _y(k) - 6.0) if filas[k].h + 12.0 < _alto() else _y(k); _va = clampf(_va, 0.0, _tope())

func pulsa(a: String) -> void:
	if teclado: teclado.pulsa(a); return
	if a == "actuar" and foco >= 0 and foco < filas.size() and filas[foco].has("t"): Sonido.suena("aceptar", -18); filas[foco].t.call()

func _en(p: Vector2) -> int:
	if p.y < ALTA + cabeza or p.y > ALTA + cabeza + _alto(): return -1
	var y := p.y - ALTA - cabeza + baja
	for k in filas.size(): if y >= _y(k) and y < _y(k) + filas[k].h: return k if filas[k].has("t") else -1
	return -1
func apunta(p: Vector2) -> void:
	if teclado: teclado.apunta(p); return
	var k := _en(p); if k >= 0: foco = k
func toca(p: Vector2) -> void:
	if teclado and teclado.toca(p): return
	var k := _en(p); if k >= 0 and teclado == null: foco = k; pulsa("actuar")
func arrastra(r: Vector2) -> void: _va = clampf(_va - r.y, 0.0, _tope()); baja = _va
func rueda(s: int) -> void: _va = clampf(_va + s * 30.0, 0.0, _tope())

# --- pintar
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), fondo); var de := ALTA + cabeza; var y := de + 2.0 - roundf(baja); var hasta := de + _alto()
	for k in filas.size():
		if y + filas[k].h > de and y < hasta: filas[k].p.call(y, k == foco)
		y += filas[k].h
	if _tope() > 0.0: var h := _alto(); var t := h * h / _largo(); draw_rect(Rect2(ANCHO - 2, de + (h - t) * baja / _tope(), 2, t), Color(0.5, 0.5, 0.56, 0.6))
	draw_rect(Rect2(0, hasta, ANCHO, size.y - hasta), fondo)
	if cabeza > 0.0: _cabecera()
	if teclado: teclado.pinta(self)

func _cabecera() -> void:
	draw_rect(Rect2(0, 0, ANCHO, ALTA + cabeza), color); draw_polyline([Vector2(13, ALTA + 5), Vector2(9, ALTA + 9), Vector2(13, ALTA + 13)], Tema.CLARO, 1.5)
	Tema.escribe(self, Movil._cabe(titulo, 138), Vector2(22, ALTA + 2), Tema.CLARO, null, 13, false)

func boton(t: String, f: Callable, sub := "", col := Tema.CLARO) -> Dictionary:
	## Una fila que se toca: texto, y debajo, más pequeño en color, lo que haga falta.
	var l := Tema.lineas(t, 146); var s := Tema.lineas(sub, 146) if sub else PackedStringArray()
	return {"h": (l.size() + s.size()) * 13 + 7, "n": t, "t": f, "p": func(y: float, si: bool) -> void:
		if si: draw_rect(Rect2(3, y, ANCHO - 6, (l.size() + s.size()) * 13 + 5), Color(1, 1, 1, 0.13)); draw_rect(Rect2(3, y, 2, (l.size() + s.size()) * 13 + 5), Tema.SANGRE)
		for k in l.size(): Tema.escribe(self, l[k], Vector2(10, y + 1 + k * 13), col, null, 13, false)
		for k in s.size(): Tema.escribe(self, s[k], Vector2(10, y + 1 + (l.size() + k) * 13), Tema.GRIS, null, 13, false)}

func parrafo(t: String, col := Tema.HUESO, x := 9.0, aire := 5.0) -> Dictionary:
	var l := Tema.lineas(t, int(ANCHO - x - 9)); return {"h": l.size() * 13 + aire, "p": func(y: float, _si: bool) -> void: for k in l.size(): Tema.escribe(self, l[k], Vector2(x, y + k * 13), col, null, 13, false)}

func pie_de(t: String) -> Dictionary: return {"h": 18.0, "p": func(y: float, _si: bool) -> void: Tema.escribe(self, t, Vector2(9, y + 3), Color("#8fa0c8"), null, 13, false)}
