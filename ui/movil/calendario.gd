class_name CalendarioMovil
extends AppMovil
## Un mes entero, con las fiestas.
var _mes := 0                    # meses desde el de hoy
func _ready() -> void: titulo = "Calendario"; color = Color("#8a2b2b")
func ayudas() -> Array: return [["atras", "Atrás"]]
func mueve(v: Vector2i) -> void: var n := clampi(_mes + v.x + v.y, -12, 24); if n != _mes: _mes = n; Sonido.suena("mover", -20)
func rueda(s: int) -> void: mueve(Vector2i(0, s))
func toca(p: Vector2) -> void: mueve(Vector2i(-1 if p.x < ANCHO / 2 else 1, 0))
func arrastra(_r: Vector2) -> void: pass
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), fondo); _cabecera(); var hoy := Tiempo.partes(); var n := int(hoy.year) * 12 + int(hoy.month) - 1 + _mes; var an := n / 12; var mes := n % 12 + 1
	var t := "%s de %d" % [(Tiempo.MESES[mes - 1] as String).capitalize(), an]; var y := ALTA + cabeza + 6; Tema.escribe(self, t, Vector2(ANCHO / 2 - Tema.ancho(t) / 2.0, y), Tema.ORO, null, 13, false)
	draw_colored_polygon([Vector2(14, y + 3), Vector2(14, y + 11), Vector2(9, y + 7)], Tema.GRIS); draw_colored_polygon([Vector2(154, y + 3), Vector2(154, y + 11), Vector2(159, y + 7)], Tema.GRIS); y += 18
	for k in 7: var l: String = "LMXJVSD"[k]; Tema.escribe(self, l, Vector2(18 + k * 22 - Tema.ancho(l) / 2.0, y), Tema.SANGRE if k == 6 else Tema.GRIS, null, 13, false)
	var uno := Tiempo.de_fecha("%04d-%02d-01" % [an, mes]); var sig := Tiempo.de_fecha("%04d-%02d-01" % [an + mes / 12, mes % 12 + 1]); var dias := (sig - uno) / 1440; var de := posmod(int(Tiempo.partes(uno).weekday) - 1, 7); var fiestas := {}
	for d in dias:
		var p := Vector2(18 + (de + d) % 7 * 22, y + 24 + (de + d) / 7 * 21); var f := Tiempo.fiestas(uno + d * 1440 + 720); var es: bool = _mes == 0 and d + 1 == int(hoy.day)
		for x: Dictionary in f: if not fiestas.has(x.nombre): fiestas[x.nombre] = d + 1
		if es: draw_circle(p, 9, Tema.SANGRE)
		elif f: draw_circle(p, 9, Color("#3d2a3a"))
		var s := str(d + 1); Tema.escribe(self, s, p - Vector2(Tema.ancho(s) / 2.0, 8), Tema.CLARO if es else Color("#e08a8a") if (de + d) % 7 == 6 else Tema.HUESO, null, 13, false)
	y += 24 + (de + dias - 1) / 7 * 21 + 16
	for n_: String in fiestas: var s: String = Movil._cabe("%d  %s" % [fiestas[n_], n_], 150); Tema.escribe(self, s, Vector2(10, y), Tema.HUESO, null, 13, false); y += 14; if y > size.y - 26: break
