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

func _ready() -> void:
	recargar()

func recargar() -> void:
	errores.clear()
	for tipo in CARPETAS:
		fichas[tipo] = {}
		for ruta in _archivos(CARPETAS[tipo]):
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
	return fichas.get(tipo, {}).has(id)

func ficha(tipo: String, id: String) -> Dictionary:
	if not hay(tipo, id):
		push_error("No existe %s «%s»" % [tipo, id]); return {}
	return fichas[tipo][id]

func todas(tipo: String) -> Dictionary:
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
