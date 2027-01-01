shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "pixel.gdshaderinc"
// Ventanas encendidas. COLOR: r = azar de la ventana; g, b = horario del local (en días); a = 1 si tiene horario, 0.5 si es un portal.
uniform sampler2D dibujo : filter_linear_mipmap, repeat_disable;
uniform float parte = 0.3;
uniform float hora = 0.0;
uniform float noche = 0.0;
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
varying float enciende;
varying flat vec2 cas;
void vertex() {
	cas = floor(UV * vec2(textureSize(dibujo, 0)) / 16.0) * 16.0;
	float on = 0.0;
	if (COLOR.a > 0.9) on = (COLOR.g < COLOR.b) ? step(COLOR.g, hora) * step(hora, COLOR.b) : max(step(COLOR.g, hora), step(hora, COLOR.b));
	else if (COLOR.a > 0.4) on = noche;
	else on = step(COLOR.r, parte) * max(noche, step(hora, 0.375));
	enciende = on;
}
void fragment() {
	vec4 c = casilla(dibujo, UV, cas);
	if (c.a < 0.5 || enciende < 0.5) discard;
	ALPHA = mix(0.3, 1.0, noche);          // de día la luz de dentro casi no se nota
	ALBEDO = mix(c.rgb, niebla, smoothstep(lejos * 0.35, lejos * 1.2, length(VERTEX)));
}
