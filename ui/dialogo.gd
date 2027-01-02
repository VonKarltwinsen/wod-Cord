class_name Dialogo
extends Control
## Caja de texto. Lee las fichas de diálogo nodo a nodo: condiciones, pruebas, efectos y opciones.
signal _sigue
const RASGOS := {"percepcion": "Percepción", "manipulacion": "Manipulación"}
const VEL := [28.0, 55.0, 400.0]
var _lin: PackedStringArray = []
var _quien := ""
var _vis := 0.0
var _total := 0
var _esperando := false
var _blip := 0
var abierto := false
var objeto := {}                 # lo que tienes delante, si no hablas con nadie

func _ready() -> void:
	visible = false; position = Vector2(6, 112); size = Vector2(308, 62)

func hablar(id: String, con := "") -> void:
	## con: la persona con quien hablas. Los vecinos sin escena propia («vecino/…») montan la charla sobre la marcha.
	var escribe := id.begins_with("chat/") and con == ""      # «chat/persona»: te ha escrito; «chat/» y la persona aparte: le escribes tú
	if escribe: con = id.substr(5)
	Narrativa.otro = con
	var f: Dictionary = Chats.montar(con, escribe) if id.begins_with("chat/") else Charla.montar(con) if con != "" and id.begins_with("vecino/") else Catalogo.ficha("dialogo", id)
	if f.has("tele"): f = Tele.montar(f)
	if f.is_empty(): return
	abierto = true
	var gastadas := {}             # opciones con «clave»: cada una, una vez por charla
	var n := ""
	for e in f.inicio:
		if Narrativa.cumple(e.get("si", [])): n = e.ir; break
	while n != "":
		var nodo: Dictionary = f.nodos[n]
		n = ""
		if nodo.has("prueba"):
			n = _prueba(nodo.prueba); continue
		if nodo.has("segun"):
			for e in nodo.segun:
				if Narrativa.cumple(e.get("si", [])): n = e.ir; break
			continue
		if not await _efectos(nodo.get("antes", [])): break
		var ops := []
		for o in nodo.get("op", []):
			if gastadas.has(o.get("clave", "")) or (o.has("rasgo") and not Narrativa.cumple([{"rasgo": o.rasgo}])): continue
			if Narrativa.cumple(o.get("si", [])): ops.append(o)
		if f.has("paciencia") and gastadas.keys().filter(func(c: String) -> bool: return not c.begins_with("r_")).size() >= int(f.paciencia):      # no da más de sí: como mucho te deja contestar
			ops = ops.filter(func(o: Dictionary) -> bool: return o.has("replica") or not o.has("clave")) if ops.any(func(o: Dictionary) -> bool: return o.has("replica")) else []
		var t: Array = nodo.get("t", [])
		for k in t.size():
			var x := Narrativa.texto(t[k]); var habla: String = nodo.get("quien", f.get("quien", ""))
			if x.begins_with("*"): x = x.substr(1); habla = ""                       # «*»: lo cuenta el narrador
			elif x.begins_with("Tú: "): x = x.substr(4); habla = "Tú"
			await decir(x, habla, ops.is_empty() or k < t.size() - 1)
			if get("cortado") == true: abierto = false; return
		if ops:
			var lista := []
			for o in ops: lista.append({"t": titulo(o)})
			var cual := await elige(lista, ops)
			if cual < 0: abierto = false; return                # se ha guardado el móvil a media conversación
			var o: Dictionary = ops[cual]
			if not await _efectos(o.get("hacer", []), o.get("gesto", "")): break
			n = o.get("ir", "")
			if o.has("clave"): gastadas[o.clave] = true
			if o.has("va"):                                  # sigue en otra ficha
				f = Catalogo.ficha("dialogo", o.va)
				for e in f.inicio:
					if Narrativa.cumple(e.get("si", [])): n = e.ir; break
				continue
		if not await _efectos(nodo.get("hacer", [])): break
		if n == "": n = nodo.get("ir", "")
	visible = false
	abierto = false

func elige(lista: Array, _ops: Array) -> int:
	var m := Menu.new(); m.ops = lista; var tam := m.medida(); m.free()
	return await Menu.abrir(get_parent(), lista, Vector2(314 - tam.x, 110 - tam.y), {"cancelable": false}).esperar()

static func titulo(o: Dictionary) -> String:
	## Lo que abre tu ficha se ve, sin números: «[Percepción] …»
	var t := Narrativa.texto(o.t)
	return "[%s] %s" % [RASGOS.get(o.rasgo[0], str(o.rasgo[0]).capitalize()), t] if o.has("rasgo") else t

func _prueba(p: Dictionary) -> String:
	var per := Partida.personaje
	var dif: int = Ficha.modulo(per).voluntad(per, Tiempo.minuto) if p.contra is String else int(p.contra)
	var dados := 0
	if p.reserva is Array: for a in p.reserva: dados += int(per.atributos.get(a, 0))      # cuenta tu ficha
	else: dados = int(p.reserva)
	var r := Reglas.tirada(dados, dif)
	return p.si_vence if r.exitos >= int(p.get("exitos", 1)) else p.si_no

func _efectos(lista: Array, propio := "") -> bool:
	## false = la conversación se corta aquí (muerte o viaje). Lo que hacen las manos se ve: primero llegan y luego pasa.
	var g := Gestos.para(objeto, lista, propio) if objeto else ""
	if g == "": return await _aplica(lista)
	visible = false; var ac := await Juego.i.gesto(g, objeto); var suena: String = {"comer": "mordisco", "beber": "trago", "soplar": "soplo", "sentar": "muelle", "tumbar": "muelle"}.get(g, "")
	if suena: Sonido.suena(suena, -14)
	if ac and ac.f.get("para", 0) > 0.25: await get_tree().create_timer(float(ac.f.para)).timeout
	var r := await _aplica(lista); Juego.i.deja_gesto(ac); return r

func _aplica(lista: Array) -> bool:
	for e in lista:
		if e.has("dormir") or e.has("pasar") or e.has("viaja") or e.has("ascensor") or e.has("muere") or e.has("guardar"):
			visible = false
			if not await Juego.i.efecto(e): return false
		else: Narrativa.aplicar([e])
	return true

func decir(t: String, quien := "", esperar := true) -> void:
	var todas := Tema.lineas(t, 284)
	for p in range(0, todas.size(), 4):
		_lin = todas.slice(p, p + 4); _quien = quien; _vis = 0.0; _total = 0
		for l in _lin: _total += l.length()
		visible = true; _esperando = true
		var ultima := p + 4 >= todas.size()
		if esperar or not ultima: await _sigue
		else:
			while _vis < _total: await get_tree().process_frame
		_esperando = false

func _process(d: float) -> void:
	if not visible: return
	if _vis < _total:
		_vis += d * VEL[Ajustes.valores.texto]
		if int(_vis) / 3 != _blip: _blip = int(_vis) / 3; Sonido.suena("voz", -26, 0.8 if _quien == "" else 1.15)
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not visible or not _esperando: return
	if (e.is_action_pressed("actuar") or e.is_action_pressed("atras")) and not e.is_echo():
		get_viewport().set_input_as_handled()
		if _vis < _total: _vis = _total
		else: _sigue.emit()

func _draw() -> void:
	draw_style_box(Tema.marco(), Rect2(Vector2.ZERO, size))
	if _quien != "":
		var w := Tema.ancho(_quien) + 16
		draw_style_box(Tema.marco(), Rect2(8, -12, w, 19)); Tema.escribe(self, _quien, Vector2(16, -9), Tema.ORO)
	var quedan := int(_vis)
	for n in _lin.size():
		if quedan <= 0: break
		Tema.escribe(self, _lin[n].substr(0, quedan), Vector2(12, 6 + n * 13), Tema.CLARO)
		quedan -= _lin[n].length()
	if _esperando and _vis >= _total and fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.5:
		Tema.escribe(self, "▼", Vector2(size.x - 18, size.y - 17), Tema.SANGRE)
