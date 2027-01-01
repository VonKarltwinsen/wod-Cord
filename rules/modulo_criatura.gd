class_name ModuloCriatura
## Enchufe común de las criaturas. Cada una vive en splats/<id>/modulo.gd y responde a estas preguntas.
## El resto del juego nunca pregunta «¿qué criatura eres?».
static var _hechos := {}

static func de(id: String) -> ModuloCriatura:
	if not _hechos.has(id): _hechos[id] = load("res://splats/%s/modulo.gd" % id).new()
	return _hechos[id]

func estados(_f: Dictionary, _minuto: int) -> Array: return []          ## frases para la pantalla de estado
func nivel(_f: Dictionary, _necesidad: String, _minuto: int) -> int: return 0   ## 0 bien, 1 regular, 2 mal
func puede_correr(_f: Dictionary, _minuto: int) -> bool: return true
func sopesar(_f: Dictionary, _hecho: String, opciones: Dictionary) -> Dictionary: return opciones   ## lo que su naturaleza añade o quita a cada reacción (claves: las decisiones de Trato)
func voluntad(f: Dictionary, _minuto: int) -> int: return int(f.voluntad)
func satisfacer(f: Dictionary, necesidad: String, minuto: int) -> void: f.necesidades[necesidad] = minuto
