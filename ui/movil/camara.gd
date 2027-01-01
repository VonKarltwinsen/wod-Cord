class_name CamaraMovil
extends AppMovil
## La cámara: lo que tienes delante, recortado. Con ella en la mano se puede mirar alrededor. No dibuja el mundo otra vez: recorta lo que ya se ve.
const VISOR := Rect2(4, 20, 160, 213)
const CERCA := [1.0, 0.62, 0.38]
var _k := 0
var _flash := 0.0

func _ready() -> void: cabeza = 0.0; fondo = Color("#08090e"); texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; Juego.i.apunta = true
func cierra() -> void: Juego.i.apunta = false
func ayudas() -> Array: return [["actuar", "Hacer la foto"], ["acercar", "Acercar"], ["alejar", "Alejar"], ["correr", "Ver las fotos"], ["atras", "Atrás"]] if not Ajustes.con_mando else [["actuar", "Hacer la foto"], ["vista", "Acercar"], ["correr", "Ver las fotos"], ["atras", "Atrás"]]
func fondo_barra() -> Color: return fondo
func libre(_v: Vector2, _d: float) -> bool: return true

static func _lienzo() -> SubViewport: var p := Juego.i.pantalla; return p.ojos if Juego.i.ojos.activa else p.mundo

func _trozo() -> Rect2:
	## Lo que entra en la foto, en píxeles de lo que se ve.
	var t := Vector2(_lienzo().size); var h: float = t.y * 0.92 * CERCA[_k]; var w: float = minf(h * VISOR.size.x / VISOR.size.y, t.x); return Rect2((t - Vector2(w, h)) / 2.0, Vector2(w, h))

func pulsa(a: String) -> void:
	match a:
		"acercar": _k = mini(_k + 1, CERCA.size() - 1)
		"alejar": _k = maxi(_k - 1, 0)
		"vista": _k = (_k + 1) % CERCA.size()
		"correr": m.abrir("fotos")
		"actuar": _dispara()
func rueda(s: int) -> void: pulsa("alejar" if s > 0 else "acercar")
func toca(p: Vector2) -> void: pulsa("correr" if p.x < 50 and p.y > VISOR.end.y else "actuar")
func arrastra(_r: Vector2) -> void: pass
func apunta(_p: Vector2) -> void: pass

func _dispara() -> void:
	if _flash > 0.0: return
	_flash = 1.0; Sonido.suena("clic", -6); var t := _lienzo().get_texture(); var im := t.get_image() if t else null
	if im == null or im.is_empty(): return
	var r := Rect2i(_trozo()).intersection(Rect2i(Vector2i.ZERO, im.get_size())); if r.size.x < 4 or r.size.y < 4: return
	Fotos.guarda(im.get_region(r))

func _process(d: float) -> void: _flash = maxf(0.0, _flash - d * 3.0); queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), fondo); var v := _lienzo(); var t := v.get_texture(); if t: draw_texture_rect_region(t, VISOR, _trozo(), Color.WHITE)
	for k in [1, 2]: draw_rect(Rect2(VISOR.position + Vector2(VISOR.size.x * k / 3.0, 0), Vector2(0.5, VISOR.size.y)), Color(1, 1, 1, 0.18)); draw_rect(Rect2(VISOR.position + Vector2(0, VISOR.size.y * k / 3.0), Vector2(VISOR.size.x, 0.5)), Color(1, 1, 1, 0.18))
	if _flash > 0.0: draw_rect(VISOR, Color(0, 0, 0, _flash))
	var c := Vector2(ANCHO / 2, 276); draw_circle(c, 18, Color("#f3ead8")); draw_circle(c, 15.5, fondo); draw_circle(c, 14.0 - _flash * 3.0, Color("#f3ead8"))
	var z: String = ["x1", "x1,6", "x2,6"][_k]; draw_circle(Vector2(ANCHO / 2, 245), 9, Color(1, 1, 1, 0.12)); Tema.escribe(self, z, Vector2(ANCHO / 2 - Tema.ancho(z) / 2.0, 238), Tema.ORO, null, 13, false)
	draw_rect(Rect2(18, 264, 20, 26), Color("#343a52")); var u := Fotos.ultima(); if u: draw_texture_rect(u, Rect2(19, 265, 18, 24), false)
	var n := "%d/%d" % [Fotos.libro().size(), Fotos.TOPE]; Tema.escribe(self, n, Vector2(150 - Tema.ancho(n), 269), Tema.GRIS, null, 13, false)
