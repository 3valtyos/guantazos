// Cuerpo común de toon.gdshader y toon_fantasma.gdshader (este último
// define FANTASMA: se mezcla con lo de detrás y se desvanece por los pies).
// - Color por vértice (ya trae la oclusión ambiental de las esquinas).
// - Luz por escalones («toon»), con un borde suave para que no parpadee.
// - destello: blanco al recibir un golpe (sensación de impacto).
// El contorno va en el segundo pase (contorno.gdshader).

uniform float destello : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_destello : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 tinte : source_color = vec4(1.0);
uniform float brillo_extra : hint_range(0.0, 2.0) = 0.0;
uniform vec4 color_brillo : source_color = vec4(1.0, 0.8, 0.2, 1.0);
// La Ola: los guantes se van volviendo azules (0 = su color, 1 = azul agua).
uniform float azul : hint_range(0.0, 1.0) = 0.0;
// Fantasma: 0 = sólido; 1 = transparente (se ve a través, azul pálido).
// Sin brillos mágicos: solo se ve «a medias».
uniform float transparencia : hint_range(0.0, 1.0) = 0.0;
#ifdef FANTASMA
// Opacidad sólido / transparente, y la «cola»: por debajo de pie_y +
// desvanecer (metros, en el mundo) el cuerpo se va borrando hasta los pies.
uniform float alfa_solido : hint_range(0.0, 1.0) = 0.85;
uniform float alfa_transparente : hint_range(0.0, 1.0) = 0.3;
uniform float tinte_fantasma : hint_range(0.0, 1.0) = 0.2;
uniform float pie_y = -1000.0;
uniform float desvanecer = 0.6;
uniform float cola : hint_range(0.0, 1.0) = 1.0;
varying float alto_mundo;

void vertex() {
	alto_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
#else
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
#endif

void fragment() {
#ifndef FANTASMA
	if (transparencia > 0.001) {
		ivec2 q = ivec2(FRAGCOORD.xy * 0.5) % 4;
		if ((BAYER[q.x + q.y * 4] + 0.5) / 16.0 < transparencia * 0.8) {
			discard;
		}
	}
#endif
	vec3 c = COLOR.rgb * tinte.rgb;
	float luz = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.12, 0.42, 0.95) * (0.55 + luz * 0.9), azul);
#ifdef FANTASMA
	c = mix(c, vec3(0.72, 0.86, 1.0) * (0.6 + luz * 0.6), tinte_fantasma + transparencia * (0.7 - tinte_fantasma));
	float a = mix(alfa_solido, alfa_transparente, transparencia);
	a *= mix(1.0, smoothstep(pie_y, pie_y + desvanecer, alto_mundo), cola);
	ALPHA = clamp(a + destello * 0.5, 0.0, 1.0);
#else
	c = mix(c, vec3(0.72, 0.86, 1.0) * (0.6 + luz * 0.6), transparencia * 0.65);
#endif
	ALBEDO = mix(c, color_destello.rgb, destello);
	EMISSION = color_brillo.rgb * brillo_extra * 0.6 + color_destello.rgb * destello * 0.5 + vec3(0.1, 0.35, 0.8) * azul * azul * 0.35;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b = ndl * ATTENUATION;
	float escalon = smoothstep(0.02, 0.08, b) * 0.55 + smoothstep(0.45, 0.52, b) * 0.45;
	DIFFUSE_LIGHT += LIGHT_COLOR * escalon;
}
