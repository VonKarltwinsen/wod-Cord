extends Node
## Estado de la partida. El MUNDO y el PERSONAJE van separados: se puede cambiar de personaje sin perder el mundo.
## Solo se guarda lo que ha cambiado; lo demás sale del contenido o de la semilla.
var mundo := {}
var personaje := {}
var en_juego := false
var azar := RandomNumberGenerator.new()

func nueva(ficha: Dictionary, semilla := 0) -> void:
	azar.seed = semilla if semilla else randi()
	mundo = {"minuto": Tiempo.de_fecha("2027-01-01", "07:10"), "semilla": azar.seed, "hechos": {}, "agenda": [], "personas": {}, "relaciones": {}, "memoria": {}, "cola": [], "jugado": 0.0}
	personaje = ficha
	Tiempo.sembrar_agenda()
	en_juego = true

func hecho(k: String, por_defecto: Variant = null) -> Variant:
	return mundo.get("hechos", {}).get(k, por_defecto)

func poner_hecho(k: String, v: Variant = true) -> void:
	if v == null: mundo.hechos.erase(k)
	else: mundo.hechos[k] = v
	Avisos.hecho_cambiado.emit(k)

func _process(d: float) -> void:
	if en_juego: mundo.jugado = float(mundo.jugado) + d

func exportar() -> Dictionary:
	# los enteros de 64 bits van como texto: JSON los redondearía
	var m := mundo.duplicate(true)
	m.semilla = str(mundo.semilla)
	m.azar = str(azar.state)
	return {"mundo": m, "personaje": personaje.duplicate(true)}

func importar(d: Dictionary) -> PackedStringArray:
	mundo = _enteros(d.mundo)
	personaje = _enteros(d.personaje)
	mundo.jugado = float(mundo.jugado)
	mundo.semilla = str(mundo.semilla).to_int()
	azar.seed = mundo.semilla
	azar.state = str(mundo.azar).to_int()
	mundo.erase("azar")
	var arreglos := revisar()
	en_juego = true
	return arreglos

func _enteros(v: Variant) -> Variant:
	# JSON devuelve todos los números con decimales; se recuperan los enteros
	if v is float and v == floorf(v) and absf(v) < 1e15: return int(v)
	if v is Array: return v.map(_enteros)
	if v is Dictionary:
		var r := {}
		for k in v: r[k] = _enteros(v[k])
		return r
	return v

func revisar() -> PackedStringArray:
	## Revisión al cargar: corrige lo imposible y lo anota, en vez de dejar la partida rota.
	var r: PackedStringArray = []
	var agenda := []
	for a in mundo.get("agenda", []):
		var d: Dictionary = a[2] if a.size() > 2 else {}
		if (a[1] in Conducta.ASUNTOS and (not d.has("id") or Catalogo.hay("persona", d.id))) or Catalogo.hay("suceso", a[1]): agenda.append([int(a[0]), a[1], d])
		else: r.append("suceso desconocido «%s», retirado" % a[1])
	mundo.agenda = agenda
	for id in mundo.get("personas", {}).keys():
		if not Catalogo.hay("persona", id):
			mundo.personas.erase(id); r.append("persona desconocida «%s», retirada" % id)
	for id in mundo.get("memoria", {}).keys():
		if not Catalogo.hay("persona", id): mundo.memoria.erase(id); r.append("recuerdos de «%s», que ya no existe" % id)
	mundo.cola = mundo.get("cola", []).filter(func(a: Dictionary) -> bool: return Catalogo.hay("persona", a.de) and Catalogo.hay("dialogo", a.escena))
	if not Catalogo.hay("mapa", str(personaje.get("lugar", ""))):
		r.append("lugar desconocido «%s»: vuelves a casa" % personaje.get("lugar", "")); personaje.lugar = "piso"; personaje.casilla = null
	for p in Ficha.problemas(personaje): r.append("ficha: " + p)
	for x in r: push_warning("Partida reparada: " + x)
	return r
