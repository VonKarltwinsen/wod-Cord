extends Node
## Hoja de control de los gestos: cada fila, un gesto en varios momentos. godot --path . res://tests/gestos3d.tscn -- salida.png gesto[:grados]...
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var q := a.slice(1); var n := 11; var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#57525c"); add_child(e)
	get_window().size = Vector2i(1760, q.size() * 200)
	for f in q.size():
		var g := q[f].split(":"); var s := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(60, 0.02, 0.02); s.mesh = b; add_child(s); s.position = Vector3(0, -f * 2.5, -1)
		for k in n:
			var p := Persona3D.de({"pelo": "coleta" if f % 2 else "corto", "torso": "sudadera" if f % 2 else "abrigo"}); add_child(p); p.gesto = g[0]; p.bucle = false; p.piernas = g[3] if g.size() > 3 else ""; p.t_piernas = k * 2.0; if g.size() > 2 and g[2]: p.lleva({}, Equipo.nuevo(g[2]))
			p.t = k * (p._anim[g[0]][1] - 1) / float(n - 1); p._pon(); p.position = Vector3((k - (n - 1) / 2.0) * 2.0, -f * 2.5, 0); p.rotation.y = deg_to_rad(float(g[1]) if g.size() > 1 else 65.0)
	var c := Camera3D.new(); add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = q.size() * 2.5; c.position = Vector3(0, 2.3 - q.size() * 1.25, 24); c.current = true
	for _i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0]); get_tree().quit()
