extends "res://tests/pruebas.gd"
## Repaso a fondo de los barrios nuevos: cada fachada, cada negocio y la rutina de toda su gente. Tarda: antes de cada entrega.
## godot --headless --path . res://tests/barrios.tscn -- sur norte        (sin nada, todos)
func _ready() -> void:
	Guardado.carpeta = "user://pruebas_barrios%d" % OS.get_process_id(); _nueva(); var dibujos: Dictionary = Catalogo.leer_json("res://art/casillas.json"); var pide := OS.get_cmdline_user_args()
	for z: Ciudad.Zona in Ciudad.zonas():
		if z.mapa in ["", "manzana"] or (pide and not z.mapa in pide): continue
		var t := Time.get_ticks_msec(); var antes := fallos; _un_mapa(z.mapa, dibujos); ok(Catalogo.gente_de.has(z.mapa), z.mapa + ": sin gente")
		for id in Catalogo.gente(z.mapa): _una_persona(id)
		_mapas_leidos.clear(); _tramos.clear(); MapaDatos.soltar(["manzana"]); print("%-20s %s  (%d ms)" % [z.mapa, "bien" if fallos == antes else "MAL", Time.get_ticks_msec() - t])
	_limpia(); print("BARRIOS: %d comprobaciones, %d fallos" % [hechas, fallos]); get_tree().quit(1 if fallos else 0)
