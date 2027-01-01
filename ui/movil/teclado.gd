class_name TecladoMovil
extends RefCounted
## El teclado de la pantalla. Con mando o con el dedo, letra a letra; con un teclado de verdad, se escribe y ya está.
signal listo(t: String)          # vacío si se deja
const LETRAS := ["qwertyuiop", "asdfghjklñ", "zxcvbnm⌫"]
const TOPE := 40
var texto := ""
var _c := Vector2i(0, 0)
var _y0 := 0.0
func alto() -> float: return 82.0
func escribiendo() -> bool: return Ajustes.con_mando == false and _fisico
var _fisico := false             # si ha tecleado alguna letra, las flechas ya no mueven el cursor

func _tecla_en(c: Vector2i) -> String: return LETRAS[c.y][c.x] if c.y < 3 else ["espacio", "buscar"][c.x]
func _ancho(y: int) -> int: return LETRAS[y].length() if y < 3 else 2

func mueve(v: Vector2i) -> void:
	var n := Vector2i(_c.x, posmod(_c.y + v.y, 4))
	if v.y: n.x = clampi(roundi(float(_c.x) * (_ancho(n.y) - 1) / maxf(1.0, _ancho(_c.y) - 1)), 0, _ancho(n.y) - 1)
	n.x = posmod(n.x + v.x, _ancho(n.y)); _c = n; Sonido.suena("mover", -24)

func _mete(t: String) -> void:
	Sonido.suena("clic", -24)
	match t:
		"⌫": texto = texto.left(-1)
		"espacio": if texto and not texto.ends_with(" "): texto += " "
		"buscar": listo.emit(texto)
		_: if texto.length() < TOPE: texto += t

func pulsa(a: String) -> void:
	match a:
		"actuar": _mete(_tecla_en(_c))
		"correr": _mete("⌫")
		"vista": _mete("espacio")

func tecla(e: InputEvent) -> bool:
	## Una tecla de verdad: todo lo que sea letra es texto, aunque en el juego sirva para otra cosa.
	if not e is InputEventKey or not e.pressed: return false
	match e.keycode:
		KEY_ENTER, KEY_KP_ENTER: listo.emit(texto); return true
		KEY_BACKSPACE: _mete("⌫"); return true
		KEY_ESCAPE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT: return false
	if e.unicode < 32: return false
	_fisico = true; _mete("espacio" if e.unicode == 32 else String.chr(e.unicode).to_lower()); return true

func _caja(c: Vector2i) -> Rect2:
	var w: float = 15.4 if c.y < 2 else 18.6 if c.y == 2 else [96.0, 52.0][c.x]; var x: float = 7.0 + c.x * w + (2.0 if c.y == 2 else 0.0) if c.y < 3 else [8.0, 108.0][c.x]; return Rect2(x, _y0 + 20 + c.y * 15, w - 1.5, 13.5)

func _en(p: Vector2) -> Vector2i:
	for y in 4: for x in _ancho(y): if _caja(Vector2i(x, y)).grow(0.8).has_point(p): return Vector2i(x, y)
	return Vector2i(-1, -1)
func apunta(p: Vector2) -> void: var c := _en(p); if c.x >= 0: _c = c
func toca(p: Vector2) -> bool:
	var c := _en(p); if c.x < 0: return p.y >= _y0
	_c = c; _mete(_tecla_en(c)); return true

func pinta(l: AppMovil) -> void:
	_y0 = Movil.CRISTAL.y - AppMovil.PIE - alto(); l.draw_rect(Rect2(0, _y0, AppMovil.ANCHO, alto() + AppMovil.PIE), Color("#1c2030")); l.draw_rect(Rect2(6, _y0 + 3, AppMovil.ANCHO - 12, 15), Color("#0d0f18"))
	var t := texto; while Tema.ancho(t) > 142: t = t.substr(1)
	Tema.escribe(l, t if t else "Escribe…", Vector2(10, _y0 + 3), Tema.CLARO if t else Tema.GRIS, null, 13, false)
	if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5: l.draw_rect(Rect2(11 + (Tema.ancho(t) if t else 0), _y0 + 5, 1, 11), Tema.ORO)
	for y in 4: for x in _ancho(y):
		var c := Vector2i(x, y); var r := _caja(c); var s := _tecla_en(c); l.draw_rect(r, Tema.SANGRE if c == _c and not _fisico else Color("#343a52"))
		if s == "⌫": l.draw_polyline([r.get_center() + Vector2(2, -3), r.get_center() + Vector2(-3, 0), r.get_center() + Vector2(2, 3)], Tema.CLARO, 1.2); l.draw_line(r.get_center() + Vector2(-3, 0), r.get_center() + Vector2(5, 0), Tema.CLARO, 1.2)
		else: Tema.escribe(l, s, r.position + Vector2(r.size.x / 2 - Tema.ancho(s) / 2.0, 0), Tema.CLARO, null, 13, false)
