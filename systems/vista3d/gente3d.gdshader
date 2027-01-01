shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "pixel.gdshaderinc"
// Una persona: su dibujo de siempre, de frente, de espaldas o de perfil, girado hacia quien mira.
uniform sampler2D dibujo : filter_linear, repeat_disable;
uniform vec4 trozo = vec4(0.0, 0.0, 0.25, 0.3333);   // qué parte de la hoja: x, y, ancho, alto
uniform vec3 luz = vec3(1.0);
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
void vertex() {
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	VERTEX = lado * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
}
void fragment() {
	vec4 c = dibujo_suelto(dibujo, trozo.xy + UV * trozo.zw);
	if (c.a < 0.5) discard;
	ALBEDO = clamp(mix(c.rgb * luz, niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX))), 0.0, 1.0);
}
