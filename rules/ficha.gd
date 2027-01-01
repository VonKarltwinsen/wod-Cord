class_name Ficha
## Ficha de persona. El jugador y todos los vecinos usan exactamente la misma.
const ATRIBUTOS := ["fuerza", "destreza", "resistencia", "carisma", "manipulacion", "apariencia", "percepcion", "inteligencia", "astucia"]

static func crear(id: String, nombre: String, arquetipo: String, aspecto: Dictionary, minuto: int) -> Dictionary:
	var a: Dictionary = Catalogo.ficha("arquetipo", arquetipo)
	var at := {}
	for k in ATRIBUTOS: at[k] = int(a.atributos[k])
	return {"id": id, "nombre": nombre, "criatura": "humano", "arquetipo": arquetipo, "aspecto": aspecto, "atributos": at, "voluntad": int(a.voluntad),
		"necesidades": {"comer": minuto - 600, "dormir": minuto}, "vivo": true, "lugar": "piso", "casa": "piso", "sabe": {"nombre:toni": true}, "casilla": null, "mira": "abajo", "diario": []}

static func modulo(f: Dictionary) -> ModuloCriatura:
	return ModuloCriatura.de(f.criatura)

static func problemas(f: Dictionary) -> PackedStringArray:
	var r: PackedStringArray = []
	for k in ["id", "nombre", "criatura", "atributos", "voluntad", "aspecto"]:
		if not f.has(k): r.append("falta «%s»" % k)
	if f.has("criatura") and not Catalogo.hay("criatura", f.criatura): r.append("criatura desconocida «%s»" % f.criatura)
	for a in ATRIBUTOS:
		var v := int(f.get("atributos", {}).get(a, 0))
		if v < 1 or v > 5: r.append("%s fuera de rango (%d)" % [a, v])
	return r
