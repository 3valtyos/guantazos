class_name MallaCajas
extends RefCounted
## Junta muchas cajas de colores en una sola malla (pocas llamadas de
## dibujo). Para el escenario: fachadas, aceras, farolas...

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _i := PackedInt32Array()

const CARAS := [
	[Vector3(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)]],
	[Vector3(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)]],
	[Vector3(0, 1, 0), [Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)]],
	[Vector3(0, -1, 0), [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)]],
	[Vector3(0, 0, 1), [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)]],
	[Vector3(0, 0, -1), [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)]],
]


## Caja con esquina mínima «desde» y tamaño «tam». sin_abajo: no dibuja la base.
func caja(desde: Vector3, tam: Vector3, col: Color, sin_abajo: bool = true, degradado: float = 0.0) -> void:
	for cara in CARAS:
		var n: Vector3 = cara[0]
		if sin_abajo and n.y < 0:
			continue
		var base := _v.size()
		for e: Vector3 in cara[1]:
			_v.append(desde + e * tam)
			_n.append(n)
			# Degradado vertical leve: abajo algo más oscuro (sombra de contacto falsa)
			var k := 1.0 - degradado * (1.0 - e.y)
			_c.append(Color(col.r * k, col.g * k, col.b * k, col.a))
			_uv.append(Vector2(n.x, n.y))
			_uv2.append(Vector2(n.z, 0))
		# Sentido horario visto desde fuera
		var c0 := _v[base]
		var cr := (_v[base + 1] - c0).cross(_v[base + 2] - c0)
		if cr.dot(n) > 0.0:
			_i.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
		else:
			_i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


func vacia() -> bool:
	return _v.is_empty()


func malla() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	arr[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	if not _v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func instancia(padre: Node3D, mat: Material = null, sombra: bool = true) -> MeshInstance3D:
	var mi := Materiales.malla_con(malla(), mat if mat else Materiales.escenario(), sombra)
	padre.add_child(mi)
	return mi
