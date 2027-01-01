shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// El resplandor de farolas, semáforos y faros, y el haz que baja hasta el suelo. Solo son dibujos que miran a quien los ve: no alumbran.
// INSTANCE_CUSTOM: x = 0 resplandor, 1 haz; y = si parpadea; z = tamaño; w = altura del haz
uniform float parpadeo = 1.0;
uniform float fuerza = 1.0;
uniform float bruma = 0.0;          // con lluvia se ve más
varying vec2 q;
varying flat float haz;
varying float cuanto;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; haz = c.x; q = UV * 2.0 - 1.0; vec3 o = MODEL_MATRIX[3].xyz; vec3 ojo = INV_VIEW_MATRIX[3].xyz; vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float lejos = distance(o, ojo);
	vec3 p = c.x < 0.5 ? o + (INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y) * c.z + normalize(ojo - o) * 0.25 : o + lado * q.x * c.z * mix(0.12, 1.0, UV.y) - vec3(0.0, UV.y * c.w, 0.0);
	cuanto = fuerza * mix(1.0, parpadeo, c.y) * (c.x < 0.5 ? smoothstep(0.6, 2.5, lejos) * (1.0 - smoothstep(50.0, 110.0, lejos)) : smoothstep(1.5, 5.0, lejos) * (1.0 - smoothstep(25.0, 55.0, lejos)) * (0.55 + bruma));
	COLOR = vec4(INSTANCE_CUSTOM.x < 0.5 ? COLOR.rgb : COLOR.rgb, 1.0); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float f;
	if (haz < 0.5) { float r = length(q); f = exp(-r * r * 9.0) * 0.55 + exp(-r * 3.2) * 0.35 * (1.0 + bruma); f *= 1.0 - smoothstep(0.75, 1.0, r); }
	else { float y = q.y * 0.5 + 0.5; f = (1.0 - smoothstep(0.1, 1.0, abs(q.x))) * (1.0 - y) * (1.0 - y * 0.5) * 0.20; }
	float paso = floor(f * cuanto * 24.0 + fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.99, 78.23))) * 43758.5)) / 24.0;      // a escalones, con grano: que no parezca niebla de ordenador
	ALBEDO = COLOR.rgb * mix(f * cuanto, paso, 0.35);
}
