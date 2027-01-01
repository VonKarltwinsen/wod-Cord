extends "res://tests/capturas.gd"
## Cuánto cuesta cada fotograma en la calle, sin contar el dibujo: godot --headless --path . res://tests/medir.tscn
func _guion(_q: PackedStringArray) -> void:
	await espera(1.4); await pulsa("actuar"); await espera(0.3); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6)
	while j.dialogo.abierto: await pulsa("actuar")
	await espera(0.6)
	if "dibujo" in OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = true          # lo que cuestan las luces de la noche, con pantalla: xvfb-run godot --resolution 1280x800 ... -- x dibujo
		Ajustes.valores.vista = 1; await hora("2027-01-01", "20:30"); j.ir_a("manzana", "portal"); await espera(3.0); OS.low_processor_usage_mode_sleep_usec = 1
		for v in [1, 0, 1, 0]:
			Ajustes.valores.noche = v; j.ojos.rehacer_luces(); await espera(1.0); var t := Time.get_ticks_usec()
			for _n in 30: await get_tree().process_frame
			print("luces %s: %.1f ms por imagen" % [["sencillas", "completas"][v], (Time.get_ticks_usec() - t) / 30000.0])
		return
	if "barrios" in OS.get_cmdline_user_args():             # lo que se dibuja en cada barrio y lo que cuesta pasar de uno a otro: xvfb-run ... -- x barrios
		Ajustes.valores.vista = 1; await hora("2027-01-08", "20:30"); RenderingServer.render_loop_enabled = true; OS.low_processor_usage_mode_sleep_usec = 1
		for z: Ciudad.Zona in Ciudad.zonas():
			if z.mapa == "" or (OS.has_environment("ZONAS") and not z.mapa in OS.get_environment("ZONAS").split(",")): continue
			var s: Array = z.salidas[z.salidas.size() / 2]; j.ir_a(z.mapa, "inicio"); j.ocupado = true; RenderingServer.render_loop_enabled = false
			for _n in 1500:
				await get_tree().process_frame; OS.delay_msec(2)
				if not Barrio3D.faltan() and _n > 60: break
			RenderingServer.render_loop_enabled = true; var mas := [0, 0]
			for k in 4:
				j.ojos.giro = k * PI / 2; for _n in 2: await get_tree().process_frame
				mas = [maxi(mas[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), maxi(mas[1], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]
			RenderingServer.render_loop_enabled = false; var o := Ciudad.de_mapa(s[0]); var p := Vector2(s[1] + 0.5, s[2] + 0.5); var t := Time.get_ticks_usec(); MapaDatos.de(o.mapa); Poblacion.adelantar(o.mapa); var lee := Time.get_ticks_usec() - t
			Partida.personaje.casilla = [int(s[1]), int(s[2])]; j.ir_a(z.mapa, ""); j.ocupado = true
			for _n in 1500:
				j.paso._preparar(z.mapa, p); Vida.llega(o.mapa, 2500); Barrio3D.subir(o.mapa); await get_tree().process_frame; OS.delay_msec(2)
				if not Barrio3D.faltan() and _n > 60 and o.mapa in Vida._barrios + ['manzana']: break
			var q := o.de_mundo(z.a_mundo(p)); var c := Paso.suelo(MapaDatos.de(o.mapa), Vector2i(q.floor())); var peor := 0; var acaba := [false]
			(func() -> void: await j._otro_barrio([o.mapa, c, Ciudad.gira(z, o), q]); acaba[0] = true).call()
			while not acaba[0]: t = Time.get_ticks_usec(); await get_tree().process_frame; peor = maxi(peor, Time.get_ticks_usec() - t)
			print("%-20s %4d dibujos, %4d mil triángulos; a %s: leerlo %d ms (en otro hilo), el cruce %d ms" % [z.mapa, mas[0], mas[1] / 1000, o.mapa, lee / 1000, peor / 1000])
		return
	for vista in 2: for h in ["04:00", "08:00", "11:00", "18:30", "23:00"]:
		await hora("2027-01-08", h); Ajustes.valores.vista = vista; j.ir_a("manzana", "portal"); await espera(1.5); Input.action_press("derecha")
		OS.low_processor_usage_mode_sleep_usec = 1     # si no, mide la siesta del programa y no el trabajo
		var t := Time.get_ticks_usec(); var peor := 0
		for _n in 400:
			var a := Time.get_ticks_usec(); await get_tree().process_frame; peor = maxi(peor, Time.get_ticks_usec() - a)
		Input.action_release("derecha")
		print("%s  " % ["desde arriba", "primera persona"][vista], "%s  media %.2f ms, peor %.2f ms, %d personas a la vista del mapa" % [h, (Time.get_ticks_usec() - t) / 400000.0, peor / 1000.0, j.vista.vecinos.size()])
