extends Node
## Opciones del jugador (fuera de la partida) y controles de teclado y mando.
const RUTA := "user://ajustes.cfg"
const COLOR := ["Real", "Suave", "Marcado"]
const TOPES := {"volumen": [0, 10], "musica": [0, 10], "color": [0, 2], "texto": [0, 2], "reloj": [0, 2], "vista": [0, 1], "noche": [0, 1], "raton": [1, 10], "giro": [1, 10], "campo": [60, 105], "pixelado": [0, 2], "zoom": [-12, 12]}
const MIRADA := {"estilo": 2, "fuerza": 0.22}       # la de una persona; cada criatura trae la suya en su ficha
var valores := {"volumen": 7, "musica": 5, "pantalla_completa": true, "color": 1, "tramado": true, "texto": 1, "reloj": 1, "vista": 1, "noche": 1, "reflejos": true, "raton": 4, "giro": 5, "campo": 80, "pixelado": 0, "zoom": 0, "fps": false, "sacudida": true, "vibra": true, "de": 2}
var con_mando := false

func _ready() -> void:
	_controles()
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		for k: String in valores:                      # lo que no sea de su clase se queda como estaba; lo que se pase, al tope
			var v: Variant = c.get_value("juego", k, valores[k])
			if valores[k] is int and v is float and is_finite(v): v = int(clampf(v, -1e6, 1e6))
			if typeof(v) == typeof(valores[k]): valores[k] = clampi(v, TOPES[k][0], TOPES[k][1]) if TOPES.has(k) else v
		if str(c.get_value("juego", "de", 1)) == "1": valores.raton = 4; valores.de = 2      # antes iba de 0 a 2
	elif OS.is_debug_build(): valores.pantalla_completa = false
	aplicar()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5): con_mando = true
	elif e is InputEventKey: con_mando = false
	if e.is_action_pressed("pantalla"): poner("pantalla_completa", not valores.pantalla_completa)

func poner(k: String, v: Variant) -> void:
	valores[k] = v
	var c := ConfigFile.new()
	for x in valores: c.set_value("juego", x, valores[x])
	c.save(RUTA)
	aplicar()

func aplicar() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valores.volumen / 10.0, 0.0001)))
	AudioServer.set_bus_mute(0, valores.volumen == 0)
	if DisplayServer.get_name() != "headless":
		var m := DisplayServer.WINDOW_MODE_FULLSCREEN if valores.pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)
	Avisos.estilo_cambiado.emit()

func tecla(accion: String) -> String:
	if con_mando: return {"actuar": "A", "atras": "B", "menu": "Start", "correr": "X", "saltar": "B", "vista": "Select", "movil": "Y", "linterna": "Y", "reloj": "R3", "soltar": "Y", "inventario": "L3", "pegar": "RT", "cubrirse": "LT", "pensar": "LB", "acercar": "RB", "alejar": "LB"}[accion]
	return {"actuar": "E", "atras": "Esc", "menu": "Esc", "correr": "Mayús", "saltar": "Espacio", "vista": "V", "movil": "M", "linterna": "L", "reloj": "H", "soltar": "G", "inventario": "I", "pegar": "Clic", "cubrirse": "Clic dcho.", "pensar": "Q", "acercar": "+", "alejar": "-"}[accion]

func _controles() -> void:
	var t := {
		"arriba": [KEY_W, KEY_UP], "abajo": [KEY_S, KEY_DOWN], "izquierda": [KEY_A, KEY_LEFT], "derecha": [KEY_D, KEY_RIGHT],
		"actuar": [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], "atras": [KEY_ESCAPE, KEY_BACKSPACE], "menu": [KEY_ESCAPE], "inventario": [KEY_I, KEY_TAB], "soltar": [KEY_G], "pegar": [KEY_J], "cubrirse": [KEY_K], "pensar": [KEY_Q],
		"correr": [KEY_SHIFT], "saltar": [KEY_SPACE], "pantalla": [KEY_F11], "informe": [KEY_F8], "vista": [KEY_V], "movil": [KEY_M], "linterna": [KEY_L], "reloj": [KEY_H],
		"lado_izq": [KEY_A], "lado_der": [KEY_D], "giro_izq": [KEY_LEFT], "giro_der": [KEY_RIGHT], "alza_vista": [KEY_PAGEUP], "baja_vista": [KEY_PAGEDOWN], "acercar": [KEY_PLUS, KEY_KP_ADD], "alejar": [KEY_MINUS, KEY_KP_SUBTRACT]}
	var b := {
		"arriba": [JOY_BUTTON_DPAD_UP], "abajo": [JOY_BUTTON_DPAD_DOWN], "izquierda": [JOY_BUTTON_DPAD_LEFT], "derecha": [JOY_BUTTON_DPAD_RIGHT],
		"actuar": [JOY_BUTTON_A], "atras": [JOY_BUTTON_B], "menu": [JOY_BUTTON_START], "correr": [JOY_BUTTON_X], "saltar": [JOY_BUTTON_B], "movil": [JOY_BUTTON_Y], "soltar": [JOY_BUTTON_Y], "pensar": [JOY_BUTTON_LEFT_SHOULDER], "inventario": [JOY_BUTTON_LEFT_STICK], "acercar": [JOY_BUTTON_RIGHT_SHOULDER], "alejar": [JOY_BUTTON_LEFT_SHOULDER],
		"vista": [JOY_BUTTON_BACK], "reloj": [JOY_BUTTON_RIGHT_STICK], "giro_izq": [JOY_BUTTON_DPAD_LEFT], "giro_der": [JOY_BUTTON_DPAD_RIGHT]}
	var ejes := {"arriba": [JOY_AXIS_LEFT_Y, -1.0], "abajo": [JOY_AXIS_LEFT_Y, 1.0], "izquierda": [JOY_AXIS_LEFT_X, -1.0], "derecha": [JOY_AXIS_LEFT_X, 1.0],
		"lado_izq": [JOY_AXIS_LEFT_X, -1.0], "lado_der": [JOY_AXIS_LEFT_X, 1.0], "giro_izq": [JOY_AXIS_RIGHT_X, -1.0], "giro_der": [JOY_AXIS_RIGHT_X, 1.0], "alza_vista": [JOY_AXIS_RIGHT_Y, -1.0], "baja_vista": [JOY_AXIS_RIGHT_Y, 1.0], "pegar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "cubrirse": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for a in t:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.5)
		for k in t[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		for k in {"acercar": [MOUSE_BUTTON_WHEEL_UP], "alejar": [MOUSE_BUTTON_WHEEL_DOWN], "pegar": [MOUSE_BUTTON_LEFT], "cubrirse": [MOUSE_BUTTON_RIGHT]}.get(a, []):
			var e := InputEventMouseButton.new(); e.button_index = k; InputMap.action_add_event(a, e)
		for k in b.get(a, []):
			var e := InputEventJoypadButton.new(); e.button_index = k; e.device = -1; InputMap.action_add_event(a, e)
		if ejes.has(a):
			var e := InputEventJoypadMotion.new(); e.axis = ejes[a][0]; e.axis_value = ejes[a][1]; e.device = -1; InputMap.action_add_event(a, e)
