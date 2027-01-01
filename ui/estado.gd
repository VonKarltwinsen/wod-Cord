class_name Estado
extends Control
## Panel de la pausa: quién eres y cómo estás (con palabras, sin números), o el diario.
signal cerrado
var diario := false
var conocidos := false
func _ready() -> void: set_anchors_preset(PRESET_FULL_RECT)
func _unhandled_input(e: InputEvent) -> void:
	if (diario or conocidos) and not e.is_echo() and (e.is_action_pressed("actuar") or e.is_action_pressed("atras")):
		get_viewport().set_input_as_handled(); Sonido.suena("atras", -14); cerrado.emit()
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.6))
	draw_style_box(Tema.marco(), Rect2(128, 10, 184, 160))
	var p := Partida.personaje
	var y := 16
	if diario:
		Tema.escribe(self, "Diario", Vector2(138, 11), Tema.SANGRE, Tema.gotica(), 21); y = 36
		var todo: PackedStringArray = []
		for n in p.diario: 
			var l := Tema.lineas(n, 152); l[0] = "• " + l[0]; todo.append_array(l)
		if todo.is_empty(): todo.append("Todavía en blanco.")
		for l in todo.slice(maxi(todo.size() - 9, 0)): Tema.escribe(self, l, Vector2(138, y)); y += 13
		return
	if conocidos:
		Tema.escribe(self, "Conocidos", Vector2(138, 11), Tema.SANGRE, Tema.gotica(), 21); y = 38
		var ids: Array = Poblacion.conocidos(p.id)
		if ids.is_empty(): Tema.escribe(self, "Aún no has hablado con nadie.", Vector2(138, y))
		for id in ids.slice(0, 4):
			draw_texture_rect_region(Actor.vestir(Poblacion.ficha(id).aspecto), Rect2(138, y - 4, 16, 32), Rect2(0, 0, 16, 32))
			Tema.escribe(self, Poblacion.ficha(id).nombre, Vector2(160, y), Tema.ORO)
			Tema.escribe(self, Poblacion.trato(Poblacion.relacion(id, p.id, "confianza")), Vector2(160, y + 13)); y += 32
		return
	draw_texture_rect_region(Actor.vestir(p.aspecto), Rect2(264, 20, 32, 64), Rect2(0, 0, 16, 32))
	Tema.escribe(self, p.nombre, Vector2(138, 11), Tema.SANGRE, Tema.gotica(), 21)
	Tema.escribe(self, Catalogo.ficha("arquetipo", p.arquetipo).nombre, Vector2(138, 34), Tema.GRIS)
	y = 56
	for e in Ficha.modulo(p).estados(p, Tiempo.minuto): Tema.escribe(self, e, Vector2(138, y)); y += 13
	y = 98
	for l in [Tiempo.fecha_larga(), "%s, %s" % [Tiempo.hora_texto(), Tiempo.luna_texto()], "Lluvia" if Tiempo.llueve() else "Sin lluvia", Catalogo.ficha("mapa", p.lugar).nombre]:
		Tema.escribe(self, l, Vector2(138, y), Tema.HUESO if y == 98 else Tema.GRIS); y += 13
	Tema.escribe(self, "Jugado: %d min" % int(Partida.mundo.jugado / 60.0), Vector2(138, 153), Tema.GRIS)
