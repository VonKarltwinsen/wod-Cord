extends Node
## Catálogo: carga todas las fichas de contenido (JSON) y las valida por su identificador.
const CARPETAS := {
	"persona": "res://content/personas", "dialogo": "res://content/dialogos", "suceso": "res://content/sucesos",
	"criatura": "res://content/criaturas", "reglas": "res://content/reglas", "arquetipo": "res://content/arquetipos", "mapa": "res://maps", "calendario": "res://content/calendario",
	"pelea": "res://content/pelea", "arma": "res://content/armas", "duelista": "res://content/duelistas",
	"charla": "res://content/charlas", "hebra": "res://content/hebras", "mensaje": "res://content/mensajes",
	"objeto": "res://content/objetos", "mueble": "res://content/muebles", "circuito": "res://content/circuitos",
	"gesto": "res://content/gestos", "uso": "res://content/usos"}
var fichas := {}          # tipo -> id -> ficha
var errores: PackedStringArray = []
const A_DEMANDA := "res://maps/zonas/"      # los mapas de cada barrio pesan: se leen al ir a ellos y se sueltan al alejarse
const POR_LINEAS := "res://content/personas/zonas/"      # la gente de cada barrio: una ficha por línea, que se guarda en crudo y se lee al mirarla
const A_MANO := 1500              # fichas de gente que se tienen leídas; con el doble, se olvidan las que hace más que nadie mira
var crudas := {}          # id de persona -> su línea
var gente_de := {}        # mapa -> ids de su gente
var _leidas := {}         # las miradas hace poco…
var _viejas := {}         # … y las de antes
var por_leer := {}        # tipo -> id -> ruta
var _cerrojo := Mutex.new()

func _ready() -> void:
	recargar()

func _apuntar_gente(ruta: String) -> void:
	var l: PackedStringArray = []
	for x in FileAccess.get_file_as_string(ruta).split("\n", false):
		if not x.begins_with("{\"id\":\""): continue
		var id := x.get_slice("\"", 3)
		if crudas.has(id): errores.append("%s: identificador repetido «%s»" % [ruta, id]); continue
		crudas[id] = x.trim_suffix(",").to_utf8_buffer(); l.append(id)
	gente_de[ruta.get_file().get_basename()] = l

func _cruda(id: String) -> Dictionary:
	## La misma persona da siempre el mismo objeto mientras alguien la siga mirando.
	_cerrojo.lock(); var f: Variant = _leidas.get(id)
	if f == null:
		f = _viejas.get(id)
		if f == null: f = JSON.parse_string((crudas[id] as PackedByteArray).get_string_from_utf8())
		if _leidas.size() >= A_MANO: _viejas = _leidas; _leidas = {}
		_leidas[id] = f
	_cerrojo.unlock(); return f

func ids(tipo: String) -> Array:
	## Todas, también las que no están leídas.
	return fichas[tipo].keys() + (crudas.keys() if tipo == "persona" else por_leer[tipo].keys().filter(func(k: String) -> bool: return not fichas[tipo].has(k)))

func recargar() -> void:
	errores.clear(); crudas.clear(); gente_de.clear(); _leidas.clear(); _viejas.clear()
	for tipo in CARPETAS:
		fichas[tipo] = {}; por_leer[tipo] = {}
		for ruta in _archivos(CARPETAS[tipo]):
			if ruta.begins_with(POR_LINEAS): _apuntar_gente(ruta); continue
			if ruta.begins_with(A_DEMANDA): por_leer[tipo][ruta.get_file().get_basename()] = ruta; continue
			var leido: Variant = leer_json(ruta)
			for f in (leido if leido is Array else [leido]):
				registrar(tipo, f, ruta)
	for e in errores:
		push_error(e)

func registrar(tipo: String, f: Variant, origen := "?") -> bool:
	if not (f is Dictionary) or str(f.get("id", "")) == "":
		errores.append("%s: falta el identificador" % origen); return false
	if fichas[tipo].has(f.id):
		errores.append("%s: identificador repetido «%s»" % [origen, f.id]); return false
	fichas[tipo][f.id] = f
	return true

func hay(tipo: String, id: String) -> bool:
	return fichas.get(tipo, {}).has(id) or por_leer.get(tipo, {}).has(id) or (tipo == "persona" and crudas.has(id))

func ficha(tipo: String, id: String) -> Dictionary:
	if not hay(tipo, id):
		push_error("No existe %s «%s»" % [tipo, id]); return {}
	if not por_leer[tipo].has(id): return _cruda(id) if tipo == "persona" and not fichas[tipo].has(id) else fichas[tipo][id]
	_cerrojo.lock(); var f: Variant = fichas[tipo].get(id); _cerrojo.unlock()
	if f != null: return f
	f = leer_json(por_leer[tipo][id])                     # fuera del cerrojo: tarda, y quien pida otra cosa no tiene por qué esperar
	if not f is Dictionary: push_error("No se puede leer %s «%s»" % [tipo, id]); return {}
	_cerrojo.lock(); f = fichas[tipo].get_or_add(id, f); _cerrojo.unlock()
	return f

func leida(tipo: String, id: String) -> bool: return fichas[tipo].has(id)

func soltar(tipo: String, id: String) -> void:
	if por_leer[tipo].has(id): _cerrojo.lock(); fichas[tipo].erase(id); _cerrojo.unlock()

func todas(tipo: String) -> Dictionary:
	## Las que están en memoria: los mapas de otros barrios, solo si se han leído, y la gente de los barrios no. Para todas, ids().
	return fichas[tipo]

func leer_json(ruta: String) -> Variant:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(ruta)) != OK:
		errores.append("%s, línea %d: %s" % [ruta, j.get_error_line(), j.get_error_message()]); return null
	return j.data

func _archivos(carpeta: String) -> PackedStringArray:
	var r: PackedStringArray = []
	for f in DirAccess.get_files_at(carpeta):
		if f.ends_with(".json"): r.append(carpeta + "/" + f)
	for d in DirAccess.get_directories_at(carpeta):
		r.append_array(_archivos(carpeta + "/" + d))
	r.sort()
	return r
