# Guía de voz
Tono aprobado por carlos (1-1-2027): **humor seco, crudeza y cosas raras que nadie explica**. Ni más crudo, ni más guasa, ni menos literario.

## Cómo suena
- Gente de barrio de Córdoba, en castellano: «la muchacha», «vaya tela», «ea». Un toque, no un disfraz. Nada de faltas a propósito.
- Una cosa concreta vale más que una opinión: la sartén, el sobre sin abrir, la luz que se apaga a las tres y ocho.
- Se ríen de lo que les duele. La frase que pesa va corta y al final.
- Nadie explica lo raro, y siempre cabe una razón normal. El jugador saca sus conclusiones.
- Nadie suelta su vida a un desconocido: lo que te cuentan depende del trato.
- Cada frase la dice alguien. Si valdría para cualquiera, sobra.

## Lo que no se hace
- Nombrar lo sobrenatural. Una prueba busca las palabras en todos los diálogos.
- Dar sexo al personaje del jugador: «me alegro de verte», no «qué guapo vienes».
- Nombres reales de vecinos, o negocios reales metidos en algo turbio.
- La historia principal y los vecinos del portal 3: son de carlos.
- Frases con huecos. Solo se rellenan nombres de gente del juego: `{quien}`, `{a}`, `{pareja}`.
- Prometer lo que el juego no hace todavía. Hoy no hay dinero: los billetes de las historias son solo texto.

## Piezas de la charla (`content/charlas/`)
`{"id", "clase", "si": [condiciones], "t": [variantes], "p"?: [preguntas], "peso"?, "fijo"?}`
- Cada variante es una frase, varias seguidas o `{"t": [...], "op": [{"t": lo que contestas, "r": [lo que te dice], "trato"?, "rasgo"?: ["percepcion", 3]}]}`. De una a tres réplicas.
- Con más condiciones, más concreta, y gana a las generales. Cada clase necesita alguna sin condiciones.
- `p`: con qué preguntas se llega a esa respuesta. Sin ella sale una de la clase `p_…`.
- `fijo`: dato de su vida (oficio, hijos, enfermedades). Esa persona siempre dirá la misma variante.
- `*` al principio: lo cuenta el narrador. `Tú: `: hablas tú.

## Historias de barrio (`content/hebras/`)
De una sola persona, en tres o cuatro encuentros separados por días. Avanza aunque no hagas nada y no hacer nada también es un final. No hay final bueno ni aviso de misión. Lo que decides se nota después en algo pequeño.
- Cada una lleva el `oficio` de su protagonista y sus finales, apuntados en `FINALES` (`tests/pruebas.gd`).
- El último encuentro pasa a un estado sin diálogo, para que nadie repita su historia.
- Cada final deja un comentario en `content/charlas/barrio.json` (`barrio/<historia>_<final>`).

## Mensajes del móvil (`content/mensajes/`)
Cortos, con un remitente creíble. Llegan una vez.

Después de escribir: `godot --headless --path . res://tests/conversaciones.tscn` (10 s).
