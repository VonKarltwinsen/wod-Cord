# Arquitectura
| Carpeta | Qué hace |
|---|---|
| `core/` | `Avisos` (señales), `Catalogo` (fichas), `Partida` (mundo y personaje), `Tiempo`, `Guardado`, `Ajustes`, `Sonido` |
| `rules/` | Ficha común a jugador y vecinos, tiradas, enchufe `ModuloCriatura` |
| `splats/<id>/` | Lo propio de cada criatura: necesidades, voluntad, límites |
| `systems/` | Director (`juego.gd`), mapas, vecinos, diálogos |
| `content/`, `maps/` | Todo el contenido, en JSON |
| `ui/` | Menús, diálogo, reloj, portada, filtro de estilo |

## Mundo vivo sin gastar máquina
- **Rutinas**: `Poblacion.donde(id, minuto)` es una función de la hora. Nadie consume mientras no se le mira. Cada lugar sabe quién puede pasar por él en cada hora del día (`_por_lugar`), así que solo se consulta a esos. Medido: 20.000 vecinos, 0,3 ms por consulta de una calle con 50 personas.
- **Excepciones**: lo que se sale de la rutina (`desviar`, `vivo`) se guarda en `mundo.personas`. Los bloques de rutina admiten `dias` y `si` (condiciones). Así irán los vampiros al Gran Teatro a su hora.
- **Agenda**: sucesos ordenados por minuto. Saltar un año cuesta tanto como los sucesos que contenga.
- **Necesidades**: se calculan desde la última vez que se satisficieron; no hay contadores.
- **Relaciones, recuerdos y objetivos**: ver «Trato entre personas».

## Trato entre personas (`systems/vecinos/`)
Cuatro piezas. El resto del juego solo habla con `Vida` (o con `Poblacion.relacion` y `cambiar_relacion`, que la llaman).
- **`Trato`**: los datos, en listas de números de tamaño fijo. Cada persona tiene sitio para 24 lazos, 12 recuerdos, 8 datos y 1 objetivo, y no hay más: por eso no puede crecer. Pareja y progenitores se guardan una sola vez; hijos, hermanos y demás se deducen. `revisar()` busca contradicciones y las arregla; se pasa al cargar.
- **`Convivencia`**: la vida. A cada persona le toca un momento cada 4 horas de juego (`TURNO`), repartidos. Se encuentra con quien de verdad está en el mismo sitio según su rutina, habla, discute, cuenta, decide. El azar sale de semilla, persona y minuto: da igual en cuántos trozos se calcule.
- **`Vida`** (autoload): traduce ids, gasta 0,4 ms por fotograma como mucho y se pone al día poco a poco. Tras dormir, `Vida.ponerse_al_dia()` con la pantalla fundida, si hace falta.
- **`content/reglas/trato.json`**: qué pesa cada hecho. Añadir uno no exige código.

Cómo usarlo desde una escena o un golpe:
- `Vida.sucede("jugador", "golpe", id, testigos)`: la víctima y los testigos lo recuerdan, cambian de opinión, lo cuentan y deciden. Los testigos los da quien llama: los que lo ven de verdad.
- `Vida.recuerda(id, "jugador")`: lo peor que recuerda de ti y qué ha decidido; para escoger el saludo.
- `Vida.de_que_hablar(id)`: `{h, f}`, lo mismo en corto para las conversaciones (`Charla.memoria = Vida.de_que_hablar`).
- `Vida.sabe(id, Trato.D_CASA, "jugador", "piso", certeza, fuente)`: alguien te ha seguido o se lo han dicho.
- Señal `Vida.asunto(que, quien, contra, hecho)`: `busca` (no sabe dónde vives: que te siga), `ronda`, `visita` (va a tu puerta) y `denuncia`. Hoy nadie la escucha: es lo que falta por conectar.
- `ModuloCriatura.sopesar(ficha, hecho, opciones)`: cada criatura cambia el peso de las decisiones. `responde_a` en una ficha: le cuenta lo que sabe a esa persona.
- Fichas a mano: `edad`, `familia: {pareja, progenitores}`, `casa`, `caracter: {lengua, rencor, orgullo, valor, civismo, fidelidad}` de 1 a 5 y `relaciones`. Lo que falte se inventa siempre igual.

Límites conocidos: nadie nace, envejece hasta morir ni se muda; una pareja nueva sigue en dos casas; las condiciones `si` de una rutina se miran a la hora actual, no a la del momento que se calcula. Al saltar mucho tiempo de golpe solo se calcula el último tramo (21 días con 1.500 personas). Lo que pesa con 20.000 personas no es esto, son sus fichas en JSON (unos 370 MB): antes de crecer tanto, habrá que guardar las rutinas más apretadas.

## Conversaciones (`systems/dialogos/`)
- `charla.gd` monta la charla diaria con piezas escritas (`content/charlas`) y devuelve una ficha de diálogo normal. `juego.conversar(ficha, id)` necesita el id de la persona: sin él no hay charla.
- `voces.gd` calcula cómo es y cómo está cada uno (conducta, humor, lo que le pasa, paciencia). No guarda nada.
- Lo que recuerda de ti sale de `Vida.de_que_hablar`; lo que cuenta de otros, de sus recuerdos en `Trato`. Solo habla de cosas que han pasado.
- `hebras.gd`: historias de barrio de una sola persona, repartidas con la semilla de la partida. Las que llevan `barrio` se reparten en `Hebras.llega(mapa)`, que llama `Juego.ir_a`: nunca se recorre la gente de toda la ciudad. `Voces.barrio(id)` dice dónde vive alguien sin leer su ficha. `mensajes.gd`: los del móvil. `ui/oidas.gd`: lo que se oye al pasar.
- `webs.gd`: el internet del juego. `Webs.ver("sitio/pagina")` devuelve `{sitio, nombre, direccion, color, titulo, cuerpo}` con solo cinco clases de bloque ya resueltas; `Webs.buscar(texto)`, resultados; `Webs.pulsa(bloque)`, los efectos de un enlace y a dónde lleva. No guarda nada: sale del día, la semilla y los recuerdos de `Trato` (`Webs.sucesos`). Una página que ya no toca es `que/nada`.
- `tele.gd`: la televisión. Una tele es una ficha de diálogo con `"tele": "hecho que la apaga"` (o `""`, si no la apaga quien juega: la de un bar); al abrirla, `Dialogo` pide `Tele.montar(ficha)`, que devuelve una ficha normal con lo que echan todos los canales a esa hora. Usa los mismos sucesos que el periódico (`Webs.sucesos`) y no guarda nada.
- `chats.gd`: `Chats.contactos()`, `Chats.contesta(id, minuto)` (`contesta`, `visto`, `bloqueo`, `nada` o `delante`, y cuándo) y `Chats.montar(id)`, una ficha de diálogo. Se abre con `conversar("chat/", id)`; con `conversar("chat/" + id)`, empieza la otra persona. Se guarda `mundo.telefonos` (persona → minuto en que te lo dio, 60 como mucho).
- Se guarda `mundo.charla` (las últimas 260 piezas dichas y 300 personas), `mundo.hebras` y `mundo.mensajes`, con tope los tres. Si faltan, se crean: las partidas antiguas valen.
- Cómo escribir: `docs/GUIA_DE_VOZ.md`.

## Mapas
Texto: cada letra es un suelo, `#` es muro y el espacio es vacío. Los muros se levantan solos. `origen` dice qué coordenada tiene la primera letra: así un mapa crece hacia el norte o el oeste sin mover lo que ya había. Cada lugar declara `planos` y `barreras` (espíritus y muertos): hoy solo son datos.

### Exteriores
- Los mapas de la calle **se generan**: `tools/barrio.py` lee los datos reales de cada zona (`tools/datos/zonas/*.json.gz`) y escribe un mapa por zona: `maps/poniente/manzana.json` (el de casa, encajado alrededor de la manzana dibujada a mano en `tools/manzana.py`) y `maps/zonas/<zona>.json`. También el plano del móvil, las listas de `tools/datos/` y `content/reglas/ciudad.json`. Orden: `barrio.py`, `arte.py` (rótulos y azulejos), `paseantes.py` (gente; compila `camino.c`), `godot --headless --import`. Los tres aceptan el nombre de una zona o van con todas. El edificio, con `tools/portal.py`.
- **Zonas** (`tools/ciudad.py`, `systems/mapas/ciudad.gd`): cada una es un mapa aparte, girado para que sus calles salgan rectas. Un punto del mundo es de la primera zona de `ORDEN` que lo contiene. Cada mapa lleva un margen de 64 casillas con lo que hay de verdad en los de al lado, así que la raya no se ve. `JUGABLES` dice cuáles se pisan; las demás quedan tras una valla.
- **Pasar de una zona a otra** (`systems/mapas/paso.gd`, `Juego._otro_barrio`): a 46 casillas de la raya se lee y se construye la de al lado en otros hilos; al meterse 2 casillas se cambia de mapa en un parpadeo, conservando sitio, mirada, paso y aliento. Gente y coches pasan en puntos del mundo (`foto_gente`, `Trafico.foto`); lo tirado y lo tendido, con `Paso.arrastra`, que recuerda el punto exacto de cada cosa (`mundo.anclas`). Solo quedan en memoria la zona actual, la anterior, las que se ven venir y la de casa.
- **Gente por zonas**: `content/personas/zonas/<zona>.json`, una ficha por línea. `Catalogo` guarda el texto y lee cada ficha al mirarla, con un tope de las que tiene a mano; `Poblacion` guarda de cada uno solo el horario. `Vida.llega(mapa)` los da de alta en el trato la primera vez que te acercas. La gente de la zona vecina que se ve desde esta la traduce `MapaVista._de_al_lado`.
- **Trozos** de 32 casillas (`MapaDatos.T`): un mapa de más de 60.000 casillas (`grande`) se pinta solo alrededor de la cámara (`MapaVista.cerca`), y más allá de `MapaVista.lejos` (72 casillas desde arriba, 110 en primera persona) no hay gente ni coches: su sitio se calcula al acercarse.
- **Quehaceres** (`systems/vecinos/quehacer.gd`, `content/reglas/quehaceres.json`): lo que hace cada cual al llegar a su sitio o de camino (sentarse, charlar, móvil, fumar, escaparates, papeleras, saludos). Solo es lo que se ve: no cambia la rutina ni se guarda. El paso (`paso_de`) va siempre por debajo de lo que calcula la rutina, y solo se para quien va con tiempo (`Actor.holgura`). Los asientos ocupados, en `MapaVista.asientos`. Un gesto de brazos sobre otro de cuerpo entero, en `Gestos.Accion.encima`.
- **Trayectos largos**: `via` en un bloque de rutina son los puntos de paso, ya calculados. La posición a cualquier hora sale de ahí; `queda` es que al llegar se queda allí, y `entra: "aqui"`, que ya estaba.
- `rotulos` es la rejilla con el nombre de cada calle; `etiquetas` y `lugares`, lo que enseña el móvil; `peso` en la leyenda, lo que cuesta pisar un suelo al buscar camino.
- `exterior: true` activa sol, lluvia y luz de ventanas. `zonas` da nombre a los sitios para las rutinas. `edificios` son fachadas por semilla (`edificios.gd`). `trafico.gd` mueve coches sin guardar nada.
- `pasa: [mapa, entrada]` en un objeto lo convierte en puerta o escalera. `cruza: true` es una puerta con llave dentro del mismo mapa (cancelas): quien la tiene pasa al otro lado; para los demás es un muro.
- `mirador: {mapa, x, y, altura, borde, hueco}`: desde ese mapa se ve otro debajo. x, y: desplazamiento en casillas; altura: en casillas de fachada; borde: fila donde acaba el edificio; hueco: caja del mapa de abajo que no se dibuja en 3D.
- Un objeto que no cierra un rectángulo (el banco curvo del patio) dice sus casillas con `cierra: [[x, y], …]`, respecto a la suya.
- `fronteras: true` en el mapa de la ciudad: en 3D se ve hasta el horizonte.

### Móvil (`systems/gps.gd`, `ui/movil.gd`, `ui/plano.gd`)
`Gps` sabe dónde estás en el plano (también dentro de casa) y guarda el camino; el destino va en `personaje.destino` (`[x, y, nombre, mapa]`). Si está en otra zona, `Ciudad.salida_a` busca por qué salida conviene ir y al cruzar se calcula el resto. `Plano` pinta; lo usan el móvil abierto y el pequeño que se lleva en la mano.
Cada app es una `AppMovil` (`ui/movil/`); `Movil` solo las abre, las cierra y reparte pulsaciones. Con el móvil abierto el mundo sigue. Mensajes: `Mensajes` y `Chats`; webs: `Webs`; fotos: `core/fotos.gd`, con tope.
En primera persona, `Movil` y la esfera del reloj (`Hud.esfera`) se pintan en un lienzo que es la pantalla de un objeto de tres dimensiones: `Manos3D` (`systems/vista3d/manos3d.gd`) tiene su propio mundo pequeño con tu brazo (`Persona3D.solo`) y el aparato, y `Pantalla.delante` lo enseña encima. `PrimeraPersona._delante` decide qué toca. Desde arriba siguen siendo dibujos del `Hud`.

### Pantalla (`systems/pantalla.gd`)
La ventana va a su resolución real. El mundo desde arriba se dibuja en un lienzo pequeño que se amplía un número entero (ahí está el zoom; límites por sitio en `ANCHOS`); la primera persona, a toda resolución; los menús siguen midiendo 320x180 y se amplían aparte. Para pasar un punto del mundo a los menús: `a_interfaz`.
`Juego._monta(título, renglón)` entra en un sitio con `Espera` (la pantalla de carga) y espera a que los trozos cercanos estén hechos (`PrimeraPersona.falta`).
`MapaVista.azulejo` da de alta cada suelo la primera vez que se usa: la hoja tiene más de cincuenta mil, y todos de golpe eran diez segundos.

- Rutinas: `de_paso` (cruza de un sitio a otro en el tiempo del bloque), `entra` y `sale`. Una prueba exige que dé tiempo a llegar.
- Movimiento: `Actor.andar/cabe/pies`. El juego se procesa después que los actores, para que la cámara no tiemble.
- Coste medido de la lógica en la calle: 0,3 ms por fotograma con 27 personas a la vista (sin contar el dibujo), en la máquina de pruebas: `tests/medir.tscn`.

### Primera persona (`systems/vista3d/`)
- `MapaVista` sigue funcionando oculta: choques, gente, tráfico y horario son los mismos. `PrimeraPersona` solo dibuja y convierte el mando en direcciones del mapa.
- `Constructor3D` crea las mallas de cada mapa (paredes y suelos, ventanas, objetos) más los carteles. Los modelos hechos a mano (barandillas, árboles, farolas, bancos) están en `modelos3d.gd`; lo que no esté ahí sale con el grosor de `GRUESO`, `CAJA` o `PLANO`, o como cartel.
- Las mallas fijas se calculan en otro hilo al empezar (`_adelantar`) para que el primer cambio de vista no dé tirón.
- `Barrio3D` se ocupa de los mapas grandes: trozos cercanos con todo el detalle, hechos en segundo plano; el resto en volúmenes sencillos (`Constructor3D.lejos`) y el horizonte (`lejania`). Lo que depende de condiciones (farolas encendidas, charcos) va en mallas aparte. La luz es una ventana de 7 x 7 trozos que se mueve contigo. Lo calculado de cada mapa (`Obra`) se conserva aparte del nodo, para prepararlo antes de llegar; a más de `VISTA` casillas ni se dibuja ni se calcula.
- `art/objetos3d.png` son los mismos dibujos sin borde negro; lo hace `tools/arte_objetos.py`.
- La luz es una imagen de media casilla por punto, calculada con las mismas lámparas del mapa. Solo se rehace si cambia alguna.
- Tu cuerpo: `_cuerpo` lo coloca algo por detrás de los ojos y `persona3d.gdshader` recorta hombros y torso de cerca (`aparta`). `SUBE_PUNOS` y `SUBE_ARMA` dicen a qué altura van las manos en cada momento del golpe. Lo que se ve de ti lo mide `tests/tapa.tscn` (necesita pantalla): al cambiar ropa, poses o esos números, pásala.
- `art/finas.png` (`tools/arte_fina.py`) son piezas con cuatro veces más detalle para lo que se mira de cerca. `ObraPortal` y `ObraPatio` son el portal y el patio; los elementos que no son de ningún objeto salen con `"obra"` en el mapa. `Reflejo3D` es el espejo: solo dibuja si se mira.
- Los sombreadores trabajan en el color del dibujo, sin convertirlo: el motor no lo recodifica en este modo.

## Guardado
Dos líneas: cabecera (versión, resumen, firma de los datos y, al final, `sello`: la firma de la propia cabecera) y datos. Las partidas sin sello, de antes, siguen valiendo. La lista de partidas solo lee la cabecera. Se escribe aparte, se relee y solo entonces sustituye al anterior; quedan tres copias. `mundo.vida` va comprimido en un texto; si falta (partidas anteriores) se crea de la semilla. El autoguardado saca una foto y escribe en otro hilo: quien lea el archivo, antes `Guardado.esperar()`. Al cargar se revisa y repara lo que falte: primero la forma (`core/repaso.gd`: que cada cosa sea lista, número o texto; lo que se añada a la partida se apunta ahí) y luego lo que significa (`Partida.revisar`, que llama a cada sistema).

## Cosas (`rules/equipo.gd`, `systems/objetos/`)
- Una cosa es `{"o": id, "n": cuántas, "col": tinte, "g": [[...] por bolsillo]}`; su clase está en `content/objetos/`. `Equipo` es cuenta pura: puesto, manos, bolsillos, peso y volumen. `Equipo.repasa` arregla lo imposible al cargar.
- `Objetos` (autoload) sabe qué hay en el suelo, en los muebles (`content/muebles/`) y encima de cada vecino. Lo no tocado se calcula; `mundo.cosas` solo guarda cambios, con tope.
- Todo movimiento pasa por `Trasiego`; `ui/inventario.gd` solo pinta y manda. Dibujos: `tools/objetos.py`. En 3D y en la mano: `Cosa3D`.

## Cuerpos y combate
- `Cuerpos` (autoload) lleva a los inconscientes y muertos: dónde están, quién los encuentra y cuándo se los llevan.
- `Salud`, `Combatiente`, `Pelea` y `Cerebro` (`rules/`) son las reglas, sin dibujo: se pueden simular cientos de peleas sin pantalla (`pruebas.tscn -- pelea`).
- `Lid` (`systems/combate/`) une esas reglas con los personajes, los botones, el sonido y la cámara. `ui/duelos.gd` es la pantalla de elegir; los luchadores, `content/duelistas/`.
- `Pendencia` (`systems/combate/`) es una pelea en la partida de verdad: quién entra, el papel de cada testigo, qué recuerda cada uno, la patrulla y el final. Una pelea se acaba sola cuando no queda con quién. Edad mínima: `Pendencia.se_puede`.
- `Lid._rodea`: quien quiere acercarse y da contra algo busca camino; si no, dos personas a los lados de un seto no acababan nunca.

## Luz (`systems/luces.gd`, `content/circuitos/`)
- `Luces.pulsa`, `encendida`, `claridad(mapa, casilla)` y `kwh`. Condiciones `luz` y `sin_luz`, efecto `luz`. Un objeto con `"luz": "piso:salon"` es su interruptor; `al_pasar` en un mapa es el circuito que dan los vecinos.
- En 3D hay una sola imagen de luces por mapa, que leen todos los sombreadores; lo que se mueve (linterna y cuatro faros) va en variables globales (`focos.gdshaderinc`). Resplandores y semáforos: `halo3d.gdshader`. Coste: `tests/medir.tscn -- x dibujo`.
## Gestos (`systems/gestos.gd`, `content/gestos/`, `content/usos/`)
- `Actor.hace(gesto, objeto, altura)` empieza una `Accion`; `Juego.gesto(...)` espera a que llegue la mano. `Persona3D.acciona` mezcla dos poses de `tools/gente3d.py` (`ALCANZA`, `MANOS`…) para llegar justo a la altura de la cosa.
- Un objeto nuevo que se use, se abra o se atraviese necesita ficha en `content/usos`; si no, la prueba `gestos` falla. Un diálogo puede pedir otro gesto con `"gesto"` en la opción.
- Ojo con `elif` detrás de un `elif x: if y: z` en una línea: GDScript lo cuelga del `if` de dentro.
## Pendiente a propósito
Acciones libres con consecuencias (los recuerdos y objetivos ya existen; falta que el jugador los vea y los provoque), tiendas y objetos con propiedades, generación de interiores por semilla, planos paralelos y turnos como modo aparte. La base los admite, pero no están hechos.

## La gente en 3D
- `tools/gente3d.py` escribe `art/gente3d/{el,ella}`: `.json` (todas las piezas en una malla, con su tramo en `piezas`), `.png` (lámina; el alfa dice de qué material es cada punto y el juego lo tiñe) y `.bin` (huesos de cada fotograma).
- `Persona3D.de(aspecto)` junta las piezas de una ficha (`cara`, `pelo`, `torso`, `piernas`, `pies`, `extras`), la tiñe y le da `talla` y `grosor`. Las mallas y materiales se comparten y se sueltan solos (`WeakRef`). `entero()` completa los aspectos de partidas viejas.
- `sigue(actor)` elige el gesto según lo que hace en el mundo. Un gesto nuevo: se recorta en `tools/mocap_trozos.py`, se añade a `CAPTADOS` y se llama con `haz()`.
- `Retratista` pinta a las mismas personas para la vista desde arriba; `Retrato`, en los menús.
- `Esfuerzo` (`rules/`) lleva el aire, la carrera y el salto del jugador; es cuenta pura, sin dibujo.
