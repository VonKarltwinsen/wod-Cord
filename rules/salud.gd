class_name Salud
## Golpes que lleva encima una persona. No hay contadores: se cura sola según el tiempo que ha pasado.
## SIN VERIFICAR con el manual: siete niveles y un nivel cada doce horas son una aproximación.
const TOPE := 7
const SUELO := 6             # con este daño no se puede seguir en pie
const CURA := 720            # minutos por nivel

static func nivel(d: Variant, minuto: int) -> int:
	return clampi(int(d[0]) - (minuto - int(d[1])) / CURA, 0, TOPE) if d is Array else 0

static func golpear(d: Variant, n: int, minuto: int) -> Array:
	return [clampi(nivel(d, minuto) + n, 0, TOPE), minuto]
