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
	for vista in 2: for h in ["04:00", "08:00", "11:00", "18:30", "23:00"]:
		await hora("2027-01-08", h); Ajustes.valores.vista = vista; j.ir_a("manzana", "portal"); await espera(1.5); Input.action_press("derecha")
		OS.low_processor_usage_mode_sleep_usec = 1     # si no, mide la siesta del programa y no el trabajo
		var t := Time.get_ticks_usec(); var peor := 0
		for _n in 400:
			var a := Time.get_ticks_usec(); await get_tree().process_frame; peor = maxi(peor, Time.get_ticks_usec() - a)
		Input.action_release("derecha")
		print("%s  " % ["desde arriba", "primera persona"][vista], "%s  media %.2f ms, peor %.2f ms, %d personas a la vista del mapa" % [h, (Time.get_ticks_usec() - t) / 400000.0, peor / 1000.0, j.vista.vecinos.size()])
