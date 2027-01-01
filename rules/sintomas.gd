class_name Sintomas
## Lo que uno nota de su propio cuerpo. Quien juega no ve cuánta sangre le queda ni cuánto aguanta: ve esto, como lo vería en el espejo.
const SANGRA := [0.002, 0.03, 0.09, 0.2]       # puntos por minuto desde los que cada nivel

static func reglas() -> Dictionary: return Catalogo.ficha("reglas", "sintomas")

static func de(f: Dictionary) -> Array:
	## [[id, nivel de 1 a 4]…], en el orden de siempre. Vacío si no te pasa nada.
	var r := []
	if not f.has("salud") or not f.get("vivo", true): return r
	var q: Array = Salud.criatura(f).get("sintomas", reglas().orden)
	for k: String in reglas().orden: var n := nivel(f, k); if n > 0 and k in q: r.append([k, n])
	return r

static func nivel(f: Dictionary, que: String) -> int:
	match que:
		"sangra": var s := float(Salud.de(f).get("sangra", 0.0)); return SANGRA.filter(func(x: float) -> bool: return s >= x).size()
		"palidez": return {0: 0, 2: 1, 3: 2, 5: 3, 7: 4}[Salud.sin_sangre(f)]
		"golpes": var h := Salud.heridas(f); return 0 if h < 2 else 1 if h < 4 else 2 if h < 5 else 3 if h < 6 else 4
	return 0

static func nombre(s: Array) -> String: return reglas()[s[0]].nombres[int(s[1]) - 1]
static func dice(s: Array) -> String: return reglas()[s[0]].dice[int(s[1]) - 1]
static func icono(s: Array) -> int: return int(reglas()[s[0]].icono)
