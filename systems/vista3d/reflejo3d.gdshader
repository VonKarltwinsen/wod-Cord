shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
// Un espejo de pared, o el brillo de un suelo muy pulido. «vista» es lo que ve una cámara puesta al otro lado de la superficie.
uniform sampler2D vista : filter_linear, repeat_disable, source_color;
uniform float suelo = 0.0;          // 1: piedra pulida, que solo devuelve la imagen mirándola de lado
uniform vec3 tinte = vec3(1.0);
void fragment() {
	vec3 c = texture(vista, vec2(mix(1.0 - UV.x, UV.x, suelo), UV.y)).rgb; float roce = 1.0 - abs(dot(normalize(VIEW), normalize(NORMAL)));
	ALBEDO = c * tinte;
	ALPHA = mix(1.0, mix(0.10, 0.62, smoothstep(0.25, 0.98, roce)), suelo);
}
