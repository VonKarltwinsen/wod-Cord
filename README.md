# Mundo de Tinieblas: Córdoba (pre-alfa 0.7.0)
Juego de rol en pixel art ambientado en Córdoba, 1 de enero de 2027. Proyecto privado, sin ánimo de lucro.

## Jugar
- **Windows**: descomprime el zip y abre `MundoDeTinieblasCordoba.exe`. Si Windows avisa de «editor desconocido», pulsa *Más información* y *Ejecutar de todas formas* (sale porque el juego no está firmado).
- **Steam Deck**: en modo escritorio, descomprime el zip de Steam Deck, marca el archivo como ejecutable y añádelo a Steam como juego ajeno.

| Acción | Teclado | Mando |
|---|---|---|
| Andar (en cualquier dirección) | WASD o flechas | Cruceta o palanca izquierda |
| Hablar, mirar, aceptar | E, Intro o Espacio | A |
| Atrás | Esc | B |
| Pausa | Esc | Start |
| Correr | Mayús | X |
| Saltar | Espacio | B |
| Acercar y alejar (desde arriba) | Rueda del ratón, + y - | R1 y L1 |
| Lo que llevas (inventario) | I o Tab | Pulsar la palanca izquierda |
| En una pelea: golpe rápido, y fuerte si mantienes | Clic izquierdo o J | RT |
| En una pelea: cubrirse (justo a tiempo, parada) | Clic derecho o K | LT |
| En una pelea: esquivar | Espacio | B |
| En una pelea: menú rápido | Q | LB |
| Móvil con el plano del barrio | M | Y |
| Cambiar entre vista desde arriba y primera persona | V | Select o pulsar la palanca derecha |
| Mirar (primera persona) | Ratón, o flechas izquierda y derecha | Palanca derecha |
| Pantalla completa | F11 | |
| Guardar un informe si algo sale raro | F8 | |

Las partidas se guardan en `%APPDATA%\MundoDeTinieblasCordoba\partidas` (Windows) y `~/.local/share/MundoDeTinieblasCordoba/partidas` (Steam Deck). Son intercambiables. Los informes de F8 van al lado, en `informes`.

## Desarrollo
Abrir con Godot 4.7.2. Pruebas: `tests/probar.sh`. Créditos y licencias: `licenses/`.
