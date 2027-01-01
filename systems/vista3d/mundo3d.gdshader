shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "pixel.gdshaderinc"
// Suelos, paredes, muebles y fachadas. La luz es la misma que en la vista desde arriba: ambiente + lámparas.
uniform sampler2D dibujo : filter_linear_mipmap, repeat_disable;
uniform sampler2D luces : filter_linear, repeat_disable;
uniform sampler2D luces_vivas : filter_linear, repeat_disable;
uniform bool rejilla = true;      // casillas de 16x16; si no, dibujos sueltos
uniform vec3 hueco_a = vec3(0.0);   // caja sin dibujar: el balcón desde el que se mira
uniform vec3 hueco_b = vec3(0.0);
uniform vec3 origen = vec3(0.0);     // dónde está puesto este mapa
uniform vec2 medida = vec2(1.0);
uniform vec3 ambiente = vec3(0.5);
uniform float parpadeo = 1.0;
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
varying vec3 sitio;
varying vec3 cara;
varying flat vec2 cas;
void vertex() {
	cas = floor(UV * vec2(textureSize(dibujo, 0)) / 16.0) * 16.0; sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cara = NORMAL; }
void fragment() {
	if (hueco_b.y > hueco_a.y && all(greaterThan(sitio, hueco_a)) && all(lessThan(sitio, hueco_b))) discard;
	vec4 c;
	if (UV.x < 0.0) {               // color liso: un poco de grano, del tamaño del píxel del dibujo, que se apaga de lejos
		vec3 g = floor(sitio * 16.0 + 0.01); float a = fract(sin(dot(g, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		c = vec4(vec3(1.0 + (a - 0.5) * 0.1 * smoothstep(14.0, 5.0, length(VERTEX))), 1.0);
	} else c = rejilla ? casilla(dibujo, UV, cas) : dibujo_suelto(dibujo, UV);
	if (c.a < 0.5) discard;
	vec2 p = (sitio.xz - origen.xz + cara.xz * 0.45) / medida;
	vec3 l = (texture(luces, p).rgb + texture(luces_vivas, p).rgb * parpadeo) * mix(1.0, 0.18, smoothstep(2.0, 9.0, sitio.y - origen.y));
	l *= 1.0 - smoothstep(0.0, 0.06, length(p - clamp(p, 0.0, 1.0)));
	l += vec3(0.16, 0.17, 0.2) * smoothstep(6.0, 0.5, length(VERTEX)) * (1.0 - smoothstep(0.3, 0.6, ambiente.g));   // los ojos se hacen a la oscuridad
	vec3 r = c.rgb * COLOR.rgb * min(ambiente + l, vec3(1.2));
	r = mix(r, niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX)));
	ALBEDO = clamp(r, 0.0, 1.0);
}
