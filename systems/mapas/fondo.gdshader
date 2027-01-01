shader_type canvas_item;
render_mode unshaded;
// Ventanas: R = a qué hora se apagan, G = color. Se encienden y apagan solas según la hora.
uniform float ocupacion = 0.5;
uniform float luz = 0.3;
uniform bool ventanas = false;
varying vec2 px;
void vertex() { px = VERTEX; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (ventanas) {
		float on = step(c.r, ocupacion) * step(0.01, c.a);
		vec3 k = c.g < 0.62 ? vec3(0.88, 0.54, 0.2) : (c.g < 0.85 ? vec3(0.95, 0.78, 0.48) : vec3(0.36, 0.53, 0.68));
		if (c.g >= 0.95) k *= 0.75 + 0.25 * step(0.5, fract(sin(floor(TIME * 5.0) * 7.1 + c.g * 90.0) * 43.7));
		COLOR = vec4(k * (1.0 - luz * 0.35), on);
	} else {
		vec3 d = c.rgb * mix(1.0, 2.35, luz);
		d = mix(d, vec3(dot(d, vec3(0.3, 0.55, 0.15))) * vec3(1.02, 1.0, 0.98), luz * 0.5);   // de día, ciudad gris de invierno
		COLOR = vec4(d, c.a);
	}
}
