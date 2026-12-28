// Cuerpo común de contorno.gdshader y contorno_fantasma.gdshader.
// Contorno por «casco invertido»: la malla se hincha a lo largo de la
// normal suavizada (guardada en UV y UV2.x por Voxel.malla) y se dibuja
// por detrás. El grosor crece con la distancia para verse siempre parecido.

uniform vec4 color_contorno : source_color = vec4(0.07, 0.05, 0.08, 1.0);
uniform float grosor = 0.011;
// Fantasma transparente: el contorno también se queda a medias.
uniform float transparencia : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_fantasma : source_color = vec4(0.55, 0.75, 0.95, 1.0);
#ifdef FANTASMA
uniform float alfa_solido : hint_range(0.0, 1.0) = 0.9;
uniform float alfa_transparente : hint_range(0.0, 1.0) = 0.3;
uniform float pie_y = -1000.0;
uniform float desvanecer = 0.6;
uniform float cola : hint_range(0.0, 1.0) = 1.0;
varying float alto_mundo;
#else
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
#endif

void vertex() {
	vec3 n = vec3(UV.x, UV.y, UV2.x);
	vec4 vista = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = clamp(-vista.z, 0.4, 25.0);
	VERTEX += n * grosor * (0.6 + d * 0.35);
#ifdef FANTASMA
	alto_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
#endif
}

void fragment() {
#ifdef FANTASMA
	float a = mix(alfa_solido, alfa_transparente, transparencia);
	a *= mix(1.0, smoothstep(pie_y, pie_y + desvanecer, alto_mundo), cola);
	ALPHA = a;
#else
	if (transparencia > 0.001) {
		ivec2 q = ivec2(FRAGCOORD.xy * 0.5) % 4;
		if ((BAYER[q.x + q.y * 4] + 0.5) / 16.0 < transparencia * 0.55) {
			discard;
		}
	}
#endif
	ALBEDO = mix(color_contorno.rgb, color_fantasma.rgb, transparencia);
}
