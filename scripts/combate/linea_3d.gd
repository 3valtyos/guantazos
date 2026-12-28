class_name Linea3D
extends MeshInstance3D
## Una línea estirada entre dos puntos: el cable de la grúa, el sedal del
## Pescador, la cadena del garfio del pirata.

func _init(grosor: float = 0.03, color: Color = Color(0.1, 0.1, 0.1), sin_luz: bool = false) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(grosor, 1.0, grosor)
	mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if sin_luz:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = m
	top_level = true


## Estira la caja de 1 m de "a" a "b" (su eje Y va de a a b).
func tender(a: Vector3, b: Vector3) -> void:
	var largo := maxf(a.distance_to(b), 0.02)
	var y := (b - a) / largo
	var x := y.cross(Vector3.FORWARD) if absf(y.dot(Vector3.FORWARD)) < 0.99 else y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	global_transform = Transform3D(Basis(x, y * largo, z), (a + b) * 0.5)
	visible = true
