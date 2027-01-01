shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Suelos, paredes, muebles y fachadas. La luz es la misma que en la vista desde arriba: ambiente + lámparas.
uniform sampler2D dibujo : filter_nearest, repeat_disable;
uniform sampler2D luces : filter_linear, repeat_disable;
uniform sampler2D luces_vivas : filter_linear, repeat_disable;
uniform vec2 medida = vec2(1.0);
uniform vec3 ambiente = vec3(0.5);
uniform float parpadeo = 1.0;
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
varying vec3 sitio;
varying vec3 cara;
void vertex() { sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cara = NORMAL; }
void fragment() {
	vec4 c = texture(dibujo, UV);
	if (c.a < 0.5) discard;
	vec2 p = (sitio.xz + cara.xz * 0.45) / medida;
	vec3 l = (texture(luces, p).rgb + texture(luces_vivas, p).rgb * parpadeo) * mix(1.0, 0.18, smoothstep(2.0, 9.0, sitio.y));
	l += vec3(0.16, 0.17, 0.2) * smoothstep(6.0, 0.5, length(VERTEX)) * (1.0 - smoothstep(0.3, 0.6, ambiente.g));   // los ojos se hacen a la oscuridad
	vec3 r = c.rgb * COLOR.rgb * min(ambiente + l, vec3(1.2));
	r = mix(r, niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX)));
	ALBEDO = clamp(r, 0.0, 1.0);
}
