extends ModuloCriatura
## Humano: hambre y sueño. Se calculan desde la última vez que comió o durmió; no gastan proceso ni crecen en el guardado.

func nivel(f: Dictionary, necesidad: String, minuto: int) -> int:
	var d: Array = Catalogo.ficha("criatura", "humano").necesidades[necesidad].horas
	var h := (minuto - int(f.necesidades.get(necesidad, minuto))) / 60.0
	return 2 if h >= d[1] else (1 if h >= d[0] else 0)

func estados(f: Dictionary, minuto: int) -> Array:
	var r := []
	var n: Dictionary = Catalogo.ficha("criatura", "humano").necesidades
	for k in n: r.append(n[k].frases[nivel(f, k, minuto)])
	return r

func puede_correr(f: Dictionary, minuto: int) -> bool:
	return nivel(f, "dormir", minuto) < 2

func voluntad(f: Dictionary, minuto: int) -> int:
	return maxi(int(f.voluntad) - (1 if nivel(f, "comer", minuto) == 2 else 0) - (1 if nivel(f, "dormir", minuto) == 2 else 0), 1)
