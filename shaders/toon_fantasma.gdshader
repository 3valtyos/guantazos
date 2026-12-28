// Fantasmas (capítulo Fantasma): el mismo material, medio transparente de
// verdad (se mezcla con lo de detrás) y con los pies desvanecidos.
shader_type spatial;
render_mode specular_disabled, blend_mix, depth_draw_always, cull_back;
#define FANTASMA
#include "res://shaders/toon.gdshaderinc"
