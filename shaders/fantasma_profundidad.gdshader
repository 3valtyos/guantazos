// Fantasmas: primera pasada, solo profundidad (no pinta color). Así, al
// pintarlos medio transparentes, se ve una sola capa (su silueta) y no las
// piezas de dentro unas encima de otras.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
