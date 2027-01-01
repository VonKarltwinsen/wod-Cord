class_name Lluvia
extends Node2D
## Lluvia sobre la pantalla en los mapas al aire libre: hilos y salpicaduras.
var _t := 0.0

func _ready() -> void:
	z_index = 8
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; material = m

func _process(d: float) -> void:
	if visible: _t += d; queue_redraw()

func _draw() -> void:
	# las gotas están ancladas al suelo: al andar se mueven con el mapa
	var o := Vector2(fposmod(position.x, 340), fposmod(position.y, 200))
	for i in 110:
		var v := 230.0 + (i * 37 % 90)
		var y := fposmod(i * 53.7 + _t * v - o.y, 200.0) - 10.0
		var x := fposmod(i * 97.3 - _t * v * 0.2 - o.x, 340.0) - 10.0
		draw_line(Vector2(x, y).floor(), Vector2(x - 1, y + 5 + i % 3).floor(), Color(0.72, 0.78, 0.9, 0.16 + 0.05 * (i % 4)), 1.0)
	for i in 34:
		var f := fposmod(_t * 2.6 + i * 0.37, 1.0); var ciclo := int(_t * 2.6 + i * 0.37)
		var p := Vector2(fposmod(hash([i, ciclo]) % 340 - o.x, 340.0) - 10, fposmod(hash([ciclo, i, 1]) % 200 - o.y, 200.0) - 10).floor()
		if f < 0.5: draw_rect(Rect2(p, Vector2(1, 1)), Color(0.8, 0.86, 0.95, 0.5)); continue
		draw_rect(Rect2(p + Vector2(-2, 0), Vector2(1, 1)), Color(0.8, 0.86, 0.95, 0.3)); draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 1)), Color(0.8, 0.86, 0.95, 0.3))
