shader_type canvas_item;
// Estilo gráfico global: gradación de color + tramado (puntos ordenados, como en las consolas antiguas).
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform int estilo = 2;
uniform float fuerza = 0.35;  // 0 = colores reales; 1 = estilo al máximo. Cada criatura trae los suyos en su ficha («mirada»)
uniform bool tramado = true;
uniform float grano = 1.0;    // cuántos píxeles de pantalla mide un píxel del dibujo
uniform vec2 origen = vec2(0.0);
uniform float golpe = 0.0;   // enrojece al morir
const float B[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	vec3 real = c;
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	if (estilo == 0) {            // Sodio y violeta: sombras moradas, luces de farola
		c = mix(c, c * vec3(1.12, 0.98, 0.86) + vec3(0.02, 0.0, 0.0), smoothstep(0.15, 0.6, g));
		c += vec3(0.012, 0.0, 0.035) * (1.0 - smoothstep(0.0, 0.25, g));
	} else if (estilo == 1) {     // Sangre y plata: blanco y negro, solo sobreviven los rojos
		float rojo = smoothstep(0.10, 0.32, c.r - max(c.g, c.b * 0.9)) * step(c.g, c.r * 0.52);
		vec3 gris = vec3(pow(g, 0.92) * 1.12) * vec3(0.96, 0.98, 1.04);
		c = mix(gris, c * vec3(1.35, 0.75, 0.75), rojo);
	} else {                      // Neón enfermo: verdes de fluorescente y magentas
		c = mix(vec3(g), c, 0.8);
		c = mix(c * vec3(0.72, 1.12, 1.05), c * vec3(1.22, 0.82, 1.15), smoothstep(0.25, 0.6, c.r - c.g * 0.6));
		c += vec3(0.0, 0.022, 0.03) * (1.0 - g);
	}
	c = mix(real, c, fuerza * (estilo == 2 ? 1.0 - 0.75 * smoothstep(0.22, 0.6, g) : 1.0));   // lo iluminado conserva su color
	vec2 v = (SCREEN_UV - 0.5) * vec2(1.0, 0.9);
	c *= 1.0 - dot(v, v) * mix(0.25, 0.75, fuerza);
	c = mix(c, vec3(g * 0.9 + 0.05, 0.0, 0.02), golpe);
	if (tramado) {
		ivec2 p = ivec2(floor((FRAGCOORD.xy - origen) / grano) + 400.0) % 4;
		float n = 22.0;
		c = floor(c * n + (B[p.x + p.y * 4] + 0.5) / 16.0) / n;
	}
	COLOR = vec4(c, 1.0);
}
