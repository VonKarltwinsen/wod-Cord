extends Node
## Guardado seguro: se escribe aparte, se comprueba y solo entonces sustituye al anterior.
## Formato: 1.ª línea cabecera JSON (versión, firma, resumen); 2.ª línea datos JSON.
const VERSION := 2
const COPIAS := 3
var carpeta := "user://partidas"
var ultimo_error := ""
## versión antigua -> función que convierte los datos a la siguiente
var conversores := {1: _de_1_a_2}

func _de_1_a_2(d: Dictionary) -> Dictionary:
	## 0.3.0: memoria de la gente, lo que sabe el personaje y datos en la agenda.
	d.mundo.memoria = {}; d.mundo.cola = []
	var m := int(d.mundo.minuto)
	d.mundo.agenda = d.mundo.agenda.map(func(a: Array) -> Array: return [a[0], a[1], {}]) + [[m + 600, "@roce", {}], [m + 7 * 1440, "@limpia", {}]]
	d.mundo.agenda.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	d.personaje.casa = "piso"; d.personaje.sabe = {"nombre:toni": true}
	return d

func ruta(ranura: String) -> String:
	return "%s/%s.wod" % [carpeta, ranura]

func guardar(ranura: String) -> bool:
	DirAccess.make_dir_recursive_absolute(carpeta)
	var datos := JSON.stringify(Partida.exportar())
	var cab := JSON.stringify({"version": VERSION, "firma": datos.sha256_text(), "nombre": Partida.personaje.nombre, "fecha": Tiempo.minuto,
		"lugar": Catalogo.ficha("mapa", Partida.personaje.lugar).nombre, "jugado": int(Partida.mundo.jugado), "escrito": Time.get_unix_time_from_system()})
	var r := ruta(ranura)
	var f := FileAccess.open(r + ".tmp", FileAccess.WRITE)
	if f == null: return _fallo("no se puede escribir en la carpeta de partidas")
	f.store_string(cab + "\n" + datos)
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
	for i in COPIAS + 1:
		var r := ruta(ranura) + ("" if i == 0 else ".%d" % i)
		if not FileAccess.file_exists(r): continue
		var d := _leer(r)
		if d.is_empty(): continue
		return {"ok": true, "copia": i, "arreglos": Partida.importar(d.datos)}
	return {"ok": false}

func cabecera(ranura: String) -> Dictionary:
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
