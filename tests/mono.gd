extends "res://tests/recorrido.gd"
## Un mono con el mando: pulsa de todo, sin sentido y muy deprisa, en sitios y a horas al azar. El juego nunca se bloquea, ni deja a nadie dentro
## de una pared, ni llega a un estado imposible. Uso (con --fixed-fps 60): tests/mono.tscn -- destino [minutos de juego real] [semilla]
const BOTONES := ["arriba", "abajo", "izquierda", "derecha", "actuar", "actuar", "actuar", "atras", "menu", "correr", "saltar", "vista", "movil", "linterna", "inventario", "soltar", "pegar", "cubrirse", "pensar", "acercar", "alejar", "lado_izq", "lado_der", "giro_izq", "giro_der"]
const SITIOS := [["piso", "inicio"], ["rellano", "puerta"], ["portal", "ascensor"], ["bajada", "inicio"], ["cocheras", "ascensor"], ["azotea", "ascensor"], ["manzana", "portal"]]

func _donde() -> String: return "%s %s, %s, vista %s, diálogo %s, menús %s" % [j.vista.datos.id if j.vista else "-", j.jugador.actor.casilla if j.jugador else "-", Tiempo.hora_texto(), Ajustes.valores.vista, j.dialogo.abierto, j.capa_ui.get_children().filter(func(c: Node) -> bool: return c.visible and not c.is_queued_for_deletion())]

func _guion(q: PackedStringArray) -> void:
	var minutos := float(q[0]) if q else 2.0; var az := RandomNumberGenerator.new(); az.seed = int(q[1]) if q.size() > 1 else 1; var t := 0.0; var zonas: Array = Ciudad.zonas().filter(func(z: Ciudad.Zona) -> bool: return z.mapa != "").map(func(z: Ciudad.Zona) -> String: return z.mapa)
	await espera(1.4); await pulsa("actuar"); await espera(0.4); await pulsa("arriba"); await pulsa("actuar"); await espera(0.6); await libre(); j.guardar("1"); var tramo := 0; var atasco := 0; var sigue := {}
	while t < minutos * 60.0:
		tramo += 1
		if j.vista and not j.ocupado and az.randf() < 0.6:                # otro sitio y otra hora
			var s: Array = SITIOS[az.randi() % SITIOS.size()] if az.randf() < 0.6 else [zonas[az.randi() % zonas.size()], "inicio"]; Partida.mundo.minuto += az.randi() % 900; j.ir_a(s[0], s[1]); await espera(0.3); t += 0.3
		for _k in 60:
			if j.vista == null: break                        # en la portada no: «Salir» cierra el juego
			var b: String = BOTONES[az.randi() % BOTONES.size()]; var dura := az.randf_range(0.02, 0.5) if az.randf() < 0.5 else 0.03; sigue[b] = true; await pulsa(b, dura); t += dura + 0.05
			if j.vista and j.jugador and is_instance_valid(j.jugador.actor) and not j.ocupado:
				var a := j.jugador.actor
				if not a.cabe(a._pos): ok(false, "dentro de una pared: " + _donde()); j.ir_a("piso", "inicio")
				if not is_finite(a._pos.x + a._pos.y): ok(false, "posición imposible: " + _donde()); return
		for b: String in BOTONES: Input.action_release(b)
		# ¿se puede salir de donde esté? con «atrás» o «actuar», siempre
		var n := 0
		while (j.ocupado or j.vista == null) and n < 400:
			n += 1; await pulsa("atras" if n % 3 else "actuar"); t += 0.1
			if j.vista == null and n % 20 == 0:                # murió o se fue a la portada: a seguir
				for c in j.capa_ui.get_children(): if c is Menu and c.activo: for k in c.ops.size(): if c.ops[k].t in ["Continuar", "Cargar la última partida"]: c.i = k; await pulsa("actuar"); await espera(0.5); break
		if n >= 400: atasco += 1; ok(false, "bloqueado: " + _donde()); if atasco > 2: return
		if Partida.en_juego and j.vista and not j.ocupado:
			var r := Vida.c.t.revisar(Tiempo.minuto); if r: ok(false, "estado imposible: %s, %s" % [r, _donde()])
			var ar := Partida.revisar(); if ar: ok(false, "la partida necesita arreglos: %s, %s" % [ar, _donde()])
			if tramo % 5 == 0: if not j.guardar("1"): ok(false, "no guarda: " + Guardado.ultimo_error)
	print("RECORRIDO: %d fallos, %d tramos" % [mal, tramo])
