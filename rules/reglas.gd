class_name Reglas
## Tiradas Storyteller: reservas de dados de diez. El resultado nunca se enseña con números; queda en el registro.
## SIN VERIFICAR con el manual V20 hasta que lleguen los PDF (ver docs/RULESET_MATRIX.md).

static func tirada(reserva: int, dificultad: int, perfil := "v20", azar: RandomNumberGenerator = null) -> Dictionary:
	var p: Dictionary = Catalogo.ficha("reglas", perfil)
	if azar == null: azar = Partida.azar
	var dados := []
	for i in maxi(reserva, 1): dados.append(azar.randi_range(1, 10))
	var r := evaluar(dados, dificultad, p)
	print_verbose("Tirada %s contra %d: %s" % [dados, dificultad, r])
	return r

static func evaluar(dados: Array, dificultad: int, p: Dictionary) -> Dictionary:
	var ex := 0
	var unos := 0
	for d in dados:
		if d >= clampi(dificultad, 2, 10): ex += 1
		elif d == 1: unos += 1
	var neto := maxi(ex - (unos if p.unos_restan else 0), 0)
	return {"exitos": neto, "pifia": ex == 0 and unos > 0}
