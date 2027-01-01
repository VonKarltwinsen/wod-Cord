class_name InicioMovil
extends AppMovil
## La pantalla de inicio: la hora, lo que te han escrito y las apps.
const PAPEL_PINTADO := preload("res://art/interfaz/movil_fondo.png")
const COL := 3
const Y0 := 144.0
const PASO := Vector2(54, 42)
var _i := 0                      # por debajo de cero, los avisos
var _avisos := []

func _ready() -> void: cabeza = 0.0; _avisos = Mensajes.pendientes().slice(0, 2); _i = -1 if _avisos else 0
func ayudas() -> Array: return [["actuar", "Leer" if _i < 0 else "Encender" if _que() == "linterna" and not Juego.i.linterna else "Apagar" if _que() == "linterna" else "Abrir"], ["movil", "Guardar"]]
func fondo_barra() -> Color: return Color(0, 0, 0, 0)
func _que() -> String: return Movil.APPS[_i][0] if _i >= 0 else ""

func mueve(v: Vector2i) -> void:
	var antes := _i; var n := Movil.APPS.size()
	if _i < 0: _i = clampi(_i + v.y, -_avisos.size(), 0) if v.y else _i
	elif v.y < 0 and _i < COL: _i = -1 if _avisos else _i
	elif v.y: _i = _i + v.y * COL if _i + v.y * COL < n else _i
	else: _i = clampi(_i + v.x, 0, n - 1)
	if _i != antes: Sonido.suena("mover", -20)

func pulsa(a: String) -> void:
	if a != "actuar": return
	Sonido.suena("aceptar", -18)
	if _i < 0: m.abrir("guasa", {"sin": _avisos[-_i - 1].id})
	else: m.abrir(_que())

func _caja(i: int) -> Rect2: return Rect2(Vector2(3 + i % COL * PASO.x, Y0 + i / COL * PASO.y), PASO) if i >= 0 else Rect2(6, 138 + i * 33, ANCHO - 12, 30)
func apunta(p: Vector2) -> void: for i in range(-_avisos.size(), Movil.APPS.size()): if _caja(i).has_point(p): _i = i
func toca(p: Vector2) -> void: for i in range(-_avisos.size(), Movil.APPS.size()): if _caja(i).has_point(p): _i = i; pulsa("actuar"); return
func arrastra(_r: Vector2) -> void: pass
func rueda(_s: int) -> void: pass

func _draw() -> void:
	draw_texture_rect(PAPEL_PINTADO, Rect2(Vector2.ZERO, size), false); draw_rect(Rect2(0, 138, ANCHO, 194), Color(0.04, 0.03, 0.08, 0.34))
	var h := Tiempo.hora_texto(); draw_set_transform(Vector2(ANCHO / 2 - Tema.ancho(h) * 1.5, 14 if _avisos.size() > 1 else 20), 0.0, Vector2(3, 3)); Tema.escribe(self, h, Vector2.ZERO, Tema.CLARO, null, 13, false); draw_set_transform(Vector2.ZERO)
	var f := Tiempo.fecha_larga(); Tema.escribe(self, f, Vector2(ANCHO / 2 - Tema.ancho(f) / 2.0, 56 if _avisos.size() > 1 else 64), Tema.HUESO)
	for k in _avisos.size():
		var r := _caja(-k - 1); var si := _i == -k - 1; Movil._redondo(self, r, 5.0, Color(0.09, 0.1, 0.15, 0.95) if not si else Color(0.24, 0.16, 0.24, 0.97)); Movil.icono(self, "guasa", r.position + Vector2(5, 6), 18)
		Tema.escribe(self, Movil._cabe(_avisos[k].de, 122), r.position + Vector2(28, 2), Tema.ORO, null, 13, false); Tema.escribe(self, "Te ha escrito", r.position + Vector2(28, 15), Tema.HUESO, null, 13, false)
	for i in Movil.APPS.size():
		var r := _caja(i); var id: String = Movil.APPS[i][0]; var n: String = Movil.APPS[i][1]
		if i == _i: Movil._redondo(self, r.grow_individual(-5, 2, -5, 0), 5.0, Color(1, 1, 1, 0.22))
		Movil.icono(self, id, r.position + Vector2(PASO.x / 2 - 13, 0)); Tema.escribe(self, n, r.position + Vector2(PASO.x / 2 - Tema.ancho(n) / 2.0, 26), Tema.CLARO if i == _i else Tema.HUESO)
		if id == "linterna" and Juego.i.linterna: draw_circle(r.position + Vector2(39, 2), 3, Color("#f4d070"))
		if id == "guasa" and Mensajes.pendientes(): var c := r.position + Vector2(39, 2); draw_circle(c, 5, Tema.SANGRE); var t := str(Mensajes.pendientes().size()); Tema.escribe(self, t, c - Vector2(Tema.ancho(t) / 2.0, 8), Tema.CLARO, null, 13, false)
