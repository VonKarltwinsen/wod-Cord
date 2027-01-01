extends Node
## Tablón de avisos: un sistema anuncia algo y los demás reaccionan sin conocerse.
signal minuto_cambiado(antes: int, ahora: int)
signal suceso(id: String)
signal escena(dialogo: String)            # algo que interrumpe al jugador
signal hecho_cambiado(clave: String)
signal mapa_cambiado(id: String)
signal estilo_cambiado
signal muerte(persona: String, texto: String)
signal nota(texto: String)
