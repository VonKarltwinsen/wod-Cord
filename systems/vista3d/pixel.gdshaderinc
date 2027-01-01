// Lectura de dibujos de píxeles en 3D: de cerca, píxeles limpios con el borde suavizado; de lejos, su media, para que no hiervan.
vec2 _suave(vec2 p, vec2 w) { vec2 s = floor(p + 0.5); return s + clamp((p - s) / w, -0.5, 0.5); }
vec4 casilla(sampler2D t, vec2 uv, vec2 cas, float lado) {
	// cas: esquina de la casilla, de «lado» píxeles. Cada nivel de detalle se lee sin salirse de ella.
	vec2 tam = vec2(textureSize(t, 0)); vec2 p = uv * tam; vec2 dx = dFdx(p); vec2 dy = dFdy(p); vec2 w = max(abs(dx) + abs(dy), vec2(0.0001));
	float a = length(dx); float b = length(dy); vec2 mayor = a > b ? dx : dy; float grande = max(a, b);
	if (grande < 1.0) return textureLod(t, clamp(_suave(p, min(w, vec2(1.0))), cas + 0.5, cas + lado - 0.5) / tam, 0.0);
	float n = clamp(ceil(grande / max(min(a, b), 1.0)), 1.0, 6.0); float lod = clamp(log2(max(grande / n, 1.0)), 0.0, 4.0); float e = 0.5 * exp2(ceil(lod)); vec4 r = vec4(0.0);
	for (float i = 0.0; i < n; i++) {
		vec2 q = p + mayor * ((i + 0.5) / n - 0.5);
		r += textureLod(t, clamp(q, cas + e, cas + lado - e) / tam, lod);
	}
	return r / n;
}
// Dos hojas de casillas: la pequeña, de 16, y la fina, de 32, que va con la u sumada en 2.
vec2 esquina_de(sampler2D t, sampler2D f, vec2 uv) { return uv.x > 1.5 ? floor((uv - vec2(2.0, 0.0)) * vec2(textureSize(f, 0)) / 32.0) * 32.0 : floor(uv * vec2(textureSize(t, 0)) / 16.0) * 16.0; }
vec4 de_hojas(sampler2D t, sampler2D f, vec2 uv, vec2 cas, bool fina) { return fina ? casilla(f, uv - vec2(2.0, 0.0), cas, 32.0) : casilla(t, uv, cas, 16.0); }
vec4 dibujo_suelto(sampler2D t, vec2 uv) {
	vec2 tam = vec2(textureSize(t, 0)); vec2 p = uv * tam; vec2 dx = dFdx(p); vec2 dy = dFdy(p); vec2 w = max(abs(dx) + abs(dy), vec2(0.0001));
	if (max(w.x, w.y) < 1.0) return textureLod(t, _suave(p, w) / tam, 0.0);
	vec4 r = vec4(0.0);
	for (float i = 0.0; i < 3.0; i++) for (float j = 0.0; j < 3.0; j++) { vec4 c = textureLod(t, (p + dx * ((i + 0.5) / 3.0 - 0.5) + dy * ((j + 0.5) / 3.0 - 0.5)) / tam, 0.0); r += vec4(c.rgb * c.a, c.a); }
	return vec4(r.rgb / max(r.a, 0.001), r.a / 9.0);
}
