shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "pixel.gdshaderinc"
// Ventanas encendidas. COLOR: r = azar de la ventana; g, b = horario del local (en días) o, en una casa, qué tercio de la habitación es; a = 1 si tiene horario, 0.5 si es un portal.
uniform sampler2D dibujo : filter_linear_mipmap, repeat_disable;
uniform sampler2D finas : filter_linear_mipmap, repeat_disable;
uniform float parte = 0.3;
uniform float hora = 0.0;
uniform float noche = 0.0;
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
uniform vec3 hueco_a = vec3(0.0); uniform vec3 hueco_b = vec3(0.0); uniform vec3 dentro_a = vec3(0.0); uniform vec3 dentro_b = vec3(0.0);      // como en mundo3d
varying vec3 sitio;
varying flat vec3 cara;
varying flat vec4 dato;
varying float enciende;
varying flat vec2 cas;
void vertex() {
	cara = NORMAL; dato = COLOR;
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cas = esquina_de(dibujo, finas, UV);
	float on = 0.0;
	if (COLOR.a > 0.9) on = (COLOR.g < COLOR.b) ? step(COLOR.g, hora) * step(hora, COLOR.b) : max(step(COLOR.g, hora), step(hora, COLOR.b));
	else if (COLOR.a > 0.4) on = noche;
	else on = step(COLOR.r, parte) * max(noche, step(hora, 0.375));
	enciende = on;
}
const float PRIMERA = 3.39; const float PLANTA = 2.7;      // como alto() en constructor3d.gd
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 dentro(vec3 tono, vec3 ojo) {
	// La habitación que hay detrás del cristal, calculada con el rayo de la mirada: sin geometría, pero con fondo.
	bool local = dato.a > 0.9; vec3 T = vec3(cara.z, 0.0, -cara.x); vec3 d = normalize(sitio - ojo);
	float suelo = local ? 0.0 : floor((sitio.y - PRIMERA) / PLANTA) * PLANTA + PRIMERA; float techo = local ? PRIMERA - 0.3 : PLANTA; float fondo = local ? 4.5 : 3.4; float largo = dot(sitio, T);
	float s = local ? floor(largo / 3.0) : dato.r * 977.0; vec3 p = vec3(local ? mod(largo, 3.0) : floor(dato.g * 3.0 + 0.5) + fract(largo), sitio.y - suelo, 0.0);
	vec3 r = vec3(dot(d, T), d.y, max(-dot(d, cara), 0.001)); float t = fondo / r.z; int que = 0;
	float ty = ((r.y > 0.0 ? techo : 0.0) - p.y) / (abs(r.y) < 0.0001 ? 0.0001 : r.y); if (ty < t) { t = ty; que = r.y > 0.0 ? 1 : 2; }
	if (!local) { float tx = ((r.x > 0.0 ? 3.0 : 0.0) - p.x) / (abs(r.x) < 0.0001 ? 0.0001 : r.x); if (tx < t) { t = tx; que = 3; } }
	float medio = local ? 2.2 : 2.6; vec3 m = p + r * (medio / r.z); float a = azar(vec2(s, 3.0)); float b = azar(vec2(s, 7.0));
	float alto = local ? 1.0 : 0.85; bool mueble = medio / r.z < t && m.y < alto && (local ? true : m.x > a * 1.4 && m.x < a * 1.4 + 1.3);
	if (mueble) return tono * mix(vec3(0.34, 0.22, 0.2), vec3(0.3, 0.3, 0.36), step(0.5, b)) * (m.y > alto - 0.08 ? 1.9 : 1.0);
	vec3 h = floor((p + r * t) * 16.0) / 16.0;
	if (que == 1) return tono * (length(h.xz - vec2(1.5, fondo * 0.5)) < 0.36 ? 1.25 : 0.8);
	if (que == 2) return tono * vec3(0.5, 0.4, 0.36);
	if (que == 3) return tono * mix(vec3(0.6, 0.52, 0.5), vec3(0.5, 0.56, 0.58), step(0.5, b));
	vec3 pared = tono * mix(vec3(0.82, 0.74, 0.68), vec3(0.66, 0.74, 0.74), step(0.5, b));
	if (local) {                    // baldas con género
		float balda = fract(h.y / 0.55); vec2 caja = vec2(floor((p.x + r.x * t) / 0.25) + s * 12.0, floor(h.y / 0.55)); float z = azar(caja);
		if (h.y > 2.5 || h.y < 0.3) return pared;
		if (balda < 0.12) return tono * vec3(0.4, 0.28, 0.22);
		return balda < 0.35 + 0.45 * z && z > 0.15 ? tono * mix(vec3(0.3 + 0.5 * azar(caja + 2.3)), vec3(0.32) + 0.55 * vec3(azar(caja + 1.7), azar(caja + 3.1) * 0.85, azar(caja + 5.3)), 0.55) : pared * 0.72;
	}
	if (h.x > 0.35 + a && h.x < 0.95 + a && h.y > 1.05 && h.y < 1.55) return tono * mix(vec3(0.5, 0.2, 0.2), vec3(0.2, 0.32, 0.45), a);      // un cuadro
	if (h.x > 2.1 && h.x < 2.8 && h.y < 1.75) return tono * vec3(0.36, 0.24, 0.18);      // la puerta
	return pared;
}
void fragment() {
	if (all(greaterThan(sitio, hueco_a)) && all(lessThan(sitio, hueco_b)) || all(greaterThan(sitio, dentro_a)) && all(lessThan(sitio, dentro_b))) discard;
	vec4 c = de_hojas(dibujo, finas, UV, cas, UV.x > 1.5);
	if (c.a < 0.5 || enciende < 0.5) discard;
	ALPHA = mix(0.3, 1.0, noche);          // de día la luz de dentro casi no se nota
	float cerca = 1.0 - smoothstep(22.0, 34.0, length(VERTEX));      // de lejos no se distingue nada: luz lisa, que no hierve ni cuesta
	if (noche > 0.5 && cerca > 0.0 && (dato.a > 0.9 || dato.a < 0.1 && dato.r < parte * 0.6)) c.rgb = mix(c.rgb, dentro(dato.a > 0.9 || c.r > c.b * 1.15 ? vec3(1.08, 0.86, 0.56) : c.b > c.r * 1.15 ? vec3(0.56, 0.78, 1.08) : vec3(1.02, 1.0, 0.9), INV_VIEW_MATRIX[3].xyz), cerca);      // las demás casas tienen la cortina echada
	ALBEDO = mix(c.rgb, niebla, smoothstep(lejos * 0.35, lejos * 1.2, length(VERTEX)));
}
