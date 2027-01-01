class_name Informe
## Cuando algo sale raro, F8 guarda en un solo archivo lo que hace falta para entenderlo: la imagen, la partida y lo que anotó el juego.
const CARPETA := "user://informes"
const MAXIMO := 20               # los más viejos se borran

static func guardar(imagen: Image) -> String:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var hay := Array(DirAccess.get_files_at(CARPETA)).filter(func(f: String) -> bool: return f.begins_with("informe-") and f.ends_with(".zip")); hay.sort()
	while hay.size() >= MAXIMO: DirAccess.remove_absolute(CARPETA + "/" + hay.pop_front())
	var ruta := "%s/informe-%s.zip" % [CARPETA, Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")]
	var z := ZIPPacker.new()
	if z.open(ruta) != OK: return ""
	var partes := {"informe.txt": _texto().to_utf8_buffer()}
	if imagen and not imagen.is_empty(): partes["pantalla.png"] = imagen.save_png_to_buffer()
	for f in ["auto.wod"]: if FileAccess.file_exists(Guardado.carpeta + "/" + f): partes[f] = FileAccess.get_file_as_bytes(Guardado.carpeta + "/" + f)
	if FileAccess.file_exists("user://logs/godot.log"): partes["registro.txt"] = FileAccess.get_file_as_bytes("user://logs/godot.log")
	for n in partes: z.start_file(n); z.write_file(partes[n]); z.close_file()
	z.close(); return ruta

static func _texto() -> String:
	var l := ["Versión " + str(ProjectSettings.get_setting("application/config/version")), "Sistema %s, gráfica %s" % [OS.get_name(), RenderingServer.get_video_adapter_name()], "Imágenes por segundo: %d" % Engine.get_frames_per_second(), "Opciones: " + JSON.stringify(Ajustes.valores)]
	if Partida.en_juego:
		var p := Partida.personaje; l.append("Momento: %s, %s" % [Tiempo.fecha_larga(), Tiempo.hora_texto()]); l.append("Sitio: %s, casilla %s, mirando a %s" % [p.lugar, p.casilla, p.mira]); l.append("Destino del móvil: %s" % [p.get("destino", [])])
		if Juego.i.vista: for id in Juego.i.vista.vecinos: var v: Actor = Juego.i.vista.vecinos[id]; l.append("  %s (%s) en %s, %s" % [id, v.nombre, v.casilla, v.bloque.get("hace", "")])
	return "\n".join(l) + "\n"
