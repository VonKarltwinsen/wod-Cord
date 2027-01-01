shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Lo que alguien lleva en la mano: se alumbra como su dueño.
instance uniform vec3 alumbra = vec3(1.0);
varying float claro;
void vertex() { vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); claro = 0.72 + 0.40 * clamp(dot(n, normalize(vec3(-0.45, 0.75, 0.48))) * 0.75 + 0.25, 0.0, 1.0); }
void fragment() { ALBEDO = clamp(COLOR.rgb * claro * alumbra, 0.0, 1.0); }
