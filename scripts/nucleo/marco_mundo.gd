class_name MarcoMundo
extends SubViewportContainer
## Dibuja el mundo 3D a baja resolución (filtro pixel art) y lo escala
## sin suavizar. La interfaz se dibuja fuera de aquí, nítida.

var vista: SubViewport
var post: ShaderMaterial


func _init() -> void:
	name = "MarcoMundo"
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista = SubViewport.new()
	vista.name = "Vista"
	vista.msaa_3d = Viewport.MSAA_DISABLED
	vista.audio_listener_enable_3d = true
	vista.physics_object_picking = false
	vista.handle_input_locally = false
	add_child(vista)
	post = ShaderMaterial.new()
	post.shader = preload("res://shaders/post.gdshader")
	material = post


func _ready() -> void:
	aplicar_filtro(Ajustes.filtro)
	Ajustes.cambiados.connect(func() -> void: aplicar_filtro(Ajustes.filtro))


## intensidad: 1 (sin pixelar) .. 4 (muy pixelado)
func aplicar_filtro(intensidad: int) -> void:
	intensidad = clampi(intensidad, 1, 4)
	stretch_shrink = intensidad
	post.set_shader_parameter("tramado", 0.0 if intensidad == 1 else 0.55)
	post.set_shader_parameter("niveles", 64.0 if intensidad == 1 else 30.0)


## Convierte un punto 3D en coordenadas de la pantalla completa.
func a_pantalla(cam: Camera3D, p: Vector3) -> Vector2:
	return cam.unproject_position(p) * float(stretch_shrink)


func detras(cam: Camera3D, p: Vector3) -> bool:
	return cam.is_position_behind(p)
