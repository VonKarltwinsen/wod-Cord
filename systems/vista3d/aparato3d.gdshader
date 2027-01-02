shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// El reloj y el móvil que se ven en la mano: color de cada cara y la luz del sitio.
instance uniform vec3 alumbra = vec3(1.0);
varying vec3 n;
void vertex() { n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { ALBEDO = COLOR.rgb * alumbra * (0.72 + 0.42 * max(dot(n, normalize(vec3(-0.3, 0.8, 0.5))), 0.0)); }
