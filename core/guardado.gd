extends Node
## Guardado seguro: se escribe aparte, se comprueba y solo entonces sustituye al anterior.
## Formato: 1.ª línea cabecera JSON (versión, firma, resumen); 2.ª línea datos JSON.
const VERSION := 3
const COPIAS := 3
var carpeta := "user://partidas"
var ultimo_error := ""
## versión antigua -> función que convierte los datos a la siguiente
var conversores := {1: _a_la_2, 2: _a_la_3}

static func _a_la_2(d: Dictionary) -> Dictionary:
	## La manzana y el portal se giraron (norte arriba): las posiciones de antes ya no valen; apareces en la entrada.
	if d.personaje.get("lugar", "") in ["manzana", "portal", "azotea"]: d.personaje.casilla = null
	return d

static func _a_la_3(d: Dictionary) -> Dictionary:
	## La ropa pasa de ser un dibujo a ser prendas, con sus bolsillos y lo de todos los días dentro.
	d.personaje.cosas = Objetos.de_partida(d.personaje.get("aspecto", {})); d.mundo.cosas = {}
	return d

func ruta(ranura: String) -> String:
	return "%s/%s.wod" % [carpeta, ranura]

var _tarea := -1
var _bien := true

func guardar(ranura: String, de_fondo := false) -> bool:
	## De fondo: se hace una foto de la partida al momento y se escribe en otro hilo, sin parar el juego. Si falla, avisa después.
	if Partida.suelta: return true
	esperar()
	DirAccess.make_dir_recursive_absolute(carpeta)
	var cab := {"version": VERSION, "nombre": Partida.personaje.nombre, "fecha": Tiempo.minuto,
		"lugar": Catalogo.ficha("mapa", Partida.personaje.lugar).nombre, "jugado": int(Partida.mundo.jugado), "escrito": Time.get_unix_time_from_system()}
	var d := Partida.exportar()
	if not de_fondo: return _escribir(ruta(ranura), d, cab)
	_tarea = WorkerThreadPool.add_task(func() -> void: _bien = _escribir(ruta(ranura), d, cab))
	return true

func esperar() -> void:
	## Nadie lee ni escribe mientras haya un guardado a medias.
	if _tarea < 0: return
	WorkerThreadPool.wait_for_task_completion(_tarea); _tarea = -1
	if not _bien: Avisos.nota.emit("ERROR al autoguardar: " + ultimo_error)

func _process(_d: float) -> void:
	if _tarea >= 0 and WorkerThreadPool.is_task_completed(_tarea): esperar()

func _exit_tree() -> void: esperar()

func _escribir(r: String, d: Dictionary, cab: Dictionary) -> bool:
	if not d.mundo.vida.is_empty(): d.mundo.vida = Trato.empaquetar(d.mundo.vida)
	var datos := JSON.stringify(d)
	cab["firma"] = datos.sha256_text()
	var f := FileAccess.open(r + ".tmp", FileAccess.WRITE)
	if f == null: return _fallo("no se puede escribir en la carpeta de partidas")
	f.store_string(JSON.stringify(cab) + "\n" + datos)
	f.flush()
	if f.get_error() != OK: return _fallo("disco lleno o protegido")
	f.close()
	if _leer(r + ".tmp").is_empty(): return _fallo("la copia escrita no es correcta")
	for i in range(COPIAS, 0, -1):
		var de := r if i == 1 else "%s.%d" % [r, i - 1]
		if FileAccess.file_exists(de):
			if FileAccess.file_exists("%s.%d" % [r, i]): DirAccess.remove_absolute("%s.%d" % [r, i])
			DirAccess.rename_absolute(de, "%s.%d" % [r, i])
	if DirAccess.rename_absolute(r + ".tmp", r) != OK: return _fallo("no se pudo completar el guardado")
	return true

func cargar(ranura: String) -> Dictionary:
	## Devuelve {ok, copia, arreglos}. Si el archivo está dañado, prueba las copias de la más nueva a la más vieja.
	esperar()
	for i in COPIAS + 1:
		var r := ruta(ranura) + ("" if i == 0 else ".%d" % i)
		if not FileAccess.file_exists(r): continue
		var d := _leer(r)
		if d.is_empty(): continue
		return {"ok": true, "copia": i, "arreglos": Partida.importar(d.datos)}
	return {"ok": false}

func cabecera(ranura: String) -> Dictionary:
	esperar()
	for i in COPIAS + 1:
		var r := ruta(ranura) + ("" if i == 0 else ".%d" % i)
		if FileAccess.file_exists(r):
			var d := _leer(r)
			if not d.is_empty(): return d.cabecera
	return {}

func ultima() -> String:
	var mejor := ""
	var t := -1.0
	for s in ["auto", "1", "2", "3"]:
		var c := cabecera(s)
		if not c.is_empty() and float(c.escrito) > t: t = c.escrito; mejor = s
	return mejor

func _leer(r: String) -> Dictionary:
	var t := FileAccess.get_file_as_string(r)
	var corte := t.find("\n")
	if corte < 0: push_warning("Partida dañada: " + r); return {}
	var j := JSON.new()
	if j.parse(t.substr(0, corte)) != OK or not (j.data is Dictionary): push_warning("Cabecera dañada: " + r); return {}
	var cab: Dictionary = j.data
	var cuerpo := t.substr(corte + 1)
	if cuerpo.sha256_text() != cab.get("firma", ""): push_warning("La firma no coincide: " + r); return {}
	if int(cab.version) > VERSION: push_warning("Partida de una versión más nueva: " + r); return {}
	if j.parse(cuerpo) != OK: return {}
	var datos: Dictionary = j.data
	for v in range(int(cab.version), VERSION):
		if not conversores.has(v): push_error("Falta el conversor de la versión %d" % v); return {}
		datos = conversores[v].call(datos)
	return {"cabecera": cab, "datos": datos}

func _fallo(t: String) -> bool:
	ultimo_error = t
	push_error("Guardado: " + t)
	return false
