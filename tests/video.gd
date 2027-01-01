extends "res://tests/muestra_calle.gd"
## Trozos de vídeo para enseñar los movimientos: cada parte deja sus fotogramas, a 20 por segundo. Uso: tests/video.tscn -- CARPETA andares|punos|navaja|yo|marcas
var ojo := Camera3D.new()
func cuadro() -> void:
	while Tiempo.llueve(Tiempo.minuto): Partida.mundo.semilla += 1
	await super()
func mira(de: Vector3, a: Vector3, campo := 50.0) -> void: ojo.look_at_from_position(de, a); ojo.fov = campo

func _fuera(k: String) -> void: var a: Actor = j.vista.vecinos[k]; j.vista.vecinos.erase(k); a.free()

func _gente(l: Array, x: float, y: float) -> Array:
	return range(l.size()).map(func(k: int) -> Actor:
		var ids := Catalogo.gente("norte"); var f := Catalogo.ficha("persona", ids[int(l[k][1])]); var a := Actor.new(j.vista, f.aspecto); a.andares = l[k][0]; a.andar_en = l[k][2]; j.vista.orden.add_child(a); j.vista.vecinos["m%d" % k] = a; a.colocar(Vector2i(int(x) - k * 2, int(y) + k % 2), "derecha"); return a)

func _andares(v: Actor, w: Actor) -> void:
	_fuera("muestra"); _fuera("muestra2"); j.ojos.add_child(ojo); ojo.current = true; ojo.far = 900
	var l := _gente([["anda_chulo", 3, 0.52], ["", 11, 0.5], ["anda_viejo", 20, 0.62], ["anda_vivo", 31, 0.46], ["anda_cojo", 42, 0.66], ["anda_coqueto", 57, 0.52], ["anda_bebido", 64, 0.62], ["anda_triste", 75, 0.62]], 108, 33)
	for a: Actor in l: a.puesto = a.casilla + Vector2i(26, 0)
	for k in 200: var x := 97.0 + k * 0.075; mira(Vector3(x + 15.6, 1.7, 31.2), Vector3(x + 9.0, 1.0, 33.0), 48.0); await cuadro()
	hecho.emit()

func _lucha(v: Actor, w: Actor, quien: Array, n: int) -> void:
	j.ojos.add_child(ojo); ojo.current = true; ojo.far = 900; var lid := Lid.new(j.vista); j.add_child(lid); j.jugador.actor.colocar(Vector2i(150, 46), "derecha")
	for k in 2:
		var a: Actor = [v, w][k]; var f := Duelos.ficha(quien[k][0], "ab"[k]); f.temple = 9; a.aspecto = Duelos.vestido(f, quien[k][1]); a.colocar(Vector2i(150 + k * 3, 41), ["derecha", "izquierda"][k]); lid.entra(a, f, quien[k][1], "ab"[k])
	j.vista.vecinos.clear(); var c := Vector2(151.5, 41)
	for k in n:
		var m := (Lid._sitio(v) + Lid._sitio(w)) / 2.0; c = c.lerp(m, 0.08); var g := 0.25 + k * 0.004; mira(Vector3(c.x + sin(g) * 3.3, 1.65, c.y + cos(g) * 3.3), Vector3(c.x, 1.12, c.y), 55.0); await cuadro()
	hecho.emit()
func _punos(v: Actor, w: Actor) -> void: _lucha(v, w, [["boxeadora", "punos"], ["portero", "punos"]], 280)
func _navaja(v: Actor, w: Actor) -> void: _lucha(v, w, [["corriente", "punos"], ["navajero", "navaja"]], 170)

func _yo(v: Actor, w: Actor) -> void:
	_fuera("muestra"); var lid := Lid.new(j.vista); j.add_child(lid); j.jugador.actor.colocar(Vector2i(150, 41), "derecha"); var f := Duelos.ficha("boxeadora", "jugador"); var g := Duelos.ficha("vigilante", "rival"); g.temple = 9
	j.jugador.actor.aspecto = Duelos.vestido(f, "punos"); w.aspecto = Duelos.vestido(g, "punos"); w.colocar(Vector2i(153, 41), "izquierda"); j.vista.vecinos.clear(); lid.entra(j.jugador.actor, f, "punos", "jugador", true); lid.entra(w, g, "punos", "rival"); j.lid = lid; j.ojos.giro = -PI / 2; j.ojos.alza = -0.06
	var ce := Cerebro.new(lid.yo, 5); var n := 0
	for k in 300:
		for _z in 3: ce.piensa(1 / 60.0); await get_tree().process_frame
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [destino, n]); n += 1; RenderingServer.render_loop_enabled = false
	hecho.emit()

func _marcas(v: Actor, w: Actor) -> void:
	_fuera("muestra2"); j.ojos.add_child(ojo); ojo.current = true; ojo.far = 900; var f := Duelos.ficha("corriente", "a"); v.aspecto = f.aspecto; v.colocar(Vector2i(107, 33), "derecha"); v.puesto = v.casilla; v.set_process(false); Salud.recibir(f, "contundente", 30.0, 1000); Persona3D.de(f.aspecto).free()
	for q in [["ojo_i", 0.9], ["pomulo_i", 0.7], ["boca", 0.7], ["ceja_d", 0.8]]: Salud.marca(f, q[0], q[1], 1000)
	for k in 120: v.senyales = Salud.aspecto(f, 1000 + int([10, 1000, 2900, 6 * 1440, 9 * 1440, 13 * 1440][k / 20])); mira(Vector3(108.5, 1.8, 33.55), Vector3(107.5, 1.72, 33.68), 40.0); await cuadro()
	hecho.emit()
