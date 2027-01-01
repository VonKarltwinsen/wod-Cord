shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "pixel.gdshaderinc"
#include "focos.gdshaderinc"
// Suelos, paredes, muebles y fachadas. La luz es la misma que en la vista desde arriba: ambiente + lámparas.
uniform sampler2D dibujo : filter_linear_mipmap, repeat_disable;
uniform sampler2D finas : filter_linear_mipmap, repeat_disable;
uniform sampler2D luces : filter_linear, repeat_disable;
uniform sampler2D luces_vivas : filter_linear, repeat_disable;
uniform bool rejilla = true;      // casillas de 16x16; si no, dibujos sueltos
uniform vec3 hueco_a = vec3(0.0);   // caja sin dibujar: el balcón desde el que se mira
uniform vec3 hueco_b = vec3(0.0);
uniform vec3 dentro_a = vec3(0.0);  // y el piso entero, pero solo mientras se está dentro: desde fuera lo tapa la fachada
uniform vec3 dentro_b = vec3(0.0);
uniform vec3 origen = vec3(0.0);     // dónde está puesto este mapa
uniform vec2 medida = vec2(1.0);
uniform vec2 esquina = vec2(0.0);    // casilla donde empieza la imagen de luces
uniform vec3 ambiente = vec3(0.5);
uniform float parpadeo = 1.0;
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
uniform float mojado = 0.0;         // el suelo de la calle, cuando llueve, devuelve las luces
varying vec3 sitio;
varying vec3 cara;
varying flat vec2 cas;
void vertex() {
	cas = esquina_de(dibujo, finas, UV); sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cara = NORMAL; }
void fragment() {
	if (all(greaterThan(sitio, hueco_a)) && all(lessThan(sitio, hueco_b)) || all(greaterThan(sitio, dentro_a)) && all(lessThan(sitio, dentro_b))) discard;
	vec4 c;
	if (UV.x < 0.0) {               // color liso: un poco de grano, del tamaño del píxel del dibujo, que se apaga de lejos
		vec3 g = floor(sitio * 16.0 + 0.01); float a = fract(sin(dot(g, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float ver = smoothstep(16.0, 6.0, length(VERTEX));
		if (UV.y > -1.5) c = vec4(vec3(1.0 + (a - 0.5) * (UV.y > -0.75 ? 0.025 : 0.1) * ver), 1.0);      // la pintura de pared casi no tiene
		else {                          // follaje: hojas claras y oscuras del tamaño del píxel; algunas, naranjas
			vec3 h = floor(sitio * 11.0); float m = fract(sin(dot(h, vec3(41.3, 289.1, 97.7))) * 23421.63); ver = smoothstep(45.0, 12.0, length(VERTEX));
			c = vec4(vec3(mix(0.92, (a < 0.3 ? 0.62 : a < 0.8 ? 0.95 : 1.35) * (0.82 + 0.36 * m), ver)), 1.0);
			if (UV.y < -2.5 && m > 0.975) c.rgb = vec3(0.93, 0.55, 0.16) / max(COLOR.rgb, vec3(0.08)) * mix(0.8, 1.0, a);
		}
	} else c = rejilla ? de_hojas(dibujo, finas, UV, cas, UV.x > 1.5) : dibujo_suelto(dibujo, UV);
	if (c.a < 0.5) discard;
	vec2 p = (sitio.xz - origen.xz - esquina + cara.xz * 0.45) / medida;
	vec3 l = (texture(luces, p).rgb + texture(luces_vivas, p).rgb * parpadeo) * mix(1.0, 0.18, smoothstep(2.0, 9.0, sitio.y - origen.y));
	l *= 1.0 - smoothstep(0.0, 0.06, length(p - clamp(p, 0.0, 1.0)));
	l += luz_movil(sitio, VERTEX) + penumbra(ambiente.g, length(VERTEX));
	vec3 r = COLOR.a < 0.02 ? c.rgb * COLOR.rgb * 1.15 : c.rgb * COLOR.rgb * min(ambiente + l, vec3(1.2));      // alfa 0: una pantalla encendida
	if (mojado > 0.01 && cara.y > 0.9 && sitio.y - origen.y < 0.3) {
		vec3 d = sitio - INV_VIEW_MATRIX[3].xyz; float lejania = length(d.xz); vec2 h = d.xz / max(lejania, 0.01); float roce = pow(clamp(1.0 + d.y / length(d), 0.0, 1.0), 2.0);
		vec3 g = floor(sitio * 16.0); float a = fract(sin(dot(g, vec3(12.9898, 78.233, 37.719))) * 43758.5453); vec3 e = vec3(0.0);
		for (float i = 1.0; i < 4.0; i++) { vec2 b = p + (h * i * (1.2 + lejania * 0.35) + vec2(a - 0.5, 0.0) * 0.5) / medida; e += max(texture(luces, b).rgb - 0.25, 0.0) * (1.1 - i * 0.25); }
		r = r * (1.0 - 0.28 * mojado) + e * roce * mojado * (0.35 + 0.65 * step(0.45, a)) * 0.8;
	}
	r = mix(r, niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX)));
	ALBEDO = clamp(r, 0.0, 1.0);
}
