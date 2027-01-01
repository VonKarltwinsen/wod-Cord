class_name Esfuerzo
## Correr y saltar: cuánto aire queda y a qué altura va el cuerpo. Solo cuentas, sin dibujo; lo usa Jugador y mañana quien haga falta.
## Medidas en casillas (0,8 m) y segundos. Nada de esto se guarda: al cargar, uno está descansado y con los pies en el suelo.
const GRAVEDAD := 14.0
const CORRER := 6.0                  # aire por segundo corriendo
const SALTAR := 7.0
var ficha: Dictionary
var aliento := 0.0
var alto := 0.0
var sube := 0.0
var en_aire := false
var aterriza := 0.0                  # segundos que le quedan de flexionar las piernas al caer
var golpe := 0.0                     # con cuánta fuerza cayó la última vez
var ahogado := false                 # se quedó sin aire: no corre hasta recuperar un tercio
var lastre := 0.0                    # 0: no lleva peso que se note; 1: no puede con ello
var _espera := 0.0
var _pide := 0.0

func _init(f: Dictionary) -> void: ficha = f; aliento = tope()

func tope() -> float: var a: Dictionary = Pelea.tempo().aliento; return float(a.base) + float(a.por_resistencia) * _at("resistencia")
func _at(k: String) -> int: return int(ficha.get("atributos", {}).get(k, 2))
func _hab(k: String) -> int: return int(ficha.get("habilidades", {}).get(k, 0))
func altura_de_salto() -> float: return clampf(0.50 + 0.05 * (_at("fuerza") - 2) + 0.06 * _hab("atletismo"), 0.40, 1.1) * (1.0 - 0.6 * lastre)
func rapidez() -> float: return clampf(1.0 + 0.03 * (_at("destreza") - 2) + 0.03 * _hab("atletismo"), 0.9, 1.3)      # por cuánto se multiplica su carrera
func puede_correr() -> bool: return not ahogado and aliento > 0.0
func salta() -> void: _pide = 0.14   # si se pulsa un pelín antes de tocar suelo, vale

func gasta(n: float) -> void:
	aliento = clampf(aliento - n, 0.0, tope()); _espera = float(Pelea.tempo().aliento.espera)
	if aliento <= 0.0: ahogado = true

func avanza(d: float, corriendo: bool) -> void:
	d = clampf(d, 0.0, 0.1)          # un tirón del ordenador no lanza a nadie por los aires
	_pide = maxf(0.0, _pide - d); aterriza = maxf(0.0, aterriza - d)
	if corriendo and not en_aire: gasta(CORRER * d * (1.0 + 1.5 * lastre) * (1.0 - 0.06 * _hab("atletismo")))
	else:
		_espera -= d
		if _espera <= 0.0: aliento = minf(tope(), aliento + float(Pelea.tempo().aliento.recupera) * d)
	if ahogado and aliento >= tope() / 3.0: ahogado = false
	if en_aire:
		alto += sube * d - GRAVEDAD * d * d / 2.0; sube -= GRAVEDAD * d
		if alto <= 0.0: golpe = -sube; alto = 0.0; sube = 0.0; en_aire = false; aterriza = 0.22
	elif _pide > 0.0 and aterriza < 0.14 and aliento >= SALTAR * 0.5:
		_pide = 0.0; en_aire = true; sube = sqrt(2.0 * GRAVEDAD * altura_de_salto()); gasta(SALTAR)

func por_donde_va() -> float:
	## Del salto: 0 al despegar, 1 al tocar suelo.
	return clampf(0.5 - sube / (2.0 * sqrt(2.0 * GRAVEDAD * altura_de_salto())), 0.0, 1.0) if en_aire else 1.0

func suelta() -> void: alto = 0.0; sube = 0.0; en_aire = false; aterriza = 0.0; _pide = 0.0
