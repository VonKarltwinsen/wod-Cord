# Guía de voz
Tono aprobado por carlos (1-1-2027): **humor seco, crudeza y cosas raras que nadie explica**. Ni más crudo, ni más guasa, ni menos literario. Y por encima de todo, suyo también: **el tono es el de Mundo de Tinieblas**.

## Mundo de Tinieblas es horror personal
- Lo que da miedo no es el monstruo: es lo que hace la gente corriente, lo que uno se descubre haciendo y lo fácil que resulta mirar a otro lado. «Todo el mundo sube la tele.»
- Las cosas que deberían proteger están podridas con buenas maneras: la empresa manda una corona con su logotipo.
- Quien se aprovecha de otro es educado, paga al contado y pregunta por tu madre.
- El chiste abre la puerta; lo que queda al cerrarla es inquietud o pena. Si una pieza solo hace gracia, que sea una de cada cuatro. Vale también para webs y chats.
- Siempre alguien que paga por algo bueno. Por eso importa.

## Cómo se conversa: a la manera de Vampire: Bloodlines (carlos, 2-1-2027)
Se toma el modo de conversar, nunca sus frases ni sus personajes.
- **Te hablan a ti.** Te miran, te juzgan, te tientan, te venden algo. Nadie es un cartel con información: quería algo antes de que llegaras.
- **Se les conoce en la primera frase**, por lo que dicen y no por lo que cuenta el narrador. El `*` es para un gesto, no para explicar.
- **Quien juega tiene lengua.** En las réplicas, al menos dos actitudes: la que escucha y la que pica (guasa, desplante, amenaza). «¿Y qué pasó?» solo, nunca.
- **Lo que contestas se nota.** Cada réplica tiene su respuesta, y la mala educación a veces cae bien. Lo que abre tu ficha no gana siempre: abre otra puerta.
- **Corto.** Una o dos frases por turno, como en el cine. Nadie suelta un discurso.
- Peligro con buenos modales, gracia con mala sangre, y de pronto una verdad que no venía a cuento.

## De día, de noche y de vampiro (regla de carlos)
- **De día, normalidad.** Vida de barrio, con sus miserias. Lo raro no asoma, o tiene explicación de sobra.
- **De noche, misterio.** La misma persona, la misma calle y la misma web cuentan otra cosa.
- **De vampiro, más aún.** Cuando exista, sus textos irán en `splats/vampiro/`: lo que de día era normal ya no lo es.
- Cómo se hace: `{"noche": true}` en la pieza, el bloque de la web o el `inicio` del diálogo. En una variante de charla, `"de_noche": {"t": [...], "op": [...]}`: es la misma persona con el mismo oficio, que de noche dice lo que de día se calla.

## Cómo suena
- Gente de barrio de Córdoba, en castellano: «la muchacha», «vaya tela», «ea». Un toque, no un disfraz. Nada de faltas a propósito.
- Una cosa concreta vale más que una opinión: la sartén, el sobre sin abrir, la luz que se apaga a las tres y ocho.
- Se ríen de lo que les duele. La frase que pesa va corta y al final.
- Nadie explica lo raro, y siempre cabe una razón normal. El jugador saca sus conclusiones.
- Nadie suelta su vida a un desconocido: lo que te cuentan depende del trato.
- Cada frase la dice alguien. Si valdría para cualquiera, sobra.

## Lo que no se hace
- Menores, en absoluto (carlos): ni personajes, ni mencionados, ni de lejos en una noticia, ni en los recuerdos de infancia de un adulto. Tampoco colegios, juguetes o embarazos. Un «hijo» o un «nieto» es un adulto y se tiene que notar. Otra prueba busca las palabras.
- Nombrar lo sobrenatural. Una prueba busca las palabras en todos los diálogos.
- Dar sexo al personaje del jugador: «me alegro de verte», no «qué guapo vienes».
- Nombres reales de vecinos, o negocios reales metidos en algo turbio.
- La historia principal y los vecinos del portal 3: son de carlos.
- Frases con huecos. Solo se rellenan nombres de gente del juego: `{quien}`, `{a}`, `{pareja}`.
- Hablar del juego: ni «próximas versiones» ni «todavía no se puede». Si algo está cerrado, está cerrado por algo.
- Que un texto caduque. Lo de Nochevieja lleva `{"hasta": ["2027-01-03", "00:00"]}` y otra cosa para después.
- Prometer lo que el juego no hace todavía. Hoy no hay dinero: los billetes de las historias son solo texto.

## Piezas de la charla (`content/charlas/`)
`{"id", "clase", "si": [condiciones], "t": [variantes], "p"?: [preguntas], "peso"?, "fijo"?}`
- Cada variante es una frase, varias seguidas o `{"t": [...], "op": [{"t": lo que contestas, "r": [lo que te dice], "trato"?, "rasgo"?: ["percepcion", 3]}]}`. De una a tres réplicas.
- Con más condiciones, más concreta, y gana a las generales. Cada clase necesita alguna sin condiciones.
- Cada réplica puede llevar dentro otro `op`: el tira y afloja sigue, tres vueltas como mucho. Mientras haya algo que contestarle, no salen los demás temas.
- `"hace": "insulto"` o `"amenaza"` en una réplica: queda como hecho de verdad. Lo recuerda, lo cuenta y cambia cómo te saluda. Tras una amenaza se acaba la charla. Con `trato` negativo.
- Clase `pulso`: buscarle las cosquillas. Una por conducta, otra de noche, y las de cada clase de vecino. Se ofrece mientras tenga algo nuevo.
- Las preguntas y réplicas se escriben de tú. A la gente mayor se le habla de usted: la versión va en `content/reglas/usted.json`, y una prueba avisa si falta.
- Clases `grito_…`: lo que se oye sin parar el juego, una sola frase. `huye` (corre), `socorro` (llama a quien haya cerca), `sangra` (va herido), `no_habla` (le hablas mientras huye o sangra: esto sale en vez de la charla), `acorralado` (no tiene por dónde seguir), `suelo` (caído y consciente), `ve_sangre` (quien se cruza con un herido) y `oye` (quien solo ha oído el grito).
- `p`: con qué preguntas se llega a esa respuesta. Sin ella sale una de la clase `p_…`.
- `fijo`: dato de su vida (oficio, hijos, enfermedades). Esa persona siempre dirá la misma variante.
- `*` al principio: lo cuenta el narrador. `Tú: `: hablas tú.

### Los barrios
Nombres de zona: los de `content/reglas/ciudad.json`. Lo propio de cada uno está en `poniente.json`; cada barrio tiene al menos su `barrio/en_<zona>`, y una prueba lo mira.
- `{"barrio": ["palmeras"]}`: quien habla vive ahí.
- `{"forastero": true}`: quien habla no es de tu barrio y nota que tú tampoco eres del suyo.
- `{"cerca": "petra"}`: quien habla vive en el mismo barrio que Petra. Lo lleva todo cotilleo de una historia.
- Ningún barrio es «el malo». Su gente lo cuenta desde dentro; nada de datos reales sin comprobar.

## Historias de barrio (`content/hebras/`)
De una sola persona, en tres o cuatro encuentros separados por días. Avanza aunque no hagas nada y no hacer nada también es un final. No hay final bueno ni aviso de misión. Lo que decides se nota después en algo pequeño.
- `barrio`: lista de zonas donde puede pasar. Cada partida elige una y le busca persona al acercarte por primera vez. Sin él, pasa en tu barrio desde el principio. El nombre no puede ser de nadie que ya viva allí.
- Cada una lleva el `oficio` de su protagonista y sus finales, apuntados en `FINALES` (`tests/pruebas.gd`).
- El último encuentro pasa a un estado sin diálogo, para que nadie repita su historia.
- Cada final deja un comentario en `content/charlas/barrio.json` o `poniente.json` (`barrio/<historia>_<final>`).

## Cosas, avisos y muerte
- Cada objeto lleva `texto`: una línea (296 puntos de ancho; lo mide la prueba). Cuenta quién lo usó o para qué podría servir, no lo que ya se ve.
- Avisos, menús y opciones: claros y cortos. Ahí no se hace literatura.
- Muerte (`content/charlas/muertes.json`): `Charla.muerte("navaja")` da el texto para `morir`, según la causa (`Charla.MUERTES`), la hora y la lluvia. Nada heroico: lo último que se ve, o lo que queda después.

## Mensajes del móvil (`content/mensajes/`)
Cortos, con un remitente creíble. Llegan una vez.

## Chats del móvil, «Guasa» (`content/charlas/guasa.json`)
Mismas piezas que en la calle, con clases `tel_…` (te da el teléfono, te da largas o no) y `g_…`. Escríbelas en castellano normal: cada persona las teclea a su manera (`Chats.letra`: en mayúsculas, sin tildes, con puntos suspensivos). `*` es lo que se ve en la pantalla: fotos, audios, «escribiendo…». Más cortas que hablando.

## Webs (`content/webs`, una por archivo) y sus piezas (`content/noticias`)
Todo inventado: nombres, marcas y direcciones (acaban en `.cdb`). Párrafos de 220 letras como mucho; enlaces, de 60.
- Bloques de página: `{"t"}` subtítulo, `{"p"}` párrafo, `{"a", "va": "sitio/pagina", "op"?: [efectos]}` enlace, `{"lista"}`, `{"foto": "lo que se ve"}`. Cualquiera puede llevar `si`.
- `{"saca": "noticia", "n": 3}` pone piezas de esa clase: cambian cada día (o cada `cada` días); con `enlace`, solo el titular. `{"prevision": 5}` es el tiempo que va a hacer, y `{"esquelas": 6}`, quién ha muerto en la partida.
- Pieza: `{"id": "clase/nombre", "clase", "si"?, "peso"?, "t"?, "cuerpo": [bloques]}`. Con `firma`, la publica un vecino que cumpla el `si`. Con `suceso: ["golpe"]`, solo sale si ha pasado: `{quien}`, `{a}`, `{dia}`, `{barrio}`. Con `tuyo`, si lo hiciste tú; el periódico nunca sabe tu nombre.
- `{barrio:petra}`: donde vive Petra en esta partida. Así una web puede llevar hasta una historia.

## La tele (`content/tele`)
Referencia de carlos: el noticiario de Vampire: Bloodlines. Mercedes Salvatierra te cuenta, tan tranquila, algo que tú sabes cómo pasó. Canales, gente, programas y marcas, inventados; ni cadenas ni políticos reales.
- **El mismo suceso, tres voces.** El periódico no da nombres y se calla con elegancia; la tele enseña la acera, pone el micrófono y se va; la calle dice quién fue. La tele nunca sabe tu nombre: si hubo testigos, te describe (`{senas}`).
- **Lo raro lleva siempre explicación oficial** (clase `rara`, solo de noche): un pájaro, las cañerías, un error informático. La explicación tiene un agujero y nadie lo señala. De madrugada, un canal de más.
- `parrilla.json`: canales y programas, con su hora en `si` y sus `pasos`. El resto son piezas por clase: `{"id": "clase/nombre", "clase", "t": [de una a tres frases], "quien"?, "si"?, "peso"?}`. `*`: lo que se ve en la pantalla. Cada frase cabe en una caja (cuatro líneas).
- De un suceso: `suceso`, `tuyo`, `testigos` y `dias: [desde, hasta]` (si no se dice, los tres primeros): una muerte abre el noticiario, a los días hay entierro y a la semana quitan las flores. Huecos: los de las webs y `{vecino}`, `{Vecino}`, `{o}` («herid{o}»).
- `racha: 3`, si ha habido tres cosas graves en cuatro días; `calma`, si ninguna; `abre`, va la primera.

Después de escribir: `godot --headless --path . res://tests/conversaciones.tscn` (30 s; solo una parte: `-- webs`, `-- tele`, `-- chats`).
