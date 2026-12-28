class_name VistaObjeto
extends SubViewportContainer
## Un modelo vóxel dibujado dentro de la interfaz (la cara del rival, los
## guantes y la comida del inventario). Se pinta una sola vez: no gasta.

var _vista: SubViewport
var _malla: MeshInstance3D
var _camara: Camera3D
var _tam := 64


func _init(tam: int = 64) -> void:
	_tam = tam
	custom_minimum_size = Vector2(tam, tam)
	size = custom_minimum_size
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista = SubViewport.new()
	_vista.size = Vector2i(tam, tam) * 2
	_vista.transparent_bg = true
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_2X
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vista)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.78)
	env.ambient_light_energy = 0.9
	amb.environment = env
	_vista.add_child(amb)
	var sol := DirectionalLight3D.new()
	# Luz de frente y algo de lado (los modelos miran a -Z y la cámara,
	# por defecto, también los mira desde -Z).
	sol.rotation_degrees = Vector3(-30, 150, 0)
	sol.light_energy = 1.3
	_vista.add_child(sol)
	_camara = Camera3D.new()
	_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camara.current = true
	_vista.add_child(_camara)
	_malla = MeshInstance3D.new()
	_malla.material_override = Materiales.personaje()
	_vista.add_child(_malla)


## Muestra un modelo. «desde»: dirección desde la que mira la cámara (los
## personajes miran a -Z, así que su cara se ve desde -Z). «giro»: rotación
## del modelo en grados. «margen»: aire alrededor (1 = justo).
func mostrar(mesh: Mesh, desde: Vector3 = Vector3(0, 0, -1), giro: Vector3 = Vector3.ZERO, margen: float = 1.2) -> void:
	_malla.mesh = mesh
	_malla.rotation_degrees = giro
	if mesh == null:
		_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var caja := _malla.transform * mesh.get_aabb()
	var centro := caja.get_center()
	var lado := maxf(maxf(caja.size.x, caja.size.y), caja.size.z)
	_camara.size = lado * margen
	_camara.near = 0.01
	_camara.far = lado * 10.0
	var d := desde.normalized()
	_camara.look_at_from_position(centro + d * lado * 3.0, centro, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE


## Atenuado (huecos que no se pueden usar).
func apagar(si: bool) -> void:
	modulate = Color(0.45, 0.42, 0.45) if si else Color.WHITE
