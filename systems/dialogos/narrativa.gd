extends Node
## Condiciones y efectos de la narrativa. El contenido solo usa estos verbos; nunca lleva código.
const CONDICIONES := ["hecho", "no", "hora", "necesidad", "arquetipo", "lugar", "noche", "llueve", "persona_en", "desde", "epoca", "estacion", "relacion", "otro_lugar", "recuerda", "cuenta", "objetivo", "sabe"]
const EFECTOS := ["hecho", "borra", "alterna", "pasar", "dormir", "satisface", "sonido", "diario", "viaja", "ascensor", "muere", "guardar", "nota", "relacion", "pelea", "cerrar", "perdona", "aprende"]
var otro := ""                  # con quién trata la escena actual, cuando sirve para cualquiera

func cumple(lista: Array) -> bool:
	for c in lista:
		if not _una(c): return false
	return true

func _una(c: Dictionary) -> bool:
	var m := Tiempo.minuto
	match c.keys()[0]:
		"hecho": return bool(Partida.hecho(c.hecho, false))
		"no": return not bool(Partida.hecho(c.no, false))
		"hora": return Tiempo.entre(c.hora[0], c.hora[1])
		"necesidad": return Ficha.modulo(Partida.personaje).nivel(Partida.personaje, c.necesidad[0], m) >= int(c.necesidad[1])
		"arquetipo": return Partida.personaje.arquetipo == c.arquetipo
		"lugar": return Partida.personaje.lugar == c.lugar
		"otro_lugar": return Partida.personaje.lugar != c.otro_lugar
		"noche": return Tiempo.es_de_noche() == c.noche
		"llueve": return Tiempo.llueve() == c.llueve
		"persona_en": return Poblacion.donde(c.persona_en[0], m).get("lugar", "") == c.persona_en[1]
		"epoca": return Tiempo.epoca(c.epoca)
		"estacion": return Tiempo.estacion() == c.estacion
		"relacion": return Poblacion.relacion(c.relacion[0], Partida.personaje.id, c.relacion[1]) >= int(c.relacion[2])
		"recuerda": return Memoria.peor(otro, "jugador").get("h", "") == c.recuerda
		"objetivo": return (not Memoria.de(otro).get("o", {}).is_empty()) == c.objetivo
		"cuenta": return int(Partida.hecho(c.cuenta[0], 0)) >= int(c.cuenta[1])
		"sabe": return Partida.personaje.sabe.has(c.sabe)
		"desde": return m >= Tiempo.de_fecha(c.desde[0], c.desde[1])
	push_error("Condición desconocida: %s" % c); return false

func aplicar(lista: Array) -> void:
	## Efectos inmediatos. Los que necesitan pantalla (dormir, viajar, morir…) los hace Juego.
	for e in lista:
		match e.keys()[0]:
			"hecho": Partida.poner_hecho(e.hecho)
			"borra": Partida.poner_hecho(e.borra, null)
			"alterna": Partida.poner_hecho(e.alterna, null if Partida.hecho(e.alterna) else true)
			"satisface": Ficha.modulo(Partida.personaje).satisfacer(Partida.personaje, e.satisface, Tiempo.minuto)
			"sonido": Sonido.suena(e.sonido)
			"diario":
				if not (e.diario in Partida.personaje.diario):
					Partida.personaje.diario.append(e.diario); Avisos.nota.emit("Anotado en el diario")
			"relacion": Poblacion.cambiar_relacion(e.relacion[0], Partida.personaje.id, e.relacion[1], int(e.relacion[2]))
			"cerrar": Conducta.cerrado(otro, e.cerrar)
			"perdona": Memoria.perdonar(otro, "jugador", int(e.perdona)); Conducta.cerrado(otro, "perdon"); Poblacion.cambiar_relacion(otro, "jugador", "confianza", 8)
			"aprende": Partida.personaje.sabe[e.aprende] = true
			"nota": Avisos.nota.emit(e.nota)
			_: push_error("Efecto no inmediato o desconocido: %s" % e)

func texto(t: String) -> String:
	if "{" in t and otro != "":
		var de := Poblacion.como(otro); var h: String = Memoria.peor(otro, "jugador").get("h", "")
		var hs: Dictionary = Catalogo.ficha("reglas", "conducta").hechos.get(h, {"motivo": "aquello", "suyo": "aquello"})
		t = t.replace("{otro}", de).replace("{Otro}", de.left(1).to_upper() + de.substr(1)).replace("{motivo}", hs.motivo).replace("{suyo}", hs.suyo)
	return t.replace("{nombre}", Partida.personaje.get("nombre", "")).replace("{hora}", Tiempo.hora_texto()).replace("{luna}", Tiempo.luna_texto())
