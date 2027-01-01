class_name FotosMovil
extends AppMovil
## Las fotos hechas: todas, o una entera con cuándo y dónde.
var _i := 0
var _una := false
var _t: Array = []

func _ready() -> void: titulo = "Fotos"; color = Color("#5f3c84"); texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; _carga()
func _carga() -> void: _t = Fotos.libro().map(func(f: Dictionary) -> Texture2D: return Fotos.dibujo(f)); _t.reverse(); _i = clampi(_i, 0, maxi(0, _t.size() - 1)); if _t.is_empty(): _una = false; pon([parrafo("Ninguna foto. De momento, nada que merezca quedarse.", Tema.GRIS)])
func ayudas() -> Array: return [["atras", "Atrás"]] if _t.is_empty() else [["actuar", "Ver"], ["correr", "Borrar"], ["atras", "Atrás"]] if not _una else [["correr", "Borrar"], ["atras", "Atrás"]]
func atras() -> bool: var era := _una; _una = false; return era
func mueve(v: Vector2i) -> void:
	if _t.is_empty(): return
	var n := clampi(_i + v.x + (v.y * 3 if not _una else v.y), 0, _t.size() - 1); if n != _i: _i = n; Sonido.suena("mover", -20)
func pulsa(a: String) -> void:
	if _t.is_empty(): return
	if a == "actuar": _una = true; Sonido.suena("aceptar", -18)
	elif a == "correr": Fotos.libro().remove_at(Fotos.libro().size() - 1 - _i); Sonido.suena("atras", -14); _carga()
func _caja(k: int) -> Rect2: return Rect2(6 + k % 3 * 53, ALTA + cabeza + 5 + (k / 3 - maxi(0, _i / 3 - 2)) * 71, 50, 67)
func apunta(_p: Vector2) -> void: pass
func arrastra(_r: Vector2) -> void: pass
func rueda(s: int) -> void: mueve(Vector2i(0, s))
func toca(p: Vector2) -> void: if not _una: for k in _t.size(): if _caja(k).has_point(p): _i = k; pulsa("actuar"); return
func _draw() -> void:
	if _t.is_empty(): super(); return
	draw_rect(Rect2(Vector2.ZERO, size), fondo)
	if _una:
		if _t[_i]: draw_texture_rect(_t[_i], Rect2(4, 40, 160, 213), false)
		var f: Dictionary = Fotos.libro()[Fotos.libro().size() - 1 - _i]; Tema.escribe(self, Movil._cabe(str(f.s), 152), Vector2(8, 257), Tema.CLARO, null, 13, false); Tema.escribe(self, "%s, %s" % [Tiempo.fecha_corta(int(f.m)), Tiempo.hora_texto(int(f.m))], Vector2(8, 271), Tema.GRIS, null, 13, false)
	else: for k in _t.size(): var r := _caja(k); if r.position.y > ALTA and r.position.y < size.y: draw_rect(r.grow(1.5), Tema.SANGRE if k == _i else Color("#262a3a")); if _t[k]: draw_texture_rect(_t[k], r, false)
	_cabecera()
