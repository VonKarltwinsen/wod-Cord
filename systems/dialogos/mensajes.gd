class_name Mensajes
## Mensajes del móvil (content/mensajes). Cada uno llega una sola vez, cuando se cumplen sus condiciones.
##   {id, de, si: [condiciones], dialogo}     Se leen al sacar el móvil, con la caja de texto de siempre.
## mundo.mensajes = {ya: [ids recibidos], sin: [ids por leer]}: nunca hay más que mensajes escritos.

static func _libro() -> Dictionary:
	return Partida.mundo.get_or_add("mensajes", {"ya": [], "sin": []})

static func mirar() -> String:
	## Se llama cada hora del juego. Como mucho entra uno. Devuelve quién escribe, o vacío.
	var l := _libro()
	for id in Catalogo.todas("mensaje"):
		if id in l.ya: continue
		var m: Dictionary = Catalogo.ficha("mensaje", id)
		if not Narrativa.cumple(m.si): continue
		l.ya.append(id); l.sin.append(id); return m.de
	return Chats.escriben(l)

static func siguiente() -> String:
	## El diálogo del mensaje más antiguo sin leer. Queda leído.
	var l := _libro()
	while l.sin:
		var id: String = l.sin.pop_front()
		if id.begins_with("chat/"):                        # de alguien de tu agenda: la conversación se monta al abrirla
			if Chats.tiene(id.substr(5)): return id
			continue
		if Catalogo.hay("mensaje", id): return Catalogo.ficha("mensaje", id).dialogo
	return ""
