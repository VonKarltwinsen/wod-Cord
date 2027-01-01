extends "res://tests/capturas.gd"
## Cuánto cuesta una acera con 60 personas: dibujadas contra 3D, en las dos vistas. godot ... res://tests/medir_gente.tscn -- /tmp/mg
func _medida(n: String) -> void:
	RenderingServer.render_loop_enabled = true; var v := j.pantalla.ojos if j.ojos.activa else j.pantalla.mundo
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	for _i in 5: await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec(); var guion := 0.0; var gpu := 0.0; var cpu := 0.0
	for _i in 40:
		await get_tree().process_frame; guion += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; await RenderingServer.frame_post_draw; gpu += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()); cpu += RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid())
	print("%s: %.1f ms por imagen en este ordenador sin gráfica; lógica %.2f ms; envío %.2f ms; llamadas %d; triángulos %d" % [n, (Time.get_ticks_usec() - t) / 40000.0, guion / 40, cpu / 40, v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [destino, n.replace(" ", "_")]); RenderingServer.render_loop_enabled = false

func _guion(_a: PackedStringArray) -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(1.0)
	while j.dialogo.abierto: await pulsa("actuar")
	for cuerpos in [0, 1] if _a.is_empty() else [int(_a[0])]:
		Ajustes.valores.cuerpos = cuerpos; if j.ojos.activa: await pulsa("vista")
		await hora("2027-01-08", "12:10"); j.ir_a("manzana", "portal"); await espera(0.3); await pulsa("vista"); await _ciudad(); Tiempo.set_process(false)
		await pon(104, 33, "derecha"); j.ojos.giro = deg_to_rad(-90)
		for id in j.vista.vecinos.keys(): j.vista.quitar(j.vista.vecinos[id])
		await espera(0.3); await _medida("calle vacía %d" % cuerpos); var ids: Array = Catalogo.todas("persona").keys()
		for i in 60:
			var f: Dictionary = Poblacion.ficha(ids[i * 7 % ids.size()]).aspecto
			var v := Actor.new(j.vista, f); j.vista.orden.add_child(v); j.vista.vecinos["m%d" % i] = v; v.colocar(Vector2i(106 + i / 3, 32 + i % 3), ["izquierda", "abajo", "derecha"][i % 3]); v.puesto = Vector2i(106 + (i / 3 + 9) % 20, 32 + i % 3)
		await espera(0.5); await _medida("60 personas %s" % ["dibujadas", "en 3D"][cuerpos]); await pulsa("vista"); await espera(0.3); await _medida("desde arriba %s" % ["dibujadas", "en 3D"][cuerpos]); Tiempo.set_process(true)
