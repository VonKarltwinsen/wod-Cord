shader_type sky;
// Cielo de Córdoba a cada hora, con estrellas, luna y el perfil de la ciudad en el horizonte.
uniform vec3 alto = vec3(0.05);
uniform vec3 medio = vec3(0.1);
uniform vec3 bajo = vec3(0.2);
uniform vec3 suelo = vec3(0.05);
uniform float estrellas = 1.0;
uniform float fase = 0.5;
uniform float luz = 0.0;
uniform float ocupacion = 0.3;
uniform sampler2D sierra : filter_linear, repeat_enable;
uniform sampler2D ciudad : filter_linear, repeat_enable;
uniform sampler2D ventanas : filter_linear, repeat_enable;
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec4 perfil(sampler2D t, vec2 uv) { vec2 tam = vec2(textureSize(t, 0)); vec2 p = uv * tam; vec2 w = clamp(fwidth(p), vec2(0.02), vec2(1.0)); vec2 s = floor(p + 0.5); return textureLod(t, (s + clamp((p - s) / w, -0.5, 0.5)) / tam, 0.0); }
void sky() {
	float h = EYEDIR.y; float az = atan(EYEDIR.x, -EYEDIR.z) / TAU;
	vec3 c = mix(bajo, medio, smoothstep(0.0, 0.25, h)); c = mix(c, alto, smoothstep(0.2, 0.8, h));
	vec2 q = floor(vec2(az * 700.0, h * 160.0));
	if (h > 0.08 && azar(q) > 0.9965) c += vec3(0.75, 0.75, 0.85) * estrellas * azar(q + 3.0);
	vec3 dl = normalize(vec3(0.45, 0.62, 0.65)); vec3 lx = normalize(cross(vec3(0.0, 1.0, 0.0), dl)); vec3 ly = cross(dl, lx);
	vec2 m = floor(vec2(dot(EYEDIR, lx), dot(EYEDIR, ly)) * 190.0);
	if (dot(EYEDIR, dl) > 0.0 && dot(m, m) < 84.0 && estrellas > 0.05) {
		float borde = sqrt(max(84.0 - m.y * m.y, 0.0)) * cos(fase * TAU);
		bool on = fase < 0.5 ? m.x > borde : m.x < -borde;
		c = on ? vec3(0.91, 0.87, 0.81) : mix(c, vec3(0.12, 0.11, 0.22), 0.6);
	}
	vec2 uv = vec2(az * 3.0, 0.8 - h * mix(2.2, 5.0, smoothstep(0.1, 0.4, abs(az))));      // la sierra está al norte; al sur, campiña
	if (uv.y > 0.02) {                                   // por debajo del horizonte siguen hasta perderse en la bruma: desde lo alto no queda una franja vacía
		uv.y = min(uv.y, 0.98); vec4 s = perfil(sierra, uv); c = mix(c, mix(s.rgb * mix(0.28, 1.0, luz), suelo, mix(1.0, 0.25 + 0.3 * luz, smoothstep(-0.03, 0.05, h))), s.a);
		vec2 u2 = vec2(az * 7.0, min(0.72 - h * 4.4, 0.985));
		vec4 e = perfil(ciudad, u2); if (u2.y > 0.02) c = mix(c, mix(e.rgb * mix(0.3, 0.95, luz), suelo, mix(1.0, 0.3 + 0.35 * luz, smoothstep(-0.02, 0.06, h))), e.a);      // el pie de la ciudad sale de la bruma
		vec4 v = textureLod(ventanas, (floor(u2 * vec2(textureSize(ventanas, 0))) + 0.5) / vec2(textureSize(ventanas, 0)), 0.0); if (u2.y > 0.02 && u2.y < 0.98 && v.a > 0.5 && v.r < ocupacion) c = mix(mix(vec3(1.0, 0.72, 0.36), vec3(0.62, 0.78, 1.0), step(0.75, v.g)) * 0.85, c, luz);
	}
	if (h < 0.0) c = mix(c, suelo, smoothstep(0.0, -0.16, h));
	COLOR = c;
}
