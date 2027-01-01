shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// La ciudad lejana: volúmenes lisos con filas de ventanas que se encienden de noche.
uniform vec3 ambiente = vec3(0.5);
uniform vec3 niebla = vec3(0.1);
uniform vec3 origen = vec3(0.0);
uniform float lejos = 200.0;
uniform float ocupacion = 0.3;
uniform float noche = 0.0;
varying vec3 sitio;
varying vec3 cara;
varying vec3 tono;
void vertex() { sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origen; cara = NORMAL; tono = COLOR.rgb; }
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 c = tono * min(ambiente, vec3(1.1)); float d = length(VERTEX); vec3 r = c;
	if (abs(cara.y) < 0.5) {
		vec2 u = vec2(abs(cara.x) > 0.5 ? sitio.z : sitio.x, sitio.y - 1.2) / vec2(2.6, 2.7); vec2 q = fract(u); vec2 w = fwidth(u) * 0.75 + 0.02;
		vec2 m = smoothstep(vec2(0.28, 0.3) - w, vec2(0.28, 0.3) + w, q) * (1.0 - smoothstep(vec2(0.72, 0.78) - w, vec2(0.72, 0.78) + w, q));
		float hay = m.x * m.y * step(0.0, u.y) * (1.0 - smoothstep(0.5, 1.2, max(w.x, w.y)));
		float n = azar(floor(u) + floor(sitio.xz * 0.02)); vec3 luz = n < ocupacion * noche ? (azar(floor(u) + 7.0) > 0.75 ? vec3(0.62, 0.78, 1.0) : vec3(1.0, 0.74, 0.4)) * 0.85 : c * 0.45;
		r = mix(c, luz, hay);
	}
	ALBEDO = clamp(mix(r, niebla, smoothstep(lejos * 0.2, lejos, d)), 0.0, 1.0);
}
