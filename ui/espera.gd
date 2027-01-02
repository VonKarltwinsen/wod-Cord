class_name Espera
extends Control
## La pantalla de mientras se monta un sitio: dónde vas a estar y una gota que cae. Se pone con el fundido ya en negro y se quita antes de abrirlo.
var titulo := ""
var renglon := ""
var hecho := 0.0                          # de 0 a 1, lo que va montado
var _va := 0.0
var _t := 0.0

static func pon(donde: Node, arriba: String, abajo := "") -> Espera:
	var e := Espera.new(); e.titulo = arriba; e.renglon = abajo; donde.add_child(e); return e

func _ready() -> void: set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE

func _process(d: float) -> void: _t += minf(d, 0.05); _va = lerpf(_va, hecho, minf(1.0, d * 8.0)); queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color("#08050e")); var a := clampf(_t * 5.0, 0.35, 1.0)
	Tema.escribe(self, titulo, Vector2(roundf(160 - Tema.ancho(titulo, Tema.gotica(), 21) / 2.0), 66), Color(Tema.HUESO, a), Tema.gotica(), 21)
	if renglon: Tema.escribe(self, renglon, Vector2(roundf(160 - Tema.ancho(renglon) / 2.0), 92), Color(Tema.GRIS, a))
	draw_rect(Rect2(120, 116, 80, 1), Color("#2a1a2c")); draw_rect(Rect2(120, 116, roundf(80.0 * _va), 1), Tema.SANGRE)
	var c := fmod(_t, 1.4) / 1.4; var x := 120.0 + roundf(80.0 * _va); var y := 117.0 + roundf(c * c * 26.0); draw_rect(Rect2(x - 1, y, 1, 3), Color(Tema.SANGRE, 1.0 - c)); draw_rect(Rect2(x - 2, y + 1, 3, 2), Color(Tema.SANGRE, 1.0 - c))
