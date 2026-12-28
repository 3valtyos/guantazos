// Contorno de los fantasmas: medio transparente y desvanecido por los pies.
shader_type spatial;
render_mode cull_front, unshaded, specular_disabled, shadows_disabled, blend_mix;
#define FANTASMA
#include "res://shaders/contorno.gdshaderinc"
