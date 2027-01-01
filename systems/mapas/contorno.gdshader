shader_type canvas_item;
// El borde oscuro de las personas vistas desde arriba, de un píxel.
varying vec4 tinte;
void vertex() { tinte = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV); vec2 p = TEXTURE_PIXEL_SIZE;
	if (c.a < 0.5) {
		vec4 a = texture(TEXTURE, UV + vec2(p.x, 0.0)); vec4 b = texture(TEXTURE, UV - vec2(p.x, 0.0)); vec4 d = texture(TEXTURE, UV + vec2(0.0, p.y)); vec4 e = texture(TEXTURE, UV - vec2(0.0, p.y));
		vec4 m = a.a > 0.5 ? a : b.a > 0.5 ? b : d.a > 0.5 ? d : e;
		c = m.a > 0.5 ? vec4(m.rgb * 0.30, 1.0) : vec4(0.0);
	} else c = vec4(floor(c.rgb * 18.0 + 0.5) / 18.0, 1.0);
	COLOR = c * tinte;
}
