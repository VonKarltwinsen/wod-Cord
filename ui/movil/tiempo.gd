class_name TiempoMovil
extends AppMovil
## El tiempo: ahora mismo, cuándo sale y se pone el sol, la luna y los próximos días. Acierta siempre: es el mismo cielo que va a hacer.
func _ready() -> void:
	titulo = "Tiempo"; color = Color("#2f5f86"); var hoy := Tiempo.minuto / 1440 * 1440; var sol := [-1, -1]
	for k in range(1, 288): var a := Tiempo.altura_sol(hoy + k * 5 - 5) > 0.0; var b := Tiempo.altura_sol(hoy + k * 5) > 0.0; if a != b: sol[0 if b else 1] = hoy + k * 5
	var l := [_ahora()]; for k in 2: if sol[k] >= 0: l.append(parrafo("%s  %s" % [["Sale el sol", "Se pone el sol"][k], Tiempo.hora_texto(sol[k])], Tema.HUESO, 9.0, 2.0))
	l.append(parrafo(Tiempo.luna_texto().left(1).to_upper() + Tiempo.luna_texto().substr(1), Tema.HUESO, 9.0, 8.0)); l.append(pie_de("Próximos días"))
	for t: String in Webs._prevision(7): l.append(_dia(t.get_slice(": ", 0), t.get_slice(": ", 1)))
	pon(l)
func ayudas() -> Array: return [["atras", "Atrás"]]
func _ahora() -> Dictionary: return {"h": 62.0, "p": func(y: float, _si: bool) -> void: _cielo(Vector2(34, y + 28), Tiempo.llueve(), Tiempo.es_de_noche(), 2.0); var t := "Llueve" if Tiempo.llueve() else "No llueve"; Tema.escribe(self, t, Vector2(70, y + 14), Tema.CLARO, null, 13, false); Tema.escribe(self, "Córdoba", Vector2(70, y + 28), Tema.GRIS, null, 13, false)}
func _dia(d: String, t: String) -> Dictionary: var l := Tema.lineas(t, 124); return {"h": 17.0 + l.size() * 13, "p": func(y: float, _si: bool) -> void: _cielo(Vector2(18, y + 13), "llueve" in t and not t.begins_with("no"), false, 1.0); Tema.escribe(self, d, Vector2(34, y), Tema.ORO, null, 13, false); for k in l.size(): Tema.escribe(self, l[k], Vector2(34, y + 13 + k * 13), Tema.HUESO, null, 13, false)}
func _cielo(p: Vector2, llueve: bool, noche: bool, e: float) -> void:
	if not llueve and noche: draw_circle(p, 7 * e, Color("#e8e0c8")); draw_circle(p + Vector2(4, -3) * e, 6 * e, fondo); return
	if not llueve:
		draw_circle(p, 6 * e, Color("#f6ce58"))
		for k in 8: var a := k * PI / 4; draw_line(p + Vector2.from_angle(a) * 8 * e, p + Vector2.from_angle(a) * 10 * e, Color("#f6ce58"), e)
		return
	for q in [Vector3(-4, 0, 5), Vector3(2, -3, 6), Vector3(6, 1, 4)]: draw_circle(p + Vector2(q.x, q.y - 2) * e, q.z * e, Color("#aab4c8"))
	for k in 3: draw_line(p + Vector2(-5 + k * 5, 6) * e, p + Vector2(-7 + k * 5, 11) * e, Color("#6db8ff"), e)
