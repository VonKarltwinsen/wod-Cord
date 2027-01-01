shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "focos.gdshaderinc"
// Una persona con volumen. Los huesos de cada fotograma están en una imagen (una fila por fotograma, tres puntos por hueso):
// se leen dos fotogramas y se mezclan, así el movimiento es continuo y mil personas no cuestan un esqueleto cada una.
uniform sampler2D dibujo : filter_nearest, repeat_disable;     // rgb: detalle; alfa: de qué es (0, color tal cual)
uniform sampler2D huesos : filter_nearest, repeat_disable;
uniform vec3 tinte[12];
uniform vec3 niebla = vec3(0.1);
uniform float lejos = 90.0;
uniform vec3 sol = vec3(-0.45, 0.75, 0.48);
instance uniform vec3 alumbra = vec3(1.0);       // la luz del sitio donde está
instance uniform vec4 cuadro = vec4(0.0);        // fotograma a, fotograma b, mezcla, cuánto manda el gesto anterior
instance uniform vec3 antes = vec3(0.0);         // z: grosor. y: 1 para no dibujar la cabeza (tu propio cuerpo), 2 para cerrar los puños, y 4 para quitar el hombro pegado a los ojos; se suman. x: del gesto anterior, para pasar de uno a otro sin salto
instance uniform vec4 piernas = vec4(0.0);       // en una pelea, las piernas andan mientras los brazos hacen otra cosa: fotogramas a y b, mezcla y 1 si se usa
uniform vec3 cadera;
uniform vec3 munyeca;                             // la derecha; la izquierda es su espejo
uniform vec3 antebrazo;
varying float claro;
varying flat float cabeza;
varying float hombro;
varying vec3 sitio;
mat4 hueso(float f, float h) {
	ivec2 p = ivec2(int(h) * 3, int(f)); return transpose(mat4(texelFetch(huesos, p, 0), texelFetch(huesos, p + ivec2(1, 0), 0), texelFetch(huesos, p + ivec2(2, 0), 0), vec4(0.0, 0.0, 0.0, 1.0)));
}
mat4 pose(float h) {
	if (piernas.w > 0.5) {
		mat4 q = hueso(piernas.x, h) * (1.0 - piernas.z) + hueso(piernas.y, h) * piernas.z; if (h == 0.0 || h >= 9.0) return q;
		vec4 c = vec4(cadera, 1.0); mat4 a = hueso(cuadro.x, h) * (1.0 - cuadro.z) + hueso(cuadro.y, h) * cuadro.z; vec3 s = ((hueso(cuadro.x, 0.0) * (1.0 - cuadro.z) + hueso(cuadro.y, 0.0) * cuadro.z) * c).xyz;
		if (cuadro.w > 0.0) { a = a * (1.0 - cuadro.w) + hueso(antes.x, h) * cuadro.w; s = mix(s, (hueso(antes.x, 0.0) * c).xyz, cuadro.w); }
		a[3].xyz += ((hueso(piernas.x, 0.0) * (1.0 - piernas.z) + hueso(piernas.y, 0.0) * piernas.z) * c).xyz - s; return a;
	}
	mat4 m = hueso(cuadro.x, h) * (1.0 - cuadro.z) + hueso(cuadro.y, h) * cuadro.z;
	return cuadro.w > 0.0 ? m * (1.0 - cuadro.w) + hueso(antes.x, h) * cuadro.w : m;
}
void vertex() {
	hombro = CUSTOM0.x == 0.0 || CUSTOM0.x == 1.0 || CUSTOM0.x == 3.0 || CUSTOM0.x == 6.0 ? 1.0 : 0.0;
	cabeza = CUSTOM0.x == 2.0 || (CUSTOM0.x == 1.0 && VERTEX.y > 1.44) ? 1.0 : 0.0; mat4 m = pose(CUSTOM0.x); if (CUSTOM0.z > 0.0) m = m * (1.0 - CUSTOM0.z) + pose(CUSTOM0.y) * CUSTOM0.z;
	float b = CUSTOM0.x; VERTEX += NORMAL * vec3(1.0, 0.0, 1.0) * antes.z * (b <= 1.0 ? 1.0 : b == 2.0 ? 0.15 : b == 9.0 || b == 12.0 ? 0.75 : b == 11.0 || b == 14.0 || b == 5.0 || b == 8.0 ? 0.0 : 0.45);      // más o menos kilos
	if (mod(antes.y, 4.0) > 1.5 && (b == 5.0 || b == 8.0)) {      // peleando, la mano se cierra
		vec3 lado = vec3(b == 8.0 ? 1.0 : -1.0, 1.0, 1.0); vec3 e = antebrazo * lado; vec3 d = VERTEX - munyeca * lado; float l = dot(d, e);
		if (l < 0.0) VERTEX += -e * l * 0.42 + (d - e * l) * 0.22;
	}
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz; NORMAL = normalize(mat3(m) * NORMAL);
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); claro = 0.60 + 0.46 * clamp(dot(n, normalize(sol)) * 0.75 + 0.25, 0.0, 1.0) + 0.06 * n.y;
}
void fragment() {
	if (cabeza > 0.5 && mod(antes.y, 2.0) > 0.5) discard;
	if (antes.y > 3.5 && hombro > 0.5 && -VERTEX.z < 0.42) discard;      // peleando en primera persona, tu propio hombro no tapa al otro
	vec4 c = texture(dibujo, UV); int k = int(floor((1.0 - c.a) * 255.0 / 16.0 + 0.5)); vec3 r = c.rgb * 1.275; if (k > 0) r *= tinte[k];
	float s = floor(claro * 14.0 + 0.5) / 14.0;                // la luz, a escalones finos: pinta de textura, no de plástico
	ALBEDO = clamp(mix(r * mix(claro, s, 0.6) * (alumbra + (antes.y > 0.5 && antes.y != 2.0 ? vec3(0.0) : luz_movil(sitio, VERTEX))), niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX))), 0.0, 1.0);
}
