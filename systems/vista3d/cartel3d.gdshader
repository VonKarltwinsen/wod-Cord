shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "pixel.gdshaderinc"
#include "focos.gdshaderinc"
// Árboles, farolas y objetos sueltos: dibujos planos que siempre miran a quien los ve. UV2 = esquina respecto al pie.
uniform sampler2D dibujo : filter_linear, repeat_disable;
uniform sampler2D luces : filter_linear, repeat_disable;
uniform sampler2D luces_vivas : filter_linear, repeat_disable;
uniform vec2 medida = vec2(1.0);
uniform vec2 esquina = vec2(0.0);    // casilla donde empieza la imagen de luces
uniform vec3 ambiente = vec3(0.5);
uniform float parpadeo = 1.0;
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
varying vec3 luz;
varying float propia;
varying vec3 sitio;
void vertex() {
	vec2 p = (VERTEX.xz - esquina) / medida;
	luz = (NORMAL.x > 0.5) ? vec3(1.15) : ambiente + textureLod(luces, p, 0.0).rgb + textureLod(luces_vivas, p, 0.0).rgb * parpadeo;
	luz = min(luz, vec3(1.2));
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 hacia = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
	propia = NORMAL.x; VERTEX += lado * UV2.x + vec3(0.0, UV2.y, 0.0) + hacia * (NORMAL.y * 0.02); sitio = VERTEX;
}
void fragment() {
	vec4 c = dibujo_suelto(dibujo, UV);
	if (c.a < 0.5) discard;
	vec3 r = mix(c.rgb * min(luz + (propia > 0.5 ? vec3(0.0) : luz_movil(sitio, VERTEX)), vec3(1.2)), niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX)));
	ALBEDO = clamp(r, 0.0, 1.0);
}
