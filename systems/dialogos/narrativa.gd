extends Node
## Condiciones y efectos de la narrativa. El contenido solo usa estos verbos; nunca lleva código.
const CONDICIONES := ["hecho", "no", "luz", "sin_luz", "hora", "necesidad", "arquetipo", "lugar", "noche", "llueve", "persona_en", "desde", "epoca", "estacion", "relacion", "otro_lugar",
	"rasgo", "tipo", "conducta", "sexo", "humor", "le_pasa", "haciendo", "trato", "veces", "hace_dias", "recuerda", "hebra", "dia", "hasta", "rumor", "pareja", "barrio", "forastero", "cerca"]      # estas, sobre quien habla contigo (`otro`), tu ficha o una historia de barrio
const EFECTOS := ["hecho", "borra", "alterna", "pasar", "dormir", "satisface", "sonido", "diario", "viaja", "ascensor", "muere", "guardar", "nota", "relacion", "charlado", "hebra", "trato", "luz", "telefono"]
var otro := ""                  # la persona con la que trata la escena actual

func cumple(lista: Array, cuando := -1) -> bool:
	## `cuando`: el minuto por el que se pregunta, si no es el de ahora (la rutina de alguien ayer, o dentro de un rato).
	var m := Tiempo.minuto if cuando < 0 else cuando
	for c in lista:
		if not _una(c, m): return false
	return true

func _una(c: Dictionary, m: int) -> bool:
	match c.keys()[0]:
		"hecho": return bool(Partida.hecho(c.hecho, false))
		"no": return not bool(Partida.hecho(c.no, false))
		"luz": return Luces.encendida(c.luz)
		"sin_luz": return not Luces.encendida(c.sin_luz)
		"hora": return Tiempo.entre(c.hora[0], c.hora[1], m)
		"necesidad": return Ficha.modulo(Partida.personaje).nivel(Partida.personaje, c.necesidad[0], m) >= int(c.necesidad[1])
		"arquetipo": return Partida.personaje.arquetipo == c.arquetipo
		"lugar": return Partida.personaje.lugar == c.lugar
		"otro_lugar": return Partida.personaje.lugar != c.otro_lugar
		"noche": return Tiempo.es_de_noche(m) == c.noche
		"llueve": return Tiempo.llueve(m) == c.llueve
		"persona_en": return Poblacion.donde(c.persona_en[0], m).get("lugar", "") == c.persona_en[1]
		"epoca": return Tiempo.epoca(c.epoca, m)
		"estacion": return Tiempo.estacion(m) == c.estacion
		"relacion": return Poblacion.relacion(c.relacion[0], Partida.personaje.id, c.relacion[1]) >= int(c.relacion[2])
		"rasgo": return int(Partida.personaje.atributos.get(c.rasgo[0], 0)) >= int(c.rasgo[1])
		"dia": return float(Tiempo.partes(m).weekday) in c.dia                 # 0 = domingo
		"hebra": return Hebras.estado(c.hebra[0]) in c.hebra.slice(1)
		"barrio": return Voces.barrio(otro) in c.barrio
		"forastero": return (Voces.barrio(otro) != "poniente") == c.forastero      # no eres de su barrio
		"cerca": return Hebras.persona(c.cerca) != "" and Voces.barrio(Hebras.persona(c.cerca)) == Voces.barrio(otro)      # vive en el mismo barrio que quien lleva esa historia
		"tipo": return Voces.tipo(otro) in c.tipo
		"conducta": return Voces.conducta(otro) in c.conducta
		"sexo": return Voces.sexo(otro) == c.sexo
		"humor": return Voces.humor(otro) in c.humor
		"le_pasa": return Voces.le_pasa(otro) in c.le_pasa
		"haciendo": return Poblacion.donde(otro, m).get("hace", "") in c.haciendo
		"trato": var v := Poblacion.relacion(otro, Partida.personaje.id, "confianza"); return v >= int(c.trato[0]) and v <= int(c.trato[1])
		"veces": return Charla.veces(otro) >= int(c.veces[0]) and Charla.veces(otro) <= int(c.veces[1])
		"hace_dias": return Charla.veces(otro) > 0 and m - Charla.ultima(otro) >= int(c.hace_dias) * 1440
		"recuerda": var r := Charla.recuerdo(otro); return r.get("h", "") == c.recuerda[0] and (c.recuerda.size() < 2 or r.get("f", "") in c.recuerda.slice(1))
		"rumor": var q := Charla.rumor(otro); return q.get("h", "") == c.rumor[0] and (c.rumor.size() < 2 or q.f in c.rumor.slice(1))
		"pareja": return (Charla.pareja(otro) != "") == c.pareja
		"hasta": return m < Tiempo.de_fecha(c.hasta[0], c.hasta[1])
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
			"charlado": Charla.anotar(e.charlado)
			"hebra": Hebras.poner(e.hebra[0], e.hebra[1])
			"trato": Poblacion.cambiar_relacion(otro, Partida.personaje.id, "confianza", int(e.trato))
			"luz": Luces.pulsa(e.luz)
			"telefono": if Chats.apuntar(otro): Avisos.nota.emit("Número guardado: " + Hebras.nombre(otro))
			"nota": Avisos.nota.emit(e.nota)
			_: push_error("Efecto no inmediato o desconocido: %s" % e)

func texto(t: String) -> String:
	return t.replace("{nombre}", Partida.personaje.get("nombre", "")).replace("{hora}", Tiempo.hora_texto()).replace("{luna}", Tiempo.luna_texto())
