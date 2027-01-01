extends Node
## Muestrario de las personas 3D: cada pieza, y gente mezclada. godot --path . res://tests/muestra3d.tscn -- destino.png [perfil|lejos]
func _ready() -> void:
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#57525c"); add_child(e)
	var a := OS.get_cmdline_user_args(); var gira := 90.0 if "perfil" in a else 180.0 if "espalda" in a else 25.0; var lista := []
	for s in ["m", "f"]:
		var g := []
		for i in 5: g.append({"cuerpo": s, "cara": i, "pelo": ["corto", "rapado", "cresta", "calvo", "rizado"][i] if s == "m" else ["largo", "media", "mono", "coleta", "rizado"][i], "torso": ["abrigo", "sudadera", "cazadora", "plumas", "jersey"][i], "piernas": ["pantalon", "vaquero", "chandal", "pantalon", "vaquero"][i] if s == "m" else ["falda", "vaquero", "chandal", "falda", "vaquero"][i], "pies": ["zapatos", "zapatillas", "botas"][i % 3]})
		for i in 5: g.append({"cuerpo": s, "cara": 4 - i, "pelo": ["largo", "media", "mono", "coleta", "corto"][i] if s == "m" else ["corto", "rapado", "cresta", "largo", "media"][i], "torso": ["camisa", "camiseta", "plumas", "cazadora", "abrigo"][i], "extras": [["gafas", "mochila", "gorro", "bufanda", "bolso"][i]], "piernas": ["calzon", "vaquero", "chandal", "pantalon", "calzon"][i], "pies": ["calcetines", "botas", "zapatos", "zapatillas", "calcetines"][i], "talla": [0.94, 1.0, 1.05, 0.97, 1.02][i], "grosor": [-0.02, 0.0, 0.05, 0.03, 0.01][i]})
		lista.append(g)
	var R := RandomNumberGenerator.new(); R.seed = 5; var col := func(l: Array) -> String: return l[R.randi() % l.size()]
	for g in lista:
		for p in g: p.merge({"piel": col.call(["#e2b08f", "#d3a58c", "#c08a68", "#9a6748", "#edc3a6"]), "color_pelo": col.call(["#2b1a1e", "#4a3026", "#8f6a3c", "#1d1a22", "#9a9488"]), "abrigo": col.call(["#5b5068", "#3f5d4a", "#33506f", "#7a3a3a", "#8a7a52"]), "camisa": col.call(["#d8d2c4", "#7d8f9a", "#a34a3a"]), "pantalon": col.call(["#3a4258", "#5a4a3c", "#26242c", "#6a6a72"]), "otro": col.call(["#7a2a34", "#2f6a6a", "#8a7a3a"])})
	for f in 2:
		for k in 10:
			var p := Persona3D.de(lista[f][k]); add_child(p); p.position = Vector3((k - 4.5) * 1.15, -f * 2.45, 0); p.rotation.y = deg_to_rad(gira); if "anda" in a: p.haz("andar"); p.t = k * 3.0; p._mezcla = 0.0; p._pon()
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, -0.2, 24); c.fov = 11.6; c.current = true
	for _i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	if "caras" in a:
		for f in 2:
			for m in 2:
				c.fov = 1.6; c.position = Vector3(-3.45 + m * 5.75 + 0.57 * 0, 1.86 - f * 2.45, 24)
				c.fov = 1.35 * 1.0; c.position.x = -2.875 + m * 5.75
				for _i in 3: await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("/tmp/cara%d.png" % (f * 2 + m))
	get_tree().quit()
