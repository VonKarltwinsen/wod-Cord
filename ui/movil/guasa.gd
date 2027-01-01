class_name GuasaMovil
extends AppMovil
## Guasa: lo que te han escrito, lo que ya hablaste y tu agenda. Las conversaciones son fichas de diálogo de siempre, pintadas en globos.
var _donde := "lista"            # lista, agenda o chat
var _chat: ChatMovil
var _id := ""
var _sin := ""

func _init(id := "", sin := "") -> void: _id = id; _sin = sin
func _ready() -> void:
	color = Color("#1d6e4c")
	if _sin: _lee(_sin)
	elif _id: _habla("chat/", _id)
	else: _lista()

func ayudas() -> Array:
	if _donde == "chat" and _chat: return _chat.ayudas() + [["atras", "Salir"]]
	return [["actuar", "Abrir"], ["correr", "Agenda" if _donde == "lista" else "Borrar"], ["atras", "Atrás"]] if _donde == "lista" or Chats.contactos() else [["atras", "Atrás"]]

func _fila(n: String, sub: String, cuando: String, f: Callable, nuevo := false) -> Dictionary:
	return {"h": 33.0, "n": n, "t": f, "p": func(y: float, si: bool) -> void:
		if si: draw_rect(Rect2(0, y, ANCHO, 32), Color(1, 1, 1, 0.13)); draw_rect(Rect2(0, y, 2, 32), Tema.SANGRE)
		var c := Color.from_hsv(absi(hash(n)) % 100 / 100.0, 0.42, 0.55); draw_circle(Vector2(18, y + 16), 11, c); Tema.escribe(self, n.left(1).to_upper(), Vector2(18 - Tema.ancho(n.left(1).to_upper()) / 2.0, y + 8), Tema.CLARO, null, 13, false)
		Tema.escribe(self, Movil._cabe(n, 126 - Tema.ancho(cuando)), Vector2(34, y + 2), Tema.CLARO, null, 13, false); Tema.escribe(self, cuando, Vector2(ANCHO - 7 - Tema.ancho(cuando), y + 2), Color("#5fd09a") if nuevo else Tema.GRIS, null, 13, false)
		Tema.escribe(self, Movil._cabe(sub, 118 if nuevo else 128), Vector2(34, y + 15), Tema.HUESO if nuevo else Tema.GRIS, null, 13, false); if nuevo: draw_circle(Vector2(ANCHO - 11, y + 22), 3.5, Color("#5fd09a"))}

static func _hace(mi: int) -> String:
	var d := Tiempo.minuto / 1440 - mi / 1440; return Tiempo.hora_texto(mi) if d <= 0 else "ayer" if d == 1 else "%d/%d" % [Tiempo.partes(mi).day, Tiempo.partes(mi).month]

func _lista() -> void:
	_donde = "lista"; titulo = "Guasa"; var l := []
	for x: Dictionary in Mensajes.pendientes(): l.append(_fila(x.de, "Mensaje nuevo", "nuevo", _lee.bind(x.id), true))
	for x: Dictionary in Chats.hablados():
		var u: Array = x.l[-1]; l.append(_fila(x.n, ("Tú: " if u[0] == "Tú" else "") + str(u[1]), _hace(int(x.m)), _ver.bind(x.k)))
	if l.is_empty(): l.append(parrafo("Aquí no hay nadie todavía. Para escribir a alguien hace falta su número, y los números se piden a la cara.", Tema.GRIS, 9.0, 10.0))
	l.append(boton("Agenda", _agenda, "%d números" % Chats.contactos().size() if Chats.contactos().size() != 1 else "1 número")); pon(l)

func _agenda() -> void:
	_donde = "agenda"; titulo = "Agenda"; var l := []
	for c: Dictionary in Chats.contactos(): l.append(_fila(c.nombre, Poblacion.trato(Poblacion.relacion(c.id, Partida.personaje.id, "confianza")), "", _habla.bind("chat/", c.id))); l[-1].id = c.id
	if l.is_empty(): l.append(parrafo("No tienes ningún número apuntado. Cuando alguien te coja algo de confianza, pídeselo.", Tema.GRIS))
	pon(l)

func _ver(k: String) -> void:
	## Lo que ya se dijo. Si es de la agenda, desde ahí se le escribe; si no, solo se relee.
	if Chats.tiene(k): _habla("chat/", k); return
	_monta(k, str(Chats.hablado(k).get("n", ""))); _chat.acaba()

func _lee(id: String) -> void:
	var d := Mensajes.lee(id)
	if d == "": _lista()
	elif d.begins_with("chat/"): _habla(d, "")
	else: var q: String = Catalogo.ficha("mensaje", id).de; _monta("m:" + q, q); _hablar(d, "")

func _habla(d: String, id: String) -> void:
	var quien := id if id else d.substr(5); _monta(quien, Hebras.nombre(quien)); _hablar(d, id)

func _monta(clave: String, n: String) -> void:
	_donde = "chat"; titulo = n; pon([]); _chat = ChatMovil.new(); _chat.clave = clave; _chat.nombre = n; _chat.position = Vector2(0, ALTA + cabeza); _chat.size = Vector2(ANCHO, size.y - ALTA - cabeza if size.y > 0 else 298.0); _chat.clip_contents = true; add_child(_chat)

func _hablar(d: String, id: String) -> void:
	var c := _chat; await c.hablar(d, id); if is_instance_valid(c) and not c.cortado: c.acaba()

func cierra() -> void: if _chat: _chat.corta(); _chat = null
func _deja() -> void:
	## Se acabó de hablar: el globo se va en cuanto termina lo que tuviera a medias.
	var c := _chat; _chat = null; c.corta(); c.hide(); get_tree().create_timer(0.3).timeout.connect(c.queue_free); _lista()

func atras() -> bool:
	if _donde == "chat" and _chat: _deja(); return true
	if _donde == "agenda": _lista(); return true
	return false
func mueve(v: Vector2i) -> void:
	if _donde == "chat" and _chat: _chat.mueve(v.y)
	else: super(v)
func pulsa(a: String) -> void:
	if _donde == "chat" and _chat:
		if a == "actuar": _chat.sigue()
	elif a == "correr" and _donde == "lista": Sonido.suena("aceptar", -18); _agenda()
	elif a == "correr" and foco >= 0 and filas[foco].has("id"): Sonido.suena("atras", -14); Chats.borrar(filas[foco].id); _agenda()
	else: super(a)
func toca(p: Vector2) -> void:
	if _donde == "chat" and _chat: _chat.toca(p - _chat.position)
	else: super(p)
func apunta(p: Vector2) -> void:
	if _donde == "chat" and _chat: _chat.apunta(p - _chat.position)
	else: super(p)
func arrastra(r: Vector2) -> void:
	if _donde == "chat" and _chat: _chat.arrastra(r.y)
	else: super(r)
func rueda(s: int) -> void:
	if _donde == "chat" and _chat: _chat.arrastra(-s * 30.0)
	else: super(s)
