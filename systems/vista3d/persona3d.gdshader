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
instance uniform vec3 antes = vec3(0.0);         // z: grosor. y: 1 para no dibujar la cabeza (tu propio cuerpo), 2 para cerrar los puños, 4 para quitar el hombro pegado a los ojos, 8 o 16 para dejar solo el antebrazo izquierdo o el derecho y 32 para quitar el izquierdo; se suman. x: del gesto anterior, para pasar de uno a otro sin salto
instance uniform vec4 piernas = vec4(0.0);       // las piernas andan mientras los brazos hacen otra cosa: fotogramas a y b, mezcla, y de 0 a 1 cuánto mandan
instance uniform float vira = 0.0;               // lo que se tuercen las piernas hacia donde se va de verdad, aunque el cuerpo mire a otro lado
instance uniform vec4 golpes = vec4(0.0);        // ojo izquierdo, ojo derecho y pómulos. En cada número, la parte entera es lo viejo que es el golpe y la decimal, lo fuerte que fue
instance uniform vec4 cara = vec4(0.0);          // boca, nariz y cejas, igual
instance uniform vec2 sangrado = vec2(0.0);      // lo pálido que está y lo que le ha empapado la ropa
uniform vec2 rostro = vec2(1.597, 2.036);         // de la barbilla a la coronilla en este cuerpo
uniform vec3 cadera;
uniform vec3 munyeca;                             // la derecha; la izquierda es su espejo
uniform vec3 antebrazo;
varying float claro;
varying flat float cabeza;
varying float hombro;
varying flat int brazo;                           // 1, antebrazo y mano izquierdos; 2, derechos
varying vec3 sitio;
varying vec3 reposo;                              // dónde cae cada punto en el cuerpo de pie y quieto: las marcas van pegadas a él
mat4 hueso(float f, float h) {
	ivec2 p = ivec2(int(h) * 3, int(f)); return transpose(mat4(texelFetch(huesos, p, 0), texelFetch(huesos, p + ivec2(1, 0), 0), texelFetch(huesos, p + ivec2(2, 0), 0), vec4(0.0, 0.0, 0.0, 1.0)));
}
mat4 pose(float h) {
	mat4 m = hueso(cuadro.x, h) * (1.0 - cuadro.z) + hueso(cuadro.y, h) * cuadro.z; if (cuadro.w > 0.0) m = m * (1.0 - cuadro.w) + hueso(antes.x, h) * cuadro.w;
	if (piernas.w < 0.001) return m;
	vec4 c = vec4(cadera, 1.0); vec3 cad = ((hueso(piernas.x, 0.0) * (1.0 - piernas.z) + hueso(piernas.y, 0.0) * piernas.z) * c).xyz;
	if (h == 0.0 || h >= 9.0) {
		mat4 q = hueso(piernas.x, h) * (1.0 - piernas.z) + hueso(piernas.y, h) * piernas.z; float g = h == 0.0 ? vira * 0.5 : vira;
		if (g != 0.0) { mat3 r = mat3(vec3(cos(g), 0.0, -sin(g)), vec3(0.0, 1.0, 0.0), vec3(sin(g), 0.0, cos(g))); vec3 t = r * (q[3].xyz - cad) + cad; q = mat4(vec4(r * q[0].xyz, 0.0), vec4(r * q[1].xyz, 0.0), vec4(r * q[2].xyz, 0.0), vec4(t, 1.0)); }
		return m * (1.0 - piernas.w) + q * piernas.w;
	}
	vec3 s = ((hueso(cuadro.x, 0.0) * (1.0 - cuadro.z) + hueso(cuadro.y, 0.0) * cuadro.z) * c).xyz; if (cuadro.w > 0.0) s = mix(s, (hueso(antes.x, 0.0) * c).xyz, cuadro.w);
	m[3].xyz += (cad - s) * piernas.w; return m;
}
float azar(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 9173.7); }
const vec3 VIEJO[4] = vec3[4](vec3(0.98, 0.50, 0.50), vec3(0.50, 0.36, 0.56), vec3(0.70, 0.74, 0.50), vec3(0.98, 0.90, 0.58));      // rojo, morado, verdoso, amarillo
vec3 moraton(vec3 c, vec2 p, vec2 en, vec2 ancho, float q) {
	if (q < 0.01) return c;
	float f = fract(q); float l = length((p - en) / (ancho * (0.55 + 0.55 * f))) + (azar(floor(p * 90.0)) - 0.5) * 0.35;
	return mix(c, c * VIEJO[int(q)], (1.0 - smoothstep(0.55, 1.1, l)) * (0.45 + 0.55 * f));
}
vec3 herida(vec3 c, vec2 p, vec2 en, float q, float baja) {      // un corte que mana y luego hace costra
	if (q < 0.01 || q >= 3.0) return c;
	vec2 d = p - en; float f = fract(q); bool raja = abs(d.y) < 0.007 && abs(d.x) < 0.010 + 0.016 * f; bool mana = q < 1.0 && abs(d.x + 0.006 * sin(d.y * 60.0)) < 0.006 + 0.005 * f && d.y < 0.0 && -d.y < baja * (0.4 + 0.6 * f);
	return raja || mana ? (q < 1.0 ? vec3(0.46, 0.05, 0.07) : vec3(0.27, 0.10, 0.10)) : c;
}
vec3 marcado(vec3 c, int k) {
	if (k == 1 || (k == 0 && cabeza > 0.5)) {
		c = mix(c, vec3(dot(c, vec3(0.34, 0.45, 0.21))) * vec3(1.06, 1.04, 1.0), sangrado.x * 0.62);
		if (cabeza > 0.5 && reposo.z > 0.03) {
			vec2 p = (floor(vec2(reposo.x, 1.597 + (reposo.y - rostro.x) / (rostro.y - rostro.x) * 0.439) * 110.0) + 0.5) / 110.0; bool blanco = k == 0 && min(c.r, c.b) > 0.55; vec3 ojo = c;
			c = moraton(c, p, vec2(0.052, 1.825), vec2(0.046, 0.034), golpes.x); c = moraton(c, p, vec2(-0.052, 1.825), vec2(0.046, 0.034), golpes.y);
			c = moraton(c, p, vec2(0.078, 1.765), vec2(0.046, 0.040), golpes.z); c = moraton(c, p, vec2(-0.078, 1.765), vec2(0.046, 0.040), golpes.w);
			if (blanco) c = mix(c, ojo, 0.7);      // el ojo, apenas enrojecido
			c = moraton(c, p, vec2(0.022, 1.732), vec2(0.036, 0.022), cara.x); c = moraton(c, p, vec2(0.0, 1.80), vec2(0.032, 0.030), cara.y);
			c = herida(c, p, vec2(0.024, 1.732), cara.x, 0.06); c = herida(c, p, vec2(0.008, 1.765), cara.y, 0.05); c = herida(c, p, vec2(0.072, 1.890), cara.z, 0.10); c = herida(c, p, vec2(-0.072, 1.890), cara.w, 0.10);
		}
	} else if (sangrado.y > 0.01 && cabeza < 0.5 && reposo.y > 0.45 && reposo.y < 1.5 && abs(reposo.x) < 0.24 && reposo.z > -0.02) {      // la ropa, desde el corte hacia abajo
		vec2 p = (floor(reposo.xy * 48.0) + 0.5) / 48.0; vec2 d = p - vec2(0.06, 1.16); d.y *= d.y < 0.0 ? 0.42 : 1.2;
		float l = length(d) / (0.05 + 0.20 * sangrado.y) + (azar(p) - 0.5) * 0.45 + 0.22 * sin(p.x * 70.0);
		c = mix(c, vec3(0.25, 0.025, 0.04), (1.0 - smoothstep(0.75, 1.05, l)) * 0.88);
	}
	return c;
}
void vertex() {
	reposo = VERTEX;
	brazo = CUSTOM0.x == 4.0 || CUSTOM0.x == 5.0 ? 1 : CUSTOM0.x == 7.0 || CUSTOM0.x == 8.0 ? 2 : 0; hombro = CUSTOM0.x == 0.0 || CUSTOM0.x == 1.0 ? 0.42 : CUSTOM0.x == 3.0 || CUSTOM0.x == 6.0 ? 0.20 : 0.0;
	cabeza = CUSTOM0.x == 2.0 || (CUSTOM0.x == 1.0 && VERTEX.y > 1.44) ? 1.0 : 0.0; mat4 m = pose(CUSTOM0.x); if (CUSTOM0.z > 0.0) m = m * (1.0 - CUSTOM0.z) + pose(CUSTOM0.y) * CUSTOM0.z;
	float b = CUSTOM0.x; VERTEX += NORMAL * vec3(1.0, 0.0, 1.0) * antes.z * (b <= 1.0 ? 1.0 : b == 2.0 ? 0.15 : b == 9.0 || b == 12.0 ? 0.75 : b == 11.0 || b == 14.0 || b == 5.0 || b == 8.0 ? 0.0 : 0.45);      // más o menos kilos
	int marcas = int(antes.y + 0.5); if ((marcas & 2) != 0 && (b == 5.0 || b == 8.0)) {      // peleando, la mano se cierra
		vec3 lado = vec3(b == 8.0 ? 1.0 : -1.0, 1.0, 1.0); vec3 e = antebrazo * lado; vec3 d = VERTEX - munyeca * lado; float l = dot(d, e);
		if (l < 0.0) VERTEX += -e * l * 0.42 + (d - e * l) * 0.22;
	}
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz; NORMAL = normalize(mat3(m) * NORMAL);
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); claro = 0.60 + 0.46 * clamp(dot(n, normalize(sol)) * 0.75 + 0.25, 0.0, 1.0) + 0.06 * n.y;
}
void fragment() {
	int marcas = int(antes.y + 0.5); if (cabeza > 0.5 && (marcas & 1) != 0) discard;
	if ((marcas & 24) != 0 && brazo != ((marcas & 8) != 0 ? 1 : 2)) discard;      // solo un antebrazo
	if ((marcas & 32) != 0 && brazo == 1) discard;                                // todo menos ese
	if ((marcas & 4) != 0 && -VERTEX.z < hombro) discard;      // peleando en primera persona, tu propio hombro no tapa al otro
	vec4 c = texture(dibujo, UV); int k = int(floor((1.0 - c.a) * 255.0 / 16.0 + 0.5)); vec3 r = c.rgb * 1.275; if (k > 0) r *= tinte[k];
	if (golpes != vec4(0.0) || cara != vec4(0.0) || sangrado != vec2(0.0)) r = marcado(r, k);
	float s = floor(claro * 14.0 + 0.5) / 14.0;                // la luz, a escalones finos: pinta de textura, no de plástico
	ALBEDO = clamp(mix(r * mix(claro, s, 0.6) * (alumbra + (antes.y > 0.5 && antes.y != 2.0 ? vec3(0.0) : luz_movil(sitio, VERTEX))), niebla, smoothstep(lejos * 0.25, lejos, length(VERTEX))), 0.0, 1.0);
}
