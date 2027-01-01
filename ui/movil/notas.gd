class_name NotasMovil
extends AppMovil
## Lo que has ido apuntando: el diario, lo último arriba.
func _ready() -> void:
	titulo = "Notas"; color = Color("#8a6a24"); fondo = Color("#f4ecd4"); var l := []; var d: Array = Partida.personaje.get("diario", []).duplicate(); d.reverse()
	for t in d.slice(0, 80): l.append(_nota(str(t)))
	if l.is_empty(): l.append(parrafo("En blanco. Todavía no ha pasado nada que quieras apuntar.", Color("#7a6c50")))
	pon(l)
func ayudas() -> Array: return [["atras", "Atrás"]]
func _nota(t: String) -> Dictionary:
	var l := Tema.lineas(t, 146); return {"h": l.size() * 13 + 9, "p": func(y: float, _si: bool) -> void:
		for k in l.size(): Tema.escribe(self, l[k], Vector2(10, y + 2 + k * 13), TINTA, null, 13, false)
		draw_rect(Rect2(8, y + l.size() * 13 + 6, ANCHO - 16, 0.5), Color("#c8b88c"))}
