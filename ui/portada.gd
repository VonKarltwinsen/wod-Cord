class_name Portada
extends Node2D
## Portada: la ciudad desde el balcón, con el título.
var texto := true
var _f := FondoCiudad.new()
var _t := 0.0

func _ready() -> void:
	_f.position = Vector2(-200, 34); _f.z_index = -1; add_child(_f); _f.ajustar(-30, 22.0, false, 0.5)
	_f._luna.scale = Vector2(2, 2); _f._luna.position = Vector2(440, 6)
	_f._grad.colors = PackedColorArray([Color("#0b0716"), Color("#260f26"), Color("#6b1a30")])

func _process(d: float) -> void:
	_t += d
	_f.position.x = roundf(-190 + 30 * sin(_t * 0.05))
	queue_redraw()

func _draw() -> void:
	if not texto: return
	for x in range(0, 200, 4): draw_rect(Rect2(x, 0, 4, 180), Color(0.03, 0.01, 0.05, 0.85 * (1.0 - smoothstep(60, 200, x))))
	draw_rect(Rect2(0, 158, 320, 22), Color(0.03, 0.01, 0.05, 0.6))
	Tema.escribe(self, "Mundo de Tinieblas", Vector2(20, 8), Tema.HUESO, Tema.gotica(), 21)
	var c := Tema.SANGRE
	Tema.escribe(self, "Córdoba", Vector2(18, 24), c, Tema.titular(), 43)
	Tema.escribe(self, "pre-alfa " + ProjectSettings.get_setting("application/config/version"), Vector2(252, 164), Tema.GRIS)
