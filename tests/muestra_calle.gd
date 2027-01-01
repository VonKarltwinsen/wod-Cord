extends "res://tests/capturas.gd"
## La muestra en movimiento: una persona 3D en la calle de casa, pegando, tu cuerpo al mirar abajo, y la misma vista desde arriba.
var n := 0
func cuadro() -> void:
	for _k in 3: await get_tree().process_frame       # 20 por segundo
	RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [destino, n]); n += 1; RenderingServer.render_loop_enabled = false

func _guion(a: PackedStringArray) -> void:
	var parte := a[0] if a.size() else "calle"; await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(1.0)
	while j.dialogo.abierto: await pulsa("actuar")
	await espera(0.6); await hora("2027-01-08", "12:10"); j.ir_a("manzana", "portal"); await espera(0.3)
	if parte in ["arriba", "saltos"]: Ajustes.valores.zoom = 1; j.pantalla.ajustar()
	else: await pulsa("vista"); await _ciudad()
	Tiempo.set_process(false); await pon(104, 31 if parte in ["arriba", "saltos"] else 33, "derecha"); j.hud.visible = false; j.ojos.giro = deg_to_rad(-90); for id in j.vista.vecinos.keys(): j.vista.quitar(j.vista.vecinos[id])
	var v := Actor.new(j.vista, {"pelo": "corto", "piel": "#dfb096", "color_pelo": "#2b2024", "abrigo": "#4a3f38", "camisa": "#6d7f8a", "pantalon": "#2c3656"}); j.vista.orden.add_child(v); v.nombre = "x"; j.vista.vecinos["muestra"] = v
	var w := Actor.new(j.vista, {"pelo": "mono", "piel": "#e3b8a0", "color_pelo": "#7a4424", "abrigo": "#3f6d5a", "camisa": "#d8d2c4", "pantalon": "#2f3a5c"}); j.vista.orden.add_child(w); j.vista.vecinos["muestra2"] = w
	call("_" + parte, v, w); await hecho
signal hecho

func _calle(v: Actor, w: Actor) -> void:
	v.colocar(Vector2i(113, 33), "izquierda"); v.puesto = Vector2i(107, 33); w.colocar(Vector2i(116, 34), "izquierda"); w.puesto = Vector2i(97, 34)
	for k in 110:
		if k == 60: v.puesto = Vector2i(-1, -1); v.quieto = true
		await cuadro()
	hecho.emit()

func _pelea(v: Actor, w: Actor) -> void:
	w.colocar(Vector2i(120, 34), "izquierda"); v.colocar(Vector2i(107, 33), "izquierda"); v.set_process(false); await cuadro(); var p: Persona3D = j.ojos._gente[v]; p.set_meta("libre", true)
	for k in 100:
		if k in [14, 62]: p.haz("jab", false)
		if k in [22, 70]: p.haz("cruzado", false)
		if k == 42: p.haz("gancho", false)
		if k == 0: p.haz("guardia")
		p.rotation.y = -PI / 2 + (0.9 if k >= 42 else 0.25); p.avanza(0.05); await cuadro()
	hecho.emit()

func _abajo(v: Actor, w: Actor) -> void:
	v.colocar(Vector2i(112, 34), "izquierda"); w.colocar(Vector2i(118, 34), "izquierda")
	for k in 70:
		j.ojos.alza = -1.38 * smoothstep(4, 22, k) + 1.25 * smoothstep(54, 68, k)
		if k == 26: Input.action_press("arriba")
		if k == 52: Input.action_release("arriba")
		await cuadro()
	hecho.emit()

func _arriba(v: Actor, w: Actor) -> void:
	v.colocar(Vector2i(112, 30), "izquierda"); v.puesto = Vector2i(97, 30); w.colocar(Vector2i(95, 32), "derecha"); w.puesto = Vector2i(112, 32)
	for k in 90:
		if k == 20: Input.action_press("derecha")
		if k == 46: Input.action_release("derecha"); Input.action_press("izquierda")
		if k == 66: Input.action_release("izquierda")
		await cuadro()
	hecho.emit()

func _saltos(v: Actor, w: Actor) -> void:
	v.colocar(Vector2i(125, 30), "izquierda"); w.colocar(Vector2i(95, 32), "derecha"); await pulsa("saltar")
	for k in 60:
		if k == 16: Input.action_press("derecha"); Input.action_press("correr")
		if k == 34: pulsa("saltar")
		if k == 50: Input.action_release("derecha"); Input.action_release("correr")
		await cuadro()
	hecho.emit()

func _salto(v: Actor, w: Actor) -> void:
	v.colocar(Vector2i(116, 34), "izquierda"); w.colocar(Vector2i(119, 33), "izquierda"); j.ojos.alza = -0.5; pulsa("saltar")
	for k in 60:
		if k == 16: Input.action_press("arriba"); Input.action_press("correr")
		if k == 32: pulsa("saltar")
		if k == 46: Input.action_release("arriba"); Input.action_release("correr")
		await cuadro()
	hecho.emit()
