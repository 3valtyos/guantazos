class_name Ambiente
extends RefCounted
## Luz y cielo: atardecer cálido de ciudad española.

static func crear(padre: Node, interior: bool = false) -> DirectionalLight3D:
	var we := WorldEnvironment.new()
	we.name = "Entorno"
	var env := Environment.new()
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color(0.32, 0.36, 0.62)
	cielo.sky_horizon_color = Color(1.0, 0.66, 0.42)
	cielo.sky_curve = 0.12
	cielo.ground_horizon_color = Color(0.75, 0.52, 0.4)
	cielo.ground_bottom_color = Color(0.25, 0.2, 0.22)
	cielo.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = cielo
	env.background_mode = Environment.BG_SKY if not interior else Environment.BG_COLOR
	env.background_color = Color(0.08, 0.06, 0.07)
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if not interior else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.5)
	env.ambient_light_energy = 0.42 if not interior else 0.5
	env.ambient_light_sky_contribution = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 2.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.6, 0.5) if not interior else Color(0.12, 0.09, 0.08)
	env.fog_density = 0.006 if not interior else 0.025
	env.fog_sky_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	we.environment = env
	padre.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.light_color = Color(1.0, 0.82, 0.62) if not interior else Color(1.0, 0.8, 0.55)
	sol.light_energy = 1.35 if not interior else 0.35
	sol.rotation_degrees = Vector3(-38, -32, 0)
	sol.shadow_enabled = true
	sol.shadow_bias = 0.04
	sol.shadow_blur = 0.6
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if Numeros.web():
		# Navegador ([DOC] propuesta): sombras más simples, o ninguna.
		sol.shadow_enabled = Numeros.i("web", "sombras") == 1
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sol.directional_shadow_max_distance = Numeros.f("web", "distancia_sombras")
	padre.add_child(sol)
	return sol


## Farola o luz cálida puntual.
static func luz(padre: Node3D, pos: Vector3, col: Color = Color(1.0, 0.7, 0.4), energia: float = 1.6, rango: float = 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energia
	l.omni_range = rango
	l.omni_attenuation = 1.2
	padre.add_child(l)
	return l
