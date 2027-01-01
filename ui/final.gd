class_name Final
extends Control
var texto := ""
var _a := 0.0
func _ready() -> void: set_anchors_preset(PRESET_FULL_RECT)
func _process(d: float) -> void: _a = minf(_a + d, 1.0); queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.04, 0.0, 0.02, 0.72 * _a))
	var t := "Has muerto"
	Tema.escribe(self, t, Vector2((320 - Tema.ancho(t, Tema.titular(), 43)) / 2.0, 18), Tema.SANGRE, Tema.titular(), 43)
	var y := 74
	for l in Tema.lineas(texto, 250): Tema.escribe(self, l, Vector2((320 - Tema.ancho(l)) / 2.0, y)); y += 13
