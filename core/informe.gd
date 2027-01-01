class_name Informe
## Cuando algo sale raro, F8 guarda en un solo archivo lo que hace falta para entenderlo: la imagen, la partida y lo que anotó el juego.
const CARPETA := "user://informes"
const MUESTRAS := 60             # una cada cinco minutos: las últimas cinco horas de la sesión
static var _huellas: Array[String] = []
static var _ritmo := [0, 0.0, 0.0, 0]
const MAXIMO := 20               # los más viejos se borran

static func guardar(imagen: Image) -> String:
	DirAccess.make_dir_recursive_absolute(CARPETA); Guardado.esperar()      # el autoguardado va de fondo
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

static func memoria() -> Dictionary:
	## Lo que ocupa el juego ahora mismo. Las cuentas de objetos y de la gráfica valen en cualquier sistema; los megas de memoria, solo en Linux.
	var r := {"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "recursos": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "nodos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "sueltos": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"imagenes_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1), "mallas_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, 0.1), "libre_mb": int(OS.get_memory_info().available / 1048576)}
	if OS.is_debug_build(): r["vivo_mb"] = snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)      # lo que de verdad está en uso: si esto no sube, lo demás es memoria ya soltada que el sistema no ha recogido
	var f := FileAccess.open("/proc/self/status", FileAccess.READ) if OS.get_name() == "Linux" else null
	if f:
		for _n in 80:
			var l := f.get_line()
			if l.begins_with("VmRSS:"): r["juego_mb"] = snappedf(l.to_int() / 1024.0, 0.1); break
	return r

static func cuadro(d: float) -> void:
	## Lo llama el juego en cada imagen: cuántas, cuánto han tardado y cuántas no llegaron a 45 por segundo.
	if d > 1.0: return                                         # la ventana estaba parada
	_ritmo[0] += 1; _ritmo[1] += d; _ritmo[2] = maxf(_ritmo[2], d); _ritmo[3] += 1 if d > 1.0 / 44.0 else 0

static func ritmo() -> Dictionary:
	return {"media": snappedf(_ritmo[0] / maxf(_ritmo[1], 0.001), 0.1), "peor_ms": snappedf(_ritmo[2] * 1000, 0.1), "lentas_por_ciento": snappedf(100.0 * _ritmo[3] / maxi(_ritmo[0], 1), 0.01)}

static func anotar() -> void:
	_huellas.append("%d min: %s, imágenes por segundo %s" % [Time.get_ticks_msec() / 60000, JSON.stringify(memoria()), JSON.stringify(ritmo())]); _ritmo = [0, 0.0, 0.0, 0]
	if _huellas.size() > MUESTRAS: _huellas.remove_at(1)      # la primera se queda, para comparar

static func _texto() -> String:
	var l := ["Versión " + str(ProjectSettings.get_setting("application/config/version")), "Sistema %s, gráfica %s" % [OS.get_name(), RenderingServer.get_video_adapter_name()], "Ventana: %s" % DisplayServer.window_get_size(), "Imágenes por segundo: %d" % Engine.get_frames_per_second(), "Opciones: " + JSON.stringify(Ajustes.valores)]
	if Partida.en_juego:
		var p := Partida.personaje; l.append("Momento: %s, %s" % [Tiempo.fecha_larga(), Tiempo.hora_texto()]); l.append("Sitio: %s, casilla %s, mirando a %s" % [p.lugar, p.casilla, p.mira]); l.append("Destino del móvil: %s" % [p.get("destino", [])])
		if Juego.i.vista: for id in Juego.i.vista.vecinos: var v: Actor = Juego.i.vista.vecinos[id]; l.append("  %s (%s) en %s, %s" % [id, v.nombre, v.casilla, v.bloque.get("hace", "")])
	anotar(); l.append("Memoria durante la sesión:"); for h in _huellas: l.append("  " + h)
	return "\n".join(l) + "\n"
