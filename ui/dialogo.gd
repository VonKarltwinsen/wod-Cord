class_name Dialogo
extends Control
## Caja de texto. Lee las fichas de diálogo nodo a nodo: condiciones, pruebas, efectos y opciones.
signal _sigue
const VEL := [28.0, 55.0, 400.0]
var _lin: PackedStringArray = []
var _quien := ""
var _vis := 0.0
var _total := 0
var _esperando := false
var _blip := 0
var abierto := false

func _ready() -> void:
	visible = false; position = Vector2(6, 112); size = Vector2(308, 62)

func hablar(id: String) -> void:
	var f: Dictionary = Catalogo.ficha("dialogo", id)
	if f.is_empty(): return
	abierto = true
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
			if Narrativa.cumple(o.get("si", [])): ops.append(o)
		var t: Array = nodo.get("t", [])
		for k in t.size():
			await decir(Narrativa.texto(t[k]), Narrativa.texto(nodo.get("quien", f.get("quien", ""))), ops.is_empty() or k < t.size() - 1)
		if ops:
			var lista := []
			for o in ops: lista.append({"t": Narrativa.texto(o.t)})
			var m := Menu.new(); m.ops = lista
			var tam := m.medida(); m.free()
			var menu := Menu.abrir(get_parent(), lista, Vector2(314 - tam.x, 110 - tam.y), {"cancelable": false})
			var o: Dictionary = ops[await menu.esperar()]
			if not await _efectos(o.get("hacer", [])): break
			n = o.get("ir", "")
		if not await _efectos(nodo.get("hacer", [])): break
		if n == "": n = nodo.get("ir", "")
	visible = false
	abierto = false

func _prueba(p: Dictionary) -> String:
	var per := Partida.personaje
	var dif := 6
	if p.contra is String and p.contra == "otro": dif = clampi(3 + int(Memoria.peso(Memoria.peor(Narrativa.otro, per.id)) / 2.0) + Poblacion.caracter(Narrativa.otro, "rencor") / 2 if not Memoria.peor(Narrativa.otro, per.id).is_empty() else 4, 3, 9)
	elif p.contra is String: dif = Ficha.modulo(per).voluntad(per, Tiempo.minuto)
	else: dif = int(p.contra)
	var dados := 0
	if p.reserva is Array: for a in p.reserva: dados += int(per.atributos[a])      # lo que cuenta es tu ficha
	else: dados = int(p.reserva)
	var r := Reglas.tirada(dados, dif)
	return p.si_vence if r.exitos >= int(p.get("exitos", 1)) else p.si_no

func _efectos(lista: Array) -> bool:
	## false = la conversación se corta aquí (muerte o viaje)
	for e in lista:
		if e.has("dormir") or e.has("pasar") or e.has("viaja") or e.has("ascensor") or e.has("muere") or e.has("pelea") or e.has("guardar"):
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
