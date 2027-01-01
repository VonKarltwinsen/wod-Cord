extends Node
## Hoja de control de las personas 3D: godot --path . res://tests/muestra3d.tscn -- destino.png
const EL := ["#dfb096", "#2b2024", "#3a3444", "#8a1c2a", "#2c3656", "#211e27", "#cfc7ba"]
const ELLA := ["#e3b8a0", "#7a4424", "#3f6d5a", "#d8d2c4", "#2f3a5c", "#2a2730", "#e0dace"]
func _ready() -> void:
	get_window().size = Vector2i(1800, 1000); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#57525c"); add_child(e)
	var v := [["quieto", 0, 0], ["quieto", 0, 35], ["quieto", 0, 90], ["quieto", 0, 180], ["andar", 2, 35], ["andar", 6, 90], ["andar", 11, 145], ["guardia", 0, 20], ["jab", 5, 50], ["cruzado", 5, 50], ["cruzado", 10, 50]]
	for f in 2:
		for k in v.size():
			var p := Persona3D.new(["el", "ella"][f], [EL, ELLA][f]); add_child(p); p.gesto = v[k][0]; p.t = v[k][1]; p._pon(); p.position = Vector3((k - (v.size() - 1) / 2.0) * 1.28, -f * 2.45, 0); p.rotation.y = deg_to_rad(v[k][2])
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, 0.35, 24); c.fov = 15; c.keep_aspect = Camera3D.KEEP_HEIGHT; c.position.y = -0.1; c.current = true
	var z := Camera3D.new(); add_child(z)
	for _i in 4: await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var a := OS.get_cmdline_user_args(); im.save_png(a[0] if a.size() else "/tmp/j.png")
	for f in 2:
		c.fov = 2.0; c.position = Vector3(-5.75, 1.85 - f * 2.47, 24)
		for _i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/cara%d.png" % f)
	get_tree().quit()
