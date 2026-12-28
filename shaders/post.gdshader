// Filtro final del mundo 3D (la interfaz va aparte y nítida).
// - Pixel art suave: la imagen llega a baja resolución y aquí se le
//   reduce un poco la paleta con un tramado ordenado.
// - Efectos de sensación: viñeta, rojo con poca vida, cámara lenta,
//   destello y separación de color en los golpes fuertes.
shader_type canvas_item;

uniform float niveles = 28.0;
uniform float tramado = 0.6;
uniform float vineta = 0.25;
uniform float rojo = 0.0;
uniform float lento = 0.0;
uniform float destello = 0.0;
uniform vec4 color_destello : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float aberracion = 0.0;
uniform float borron = 0.0;  // golpe recibido: visión doble y borrosa
uniform float negro = 0.0;
uniform float saturacion = 1.08;
uniform vec4 tinte_lento : source_color = vec4(0.55, 0.75, 1.0, 1.0);

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 uv = UV;
	vec3 c;
	if (aberracion > 0.001) {
		vec2 d = (uv - 0.5) * aberracion * 0.012;
		c.r = texture(TEXTURE, uv + d).r;
		c.g = texture(TEXTURE, uv).g;
		c.b = texture(TEXTURE, uv - d).b;
	} else {
		c = texture(TEXTURE, uv).rgb;
	}
	if (borron > 0.001) {
		// Visión doble que se va juntando, más fuerte hacia los bordes.
		float lejos = 0.4 + length(uv - 0.5) * 1.2;
		vec2 d = vec2(0.018, 0.006) * borron * lejos;
		vec3 b = vec3(0.0);
		for (int k = -3; k <= 3; k++) {
			b += texture(TEXTURE, uv + d * float(k) / 3.0).rgb;
		}
		b /= 7.0;
		vec3 doble = texture(TEXTURE, uv + d * 1.6).rgb;
		c = mix(c, mix(b, doble, 0.35), clamp(borron, 0.0, 1.0));
	}
	// Saturación
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturacion);
	// Cámara lenta: algo desaturado y frío
	c = mix(c, vec3(l) * tinte_lento.rgb * 1.15, lento * 0.55);
	// Paleta reducida con tramado (en píxeles de la imagen interna)
	vec2 px = floor(uv / TEXTURE_PIXEL_SIZE);
	int idx = int(mod(px.x, 4.0)) + int(mod(px.y, 4.0)) * 4;
	float b = (BAYER[idx] / 16.0 - 0.5) * tramado;
	c = floor(c * niveles + b + 0.5) / niveles;
	// Viñeta y rojo de poca vida
	float r = length(uv - 0.5) * 1.41;
	float v = smoothstep(0.55, 1.15, r);
	c *= 1.0 - v * vineta;
	c = mix(c, vec3(0.75, 0.04, 0.05), v * rojo * 0.85);
	c = mix(c, color_destello.rgb, destello);
	c = mix(c, vec3(0.0), negro);
	COLOR = vec4(c, 1.0);
}
