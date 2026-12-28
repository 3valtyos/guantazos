class_name Materiales
extends RefCounted
## Materiales compartidos. Cada personaje lleva el suyo propio para
## poder ponerse en blanco al recibir un golpe sin afectar a los demás.

static var _toon: Shader = preload("res://shaders/toon.gdshader")
static var _contorno: Shader = preload("res://shaders/contorno.gdshader")
static var _toon_fantasma: Shader = preload("res://shaders/toon_fantasma.gdshader")
static var _contorno_fantasma: Shader = preload("res://shaders/contorno_fantasma.gdshader")
static var _contorno_mat: ShaderMaterial
static var _escenario: ShaderMaterial
static var _cristal: ShaderMaterial


static func contorno() -> ShaderMaterial:
	if _contorno_mat == null:
		_contorno_mat = ShaderMaterial.new()
		_contorno_mat.shader = _contorno
	return _contorno_mat


## Material de un personaje o un objeto con contorno.
static func personaje() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _toon
	m.next_pass = contorno() if hay_contornos() else null
	return m


## En el navegador se pueden quitar los contornos ([web] contornos): cada
## personaje se dibuja la mitad de veces.
static func hay_contornos() -> bool:
	return not Numeros.web() or Numeros.i("web", "contornos") == 1


## Vuelve fantasma el material de un personaje (capítulo Fantasma): medio
## transparente de verdad, con los pies desvanecidos. El contorno pasa a ser
## suyo (el común lo comparten todos). Devuelve ese contorno.
static func hacer_fantasma(m: ShaderMaterial) -> ShaderMaterial:
	m.shader = _toon_fantasma
	var c := ShaderMaterial.new()
	c.shader = _contorno_fantasma
	m.next_pass = c if hay_contornos() else null
	for mt: ShaderMaterial in [m, c]:
		mt.set_shader_parameter("alfa_solido", Numeros.f("fantasmas", "opacidad_solido"))
		mt.set_shader_parameter("alfa_transparente", Numeros.f("fantasmas", "opacidad_transparente"))
		mt.set_shader_parameter("desvanecer", Numeros.f("fantasmas", "metros_pies_desvanecidos"))
	return c


## La pasada de solo profundidad de un fantasma, que va delante de su
## material (se pinta antes que el color de todos los fantasmas).
static func profundidad_fantasma(m: ShaderMaterial) -> ShaderMaterial:
	var d := ShaderMaterial.new()
	d.shader = preload("res://shaders/fantasma_profundidad.gdshader")
	d.render_priority = -1
	d.next_pass = m
	return d


## Pone a qué altura (en el mundo) están los pies de un fantasma: por
## debajo de ahí, más la franja de desvanecer, el cuerpo se borra.
static func pies_fantasma(m: ShaderMaterial, y: float, cola: float = 1.0) -> void:
	m.set_shader_parameter("pie_y", y)
	m.set_shader_parameter("cola", cola)
	if m.next_pass:
		(m.next_pass as ShaderMaterial).set_shader_parameter("pie_y", y)
		(m.next_pass as ShaderMaterial).set_shader_parameter("cola", cola)


## Material del escenario (sin contorno, compartido).
static func escenario() -> ShaderMaterial:
	if _escenario == null:
		_escenario = ShaderMaterial.new()
		_escenario.shader = _toon
	return _escenario


static func malla_con(mesh: Mesh, mat: Material, sombra: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
