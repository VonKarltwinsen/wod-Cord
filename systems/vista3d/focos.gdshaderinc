// Luz que se mueve: la linterna del móvil y los faros. Se calcula en cada punto, sin sombras: cuesta muy poco.
global uniform float linterna;          // 0 apagada
global uniform float ojos;              // 0 recién llegado a lo oscuro, 1 ya acostumbrado
global uniform vec4 faro0;              // dónde (x, z) y hacia dónde mira cada coche; todo a cero, no hay
global uniform vec4 faro1;
global uniform vec4 faro2;
global uniform vec4 faro3;
float _faro(vec4 f, vec3 s) {
	if (f.z == 0.0 && f.w == 0.0) return 0.0;
	vec2 d = s.xz - f.xy; float a = dot(d, f.zw); float l = abs(d.x * f.w - d.y * f.z);
	return smoothstep(0.0, 1.2, a) * smoothstep(13.0, 1.5, a) * smoothstep(0.7 + a * 0.30, 0.35 + a * 0.12, l) * smoothstep(1.6 + a * 0.12, 0.5, s.y);
}
vec3 luz_movil(vec3 sitio, vec3 desde_ojo) {
	float r = length(desde_ojo); float c = -desde_ojo.z / max(r, 0.001);
	vec3 l = vec3(0.92, 0.97, 1.0) * linterna * smoothstep(0.80, 0.97, c) * (1.0 - smoothstep(3.0, 13.0, r)) * 0.95;
	return l + vec3(1.0, 0.93, 0.74) * 0.85 * (_faro(faro0, sitio) + _faro(faro1, sitio) + _faro(faro2, sitio) + _faro(faro3, sitio));
}
vec3 penumbra(float ambiente, float r) {      // los ojos se hacen a la oscuridad
	return vec3(0.16, 0.17, 0.2) * mix(0.18, 1.0, ojos) * smoothstep(7.0, 0.5, r) * (1.0 - smoothstep(0.3, 0.6, ambiente));
}
