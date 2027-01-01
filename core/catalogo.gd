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
var por_leer := {}        # tipo -> id -> ruta
var _cerrojo := Mutex.new()

func _ready() -> void:
	recargar()

func recargar() -> void:
	errores.clear()
	for tipo in CARPETAS:
		fichas[tipo] = {}; por_leer[tipo] = {}
		for ruta in _archivos(CARPETAS[tipo]):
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
	return fichas.get(tipo, {}).has(id) or por_leer.get(tipo, {}).has(id)

func ficha(tipo: String, id: String) -> Dictionary:
	if not hay(tipo, id):
		push_error("No existe %s «%s»" % [tipo, id]); return {}
	if not por_leer[tipo].has(id): return fichas[tipo][id]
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
	## Las que están en memoria: los mapas de otros barrios, solo si se han leído.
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
